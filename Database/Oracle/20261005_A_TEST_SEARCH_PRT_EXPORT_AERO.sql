-- ============================================================================
-- Add A_TEST_SEARCH.PRT_EXPORT_AERO without replacing other package members.
-- Oracle 12.1/19c. Run while connected as the owner of A_TEST_SEARCH.
-- Dates are inclusive, format DD-MM-YYYY. Result: one row per airport,
-- columns CAT/HA for VVNB, VVDN, VVTS, VVCR, VVPQ, plus aggregate RK row.
-- ============================================================================

SET SERVEROUTPUT ON
SET DEFINE OFF

DECLARE
    c_package_name CONSTANT VARCHAR2(30) := 'A_TEST_SEARCH';
    c_proc_name    CONSTANT VARCHAR2(30) := 'PRT_EXPORT_AERO';
    c_declaration  CONSTANT VARCHAR2(1000) :=
        '    PROCEDURE PRT_EXPORT_AERO('
        || 'P_DATE_FROM IN VARCHAR2, P_DATE_TO IN VARCHAR2, '
        || 'P_OUT_CURSOR OUT T_CURSOR);';

    v_spec_original CLOB;
    v_body_original CLOB;
    v_spec_new      CLOB;
    v_body_new      CLOB;
    v_spec_upper    CLOB;
    v_body_upper    CLOB;
    v_impl          CLOB;
    v_pos           PLS_INTEGER;
    v_end_pos       PLS_INTEGER;
    v_end_marker    PLS_INTEGER;
    v_lob_length    PLS_INTEGER;
    v_tail_start    PLS_INTEGER;
    v_tail          VARCHAR2(4000);
    v_count         PLS_INTEGER;
    v_errors        PLS_INTEGER;
    v_changed_spec  BOOLEAN := FALSE;
    v_changed_body  BOOLEAN := FALSE;

    PROCEDURE execute_ddl(p_ddl IN CLOB) IS
        v_cursor INTEGER;
    BEGIN
        v_cursor := DBMS_SQL.OPEN_CURSOR;
        BEGIN
            DBMS_SQL.PARSE(v_cursor, p_ddl, DBMS_SQL.NATIVE);
            DBMS_SQL.CLOSE_CURSOR(v_cursor);
        EXCEPTION
            WHEN OTHERS THEN
                IF DBMS_SQL.IS_OPEN(v_cursor) THEN
                    DBMS_SQL.CLOSE_CURSOR(v_cursor);
                END IF;
                RAISE;
        END;
    END execute_ddl;

    PROCEDURE restore_originals IS
    BEGIN
        IF v_changed_spec THEN
            execute_ddl(v_spec_original);
        END IF;
        IF v_changed_body THEN
            execute_ddl(v_body_original);
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('WARNING: restore package failed: ' || SQLERRM);
    END restore_originals;
BEGIN
    SELECT COUNT(*) INTO v_count
      FROM USER_OBJECTS
     WHERE OBJECT_NAME = c_package_name
       AND OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY')
       AND STATUS = 'VALID';
    IF v_count <> 2 THEN
        RAISE_APPLICATION_ERROR(-20991, 'A_TEST_SEARCH spec/body must both be VALID');
    END IF;

    SELECT COUNT(*) INTO v_count
      FROM USER_TAB_COLUMNS
     WHERE TABLE_NAME = 'T_FINISHED_FLIGHTS'
       AND COLUMN_NAME IN ('FLIGHTDATE', 'FROM_AIRP', 'TO_AIRP');
    IF v_count <> 3 THEN
        RAISE_APPLICATION_ERROR(-20992, 'T_FINISHED_FLIGHTS required columns are missing');
    END IF;

    DBMS_METADATA.SET_TRANSFORM_PARAM(
        DBMS_METADATA.SESSION_TRANSFORM, 'SQLTERMINATOR', FALSE);
    v_spec_original := DBMS_METADATA.GET_DDL('PACKAGE_SPEC', c_package_name, USER);
    v_body_original := DBMS_METADATA.GET_DDL('PACKAGE_BODY', c_package_name, USER);
    v_spec_new := v_spec_original;
    v_body_new := v_body_original;
    v_spec_upper := UPPER(v_spec_new);
    v_body_upper := UPPER(v_body_new);

    -- Add/replace the declaration immediately before package END.
    v_pos := DBMS_LOB.INSTR(v_spec_upper, 'PROCEDURE ' || c_proc_name || '(');
    v_lob_length := DBMS_LOB.GETLENGTH(v_spec_upper);
    v_tail_start := GREATEST(1, v_lob_length - 3999);
    v_tail := DBMS_LOB.SUBSTR(v_spec_upper, 4000, v_tail_start);
    v_pos := INSTR(v_tail, 'END A_TEST_SEARCH', -1);
    IF v_pos = 0 THEN
        v_pos := INSTR(v_tail, 'END;', -1);
    END IF;
    IF v_pos > 0 THEN
        v_end_marker := v_tail_start - 1 + v_pos;
    ELSE
        v_end_marker := 0;
    END IF;
    IF v_end_marker = 0 THEN
        RAISE_APPLICATION_ERROR(-20993, 'Cannot locate package spec end marker');
    END IF;

    IF v_pos > 0 THEN
        v_end_pos := DBMS_LOB.INSTR(v_spec_new, ';', v_pos);
        IF v_end_pos = 0 OR v_end_pos >= v_end_marker THEN
            RAISE_APPLICATION_ERROR(-20994, 'Existing procedure declaration is malformed');
        END IF;
        v_spec_new := TO_CLOB(DBMS_LOB.SUBSTR(v_spec_new, v_pos - 1, 1))
            || c_declaration || CHR(10)
            || DBMS_LOB.SUBSTR(v_spec_new, DBMS_LOB.GETLENGTH(v_spec_new) - v_end_pos, v_end_pos + 1);
    ELSE
        v_spec_new := TO_CLOB(DBMS_LOB.SUBSTR(v_spec_new, v_end_marker - 1, 1))
            || c_declaration || CHR(10)
            || DBMS_LOB.SUBSTR(v_spec_new, DBMS_LOB.GETLENGTH(v_spec_new) - v_end_marker + 1, v_end_marker);
    END IF;

    v_impl := q'~
    PROCEDURE PRT_EXPORT_AERO
    (
        P_DATE_FROM  IN VARCHAR2,
        P_DATE_TO    IN VARCHAR2,
        P_OUT_CURSOR OUT T_CURSOR
    ) IS
        v_date_from DATE;
        v_date_to   DATE;
    BEGIN
        IF TRIM(P_DATE_FROM) IS NULL OR TRIM(P_DATE_TO) IS NULL THEN
            RAISE_APPLICATION_ERROR(-20001, 'Both date parameters are required');
        END IF;
        v_date_from := TO_DATE(TRIM(P_DATE_FROM), 'FXDD-MM-YYYY');
        v_date_to   := TO_DATE(TRIM(P_DATE_TO), 'FXDD-MM-YYYY');
        IF v_date_to < v_date_from THEN
            RAISE_APPLICATION_ERROR(-20002, 'P_DATE_TO must be >= P_DATE_FROM');
        END IF;

        OPEN P_OUT_CURSOR FOR
            WITH airports AS (
                SELECT 'VTBS' airport FROM DUAL UNION ALL
                SELECT 'VTBD' FROM DUAL UNION ALL
                SELECT 'VTBU' FROM DUAL UNION ALL
                SELECT 'WSSS' FROM DUAL UNION ALL
                SELECT 'ZGGG' FROM DUAL UNION ALL
                SELECT 'ZGS'  FROM DUAL UNION ALL
                SELECT 'ZJSY' FROM DUAL UNION ALL
                SELECT 'ZJHK' FROM DUAL UNION ALL
                SELECT 'VDPP' FROM DUAL UNION ALL
                SELECT 'VDSA' FROM DUAL UNION ALL
                SELECT 'VDSV' FROM DUAL UNION ALL
                SELECT 'VHHH' FROM DUAL UNION ALL
                SELECT 'VMMC' FROM DUAL UNION ALL
                SELECT 'VVNB' FROM DUAL UNION ALL
                SELECT 'VVTS' FROM DUAL UNION ALL
                SELECT 'VVDN' FROM DUAL UNION ALL
                SELECT 'RK' FROM DUAL
            ), flights AS (
                SELECT TRIM(f.FROM_AIRP) from_airp,
                       TRIM(f.TO_AIRP) to_airp
                  FROM T_FINISHED_FLIGHTS f
                 WHERE f.FLIGHTDATE >= v_date_from
                   AND f.FLIGHTDATE <  v_date_to + 1
                   -- AND f.ISACCEPTED = 1
            )
            SELECT a.airport AS SAN_BAY,
                   SUM(CASE WHEN f.from_airp = 'VVNB' AND
                       ((a.airport = 'RK' AND f.to_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.to_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVNB_CAT,
                   SUM(CASE WHEN f.to_airp = 'VVNB' AND
                       ((a.airport = 'RK' AND f.from_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.from_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVNB_HA,
                   SUM(CASE WHEN f.from_airp = 'VVDN' AND
                       ((a.airport = 'RK' AND f.to_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.to_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVDN_CAT,
                   SUM(CASE WHEN f.to_airp = 'VVDN' AND
                       ((a.airport = 'RK' AND f.from_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.from_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVDN_HA,
                   SUM(CASE WHEN f.from_airp = 'VVTS' AND
                       ((a.airport = 'RK' AND f.to_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.to_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVTS_CAT,
                   SUM(CASE WHEN f.to_airp = 'VVTS' AND
                       ((a.airport = 'RK' AND f.from_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.from_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVTS_HA,
                   SUM(CASE WHEN f.from_airp = 'VVCR' AND
                       ((a.airport = 'RK' AND f.to_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.to_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVCR_CAT,
                   SUM(CASE WHEN f.to_airp = 'VVCR' AND
                       ((a.airport = 'RK' AND f.from_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.from_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVCR_HA,
                   SUM(CASE WHEN f.from_airp = 'VVPQ' AND
                       ((a.airport = 'RK' AND f.to_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.to_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVPQ_CAT,
                   SUM(CASE WHEN f.to_airp = 'VVPQ' AND
                       ((a.airport = 'RK' AND f.from_airp LIKE 'RK%') OR
                        (a.airport <> 'RK' AND f.from_airp = a.airport))
                       THEN 1 ELSE 0 END) AS VVPQ_HA
              FROM airports a
              LEFT JOIN flights f
                ON (f.from_airp IN ('VVNB','VVDN','VVTS','VVCR','VVPQ') AND
                    ((a.airport = 'RK' AND f.to_airp LIKE 'RK%') OR
                     (a.airport <> 'RK' AND f.to_airp = a.airport)))
                OR (f.to_airp IN ('VVNB','VVDN','VVTS','VVCR','VVPQ') AND
                    ((a.airport = 'RK' AND f.from_airp LIKE 'RK%') OR
                     (a.airport <> 'RK' AND f.from_airp = a.airport)))
             GROUP BY a.airport
             ORDER BY a.airport;
    END PRT_EXPORT_AERO;
~';

    -- Replace an existing implementation, otherwise insert before package END.
    v_pos := DBMS_LOB.INSTR(v_body_upper, 'PROCEDURE ' || c_proc_name);
    v_lob_length := DBMS_LOB.GETLENGTH(v_body_upper);
    v_tail_start := GREATEST(1, v_lob_length - 3999);
    v_tail := DBMS_LOB.SUBSTR(v_body_upper, 4000, v_tail_start);
    v_pos := INSTR(v_tail, 'END A_TEST_SEARCH', -1);
    IF v_pos > 0 THEN
        v_end_marker := v_tail_start - 1 + v_pos;
    ELSE
        v_end_marker := 0;
    END IF;
    IF v_end_marker = 0 THEN
        RAISE_APPLICATION_ERROR(-20995, 'Cannot locate package body end marker');
    END IF;
    IF v_pos > 0 THEN
        v_end_pos := DBMS_LOB.INSTR(v_body_upper, 'END ' || c_proc_name || ';', v_pos);
        IF v_end_pos = 0 OR v_end_pos >= v_end_marker THEN
            RAISE_APPLICATION_ERROR(-20996, 'Existing procedure body is malformed');
        END IF;
        v_end_pos := v_end_pos + LENGTH('END ' || c_proc_name || ';') - 1;
        v_body_new := TO_CLOB(DBMS_LOB.SUBSTR(v_body_new, v_pos - 1, 1))
            || v_impl || CHR(10)
            || DBMS_LOB.SUBSTR(v_body_new, DBMS_LOB.GETLENGTH(v_body_new) - v_end_pos, v_end_pos + 1);
    ELSE
        v_body_new := TO_CLOB(DBMS_LOB.SUBSTR(v_body_new, v_end_marker - 1, 1))
            || v_impl || CHR(10)
            || DBMS_LOB.SUBSTR(v_body_new, DBMS_LOB.GETLENGTH(v_body_new) - v_end_marker + 1, v_end_marker);
    END IF;

    BEGIN
        execute_ddl(v_spec_new);
        v_changed_spec := TRUE;
        execute_ddl(v_body_new);
        v_changed_body := TRUE;

        SELECT COUNT(*) INTO v_errors
          FROM USER_ERRORS
         WHERE NAME = c_package_name
           AND ATTRIBUTE = 'ERROR';
        IF v_errors > 0 THEN
            RAISE_APPLICATION_ERROR(-20997, 'A_TEST_SEARCH compile errors: ' || v_errors);
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            restore_originals;
            RAISE;
    END;

    DBMS_OUTPUT.PUT_LINE('DEPLOY OK: A_TEST_SEARCH.PRT_EXPORT_AERO');
END;
/

-- Example SQL*Plus call:
-- VAR rc REFCURSOR
-- EXEC A_TEST_SEARCH.PRT_EXPORT_AERO('01-09-2026', '30-09-2026', :rc);
-- PRINT rc

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME = 'A_TEST_SEARCH'
 ORDER BY OBJECT_TYPE;

SELECT POSITION, ARGUMENT_NAME, IN_OUT, DATA_TYPE
  FROM USER_ARGUMENTS
 WHERE PACKAGE_NAME = 'A_TEST_SEARCH'
   AND OBJECT_NAME = 'PRT_EXPORT_AERO'
 ORDER BY SEQUENCE;
