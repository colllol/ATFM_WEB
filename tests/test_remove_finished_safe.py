"""Exact SQL + isolated transaction fixtures; never execute the live Oracle function."""
import collections
import datetime
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261126_DAY_WORKING_REMOVE_FINISHED_FLIGHS_DEL_NEW_movefinish0.sql').read_text(encoding='utf-8')
code = re.sub(r'--[^\n]*', '', sql).upper()
previous_sql = (ROOT / 'Database/Oracle/20261121_DAY_WORKING_REMOVE_FINISHED_FLIGHS_DEL_NEW_safe.sql').read_text(encoding='utf-8')
previous_code = re.sub(r'--[^\n]*', '', previous_sql).upper()
source = re.search(r'CURSOR C_SOURCE IS\s*(SELECT.*?FOR UPDATE OF G.MOVEFINISH NOWAIT);', code, re.S)[1]
target = re.search(r'SELECT F.ROWID AS TARGET_ROWID.*?V_TARGET_DATE \+ 1', code, re.S)[0]
insert = re.search(r'INSERT INTO T_FINISHED_FLIGHTS\b.*?;', code, re.S)[0]
verify = re.search(r'SELECT COUNT\(\*\) INTO V_TARGET_COUNT.*?;', code, re.S)[0]
update = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET.*?;', code, re.S)[0]
cleanup = re.search(r'DELETE FROM T_DAY_FLIGHTS_GOINGON G\s+WHERE.*?;', code, re.S)[0]
target_cols = [c.strip() for c in insert.split('(', 1)[1].split(')', 1)[0].split(',')]
source_cols = sorted(set(re.findall(r'\bG\.([A-Z_]+)', source + update)))
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


check(re.search(r'FUNCTION REMOVE_FINISHED_FLIGHS_DEL_NEW\s*\(\s*DATE_FLY DATE,\s*ERR\s+OUT VARCHAR2\s*\) RETURN NUMBER', code), 'Public signature retained')
check('DELETE FROM T_FINISHED_FLIGHTS' not in code and 'UPDATE T_FINISHED_FLIGHTS' not in code, 'No destructive target rebuild or manual-data overwrite')
check('ISACCEPTED' not in code, 'Target existence independent of acceptance')
check(len(target_cols) == 27, 'Existing insert column mapping retained')
check('LOCK TABLE T_FINISHED_FLIGHTS IN SHARE ROW EXCLUSIVE MODE NOWAIT' in code, 'Concurrent target writers serialized without indefinite wait')
check(code.index('SAVEPOINT FINISHED_NEW_MAIN_BEGIN') < code.index('LOCK TABLE') < code.index('OPEN C_SOURCE'), 'Rollback boundary before lock acquisition')
check('FOR UPDATE OF G.MOVEFINISH NOWAIT' in source, 'Only selected source rows locked')
check('AND G.MOVEFINISH = 0' in source, 'Only MOVEFINISH=0 rows are eligible, never reconcile already transferred rows')
check('DUPLICATE ELIGIBLE SOURCE' in code and 'DUPLICATE FINISHED TARGET' in code, 'Ambiguous groups fail explicitly')
check(code.index('DUPLICATE FINISHED TARGET') < code.index(insert), 'Preflight duplicates before any inserts')
check('WHERE G.ID = V_SOURCE.ID' in update and 'AND EXISTS' in update, 'Flag by primary key only after confirmed target')
check('F.ROWID = V_TARGET_ROWID' in verify and 'F.ROWID = V_TARGET_ROWID' in update, 'Target verification uses direct rowid access')
for field in ['FLIGHT_ID', 'FLIGHTDATE', 'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']:
    check('F.' + field in verify and 'F.' + field in update, 'Full target identity includes ' + field)
check('IF V_SOURCE.MOVEFINISH = 0 THEN' in code and 'AND G.MOVEFINISH = 0' in update, 'Source flag changes only from exactly 0 to 1')
check('NOT EXISTS' in update and 'FROM T_FLIGHTCANCEL B' in update, 'Cancellation rechecked before flag update')
check('ROLLBACK TO FINISHED_NEW_MAIN_BEGIN' in code and 'SQL%ROWCOUNT <> 1' in code, 'Failed move rolls back insert and flag together')
check(not re.search(r'\bCOMMIT\b', re.sub(r"'(?:''|[^'])*'", "''", code)), 'Caller retains commit ownership')
check("TRUNC(CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE)) - 62" in code, 'UTC retention cutoff retained exactly')
check(re.sub(r'\s+', ' ', cleanup).strip() == 'DELETE FROM T_DAY_FLIGHTS_GOINGON G WHERE G.FLIGHTDATE <= V_RETENTION_CUTOFF;', '62-day cleanup predicate unchanged, including unmoved rows')
check('IF V_ERROR1 = 0 THEN' in code and 'SAVEPOINT FINISHED_NEW_CLEANUP_BEGIN' in code and 'RETURN V_ERROR1 * 10 + V_ERROR2' in code, 'Cleanup ordering/return codes preserved')
expected_code = previous_code.replace('AND G.ISMESSAGEBIND IN (0, 1, 2)\n          AND G.FLIGHT_ID', 'AND G.ISMESSAGEBIND IN (0, 1, 2)\n          AND G.MOVEFINISH = 0\n          AND G.FLIGHT_ID').replace('IF NVL(V_SOURCE.MOVEFINISH, 0) <> 1 THEN', 'IF V_SOURCE.MOVEFINISH = 0 THEN').replace('WHERE G.ID = V_SOURCE.ID\n                   AND G.FLIGHT_ID', 'WHERE G.ID = V_SOURCE.ID\n                   AND G.MOVEFINISH = 0\n                   AND G.FLIGHT_ID')
check(re.sub(r'\s+', ' ', code).strip() == re.sub(r'\s+', ' ', expected_code).strip(), 'Only three MOVEFINISH guards change executable SQL; all other logic matches previous safe version')

DAY = datetime.date(2026, 11, 20).toordinal()
CUTOFF = datetime.date(2026, 11, 21).toordinal() - 62


def portable(stmt):
    stmt = re.sub(r'FOR UPDATE OF G.MOVEFINISH NOWAIT', '', stmt)
    stmt = stmt.replace('DAY_WORKING.ADD_DAY_TO_TIME', 'ADD_DAY_TO_TIME')
    stmt = stmt.replace('RETURNING ROWID INTO V_TARGET_ROWID', '').replace('INTO V_TARGET_COUNT', '')
    stmt = stmt.replace('UPDATE T_DAY_FLIGHTS_GOINGON G', 'UPDATE T_DAY_FLIGHTS_GOINGON AS G').replace('SET G.MOVEFINISH', 'SET MOVEFINISH')
    stmt = stmt.replace('DELETE FROM T_DAY_FLIGHTS_GOINGON G', 'DELETE FROM T_DAY_FLIGHTS_GOINGON AS G')
    stmt = re.sub(r'V_SOURCE\.([A-Z_]+)', r':SRC_\1', stmt)
    return re.sub(r'\b(V_TARGET_DATE|V_TARGET_ROWID|V_RETENTION_CUTOFF)\b', r':\1', stmt)


def key(row):
    norm = lambda value: (value or '').strip().upper() or '#'
    return row['FLIGHT_ID'], int(row['FLIGHTDATE']), norm(row['FLIGHTNBR']), norm(row['FROM_AIRP']), norm(row['TO_AIRP'])


class Fixture:
    def __init__(self):
        self.db = sqlite3.connect(':memory:')
        self.db.row_factory = sqlite3.Row
        self.db.create_function('NVL', 2, lambda value, default: default if value is None else value)
        self.db.create_function('ADD_DAY_TO_TIME', 2, lambda day, value: 'DD' + value if value else None)
        self.db.create_function('TO_CHAR', 2, lambda day, fmt: datetime.date.fromordinal(int(day)).strftime('%d-%b-%y'))
        typed = lambda name: name + (' INTEGER PRIMARY KEY' if name == 'ID' else ' REAL' if name in ['FLIGHTDATE', 'DATE_OLD'] else ' INTEGER' if name in ['FLIGHT_ID', 'MOVEFINISH', 'ISMESSAGEBIND'] else '')
        self.db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (' + ','.join(map(typed, source_cols)) + ')')
        self.db.execute('CREATE TABLE T_FINISHED_FLIGHTS (' + ','.join(map(typed, target_cols)) + ',ISACCEPTED INTEGER DEFAULT 0,LASTUSER)')
        self.db.execute('CREATE TABLE T_FLIGHTCANCEL (FLIGHTDATE,CALLSIGN,FROM_AIRP,TO_AIRP)')

    def seed(self, row_id=1, **extra):
        row = dict(ID=row_id, FLIGHT_ID=100, FLIGHTDATE=DAY, FLIGHTNBR='HVN10', FROM_AIRP='VVNB', TO_AIRP='VVTS', PERMTYPE='LD', ETD='1035', ETA='1235', ATD='201040', ATA='201230', CRAFT_TYPE='A350', ROUTE_TT='Q1', REMARK=None, LETTER_TYPE='ARR', ISMESSAGEBIND=1, MOVEFINISH=0)
        row.update(extra)
        self.db.execute('INSERT INTO T_DAY_FLIGHTS_GOINGON (' + ','.join(row) + ') VALUES (' + ','.join('?' for _ in row) + ')', list(row.values()))
        return row

    def destination(self, **extra):
        row = dict(FLIGHT_ID=100, FLIGHTDATE=DAY, FLIGHTNBR='HVN10', FROM_AIRP='VVNB', TO_AIRP='VVTS', ISACCEPTED=0, LASTUSER=None)
        row.update(extra)
        self.db.execute('INSERT INTO T_FINISHED_FLIGHTS (' + ','.join(row) + ') VALUES (' + ','.join('?' for _ in row) + ')', list(row.values()))

    def flag(self, row_id=1):
        result = self.db.execute('SELECT MOVEFINISH FROM T_DAY_FLIGHTS_GOINGON WHERE ID=?', (row_id,)).fetchone()
        return result[0] if result else None

    def count(self):
        return self.db.execute('SELECT COUNT(*) FROM T_FINISHED_FLIGHTS').fetchone()[0]

    def run(self, day=DAY, fail=None):
        if day is None:
            return 10
        db = self.db
        db.execute('SAVEPOINT finished_main')
        try:
            sources = [dict(r) for r in db.execute(portable(source), {'V_TARGET_DATE': day})]
            source_keys = set()
            for row in sources:
                if row['ID'] is None or not (row['FLIGHTNBR'] or '').strip() or key(row) in source_keys:
                    raise ValueError('Invalid or ambiguous source')
                source_keys.add(key(row))
            targets = [dict(r) for r in db.execute(portable(target), {'V_TARGET_DATE': day})]
            counts = collections.Counter(key(row) for row in targets)
            rowids = {key(row): row['TARGET_ROWID'] for row in targets}
            if any(counts[k] > 1 for k in source_keys):
                raise ValueError('Ambiguous target')
            for row in sources:
                params = {'SRC_' + field: value for field, value in row.items()}
                params.update(V_TARGET_DATE=day)
                if not counts[key(row)]:
                    cur = db.execute(portable(insert), params)
                    assert cur.rowcount == 1
                    rowids[key(row)] = cur.lastrowid
                    counts[key(row)] = 1
                params['V_TARGET_ROWID'] = rowids[key(row)]
                if fail == 'after_insert' or (fail == 'second_after_insert' and row['ID'] == 2):
                    raise ValueError('Source update failed')
                if fail == 'target_trigger':
                    db.execute("UPDATE T_FINISHED_FLIGHTS SET FLIGHTNBR='OTHER' WHERE ROWID=?", (params['V_TARGET_ROWID'],))
                if db.execute(portable(verify), params).fetchone()[0] != 1:
                    raise ValueError('Target identity changed')
                if (row['MOVEFINISH'] or 0) != 1:
                    if fail == 'new_cancel':
                        db.execute('INSERT INTO T_FLIGHTCANCEL VALUES (?,?,?,?)', (datetime.date.fromordinal(day).strftime('%d-%b-%y'), row['FLIGHTNBR'], row['FROM_AIRP'], row['TO_AIRP']))
                    if db.execute(portable(update), params).rowcount != 1:
                        raise ValueError('Source not marked')
        except (ValueError, sqlite3.DatabaseError):
            db.execute('ROLLBACK TO finished_main')
            db.execute('RELEASE finished_main')
            return 10
        db.execute('SAVEPOINT cleanup')
        try:
            if fail == 'cleanup':
                raise ValueError('Cleanup failed')
            db.execute(portable(cleanup), {'V_RETENTION_CUTOFF': CUTOFF})
        except ValueError:
            db.execute('ROLLBACK TO cleanup')
            db.execute('RELEASE cleanup')
            db.execute('RELEASE finished_main')
            return 2
        db.execute('RELEASE cleanup')
        db.execute('RELEASE finished_main')
        return 0


f = Fixture(); f.seed()
check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'One eligible row inserts and marks successfully')
check(tuple(f.db.execute('SELECT ETD,ETA,VIA,FPL_VIA,CRAFT_TYPE,REAL_CRAFT_TYPE,ISMESSAGEBIND FROM T_FINISHED_FLIGHTS').fetchone()) == ('DD1035', 'DD1235', 'Q1', 'Q1', 'A350', 'A350', 1), 'Original time/route/craft mapping preserved')
check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Retry is idempotent after MOVEFINISH=1')
for accepted, user in [(0, 'EDITOR'), (1, 'EDITOR'), (0, None)]:
    f = Fixture(); f.seed(); f.destination(ISACCEPTED=accepted, LASTUSER=user, ETD='MANUAL')
    check(f.run() == 0 and f.count() == 1 and f.flag() == 1, f'Existing target marks source independent of acceptance: {accepted}/{user}')
    check(tuple(f.db.execute('SELECT ETD,ISACCEPTED,LASTUSER FROM T_FINISHED_FLIGHTS').fetchone()) == ('MANUAL', accepted, user), 'Existing target never overwritten')
f = Fixture(); f.seed(); f.destination(FLIGHTDATE=DAY+1); f.destination(TO_AIRP='VVDN')
check(f.run() == 0 and f.count() == 3 and f.flag() == 1, 'Same FLIGHT_ID on another day/route is not mistaken for this flight')
f = Fixture(); f.seed(FLIGHTDATE=DAY+0.2); f.destination(FLIGHTDATE=DAY+0.8, FLIGHTNBR=' hvn10 ')
check(f.run() == 0 and f.count() == 1, 'Identity uses flight day and normalized callsign, not timestamp equality')
f = Fixture(); f.seed(); f.seed(2, FLIGHTNBR=' hvn10 ', LETTER_TYPE='FPL')
check(f.run() == 10 and f.count() == 0 and f.flag(1) == 0 and f.flag(2) == 0, 'Duplicate eligible source fails before writes instead of selecting arbitrary row')
f = Fixture(); f.seed(); f.seed(2, LETTER_TYPE='CNL')
check(f.run() == 0 and f.count() == 1 and f.flag(1) == 1 and f.flag(2) == 0, 'CNL sibling with shared FLIGHT_ID is not included or marked')
f = Fixture(); f.seed(); f.destination(); f.destination(ISACCEPTED=1)
check(f.run() == 10 and f.count() == 2 and f.flag() == 0, 'Duplicate target is reported without deleting data or marking source')
f = Fixture(); f.seed(); f.destination(FLIGHT_ID=999); f.destination(FLIGHT_ID=999)
check(f.run() == 0 and f.count() == 3, 'Unrelated target duplicates do not corrupt or block selected flight')
f = Fixture(); f.seed(MOVEFINISH=1)
check(f.run() == 0 and f.count() == 0 and f.flag() == 1, 'Already transferred source never recreates a missing or changed target')
f = Fixture(); f.seed(MOVEFINISH=None)
check(f.run() == 0 and f.count() == 0 and f.flag() is None, 'NULL flag is not silently treated as 0')
f = Fixture(); f.seed(MOVEFINISH=2)
check(f.run() == 0 and f.count() == 0 and f.flag() == 2, 'Other source flag values are not eligible')
for column, value in [('FLIGHTNBR', 'HVN_CHANGED'), ('FLIGHTDATE', DAY+1), ('FROM_AIRP', 'VVCR'), ('TO_AIRP', 'VVDN'), ('FLIGHT_ID', 999)]:
    f = Fixture(); f.seed()
    check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Initial archive succeeds before accepted edit: ' + column)
    f.db.execute('UPDATE T_FINISHED_FLIGHTS SET ISACCEPTED=1,LASTUSER=?,ETD=?,REMARK=?,' + column + '=?', ('EDITOR', 'MANUAL', 'ACCEPTED EDIT', value))
    accepted_before = tuple(f.db.execute('SELECT * FROM T_FINISHED_FLIGHTS').fetchone())
    check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Re-export does not duplicate accepted flight after identity edit: ' + column)
    check(tuple(f.db.execute('SELECT * FROM T_FINISHED_FLIGHTS').fetchone()) == accepted_before, 'Accepted/manual target remains byte-for-byte unchanged: ' + column)
f = Fixture(); f.seed(MOVEFINISH=1); f.seed(2, MOVEFINISH=0, TO_AIRP='VVDN')
f.destination(ISACCEPTED=1, FLIGHTNBR='EDITED')
check(f.run() == 0 and f.count() == 2 and f.flag(1) == 1 and f.flag(2) == 1, 'Mixed day skips edited accepted flight but still transfers new eligible row')
f = Fixture(); f.seed(MOVEFINISH=1); f.destination(); f.destination(ISACCEPTED=1)
check(f.run() == 0 and f.count() == 2 and f.flag() == 1, 'Historical target duplicates for an already transferred source are not reprocessed')
f = Fixture(); f.seed(FLIGHTNBR=None)
check(f.run() == 10 and f.count() == 0 and f.flag() == 0, 'Missing callsign cannot silently mark a flight')
f = Fixture(); f.seed(); f.seed(2, TO_AIRP='VVDN')
check(f.run() == 0 and f.count() == 2 and f.flag(1) == 1 and f.flag(2) == 1, 'Distinct route keys sharing FLIGHT_ID can be archived independently')

cases = [({'FROM_AIRP': 'LFPG', 'ATD': None}, 1), ({'TO_AIRP': 'LFPG', 'ATA': None}, 1), ({'ATA': None}, 0), ({'ATD': None}, 0), ({'FROM_AIRP': 'LFPG', 'TO_AIRP': 'ZGGG', 'PERMTYPE': 'O/F'}, 0), ({'FROM_AIRP': 'LFPG', 'TO_AIRP': 'ZGGG'}, 0), ({'LETTER_TYPE': ' cnl '}, 0), ({'REMARK': 'old cnl note'}, 0), ({'ISMESSAGEBIND': 3}, 0), ({'FLIGHT_ID': None}, 0), ({'FLIGHTDATE': DAY+1}, 0), ({'TO_AIRP': 'LFPG', 'ATD': None}, 0), ({'FROM_AIRP': 'LFPG', 'ATA': None}, 0)]
for changes, expected in cases:
    f = Fixture(); f.seed(**changes)
    check(f.run() == 0 and f.count() == expected and f.flag() == expected, 'Completion/cancel/date filter: ' + str(changes))
f = Fixture(); f.seed(); f.db.execute("INSERT INTO T_FLIGHTCANCEL VALUES ('20-Nov-26','HVN10','VVNB','VVTS')")
check(f.run() == 0 and f.count() == 0 and f.flag() == 0, 'T_FLIGHTCANCEL entry excluded before transfer')
for failure in ['after_insert', 'target_trigger', 'new_cancel']:
    f = Fixture(); f.seed(); f.destination(FLIGHT_ID=999)
    check(f.run(fail=failure) == 10 and f.count() == 1 and f.flag() == 0, 'Main error rolls back inserts and flag, preserving caller data: ' + failure)
f = Fixture(); f.seed(); f.seed(2, TO_AIRP='VVDN')
check(f.run(fail='second_after_insert') == 10 and f.count() == 0 and f.flag(1) == 0 and f.flag(2) == 0, 'Later-row failure rolls back earlier insert and already-set flag')
f = Fixture(); f.seed(); f.seed(2, FLIGHTDATE=CUTOFF, ATA=None); f.seed(3, FLIGHTDATE=CUTOFF+0.5, ATA=None)
check(f.run() == 0 and f.flag(2) is None and f.flag(3) == 0, 'Original 62-day cutoff retained, including deletion of unmoved rows')
f = Fixture(); f.seed(); f.seed(2, FLIGHTDATE=CUTOFF, ATA=None)
check(f.run(fail='after_insert') == 10 and f.flag(2) == 0, 'No cleanup after main failure')
f = Fixture(); f.seed(); f.seed(2, FLIGHTDATE=CUTOFF, ATA=None)
check(f.run(fail='cleanup') == 2 and f.count() == 1 and f.flag() == 1 and f.flag(2) == 0, 'Cleanup error rolls back cleanup only and returns legacy code 2')
f = Fixture(); f.seed(FLIGHTDATE=CUTOFF, ATA=None)
check(f.run(day=None) == 10 and f.flag() == 0, 'NULL date returns 10 without cleanup')
print(f'PASS: {checks} safe finished-transfer SQL/identity/idempotence/rollback/retention checks; no Oracle writes.')
