-- ============================================================================
-- PERM_PKG.PAcceptedPermSC: cap nhat T_PERMMASTER_SC.ISACCEPT = 1 sau khi
-- render lich bay thanh cong. UPDATE nam cung transaction voi INSERT schedule.
-- Script idempotent, tu phuc hoi PACKAGE BODY cu neu bien dich that bai.
-- ============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DECLARE
    c_package_name CONSTANT VARCHAR2(30) := 'PERM_PKG';
    c_marker       CONSTANT VARCHAR2(100) :=
        '-- 2026-10-28: mark T_PERMMASTER_SC accepted';
    l_original     CLOB;
    l_body         CLOB;
    l_scope_pos    PLS_INTEGER;
    l_end_pos      PLS_INTEGER;
    l_insert_pos   PLS_INTEGER;
    l_column_count PLS_INTEGER;
    l_error_count  PLS_INTEGER;
    l_cursor       INTEGER;

    PROCEDURE parse_ddl(p_ddl IN CLOB) IS
    BEGIN
        l_cursor := DBMS_SQL.OPEN_CURSOR;
        DBMS_SQL.PARSE(l_cursor, p_ddl, DBMS_SQL.NATIVE);
        DBMS_SQL.CLOSE_CURSOR(l_cursor);
        l_cursor := NULL;
    EXCEPTION
        WHEN OTHERS THEN
            IF l_cursor IS NOT NULL AND DBMS_SQL.IS_OPEN(l_cursor) THEN
                DBMS_SQL.CLOSE_CURSOR(l_cursor);
            END IF;
            RAISE;
    END parse_ddl;

    PROCEDURE insert_text
    (
        io_text IN OUT NOCOPY CLOB,
        p_pos   IN PLS_INTEGER,
        p_text  IN VARCHAR2
    ) IS
        l_new        CLOB;
        l_prefix_len PLS_INTEGER := p_pos - 1;
        l_suffix_len PLS_INTEGER := DBMS_LOB.GETLENGTH(io_text) - p_pos + 1;
    BEGIN
        DBMS_LOB.CREATETEMPORARY(l_new, TRUE);
        IF l_prefix_len > 0 THEN
            DBMS_LOB.COPY(l_new, io_text, l_prefix_len, 1, 1);
        END IF;
        DBMS_LOB.WRITEAPPEND(l_new, LENGTH(p_text), p_text);
        IF l_suffix_len > 0 THEN
            DBMS_LOB.COPY(
                l_new,
                io_text,
                l_suffix_len,
                DBMS_LOB.GETLENGTH(l_new) + 1,
                p_pos
            );
        END IF;
        io_text := l_new;
    END insert_text;
BEGIN
    IF USER <> 'ATFM' THEN
        RAISE_APPLICATION_ERROR(-20951, 'Hay ket noi bang user ATFM truoc khi chay');
    END IF;

    SELECT COUNT(*)
      INTO l_column_count
      FROM USER_TAB_COLUMNS
     WHERE TABLE_NAME = 'T_PERMMASTER_SC'
       AND COLUMN_NAME = 'ISACCEPT';

    IF l_column_count = 0 THEN
        EXECUTE IMMEDIATE
            'ALTER TABLE T_PERMMASTER_SC ADD '
            || '(ISACCEPT NUMBER(1) DEFAULT 0 NOT NULL)';
        DBMS_OUTPUT.PUT_LINE('Da tao T_PERMMASTER_SC.ISACCEPT NUMBER(1) DEFAULT 0 NOT NULL.');
    ELSIF l_column_count <> 1 THEN
        RAISE_APPLICATION_ERROR(-20952, 'T_PERMMASTER_SC.ISACCEPT khong hop le');
    END IF;

    DBMS_METADATA.SET_TRANSFORM_PARAM(
        DBMS_METADATA.SESSION_TRANSFORM,
        'SQLTERMINATOR',
        FALSE
    );
    l_original := DBMS_METADATA.GET_DDL('PACKAGE_BODY', c_package_name, USER);

    IF DBMS_LOB.INSTR(l_original, c_marker) > 0 THEN
        DBMS_OUTPUT.PUT_LINE('PERM_PKG.PAcceptedPermSC da cap nhat ISACCEPT; khong can sua lai.');
    ELSE
        l_scope_pos := REGEXP_INSTR(
            l_original,
            'PROCEDURE[[:space:]]+PACCEPTEDPERMSC',
            1, 1, 0, 'in'
        );

        IF l_scope_pos = 0 THEN
            RAISE_APPLICATION_ERROR(-20953, 'Khong tim thay PAcceptedPermSC trong PERM_PKG BODY');
        END IF;

        l_end_pos := REGEXP_INSTR(
            l_original,
            'END[[:space:]]+PACCEPTEDPERMSC[[:space:]]*;',
            l_scope_pos, 1, 0, 'in'
        );
        l_insert_pos := REGEXP_INSTR(
            l_original,
            'COMMIT[[:space:]]*;[[:space:]]*P_RETURN_CODE[[:space:]]*:=[[:space:]]*1[[:space:]]*;',
            l_scope_pos, 1, 0, 'in'
        );

        IF l_end_pos = 0 OR l_insert_pos = 0 OR l_insert_pos >= l_end_pos THEN
            RAISE_APPLICATION_ERROR(
                -20953,
                'Khong tim thay vi tri COMMIT/P_RETURN_CODE trong PAcceptedPermSC'
            );
        END IF;

        l_body := l_original;
        insert_text(
            l_body,
            l_insert_pos,
              '    ' || c_marker || CHR(10)
            || '    UPDATE T_PERMMASTER_SC' || CHR(10)
            || '       SET ISACCEPT = 1' || CHR(10)
            || '     WHERE PERM_ID = P_ID;' || CHR(10) || CHR(10)
            || '    IF SQL%ROWCOUNT = 0 THEN' || CHR(10)
            || '        ROLLBACK;' || CHR(10)
            || '        P_RETURN_CODE := -4;' || CHR(10)
            || '        RETURN;' || CHR(10)
            || '    END IF;' || CHR(10) || CHR(10)
        );

        BEGIN
            parse_ddl(l_body);

            SELECT COUNT(*)
              INTO l_error_count
              FROM USER_ERRORS
             WHERE NAME = c_package_name
               AND TYPE = 'PACKAGE BODY';

            IF l_error_count > 0 THEN
                RAISE_APPLICATION_ERROR(
                    -20954,
                    'PERM_PKG BODY co ' || l_error_count || ' loi bien dich'
                );
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                BEGIN
                    parse_ddl(l_original);
                EXCEPTION
                    WHEN OTHERS THEN
                        DBMS_OUTPUT.PUT_LINE('WARNING: khong phuc hoi duoc PACKAGE BODY cu: ' || SQLERRM);
                END;
                RAISE;
        END;

        DBMS_OUTPUT.PUT_LINE('Da cap nhat PAcceptedPermSC: ISACCEPT = 1 sau khi render thanh cong.');
    END IF;
END;
/

SELECT OBJECT_TYPE, OBJECT_NAME, STATUS
  FROM USER_OBJECTS
 WHERE OBJECT_NAME = 'PERM_PKG'
   AND OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY')
 ORDER BY OBJECT_TYPE;

SELECT TYPE, LINE, POSITION, TEXT
  FROM USER_ERRORS
 WHERE NAME = 'PERM_PKG'
 ORDER BY SEQUENCE;

-- Kiem tra sau khi bam Accepted tren form:
-- SELECT PERM_ID, ISACCEPT
--   FROM T_PERMMASTER_SC
--  WHERE PERM_ID = :P_ID;

