"""Read-only function lookup/selection regression using in-memory SQL."""
import ast
import datetime
import math
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261121_FN_EOBT_FPL_BY_ID.sql').read_text(encoding='utf-8')
function = sql[:sql.index('\n/\n')]
code = re.sub(r'--[^\n]*', '', function).upper()
query = re.search(r'FOR R IN\s*\(\s*(SELECT DISTINCT.*?ORDER BY R.LETTERNBR_PK DESC)\s*\)\s*LOOP', code, re.S)[1]
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


check('P_ID IN NUMBER' in code and ') RETURN VARCHAR2' in code, 'Primary-key input and textual HHMM output')
check('WHERE G.ID = P_ID' in code, 'Metadata anchored by primary key')
check("UPPER(TRIM(R.LETTER_TYPE)) = 'FPL'" in query, 'FPL only')
check('R.FLIGHTNBR = UPPER(TRIM(V_FLIGHT.FLIGHTNBR))' in query, 'Canonical callsign lookup can use existing raw-column index')
check('ISSELECT' not in code, 'FPL history remains eligible after DEP/ARR')
check('ROWNUM' not in code and 'FETCH FIRST' not in code, 'No arbitrary first-message selection')
check('SELECT DISTINCT R.LETTERNBR_PK, R.TEXT' in query, 'Exact copies collapsed')
check('R.LETTERNBR_PK <> V_LATEST_FPL' in code, 'Older messages do not override latest FPL')
check('V_ONE_EOBT IS NULL THEN RETURN NULL' in code and 'V_EOBT <> V_ONE_EOBT' in code, 'Invalid or conflicting latest results yield NULL')
check('WHEN NO_DATA_FOUND THEN RETURN NULL' in code and 'WHEN OTHERS' not in code, 'Missing row is NULL; unexpected database errors are not hidden')
check(not re.search(r'\b(UPDATE|INSERT|DELETE|MERGE|COMMIT|ROLLBACK|NEXTVAL)\b', code), 'Function never writes flight data')

# Keep the lookup predicate identical to the already-tested history procedure.
history = (ROOT / 'Database/Oracle/20261121_FLIGHT_DAYFLIGHT_FlightInfoExtension_MessageExt_body.sql').read_text(encoding='utf-8')
history = re.sub(r'--[^\n]*', '', history).upper()
normalize = lambda text: re.sub(r'\s+', '', text)
predicate = lambda text: text.split('EXISTS', 1)[1].split('ORDER BY R.LETTERNBR_PK DESC', 1)[0]
check(normalize(predicate(query)) == normalize(predicate(history)), 'Same identity and ambiguity rules as History Message')

# Reuse the prior parser oracle for the simulation without executing its tests.
tree = ast.parse((ROOT / 'tests/test_eobt_from_fpl.py').read_text(encoding='utf-8'))
extract_ast = next(node for node in tree.body if isinstance(node, ast.FunctionDef) and node.name == 'extract')
namespace = {'re': re}
exec(compile(ast.Module(body=[extract_ast], type_ignores=[]), '<parser model>', 'exec'), namespace)
extract = namespace['extract']
day = datetime.date(2026, 11, 20).toordinal()
db = sqlite3.connect(':memory:')
db.row_factory = sqlite3.Row
db.create_function('TRUNC', 1, lambda value: math.floor(value) if value is not None else None)
db.create_function('NVL', 2, lambda value, default: default if value is None else value)
db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (ID INTEGER PRIMARY KEY, FLIGHT_ID INTEGER, FLIGHTDATE REAL, FLIGHTNBR TEXT, FROM_AIRP TEXT, TO_AIRP TEXT)')
db.execute('CREATE TABLE T_REALPLAN_LETTER (LETTERNBR_PK REAL, TEXT TEXT, FLIGHT_ID INTEGER, FLIGHT_ID_CUS INTEGER, FLIGHTDATE REAL, FLIGHTNBR TEXT, FROM_AIRP TEXT, TO_AIRP TEXT, LETTER_TYPE TEXT, ISSELECT INTEGER)')
db.execute('INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (101,18528965,?,?,?,?)', (day, 'HVN10', 'LFPG', 'VVTS'))
base = '(FPL-HVN10-IS\n-A359/H-SDE1/LB1\n-LFPG1035\n-N0485F330 DCT\n-VVTS1114 VVPQ\n-DOF/261120 REG/VNA892)'


def add(time, text=base, fid=None, old_id=9000, date=day, callsign='HVN10', dep='LFPG', arr='VVTS', letter='FPL'):
    db.execute('INSERT INTO T_REALPLAN_LETTER VALUES (?,?,?,?,?,?,?,?,?,0)', (time, text, fid, old_id, date, callsign, dep, arr, letter))


def result(row_id=101):
    target = db.execute('SELECT * FROM T_DAY_FLIGHTS_GOINGON WHERE ID=?', (row_id,)).fetchone()
    if not target or row_id is None or row_id <= 0:
        return None
    portable = re.sub(r'\bP_ID\b', ':P_ID', query).replace('V_FLIGHT.FLIGHTNBR', ':SOURCE_CALLSIGN')
    rows = db.execute(portable, {'P_ID': row_id, 'SOURCE_CALLSIGN': target['FLIGHTNBR']}).fetchall()
    latest, value = None, None
    for row in rows:
        if latest is None:
            latest = row['LETTERNBR_PK']
        elif row['LETTERNBR_PK'] != latest:
            break
        one = extract(row['TEXT'], target['FLIGHTNBR'].strip().upper(), target['FROM_AIRP'].strip().upper(), target['TO_AIRP'].strip().upper(), datetime.date.fromordinal(int(target['FLIGHTDATE'])).strftime('%y%m%d'))
        if one is None or (value is not None and value != one):
            return None
        value = one
    return value


check(result() is None, 'No matching FPL returns NULL')
add(1)
check(result() == '1035', 'Restored ID resolves old FLIGHT_ID_CUS and parses sample EOBT')
add(1)
check(result() == '1035', 'Identical duplicate FPL does not create multiple results')
add(2, base.replace('LFPG1035', 'LFPG0005'))
check(result() == '0005', 'Newest FPL supplies time and preserves leading zeros')
add(3, base.replace('LFPG1035', 'LFPG1115'), letter='ARR')
check(result() == '0005', 'Later ARR cannot replace FPL EOBT')
add(4, base.replace('LFPG1035', 'LFPG1115'), fid=999)
check(result() == '0005', 'Known foreign FLIGHT_ID excluded')
add(5, base.replace('LFPG1035', 'LFPG1115'), date=day+1)
check(result() == '0005', 'Adjacent flight day excluded')
add(6, base.replace('LFPG1035', 'LFPG1115'), arr='VVNB')
check(result() == '0005', 'Different route excluded')
add(7, base.replace('DOF/261120', 'DOF/261119'))
check(result() is None, 'Malformed latest DOF cannot fall back to an older FPL')
db.execute('DELETE FROM T_REALPLAN_LETTER WHERE LETTERNBR_PK=7')
add(2, base.replace('LFPG1035', 'LFPG0010'))
check(result() is None, 'Conflicting newest FPL times return NULL')
db.execute('DELETE FROM T_REALPLAN_LETTER WHERE LETTERNBR_PK=2')
db.execute('INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (102,999,?,?,?,?)', (day, 'HVN10', 'LFPG', 'VVTS'))
check(result() is None, 'Ambiguous logical fallback returns NULL')
add(8, old_id=101)
check(result() == '1035', 'Direct source-row binding resolves competing logical flight')
db.execute("UPDATE T_DAY_FLIGHTS_GOINGON SET FLIGHTNBR=' hvn10 ' WHERE ID=101")
check(result() == '1035', 'Target callsign is normalized before indexed metadata lookup')
add(9, base.replace('LFPG1035', 'LFPG1115'), callsign=' hvn10 ')
check(result() == '1035', 'Noncanonical message callsign does not override canonical ICAO metadata')
check(result(99999) is None and result(None) is None and result(0) is None, 'Missing or invalid input ID yields NULL')
before = db.total_changes
result()
check(db.total_changes == before, 'Function model never changes records')
db.close()
print(f'PASS: {checks} read-only EOBT function/ID/latest-FPL/parser/ambiguity checks.')
