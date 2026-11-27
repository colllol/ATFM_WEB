"""Exact INSERT/target SELECT on synthetic SQLite rows; Oracle local-procedure compile only."""
import math
import re
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
prefix = ROOT / 'Database/Oracle/20261127_PKG_CanlendarFlights_'
body = Path(str(prefix) + 'body.sql').read_text(encoding='utf-8-sig')
spec = Path(str(prefix) + 'spec.sql').read_text(encoding='utf-8-sig')
code = re.search(r'    PROCEDURE moveGoingOn\b.*?END moveGoingOn;', body, re.S)[0]
signature = code[:code.index('\n    IS')].strip()
declaration = re.search(r'    PROCEDURE moveGoingOn\b.*?;', spec, re.S)[0].strip()
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


check(signature == declaration.rstrip(';'), 'declaration and body match')
check('AUTHID DEFINER' in spec and 'PKG_CanlendarFlights' in body, 'new standalone package')
check('FOR UPDATE NOWAIT' in code and 'WHEN TOO_MANY_ROWS' in code, 'lock, missing and ambiguous source handled')
check('P_OUT := -5' in code and 'P_OUT := 0' in code, 'explicit ambiguity/missing codes')
check('ROWNUM' not in re.sub(r'--[^\n]*', '', code).upper(), 'no arbitrary first source')
check('UPDATE T_DAY_FLIGHTS' not in code and 'DELETE FROM' not in code, 'no mutation of source or cleanup')
check(code.index('FOR UPDATE NOWAIT') < code.index('SELECT COUNT(*)') < code.index('INSERT INTO'), 'source lock and retry check before insert')
check(len(re.findall(r'^        COMMIT;', code, re.M)) == 1, 'one success commit')
check('SQL%ROWCOUNT <> 1' in code and 'ROLLBACK TO CALENDAR_GOINGON_BEGIN' in code, 'exactly one insert or rollback')
insert = re.search(r'INSERT INTO T_DAY_FLIGHTS_GOINGON.*?WHERE OROW.ROWID = L_ROWID;', code, re.S)[0]
columns = re.search(r'\((.*?)\)\s*SELECT', insert, re.S)[1].replace(' ', '').replace('\n', '').split(',')
expected = 'FLIGHT_ID,FLIGHT_PK,PERM_ID,PERMNBR,PERMTYPE,FLIGHT_TYPE,PURPOSE,CRAFT_ID,MTOW,VALIDHOURS,DATE_OLD,FLIGHTDATE,FLIGHTNBR,REGISTRATION,FROM_AIRP,TO_AIRP,ETD,ETA,ATD,ATA,VIA,STATUS,LETTERNBR_PK,NBR,LASTUSER,OPER_ID,CRAFT_TYPE,PLAN_STATUS,REMARK,STT,CODE,DOF,HASPERM,CHANGEVALUE,STATUSFLIGHT,HASTIMEVALID,CHECKCHANGE,ISFIR,ROUTE,ROUTE_TT,ISSCHEDULE,ISACCESS'.split(',')
selected = re.search(r'\bSELECT\s+(.*?)\s+FROM T_DAY_FLIGHTS', insert, re.S)[1]
selected = re.sub(r'\s+', '', selected).replace('OROW.', '').split(',')
check(columns == expected and selected == expected and len(columns) == 42, 'all 42 source values match requested destination columns exactly')
check('ID' not in columns and 'NEXTVAL' not in code and 'MAX(ID)' not in code, 'existing trigger/default generates a new target ID')
check('27-Nov' not in code and 'VJC782' not in code and '17488079' not in code, 'no example ID/date/CallSign hardcoded')
target = re.search(r'SELECT COUNT\(\*\) INTO L_COUNT(.*?);', code, re.S)[1]
target = 'SELECT COUNT(*)' + target.replace('P_FLIGHT_ID', ':fid').replace('L_SOURCE.FLIGHTDATE', ':fly')
insert = insert.replace('L_ROWID', ':rid')
db = sqlite3.connect(':memory:')
db.row_factory = sqlite3.Row
db.create_function('TRUNC', 1, math.floor)
fields = ','.join(c + (' REAL' if c in ['FLIGHTDATE', 'DATE_OLD', 'DOF'] else '') for c in columns)
db.execute('CREATE TABLE T_DAY_FLIGHTS (' + fields + ')')
db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (ID INTEGER PRIMARY KEY,' + fields + ',MOVEFINISH DEFAULT 0,ISMESSAGEBIND DEFAULT 0)')
base = {c: 'VALUE_' + c for c in columns}
base.update(FLIGHT_ID=17488079, FLIGHTDATE=739947.6, DATE_OLD=739946.6, DOF=739947,
            FLIGHTNBR='VJC782', FROM_AIRP='VVTS', TO_AIRP='VVNB', ETD='2300', ETA='0100',
            ATD=None, ATA=None, VIA='Q2\nW1', REMARK='KEEP', LASTUSER='olduser')


def reset(rows=None):
    db.execute('DELETE FROM T_DAY_FLIGHTS')
    db.execute('DELETE FROM T_DAY_FLIGHTS_GOINGON')
    for row in ([base] if rows is None else rows):
        db.execute('INSERT INTO T_DAY_FLIGHTS VALUES (' + ','.join('?' for _ in columns) + ')', [row[c] for c in columns])
    db.commit()


def run(fid, fail=False):
    if fid is None or fid <= 0 or fid != int(fid):
        return -2
    db.execute('SAVEPOINT CALENDAR_GOINGON_BEGIN')
    try:
        rows = db.execute('SELECT ROWID AS rid,* FROM T_DAY_FLIGHTS WHERE FLIGHT_ID=?', (fid,)).fetchall()
        if len(rows) != 1:
            db.execute('ROLLBACK TO CALENDAR_GOINGON_BEGIN')
            db.execute('RELEASE CALENDAR_GOINGON_BEGIN')
            return 0 if not rows else -5
        source = rows[0]
        if source['FLIGHTDATE'] is None:
            db.execute('ROLLBACK TO CALENDAR_GOINGON_BEGIN')
            db.execute('RELEASE CALENDAR_GOINGON_BEGIN')
            return -2
        if db.execute(target, {'fid': fid, 'fly': source['FLIGHTDATE']}).fetchone()[0]:
            db.execute('ROLLBACK TO CALENDAR_GOINGON_BEGIN')
            db.execute('RELEASE CALENDAR_GOINGON_BEGIN')
            return 2
        cursor = db.execute(insert, {'rid': source['rid']})
        if cursor.rowcount != 1 or fail:
            raise RuntimeError('synthetic trigger failure')
        db.commit()
        return 1
    except Exception:
        db.execute('ROLLBACK TO CALENDAR_GOINGON_BEGIN')
        db.execute('RELEASE CALENDAR_GOINGON_BEGIN')
        return -3


reset()
original_source = tuple(db.execute('SELECT * FROM T_DAY_FLIGHTS').fetchone())
check(run(base['FLIGHT_ID']) == 1, 'first insertion succeeds')
row = db.execute('SELECT * FROM T_DAY_FLIGHTS_GOINGON').fetchone()
for c in columns:
    check(row[c] == base[c], 'unchanged source mapping ' + c)
check(row['ID'] != base['FLIGHT_ID'] and row['MOVEFINISH'] == 0 and row['ISMESSAGEBIND'] == 0, 'new ID and omitted defaults')
check(tuple(db.execute('SELECT * FROM T_DAY_FLIGHTS').fetchone()) == original_source, 'source entirely unchanged')
check(run(base['FLIGHT_ID']) == 2 and db.execute('SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON').fetchone()[0] == 1, 'repeat click idempotent')
db.execute("UPDATE T_DAY_FLIGHTS_GOINGON SET FLIGHTNBR='EDITED',FROM_AIRP='XXXX',ETD='270001'")
db.commit()
check(run(base['FLIGHT_ID']) == 2 and db.execute('SELECT FLIGHTNBR FROM T_DAY_FLIGHTS_GOINGON').fetchone()[0] == 'EDITED', 'edited destination not overwritten or reinserted')
for change in [0, -.4, .39]:
    reset()
    db.execute('INSERT INTO T_DAY_FLIGHTS_GOINGON(FLIGHT_ID,FLIGHTDATE) VALUES (?,?)', (base['FLIGHT_ID'], math.floor(base['FLIGHTDATE']) + .5 + change))
    db.commit()
    check(run(base['FLIGHT_ID']) == 2, 'any time within same calendar day blocks duplicate')
for day in [-1, 1]:
    reset()
    db.execute('INSERT INTO T_DAY_FLIGHTS_GOINGON(FLIGHT_ID,FLIGHTDATE) VALUES (?,?)', (base['FLIGHT_ID'], base['FLIGHTDATE'] + day))
    db.commit()
    check(run(base['FLIGHT_ID']) == 1, 'different day does not block source day')
for fid in [None, 0, -1, 1.5]:
    check(run(fid) == -2, 'invalid source ID')
reset([])
check(run(17488079) == 0, 'source missing')
reset([base, dict(base)])
check(run(17488079) == -5 and db.execute('SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON').fetchone()[0] == 0, 'duplicate source rows fail closed')
reset([base, dict(base, FLIGHTDATE=base['FLIGHTDATE'] + 1)])
check(run(17488079) == -5, 'duplicate source ID across days also ambiguous')
reset([dict(base, FLIGHTDATE=None)])
check(run(17488079) == -2, 'source date required')
reset()
check(run(17488079, fail=True) == -3 and db.execute('SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON').fetchone()[0] == 0, 'failure after insert rolls back destination')
check(tuple(db.execute('SELECT * FROM T_DAY_FLIGHTS').fetchone()) == original_source, 'rollback leaves source unchanged')
if '--offline' not in sys.argv:
    sys.path.insert(0, str(ROOT / 'tools'))
    from db_config import get_connection_info
    import oracledb
    user, password, dsn = get_connection_info()
    params = oracledb.ConnectParams()
    params.parse_connect_string(dsn)
    params.set(tcp_connect_timeout=4, retry_count=0)
    with oracledb.connect(user=user, password=password, params=params) as connection:
        connection.call_timeout = 12000
        connection.cursor().execute('DECLARE\n' + declaration + '\n' + code + '\nBEGIN NULL; END;')
        check(True, 'exact local procedure compiles against configured Oracle; not invoked, no DDL or flight DML')
print(f'PASS: {checks} mapping42/retry/date/ambiguity/rollback checks; no Oracle mutation or deployment.')
