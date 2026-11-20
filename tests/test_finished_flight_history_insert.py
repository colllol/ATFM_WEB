"""Offline deployment/preservation checks; constraint fixtures are in memory only."""
import hashlib
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
base = (ROOT / 'Database/Oracle/20261119_T_FINISHED_FLIGHT_HISTORY.sql').read_text(encoding='utf-8')
patch = (ROOT / 'Database/Oracle/20261120_TRG_FINISHED_FLIGHT_HISTORY_insert_update.sql').read_text(encoding='utf-8')
checks = 0


def check(value):
    global checks
    assert value
    checks += 1


def trigger(sql):
    return re.search(r'CREATE OR REPLACE TRIGGER TRG_FINISHED_FLIGHT_HISTORY\b.*?\n/\n', sql, re.S)[0]


current = trigger(base)
check(current == trigger(patch))
check('AFTER INSERT OR UPDATE ON T_FINISHED_FLIGHTS' in current)
check("IF INSERTING OR UPDATING('LASTUSER')" in current)
check("L_ACTION_TYPE := 'INSERT'" in current and "L_ACTION_TYPE := 'UPDATE'" in current)
check("L_OLD_FLIGHT_ID := :NEW.FLIGHT_ID" in current and "L_OLD_FLIGHT_ID := :OLD.FLIGHT_ID" in current)
check("L_CHANGE_DETAIL := 'NEW FLIGHT'" in current)
check('L_ACTION_TYPE, L_ACTION_USER, L_DB_USER, L_CHANGE_DETAIL, SYSTIMESTAMP' in current)
check('L_CHANGE_DETAIL IS NULL THEN RETURN' in current)
check(not re.search(r'\b(COMMIT|ROLLBACK|AUTONOMOUS_TRANSACTION)\b', current, re.I))
check('WHEN OTHERS' not in current)
check('CREATE TABLE' not in patch and 'CREATE SEQUENCE' not in patch)
check('ALTER TRIGGER T_FINISHED_FLIGHTS_HIS' not in base + patch)
check('MODIFY OLD_FLIGHT_ID' not in base + patch)
check("OLD_FLIGHT_ID NUMBER NOT NULL" in base)

# Reconstruct the previous UPDATE-only trigger exactly: no accidental change
# to the 30 field comparisons, date/number formatting or actor fallback logic.
restored = current.replace('AFTER INSERT OR UPDATE', 'AFTER UPDATE')
restored = restored.replace('    L_ACTION_TYPE VARCHAR2(10 CHAR);\n    L_OLD_FLIGHT_ID NUMBER;\n', '')
restored = re.sub(r'    IF INSERTING THEN\n.*?    END IF;\n\n(?=    APPEND_CHANGE)', '', restored, count=1, flags=re.S)
restored = restored.replace("IF INSERTING OR UPDATING('LASTUSER')", "IF UPDATING('LASTUSER')")
restored = restored.replace('SEQ_FINISHED_FLIGHT_HISTORY.NEXTVAL, :NEW.FLIGHT_ID, L_OLD_FLIGHT_ID,',
                            'SEQ_FINISHED_FLIGHT_HISTORY.NEXTVAL, :NEW.FLIGHT_ID, :OLD.FLIGHT_ID,')
restored = restored.replace('L_ACTION_TYPE, L_ACTION_USER, L_DB_USER, L_CHANGE_DETAIL, SYSTIMESTAMP',
                            "'UPDATE', L_ACTION_USER, L_DB_USER, L_CHANGE_DETAIL, SYSTIMESTAMP")
check(hashlib.sha256(restored.encode()).hexdigest() == 'ad29245fe0e1b62629a78277f20980159aa85b162acbac5a6f603904f272f70e')

for sql in [base, patch]:
    drop = sql.index('DROP CONSTRAINT CK_FINISHED_FLIGHT_HIS_ACT')
    add = sql.index('ADD CONSTRAINT CK_FINISHED_FLIGHT_HIS_ACT')
    check(sql.index("ACTION_TYPE NOT IN ('INSERT', 'UPDATE')") < drop < add < sql.index('CREATE OR REPLACE TRIGGER'))
    check(sql.index("IF USER <> 'ATFM'") < drop)
    check("TABLE_NAME = 'T_FINISHED_FLIGHT_HISTORY' AND CONSTRAINT_TYPE = 'C'" in sql)
    check("CHECK (ACTION_TYPE IN ('INSERT', 'UPDATE')) ENABLE VALIDATE" in sql)
    check(sql.index("AND STATUS = 'VALID'") < sql.index('ALTER TRIGGER TRG_FINISHED_FLIGHT_HISTORY ENABLE'))

# Exercise the exact new CHECK expression and existing NOT NULL contract using
# portable SQL fixtures. These are not a substitute for Oracle compilation.
expression = re.search(r"CHECK \((ACTION_TYPE IN \('INSERT', 'UPDATE'\))\)", base)[1]
db = sqlite3.connect(':memory:')
db.execute('CREATE TABLE HISTORY (FLIGHT_ID NUMBER NOT NULL, OLD_FLIGHT_ID NUMBER NOT NULL, '
           'ACTION_TYPE VARCHAR(10) NOT NULL CHECK (' + expression + '))')
for action in ['INSERT', 'UPDATE']:
    db.execute('INSERT INTO HISTORY VALUES (501,501,?)', (action,))
    check(db.execute('SELECT COUNT(*) FROM HISTORY WHERE ACTION_TYPE=?', (action,)).fetchone()[0] == 1)
for action, old_id in [('DELETE', 501), ('ACCEPTED', 501), ('', 501), (None, 501), ('INSERT', None)]:
    try:
        db.execute('INSERT INTO HISTORY VALUES (501,?,?)', (old_id, action))
    except sqlite3.IntegrityError:
        check(True)
    else:
        raise AssertionError('Invalid history row accepted')
check(db.execute('SELECT COUNT(*) FROM HISTORY').fetchone()[0] == 2)
db.close()
print(f'PASS: {checks} INSERT/UPDATE migration, preservation and in-memory constraint checks; no Oracle writes.')
