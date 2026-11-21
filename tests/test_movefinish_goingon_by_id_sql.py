"""Static contracts and exact DML fixtures; never invoke the live move procedure."""
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
base = ROOT / 'Database/Oracle/20261121_A_TEST_SEARCH_MOVEFINISH_GOINGON_BY_ID_'
body = pathlib.Path(str(base) + 'body.sql').read_text(encoding='utf-8')
spec = pathlib.Path(str(base) + 'declaration.sql').read_text(encoding='utf-8')
code = re.sub(r'--[^\n]*', '', body).upper()
declaration = re.sub(r'--[^\n]*', '', spec).upper().strip()
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


def insert(table):
    return re.search(r'INSERT INTO ' + table + r'\b.*?;', code, re.S)[0]


def columns(stmt):
    return re.search(r'INSERT INTO \w+\s*\((.*?)\)\s*SELECT', stmt, re.S)[1].replace('\n', '').replace(' ', '').split(',')


canceled, finished = insert('T_CANCELED_FLIGHTS'), insert('T_FINISHED_FLIGHTS')
counts = dict(re.findall(r'(SELECT COUNT\(\*\)\s+INTO PCOUNT\s+FROM (T_\w+) F.*?;)', code, re.S))
counts = {table: stmt for stmt, table in counts.items()}
read = re.search(r'SELECT G\.\*\s+INTO V_SOURCE.*?FOR UPDATE;', code, re.S)[0]
update = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON\s+SET.*?;', code, re.S)[0]
check(declaration.rstrip(';') == code[:code.index('\nIS')].strip(), 'Public declaration matches body signature')
check('WHERE G.ID = P_ID' in read, 'Read primary-key ID, not shared FLIGHT_ID')
check('WHERE G.ID = P_ID' in canceled and 'WHERE G.ID = P_ID' in finished, 'Both inserts select only clicked row')
check(re.search(r'WHERE ID = P_ID;', update), 'Update only clicked row')
check('WHERE G.FLIGHT_ID = P_ID' not in code and 'WHERE FLIGHT_ID = P_ID' not in code, 'No legacy parameter reinterpretation')
check('V_CNL_COUNT' not in code and 'V_SOURCE_COUNT' not in code, 'Other source rows cannot affect classification')
check('V_LETTER_TYPE := UPPER(TRIM(V_SOURCE.LETTER_TYPE));' in code, 'Classify selected stored row only')
check(code.index(canceled) < code.index('\n    ELSE\n') < code.index(finished), 'Cancellation and finished inserts exclusive')
check(len(columns(canceled)) == 25 and len(columns(finished)) == 27, 'Existing target mappings retained')
for table, stmt in counts.items():
    for field in ['FLIGHT_ID', 'FLIGHTDATE', 'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']:
        check('F.' + field + ' = V_SOURCE.' + field in stmt, 'Target retry identity includes ' + field + ': ' + table)
check(code.index('SAVEPOINT MOVEFINISH_BY_ID_BEGIN') < code.index(read), 'Lock inside rollback boundary')
check('ROLLBACK TO MOVEFINISH_BY_ID_BEGIN;' in code, 'No partial move on failure')
check(code.index(update) < code.index('COMMIT;') < code.index('P_OUT := 1;'), 'Commit after one-row update, then success')
check('SQL%ROWCOUNT <> 1' in code, 'Unexpected row multiplication cannot succeed')
check('STEP=' in code and 'ID=' in code and 'FLIGHT_ID=' in code, 'Actionable error log context')
check(not re.search(r'\bDELETE\b|ALTER TABLE|CREATE TABLE|CREATE OR REPLACE PACKAGE', code), 'No destructive cleanup or whole-package overwrite')

db = sqlite3.connect(':memory:')
db.row_factory = sqlite3.Row
fields = list(dict.fromkeys(columns(finished) + columns(canceled) + ['ID', 'LETTER_TYPE', 'ROUTE_TT', 'MOVEFINISH', 'LASTUSER']))
db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (' + ','.join(field + ' TEXT' + (' PRIMARY KEY' if field == 'ID' else '') for field in fields) + ')')
for table, stmt in [('T_CANCELED_FLIGHTS', canceled), ('T_FINISHED_FLIGHTS', finished)]:
    db.execute('CREATE TABLE ' + table + ' (' + ','.join(field + ' TEXT' for field in columns(stmt)) + ')')
db.execute('CREATE TABLE M_CRAFT_TYPE (CRAFT_ID TEXT, MA TEXT)')
db.execute("INSERT INTO M_CRAFT_TYPE VALUES ('350','A350')")
db.create_function('ADD_DAY_TO_TIME', 2, lambda day, value: 'DD' + value if value else None)
db.create_function('ROUTE_NAME', 2, lambda dep, arr: dep + '-' + arr)


def portable(stmt):
    stmt = stmt.replace('ATFM.DAY_WORKING.', '').replace('INTO V_SOURCE', '').replace('INTO PCOUNT', '').replace('FOR UPDATE', '')
    stmt = re.sub(r'V_SOURCE\.(\w+)', r':SRC_\1', stmt)
    return re.sub(r'\b(P_ID|P_USER)\b', r':\1', stmt)


def move(row_id, fail_after_insert=False):
    """Exercise the exact SQL statements and the new PL/SQL branch order."""
    db.execute('SAVEPOINT test_move')
    try:
        selected = db.execute(portable(read), {'P_ID': str(row_id)}).fetchone()
        if selected is None or selected['FLIGHT_ID'] is None:
            raise ValueError('Missing source')
        table = 'T_CANCELED_FLIGHTS' if (selected['LETTER_TYPE'] or '').strip().upper() == 'CNL' else 'T_FINISHED_FLIGHTS'
        params = {'SRC_' + field: value for field, value in dict(selected).items()}
        exists = db.execute(portable(counts[table]), params).fetchone()[0]
        if not exists:
            result = db.execute(portable(canceled if table == 'T_CANCELED_FLIGHTS' else finished), {'P_ID': str(row_id)})
            if result.rowcount != 1:
                raise ValueError('Unexpected insert count')
        if fail_after_insert:
            raise ValueError('Simulated source update/history failure')
        result = db.execute(portable(update), {'P_ID': str(row_id), 'P_USER': 'tester'})
        if result.rowcount != 1:
            raise ValueError('Unexpected update count')
        db.execute('RELEASE test_move')
        return 1
    except Exception:
        db.execute('ROLLBACK TO test_move')
        db.execute('RELEASE test_move')
        return -1


fixture = {'ID': '1001', 'FLIGHT_ID': '17391159', 'FLIGHT_PK': '999', 'PERM_ID': '123',
           'FLIGHTDATE': '2026-11-21', 'FLIGHTNBR': 'VJC712', 'FROM_AIRP': 'VVDL', 'TO_AIRP': 'VVVH',
           'ETD': '2350', 'ETA': '0125+', 'CRAFT_ID': '350', 'CRAFT_TYPE': 'A321', 'VIA': 'ORIGINAL VIA',
           'ROUTE_TT': 'Q1', 'ISMESSAGEBIND': '1', 'LETTER_TYPE': 'FPL', 'MOVEFINISH': '0'}
seed = 'INSERT INTO T_DAY_FLIGHTS_GOINGON (' + ','.join(fixture) + ') VALUES (' + ','.join('?' for _ in fixture) + ')'
for row in [fixture, dict(fixture, ID='1002', LETTER_TYPE='CNL'), dict(fixture, ID='1003', LETTER_TYPE=' cnl ', FLIGHTDATE='2026-11-22')]:
    db.execute(seed, list(row.values()))
db.commit()
check(move(1002) == 1, 'Mixed CNL/FPL group can move selected CNL row')
check(db.execute('SELECT COUNT(*) FROM T_CANCELED_FLIGHTS').fetchone()[0] == 1, 'Exactly one canceled target')
check(db.execute('SELECT COUNT(*) FROM T_FINISHED_FLIGHTS').fetchone()[0] == 0, 'No finished target for selected CNL')
for row_id, expected in [('1001', '0'), ('1002', '1'), ('1003', '0')]:
    check(db.execute('SELECT MOVEFINISH FROM T_DAY_FLIGHTS_GOINGON WHERE ID=?', (row_id,)).fetchone()[0] == expected, 'Only clicked row moves: ' + row_id)
check(tuple(db.execute('SELECT ETD,ETA,VIA,STT FROM T_CANCELED_FLIGHTS').fetchone()) == ('2350', '0125+', 'ORIGINAL VIA', '1'), 'Canceled time/route mapping retained')
check(move(1002) == 1 and db.execute('SELECT COUNT(*) FROM T_CANCELED_FLIGHTS').fetchone()[0] == 1, 'Repeated selected-row call is idempotent')
check(move(1001) == 1 and db.execute('SELECT COUNT(*) FROM T_FINISHED_FLIGHTS').fetchone()[0] == 1, 'Select FPL row from same FLIGHT_ID separately')
check(tuple(db.execute('SELECT ETD,ETA,VIA,FPL_VIA,REAL_CRAFT_TYPE FROM T_FINISHED_FLIGHTS').fetchone()) == ('DD2350', 'DD0125+', 'VVDL-VVVH', 'Q1', 'A350'), 'Finished conversion/mapping retained')
check(move(1003) == 1 and db.execute('SELECT COUNT(*) FROM T_CANCELED_FLIGHTS').fetchone()[0] == 2, 'Another date with same FLIGHT_ID is not skipped')
db.execute(seed, list(dict(fixture, ID='1004', LETTER_TYPE='CNL', FLIGHTDATE='2026-11-23').values()))
db.commit()
check(move(1004, fail_after_insert=True) == -1, 'Simulated failure does not report success')
check(db.execute('SELECT COUNT(*) FROM T_CANCELED_FLIGHTS').fetchone()[0] == 2, 'Target insert rolled back on source failure')
check(db.execute("SELECT MOVEFINISH FROM T_DAY_FLIGHTS_GOINGON WHERE ID='1004'").fetchone()[0] == '0', 'Failed selected row remains unmoved')
check(move(99999) == -1, 'Missing source cannot report success')
db.close()
print(f'PASS: {checks} primary-key Move SQL/mixed-status/retry/rollback checks; no Oracle writes.')
