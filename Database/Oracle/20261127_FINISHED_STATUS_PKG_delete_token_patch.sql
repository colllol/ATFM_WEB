-- Chay bang ATFM sau 20261127_FINISHED_ACCEPT_PKG_spec/body.sql.
-- Chi them ROWID + SHA256 snapshot vao GET_FINISHED_FLIGHTS, giu nguyen bo loc hien co.
-- DDL auto-commit: dung ket noi trien khai rieng, backup SPEC/BODY truoc khi chay.
DECLARE
    L_BODY CLOB;
    L_NEW CLOB;
    L_SQL CLOB;
    L_PROC VARCHAR2(32767);
    L_EXPR VARCHAR2(32767);
    L_OLD_EXPR VARCHAR2(32767);
    L_START PLS_INTEGER;
    L_END PLS_INTEGER;
    L_POS PLS_INTEGER;
    L_SIZE PLS_INTEGER;
    L_ERRORS PLS_INTEGER;
    L_BEGIN_MARK CONSTANT VARCHAR2(100) := '/* FAA_DELETE_TOKEN_BEGIN */';
    L_END_MARK CONSTANT VARCHAR2(100) := '/* FAA_DELETE_TOKEN_END */';
        FUNCTION BUILD_DELETE_VERSION_EXPR(P_ALIAS VARCHAR2, P_ROWID_EXPR VARCHAR2) RETURN VARCHAR2 IS
            L_EXPR VARCHAR2(32767) := 'RAWTOHEX(STANDARD_HASH(' || P_ROWID_EXPR;
            L_COUNT PLS_INTEGER := 0;
        BEGIN
            -- Hash typed column values separately: dates/numbers are not NLS-formatted.
            -- Concatenating 64-char hashes avoids concatenating long free-text columns.
            FOR C IN (SELECT COLUMN_NAME, DATA_TYPE FROM USER_TAB_COLUMNS
                      WHERE TABLE_NAME='T_FINISHED_FLIGHTS' AND COLUMN_ID IS NOT NULL ORDER BY COLUMN_ID) LOOP
                IF C.DATA_TYPE NOT IN ('NUMBER','FLOAT','BINARY_FLOAT','BINARY_DOUBLE','DATE','CHAR','VARCHAR2','NCHAR','NVARCHAR2','RAW')
                   OR C.COLUMN_NAME IN ('DELETE_ROW_ID','DELETE_ROW_VERSION') THEN
                    RAISE_APPLICATION_ERROR(-20181,'Unsupported delete snapshot column: ' || C.COLUMN_NAME);
                END IF;
                L_COUNT := L_COUNT + 1;
                IF L_COUNT > 58 THEN RAISE_APPLICATION_ERROR(-20181,'Delete snapshot exceeds safe SQL string size'); END IF;
                L_EXPR := L_EXPR || '||''|''||NVL(RAWTOHEX(STANDARD_HASH(' || P_ALIAS || '."'
                    || REPLACE(C.COLUMN_NAME,'"','""') || '",''SHA256'')),''~'')';
            END LOOP;
            IF L_COUNT=0 THEN RAISE_APPLICATION_ERROR(-20181,'T_FINISHED_FLIGHTS metadata not found'); END IF;
            RETURN L_EXPR || ',''SHA256''))';
        END BUILD_DELETE_VERSION_EXPR;
BEGIN
    IF SYS_CONTEXT('USERENV','SESSION_USER')<>'ATFM' OR SYS_CONTEXT('USERENV','CURRENT_SCHEMA')<>'ATFM' THEN
        RAISE_APPLICATION_ERROR(-20184,'Run this patch connected as ATFM on the intended database');
    END IF;
    DBMS_LOB.CREATETEMPORARY(L_BODY,TRUE);
    FOR R IN (SELECT TEXT FROM USER_SOURCE WHERE NAME='FINISHED_STATUS_PKG' AND TYPE='PACKAGE BODY' ORDER BY LINE) LOOP
        IF R.TEXT IS NOT NULL THEN DBMS_LOB.WRITEAPPEND(L_BODY,LENGTH(R.TEXT),R.TEXT); END IF;
    END LOOP;
    IF DBMS_LOB.GETLENGTH(L_BODY)=0 THEN RAISE_APPLICATION_ERROR(-20184,'FINISHED_STATUS_PKG body not found'); END IF;
    IF REGEXP_COUNT(L_BODY,'PROCEDURE[[:space:]]+GET_FINISHED_FLIGHTS[[:space:]]*\(',1,'i')<>1 THEN
        RAISE_APPLICATION_ERROR(-20184,'Expected exactly one GET_FINISHED_FLIGHTS; no DDL executed');
    END IF;
    L_START := REGEXP_INSTR(L_BODY,'PROCEDURE[[:space:]]+GET_FINISHED_FLIGHTS[[:space:]]*\(',1,1,0,'i');
    L_END := REGEXP_INSTR(L_BODY,'END[[:space:]]+GET_FINISHED_FLIGHTS[[:space:]]*;',L_START,1,1,'i');
    IF L_END<=L_START OR L_END-L_START>32767 THEN
        RAISE_APPLICATION_ERROR(-20184,'Unsupported procedure size/boundary; no DDL executed');
    END IF;
    L_PROC := DBMS_LOB.SUBSTR(L_BODY,L_END-L_START,L_START);
    -- Existing Export requests PAGESIZE=100000; do not hash all export/pending rows.
    L_EXPR := 'CASE WHEN NVL(P_ISACCEPTED,0)=1 AND NVL(PAGESIZE,100)<100000 THEN '
        || BUILD_DELETE_VERSION_EXPR('page_data','page_data.DELETE_ROW_ID') || ' ELSE CAST(NULL AS VARCHAR2(64)) END';
    IF INSTR(L_PROC,L_BEGIN_MARK)>0 THEN
        IF REGEXP_COUNT(L_PROC,'FAA_DELETE_TOKEN_BEGIN')<>1 OR REGEXP_COUNT(L_PROC,'FAA_DELETE_TOKEN_END')<>1
           OR REGEXP_COUNT(L_PROC,'ROWIDTOCHAR\(t\.ROWID\)[[:space:]]+AS[[:space:]]+DELETE_ROW_ID',1,'i')<>1 THEN
            RAISE_APPLICATION_ERROR(-20184,'Existing delete token markers do not match; no DDL executed');
        END IF;
        L_POS := INSTR(L_PROC,L_BEGIN_MARK)+LENGTH(L_BEGIN_MARK);
        L_SIZE := INSTR(L_PROC,L_END_MARK)-L_POS;
        L_OLD_EXPR := TRIM(SUBSTR(L_PROC,L_POS,L_SIZE));
        IF L_OLD_EXPR=L_EXPR THEN
            DBMS_OUTPUT.PUT_LINE('GET_FINISHED_FLIGHTS delete token is already current; no DDL executed.');
            DBMS_LOB.FREETEMPORARY(L_BODY);
            RETURN;
        END IF;
        -- Refresh the expression if supported table columns changed since the previous deployment.
        L_PROC := SUBSTR(L_PROC,1,L_POS-1) || ' ' || L_EXPR || ' ' || SUBSTR(L_PROC,L_POS+L_SIZE);
    ELSE
        IF INSTR(UPPER(L_PROC),'DELETE_ROW_ID')>0 OR INSTR(UPPER(L_PROC),'DELETE_ROW_VERSION')>0
           OR REGEXP_COUNT(L_PROC,'SELECT[[:space:]]+page_data\.\*[[:space:]]+FROM',1,'i')<>1
           OR REGEXP_COUNT(L_PROC,'t\.\*[[:space:]]+FROM[[:space:]]+T_FINISHED_FLIGHTS[[:space:]]+t',1,'i')<>1
           OR REGEXP_COUNT(L_PROC,'t\.FLIGHT_ID([[:space:]]*\)[[:space:]]+AS[[:space:]]+RNUM)',1,'i')<>1 THEN
            RAISE_APPLICATION_ERROR(-20184,'Live SELECT differs from expected pattern; no DDL executed. Review its source first.');
        END IF;
        L_PROC := REGEXP_REPLACE(L_PROC,'SELECT[[:space:]]+page_data\.\*[[:space:]]+FROM',
            'SELECT page_data.*, ' || L_BEGIN_MARK || ' ' || L_EXPR || ' ' || L_END_MARK || ' AS DELETE_ROW_VERSION FROM',1,1,'i');
        L_PROC := REGEXP_REPLACE(L_PROC,'t\.\*[[:space:]]+FROM[[:space:]]+T_FINISHED_FLIGHTS[[:space:]]+t',
            't.*, ROWIDTOCHAR(t.ROWID) AS DELETE_ROW_ID FROM T_FINISHED_FLIGHTS t',1,1,'i');
        -- Physical tie-breaker prevents identical FLIGHT_ID rows from swapping between pages.
        L_PROC := REGEXP_REPLACE(L_PROC,'t\.FLIGHT_ID([[:space:]]*\)[[:space:]]+AS[[:space:]]+RNUM)',
            't.FLIGHT_ID, t.ROWID\1',1,1,'i');
    END IF;
    DBMS_LOB.CREATETEMPORARY(L_NEW,TRUE);
    IF L_START>1 THEN DBMS_LOB.COPY(L_NEW,L_BODY,L_START-1,1,1); END IF;
    DBMS_LOB.WRITEAPPEND(L_NEW,LENGTH(L_PROC),L_PROC);
    L_SIZE := DBMS_LOB.GETLENGTH(L_BODY)-L_END+1;
    IF L_SIZE>0 THEN DBMS_LOB.COPY(L_NEW,L_BODY,L_SIZE,DBMS_LOB.GETLENGTH(L_NEW)+1,L_END); END IF;
    L_SQL := 'CREATE OR REPLACE ' || L_NEW;
    EXECUTE IMMEDIATE L_SQL;
    SELECT COUNT(*) INTO L_ERRORS FROM USER_ERRORS WHERE NAME='FINISHED_STATUS_PKG' AND TYPE='PACKAGE BODY';
    IF L_ERRORS>0 THEN
        RAISE_APPLICATION_ERROR(-20185,'Patched body has compile errors. Inspect USER_ERRORS and restore the backup if needed.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Patched only GET_FINISHED_FLIGHTS: DELETE_ROW_ID, DELETE_ROW_VERSION, ROWID order tie-breaker.');
    DBMS_LOB.FREETEMPORARY(L_NEW);
    DBMS_LOB.FREETEMPORARY(L_BODY);
EXCEPTION WHEN OTHERS THEN
    IF DBMS_LOB.ISTEMPORARY(L_NEW)=1 THEN DBMS_LOB.FREETEMPORARY(L_NEW); END IF;
    IF DBMS_LOB.ISTEMPORARY(L_BODY)=1 THEN DBMS_LOB.FREETEMPORARY(L_BODY); END IF;
    RAISE;
END;
/
