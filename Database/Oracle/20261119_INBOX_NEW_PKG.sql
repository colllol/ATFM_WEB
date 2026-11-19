-- InboxNew.aspx: query-only package for the existing ApiExtension/ExcuteTable API.
-- Run as ATFM using Run Script (SQL*Plus/SQLcl/DBeaver script mode).
-- No changes to MESSAGE_PKG, tables, messages, C# or DLLs.
-- Deploy this package before InboxNew.aspx / InboxNew.js.
-- Current-month search reads live data only. Historical ranges also read
-- T_RECEIVE_LOGFILE before the current month, including cross-month searches.

CREATE OR REPLACE PACKAGE ATFM.INBOX_NEW_PKG AS
    TYPE T_CURSOR IS REF CURSOR;
    PROCEDURE SearchInbox(
        P_FROMDATE IN VARCHAR2, P_TODATE IN VARCHAR2,
        P_CALLSIGN IN VARCHAR2, P_FROM_AIRP IN VARCHAR2,
        P_TO_AIRP IN VARCHAR2, P_LETTER_TYPE IN VARCHAR2,
        P_START IN NUMBER, P_END IN NUMBER, P_OUT OUT T_CURSOR);
    PROCEDURE LatestInbox(P_OUT OUT T_CURSOR);
    PROCEDURE GetInboxDetail(P_ID IN NUMBER, P_SOURCE IN VARCHAR2, P_OUT OUT T_CURSOR);
END INBOX_NEW_PKG;
/

CREATE OR REPLACE PACKAGE BODY ATFM.INBOX_NEW_PKG AS
    PROCEDURE SearchInbox(
        P_FROMDATE IN VARCHAR2, P_TODATE IN VARCHAR2,
        P_CALLSIGN IN VARCHAR2, P_FROM_AIRP IN VARCHAR2,
        P_TO_AIRP IN VARCHAR2, P_LETTER_TYPE IN VARCHAR2,
        P_START IN NUMBER, P_END IN NUMBER, P_OUT OUT T_CURSOR)
    IS
        V_FROM_DATE DATE;
        V_TO_DATE DATE;
        V_MONTH_START DATE := TRUNC(SYSDATE, 'MM');
        V_CALLSIGN VARCHAR2(100) := UPPER(TRIM(P_CALLSIGN));
        V_FROM_AIRP VARCHAR2(100) := UPPER(TRIM(P_FROM_AIRP));
        V_TO_AIRP VARCHAR2(100) := UPPER(TRIM(P_TO_AIRP));
        V_LETTER_TYPE VARCHAR2(100) := UPPER(TRIM(P_LETTER_TYPE));
        V_START NUMBER := NVL(P_START, 1);
        V_END NUMBER := NVL(P_END, 100);
        FUNCTION ParseDate(P_VALUE VARCHAR2) RETURN DATE IS
        BEGIN
            IF P_VALUE IS NULL OR NOT REGEXP_LIKE(P_VALUE, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') THEN
                RAISE_APPLICATION_ERROR(-20081, 'Ngay phai theo dinh dang YYYY-MM-DD');
            END IF;
            RETURN TO_DATE(P_VALUE, 'FXYYYY-MM-DD');
        EXCEPTION WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20081, 'Ngay khong hop le, yeu cau YYYY-MM-DD');
        END ParseDate;
    BEGIN
        V_FROM_DATE := ParseDate(TRIM(P_FROMDATE));
        V_TO_DATE := ParseDate(TRIM(P_TODATE)) + 1;
        IF V_FROM_DATE >= V_TO_DATE THEN
            RAISE_APPLICATION_ERROR(-20082, 'Tu ngay khong duoc lon hon Den ngay');
        END IF;
        IF V_START < 1 OR V_END < V_START OR V_END - V_START >= 1000
            OR V_START <> TRUNC(V_START) OR V_END <> TRUNC(V_END) THEN
            RAISE_APPLICATION_ERROR(-20083, 'Khoang dong khong hop le, toi da 1000 dong');
        END IF;
        IF V_CALLSIGN IS NOT NULL AND NOT REGEXP_LIKE(V_CALLSIGN, '^[A-Z0-9]{1,30}$') THEN
            RAISE_APPLICATION_ERROR(-20084, 'CALLSIGN chi nhan chu va so, toi da 30 ky tu');
        END IF;
        IF (V_FROM_AIRP IS NOT NULL AND NOT REGEXP_LIKE(V_FROM_AIRP, '^[A-Z]{4}$'))
            OR (V_TO_AIRP IS NOT NULL AND NOT REGEXP_LIKE(V_TO_AIRP, '^[A-Z]{4}$')) THEN
            RAISE_APPLICATION_ERROR(-20085, 'Ma san bay phai gom 4 chu cai');
        END IF;
        IF V_LETTER_TYPE = '--' THEN V_LETTER_TYPE := NULL; END IF;
        IF V_LETTER_TYPE IS NOT NULL AND V_LETTER_TYPE NOT IN ('FPL','DEP','DLA','CHG','CNL','ARR') THEN
            RAISE_APPLICATION_ERROR(-20086, 'Loai dien van khong hop le');
        END IF;

        OPEN P_OUT FOR
            WITH date_rows AS (
                SELECT r.ID, r.NBR, r.LETTERNBR_PK, r.CONTENT, 'LIVE' SOURCE_STORE, 0 SOURCE_ORDER
                FROM T_RECEIVE_LOG r
                WHERE r.LETTERNBR_PK >= V_FROM_DATE AND r.LETTERNBR_PK < V_TO_DATE
                UNION ALL
                SELECT r.ID, r.NBR, r.LETTERNBR_PK, r.CONTENT, 'ARCHIVE' SOURCE_STORE, 1 SOURCE_ORDER
                FROM T_RECEIVE_LOGFILE r
                WHERE V_FROM_DATE < V_MONTH_START
                  AND r.LETTERNBR_PK >= V_FROM_DATE
                  AND r.LETTERNBR_PK < LEAST(V_TO_DATE, V_MONTH_START)
            ), source_versions AS (
                -- Suppress only identical copies of the same message across sources.
                SELECT d.*, ROW_NUMBER() OVER (
                    PARTITION BY ID, LETTERNBR_PK, NBR, CONTENT ORDER BY SOURCE_ORDER) SOURCE_RN
                FROM date_rows d
            ), messages AS (
                SELECT d.*, REGEXP_REPLACE(REGEXP_SUBSTR(UPPER(CONTENT),
                    '\((FPL|DEP|DLA|CHG|CNL|ARR)[[:space:]]*-[^)]*', 1, 1, 'n'),
                    '[[:space:]]', '') ICAO_MESSAGE
                FROM source_versions d WHERE SOURCE_RN = 1
            ), message_fields AS (
                SELECT m.*,
                    REGEXP_SUBSTR(ICAO_MESSAGE, '^\(([A-Z]{3})-', 1, 1, 'c', 1) LETTER_TYPE,
                    REGEXP_SUBSTR(ICAO_MESSAGE, '^\([A-Z]{3}-([A-Z0-9]+)(/[^-]*)?-', 1, 1, 'c', 1) CALLSIGN,
                    SUBSTR(REGEXP_SUBSTR(ICAO_MESSAGE, '[^-]+', 1,
                        CASE WHEN ICAO_MESSAGE LIKE '(FPL-%' THEN 6 ELSE 3 END), 1, 4) FROM_AIRP,
                    SUBSTR(REGEXP_SUBSTR(ICAO_MESSAGE, '[^-]+', 1,
                        CASE WHEN ICAO_MESSAGE LIKE '(FPL-%' THEN 8 ELSE 4 END), 1, 4) TO_AIRP
                FROM messages m
            ), filtered AS (
                SELECT f.* FROM message_fields f
                WHERE (V_CALLSIGN IS NULL OR INSTR(CALLSIGN, V_CALLSIGN) > 0)
                  AND (V_FROM_AIRP IS NULL OR FROM_AIRP = V_FROM_AIRP)
                  AND (V_TO_AIRP IS NULL OR TO_AIRP = V_TO_AIRP)
                  AND (V_LETTER_TYPE IS NULL OR LETTER_TYPE = V_LETTER_TYPE)
            ), numbered AS (
                SELECT f.*, ROW_NUMBER() OVER (
                    ORDER BY LETTERNBR_PK DESC, ID DESC, SOURCE_ORDER, NBR) RN,
                    COUNT(*) OVER () TOTAL_RECORDS
                FROM filtered f
            )
            SELECT TO_CHAR(ID) ID, NBR, 'DVKL' TYPE, LETTERNBR_PK, SOURCE_STORE,
                   CALLSIGN, FROM_AIRP, TO_AIRP, LETTER_TYPE, TOTAL_RECORDS
            FROM numbered WHERE RN BETWEEN V_START AND V_END ORDER BY RN;
    END SearchInbox;

    PROCEDURE LatestInbox(P_OUT OUT T_CURSOR) IS
    BEGIN
        -- No date, airport, callsign or type filter: monitor the live receiver.
        OPEN P_OUT FOR
            SELECT NBR, LETTERNBR_PK, TO_CHAR(ID) ID FROM (
                SELECT r.NBR, r.LETTERNBR_PK, r.ID FROM T_RECEIVE_LOG r
                ORDER BY r.LETTERNBR_PK DESC, r.ID DESC
            ) WHERE ROWNUM = 1;
    END LatestInbox;

    PROCEDURE GetInboxDetail(P_ID IN NUMBER, P_SOURCE IN VARCHAR2, P_OUT OUT T_CURSOR) IS
        V_SOURCE VARCHAR2(100) := UPPER(TRIM(P_SOURCE));
    BEGIN
        IF P_ID IS NULL OR P_ID <= 0 OR P_ID <> TRUNC(P_ID) THEN
            RAISE_APPLICATION_ERROR(-20087, 'ID dien van khong hop le');
        END IF;
        IF V_SOURCE = 'LIVE' THEN
            OPEN P_OUT FOR SELECT LETTERNBR_PK, NBR, CONTENT, FROM_PL, TO_CHAR(ID) ID, ORIGIN
                FROM T_RECEIVE_LOG WHERE ID = P_ID;
        ELSIF V_SOURCE = 'ARCHIVE' THEN
            OPEN P_OUT FOR SELECT LETTERNBR_PK, NBR, CONTENT, FROM_PL, TO_CHAR(ID) ID, ORIGIN
                FROM T_RECEIVE_LOGFILE WHERE ID = P_ID;
        ELSE
            RAISE_APPLICATION_ERROR(-20088, 'Nguon dien van khong hop le');
        END IF;
    END GetInboxDetail;
END INBOX_NEW_PKG;
/

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS FROM USER_OBJECTS
WHERE OBJECT_NAME = 'INBOX_NEW_PKG' ORDER BY OBJECT_TYPE;
SELECT NAME, TYPE, LINE, POSITION, TEXT FROM USER_ERRORS
WHERE NAME = 'INBOX_NEW_PKG' ORDER BY TYPE, SEQUENCE;
