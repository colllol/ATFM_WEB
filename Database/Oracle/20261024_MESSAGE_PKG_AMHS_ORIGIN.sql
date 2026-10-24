-- ============================================================================
-- Ensure MESSAGE_PKG.message_send_one_amhs uses the Origin entered on screen.
-- Run as schema ATFM in DBeaver: Execute SQL Script (Alt+X).
-- The script changes only the AMHS single-message call and restores the prior
-- package body automatically if compilation fails.
-- ============================================================================

DECLARE
    v_body          CLOB;
    v_new_body      CLOB;
    v_call_old_count PLS_INTEGER;
    v_call_new_count PLS_INTEGER;
    v_from_old_count PLS_INTEGER;
    v_from_new_count PLS_INTEGER;
    v_compile_error PLS_INTEGER;
    v_proc_start     PLS_INTEGER;
    v_proc_end       PLS_INTEGER;
    v_proc_text      VARCHAR2(32767);

    c_old_pattern CONSTANT VARCHAR2(1000) :=
        'p_out[[:space:]]*:=[[:space:]]*insertOutbox_AMHS[[:space:]]*\([[:space:]]*p_Header[[:space:]]*,[[:space:]]*null[[:space:]]*,[[:space:]]*p_ToAdd[[:space:]]*,[[:space:]]*p_content[[:space:]]*\)[[:space:]]*;';
    c_new_pattern CONSTANT VARCHAR2(1000) :=
        'p_out[[:space:]]*:=[[:space:]]*insertOutbox_AMHS[[:space:]]*\([[:space:]]*p_Header[[:space:]]*,[[:space:]]*p_Origin[[:space:]]*,[[:space:]]*p_ToAdd[[:space:]]*,[[:space:]]*p_content[[:space:]]*\)[[:space:]]*;';
    c_from_old_pattern CONSTANT VARCHAR2(1000) :=
        'where[[:space:]]+name[[:space:]]*=[[:space:]]*''VVVVZGZX''[[:space:]]+and[[:space:]]+scheme[[:space:]]*=[[:space:]]*''C''[[:space:]]+and[[:space:]]+rownum[[:space:]]*<[[:space:]]*2';
    c_from_new_pattern CONSTANT VARCHAR2(1000) :=
        'where[[:space:]]+name[[:space:]]*=[[:space:]]*NVL[[:space:]]*\([[:space:]]*NULLIF[[:space:]]*\([[:space:]]*TRIM[[:space:]]*\([[:space:]]*p_origin[[:space:]]*\)[[:space:]]*,[[:space:]]*''''[[:space:]]*\)[[:space:]]*,[[:space:]]*''VVVVZGZX''[[:space:]]*\)[[:space:]]+and[[:space:]]+scheme[[:space:]]*=[[:space:]]*''C''[[:space:]]+and[[:space:]]+rownum[[:space:]]*<[[:space:]]*2';
BEGIN
    IF USER <> 'ATFM' THEN
        RAISE_APPLICATION_ERROR(-20951, 'Hay ket noi bang user ATFM tren dung PDB/service truoc khi chay');
    END IF;

    DBMS_METADATA.SET_TRANSFORM_PARAM(DBMS_METADATA.SESSION_TRANSFORM, 'SQLTERMINATOR', FALSE);
    v_body := DBMS_METADATA.GET_DDL('PACKAGE_BODY', 'MESSAGE_PKG', USER);
    -- MESSAGE_PKG contains other AMHS calls and commented examples.  Limit
    -- this replacement to the single procedure used by the Send AMHS button.
    v_proc_start := DBMS_LOB.INSTR(UPPER(v_body), 'PROCEDURE MESSAGE_SEND_ONE_AMHS');
    v_proc_end := DBMS_LOB.INSTR(UPPER(v_body), 'END MESSAGE_SEND_ONE_AMHS;', v_proc_start);
    IF v_proc_start = 0 OR v_proc_end = 0 OR v_proc_end - v_proc_start > 32700 THEN
        RAISE_APPLICATION_ERROR(-20952, 'Khong tim thay procedure message_send_one_amhs duy nhat trong MESSAGE_PKG.');
    END IF;
    v_proc_end := v_proc_end + LENGTH('END MESSAGE_SEND_ONE_AMHS;') - 1;
    v_proc_text := DBMS_LOB.SUBSTR(v_body, v_proc_end - v_proc_start + 1, v_proc_start);

    v_call_old_count := REGEXP_COUNT(v_proc_text, c_old_pattern, 1, 'in');
    v_call_new_count := REGEXP_COUNT(v_proc_text, c_new_pattern, 1, 'in');
    v_from_old_count := REGEXP_COUNT(v_body, c_from_old_pattern, 1, 'in');
    v_from_new_count := REGEXP_COUNT(v_body, c_from_new_pattern, 1, 'in');

    IF (v_call_old_count NOT IN (0, 1))
       OR (v_call_old_count = 0 AND v_call_new_count <> 1)
       OR (v_from_old_count NOT IN (0, 1))
       OR (v_from_old_count = 0 AND v_from_new_count <> 1)
    THEN
        RAISE_APPLICATION_ERROR(
            -20952,
            'Khong xac dinh duoc duy nhat loi goi AMHS trong message_send_one_amhs. CALL OLD/NEW='
            || v_call_old_count || '/' || v_call_new_count
            || '; FROM OLD/NEW=' || v_from_old_count || '/' || v_from_new_count
        );
    END IF;

    IF v_call_old_count = 0 AND v_from_old_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('MESSAGE_PKG da su dung P_ORIGIN; khong can cap nhat.');
    ELSE
        v_new_body := v_body;
        IF v_call_old_count = 1 THEN
            v_new_body := REGEXP_REPLACE(
                v_new_body,
                c_old_pattern,
                'p_out := insertOutbox_AMHS(p_Header, p_Origin, p_ToAdd, p_content);',
                v_proc_start,
                1,
                'in');
        END IF;
        IF v_from_old_count = 1 THEN
            v_new_body := REGEXP_REPLACE(
                v_new_body,
                c_from_old_pattern,
                'WHERE NAME = NVL(NULLIF(TRIM(p_origin), ''''), ''VVVVZGZX'') AND scheme = ''C'' AND rownum < 2',
                1,
                1,
                'in');
        END IF;
        BEGIN
            EXECUTE IMMEDIATE v_new_body;
            SELECT COUNT(*) INTO v_compile_error
              FROM USER_ERRORS
             WHERE NAME = 'MESSAGE_PKG'
               AND TYPE = 'PACKAGE BODY';
            IF v_compile_error > 0 THEN
                EXECUTE IMMEDIATE v_body;
                RAISE_APPLICATION_ERROR(-20953, 'MESSAGE_PKG BODY co ' || v_compile_error || ' loi bien dich; da phuc hoi body cu');
            END IF;
            DBMS_OUTPUT.PUT_LINE('Da cap nhat MESSAGE_PKG.message_send_one_amhs dung P_ORIGIN.');
        EXCEPTION
            WHEN OTHERS THEN
                BEGIN
                    EXECUTE IMMEDIATE v_body;
                EXCEPTION WHEN OTHERS THEN NULL;
                END;
                RAISE;
        END;
    END IF;
END;
/

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME = 'MESSAGE_PKG'
   AND OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY')
 ORDER BY OBJECT_TYPE;

SELECT LINE, TEXT
  FROM USER_SOURCE
 WHERE NAME = 'MESSAGE_PKG'
   AND TYPE = 'PACKAGE BODY'
   AND
   (
       UPPER(TEXT) LIKE '%INSERTOUTBOX_AMHS(P_HEADER, P_ORIGIN%'
       OR UPPER(TEXT) LIKE '%NVL(NULLIF(TRIM(P_ORIGIN)%'
   )
 ORDER BY LINE;
