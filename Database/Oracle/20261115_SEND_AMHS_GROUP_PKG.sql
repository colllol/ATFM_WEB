-- Danh sach SendMessAMHS.aspx: mot dong cho cung CONTENT va FROM_ADDRESS.
-- Chay bang schema ATFM, DBeaver Execute SQL Script (Alt+X).
-- Khong thay doi SEND_AMHS_HISTORY_PKG hay du lieu lich su.
-- CONTENT hien la VARCHAR2(4000); so sanh toan bo noi dung, khong cat chuoi.
-- Nhom truoc khi tim kiem/phan trang, giu tat ca dia chi cua nhom tim thay.
-- ID, thoi gian va metadata dai dien lay tu lan gui gan nhat trong nhom.
-- Dia chi nhan DISTINCT, sap xep va ghep thanh CLOB de khong tran LISTAGG 4000 byte.

CREATE OR REPLACE PACKAGE SEND_AMHS_GROUP_PKG AS
    TYPE T_CURSOR IS REF CURSOR;
    PROCEDURE GET_PAGE
    (
        P_FROM_DATE  IN VARCHAR2,
        P_TO_DATE    IN VARCHAR2,
        P_CONTENT    IN VARCHAR2 DEFAULT NULL,
        P_PAGE_SIZE  IN NUMBER DEFAULT 100,
        P_PAGE_INDEX IN NUMBER DEFAULT 0,
        P_MAX_ID     IN NUMBER DEFAULT NULL,
        P_OUT_CURSOR OUT T_CURSOR
    );
END SEND_AMHS_GROUP_PKG;
/

CREATE OR REPLACE PACKAGE BODY SEND_AMHS_GROUP_PKG AS
    FUNCTION PARSE_DATE(P_VALUE VARCHAR2) RETURN DATE IS
        V_VALUE VARCHAR2(40) := TRIM(P_VALUE);
    BEGIN
        IF REGEXP_LIKE(V_VALUE, '^[0-9]{2}-[0-9]{2}-[0-9]{4}$') THEN
            RETURN TO_DATE(V_VALUE, 'FXDD-MM-YYYY');
        ELSIF REGEXP_LIKE(V_VALUE, '^[0-9]{2}/[0-9]{2}/[0-9]{4}$') THEN
            RETURN TO_DATE(V_VALUE, 'FXDD/MM/YYYY');
        END IF;
        RAISE_APPLICATION_ERROR(-20971, 'Ngay phai dung dinh dang DD-MM-YYYY');
    END PARSE_DATE;

    PROCEDURE GET_PAGE
    (
        P_FROM_DATE  IN VARCHAR2,
        P_TO_DATE    IN VARCHAR2,
        P_CONTENT    IN VARCHAR2 DEFAULT NULL,
        P_PAGE_SIZE  IN NUMBER DEFAULT 100,
        P_PAGE_INDEX IN NUMBER DEFAULT 0,
        P_MAX_ID     IN NUMBER DEFAULT NULL,
        P_OUT_CURSOR OUT T_CURSOR
    )
    IS
        V_FROM_DATE DATE := PARSE_DATE(P_FROM_DATE);
        V_TO_DATE DATE := PARSE_DATE(P_TO_DATE);
        V_CONTENT VARCHAR2(4000) := UPPER(TRIM(P_CONTENT));
        V_PAGE_SIZE NUMBER := LEAST(GREATEST(NVL(TRUNC(P_PAGE_SIZE), 100), 1), 500);
        V_PAGE_INDEX NUMBER := GREATEST(NVL(TRUNC(P_PAGE_INDEX), 0), 0);
        V_FIRST_ROW NUMBER;
        V_LAST_ROW NUMBER;
        V_MAX_ID NUMBER := TRUNC(P_MAX_ID);
    BEGIN
        IF V_FROM_DATE IS NULL OR V_TO_DATE IS NULL OR V_TO_DATE < V_FROM_DATE THEN
            RAISE_APPLICATION_ERROR(-20972, 'Khoang ngay khong hop le');
        END IF;
        IF V_MAX_ID IS NULL THEN
            SELECT NVL(MAX(ID), 0) INTO V_MAX_ID
              FROM T_SEND_AMHS
             WHERE EXPORTED_AT >= CAST(V_FROM_DATE AS TIMESTAMP)
               AND EXPORTED_AT < CAST(V_TO_DATE + 1 AS TIMESTAMP);
        ELSIF V_MAX_ID < 0 THEN
            RAISE_APPLICATION_ERROR(-20973, 'P_MAX_ID khong hop le');
        END IF;
        V_FIRST_ROW := V_PAGE_SIZE * V_PAGE_INDEX + 1;
        V_LAST_ROW := V_PAGE_SIZE * (V_PAGE_INDEX + 1);

        OPEN P_OUT_CURSOR FOR
            WITH DATE_ROWS AS
            (
                SELECT H.*,
                       CASE WHEN V_CONTENT IS NULL
                              OR INSTR(UPPER(H.CONTENT), V_CONTENT) > 0
                              OR INSTR(UPPER(H.SUBJECT), V_CONTENT) > 0
                              OR INSTR(UPPER(H.RECIPIENT_ADDRESS), V_CONTENT) > 0
                            THEN 1 ELSE 0 END AS MATCHES_SEARCH
                  FROM T_SEND_AMHS H
                 WHERE H.EXPORTED_AT >= CAST(V_FROM_DATE AS TIMESTAMP)
                   AND H.EXPORTED_AT < CAST(V_TO_DATE + 1 AS TIMESTAMP)
                   AND H.ID <= V_MAX_ID
            ), KEYED_ROWS AS
            (
                SELECT /*+ MATERIALIZE */ H.*,
                       FIRST_VALUE(H.ID) OVER
                       (
                           PARTITION BY H.CONTENT, H.FROM_ADDRESS
                           ORDER BY H.EXPORTED_AT DESC, H.ID DESC
                       ) AS GROUP_ID
                  FROM DATE_ROWS H
            ), GROUP_STATS AS
            (
                SELECT GROUP_ID, COUNT(*) AS SEND_COUNT,
                       MAX(MATCHES_SEARCH) AS MATCHES_SEARCH
                  FROM KEYED_ROWS
                 GROUP BY GROUP_ID
            ), GROUP_RECIPIENTS AS
            (
                SELECT DISTINCT GROUP_ID, TRIM(RECIPIENT_ADDRESS) AS ADDRESS
                  FROM KEYED_ROWS
                 WHERE TRIM(RECIPIENT_ADDRESS) IS NOT NULL
            ), ADDRESS_DATA AS
            (
                SELECT GROUP_ID, COUNT(*) AS ADDRESS_COUNT,
                       XMLCAST(XMLAGG(XMLELEMENT("a", ADDRESS || CHR(10))
                           ORDER BY ADDRESS) AS CLOB) AS RECIPIENT_ADDRESS
                  FROM GROUP_RECIPIENTS
                 GROUP BY GROUP_ID
            ), RESULT_DATA AS
            (
                SELECT COUNT(*) OVER () AS SUMRECORD,
                       ROW_NUMBER() OVER (ORDER BY H.EXPORTED_AT DESC, H.ID DESC) AS RNUM,
                       H.ID, H.OUTBOX_ORACLE_ID, H.OUTBOX_ADDRESS_ORACLE_ID,
                       H.ATTACH, H.CONTENT, H.FROM_ADDRESS, A.RECIPIENT_ADDRESS,
                       NVL(A.ADDRESS_COUNT, 0) AS ADDRESS_COUNT, G.SEND_COUNT,
                       H.PRIORITY, H.SUBJECT, H.OUTBOX_TIME, H.TPL_FILE_NAME,
                       H.SEND_STATUS, H.EXPORTED_AT, V_MAX_ID AS SNAPSHOT_MAX_ID
                  FROM GROUP_STATS G
                  JOIN KEYED_ROWS H ON H.ID = G.GROUP_ID
                  LEFT JOIN ADDRESS_DATA A ON A.GROUP_ID = G.GROUP_ID
                 WHERE G.MATCHES_SEARCH = 1
            )
            SELECT * FROM RESULT_DATA
             WHERE RNUM BETWEEN V_FIRST_ROW AND V_LAST_ROW
             ORDER BY RNUM;
    END GET_PAGE;
END SEND_AMHS_GROUP_PKG;
/

-- Kiem tra sau khi chay: phai co PACKAGE va PACKAGE BODY deu VALID, khong co ERROR.
SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME = 'SEND_AMHS_GROUP_PKG'
 ORDER BY OBJECT_TYPE;

SELECT LINE, POSITION, TEXT
  FROM USER_ERRORS
 WHERE NAME = 'SEND_AMHS_GROUP_PKG'
 ORDER BY SEQUENCE;
