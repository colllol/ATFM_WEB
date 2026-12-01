"""Read-only history lookup regression, including restored IDs and ambiguity."""
import math
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261121_FLIGHT_DAYFLIGHT_FlightInfoExtension_MessageExt_body.sql').read_text(encoding='utf-8')
code = re.sub(r'--[^\n]*', '', sql).upper()
query = re.search(r'OPEN P_OUT_CURSOR FOR\s*(SELECT.*?);', code, re.S)[1]
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


expected = ['LETTERNBR_PK', 'FLIGHTNBR', 'NBR', 'LETTER_TYPE', 'REGISTRATION', 'FROM_AIRP', 'TO_AIRP', 'VIA', 'TEXT', 'FROM_PL']
selected = query[:query.index('FROM T_REALPLAN_LETTER')]
for column in expected:
    check(column in selected, 'Existing cursor column retained: ' + column)
check(re.search(r'P_ID\s+NUMBER,\s*P_OUT_CURSOR\s+OUT T_CURSOR', code), 'Original signature retained')
check('WHERE G.ID = P_ID' in code and 'WHERE G.FLIGHT_ID = P_ID' not in code, 'Anchor uses selected primary key')
check('ISSELECT' not in code, 'History includes old and current messages')
check(not re.search(r'\b(INSERT|UPDATE|DELETE|MERGE|COMMIT|ROLLBACK|NEXTVAL)\b', code), 'Procedure has no data writes or sequence use')
check('INTO' not in code, 'No exact fetch on non-unique FLIGHT_ID')
check('ORDER BY R.LETTERNBR_PK DESC' in code, 'Newest reception first')
check('R.LETTERNBR_PK >=' not in code and 'R.FLIGHTDATE >= TRUNC(G.FLIGHTDATE)' in code, 'Business date, not receive date, matches flight')
check('G2.ID <> G.ID' in code and 'G2.FLIGHT_ID <> G.FLIGHT_ID' in code, 'Ambiguous fallback guarded')

db = sqlite3.connect(':memory:')
db.row_factory = sqlite3.Row
db.create_function('TRUNC', 1, lambda value: math.floor(value) if value is not None else None)
db.create_function('NVL', 2, lambda value, default: default if value is None else value)
db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (ID INTEGER PRIMARY KEY, FLIGHT_ID INTEGER, FLIGHTDATE REAL, FLIGHTNBR TEXT, FROM_AIRP TEXT, TO_AIRP TEXT)')
db.execute('''CREATE TABLE T_REALPLAN_LETTER
    (LETTERNBR_PK REAL, FLIGHTNBR TEXT, NBR TEXT, LETTER_TYPE TEXT, REGISTRATION TEXT,
     FROM_AIRP TEXT, TO_AIRP TEXT, VIA TEXT, TEXT TEXT, FLIGHT_ID INTEGER,
     FLIGHT_ID_CUS INTEGER, FLIGHTDATE REAL, ISSELECT INTEGER)''')
db.execute("INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (101,17391159,1000,'TVJ981','VVPQ','VTBS')")


def message(nbr, letter='FPL', received=1000.1, fid=None, old_id=9000, day=1000, callsign='TVJ981', dep='VVPQ', arr='VTBS', current=0):
    db.execute('INSERT INTO T_REALPLAN_LETTER VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)',
               (received, callsign, nbr, letter, 'VNTEST', dep, arr, 'Q1', 'TEST ' + nbr, fid, old_id, day, current))


portable = re.sub(r'\bP_ID\b', ':P_ID', query)


def history(row_id=101):
    before = db.total_changes
    result = db.execute(portable, {'P_ID': row_id})
    check([item[0] for item in result.description] == expected, 'Exact ten-column cursor layout')
    rows = result.fetchall()
    check(db.total_changes == before, 'Lookup never changes records')
    return rows


message('OLD_FPL', received=1000.1, current=0)
message('OLD_DEP', 'DEP', received=1000.2, current=0)
message('OLD_ARR', 'ARR', received=1000.3, current=1)
message('LATE_RECEIVED', 'CHG', received=1002, day=1000)
message('LINKED_NOW', 'DLA', received=1000.4, old_id=101)
message('KNOWN_FID', 'ARR', received=1000.5, fid=17391159)
message('NORMALIZED', 'CHG', received=1000.6, callsign=' tvj981 ', dep=' vvpq ', arr=' vtbs ')
message('WRONG_DAY', day=1001, received=1000.9)
message('WRONG_ROUTE', arr='VVTS', received=1000.9)
message('WRONG_CALL', callsign='TVJ982', received=1000.9)
message('WRONG_FID', fid=999, old_id=101, received=1000.9)
rows = history()
nbrs = [row['NBR'] for row in rows]
check(set(nbrs) == {'OLD_FPL', 'OLD_DEP', 'OLD_ARR', 'LATE_RECEIVED', 'LINKED_NOW', 'KNOWN_FID', 'NORMALIZED'}, 'Restore ID recovers only matching complete flight identity')
check({'FPL', 'DEP', 'ARR'}.issubset({row['LETTER_TYPE'] for row in rows}), 'All historical message types retained')
check(nbrs[0] == 'LATE_RECEIVED', 'Reception timestamp controls ordering but not business-date filtering')
check([row['LETTERNBR_PK'] for row in rows] == sorted([row['LETTERNBR_PK'] for row in rows], reverse=True), 'Chronological descending order')
check(history(99999) == [], 'Missing source ID yields an empty cursor')
check(history(0) == [], 'Invalid ID cannot show another flight')

# Another copy with the same valid FLIGHT_ID must not create false ambiguity.
db.execute("INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (102,17391159,1000,'TVJ981','VVPQ','VTBS')")
check({row['NBR'] for row in history()} == set(nbrs), 'Same logical FLIGHT_ID copies do not hide history')
# Distinct flights sharing the same daily callsign/route cannot consume an
# unbound/null-FLIGHT_ID message unless its source-row link matches directly.
db.execute("INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (103,999,1000,'TVJ981','VVPQ','VTBS')")
check({row['NBR'] for row in history()} == {'LINKED_NOW', 'KNOWN_FID'}, 'Ambiguous fallback suppressed; exact links/FLIGHT_ID still work')
db.execute('DELETE FROM T_DAY_FLIGHTS_GOINGON WHERE ID=103')
db.execute("INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (104,NULL,1000,'TVJ981','VVPQ','VTBS')")
check({row['NBR'] for row in history()} == {'LINKED_NOW', 'KNOWN_FID'}, 'Unknown-ID competing flight is also ambiguous')
db.execute('DELETE FROM T_DAY_FLIGHTS_GOINGON WHERE ID=104')
db.execute("INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (105,999,1001,'TVJ981','VVPQ','VTBS')")
check({row['NBR'] for row in history()} == set(nbrs), 'Adjacent business date never blocks or leaks into selected history')

# DISTINCT preserves the existing procedure behavior for exact copies.
db.execute("INSERT INTO T_REALPLAN_LETTER SELECT * FROM T_REALPLAN_LETTER WHERE NBR='OLD_FPL'")
check(len(history()) == len(nbrs), 'Exact message duplicates are not displayed twice')
check(db.execute("SELECT COUNT(*) FROM T_REALPLAN_LETTER WHERE FLIGHT_ID_CUS=9000").fetchone()[0] > 0, 'Old message bindings remain untouched')
db.close()
print(f'PASS: {checks} read-only History Message/signature/restored-ID/ambiguity checks; no live API or DML.')
