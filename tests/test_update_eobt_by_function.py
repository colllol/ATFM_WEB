"""Offline bulk-update scope/concurrency checks. Never connects to live Oracle."""
import datetime
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261121_update_EOBT_by_FN_EOBT_FPL_BY_ID.sql').read_text(encoding='utf-8')
code = re.sub(r'--[^\n]*', '', sql).upper()
select = re.search(r'SELECT G.ID,.*?ORDER BY G.ID;', code, re.S)[0]
update = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET.*?;', code, re.S)[0]
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


check('V_APPLY_UPDATE BOOLEAN := FALSE' in code, 'Preview is default')
check(not re.search(r'\bCOMMIT\b', re.sub(r"'(?:''|[^'])*'", "''", code)), 'No automatic COMMIT')
check('SAVEPOINT EOBT_FPL_UPDATE_BEGIN' in code and 'ROLLBACK TO EOBT_FPL_UPDATE_BEGIN' in code, 'Error rollback limited to this block')
check(code.count('ATFM.FN_EOBT_FPL_BY_ID(G.ID)') == 1, 'Function is evaluated once per selected row')
check('BULK COLLECT INTO V_ROWS' in select and code.index('BULK COLLECT') < code.index('UPDATE T_DAY_FLIGHTS_GOINGON'), 'All function results materialized before DML')
check('FN_EOBT_FPL_BY_ID' not in update, 'DML does not invoke a function reading its target table')
assignments = update.split('SET', 1)[1].split('WHERE', 1)[0].strip()
check(assignments == 'G.EOBT = V_ROWS(I).NEW_EOBT', 'Only EOBT is changed, not EOBTDATE/metadata')
check('V_ROWS(I).NEW_EOBT IS NULL' in code and 'NOT REGEXP_LIKE' in code, 'Invalid/missing results cannot erase old EOBT')
check("SUBSTR(V_ROWS(I).NEW_EOBT, 1, 2) <> TO_CHAR(V_ROWS(I).FLIGHTDATE, 'DD')" in code, 'Wrong-day result rejected')
check('G.ID = V_ROWS(I).ID' in update and 'G.EOBT = V_ROWS(I).OLD_EOBT' in update, 'Primary key and old-value guard')
check("V_FLIGHT_DAY   CONSTANT DATE := DATE '2026-11-20'" in code, 'Requested flight date')
scope = select.split('WHERE', 1)[1].split('ORDER BY', 1)[0]
check(re.sub(r'\s+', '', scope) in re.sub(r'\s+', '', update), 'Update rechecks identical day/LD/CNL/cancel scope')

db = sqlite3.connect(':memory:')
db.row_factory = sqlite3.Row
day = datetime.date(2026, 11, 20).toordinal()
values = {1: '201035', 2: None, 3: '200005', 4: '1035', 5: '202400', 6: '191035', 7: '201035', 8: '201035', 9: '201035', 10: '201035', 11: '201035', 12: '201035', 13: '201035'}
calls = []


def function(row_id):
    calls.append(row_id)
    return values[row_id]


db.create_function('FN_EOBT_FPL_BY_ID', 1, function)
db.create_function('NVL', 2, lambda value, default: default if value is None else value)
db.create_function('TO_CHAR', 2, lambda value, fmt: datetime.date.fromordinal(int(value)).strftime('%d-%b-%y'))
db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (ID INTEGER PRIMARY KEY, FLIGHT_ID INTEGER, FLIGHTDATE REAL, FLIGHTNBR TEXT, FROM_AIRP TEXT, TO_AIRP TEXT, EOBT TEXT, EOBTDATE TEXT, PERMTYPE TEXT, LETTER_TYPE TEXT, REMARK TEXT)')
db.execute('CREATE TABLE T_FLIGHTCANCEL (FLIGHTDATE TEXT, CALLSIGN TEXT, FROM_AIRP TEXT, TO_AIRP TEXT)')
for row_id in range(1, 14):
    date = day + (1 if row_id == 12 else -1 if row_id == 13 else 0)
    db.execute('INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (?,?,?,?,?,?,?,?,?,?,?)',
               (row_id, 1000 + row_id, date, 'HVN' + str(row_id), 'LFPG', 'VVTS',
                None if row_id == 3 else '201035' if row_id == 7 else '0935', 'UNCHANGED',
                'O/F' if row_id == 11 else 'LD', ' cnl ' if row_id == 8 else 'FPL', 'old cnl note' if row_id == 9 else None))
db.execute("INSERT INTO T_FLIGHTCANCEL VALUES ('20-Nov-26','HVN10','LFPG','VVTS')")


def portable(query):
    query = query.replace('BULK COLLECT INTO V_ROWS', '').replace('ATFM.FN_EOBT_FPL_BY_ID', 'FN_EOBT_FPL_BY_ID')
    query = re.sub(r'\bV_FLIGHT_DAY\b', ':DAY', query)
    query = re.sub(r'V_ROWS\(I\)\.([A-Z_]+)', lambda m: ':' + m[1], query)
    return query.replace('UPDATE T_DAY_FLIGHTS_GOINGON G', 'UPDATE T_DAY_FLIGHTS_GOINGON AS G').replace('SET G.EOBT', 'SET EOBT')


rows = [dict(r) for r in db.execute(portable(select), {'DAY': day})]
check([r['ID'] for r in rows] == list(range(1, 8)), 'Original filters exclude CNL, remark CNL, canceled, O/F and adjacent days')
check(calls == list(range(1, 8)), 'Function called once for each matching ID')
check(db.execute('SELECT EOBT FROM T_DAY_FLIGHTS_GOINGON WHERE ID=1').fetchone()[0] == '0935', 'Preview does not modify data')

valid = re.compile(r'^(0[1-9]|[12][0-9]|3[01])([01][0-9]|2[0-3])[0-5][0-9]$')
function_column = 'FN_EOBT_FPL_BY_ID(G.ID)'
candidates = []
for row in rows:
    new = row[function_column]
    if new and valid.fullmatch(new) and new[:2] == '20' and row['EOBT'] != new:
        candidates.append(row)
check([r['ID'] for r in candidates] == [1, 3], 'Only valid changed DDHHMM values selected; HHMM, NULL and bad time/day skipped')


def write(row):
    params = {k: row[k] for k in ['ID', 'FLIGHT_ID', 'FLIGHTDATE', 'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']}
    params.update(OLD_EOBT=row['EOBT'], NEW_EOBT=row[function_column], DAY=day)
    return db.execute(portable(update), params).rowcount


db.execute('SAVEPOINT fixture')
check(write(candidates[0]) == 1, 'Matching row updated by ID')
check(write(candidates[1]) == 1, 'NULL old EOBT is eligible')
check(db.execute('SELECT EOBT,EOBTDATE FROM T_DAY_FLIGHTS_GOINGON WHERE ID=3').fetchone()[:] == ('200005', 'UNCHANGED'), 'Six characters including leading zero preserved; EOBTDATE untouched')
check(write(candidates[0]) == 0, 'Old-value guard prevents repeat overwrite')
db.execute('ROLLBACK TO fixture')
for field, value in [('EOBT', '201100'), ('FLIGHT_ID', 9999), ('FLIGHTDATE', day + 0.5), ('FLIGHTNBR', 'OTHER'), ('FROM_AIRP', 'VVNB'), ('TO_AIRP', 'VVNB'), ('PERMTYPE', 'O/F'), ('LETTER_TYPE', 'CNL'), ('REMARK', 'CNL')]:
    db.execute('SAVEPOINT concurrent')
    db.execute('UPDATE T_DAY_FLIGHTS_GOINGON SET ' + field + '=? WHERE ID=1', (value,))
    check(write(candidates[0]) == 0, 'Concurrent change guarded: ' + field)
    db.execute('ROLLBACK TO concurrent')
db.execute("INSERT INTO T_FLIGHTCANCEL VALUES ('20-Nov-26','HVN1','LFPG','VVTS')")
check(write(candidates[0]) == 0, 'New cancellation entry checked again before update')
db.execute('ROLLBACK TO fixture')
check(db.execute('SELECT EOBT FROM T_DAY_FLIGHTS_GOINGON WHERE ID=1').fetchone()[0] == '0935', 'Rollback restores EOBT')
print(f'PASS: {checks} bulk EOBT scope/preview/format/concurrency checks; no live DML.')
