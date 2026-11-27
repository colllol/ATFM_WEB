"""Exact exclusion/restore SQL on SQLite fixtures; optional Oracle compile without invocation."""
import collections
import datetime
import hashlib
import pathlib
import re
import runpy
import sqlite3
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
FILE = ROOT / 'Database/Oracle/20261127_DAY_WORKING_REMOVE_CANCELED_FLIGHTS_NEW_exclude_sync.sql'
sql = FILE.read_text(encoding='utf-8-sig').replace('\r\n', '\n')
code = re.sub(r'--[^\n]*', '', sql).upper()
base = runpy.run_path(str(ROOT / 'tests/test_remove_canceled_safe.py'))
BaseFixture, DAY = base['Fixture'], base['DAY']
source = re.search(r'CURSOR C_SOURCE IS\s*(SELECT.*?FOR UPDATE OF G.MOVEFINISH NOWAIT);', code, re.S)[1]
target = re.search(r'SELECT C.ROWID AS TARGET_ROWID.*?V_TARGET_DATE \+ 1', code[code.index("V_STEP := 'READ CANCELED TARGET'"):], re.S)[0]
insert = re.search(r'INSERT INTO T_CANCELED_FLIGHTS\b.*?;', code, re.S)[0]
verify = re.search(r'SELECT COUNT\(\*\) INTO V_TARGET_COUNT.*?;', code, re.S)[0]
mark = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET G.MOVEFINISH = 1.*?;', code, re.S)[0]
exclude = re.search(r'DELETE FROM T_CANCELED_FLIGHTS C.*?;', code, re.S)[0]
restore_candidates = re.search(r'FOR RESTORED IN\s*\((.*?)\) LOOP', code, re.S)[1]
restore_lock = re.search(r'SELECT G.ID INTO V_LOCKED_SOURCE_ID.*?FOR UPDATE NOWAIT;', code, re.S)[0]
restore_delete = re.search(r'DELETE FROM T_CANCELED_FLIGHTS C.*?;', code[code.index('FOR RESTORED IN'):], re.S)[0]
restore_flag = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET G.MOVEFINISH = 0.*?;', code, re.S)[0]
log = re.search(r'INSERT INTO T_LOG\b.*?\n        \);', code, re.S)[0]
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


function = sql[sql.index('FUNCTION REMOVE_CANCELED_FLIGHTS_NEW'):]
original = re.sub(r'        -- BEGIN SYNC FLIGHTCANCEL EXCLUSIONS\n[\s\S]*?        -- END SYNC FLIGHTCANCEL EXCLUSIONS\n\n', '', function)
original = original.replace('    v_excluded_count PLS_INTEGER := 0;\n', '').replace("            || '; EXCLUDED_REMOVED=' || v_excluded_count\n", '')
check(hashlib.sha256(original.encode()).hexdigest() == '726ae3e25829be8962f3ec120b0603ce402231d82b84bbe02271448ef188e881', 'Submitted function preserved exactly outside new exclusion block/counter/log')
check('C.ISACCEPTED = 0' in exclude and 'C.FLIGHTDATE >= V_TARGET_DATE' in exclude and 'C.FLIGHTDATE <  V_TARGET_DATE + 1' in exclude, 'Only unaccepted target rows of the chosen day can be removed')
for field in ['FLIGHTDATE', 'CALLSIGN', 'FROM_AIRP', 'TO_AIRP']:
    check('B.' + field in exclude, 'All four exclusion identity fields used: ' + field)
check('G.' not in exclude and 'MOVEFINISH' not in exclude, 'Exclusion delete never resets or guesses source rows')
check(code.index('SAVEPOINT') < code.index('LOCK TABLE') < code.index(exclude) < code.index('FOR RESTORED IN') < code.index('OPEN C_SOURCE'), 'New deletion inside original rollback/lock boundary, before restore and insert')
check('V_EXCLUDED_COUNT := SQL%ROWCOUNT' in code and 'EXCLUDED_REMOVED=' in log, 'Deleted count captured immediately and logged')
check('COMMIT' not in code and 'ROLLBACK TO REMOVE_CANCELED_NEW_BEGIN' in code, 'Function does not commit; all actions roll back on failure')
check(source == base['source'] and insert == base['insert'] and verify == base['verify'] and mark == base['update'], 'Source filter/25-field insert/verification/source marking unchanged')
check('UPDATE T_CANCELED_FLIGHTS' not in code and 'T_FINISHED_FLIGHTS' not in code, 'No unrelated data sync or finished-table mutation added')
check("C.ISACCEPTED = 0" in restore_delete and 'COUNT(*)' in restore_delete and "<> 'CNL'" in restore_lock, 'Existing protected unique-source CNL restoration preserved')


def portable(stmt):
    stmt = re.sub(r'FOR UPDATE(?: OF G.MOVEFINISH)? NOWAIT', '', stmt)
    stmt = stmt.replace('SELECT G.ID INTO V_LOCKED_SOURCE_ID', 'SELECT G.ID').replace('INTO V_TARGET_COUNT', '').replace('RETURNING ROWID INTO V_TARGET_ROWID', '')
    stmt = stmt.replace('DELETE FROM T_CANCELED_FLIGHTS C', 'DELETE FROM T_CANCELED_FLIGHTS AS C')
    stmt = stmt.replace('UPDATE T_DAY_FLIGHTS_GOINGON G', 'UPDATE T_DAY_FLIGHTS_GOINGON AS G').replace('SET G.MOVEFINISH', 'SET MOVEFINISH')
    stmt = re.sub(r'V_SOURCE\.([A-Z_]+)', r':SRC_\1', stmt)
    stmt = re.sub(r'RESTORED\.([A-Z_]+)', r':R_\1', stmt)
    stmt = re.sub(r'\b(V_TARGET_DATE|V_TARGET_ROWID|V_SELECTED_COUNT|V_INSERTED_COUNT|V_MARKED_COUNT|V_RESTORED_COUNT|V_EXCLUDED_COUNT|V_LOCKED_SOURCE_ID)\b', r':\1', stmt)
    return re.sub(r'\bSYSDATE\b', ':NOW', stmt)


class Fixture(BaseFixture):
    def __init__(self):
        super().__init__()
        self.db.execute('ALTER TABLE T_CANCELED_FLIGHTS ADD COLUMN ISACCEPTED INTEGER DEFAULT 0')
        self.db.create_function('TRUNC', 1, lambda v: int(v) if v is not None else None)
        self.db.create_function('TRIM', 1, lambda v: (str(v).strip() or None) if v is not None else None)

    def run(self, day=DAY, fail=None):
        if day is None:
            return 30
        db = self.db
        db.execute('SAVEPOINT canceled_main')
        try:
            excluded = db.execute(portable(exclude), {'V_TARGET_DATE': day}).rowcount
            if fail == 'after_exclude':
                raise ValueError('Failure after exclusion deletion')
            restored = 0
            for r in list(db.execute(portable(restore_candidates), {'V_TARGET_DATE': day})):
                p = {'R_' + k: v for k, v in dict(r).items()}
                locked = db.execute(portable(restore_lock), p).fetchone()
                if locked is None:
                    continue
                p['V_LOCKED_SOURCE_ID'] = locked[0]
                if db.execute(portable(restore_delete), p).rowcount == 1:
                    if fail == 'restore':
                        raise ValueError('Source reset failed')
                    assert db.execute(portable(restore_flag), p).rowcount == 1
                    restored += 1
            sources = [dict(r) for r in db.execute(portable(source), {'V_TARGET_DATE': day})]
            keys = set()
            for r in sources:
                if r['ID'] is None or any(not (r[k] or '').strip() for k in ['FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']) or base['key'](r) in keys:
                    raise ValueError('Invalid/duplicate source')
                keys.add(base['key'](r))
            targets = [dict(r) for r in db.execute(portable(target), {'V_TARGET_DATE': day})]
            counts = collections.Counter(base['key'](r) for r in targets)
            rowids = {base['key'](r): r['TARGET_ROWID'] for r in targets}
            if any(counts[k] > 1 for k in keys):
                raise ValueError('Duplicate target')
            inserted = marked = 0
            for r in sources:
                p = {'SRC_' + k: v for k, v in r.items()}
                p['V_TARGET_DATE'] = day
                if not counts[base['key'](r)]:
                    cur = db.execute(portable(insert), p)
                    assert cur.rowcount == 1
                    inserted += 1
                    rowids[base['key'](r)] = cur.lastrowid
                    counts[base['key'](r)] = 1
                p['V_TARGET_ROWID'] = rowids[base['key'](r)]
                if fail == 'after_insert' or (fail == 'second_after_insert' and r['ID'] == 2):
                    raise ValueError('Source marking failed')
                if fail == 'target_trigger':
                    db.execute("UPDATE T_CANCELED_FLIGHTS SET FLIGHTNBR='OTHER' WHERE ROWID=?", (p['V_TARGET_ROWID'],))
                if fail == 'new_exclusion':
                    self.exclude(callsign=r['FLIGHTNBR'])
                if db.execute(portable(verify), p).fetchone()[0] != 1:
                    raise ValueError('Target changed or newly excluded')
                if (r['MOVEFINISH'] or 0) != 1:
                    assert db.execute(portable(mark), p).rowcount == 1
                    marked += 1
            if fail == 'log':
                raise ValueError('Log failed')
            db.execute(portable(log), dict(V_TARGET_DATE=day, V_SELECTED_COUNT=len(sources), V_INSERTED_COUNT=inserted, V_MARKED_COUNT=marked, V_RESTORED_COUNT=restored, V_EXCLUDED_COUNT=excluded, NOW=day))
        except (ValueError, sqlite3.DatabaseError):
            db.execute('ROLLBACK TO canceled_main')
            db.execute('RELEASE canceled_main')
            return 30
        db.execute('RELEASE canceled_main')
        return 0

    def latest_log(self):
        return self.db.execute('SELECT ERR FROM T_LOG ORDER BY ROWID DESC').fetchone()[0]


f = Fixture(); f.seed()
check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Normal CNL transfer remains unchanged')
f.exclude()
check(f.run() == 0 and f.count() == 0 and f.flag() == 1, 'Later T_FLIGHTCANCEL entry removes old unaccepted target without resetting source')
check('EXCLUDED_REMOVED=1' in f.latest_log() and 'RESTORED_REMOVED=0' in f.latest_log(), 'Exclusion removal reported separately from restoration')
check(f.run() == 0 and f.count() == 0 and 'EXCLUDED_REMOVED=0' in f.latest_log(), 'Retry neither reinserts excluded flight nor reports a second removal')
for state in [1, None, 2]:
    f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ISACCEPTED=state); f.exclude()
    before = tuple(f.db.execute('SELECT * FROM T_CANCELED_FLIGHTS').fetchone())
    check(f.run() == 0 and f.count() == 1 and tuple(f.db.execute('SELECT * FROM T_CANCELED_FLIGHTS').fetchone()) == before, 'Only exact ISACCEPTED=0 can be removed: ' + str(state))
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ISACCEPTED=0); f.destination(ISACCEPTED=1); f.exclude()
check(f.run() == 0 and f.count() == 1 and f.db.execute('SELECT ISACCEPTED FROM T_CANCELED_FLIGHTS').fetchone()[0] == 1, 'Mixed same-key targets remove only unaccepted row')
f = Fixture(); f.destination(ISACCEPTED=0); f.exclude()
check(f.run() == 0 and f.count() == 0, 'Explicit excluded target can be removed even if source is gone')
f = Fixture(); f.seed(MOVEFINISH=1); f.seed(2,MOVEFINISH=1); f.destination(ISACCEPTED=0); f.exclude()
check(f.run() == 0 and f.count() == 0 and f.flag(1) == 1 and f.flag(2) == 1, 'Excluded business identity does not guess/reset duplicate source rows')
for changes in [dict(date=DAY-1), dict(callsign='OTHER'), dict(dep='VVDN'), dict(arr='VVDN')]:
    f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ISACCEPTED=0); f.exclude(**changes)
    check(f.run() == 0 and f.count() == 1 and 'EXCLUDED_REMOVED=0' in f.latest_log(), 'Exclusion must match all four identity fields: ' + str(changes))
f = Fixture(); f.seed(FLIGHTDATE=DAY+0.5,MOVEFINISH=1); f.destination(FLIGHTDATE=DAY+0.5,ISACCEPTED=0); f.exclude()
check(f.run() == 0 and f.count() == 0, 'Chosen-day range includes timestamps; varchar cancellation date still compares by day')
f = Fixture(); f.destination(FLIGHTDATE=DAY-1,ISACCEPTED=0); f.exclude(date=DAY-1)
check(f.run() == 0 and f.count() == 1, 'Different-day excluded target remains untouched')
f = Fixture(); f.seed(PERMTYPE='O/F',MOVEFINISH=1); f.destination(PERMTYPE='O/F',ISACCEPTED=0); f.exclude()
check(f.run() == 0 and f.count() == 0, 'Existing procedure scope includes O/F, not accidentally limited to LD')
f = Fixture(); f.seed(LETTER_TYPE='ARR',MOVEFINISH=1); f.destination(ISACCEPTED=0)
check(f.run() == 0 and f.count() == 0 and f.flag() == 0 and 'RESTORED_REMOVED=1' in f.latest_log(), 'Original CNL->ARR restore/delete/reset remains intact')
for state in [1, None]:
    f = Fixture(); f.seed(LETTER_TYPE='ARR',MOVEFINISH=1); f.destination(ISACCEPTED=state)
    check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Restore still protects approved/unknown-approval rows: ' + str(state))
f = Fixture(); f.seed(LETTER_TYPE='ARR',MOVEFINISH=1); f.seed(2,LETTER_TYPE='ARR',MOVEFINISH=1); f.destination(ISACCEPTED=0)
check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Ambiguous non-CNL restoration still skipped')
f = Fixture(); f.seed(LETTER_TYPE='ARR',TO_AIRP='VVDN',MOVEFINISH=1); f.destination(ISACCEPTED=0)
check(f.run() == 0 and f.count() == 1, 'Changed source route is not guessed in restore')
for state in [None,' ']:
    f = Fixture(); f.seed(LETTER_TYPE=state,MOVEFINISH=1); f.destination(ISACCEPTED=0)
    check(f.run() == 0 and f.count() == 1, 'Null/blank source letter not treated as restored')
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ISACCEPTED=0,ETD='MANUAL')
check(f.run() == 0 and f.db.execute('SELECT ETD FROM T_CANCELED_FLIGHTS').fetchone()[0] == 'MANUAL', 'No unrequested overwrite of pending target data')

# Exact regression for the confirmed PIC6153 165-versus-164 case, synthetic data only.
f = Fixture()
case_day = datetime.date(2026,11,26).toordinal()
for i in range(165):
    fid = 17467680 if i == 0 else 20000000+i
    call = 'PIC6153' if i == 0 else 'QA'+str(i)
    dep, arr = ('VVCR','VVTS') if i == 0 else ('VVNB','VVTS')
    f.seed(i+1,FLIGHT_ID=fid,FLIGHTDATE=case_day,FLIGHTNBR=call,FROM_AIRP=dep,TO_AIRP=arr,MOVEFINISH=1)
    f.destination(FLIGHT_ID=fid,FLIGHTDATE=case_day,FLIGHTNBR=call,FROM_AIRP=dep,TO_AIRP=arr,PERMTYPE='LD',ISACCEPTED=0)
f.exclude(date=case_day,callsign='PIC6153',dep='VVCR',arr='VVTS')
check(f.count() == 165 and f.run(day=case_day) == 0 and f.count() == 164, 'Confirmed PIC6153 case: 165 target rows become 164 without touching source flag')
check(f.flag() == 1 and 'EXCLUDED_REMOVED=1' in f.latest_log(), 'PIC6153 source remains MOVEFINISH=1 and log records exactly one exclusion')
check(f.run(day=case_day) == 0 and f.count() == 164, 'Repeat export stays 164, no duplicate/excluded reinsertion')

for failure in ['after_exclude','after_insert','target_trigger','new_exclusion','log']:
    f = Fixture(); f.seed(FLIGHTNBR='EXCLUDED',MOVEFINISH=1); f.destination(FLIGHTNBR='EXCLUDED',ISACCEPTED=0); f.exclude(callsign='EXCLUDED'); f.seed(2,FLIGHT_ID=200,FLIGHTNBR='NEW')
    check(f.run(fail=failure) == 30 and f.count() == 1 and f.flag(2) == 0 and f.db.execute('SELECT COUNT(*) FROM T_LOG').fetchone()[0] == 0, 'Failure restores excluded row, later inserts, flags and log: ' + failure)
f = Fixture(); f.seed(LETTER_TYPE='ARR',MOVEFINISH=1); f.destination(ISACCEPTED=0)
check(f.run(fail='restore') == 30 and f.count() == 1 and f.flag() == 1, 'Restore failure rolls back original cancellation deletion')
f = Fixture(); f.seed(FLIGHTNBR='EXCLUDED',MOVEFINISH=1); f.destination(FLIGHTNBR='EXCLUDED',ISACCEPTED=0); f.exclude(callsign='EXCLUDED'); f.seed(2,FLIGHT_ID=200,FLIGHTNBR='DUP'); f.seed(3,FLIGHT_ID=200,FLIGHTNBR='DUP')
check(f.run() == 30 and f.count() == 1, 'Duplicate eligible source rolls back the earlier exclusion deletion')
f = Fixture(); f.seed(FLIGHTNBR='EXCLUDED',MOVEFINISH=1); f.destination(FLIGHTNBR='EXCLUDED',ISACCEPTED=0); f.exclude(callsign='EXCLUDED'); f.seed(2,FLIGHT_ID=200,FLIGHTNBR='DUP'); f.destination(FLIGHT_ID=200,FLIGHTNBR='DUP'); f.destination(FLIGHT_ID=200,FLIGHTNBR='DUP')
check(f.run() == 30 and f.count() == 3, 'Duplicate eligible target also rolls back exclusion deletion')
f = Fixture(); f.seed(LETTER_TYPE='ARR',MOVEFINISH=1); f.destination(ISACCEPTED=0)
f.db.execute('SAVEPOINT caller_begin'); check(f.run() == 0 and f.count() == 0, 'Function success does not commit caller transaction')
f.db.execute('ROLLBACK TO caller_begin'); check(f.count() == 1 and f.flag() == 1, 'Later caller/finished error can roll back whole restore/delete')
f = Fixture(); f.destination(ISACCEPTED=0); f.exclude()
check(f.run(day=None) == 30 and f.count() == 1, 'Missing input date performs no exclusion cleanup')

if '--oracle-compile' in sys.argv:
    sys.path.insert(0,str(ROOT/'tools'))
    from db_config import get_connection_info
    import oracledb
    u,p,dsn=get_connection_info();args=oracledb.ConnectParams();args.parse_connect_string(dsn);args.set(tcp_connect_timeout=4,retry_count=0)
    with oracledb.connect(user=u,password=p,params=args) as cnn:
        cnn.call_timeout=12000
        # Local function is compiled, NOT invoked. No package DDL or live flight DML.
        cnn.cursor().execute('DECLARE ' + function + '\nBEGIN NULL; END;')
        check(True, 'Exact full function compiles as uninvoked Oracle local declaration')

print(f'PASS: {checks} canceled exclusion/restore/approval/165-to-164/rollback checks; no live DML or deployment.')
