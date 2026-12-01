"""Exact SQL on isolated fixtures; optional anonymous compile only, never invoke live DML."""
import collections
import datetime
import pathlib
import re
import sqlite3
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
FILE = ROOT / 'Database/Oracle/20261127_DAY_WORKING_REMOVE_FINISHED_FLIGHS_DEL_NEW_sync_unaccepted.sql'
sql = FILE.read_text(encoding='utf-8-sig')
code = re.sub(r'--[^\n]*', '', sql).upper()
previous = re.sub(r'--[^\n]*', '', (ROOT / 'Database/Oracle/20261126_DAY_WORKING_REMOVE_FINISHED_FLIGHS_DEL_NEW_movefinish0.sql').read_text(encoding='utf-8-sig')).upper()
source = re.search(r'CURSOR C_SOURCE IS\s*(SELECT.*?FOR UPDATE OF G.MOVEFINISH NOWAIT);', code, re.S)[1]
target = re.search(r'SELECT F.ROWID AS TARGET_ROWID.*?V_TARGET_DATE \+ 1', code, re.S)[0]
insert = re.search(r'INSERT INTO T_FINISHED_FLIGHTS\b.*?;', code, re.S)[0]
verify = re.search(r'SELECT COUNT\(\*\) INTO V_TARGET_COUNT.*?;', code, re.S)[0]
sync = re.search(r'UPDATE T_FINISHED_FLIGHTS F\s+SET.*?;', code, re.S)[0]
mark = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET.*?;', code, re.S)[0]
cleanup = re.search(r'DELETE FROM T_DAY_FLIGHTS_GOINGON G\s+WHERE.*?;', code, re.S)[0]
old_insert = re.search(r'INSERT INTO T_FINISHED_FLIGHTS\b.*?;', previous, re.S)[0]
cols = [c.strip() for c in insert.split('(', 1)[1].split(')', 1)[0].split(',')]
source_cols = sorted(set(re.findall(r'\bG\.([A-Z_]+)', source + mark)))
DAY = datetime.date(2026, 11, 20).toordinal()
CUTOFF = datetime.date(2026, 11, 27).toordinal() - 62
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


def portable(stmt):
    stmt = re.sub(r'FOR UPDATE OF G.MOVEFINISH NOWAIT', '', stmt)
    stmt = stmt.replace('DAY_WORKING.ADD_DAY_TO_TIME', 'ADD_DAY_TO_TIME')
    stmt = stmt.replace('RETURNING ROWID INTO V_TARGET_ROWID', '').replace('INTO V_TARGET_COUNT', '')
    for table in ['T_FINISHED_FLIGHTS', 'T_DAY_FLIGHTS_GOINGON']:
        stmt = stmt.replace('UPDATE ' + table + ' F', 'UPDATE ' + table + ' AS F').replace('UPDATE ' + table + ' G', 'UPDATE ' + table + ' AS G')
    stmt = stmt.replace('DELETE FROM T_DAY_FLIGHTS_GOINGON G', 'DELETE FROM T_DAY_FLIGHTS_GOINGON AS G')
    start, sep, rest = stmt.partition(' SET ')
    if sep:
        assignments, where, predicate = rest.partition(' WHERE ')
        assignments = re.sub(r'(?m)\b[FG]\.([A-Z_]+)\s*=', r'\1 =', assignments)
        stmt = start + sep + assignments + where + predicate
    stmt = re.sub(r'V_SOURCE\.([A-Z_]+)', r':SRC_\1', stmt)
    return re.sub(r'\b(V_TARGET_DATE|V_TARGET_ROWID|V_RETENTION_CUTOFF)\b', r':\1', stmt)


def key(row):
    norm = lambda x: (x or '').strip().upper() or '#'
    return row['FLIGHT_ID'], int(row['FLIGHTDATE']), norm(row['FLIGHTNBR']), norm(row['FROM_AIRP']), norm(row['TO_AIRP'])


check('G.MOVEFINISH = 0' in source and 'G.MOVEFINISH = 1' in source and 'PENDING.ISACCEPTED = 0' in source, 'Moved rows selected only with a matching unaccepted target')
for field in ['FLIGHT_ID', 'FLIGHTDATE', 'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']:
    check('PENDING.' + field in source and 'F.' + field in sync, 'Full identity in source join and target update: ' + field)
check('IF V_SOURCE.MOVEFINISH <> 0 THEN' in code and code.index('IF V_SOURCE.MOVEFINISH <> 0 THEN') < code.index(insert), 'Missing target for moved source can never insert')
check(cols[-1] == 'ISACCEPTED' and len(cols) == 28 and 'V_SOURCE.CRAFT_TYPE, 1, 0' in insert, 'Original mapping plus explicit ISACCEPTED=0 on insert')
check(re.sub(r'\s+', ' ', insert.replace(', ISACCEPTED', '').replace('V_SOURCE.CRAFT_TYPE, 1, 0', 'V_SOURCE.CRAFT_TYPE, 1')).strip() == re.sub(r'\s+', ' ', old_insert).strip(), 'Original 27 insert field mappings are unchanged')
check('AND F.ISACCEPTED = 0' in sync and 'F.ROWID = V_TARGET_ROWID' in sync, 'Atomic status and physical-target guards')
assignments = sync.split('SET', 1)[1].split('WHERE', 1)[0]
changed_fields = re.findall(r'\bF\.([A-Z_]+)\s*=', assignments)
check(len(changed_fields) == 22 and len(set(changed_fields)) == 22, '22 non-identity source data fields synchronized')
for field in ['FLIGHT_ID', 'FLIGHTDATE', 'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP', 'ISACCEPTED', 'LASTUSER', 'LASTMODIFY', 'STT', 'CHECKED_ROUTE']:
    check(field not in changed_fields, 'Key/approval/review metadata not rewritten: ' + field)
check(sync.count('DECODE(') == len(changed_fields) and all('DECODE(F.' + field + ',' in sync for field in changed_fields), 'Null-safe no-op detection for every synchronized field')
check('DELETE FROM T_FINISHED_FLIGHTS' not in code and 'SET G.MOVEFINISH = 0' not in code, 'No target deletion or flag reset')
check('LOCK TABLE T_FINISHED_FLIGHTS IN SHARE ROW EXCLUSIVE MODE NOWAIT' in code and 'FOR UPDATE OF G.MOVEFINISH NOWAIT' in source, 'Same concurrency protection retained')
check(code.count(verify) == 2, 'Identity verified before and after target UPDATE including triggers')
check(not re.search(r'\bCOMMIT\b', code), 'No function commit; caller owns whole transaction')
check(cleanup == re.search(r'DELETE FROM T_DAY_FLIGHTS_GOINGON G\s+WHERE.*?;', previous, re.S)[0], '62-day cleanup unchanged')
check(mark == re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET.*?;', previous, re.S)[0], 'Original exact-ID source marking unchanged')


class Fixture:
    def __init__(self):
        self.db = sqlite3.connect(':memory:')
        self.db.row_factory = sqlite3.Row
        self.db.create_function('NVL', 2, lambda v, d: d if v is None else v)
        self.db.create_function('TRIM', 1, lambda v: (str(v).strip() or None) if v is not None else None)
        self.db.create_function('DECODE', 4, lambda a, b, same, diff: same if a == b else diff)
        self.db.create_function('ADD_DAY_TO_TIME', 2, lambda day, v: 'DD' + v if v else None)
        self.db.create_function('TO_CHAR', 2, lambda day, fmt: datetime.date.fromordinal(int(day)).strftime('%d-%b-%y'))
        def typed(name):
            return name + (' INTEGER PRIMARY KEY' if name == 'ID' else ' REAL' if name in ['FLIGHTDATE', 'DATE_OLD'] else ' INTEGER' if name in ['FLIGHT_ID', 'MOVEFINISH', 'ISMESSAGEBIND', 'ISACCEPTED'] else '')
        self.db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (' + ','.join(map(typed, source_cols)) + ')')
        self.db.execute('CREATE TABLE T_FINISHED_FLIGHTS (' + ','.join(map(typed, cols)) + ',LASTUSER,LASTMODIFY,STT,CHECKED_ROUTE)')
        self.db.execute('CREATE TABLE T_FLIGHTCANCEL (FLIGHTDATE,CALLSIGN,FROM_AIRP,TO_AIRP)')
        self.db.execute('CREATE TABLE SYNC_AUDIT (FLIGHT_ID)')
        self.db.execute('CREATE TRIGGER pending_update_audit AFTER UPDATE ON T_FINISHED_FLIGHTS BEGIN INSERT INTO SYNC_AUDIT VALUES(NEW.FLIGHT_ID); END')
        self.synced = 0

    def seed(self, row_id=1, **extra):
        row = dict(ID=row_id, FLIGHT_ID=100, FLIGHTDATE=DAY, FLIGHTNBR='HVN10', FROM_AIRP='VVNB', TO_AIRP='VVTS', PERMTYPE='LD', ETD='1035', ETA='1235', ATD='201040', ATA='201230', CRAFT_TYPE='A350', ROUTE_TT='Q1', REMARK=None, LETTER_TYPE='ARR', ISMESSAGEBIND=1, MOVEFINISH=0)
        row.update(extra)
        self.db.execute('INSERT INTO T_DAY_FLIGHTS_GOINGON (' + ','.join(row) + ') VALUES (' + ','.join('?' for _ in row) + ')', list(row.values()))

    def destination(self, **extra):
        row = dict(FLIGHT_ID=100, FLIGHTDATE=DAY, FLIGHTNBR='HVN10', FROM_AIRP='VVNB', TO_AIRP='VVTS', ISACCEPTED=0, LASTUSER='EDITOR', LASTMODIFY='OLD', STT=7, CHECKED_ROUTE=1)
        row.update(extra)
        self.db.execute('INSERT INTO T_FINISHED_FLIGHTS (' + ','.join(row) + ') VALUES (' + ','.join('?' for _ in row) + ')', list(row.values()))

    def edit_source(self, row_id=1, **values):
        self.db.execute('UPDATE T_DAY_FLIGHTS_GOINGON SET ' + ','.join(k + '=?' for k in values) + ' WHERE ID=?', [*values.values(), row_id])

    def flag(self, row_id=1):
        r = self.db.execute('SELECT MOVEFINISH FROM T_DAY_FLIGHTS_GOINGON WHERE ID=?', (row_id,)).fetchone()
        return r[0] if r else None

    def count(self):
        return self.db.execute('SELECT COUNT(*) FROM T_FINISHED_FLIGHTS').fetchone()[0]

    def dest(self):
        return self.db.execute('SELECT * FROM T_FINISHED_FLIGHTS ORDER BY ROWID').fetchone()

    def run(self, day=DAY, fail=None):
        if day is None:
            return 10
        db = self.db
        db.execute('SAVEPOINT finished_main')
        try:
            sources = [dict(r) for r in db.execute(portable(source), {'V_TARGET_DATE': day})]
            keys = set()
            for r in sources:
                if r['ID'] is None or not (r['FLIGHTNBR'] or '').strip() or key(r) in keys:
                    raise ValueError('Duplicate/invalid source')
                keys.add(key(r))
            targets = [dict(r) for r in db.execute(portable(target), {'V_TARGET_DATE': day})]
            counts = collections.Counter(key(r) for r in targets)
            rowids = {key(r): r['TARGET_ROWID'] for r in targets}
            if any(counts[k] > 1 for k in keys):
                raise ValueError('Duplicate target')
            for r in sources:
                p = {'SRC_' + field: value for field, value in r.items()}
                p.update(V_TARGET_DATE=day)
                if not counts[key(r)]:
                    if r['MOVEFINISH'] != 0:
                        raise ValueError('Moved source missing target')
                    cur = db.execute(portable(insert), p)
                    assert cur.rowcount == 1
                    rowids[key(r)] = cur.lastrowid
                    counts[key(r)] = 1
                p['V_TARGET_ROWID'] = rowids[key(r)]
                if db.execute(portable(verify), p).fetchone()[0] != 1:
                    raise ValueError('Target changed before update')
                if fail == 'approve_before_update':
                    db.execute('UPDATE T_FINISHED_FLIGHTS SET ISACCEPTED=1 WHERE ROWID=?', (p['V_TARGET_ROWID'],))
                self.synced = db.execute(portable(sync), p).rowcount
                if fail == 'sync':
                    raise ValueError('Target update failed')
                if fail == 'trigger':
                    db.execute("UPDATE T_FINISHED_FLIGHTS SET TO_AIRP='OTHER' WHERE ROWID=?", (p['V_TARGET_ROWID'],))
                if db.execute(portable(verify), p).fetchone()[0] != 1:
                    raise ValueError('Target changed after update')
                if r['MOVEFINISH'] == 0:
                    if fail == 'mark' or (fail == 'second' and r['ID'] == 2):
                        raise ValueError('Source update failed')
                    if db.execute(portable(mark), p).rowcount != 1:
                        raise ValueError('Source not marked')
        except (sqlite3.DatabaseError, ValueError):
            db.execute('ROLLBACK TO finished_main')
            db.execute('RELEASE finished_main')
            return 10
        db.execute('SAVEPOINT cleanup')
        try:
            if fail == 'cleanup':
                raise ValueError('Cleanup failed')
            db.execute(portable(cleanup), {'V_RETENTION_CUTOFF': CUTOFF})
        except (sqlite3.DatabaseError, ValueError):
            db.execute('ROLLBACK TO cleanup')
            db.execute('RELEASE cleanup')
            db.execute('RELEASE finished_main')
            return 2
        db.execute('RELEASE cleanup')
        db.execute('RELEASE finished_main')
        return 0


f = Fixture(); f.seed()
check(f.run() == 0 and f.count() == 1 and f.flag() == 1 and f.dest()['ISACCEPTED'] == 0, 'Initial insert then flag=1, target explicitly unaccepted')
f.edit_source(ETD='1100', ETA='1300', ATD='201105', ATA='201305', REGISTRATION='VNNEW', CRAFT_TYPE='A321', ROUTE_TT='W1/R474', REMARK='SOURCE EDIT')
check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'MOVEFINISH=1 re-export updates without insert or flag reset')
r = f.dest()
check(tuple(r[c] for c in ['ETD','ETA','ATD','ATA','REGISTRATION','CRAFT_TYPE','REAL_CRAFT_TYPE','VIA','FPL_VIA','REMARK','ISACCEPTED']) == ('DD1100','DD1300','201105','201305','VNNEW','A321','A321','W1/R474','W1/R474','SOURCE EDIT',0), 'All requested time/craft/route/remark data propagated')
check(f.run() == 0 and f.synced == 0 and f.count() == 1, 'Unchanged re-export performs no UPDATE/no history churn')
audit_before = f.db.execute('SELECT COUNT(*) FROM SYNC_AUDIT').fetchone()[0]
check(f.run() == 0 and f.db.execute('SELECT COUNT(*) FROM SYNC_AUDIT').fetchone()[0] == audit_before, 'No-op does not fire destination UPDATE history trigger')
f.edit_source(REMARK=None, REGISTRATION=None)
check(f.run() == 0 and f.dest()['REMARK'] is None and f.dest()['REGISTRATION'] is None, 'Null clearing is synchronized')
f.db.execute("UPDATE T_FINISHED_FLIGHTS SET ISACCEPTED=1,REMARK='ACCEPTED EDIT',ETD='MANUAL'")
accepted = tuple(f.dest()); f.edit_source(REMARK='NEW SOURCE', ETD='1200')
audit_before = f.db.execute('SELECT COUNT(*) FROM SYNC_AUDIT').fetchone()[0]
check(f.run() == 0 and tuple(f.dest()) == accepted and f.count() == 1, 'Approved destination never overwritten by later source change')
check(f.db.execute('SELECT COUNT(*) FROM SYNC_AUDIT').fetchone()[0] == audit_before, 'Approved destination receives no UPDATE/history event')
for field in changed_fields:
    f = Fixture(); f.seed(); check(f.run() == 0, 'Initial archive for field sync fixture: ' + field)
    source_field = {'VIA':'ROUTE_TT','FPL_VIA':'ROUTE_TT','REAL_CRAFT_TYPE':'CRAFT_TYPE'}.get(field, field)
    value = 123 if field in ['FLIGHT_PK','PERM_ID','CRAFT_ID','MTOW','VALIDHOURS'] else DAY-1 if field == 'DATE_OLD' else '1500' if field in ['ETD','ETA'] else '201510' if field in ['ATD','ATA'] else 'NO' if field == 'FLIGHT_TYPE' else 'EDIT'
    if field == 'ISMESSAGEBIND':
        f.db.execute('UPDATE T_FINISHED_FLIGHTS SET ISMESSAGEBIND=2')
        expected = 1
    else:
        f.edit_source(**{source_field:value})
        expected = 'DD' + value if field in ['ETD','ETA'] else value
    check(f.run() == 0 and f.count() == 1 and f.dest()[field] == expected and f.flag() == 1, 'Exact synchronized field mapping: ' + field)
for state in [1, None, 2]:
    f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ISACCEPTED=state, REMARK='KEEP')
    before = tuple(f.dest())
    check(f.run() == 0 and tuple(f.dest()) == before and f.count() == 1, 'Only exact ISACCEPTED=0 allows update: ' + str(state))
for field, value in [('FLIGHTDATE',DAY+1),('FLIGHTNBR','EDITED'),('FROM_AIRP','VVCR'),('TO_AIRP','VVDN'),('FLIGHT_ID',999)]:
    for accepted in [0, 1]:
        f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ISACCEPTED=accepted, **{field:value})
        before = tuple(f.dest())
        check(f.run() == 0 and f.count() == 1 and tuple(f.dest()) == before, 'Changed identity never guesses another target or reinserts: ' + field + '/' + str(accepted))
f = Fixture(); f.seed(MOVEFINISH=1)
check(f.run() == 0 and f.count() == 0 and f.flag() == 1, 'Deleted/missing target is not recreated for already moved source')
f = Fixture(); f.seed(); f.destination(ETD='OLD')
check(f.run() == 0 and f.count() == 1 and f.flag() == 1 and f.dest()['ETD']=='DD1035', 'Existing unaccepted target gets updated and source 0 is marked')
check(tuple(f.dest()[c] for c in ['LASTUSER','LASTMODIFY','STT','CHECKED_ROUTE']) == ('EDITOR','OLD',7,1), 'Approval/review metadata retained')
f = Fixture(); f.seed(); f.destination(ISACCEPTED=1, ETD='MANUAL')
check(f.run() == 0 and f.count() == 1 and f.flag() == 1 and f.dest()['ETD']=='MANUAL', 'Source 0 with existing approved target marks only, no overwrite')
f = Fixture(); f.seed(MOVEFINISH=1); f.seed(2, FLIGHT_ID=200, FLIGHTNBR='HVN20'); f.destination(ETD='OLD')
check(f.run() == 0 and f.count() == 2 and f.flag(1)==1 and f.flag(2)==1 and f.dest()['ETD']=='DD1035', 'Same export updates pending moved row and inserts a different new row')
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(TO_AIRP='VVDN', ETD='UNRELATED'); f.destination(ETD='OLD')
check(f.run()==0 and f.count()==2 and f.dest()['ETD']=='UNRELATED', 'Shared FLIGHT_ID on another route never updated')
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(FLIGHTNBR=' hvn10 ', ETD='OLD')
check(f.run()==0 and f.dest()['ETD']=='DD1035' and f.dest()['FLIGHTNBR']==' hvn10 ', 'Normalized key matches but identity text itself remains untouched')
for changes in [{'LETTER_TYPE':'CNL'}, {'REMARK':'OLD CNL'}, {'ATA':None}, {'ISMESSAGEBIND':3}, {'MOVEFINISH':None}, {'MOVEFINISH':2}]:
    f = Fixture(); f.seed(**{**{'MOVEFINISH':1}, **changes}); f.destination(ETD='KEEP')
    check(f.run()==0 and f.dest()['ETD']=='KEEP', 'Existing completion/cancel/status eligibility preserved: ' + str(changes))
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ETD='KEEP'); f.db.execute("INSERT INTO T_FLIGHTCANCEL VALUES('20-Nov-26','HVN10','VVNB','VVTS')")
check(f.run()==0 and f.dest()['ETD']=='KEEP', 'T_FLIGHTCANCEL still excludes sync')
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ETD='KEEP'); f.destination(ETD='DUPLICATE')
check(f.run()==10 and f.count()==2 and f.dest()['ETD']=='KEEP', 'Duplicate target fails before synchronization')
f = Fixture(); f.seed(MOVEFINISH=1); f.seed(2,MOVEFINISH=1); f.destination(ETD='KEEP')
check(f.run()==10 and f.dest()['ETD']=='KEEP', 'Duplicate eligible source never chooses arbitrary row')
for failure in ['sync', 'trigger']:
    f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ETD='KEEP')
    before=tuple(f.dest())
    check(f.run(fail=failure)==10 and tuple(f.dest())==before and f.flag()==1, 'Failed update rolls back atomically: '+failure)
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ETD='KEEP'); f.seed(2,FLIGHT_ID=200,FLIGHTNBR='HVN20')
check(f.run(fail='second')==10 and f.count()==1 and f.dest()['ETD']=='KEEP' and f.flag(2)==0, 'Later insert/mark failure rolls back earlier pending update too')
check(f.db.execute('SELECT COUNT(*) FROM SYNC_AUDIT').fetchone()[0] == 0, 'Failed batch rolls back history events from earlier pending sync')
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ETD='KEEP')
check(f.run(fail='approve_before_update')==0 and f.dest()['ETD']=='KEEP' and f.dest()['ISACCEPTED']==1, 'UPDATE status guard blocks write if destination became approved')
f = Fixture(); f.seed(); f.seed(2, FLIGHTDATE=CUTOFF,ATA=None)
check(f.run()==0 and f.flag(2) is None, 'Original 62-day cleanup including unmoved rows retained')
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(ETD='OLD'); f.seed(2,FLIGHTDATE=CUTOFF,ATA=None)
check(f.run(fail='cleanup')==2 and f.dest()['ETD']=='DD1035' and f.flag(2)==0, 'Cleanup failure preserves main work for caller to decide rollback')
check(f.run(day=None)==10, 'Null flight date rejected')

if '--oracle-compile' in sys.argv:
    sys.path.insert(0, str(ROOT/'tools'))
    from db_config import get_connection_info
    import oracledb
    u, p, dsn = get_connection_info()
    args=oracledb.ConnectParams(); args.parse_connect_string(dsn); args.set(tcp_connect_timeout=4,retry_count=0)
    with oracledb.connect(user=u,password=p,params=args) as cnn:
        cnn.call_timeout=12000
        # Compile local function definition only; do NOT invoke it, no package DDL.
        cnn.cursor().execute('DECLARE ' + sql[sql.index('FUNCTION REMOVE_FINISHED_FLIGHS_DEL_NEW'):] + '\nBEGIN NULL; END;')
        check(True, 'Exact new function compiles as an uninvoked local Oracle declaration')

print(f'PASS: {checks} pending-finished sync/approval/identity/rollback/retention checks; no live function execution.')
