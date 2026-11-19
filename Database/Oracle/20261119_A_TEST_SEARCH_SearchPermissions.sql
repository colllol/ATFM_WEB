-- A_TEST_SEARCH.SearchPermissions - truy van hien tai cua SearchExtension.aspx.cs.
-- KHONG CREATE OR REPLACE ca package vi se lam mat cac thu tuc dang co.
-- Sao luu SPEC/BODY ATFM.A_TEST_SEARCH truoc khi them hai doan duoi day.
-- Day la cac doan de ghep vao package, KHONG chay PROCEDURE doc lap.
-- Chua tu dong trien khai Oracle; chi SELECT, khong DML/COMMIT.
--
-- 1) Them declaration vao PACKAGE SPEC, truoc END A_TEST_SEARCH:
/*
PROCEDURE SearchPermissions
(
    P_FLIGHTNBR       IN VARCHAR2 DEFAULT NULL,
    P_FROM_AIRP       IN VARCHAR2 DEFAULT NULL,
    P_TO_AIRP         IN VARCHAR2 DEFAULT NULL,
    P_CRAFT           IN VARCHAR2 DEFAULT NULL,
    P_VIA             IN VARCHAR2 DEFAULT NULL,
    P_FROM_FLIGHTDATE IN VARCHAR2 DEFAULT NULL,
    P_TO_FLIGHTDATE   IN VARCHAR2 DEFAULT NULL,
    P_FROM_ETD        IN VARCHAR2 DEFAULT NULL,
    P_TO_ETD          IN VARCHAR2 DEFAULT NULL,
    P_FROM_ETA        IN VARCHAR2 DEFAULT NULL,
    P_TO_ETA          IN VARCHAR2 DEFAULT NULL,
    P_FLIGHT_TYPE     IN VARCHAR2 DEFAULT NULL,
    P_PERMTYPE        IN VARCHAR2 DEFAULT NULL,
    P_PURPOSE         IN VARCHAR2 DEFAULT NULL,
    P_REMARK          IN VARCHAR2 DEFAULT NULL,
    P_PAGE_SIZE       IN NUMBER DEFAULT 500,
    P_PAGE_INDEX      IN NUMBER DEFAULT 0,
    P_OUT_CURSOR     OUT T_CURSOR
);
*/

-- 2) Them implementation vao PACKAGE BODY, truoc END A_TEST_SEARCH:
/*
PROCEDURE SearchPermissions
(
    P_FLIGHTNBR       IN VARCHAR2 DEFAULT NULL,
    P_FROM_AIRP       IN VARCHAR2 DEFAULT NULL,
    P_TO_AIRP         IN VARCHAR2 DEFAULT NULL,
    P_CRAFT           IN VARCHAR2 DEFAULT NULL,
    P_VIA             IN VARCHAR2 DEFAULT NULL,
    P_FROM_FLIGHTDATE IN VARCHAR2 DEFAULT NULL,
    P_TO_FLIGHTDATE   IN VARCHAR2 DEFAULT NULL,
    P_FROM_ETD        IN VARCHAR2 DEFAULT NULL,
    P_TO_ETD          IN VARCHAR2 DEFAULT NULL,
    P_FROM_ETA        IN VARCHAR2 DEFAULT NULL,
    P_TO_ETA          IN VARCHAR2 DEFAULT NULL,
    P_FLIGHT_TYPE     IN VARCHAR2 DEFAULT NULL,
    P_PERMTYPE        IN VARCHAR2 DEFAULT NULL,
    P_PURPOSE         IN VARCHAR2 DEFAULT NULL,
    P_REMARK          IN VARCHAR2 DEFAULT NULL,
    P_PAGE_SIZE       IN NUMBER DEFAULT 500,
    P_PAGE_INDEX      IN NUMBER DEFAULT 0,
    P_OUT_CURSOR     OUT T_CURSOR
)
IS
    V_FLIGHTNBR VARCHAR2(32767) := UPPER(TRIM(P_FLIGHTNBR));
    V_FROM_AIRP VARCHAR2(32767) := UPPER(TRIM(P_FROM_AIRP));
    V_TO_AIRP VARCHAR2(32767) := UPPER(TRIM(P_TO_AIRP));
    V_CRAFT VARCHAR2(32767) := UPPER(TRIM(P_CRAFT));
    V_VIA VARCHAR2(32767) := UPPER(TRIM(P_VIA));
    V_FLIGHT_TYPE VARCHAR2(32767) := UPPER(TRIM(P_FLIGHT_TYPE));
    V_PERMTYPE VARCHAR2(32767) := UPPER(TRIM(P_PERMTYPE));
    V_PURPOSE VARCHAR2(32767) := UPPER(TRIM(P_PURPOSE));
    V_REMARK VARCHAR2(32767) := UPPER(TRIM(P_REMARK));
    V_FROM_FLIGHTDATE DATE;
    V_TO_FLIGHTDATE DATE;
    V_FROM_ETD VARCHAR2(4);
    V_TO_ETD VARCHAR2(4);
    V_FROM_ETA VARCHAR2(4);
    V_TO_ETA VARCHAR2(4);
    V_USE_ETD_FILTER PLS_INTEGER;
    V_USE_ETA_FILTER PLS_INTEGER;
    V_PAGE_SIZE PLS_INTEGER;
    V_PAGE_INDEX NUMBER;
    V_FIRST_ROW NUMBER;
    V_LAST_ROW NUMBER;

    FUNCTION PARSE_OPTIONAL_DATE(P_VALUE VARCHAR2) RETURN DATE
    IS
        V_RAW VARCHAR2(32767) := TRIM(P_VALUE);
    BEGIN
        IF V_RAW IS NULL THEN RETURN NULL; END IF;
        IF REGEXP_LIKE(V_RAW, '^[0-9]{2}-[0-9]{2}-[0-9]{4}$') THEN
            RETURN TO_DATE(V_RAW, 'FXDD-MM-YYYY');
        ELSIF REGEXP_LIKE(V_RAW, '^[0-9]{2}/[0-9]{2}/[0-9]{4}$') THEN
            RETURN TO_DATE(V_RAW, 'FXDD/MM/YYYY');
        ELSIF REGEXP_LIKE(V_RAW, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') THEN
            RETURN TO_DATE(V_RAW, 'FXYYYY-MM-DD');
        END IF;
        RAISE_APPLICATION_ERROR(-20071, 'FLIGHT DATE phai la ngay hop le theo DD-MM-YYYY');
    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20071, 'FLIGHT DATE phai la ngay hop le theo DD-MM-YYYY');
    END PARSE_OPTIONAL_DATE;

    FUNCTION PARSE_OPTIONAL_TIME(P_VALUE VARCHAR2, P_LABEL VARCHAR2) RETURN VARCHAR2
    IS
        V_RAW VARCHAR2(32767) := TRIM(P_VALUE);
    BEGIN
        IF V_RAW IS NULL THEN RETURN NULL; END IF;
        IF NOT REGEXP_LIKE(V_RAW, '^([01][0-9]|2[0-3]):?[0-5][0-9]$') THEN
            RAISE_APPLICATION_ERROR(-20072, P_LABEL || ' phai la HHmm/HH:mm tu 0000 den 2359');
        END IF;
        RETURN REPLACE(V_RAW, ':', '');
    END PARSE_OPTIONAL_TIME;
BEGIN
    V_FROM_FLIGHTDATE := PARSE_OPTIONAL_DATE(P_FROM_FLIGHTDATE);
    V_TO_FLIGHTDATE := PARSE_OPTIONAL_DATE(P_TO_FLIGHTDATE);
    IF V_FROM_FLIGHTDATE > V_TO_FLIGHTDATE THEN
        RAISE_APPLICATION_ERROR(-20073, 'Tu ngay FLIGHT DATE khong duoc lon hon Den ngay');
    END IF;
    V_FROM_ETD := PARSE_OPTIONAL_TIME(P_FROM_ETD, 'Tu gio ETD');
    V_TO_ETD := PARSE_OPTIONAL_TIME(P_TO_ETD, 'Den gio ETD');
    V_FROM_ETA := PARSE_OPTIONAL_TIME(P_FROM_ETA, 'Tu gio ETA');
    V_TO_ETA := PARSE_OPTIONAL_TIME(P_TO_ETA, 'Den gio ETA');
    V_USE_ETD_FILTER := CASE WHEN V_FROM_ETD IS NOT NULL OR V_TO_ETD IS NOT NULL THEN 1 ELSE 0 END;
    V_USE_ETA_FILTER := CASE WHEN V_FROM_ETA IS NOT NULL OR V_TO_ETA IS NOT NULL THEN 1 ELSE 0 END;
    V_FROM_ETD := NVL(V_FROM_ETD, '0000');
    V_TO_ETD := NVL(V_TO_ETD, '2359');
    V_FROM_ETA := NVL(V_FROM_ETA, '0000');
    V_TO_ETA := NVL(V_TO_ETA, '2359');
    IF V_FROM_ETD > V_TO_ETD OR V_FROM_ETA > V_TO_ETA THEN
        RAISE_APPLICATION_ERROR(-20074, 'Tu gio ETD/ETA khong duoc lon hon Den gio');
    END IF;
    V_PAGE_SIZE := CASE WHEN NVL(P_PAGE_SIZE, 0) <= 0 THEN 500
                       ELSE LEAST(GREATEST(TRUNC(P_PAGE_SIZE), 1), 1000) END;
    V_PAGE_INDEX := GREATEST(TRUNC(NVL(P_PAGE_INDEX, 0)), 0);
    V_FIRST_ROW := V_PAGE_INDEX * V_PAGE_SIZE + 1;
    V_LAST_ROW := V_FIRST_ROW + V_PAGE_SIZE - 1;

    -- BEGIN QUERY: giu nguyen SELECT/loc/sap xep/phan trang tu C#,
    -- chi thay ten bind bang bien PL/SQL.
    OPEN P_OUT_CURSOR FOR
        SELECT RNUM, RECORD_SUM, SOURCE_TYPE, PERM_ID, PERMNBR_ID, PERMDATE,
               DAYLY, VALIDDATE, VALIDDATEPER, FLIGHTNBR,
               FROM_AIRP, TO_AIRP, ETD, ETA, PERMTYPE, FTYPE,
               OPER_ID, PURPOSE_ID, CRAFT, VIA, REMARK
        FROM
        (
            SELECT ROW_NUMBER() OVER
                   (
                       ORDER BY candidates.PERMDATE DESC,
                                candidates.PERM_ID DESC,
                                candidates.DETAIL_ID DESC
                   ) RNUM,
                   COUNT(*) OVER () RECORD_SUM,
                   candidates.SOURCE_TYPE,
                   candidates.PERM_ID,
                   candidates.PERMNBR_ID,
                   candidates.PERMDATE,
                   candidates.DAYLY,
                   candidates.VALIDDATE,
                   candidates.VALIDDATEPER,
                   candidates.FLIGHTNBR,
                   candidates.FROM_AIRP,
                   candidates.TO_AIRP,
                   candidates.ETD,
                    candidates.ETA,
                   candidates.PERMTYPE,
                   candidates.FTYPE,
                   candidates.OPER_ID,
                   candidates.PURPOSE_ID,
                   candidates.CRAFT,
                   candidates.VIA,
                   candidates.REMARK
            FROM
            (
            SELECT 'SC' SOURCE_TYPE,
                   m.PERM_ID,
                   d.ID DETAIL_ID,
                   NVL(TRIM(m.PERMNBR_ID), TRIM(m.PERMNBR)) PERMNBR_ID,
                   TO_CHAR(m.PERMDATE, 'YYYY-MM-DD') PERMDATE,
                   CASE WHEN NVL(TRIM(TO_CHAR(d.DAY1)), '0') = '0' THEN '.' ELSE '1' END ||
                   CASE WHEN NVL(TRIM(TO_CHAR(d.DAY2)), '0') = '0' THEN '.' ELSE '2' END ||
                   CASE WHEN NVL(TRIM(TO_CHAR(d.DAY3)), '0') = '0' THEN '.' ELSE '3' END ||
                   CASE WHEN NVL(TRIM(TO_CHAR(d.DAY4)), '0') = '0' THEN '.' ELSE '4' END ||
                   CASE WHEN NVL(TRIM(TO_CHAR(d.DAY5)), '0') = '0' THEN '.' ELSE '5' END ||
                   CASE WHEN NVL(TRIM(TO_CHAR(d.DAY6)), '0') = '0' THEN '.' ELSE '6' END ||
                   CASE WHEN NVL(TRIM(TO_CHAR(d.DAY7)), '0') = '0' THEN '.' ELSE '7' END DAYLY,
                   NVL(TRIM(TO_CHAR(m.VALIDHOURS)), '') VALIDDATE,
                   TO_CHAR(d.BEGINDATE, 'DD-MM-YYYY') || '->' ||
                       TO_CHAR(d.ENDDATE, 'DD-MM-YYYY') VALIDDATEPER,
                   TRIM(d.FLIGHTNBR) FLIGHTNBR,
                   TRIM(d.FROM_AIRP) FROM_AIRP,
                   TRIM(d.TO_AIRP) TO_AIRP,
                   TRIM(d.ETD) ETD,
                    TRIM(d.ETA) ETA,
                   TRIM(m.PERMTYPE) PERMTYPE,
                   TRIM(m.FLIGHTTYPE) FTYPE,
                   TRIM(m.OPER_ID) OPER_ID,
                   TRIM(d.PURPOSE_ID) PURPOSE_ID,
                   TRIM(c.MA) CRAFT,
                   TRIM(d.VIA) VIA,
                   TRIM(d.REMARK) REMARK
            FROM T_PERMMASTER_SC m
            JOIN T_PERMDETAIL_SC d ON d.PERM_ID = m.PERM_ID
            LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = d.CRAFT_ID
            WHERE m.ISACCEPT = 1
              AND (V_FLIGHTNBR IS NULL OR UPPER(TRIM(d.FLIGHTNBR)) LIKE '%' || V_FLIGHTNBR || '%')
              AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
              AND (V_TO_AIRP IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
              AND (V_CRAFT IS NULL OR UPPER(TRIM(c.MA)) LIKE '%' || V_CRAFT || '%')
              AND (V_VIA IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || V_VIA || '%')
              AND
              (
                  V_USE_ETD_FILTER = 0
                  OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN V_FROM_ETD AND V_TO_ETD
              )
              AND
              (
                  V_USE_ETA_FILTER = 0
                  OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN V_FROM_ETA AND V_TO_ETA
              )
              AND (V_FLIGHT_TYPE IS NULL OR UPPER(TRIM(m.FLIGHTTYPE)) = V_FLIGHT_TYPE)
              AND (V_PERMTYPE IS NULL OR UPPER(TRIM(m.PERMTYPE)) = V_PERMTYPE)
              AND (V_PURPOSE IS NULL OR UPPER(TRIM(d.PURPOSE_ID)) = V_PURPOSE)
              AND (V_REMARK IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || V_REMARK || '%')
              AND
              (
                  (V_FROM_FLIGHTDATE IS NULL AND V_TO_FLIGHTDATE IS NULL)
                  OR
                  (
                      GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))
                          <= LEAST(NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))),
                                   TRUNC(NVL(d.ENDDATE, d.BEGINDATE)))
                      AND
                      (
                          (NVL(TRIM(TO_CHAR(d.DAY1)), '0') <> '0' AND
                           GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                           MOD(1 - (TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                    TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                               <= LEAST(NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                          OR (NVL(TRIM(TO_CHAR(d.DAY2)), '0') <> '0' AND
                           GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                           MOD(2 - (TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                    TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                               <= LEAST(NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                          OR (NVL(TRIM(TO_CHAR(d.DAY3)), '0') <> '0' AND
                           GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                           MOD(3 - (TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                    TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                               <= LEAST(NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                          OR (NVL(TRIM(TO_CHAR(d.DAY4)), '0') <> '0' AND
                           GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                           MOD(4 - (TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                    TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                               <= LEAST(NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                          OR (NVL(TRIM(TO_CHAR(d.DAY5)), '0') <> '0' AND
                           GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                           MOD(5 - (TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                    TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                               <= LEAST(NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                          OR (NVL(TRIM(TO_CHAR(d.DAY6)), '0') <> '0' AND
                           GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                           MOD(6 - (TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                    TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                               <= LEAST(NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                          OR (NVL(TRIM(TO_CHAR(d.DAY7)), '0') <> '0' AND
                           GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                           MOD(7 - (TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                    TRUNC(GREATEST(NVL(V_FROM_FLIGHTDATE, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                               <= LEAST(NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                      )
                  )
              )
            UNION ALL

            SELECT 'NO' SOURCE_TYPE,
                   m.PERM_ID,
                   d.ID DETAIL_ID,
                   NVL(TRIM(m.PERMNBR_ID), TRIM(m.PERMNBR)) PERMNBR_ID,
                   TO_CHAR(m.PERMDATE, 'YYYY-MM-DD') PERMDATE,
                   NVL(TRIM(d.DAYSFLIGHT), '') DAYLY,
                   --NVL(TRIM(TO_CHAR(m.VALIDHOURS)), '') VALIDDATE,
                   --CASE
                      -- WHEN d.MAX_DATE IS NOT NULL THEN
                          -- TO_CHAR(d.MAX_DATE, 'DD-MM-YYYY') || '->' ||
                          -- TO_CHAR(d.MAX_DATE, 'DD-MM-YYYY')
                       --ELSE ''
                   --END VALIDDATEPER,
                   NVL(TRIM(d.DAYSFLIGHT), '') VALIDDATE,
                   NVL(TRIM(d.DAYSFLIGHT), '') VALIDDATEPER,
                   TRIM(d.FLIGHTNBR) FLIGHTNBR,
                   TRIM(d.FROM_AIRP) FROM_AIRP,
                   TRIM(d.TO_AIRP) TO_AIRP,
                   TRIM(d.ETD) ETD,
                    TRIM(d.ETA) ETA,
                   TRIM(m.PERMTYPE) PERMTYPE,
                   TRIM(m.FLIGHTTYPE) FTYPE,
                   TRIM(m.OPER_ID) OPER_ID,
                   TRIM(d.PURPOSE_ID) PURPOSE_ID,
                   TRIM(c.MA) CRAFT,
                   TRIM(d.VIA) VIA,
                   TRIM(d.REMARK) REMARK
            FROM T_PERMMASTER_NO m
            JOIN T_PERMDETAIL_NO d ON d.PERM_ID = m.PERM_ID
            LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = d.CRAFT_ID
            WHERE m.ISACCEPT = 1
              AND (V_FLIGHTNBR IS NULL OR UPPER(TRIM(d.FLIGHTNBR)) LIKE '%' || V_FLIGHTNBR || '%')
              AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
              AND (V_TO_AIRP IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
              AND (V_CRAFT IS NULL OR UPPER(TRIM(c.MA)) LIKE '%' || V_CRAFT || '%')
              AND (V_VIA IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || V_VIA || '%')
              AND
              (
                  V_USE_ETD_FILTER = 0
                  OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN V_FROM_ETD AND V_TO_ETD
              )
              AND
              (
                  V_USE_ETA_FILTER = 0
                  OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN V_FROM_ETA AND V_TO_ETA
              )
              AND (V_FLIGHT_TYPE IS NULL OR UPPER(TRIM(m.FLIGHTTYPE)) = V_FLIGHT_TYPE)
              AND (V_PERMTYPE IS NULL OR UPPER(TRIM(m.PERMTYPE)) = V_PERMTYPE)
              AND (V_PURPOSE IS NULL OR UPPER(TRIM(d.PURPOSE_ID)) = V_PURPOSE)
              AND (V_REMARK IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || V_REMARK || '%')
              AND
              (
                  (V_FROM_FLIGHTDATE IS NULL AND V_TO_FLIGHTDATE IS NULL)
                  OR TRUNC(NVL(d.MAX_DATE, m.PERMDATE))
                      BETWEEN NVL(V_FROM_FLIGHTDATE, TRUNC(NVL(d.MAX_DATE, m.PERMDATE)))
                          AND NVL(V_TO_FLIGHTDATE, TRUNC(NVL(d.MAX_DATE, m.PERMDATE)))
              )
            ) candidates
        ) filtered
        WHERE filtered.RNUM BETWEEN V_FIRST_ROW AND V_LAST_ROW
        ORDER BY filtered.RNUM;
END SearchPermissions;
*/

-- 3) API PUT api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=SearchPermissions
-- JSON gui truc tiep 17 tham so IN theo declaration (khong boc trong "request").
-- P_PAGE_INDEX bat dau tu 0; P_PAGE_SIZE mac dinh 500, toi da 1000.
-- Ngay: DD-MM-YYYY, DD/MM/YYYY hoac YYYY-MM-DD. Gio: HHmm hoac HH:mm.
-- ListValue tra cac cot cu; RECORD_SUM la tong truoc phan trang.
-- JavaScript dung RECORD_SUM cua dong dau; danh sach rong co tong = 0 nhu C#.
-- Giu logic ngay SC theo BEGINDATE/ENDDATE va DAY1..DAY7, NO theo MAX_DATE/PERMDATE.
-- Chi lay phep co m.ISACCEPT = 1 tren ca T_PERMMASTER_SC va T_PERMMASTER_NO;
-- ISACCEPT = 0/NULL bi loai truoc khi tinh RECORD_SUM va phan trang.
-- Khong sua logic DAYSFLIGHT/VALIDDATE/VALIDDATEPER hoac bo loc cu.
-- Luu y: giu nguyen MOD(day - ISO_weekday, 7) cua SQL cu, ke ca ket qua am;
-- viec sua cach loc thu trong tuan neu can la thay doi nghiep vu rieng.
-- Compile SPEC/BODY va kiem tra khong con loi truoc khi copy SearchExtension.aspx.
SELECT NAME, TYPE, LINE, POSITION, TEXT
FROM USER_ERRORS
WHERE NAME = 'A_TEST_SEARCH'
ORDER BY TYPE, SEQUENCE;
