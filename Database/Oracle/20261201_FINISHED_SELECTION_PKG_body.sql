-- Exact checked row only: optimistic snapshot + NOWAIT lock + atomic action audit.
-- Return 1=accepted,0=stale/missing/not pending,-2=invalid,-3=rolled back,-4=locked.
CREATE OR REPLACE PACKAGE BODY ATFM.FINISHED_SELECTION_PKG AS
    PROCEDURE AcceptSelectedByRowid
    (
        P_ROW_ID IN VARCHAR2, P_ROW_VERSION IN VARCHAR2, P_FLIGHT_ID IN VARCHAR2,
        P_USER IN VARCHAR2, P_USER_ID IN VARCHAR2 DEFAULT '0',
        P_HOSTIP IN VARCHAR2 DEFAULT NULL, P_MENU_ID IN VARCHAR2 DEFAULT '0',
        P_OUT OUT NUMBER
    )
    IS
        L_RID ROWID;
        L_FLIGHT_ID NUMBER;
        L_USER_ID NUMBER;
        L_MENU_ID NUMBER;
        L_ROW T_FINISHED_FLIGHTS%ROWTYPE;
        L_EXPR VARCHAR2(32767);
        L_VERSION VARCHAR2(64);
        L_NOTES VARCHAR2(32767);
        L_STARTED BOOLEAN := FALSE;
        E_LOCKED EXCEPTION;
        PRAGMA EXCEPTION_INIT(E_LOCKED,-54);
        FUNCTION BUILD_ACCEPT_VERSION_EXPR(P_ALIAS VARCHAR2, P_ROWID_EXPR VARCHAR2) RETURN VARCHAR2 IS
            L_EXPR VARCHAR2(32767) := 'RAWTOHEX(STANDARD_HASH(' || P_ROWID_EXPR;
            L_COUNT PLS_INTEGER := 0;
        BEGIN
            -- Hash typed column values separately: dates/numbers are not NLS-formatted.
            -- Concatenating 64-char hashes avoids concatenating long free-text columns.
            FOR C IN (SELECT COLUMN_NAME, DATA_TYPE FROM USER_TAB_COLUMNS
                      WHERE TABLE_NAME='T_FINISHED_FLIGHTS' AND COLUMN_ID IS NOT NULL ORDER BY COLUMN_ID) LOOP
                IF C.DATA_TYPE NOT IN ('NUMBER','FLOAT','BINARY_FLOAT','BINARY_DOUBLE','DATE','CHAR','VARCHAR2','NCHAR','NVARCHAR2','RAW')
                   OR C.COLUMN_NAME IN ('DELETE_ROW_ID','DELETE_ROW_VERSION') THEN
                    RAISE_APPLICATION_ERROR(-20181,'Unsupported accept snapshot column: ' || C.COLUMN_NAME);
                END IF;
                L_COUNT := L_COUNT + 1;
                IF L_COUNT > 58 THEN RAISE_APPLICATION_ERROR(-20181,'Accept snapshot exceeds safe SQL string size'); END IF;
                L_EXPR := L_EXPR || '||''|''||NVL(RAWTOHEX(STANDARD_HASH(' || P_ALIAS || '."'
                    || REPLACE(C.COLUMN_NAME,'"','""') || '",''SHA256'')),''~'')';
            END LOOP;
            IF L_COUNT=0 THEN RAISE_APPLICATION_ERROR(-20181,'T_FINISHED_FLIGHTS metadata not found'); END IF;
            RETURN L_EXPR || ',''SHA256''))';
        END BUILD_ACCEPT_VERSION_EXPR;
    BEGIN
        P_OUT := -2;
        IF P_ROW_ID IS NULL OR NOT REGEXP_LIKE(P_ROW_ID,'^[A-Za-z0-9+/]{18}$','c')
           OR P_ROW_VERSION IS NULL OR NOT REGEXP_LIKE(P_ROW_VERSION,'^[A-Fa-f0-9]{64}$','c')
           OR P_FLIGHT_ID IS NULL OR NOT REGEXP_LIKE(P_FLIGHT_ID,'^[0-9]{1,38}$','c')
           OR TRIM(P_USER) IS NULL OR LENGTHB(P_USER)>2000
           OR LENGTHB(P_HOSTIP)>2000
           OR NOT REGEXP_LIKE(NVL(P_USER_ID,'0'),'^[0-9]{1,18}$','c')
           OR NOT REGEXP_LIKE(NVL(P_MENU_ID,'0'),'^[0-9]{1,10}$','c') THEN
            RETURN;
        END IF;
        BEGIN
            L_RID := CHARTOROWID(P_ROW_ID);
            L_FLIGHT_ID := TO_NUMBER(P_FLIGHT_ID);
            L_USER_ID := TO_NUMBER(NVL(P_USER_ID,'0'));
            L_MENU_ID := TO_NUMBER(NVL(P_MENU_ID,'0'));
        EXCEPTION WHEN OTHERS THEN RETURN;
        END;
        IF L_FLIGHT_ID<=0 THEN RETURN; END IF;
        -- Fixed identifiers; user values are bound, never concatenated into SQL.
        L_EXPR := BUILD_ACCEPT_VERSION_EXPR('f','ROWIDTOCHAR(f.ROWID)');
        SAVEPOINT ACCEPT_SELECTED_BEGIN;
        L_STARTED := TRUE;
        BEGIN
            SELECT f.* INTO L_ROW
            FROM T_FINISHED_FLIGHTS f
            WHERE f.ROWID=L_RID AND f.FLIGHT_ID=L_FLIGHT_ID AND f.ISACCEPTED=0
            FOR UPDATE NOWAIT;
        EXCEPTION WHEN NO_DATA_FOUND THEN
            ROLLBACK TO ACCEPT_SELECTED_BEGIN;
            L_STARTED := FALSE; P_OUT := 0; RETURN;
        END;
        EXECUTE IMMEDIATE 'SELECT ' || L_EXPR || ' FROM T_FINISHED_FLIGHTS f WHERE f.ROWID=:rid'
            INTO L_VERSION USING L_RID;
        IF L_VERSION IS NULL OR L_VERSION<>UPPER(P_ROW_VERSION) THEN
            ROLLBACK TO ACCEPT_SELECTED_BEGIN;
            L_STARTED := FALSE; P_OUT := 0; RETURN;
        END IF;

        UPDATE T_FINISHED_FLIGHTS f SET f.ISACCEPTED=1
        WHERE f.ROWID=L_RID AND f.FLIGHT_ID=L_FLIGHT_ID AND f.ISACCEPTED=0;
        IF SQL%ROWCOUNT<>1 THEN
            RAISE_APPLICATION_ERROR(-20182,'Expected exactly one accepted row');
        END IF;
        L_NOTES := 'ACCEPT SELECTED BY ROWID; ROW_ID=' || P_ROW_ID || '; FLIGHT_ID=' || TO_CHAR(L_ROW.FLIGHT_ID,'TM9')
            || '; FLIGHTDATE=' || NVL(TO_CHAR(L_ROW.FLIGHTDATE,'YYYY-MM-DD HH24:MI:SS'),'(null)')
            || '; CALLSIGN=' || L_ROW.FLIGHTNBR || '; FROM=' || L_ROW.FROM_AIRP || '; TO=' || L_ROW.TO_AIRP
            || '; PERM=' || L_ROW.PERMNBR || '; OPER=' || L_ROW.OPER_ID || '; REGIS=' || L_ROW.REGISTRATION
            || '; ETD=' || L_ROW.ETD || '; ETA=' || L_ROW.ETA || '; ATD=' || L_ROW.ATD || '; ATA=' || L_ROW.ATA
            || '; ISACCEPTED=0->1'
            || '; LASTMODIFY=' || NVL(TO_CHAR(L_ROW.LASTMODIFY,'YYYY-MM-DD HH24:MI:SS'),'(null)')
            || '; ROW_VERSION=' || L_VERSION || '; DB_USER=' || SYS_CONTEXT('USERENV','SESSION_USER');
        -- Legacy ActionHistory grid renders NOTES as HTML.
        L_NOTES := REPLACE(REPLACE(L_NOTES,'&','&amp;'),'<','&lt;');
        IF LENGTHB(L_NOTES)>4000 THEN RAISE_APPLICATION_ERROR(-20183,'Accept audit exceeds NOTES size'); END IF;
        INSERT INTO T_ACTIONHISTORY(USERID,FULLNAME,HOSTIP,DATEMODIFY,ACTIONSCODE,NEWS_ID,NOTES,MENU_ID)
        VALUES(L_USER_ID,TRIM(P_USER),P_HOSTIP,SYSDATE,'ACCEPT SELECTED FINISHED ROWID',
               L_ROW.FLIGHT_ID,L_NOTES,L_MENU_ID);
        COMMIT;
        L_STARTED := FALSE;
        P_OUT := 1;
    EXCEPTION
        WHEN E_LOCKED THEN
            IF L_STARTED THEN ROLLBACK TO ACCEPT_SELECTED_BEGIN; END IF;
            P_OUT := -4;
        WHEN OTHERS THEN
            IF L_STARTED THEN ROLLBACK TO ACCEPT_SELECTED_BEGIN; END IF;
            P_OUT := -3;
    END AcceptSelectedByRowid;
END FINISHED_SELECTION_PKG;
/
