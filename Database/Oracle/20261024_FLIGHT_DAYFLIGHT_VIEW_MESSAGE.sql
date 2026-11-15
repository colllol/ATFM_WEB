-- Repair FLIGHT_DAYFLIGHT.View_Message for MessManagement.aspx.
-- Run the complete block in DBeaver while connected as schema owner ATFM.
-- This is DBeaver compatible: it deliberately contains no SQL*Plus SET/PROMPT commands.

DECLARE
    l_original       CLOB;
    l_replacement    CLOB;
    l_new_body       CLOB;
    l_in_target      BOOLEAN := FALSE;
    l_match_count    PLS_INTEGER := 0;
    l_cursor         INTEGER;
    l_result         INTEGER;
    l_compile_errors PLS_INTEGER;

    PROCEDURE append_text(p_target IN OUT NOCOPY CLOB, p_text VARCHAR2) IS
    BEGIN
        IF p_text IS NOT NULL THEN
            DBMS_LOB.WRITEAPPEND(p_target, LENGTH(p_text), p_text);
        END IF;
    END;

    PROCEDURE execute_clob(p_statement CLOB) IS
        v_cursor INTEGER;
        v_result INTEGER;
    BEGIN
        v_cursor := DBMS_SQL.OPEN_CURSOR;
        DBMS_SQL.PARSE(v_cursor, p_statement, DBMS_SQL.NATIVE);
        v_result := DBMS_SQL.EXECUTE(v_cursor);
        DBMS_SQL.CLOSE_CURSOR(v_cursor);
    EXCEPTION
        WHEN OTHERS THEN
            IF v_cursor IS NOT NULL AND DBMS_SQL.IS_OPEN(v_cursor) THEN
                DBMS_SQL.CLOSE_CURSOR(v_cursor);
            END IF;
            RAISE;
    END;
BEGIN
    IF USER <> 'ATFM' THEN
        RAISE_APPLICATION_ERROR(-20961,
            'Hay ket noi bang user ATFM tren dung PDB/service truoc khi chay.');
    END IF;

    DBMS_LOB.CREATETEMPORARY(l_original, TRUE);
    DBMS_LOB.CREATETEMPORARY(l_new_body, TRUE);
    DBMS_LOB.CREATETEMPORARY(l_replacement, TRUE);

    append_text(l_original, 'CREATE OR REPLACE ');
    append_text(l_new_body, 'CREATE OR REPLACE ');
    append_text(l_replacement, q'~
PROCEDURE View_Message(p_date VARCHAR2, P_OUT_CURSOR OUT T_CURSOR) IS
    v_flight_day DATE;
BEGIN
    v_flight_day := TO_DATE(TRIM(p_date), 'FXDD/MM/YYYY');

    OPEN P_OUT_CURSOR FOR
        SELECT ID,
               PART_NO,
               MESS_TYPE,
               CASE STATUS
                   WHEN 1 THEN 'Red'
                   WHEN 0 THEN '#000'
               END AS STATUS
          FROM T_PLAN_MESSAGE
         WHERE TRUNC(FLIGHTDATE) = v_flight_day
           AND UPPER(TRIM(MESS_TYPE)) IN
               ('LANDING FLIGHTS', 'OVER FLIGHTS', 'HVN MESSAGE')
         ORDER BY MESS_TYPE ASC, PART_NO ASC;
END View_Message;
~');

    FOR r IN (
        SELECT text
          FROM USER_SOURCE
         WHERE name = 'FLIGHT_DAYFLIGHT'
           AND type = 'PACKAGE BODY'
         ORDER BY line
    ) LOOP
        -- Keep a complete, compilable backup in memory before changing anything.
        append_text(l_original, r.text);

        IF NOT l_in_target
           AND REGEXP_LIKE(r.text, '^\s*PROCEDURE\s+View_Message\s*\(', 'i') THEN
            l_match_count := l_match_count + 1;
            l_in_target := TRUE;
            append_text(l_new_body, l_replacement);
        ELSIF l_in_target THEN
            IF REGEXP_LIKE(r.text, '^\s*END\s+View_Message\s*;', 'i') THEN
                l_in_target := FALSE;
            END IF;
        ELSE
            append_text(l_new_body, r.text);
        END IF;
    END LOOP;

    IF l_match_count <> 1 OR l_in_target THEN
        RAISE_APPLICATION_ERROR(-20962,
            'Khong tim thay dung mot procedure View_Message hoan chinh trong FLIGHT_DAYFLIGHT.');
    END IF;

    BEGIN
        execute_clob(l_new_body);

        SELECT COUNT(*)
          INTO l_compile_errors
          FROM USER_ERRORS
         WHERE name = 'FLIGHT_DAYFLIGHT'
           AND type = 'PACKAGE BODY';

        IF l_compile_errors > 0 THEN
            execute_clob(l_original);
            RAISE_APPLICATION_ERROR(-20963,
                'FLIGHT_DAYFLIGHT co ' || l_compile_errors
                || ' loi bien dich; da khoi phuc package body cu.');
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            'Da cap nhat FLIGHT_DAYFLIGHT.View_Message cho MessManagement.');
    EXCEPTION
        WHEN OTHERS THEN
            BEGIN
                execute_clob(l_original);
            EXCEPTION
                WHEN OTHERS THEN NULL;
            END;
            RAISE;
    END;

    IF DBMS_LOB.ISTEMPORARY(l_original) = 1 THEN
        DBMS_LOB.FREETEMPORARY(l_original);
    END IF;
    IF DBMS_LOB.ISTEMPORARY(l_new_body) = 1 THEN
        DBMS_LOB.FREETEMPORARY(l_new_body);
    END IF;
    IF DBMS_LOB.ISTEMPORARY(l_replacement) = 1 THEN
        DBMS_LOB.FREETEMPORARY(l_replacement);
    END IF;
END;
/


PLS-00323: subprogram or cursor 'GETDAYLYFLIGHT_GETALL_ADV' is declared in a package specification and must be defined in the package body
