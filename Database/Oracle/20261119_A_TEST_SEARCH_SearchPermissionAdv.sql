-- Them SPEC/BODY vao ATFM.A_TEST_SEARCH hien co; KHONG ghi de ca package.
-- Sao luu package truoc khi sua; chua tu dong trien khai Oracle.
-- Giu truy van SearchPermissionAdv.aspx.cs / SearchPermissionAdvExport.ashx.cs,
-- chi doi bind thanh bien va bo sung ISACCEPT=1 theo yeu cau cho ca SC/NO.
-- Mot thu tuc, ba che do SEARCH / DETAIL / EXPORT, chi SELECT.
-- DETAIL/EXPORT tra ISACCEPT tu master SC/NO thay cho STATUS cua detail.

-- 1) Them vao PACKAGE SPEC, truoc END A_TEST_SEARCH:
/*
PROCEDURE SearchPermissionAdv
(
    P_MODE                 IN VARCHAR2 DEFAULT 'SEARCH',
    P_FROM_PERMISSION_DATE IN VARCHAR2 DEFAULT NULL,
    P_TO_PERMISSION_DATE   IN VARCHAR2 DEFAULT NULL,
    P_FROM_TIME            IN VARCHAR2 DEFAULT NULL,
    P_TO_TIME              IN VARCHAR2 DEFAULT NULL,
    P_FROM_AIRP            IN VARCHAR2 DEFAULT NULL,
    P_TO_AIRP              IN VARCHAR2 DEFAULT NULL,
    P_VIA                  IN VARCHAR2 DEFAULT NULL,
    P_REMARK               IN VARCHAR2 DEFAULT NULL,
    P_SOURCE_TYPE          IN VARCHAR2 DEFAULT NULL,
    P_PERM_ID              IN NUMBER DEFAULT NULL,
    P_PERMNBR              IN VARCHAR2 DEFAULT NULL,
    P_AUTHOR               IN VARCHAR2 DEFAULT NULL,
    P_PTYPE                IN VARCHAR2 DEFAULT NULL,
    P_FTYPE                IN VARCHAR2 DEFAULT NULL,
    P_NUMBER               IN VARCHAR2 DEFAULT NULL,
    P_VERSION              IN VARCHAR2 DEFAULT NULL,
    P_MASTER_DATE          IN VARCHAR2 DEFAULT NULL,
    P_OPER                 IN VARCHAR2 DEFAULT NULL,
    P_OUT_CURSOR           OUT T_CURSOR
);
*/

-- 2) Them vao PACKAGE BODY, truoc END A_TEST_SEARCH:
/*
PROCEDURE SearchPermissionAdv
(
    P_MODE                 IN VARCHAR2 DEFAULT 'SEARCH',
    P_FROM_PERMISSION_DATE IN VARCHAR2 DEFAULT NULL,
    P_TO_PERMISSION_DATE   IN VARCHAR2 DEFAULT NULL,
    P_FROM_TIME            IN VARCHAR2 DEFAULT NULL,
    P_TO_TIME              IN VARCHAR2 DEFAULT NULL,
    P_FROM_AIRP            IN VARCHAR2 DEFAULT NULL,
    P_TO_AIRP              IN VARCHAR2 DEFAULT NULL,
    P_VIA                  IN VARCHAR2 DEFAULT NULL,
    P_REMARK               IN VARCHAR2 DEFAULT NULL,
    P_SOURCE_TYPE          IN VARCHAR2 DEFAULT NULL,
    P_PERM_ID              IN NUMBER DEFAULT NULL,
    P_PERMNBR              IN VARCHAR2 DEFAULT NULL,
    P_AUTHOR               IN VARCHAR2 DEFAULT NULL,
    P_PTYPE                IN VARCHAR2 DEFAULT NULL,
    P_FTYPE                IN VARCHAR2 DEFAULT NULL,
    P_NUMBER               IN VARCHAR2 DEFAULT NULL,
    P_VERSION              IN VARCHAR2 DEFAULT NULL,
    P_MASTER_DATE          IN VARCHAR2 DEFAULT NULL,
    P_OPER                 IN VARCHAR2 DEFAULT NULL,
    P_OUT_CURSOR           OUT T_CURSOR
)
IS
    V_MODE VARCHAR2(30) := NVL(UPPER(TRIM(P_MODE)), 'SEARCH');
    V_SOURCE_TYPE VARCHAR2(30) := UPPER(TRIM(P_SOURCE_TYPE));
    V_PERM_ID NUMBER := P_PERM_ID;
    V_SELECTED_DATE DATE;
    V_NEXT_DATE DATE;
    V_USE_TIME_FILTER PLS_INTEGER;
    V_USE_DETAIL_FILTER PLS_INTEGER;
    V_FROM_HHMM VARCHAR2(4);
    V_TO_HHMM VARCHAR2(4);
    V_FROM_AIRP VARCHAR2(32767) := UPPER(TRIM(P_FROM_AIRP));
    V_TO_AIRP VARCHAR2(32767) := UPPER(TRIM(P_TO_AIRP));
    V_VIA VARCHAR2(32767) := UPPER(TRIM(P_VIA));
    V_REMARK VARCHAR2(32767) := UPPER(TRIM(P_REMARK));
    V_PERMNBR VARCHAR2(32767) := UPPER(TRIM(P_PERMNBR));
    V_AUTHOR VARCHAR2(32767) := UPPER(TRIM(P_AUTHOR));
    V_PTYPE VARCHAR2(32767) := UPPER(TRIM(P_PTYPE));
    V_FTYPE VARCHAR2(32767) := UPPER(TRIM(P_FTYPE));
    V_NUMBER_FILTER VARCHAR2(32767) := UPPER(TRIM(P_NUMBER));
    V_VERSION_FILTER VARCHAR2(32767) := UPPER(TRIM(P_VERSION));
    V_MASTER_DATE VARCHAR2(32767) := UPPER(TRIM(P_MASTER_DATE));
    V_OPER VARCHAR2(32767) := UPPER(TRIM(P_OPER));

    FUNCTION PERMISSION_DATE(P_VALUE VARCHAR2) RETURN DATE
    IS
        V_RAW VARCHAR2(32767) := TRIM(P_VALUE);
    BEGIN
        IF V_RAW IS NULL OR NOT REGEXP_LIKE(V_RAW, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') THEN
            RAISE_APPLICATION_ERROR(-20091, 'Ngay cap phep phai la YYYY-MM-DD');
        END IF;
        RETURN TO_DATE(V_RAW, 'FXYYYY-MM-DD');
    EXCEPTION WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20091, 'Ngay cap phep khong hop le, yeu cau YYYY-MM-DD');
    END PERMISSION_DATE;

    FUNCTION OPTIONAL_TIME(P_VALUE VARCHAR2) RETURN VARCHAR2
    IS
        V_RAW VARCHAR2(32767) := TRIM(P_VALUE);
    BEGIN
        IF V_RAW IS NULL THEN RETURN NULL; END IF;
        IF NOT REGEXP_LIKE(V_RAW, '^([01][0-9]|2[0-3]):?[0-5][0-9]$') THEN
            RAISE_APPLICATION_ERROR(-20092, 'Gio phai la HHmm/HH:mm tu 0000 den 2359');
        END IF;
        RETURN REPLACE(V_RAW, ':', '');
    END OPTIONAL_TIME;
BEGIN
    IF V_MODE NOT IN ('SEARCH', 'DETAIL', 'EXPORT') THEN
        RAISE_APPLICATION_ERROR(-20095, 'P_MODE chi duoc la SEARCH, DETAIL hoac EXPORT');
    END IF;
    IF V_MODE = 'DETAIL' THEN
        IF V_SOURCE_TYPE IS NULL OR V_SOURCE_TYPE NOT IN ('SC', 'NO')
           OR V_PERM_ID IS NULL OR V_PERM_ID <= 0 OR V_PERM_ID <> TRUNC(V_PERM_ID) THEN
            RAISE_APPLICATION_ERROR(-20094, 'DETAIL yeu cau SOURCE_TYPE=SC/NO va PERM_ID nguyen duong');
        END IF;
    ELSE
        V_SELECTED_DATE := PERMISSION_DATE(P_FROM_PERMISSION_DATE);
        V_NEXT_DATE := PERMISSION_DATE(P_TO_PERMISSION_DATE) + 1;
        IF V_SELECTED_DATE >= V_NEXT_DATE THEN
            RAISE_APPLICATION_ERROR(-20093, 'Tu ngay cap phep khong duoc lon hon Den ngay');
        END IF;
    END IF;
    V_FROM_HHMM := OPTIONAL_TIME(P_FROM_TIME);
    V_TO_HHMM := OPTIONAL_TIME(P_TO_TIME);
    V_USE_TIME_FILTER := CASE WHEN V_FROM_HHMM IS NOT NULL OR V_TO_HHMM IS NOT NULL THEN 1 ELSE 0 END;
    V_FROM_HHMM := NVL(V_FROM_HHMM, '0000');
    V_TO_HHMM := NVL(V_TO_HHMM, '2359');
    IF V_FROM_HHMM > V_TO_HHMM THEN
        RAISE_APPLICATION_ERROR(-20096, 'Tu gio khong duoc lon hon Den gio');
    END IF;
    V_USE_DETAIL_FILTER := CASE WHEN V_USE_TIME_FILTER = 1 OR V_FROM_AIRP IS NOT NULL
        OR V_TO_AIRP IS NOT NULL OR V_VIA IS NOT NULL OR V_REMARK IS NOT NULL THEN 1 ELSE 0 END;

    IF V_MODE = 'SEARCH' THEN
        OPEN P_OUT_CURSOR FOR
            SELECT SOURCE_TYPE, PERM_ID, PERMNBR, AUTHOR, PTYPE, FTYPE,
                   PERM_NUMBER, VERSION_NAME, PERMISSION_DATE, OPER, DETAIL_COUNT
            FROM
            (
                SELECT 'SC' SOURCE_TYPE,
                       m.PERM_ID,
                       NVL(TRIM(m.PERMNBR_ID), TRIM(m.PERMNBR)) PERMNBR,
                       NVL(TRIM(a.AUTHOR_NAME), TRIM(m.AUTHOR_ID)) AUTHOR,
                       TRIM(m.PERMTYPE) PTYPE,
                       NVL(TRIM(m.FLIGHTTYPE), 'SC') FTYPE,
                       TRIM(m.PERMNBR) PERM_NUMBER,
                       NVL(TRIM(m.VERSION), '-') VERSION_NAME,
                       TO_CHAR(m.PERMDATE, 'DD-MM-YYYY') PERMISSION_DATE,
                       TRIM(m.OPER_ID) OPER,
                       (
                           SELECT COUNT(*)
                           FROM T_PERMDETAIL_SC dc
                           WHERE dc.PERM_ID = m.PERM_ID
                             AND
                             (
                                 V_USE_TIME_FILTER = 0
                                 OR LPAD(TRIM(dc.ETD), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                                 OR LPAD(TRIM(dc.ETA), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                             )
                             AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(dc.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
                             AND (V_TO_AIRP IS NULL OR UPPER(TRIM(dc.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
                             AND (V_VIA IS NULL OR UPPER(TRIM(dc.VIA)) LIKE '%' || V_VIA || '%')
                             AND (V_REMARK IS NULL OR UPPER(TRIM(dc.REMARK)) LIKE '%' || V_REMARK || '%')
                       ) DETAIL_COUNT
                FROM T_PERMMASTER_SC m
                LEFT JOIN M_FPAUTHOR a ON a.AUTHOR_CODE = m.AUTHOR_ID
                WHERE m.ISACCEPT = 1 AND m.PERMDATE >= V_SELECTED_DATE
                  AND m.PERMDATE < V_NEXT_DATE
                  AND
                  (
                      V_USE_DETAIL_FILTER = 0
                      OR EXISTS
                      (
                        SELECT 1
                        FROM T_PERMDETAIL_SC d
                        WHERE d.PERM_ID = m.PERM_ID
                        AND
                        (
                            V_USE_TIME_FILTER = 0
                            OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                            OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                        )
                        AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
                        AND (V_TO_AIRP IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
                        AND (V_VIA IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || V_VIA || '%')
                        AND (V_REMARK IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || V_REMARK || '%')
                      )
                  )

                UNION ALL

                SELECT 'NO' SOURCE_TYPE,
                       m.PERM_ID,
                       NVL(TRIM(m.PERMNBR_ID), TRIM(m.PERMNBR)) PERMNBR,
                       NVL(TRIM(a.AUTHOR_NAME), TRIM(m.AUTHOR_ID)) AUTHOR,
                       TRIM(m.PERMTYPE) PTYPE,
                       NVL(TRIM(m.FLIGHTTYPE), 'NO') FTYPE,
                       TRIM(m.PERMNBR) PERM_NUMBER,
                       NVL(TRIM(m.VERSION), '-') VERSION_NAME,
                       TO_CHAR(m.PERMDATE, 'DD-MM-YYYY') PERMISSION_DATE,
                       TRIM(m.OPER_ID) OPER,
                       (
                           SELECT COUNT(*)
                           FROM T_PERMDETAIL_NO dc
                           WHERE dc.PERM_ID = m.PERM_ID
                             AND
                             (
                                 V_USE_TIME_FILTER = 0
                                 OR LPAD(TRIM(dc.ETD), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                                 OR LPAD(TRIM(dc.ETA), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                             )
                             AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(dc.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
                             AND (V_TO_AIRP IS NULL OR UPPER(TRIM(dc.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
                             AND (V_VIA IS NULL OR UPPER(TRIM(dc.VIA)) LIKE '%' || V_VIA || '%')
                             AND (V_REMARK IS NULL OR UPPER(TRIM(dc.REMARK)) LIKE '%' || V_REMARK || '%')
                       ) DETAIL_COUNT
                FROM T_PERMMASTER_NO m
                LEFT JOIN M_FPAUTHOR a ON a.AUTHOR_CODE = m.AUTHOR_ID
                WHERE m.ISACCEPT = 1 AND m.PERMDATE >= V_SELECTED_DATE
                  AND m.PERMDATE < V_NEXT_DATE
                  AND
                  (
                      V_USE_DETAIL_FILTER = 0
                      OR EXISTS
                      (
                        SELECT 1
                        FROM T_PERMDETAIL_NO d
                        WHERE d.PERM_ID = m.PERM_ID
                        AND
                        (
                            V_USE_TIME_FILTER = 0
                            OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                            OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                        )
                        AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
                        AND (V_TO_AIRP IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
                        AND (V_VIA IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || V_VIA || '%')
                        AND (V_REMARK IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || V_REMARK || '%')
                      )
                  )
            )
            ORDER BY PERMNBR, SOURCE_TYPE;
    ELSIF V_MODE = 'DETAIL' THEN
        IF V_SOURCE_TYPE = 'SC' THEN
            OPEN P_OUT_CURSOR FOR
                SELECT d.ID, d.FLIGHT_PK, d.FLIGHTNBR, d.REGISTRATION,
                       d.FROM_AIRP, d.TO_AIRP, d.ETD, d.ETA,
                       REPLACE(
                           NVL(d.DAY1, '0') || NVL(d.DAY2, '0') || NVL(d.DAY3, '0') ||
                           NVL(d.DAY4, '0') || NVL(d.DAY5, '0') || NVL(d.DAY6, '0') || NVL(d.DAY7, '0'),
                           '0', '.'
                       ) DAYS_FLIGHT,
                       TO_CHAR(d.BEGINDATE, 'DD-MM-YYYY') BEGIN_DATE,
                       TO_CHAR(d.ENDDATE, 'DD-MM-YYYY') END_DATE,
                       NVL(TRIM(c.MA), TO_CHAR(d.CRAFT_ID)) CRAFT_NAME,
                       d.PURPOSE_ID, d.MTOW, d.VIA, d.REMARK,
                       (SELECT MAX(m.ISACCEPT) FROM T_PERMMASTER_SC m
                        WHERE m.PERM_ID = d.PERM_ID AND m.ISACCEPT = 1) ISACCEPT,
                       NVL(TRIM(d.LASTUSER), '-') LAST_USER,
                       NVL(TO_CHAR(d.LASTMODIFY, 'DD-MM-YYYY HH24:MI:SS'), '-') LAST_MODIFY
                FROM T_PERMDETAIL_SC d
                LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = d.CRAFT_ID
                WHERE d.PERM_ID = V_PERM_ID
                  AND EXISTS (SELECT 1 FROM T_PERMMASTER_SC m WHERE m.PERM_ID = d.PERM_ID AND m.ISACCEPT = 1)
                  AND
                  (
                      V_USE_TIME_FILTER = 0
                      OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                      OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                  )
                  AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
                  AND (V_TO_AIRP IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
                  AND (V_VIA IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || V_VIA || '%')
                  AND (V_REMARK IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || V_REMARK || '%')
                ORDER BY d.ID;
        ELSE
            OPEN P_OUT_CURSOR FOR
                SELECT d.ID, d.FLIGHT_PK, d.FLIGHTNBR, d.REGISTRATION,
                       d.FROM_AIRP, d.TO_AIRP, d.ETD, d.ETA,
                       NVL(TRIM(d.DAYSFLIGHT), '-') DAYS_FLIGHT,
                       NVL(TO_CHAR(d.MAX_DATE, 'DD-MM-YYYY'), '-') BEGIN_DATE,
                       NVL(TO_CHAR(d.MAX_DATE, 'DD-MM-YYYY'), '-') END_DATE,
                       NVL(TRIM(c.MA), TO_CHAR(d.CRAFT_ID)) CRAFT_NAME,
                       d.PURPOSE_ID, d.MTOW, d.VIA, d.REMARK,
                       (SELECT MAX(m.ISACCEPT) FROM T_PERMMASTER_NO m
                        WHERE m.PERM_ID = d.PERM_ID AND m.ISACCEPT = 1) ISACCEPT,
                       NVL(TRIM(d.LASTUSER), '-') LAST_USER,
                       NVL(TO_CHAR(d.LASTMODIFY, 'DD-MM-YYYY HH24:MI:SS'), '-') LAST_MODIFY
                FROM T_PERMDETAIL_NO d
                LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = d.CRAFT_ID
                WHERE d.PERM_ID = V_PERM_ID
                  AND EXISTS (SELECT 1 FROM T_PERMMASTER_NO m WHERE m.PERM_ID = d.PERM_ID AND m.ISACCEPT = 1)
                  AND
                  (
                      V_USE_TIME_FILTER = 0
                      OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                      OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                  )
                  AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
                  AND (V_TO_AIRP IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
                  AND (V_VIA IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || V_VIA || '%')
                  AND (V_REMARK IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || V_REMARK || '%')
                ORDER BY d.ID;
        END IF;
    ELSE
        OPEN P_OUT_CURSOR FOR
            SELECT *
            FROM
            (
                SELECT 'SC' SOURCE_TYPE, m.PERM_ID,
                       NVL(TRIM(m.PERMNBR_ID), TRIM(m.PERMNBR)) PERMNBR,
                       NVL(TRIM(a.AUTHOR_NAME), TRIM(m.AUTHOR_ID)) AUTHOR,
                       TRIM(m.PERMTYPE) PTYPE, NVL(TRIM(m.FLIGHTTYPE), 'SC') FTYPE,
                       TRIM(m.PERMNBR) PERM_NUMBER, NVL(TRIM(m.VERSION), '-') VERSION_NAME,
                       TO_CHAR(m.PERMDATE, 'DD-MM-YYYY') PERMISSION_DATE, TRIM(m.OPER_ID) OPER,
                       d.ID DETAIL_ID, d.FLIGHT_PK, d.FLIGHTNBR CALLSIGN, d.REGISTRATION,
                       d.FROM_AIRP, d.TO_AIRP, d.ETD, d.ETA,
                       REPLACE(NVL(d.DAY1, '0') || NVL(d.DAY2, '0') || NVL(d.DAY3, '0') ||
                           NVL(d.DAY4, '0') || NVL(d.DAY5, '0') || NVL(d.DAY6, '0') ||
                           NVL(d.DAY7, '0'), '0', '.') DAYS_FLIGHT,
                       TO_CHAR(d.BEGINDATE, 'DD-MM-YYYY') BEGIN_DATE,
                       TO_CHAR(d.ENDDATE, 'DD-MM-YYYY') END_DATE,
                       NVL(TRIM(c.MA), TO_CHAR(d.CRAFT_ID)) CRAFT,
                       d.PURPOSE_ID PURPOSE, d.MTOW, d.VIA, d.REMARK,
                       m.ISACCEPT ISACCEPT,
                       NVL(TRIM(d.LASTUSER), '-') LAST_USER,
                       NVL(TO_CHAR(d.LASTMODIFY, 'DD-MM-YYYY HH24:MI:SS'), '-') LAST_MODIFY
                FROM T_PERMMASTER_SC m
                LEFT JOIN M_FPAUTHOR a ON a.AUTHOR_CODE = m.AUTHOR_ID
                LEFT JOIN T_PERMDETAIL_SC d ON d.PERM_ID = m.PERM_ID
                LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = d.CRAFT_ID
                WHERE m.ISACCEPT = 1 AND m.PERMDATE >= V_SELECTED_DATE AND m.PERMDATE < V_NEXT_DATE
                  AND (V_USE_DETAIL_FILTER = 0 OR
                      (d.ID IS NOT NULL
                       AND (V_USE_TIME_FILTER = 0
                            OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                            OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM)
                       AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
                       AND (V_TO_AIRP IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
                       AND (V_VIA IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || V_VIA || '%')
                       AND (V_REMARK IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || V_REMARK || '%')))

                UNION ALL

                SELECT 'NO' SOURCE_TYPE, m.PERM_ID,
                       NVL(TRIM(m.PERMNBR_ID), TRIM(m.PERMNBR)) PERMNBR,
                       NVL(TRIM(a.AUTHOR_NAME), TRIM(m.AUTHOR_ID)) AUTHOR,
                       TRIM(m.PERMTYPE) PTYPE, NVL(TRIM(m.FLIGHTTYPE), 'NO') FTYPE,
                       TRIM(m.PERMNBR) PERM_NUMBER, NVL(TRIM(m.VERSION), '-') VERSION_NAME,
                       TO_CHAR(m.PERMDATE, 'DD-MM-YYYY') PERMISSION_DATE, TRIM(m.OPER_ID) OPER,
                       d.ID DETAIL_ID, d.FLIGHT_PK, d.FLIGHTNBR CALLSIGN, d.REGISTRATION,
                       d.FROM_AIRP, d.TO_AIRP, d.ETD, d.ETA,
                       NVL(TRIM(d.DAYSFLIGHT), '-') DAYS_FLIGHT,
                       NVL(TO_CHAR(d.MAX_DATE, 'DD-MM-YYYY'), '-') BEGIN_DATE,
                       NVL(TO_CHAR(d.MAX_DATE, 'DD-MM-YYYY'), '-') END_DATE,
                       NVL(TRIM(c.MA), TO_CHAR(d.CRAFT_ID)) CRAFT,
                       d.PURPOSE_ID PURPOSE, d.MTOW, d.VIA, d.REMARK,
                       m.ISACCEPT ISACCEPT,
                       NVL(TRIM(d.LASTUSER), '-') LAST_USER,
                       NVL(TO_CHAR(d.LASTMODIFY, 'DD-MM-YYYY HH24:MI:SS'), '-') LAST_MODIFY
                FROM T_PERMMASTER_NO m
                LEFT JOIN M_FPAUTHOR a ON a.AUTHOR_CODE = m.AUTHOR_ID
                LEFT JOIN T_PERMDETAIL_NO d ON d.PERM_ID = m.PERM_ID
                LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = d.CRAFT_ID
                WHERE m.ISACCEPT = 1 AND m.PERMDATE >= V_SELECTED_DATE AND m.PERMDATE < V_NEXT_DATE
                  AND (V_USE_DETAIL_FILTER = 0 OR
                      (d.ID IS NOT NULL
                       AND (V_USE_TIME_FILTER = 0
                            OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM
                            OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN V_FROM_HHMM AND V_TO_HHMM)
                       AND (V_FROM_AIRP IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || V_FROM_AIRP || '%')
                       AND (V_TO_AIRP IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || V_TO_AIRP || '%')
                       AND (V_VIA IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || V_VIA || '%')
                       AND (V_REMARK IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || V_REMARK || '%')))
            ) export_data
            WHERE (V_PERMNBR IS NULL OR UPPER(PERMNBR) LIKE '%' || V_PERMNBR || '%')
              AND (V_AUTHOR IS NULL OR UPPER(AUTHOR) LIKE '%' || V_AUTHOR || '%')
              AND (V_PTYPE IS NULL OR UPPER(PTYPE) LIKE '%' || V_PTYPE || '%')
              AND (V_FTYPE IS NULL OR UPPER(FTYPE) LIKE '%' || V_FTYPE || '%')
              AND (V_NUMBER_FILTER IS NULL OR UPPER(PERM_NUMBER) LIKE '%' || V_NUMBER_FILTER || '%')
              AND (V_VERSION_FILTER IS NULL OR UPPER(VERSION_NAME) LIKE '%' || V_VERSION_FILTER || '%')
              AND (V_MASTER_DATE IS NULL OR UPPER(PERMISSION_DATE) LIKE '%' || V_MASTER_DATE || '%')
              AND (V_OPER IS NULL OR UPPER(OPER) LIKE '%' || V_OPER || '%')
            ORDER BY PERMNBR, SOURCE_TYPE, DETAIL_ID;
    END IF;
END SearchPermissionAdv;
*/

-- API PUT api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=SearchPermissionAdv
-- JSON phang theo 19 tham so IN. Tra ListValue, khong dung WebMethod response.d.
-- SEARCH: ngay cap phep tu/den YYYY-MM-DD (bat buoc), gio ETD HOAC ETA, FROM/TO/VIA/REMARK.
-- DETAIL: P_SOURCE_TYPE va P_PERM_ID, cung bo loc chi tiet; khong tu doan SC/NO.
-- EXPORT: bo loc SEARCH va 8 bo loc cot; tra day du 29 cot nhu handler cu.
-- Cot trang thai trong DETAIL/EXPORT la ISACCEPT cua master, khong phai d.STATUS.
-- Chi lay master.ISACCEPT=1 trong ca 3 che do; 0/NULL khong duoc tra ve.
-- Giu phep chua co chi tiet khi khong co bo loc chi tiet, DETAIL_COUNT=0;
-- EXPORT van tra mot dong master/chi tiet rong nhu LEFT JOIN cu.
-- Them SPEC/BODY va compile tren database cua API truoc khi copy JS/ASPX.
SELECT NAME, TYPE, LINE, POSITION, TEXT FROM USER_ERRORS
WHERE NAME = 'A_TEST_SEARCH' ORDER BY TYPE, SEQUENCE;
