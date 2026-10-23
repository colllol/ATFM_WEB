-- Nang cap GetDaylyFlight_GetAll_ADV da co san trong FLIGHT_DAYFLIGHT.
-- Cho phep P_ETD nhan khoang HHMI HHMI, vi du: 0800 0900.
-- Chay bang DBeaver: Execute SQL Script, tren schema so huu FLIGHT_DAYFLIGHT.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF

DECLARE
    c_package_name CONSTANT VARCHAR2(30) := 'FLIGHT_DAYFLIGHT';
    c_old_filter   CONSTANT VARCHAR2(32767) :=
        'AND (TRIM(P_ETD) IS NULL OR UPPER(a.ETD) LIKE ''%'' || UPPER(TRIM(P_ETD)) || ''%'')';
    c_new_filter   CONSTANT CLOB := TO_CLOB(q'~AND (TRIM(P_ETD) IS NULL
                                    OR (REGEXP_LIKE(TRIM(P_ETD), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND ((SUBSTR(TRIM(P_ETD), 1, 4) <= SUBSTR(TRIM(P_ETD), -4)
                                              AND TRIM(a.ETD) BETWEEN SUBSTR(TRIM(P_ETD), 1, 4) AND SUBSTR(TRIM(P_ETD), -4))
                                             OR (SUBSTR(TRIM(P_ETD), 1, 4) > SUBSTR(TRIM(P_ETD), -4)
                                                 AND (TRIM(a.ETD) >= SUBSTR(TRIM(P_ETD), 1, 4)
                                                      OR TRIM(a.ETD) <= SUBSTR(TRIM(P_ETD), -4)))))
                                    OR (NOT REGEXP_LIKE(TRIM(P_ETD), '^([01][0-9]|2[0-3])[0-5][0-9][[:space:]]+([01][0-9]|2[0-3])[0-5][0-9]$')
                                        AND UPPER(a.ETD) LIKE '%' || UPPER(TRIM(P_ETD)) || '%'))~');
    v_body_old     CLOB;
    v_body_new     CLOB;
    v_invalid      PLS_INTEGER;
    v_errors       PLS_INTEGER;

    PROCEDURE get_package_body(p_ddl OUT CLOB) IS
        v_lines PLS_INTEGER := 0;
    BEGIN
        DBMS_LOB.CREATETEMPORARY(p_ddl, TRUE);
        DBMS_LOB.APPEND(p_ddl, TO_CLOB('CREATE OR REPLACE ' || CHR(10)));
        FOR r IN (
            SELECT TEXT
              FROM USER_SOURCE
             WHERE NAME = c_package_name
               AND TYPE = 'PACKAGE BODY'
             ORDER BY LINE
        ) LOOP
            DBMS_LOB.APPEND(p_ddl, TO_CLOB(r.TEXT));
            v_lines := v_lines + 1;
        END LOOP;
        IF v_lines = 0 THEN
            RAISE_APPLICATION_ERROR(-20951,
                'Khong doc duoc PACKAGE BODY cua ' || c_package_name || '.');
        END IF;
    END;

    PROCEDURE execute_ddl(p_ddl CLOB) IS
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
    END;

    FUNCTION replace_once(p_source CLOB, p_old VARCHAR2, p_new CLOB) RETURN CLOB IS
        v_result CLOB;
        v_match  PLS_INTEGER;
    BEGIN
        v_match := DBMS_LOB.INSTR(p_source, p_old);
        IF v_match = 0 THEN
            RAISE_APPLICATION_ERROR(-20952,
                'Khong tim thay dieu kien ETD cu de nang cap.');
        END IF;

        DBMS_LOB.CREATETEMPORARY(v_result, TRUE);
        IF v_match > 1 THEN
            DBMS_LOB.COPY(v_result, p_source, v_match - 1, 1, 1);
        END IF;
        DBMS_LOB.APPEND(v_result, p_new);
        DBMS_LOB.COPY(v_result, p_source,
            DBMS_LOB.GETLENGTH(p_source) - v_match - LENGTH(p_old) + 1,
            DBMS_LOB.GETLENGTH(v_result) + 1,
            v_match + LENGTH(p_old));
        RETURN v_result;
    END;
BEGIN
    SELECT COUNT(*) INTO v_invalid
      FROM USER_PROCEDURES
     WHERE OBJECT_NAME = c_package_name
       AND PROCEDURE_NAME = 'GETDAYLYFLIGHT_GETALL_ADV';
    IF v_invalid = 0 THEN
        RAISE_APPLICATION_ERROR(-20950,
            'Chua co GetDaylyFlight_GetAll_ADV. Hay chay script 20261020 truoc.');
    END IF;

    get_package_body(v_body_old);
    IF DBMS_LOB.INSTR(v_body_old, 'REGEXP_LIKE(TRIM(P_ETD)') > 0 THEN
        DBMS_OUTPUT.PUT_LINE('Thong bao: ETD da ho tro tim kiem khoang gio; khong can nang cap lai.');
    ELSE
        v_body_new := replace_once(v_body_old, c_old_filter, c_new_filter);
        BEGIN
            execute_ddl(v_body_new);

        SELECT COUNT(*) INTO v_invalid
          FROM USER_OBJECTS
         WHERE OBJECT_NAME = c_package_name
           AND OBJECT_TYPE = 'PACKAGE BODY'
           AND STATUS <> 'VALID';
        SELECT COUNT(*) INTO v_errors
          FROM USER_ERRORS
         WHERE NAME = c_package_name
           AND TYPE = 'PACKAGE BODY';
        IF v_invalid > 0 OR v_errors > 0 THEN
            RAISE_APPLICATION_ERROR(-20953,
                'Compile package body loi; invalid=' || v_invalid || ', errors=' || v_errors);
        END IF;
            DBMS_OUTPUT.PUT_LINE('OK: da nang cap ETD tim kiem khoang gio cho GetDaylyFlight_GetAll_ADV.');
        EXCEPTION
            WHEN OTHERS THEN
                BEGIN
                    execute_ddl(v_body_old);
                EXCEPTION
                    WHEN OTHERS THEN
                        DBMS_OUTPUT.PUT_LINE('CANH BAO: khong the tu phuc hoi package body cu: ' || SQLERRM);
                END;
                RAISE;
        END;
    END IF;
END;
/

SELECT NAME, TYPE, LINE, POSITION, TEXT
  FROM USER_ERRORS
 WHERE NAME = 'FLIGHT_DAYFLIGHT'
 ORDER BY SEQUENCE;
