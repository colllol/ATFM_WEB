-- ============================================================================
-- Make FROM_AIRP and TO_AIRP filters in FLIGHT_DAYFLIGHT.GetDaylyFlight_GetAll
-- use case-insensitive substring matching (LIKE '%value%').
--
-- Based on the supplied procedure source, each equality predicate is repeated
-- 18 times across its branches. This script checks those counts before making
-- changes, patches only the package body source, compiles, and verifies it.
-- Run as the owner of FLIGHT_DAYFLIGHT (normally ATFM) with SQL*Plus/SQLcl or
-- DBeaver Execute Script. If the package source differs, it aborts unchanged.
-- ============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF

DECLARE
    c_from_pattern CONSTANT VARCHAR2(500) :=
        'a[[:space:]]*\.[[:space:]]*FROM_AIRP[[:space:]]*=[[:space:]]*p_FROM_AIRP';
    c_to_pattern CONSTANT VARCHAR2(500) :=
        'a[[:space:]]*\.[[:space:]]*TO_AIRP[[:space:]]*=[[:space:]]*p_TO_AIRP';
    c_expected_count CONSTANT PLS_INTEGER := 18;

    v_original_body CLOB;
    v_new_body      CLOB;
    v_cursor        INTEGER;
    v_from_count    PLS_INTEGER;
    v_to_count      PLS_INTEGER;
    v_error_count   PLS_INTEGER;

    PROCEDURE execute_ddl(p_ddl IN CLOB) IS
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

    PROCEDURE restore_original_body IS
    BEGIN
        BEGIN
            execute_ddl(v_original_body);
            DBMS_OUTPUT.PUT_LINE('Original package body restored.');
        EXCEPTION
            WHEN OTHERS THEN
                DBMS_OUTPUT.PUT_LINE(
                    'WARNING: Could not restore original package body: ' || SQLERRM
                );
        END;
    END restore_original_body;
BEGIN
    DBMS_METADATA.SET_TRANSFORM_PARAM(
        DBMS_METADATA.SESSION_TRANSFORM,
        'SQLTERMINATOR',
        FALSE
    );

    v_original_body := DBMS_METADATA.GET_DDL(
        'PACKAGE_BODY',
        'FLIGHT_DAYFLIGHT',
        USER
    );

    v_from_count := REGEXP_COUNT(v_original_body, c_from_pattern, 1, 'i');
    v_to_count := REGEXP_COUNT(v_original_body, c_to_pattern, 1, 'i');

    IF v_from_count <> c_expected_count OR v_to_count <> c_expected_count THEN
        RAISE_APPLICATION_ERROR(
            -20881,
            'Package source differs from supplied version; FROM predicates='
            || v_from_count || ', TO predicates=' || v_to_count
            || '. No changes were applied.'
        );
    END IF;

    v_new_body := REGEXP_REPLACE(
        v_original_body,
        c_from_pattern,
        'UPPER(TRIM(a.FROM_AIRP)) LIKE ''%'' || UPPER(TRIM(p_FROM_AIRP)) || ''%''',
        1,
        0,
        'i'
    );
    v_new_body := REGEXP_REPLACE(
        v_new_body,
        c_to_pattern,
        'UPPER(TRIM(a.TO_AIRP)) LIKE ''%'' || UPPER(TRIM(p_TO_AIRP)) || ''%''',
        1,
        0,
        'i'
    );

    BEGIN
        execute_ddl(v_new_body);

        SELECT COUNT(*)
          INTO v_error_count
          FROM USER_ERRORS
         WHERE NAME = 'FLIGHT_DAYFLIGHT'
           AND TYPE = 'PACKAGE BODY';

        IF v_error_count > 0 THEN
            RAISE_APPLICATION_ERROR(
                -20882,
                'FLIGHT_DAYFLIGHT package body compiled with '
                || v_error_count || ' error(s).'
            );
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            restore_original_body;
            RAISE;
    END;

    DBMS_OUTPUT.PUT_LINE(
        'Updated FROM_AIRP and TO_AIRP substring filters '
        || '(18 occurrences each); package body compiled successfully.'
    );
END;
/

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME = 'FLIGHT_DAYFLIGHT'
   AND OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY')
 ORDER BY OBJECT_TYPE;

SELECT NAME, TYPE, LINE, POSITION, TEXT
  FROM USER_ERRORS
 WHERE NAME = 'FLIGHT_DAYFLIGHT'
   AND TYPE = 'PACKAGE BODY'
 ORDER BY SEQUENCE;

-- Example validation after deployment:
-- SELECT COUNT(*)
--   FROM T_DAY_FLIGHTS_GOINGON a
--  WHERE UPPER(TRIM(a.FROM_AIRP)) LIKE '%VV%'
--    AND UPPER(TRIM(a.TO_AIRP)) LIKE '%VV%';
