-- BODY doc lap: chay sau PKG_LOG_declaration.sql. SELECT-only, khong sua SYS_PKG.
-- Giu nguyen logic loc, phan trang va Excel cua sp_getAllExport_New ngay 27-11-2026.
CREATE OR REPLACE PACKAGE BODY ATFM.PKG_LOG AS
    PROCEDURE sp_getAllExport_New
    (
        P_MODE       IN VARCHAR2 DEFAULT 'LIST',
        P_NAME       IN VARCHAR2 DEFAULT NULL,
        P_SQLCODE    IN VARCHAR2 DEFAULT NULL,
        P_CONTENT    IN VARCHAR2 DEFAULT NULL,
        P_PAGE_INDEX IN NUMBER DEFAULT 1,
        P_PAGE_SIZE  IN NUMBER DEFAULT 50,
        P_OUT_CURSOR OUT T_CURSOR
    )
    IS
        v_mode       VARCHAR2(20) := UPPER(TRIM(NVL(P_MODE, 'LIST')));
        v_name       VARCHAR2(4000) := UPPER(TRIM(P_NAME));
        v_sqlcode    VARCHAR2(4000) := UPPER(TRIM(P_SQLCODE));
        v_content    VARCHAR2(4000) := UPPER(TRIM(P_CONTENT));
        v_page_index NUMBER := NVL(P_PAGE_INDEX, 1);
        v_page_size  NUMBER := NVL(P_PAGE_SIZE, 50);
        v_export_max CONSTANT PLS_INTEGER := 20000;
    BEGIN
        IF v_mode NOT IN ('LIST', 'EXPORT') OR v_mode IS NULL THEN
            RAISE_APPLICATION_ERROR(-20180, 'P_MODE must be LIST or EXPORT');
        END IF;
        IF v_page_index < 1 OR v_page_index <> TRUNC(v_page_index)
           OR v_page_index > 100000000 THEN
            RAISE_APPLICATION_ERROR(-20181, 'P_PAGE_INDEX must be a positive integer');
        END IF;
        IF v_page_size NOT IN (25, 50, 100, 200) THEN
            RAISE_APPLICATION_ERROR(-20182, 'P_PAGE_SIZE must be 25, 50, 100 or 200');
        END IF;
        IF LENGTH(P_NAME) > 100 OR LENGTH(P_SQLCODE) > 50 OR LENGTH(P_CONTENT) > 500 THEN
            RAISE_APPLICATION_ERROR(-20183, 'Search value exceeds allowed length');
        END IF;

        OPEN P_OUT_CURSOR FOR
            WITH filtered AS
            (
                SELECT t.NAME, t.SQLCODE, t.ERR, ROWIDTOCHAR(t.ROWID) AS LOG_ROWID
                FROM T_LOG t
                WHERE (v_name IS NULL OR INSTR(UPPER(t.NAME), v_name) > 0)
                  AND (v_sqlcode IS NULL OR INSTR(UPPER(t.SQLCODE), v_sqlcode) > 0)
                  AND (v_content IS NULL OR INSTR(UPPER(t.ERR), v_content) > 0)
            ),
            bounds AS
            (
                SELECT n.TOTAL_COUNT,
                       CASE WHEN v_mode = 'EXPORT' THEN 1
                            ELSE LEAST(v_page_index, GREATEST(1, CEIL(n.TOTAL_COUNT / v_page_size)))
                       END AS PAGE_INDEX,
                       v_page_size AS PAGE_SIZE
                FROM (SELECT COUNT(*) AS TOTAL_COUNT FROM filtered) n
            ),
            ordered_rows AS
            (
                SELECT f.NAME, f.SQLCODE, f.ERR, f.LOG_ROWID,
                       ROW_NUMBER() OVER
                       (ORDER BY f.NAME ASC NULLS LAST, f.SQLCODE ASC NULLS LAST, f.LOG_ROWID ASC) AS RNUM
                FROM filtered f
            )
            SELECT CASE WHEN r.RNUM IS NULL THEN 'META' ELSE 'DATA' END AS ROW_KIND,
                   CASE WHEN v_mode = 'EXPORT' AND b.TOTAL_COUNT > v_export_max
                        THEN 'LIMIT' ELSE 'OK' END AS RESULT_STATUS,
                   b.TOTAL_COUNT, b.PAGE_INDEX, b.PAGE_SIZE,
                   r.NAME, r.SQLCODE, r.ERR, r.LOG_ROWID, r.RNUM
            FROM bounds b
            LEFT JOIN ordered_rows r ON
            (
                (v_mode = 'EXPORT' AND b.TOTAL_COUNT <= v_export_max)
                OR
                (v_mode = 'LIST'
                 AND r.RNUM >  (b.PAGE_INDEX - 1) * b.PAGE_SIZE
                 AND r.RNUM <= b.PAGE_INDEX * b.PAGE_SIZE)
            )
            ORDER BY r.RNUM;
    END sp_getAllExport_New;
END PKG_LOG;
/
