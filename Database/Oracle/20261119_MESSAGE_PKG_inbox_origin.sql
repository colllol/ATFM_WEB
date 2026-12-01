-- Inbox.aspx: P_ORIGIN must search ORIGIN, not FROM_PL (recipient addresses).
-- Run the complete script as ATFM on the database used by ATFM_API.
-- Export a backup of the current MESSAGE_PKG body before running this script.
-- Changes only the three P_ORIGIN filter expressions inside:
--   MESSAGE_PKG.GetInboxBySearch:        1 predicate
--   MESSAGE_PKG.GetInboxBySearchLogFile: 2 predicates (count and data)
-- No signature/cursor/pagination/date/content/NBR changes; no table DML.
-- Other MESSAGE_PKG procedures, including sending, remain byte-for-byte intact.
-- The package body is replaced only after all guards pass. If compilation
-- fails, the original VALID body is restored. Run during a quiet period:
-- Oracle package DDL implicitly commits and may invalidate active package state.

DECLARE
    L_ORIGINAL CLOB;
    L_NEW_BODY CLOB;
    L_ROUTINE CLOB;
    L_TARGET VARCHAR2(128);
    L_SEEN PLS_INTEGER := 0;
    L_CHANGED PLS_INTEGER := 0;
    L_ERRORS PLS_INTEGER;
    L_VALID PLS_INTEGER;
    L_ATTEMPTED BOOLEAN := FALSE;
    L_FAILURE VARCHAR2(2000);

    C_OLD_EXPR CONSTANT VARCHAR2(512) :=
        'UPPER[[:space:]]*\([[:space:]]*r[.]FROM_PL[[:space:]]*\)';
    C_OLD_FILTER CONSTANT VARCHAR2(512) := q'~UPPER[[:space:]]*\([[:space:]]*r[.]FROM_PL[[:space:]]*\)[[:space:]]+LIKE[[:space:]]*'%'[[:space:]]*\|\|[[:space:]]*UPPER[[:space:]]*\([[:space:]]*TRIM[[:space:]]*\([[:space:]]*p_origin[[:space:]]*\)[[:space:]]*\)[[:space:]]*\|\|[[:space:]]*'%'~';
    C_NEW_FILTER CONSTANT VARCHAR2(512) := q'~UPPER[[:space:]]*\([[:space:]]*r[.]ORIGIN[[:space:]]*\)[[:space:]]+LIKE[[:space:]]*'%'[[:space:]]*\|\|[[:space:]]*UPPER[[:space:]]*\([[:space:]]*TRIM[[:space:]]*\([[:space:]]*p_origin[[:space:]]*\)[[:space:]]*\)[[:space:]]*\|\|[[:space:]]*'%'~';

    PROCEDURE AppendText(P_TARGET IN OUT NOCOPY CLOB, P_TEXT VARCHAR2) IS
    BEGIN
        IF P_TEXT IS NOT NULL THEN
            DBMS_LOB.WRITEAPPEND(P_TARGET, LENGTH(P_TEXT), P_TEXT);
        END IF;
    END AppendText;

    -- This helper performs only in-memory text changes; used by offline/Oracle tests.
    FUNCTION PatchRoutine(P_TEXT CLOB, P_EXPECTED PLS_INTEGER) RETURN CLOB IS
        V_OLD PLS_INTEGER := REGEXP_COUNT(P_TEXT, C_OLD_FILTER, 1, 'i');
        V_REFS PLS_INTEGER := REGEXP_COUNT(P_TEXT, C_OLD_EXPR, 1, 'i');
        V_NEW PLS_INTEGER := REGEXP_COUNT(P_TEXT, C_NEW_FILTER, 1, 'i');
    BEGIN
        IF V_OLD = P_EXPECTED AND V_REFS = P_EXPECTED AND V_NEW = 0 THEN
            RETURN REGEXP_REPLACE(P_TEXT, C_OLD_EXPR, 'UPPER(r.ORIGIN)', 1, 0, 'i');
        ELSIF V_OLD = 0 AND V_REFS = 0 AND V_NEW = P_EXPECTED THEN
            RETURN P_TEXT; -- Already corrected; do not recreate the package needlessly.
        END IF;
        RAISE_APPLICATION_ERROR(-20071, 'Khong dung cau truc loc ORIGIN du kien; dung lai, khong sua package.');
    END PatchRoutine;

    PROCEDURE ExecuteBody(P_BODY CLOB) IS
        V_CURSOR INTEGER := DBMS_SQL.OPEN_CURSOR;
        V_RESULT INTEGER;
    BEGIN
        DBMS_SQL.PARSE(V_CURSOR, P_BODY, DBMS_SQL.NATIVE);
        V_RESULT := DBMS_SQL.EXECUTE(V_CURSOR);
        DBMS_SQL.CLOSE_CURSOR(V_CURSOR);
    EXCEPTION WHEN OTHERS THEN
        IF DBMS_SQL.IS_OPEN(V_CURSOR) THEN DBMS_SQL.CLOSE_CURSOR(V_CURSOR); END IF;
        RAISE;
    END ExecuteBody;

    PROCEDURE FreeLobs IS
    BEGIN
        IF L_ORIGINAL IS NOT NULL AND DBMS_LOB.ISTEMPORARY(L_ORIGINAL) = 1 THEN DBMS_LOB.FREETEMPORARY(L_ORIGINAL); END IF;
        IF L_NEW_BODY IS NOT NULL AND DBMS_LOB.ISTEMPORARY(L_NEW_BODY) = 1 THEN DBMS_LOB.FREETEMPORARY(L_NEW_BODY); END IF;
        IF L_ROUTINE IS NOT NULL AND DBMS_LOB.ISTEMPORARY(L_ROUTINE) = 1 THEN DBMS_LOB.FREETEMPORARY(L_ROUTINE); END IF;
    END FreeLobs;
BEGIN
    IF USER <> 'ATFM' THEN
        RAISE_APPLICATION_ERROR(-20072, 'Hay ket noi bang ATFM tren dung database cua API.');
    END IF;
    SELECT COUNT(*) INTO L_VALID FROM USER_OBJECTS
    WHERE OBJECT_NAME = 'MESSAGE_PKG' AND OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY') AND STATUS = 'VALID';
    IF L_VALID <> 2 THEN
        RAISE_APPLICATION_ERROR(-20073, 'MESSAGE_PKG phai co ca specification va body VALID truoc khi sua.');
    END IF;
    SELECT COUNT(*) INTO L_VALID FROM USER_TAB_COLUMNS
    WHERE TABLE_NAME IN ('T_RECEIVE_LOG', 'T_RECEIVE_LOGFILE') AND COLUMN_NAME = 'ORIGIN'
      AND DATA_TYPE IN ('VARCHAR2', 'NVARCHAR2', 'CHAR', 'NCHAR');
    IF L_VALID <> 2 THEN
        RAISE_APPLICATION_ERROR(-20074, 'Can cot ORIGIN kieu chuoi tren ca hai bang nhan dien van.');
    END IF;

    DBMS_LOB.CREATETEMPORARY(L_ORIGINAL, TRUE);
    DBMS_LOB.CREATETEMPORARY(L_NEW_BODY, TRUE);
    DBMS_LOB.CREATETEMPORARY(L_ROUTINE, TRUE);
    AppendText(L_ORIGINAL, 'CREATE OR REPLACE ');
    AppendText(L_NEW_BODY, 'CREATE OR REPLACE ');

    FOR R IN (SELECT TEXT FROM USER_SOURCE WHERE NAME = 'MESSAGE_PKG' AND TYPE = 'PACKAGE BODY' ORDER BY LINE) LOOP
        AppendText(L_ORIGINAL, R.TEXT);
        IF L_TARGET IS NULL THEN
            IF REGEXP_LIKE(R.TEXT, '^[[:space:]]*PROCEDURE[[:space:]]+GetInboxBySearch[[:space:]]*\(', 'i') THEN
                L_TARGET := 'GetInboxBySearch';
            ELSIF REGEXP_LIKE(R.TEXT, '^[[:space:]]*PROCEDURE[[:space:]]+GetInboxBySearchLogFile[[:space:]]*\(', 'i') THEN
                L_TARGET := 'GetInboxBySearchLogFile';
            END IF;
        END IF;
        IF L_TARGET IS NULL THEN
            AppendText(L_NEW_BODY, R.TEXT);
        ELSE
            AppendText(L_ROUTINE, R.TEXT);
            IF REGEXP_LIKE(R.TEXT, '^[[:space:]]*END[[:space:]]+' || L_TARGET || '[[:space:]]*;', 'i') THEN
                DECLARE
                    V_EXPECTED PLS_INTEGER := CASE WHEN L_TARGET = 'GetInboxBySearch' THEN 1 ELSE 2 END;
                    V_PATCHED CLOB;
                BEGIN
                    V_PATCHED := PatchRoutine(L_ROUTINE, V_EXPECTED);
                    IF DBMS_LOB.COMPARE(L_ROUTINE, V_PATCHED) <> 0 THEN L_CHANGED := L_CHANGED + 1; END IF;
                    DBMS_LOB.APPEND(L_NEW_BODY, V_PATCHED);
                END;
                DBMS_LOB.TRIM(L_ROUTINE, 0);
                L_SEEN := L_SEEN + 1;
                L_TARGET := NULL;
            END IF;
        END IF;
    END LOOP;
    IF L_SEEN <> 2 OR L_TARGET IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(-20075, 'Khong tim thay dung hai procedure hoan chinh; khong sua package.');
    END IF;
    IF L_CHANGED > 0 THEN
        L_ATTEMPTED := TRUE;
        ExecuteBody(L_NEW_BODY);
        SELECT COUNT(*) INTO L_ERRORS FROM USER_ERRORS WHERE NAME = 'MESSAGE_PKG' AND TYPE = 'PACKAGE BODY' AND ATTRIBUTE = 'ERROR';
        IF L_ERRORS > 0 THEN
            RAISE_APPLICATION_ERROR(-20076, 'Package body moi co loi bien dich; se khoi phuc body cu.');
        END IF;
        DBMS_OUTPUT.PUT_LINE('Da sua P_ORIGIN loc cot ORIGIN trong hai procedure Inbox.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('Hai procedure da loc ORIGIN dung; khong thay doi package.');
    END IF;
    FreeLobs;
EXCEPTION WHEN OTHERS THEN
    L_FAILURE := SUBSTR(SQLERRM, 1, 2000);
    IF L_ATTEMPTED THEN
        BEGIN
            ExecuteBody(L_ORIGINAL);
            SELECT COUNT(*) INTO L_ERRORS FROM USER_ERRORS WHERE NAME = 'MESSAGE_PKG' AND TYPE = 'PACKAGE BODY' AND ATTRIBUTE = 'ERROR';
            IF L_ERRORS > 0 THEN RAISE_APPLICATION_ERROR(-20077, 'Body cu khong VALID sau khoi phuc.'); END IF;
            DBMS_OUTPUT.PUT_LINE('Da khoi phuc body cu sau loi: ' || L_FAILURE);
        EXCEPTION WHEN OTHERS THEN
            FreeLobs;
            RAISE_APPLICATION_ERROR(-20078, SUBSTR('Can khoi phuc MESSAGE_PKG tu backup. Loi goc: '
                || L_FAILURE || '; loi khoi phuc: ' || SQLERRM, 1, 2000));
        END;
    END IF;
    FreeLobs;
    RAISE;
END;
/

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS FROM USER_OBJECTS
WHERE OBJECT_NAME = 'MESSAGE_PKG' ORDER BY OBJECT_TYPE;
SELECT NAME, TYPE, LINE, POSITION, TEXT FROM USER_ERRORS
WHERE NAME = 'MESSAGE_PKG' ORDER BY TYPE, SEQUENCE;
