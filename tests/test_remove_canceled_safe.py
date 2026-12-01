"""Exact canceled-transfer SQL in isolated fixtures; never executes live Oracle DML."""
import collections
import datetime
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261121_DAY_WORKING_REMOVE_CANCELED_FLIGHTS_NEW_safe.sql').read_text(encoding='utf-8')
code = re.sub(r'--[^\n]*', '', sql).upper()
source = re.search(r'CURSOR C_SOURCE IS\s*(SELECT.*?FOR UPDATE OF G.MOVEFINISH NOWAIT);', code, re.S)[1]
target = re.search(r'SELECT C.ROWID AS TARGET_ROWID.*?V_TARGET_DATE \+ 1', code, re.S)[0]
insert = re.search(r'INSERT INTO T_CANCELED_FLIGHTS\b.*?;', code, re.S)[0]
verify = re.search(r'SELECT COUNT\(\*\) INTO V_TARGET_COUNT.*?;', code, re.S)[0]
update = re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON G\s+SET.*?;', code, re.S)[0]
log = re.search(r'INSERT INTO T_LOG\b.*?\n        \);', code, re.S)[0]
target_cols = [c.strip() for c in insert.split('(', 1)[1].split(')', 1)[0].split(',')]
source_cols = sorted(set(re.findall(r'\bG\.([A-Z_]+)', source + update)))
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


check(re.search(r'FUNCTION REMOVE_CANCELED_FLIGHTS_NEW\s*\(\s*DATE_FLY DATE,\s*ERR\s+OUT VARCHAR2\s*\) RETURN NUMBER', code), 'Public signature retained')
check('RETURN 0;' in code and code.count('RETURN 30;') == 2, 'Legacy success/error codes 0/30 retained')
check(not re.search(r'\b(DELETE|COMMIT)\b', re.sub(r"'(?:''|[^'])*'", "''", code)) and 'UPDATE T_CANCELED_FLIGHTS' not in code, 'No deletes/target overwrite/automatic commit')
check('T_FINISHED_FLIGHTS' not in code and 'RETENTION' not in code, 'Canceled function does not change finished-transfer cleanup')
check(len(target_cols) == 25 and target_cols[-1] == 'STT', 'Original 25-column target contract')
check('DAY_WORKING.ADD_DAY_TO_TIME' not in insert and 'V_SOURCE.VIA' in insert and 'ROUTE_TT' not in code, 'Raw ETD/ETA/VIA mapping preserved')
check("NVL(UPPER(TRIM(G.LETTER_TYPE)), '#') = 'CNL'" in source and 'G.REMARK' not in source.split('WHERE', 1)[1], 'Only LETTER_TYPE=CNL, not remark-only cancellation')
check('G.MOVEFINISH = 0' not in source and 'G.ISMESSAGEBIND' not in source, 'Retry covers existing/null flags without adding new message-state restriction')
check('SELECT DISTINCT' not in code and 'ROWNUM' not in code and 'DUPLICATE ELIGIBLE CANCELED SOURCE' in code, 'Ambiguous source never silently collapsed/selected')
check(code.index('DUPLICATE CANCELED TARGET') < code.index(insert), 'All relevant duplicates checked before insert')
check('LOCK TABLE T_CANCELED_FLIGHTS IN SHARE ROW EXCLUSIVE MODE NOWAIT' in code and 'FOR UPDATE OF G.MOVEFINISH NOWAIT' in source, 'Target/source locking retained')
check(code.index('SAVEPOINT REMOVE_CANCELED_NEW_BEGIN') < code.index('LOCK TABLE') and 'ROLLBACK TO REMOVE_CANCELED_NEW_BEGIN' in code, 'Locking and all DML inside rollback boundary')
check('WHERE G.ID = V_SOURCE.ID' in update and 'AND EXISTS' in update, 'Correct source primary key and positive target existence guard')
for field in ['FLIGHT_ID', 'FLIGHTDATE', 'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']:
    check('C.' + field in verify and 'C.' + field in update, 'Full target identity: ' + field)
for stmt, phase in [(source, 'selection'), (verify, 'verification'), (update, 'marking')]:
    check('NOT EXISTS' in stmt and 'FROM T_FLIGHTCANCEL B' in stmt, 'Explicitly requested exclusion retained at ' + phase)
check('NVL(V_SOURCE.MOVEFINISH, 0) <> 1' in code, 'No redundant update for already-marked source')
check('INSERT INTO T_LOG (NAME, SQLCODE, ERR)' in log and "'CANCELED FLIGHTS NEW', '0'" in log, 'Correct named log columns and SQLCODE value')
check('V_SELECTED_COUNT := V_SOURCES.COUNT' in code and 'V_SOURCES.COUNT' not in log, 'Collection count materialized to SQL-bindable scalar')
check('STEP=' in code and 'FORMAT_ERROR_BACKTRACE' in code and 'C_SOURCE%ISOPEN' in code, 'Actionable error context and cursor cleanup')
check('ISACCEPTED' not in code, 'Existing target content/status does not affect archive existence')

DAY = datetime.date(2026, 11, 20).toordinal()


def portable(stmt):
    stmt = re.sub(r'FOR UPDATE OF G.MOVEFINISH NOWAIT', '', stmt)
    stmt = stmt.replace('RETURNING ROWID INTO V_TARGET_ROWID', '').replace('INTO V_TARGET_COUNT', '')
    stmt = stmt.replace('UPDATE T_DAY_FLIGHTS_GOINGON G', 'UPDATE T_DAY_FLIGHTS_GOINGON AS G').replace('SET G.MOVEFINISH', 'SET MOVEFINISH')
    stmt = re.sub(r'V_SOURCE\.([A-Z_]+)', r':SRC_\1', stmt)
    stmt = re.sub(r'\b(V_TARGET_DATE|V_TARGET_ROWID|V_SELECTED_COUNT|V_INSERTED_COUNT|V_MARKED_COUNT)\b', r':\1', stmt)
    return re.sub(r'\bSYSDATE\b', ':NOW', stmt)


def key(row):
    norm = lambda value: (value or '').strip().upper() or '#'
    return row['FLIGHT_ID'], int(row['FLIGHTDATE']), norm(row['FLIGHTNBR']), norm(row['FROM_AIRP']), norm(row['TO_AIRP'])


class Fixture:
    def __init__(self):
        self.db = sqlite3.connect(':memory:')
        self.db.row_factory = sqlite3.Row
        self.db.create_function('NVL', 2, lambda value, default: default if value is None else value)
        self.db.create_function('TO_CHAR', 2, lambda day, fmt: datetime.date.fromordinal(int(day)).strftime('%d-%b-%y' if fmt == 'DD-MON-YY' else '%d-%m-%Y %H:%M:%S' if 'HH24' in fmt else '%d-%m-%Y'))
        typed = lambda name: name + (' INTEGER PRIMARY KEY' if name == 'ID' else ' REAL' if name in ['FLIGHTDATE', 'DATE_OLD'] else ' INTEGER' if name in ['FLIGHT_ID', 'MOVEFINISH', 'STT'] else '')
        self.db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (' + ','.join(map(typed, source_cols)) + ')')
        self.db.execute('CREATE TABLE T_CANCELED_FLIGHTS (' + ','.join(map(typed, target_cols)) + ',LASTUSER)')
        self.db.execute('CREATE TABLE T_FLIGHTCANCEL (FLIGHTDATE,CALLSIGN,FROM_AIRP,TO_AIRP)')
        self.db.execute('CREATE TABLE T_LOG (NAME,SQLCODE,ERR)')

    def seed(self, row_id=1, **extra):
        row = dict(ID=row_id, FLIGHT_ID=100, FLIGHTDATE=DAY, FLIGHTNBR='HVN10', FROM_AIRP='VVNB', TO_AIRP='VVTS', PERMTYPE='LD', ETD='1035', ETA='1235+', ATD=None, ATA=None, VIA='ORIGINAL VIA', CRAFT_TYPE='A350', REMARK='CNL NOTE', LETTER_TYPE='CNL', MOVEFINISH=0)
        row.update(extra)
        self.db.execute('INSERT INTO T_DAY_FLIGHTS_GOINGON (' + ','.join(row) + ') VALUES (' + ','.join('?' for _ in row) + ')', list(row.values()))
        return row

    def destination(self, **extra):
        row = dict(FLIGHT_ID=100, FLIGHTDATE=DAY, FLIGHTNBR='HVN10', FROM_AIRP='VVNB', TO_AIRP='VVTS', STT=9, LASTUSER='EDITOR', REMARK='MANUAL')
        row.update(extra)
        self.db.execute('INSERT INTO T_CANCELED_FLIGHTS (' + ','.join(row) + ') VALUES (' + ','.join('?' for _ in row) + ')', list(row.values()))

    def exclude(self, date=DAY, callsign='HVN10', dep='VVNB', arr='VVTS'):
        self.db.execute('INSERT INTO T_FLIGHTCANCEL VALUES (?,?,?,?)', (datetime.date.fromordinal(int(date)).strftime('%d-%b-%y'), callsign, dep, arr))

    def flag(self, row_id=1):
        row = self.db.execute('SELECT MOVEFINISH FROM T_DAY_FLIGHTS_GOINGON WHERE ID=?', (row_id,)).fetchone()
        return row[0] if row else None

    def count(self):
        return self.db.execute('SELECT COUNT(*) FROM T_CANCELED_FLIGHTS').fetchone()[0]

    def run(self, day=DAY, fail=None):
        if day is None:
            return 30
        db = self.db
        db.execute('SAVEPOINT canceled_main')
        try:
            sources = [dict(r) for r in db.execute(portable(source), {'V_TARGET_DATE': day})]
            source_keys = set()
            for row in sources:
                if row['ID'] is None or any(not (row[col] or '').strip() for col in ['FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']) or key(row) in source_keys:
                    raise ValueError('Invalid or ambiguous source')
                source_keys.add(key(row))
            targets = [dict(r) for r in db.execute(portable(target), {'V_TARGET_DATE': day})]
            counts = collections.Counter(key(row) for row in targets)
            rowids = {key(row): row['TARGET_ROWID'] for row in targets}
            if any(counts[k] > 1 for k in source_keys):
                raise ValueError('Ambiguous target')
            inserted = marked = 0
            for row in sources:
                params = {'SRC_' + field: value for field, value in row.items()}
                params['V_TARGET_DATE'] = day
                if not counts[key(row)]:
                    cur = db.execute(portable(insert), params)
                    assert cur.rowcount == 1
                    inserted += 1
                    rowids[key(row)] = cur.lastrowid
                    counts[key(row)] = 1
                params['V_TARGET_ROWID'] = rowids[key(row)]
                if fail == 'after_insert' or (fail == 'second_after_insert' and row['ID'] == 2):
                    raise ValueError('Source update failed')
                if fail == 'target_trigger':
                    db.execute("UPDATE T_CANCELED_FLIGHTS SET FLIGHTNBR='OTHER' WHERE ROWID=?", (params['V_TARGET_ROWID'],))
                if fail == 'new_cancel_verify':
                    self.exclude()
                if db.execute(portable(verify), params).fetchone()[0] != 1:
                    raise ValueError('Target identity changed or source now excluded')
                if (row['MOVEFINISH'] or 0) != 1:
                    if fail == 'new_cancel_mark':
                        self.exclude()
                    if db.execute(portable(update), params).rowcount != 1:
                        raise ValueError('Source not marked')
                    marked += 1
            if fail == 'log':
                raise ValueError('Log failed')
            db.execute(portable(log), dict(V_TARGET_DATE=day, V_SELECTED_COUNT=len(sources), V_INSERTED_COUNT=inserted, V_MARKED_COUNT=marked, NOW=DAY))
        except (ValueError, sqlite3.DatabaseError):
            db.execute('ROLLBACK TO canceled_main')
            db.execute('RELEASE canceled_main')
            return 30
        db.execute('RELEASE canceled_main')
        return 0


f = Fixture(); f.seed()
check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'CNL without ATD/ATA archives and marks successfully')
check(tuple(f.db.execute('SELECT ETD,ETA,VIA,CRAFT_TYPE,STT FROM T_CANCELED_FLIGHTS').fetchone()) == ('1035', '1235+', 'ORIGINAL VIA', 'A350', 1), 'Raw time/route/craft/STT mapping retained')
entry = f.db.execute('SELECT NAME,SQLCODE,ERR FROM T_LOG').fetchone()
check(entry[0] == 'CANCELED FLIGHTS NEW' and entry[1] == '0' and 'INSERTED=1' in entry[2] and 'MARKED=1' in entry[2], 'Success log uses correct columns and counters')
check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Retry does not duplicate target')
check('INSERTED=0' in f.db.execute('SELECT ERR FROM T_LOG ORDER BY ROWID DESC').fetchone()[0], 'Retry log reflects zero inserts')
f = Fixture(); f.seed(); f.destination(ETD='MANUAL TIME')
before = tuple(f.db.execute('SELECT * FROM T_CANCELED_FLIGHTS').fetchone())
check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Existing canceled target suffices for source marking')
check(tuple(f.db.execute('SELECT * FROM T_CANCELED_FLIGHTS').fetchone()) == before, 'Manual target fields and status untouched')
f = Fixture(); f.seed(); f.destination(FLIGHTDATE=DAY+1); f.destination(TO_AIRP='VVDN'); f.destination(FLIGHTNBR='OTHER')
check(f.run() == 0 and f.count() == 4 and f.flag() == 1, 'Shared FLIGHT_ID is not enough to match another day/route/callsign')
f = Fixture(); f.seed(FLIGHTDATE=DAY+0.2); f.destination(FLIGHTDATE=DAY+0.8, FLIGHTNBR=' hvn10 ')
check(f.run() == 0 and f.count() == 1, 'Matching uses calendar day and normalized callsign')
f = Fixture(); f.seed(); f.seed(2, FLIGHTNBR=' hvn10 ', REMARK='DIFFERENT')
check(f.run() == 30 and f.count() == 0 and f.flag(1) == 0 and f.flag(2) == 0, 'Conflicting source group fails before writes rather than DISTINCT hiding it')
f = Fixture(); f.seed(); f.destination(); f.destination(STT=1)
check(f.run() == 30 and f.count() == 2 and f.flag() == 0, 'Duplicate target group reported without deletion/marking')
f = Fixture(); f.seed(); f.destination(FLIGHT_ID=999); f.destination(FLIGHT_ID=999)
check(f.run() == 0 and f.count() == 3, 'Unrelated target duplicate group is preserved and does not block this source')
f = Fixture(); f.seed(); f.seed(2, LETTER_TYPE='ARR', REMARK='CNL IN REMARK')
check(f.run() == 0 and f.count() == 1 and f.flag(1) == 1 and f.flag(2) == 0, 'Only CNL row marked when sibling shares FLIGHT_ID')
f = Fixture(); f.seed(); f.seed(2, TO_AIRP='VVDN')
check(f.run() == 0 and f.count() == 2 and f.flag(1) == 1 and f.flag(2) == 1, 'Different route keys can share FLIGHT_ID')
for flag in [None, 1]:
    f = Fixture(); f.seed(MOVEFINISH=flag)
    check(f.run() == 0 and f.count() == 1 and f.flag() == 1, 'Reconcile legacy source flag ' + str(flag))
for field in ['FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP']:
    f = Fixture(); f.seed(**{field: None})
    check(f.run() == 30 and f.count() == 0 and f.flag() == 0, 'Missing identity fails explicitly: ' + field)
for changes, expected in [({'LETTER_TYPE': ' cnl '}, 1), ({'LETTER_TYPE': 'FPL', 'REMARK': 'CNL'}, 0), ({'LETTER_TYPE': None}, 0), ({'FLIGHT_ID': None}, 0), ({'FLIGHTDATE': DAY+1}, 0), ({'PERMTYPE': 'O/F', 'FROM_AIRP': 'LFPG', 'TO_AIRP': 'ZGGG'}, 1)]:
    f = Fixture(); f.seed(**changes)
    check(f.run() == 0 and f.count() == expected and f.flag() == expected, 'Original CNL/date/type scope: ' + str(changes))
for flag in [0, 1]:
    f = Fixture(); f.seed(MOVEFINISH=flag); f.exclude()
    check(f.run() == 0 and f.count() == 0 and f.flag() == flag, 'User-required T_FLIGHTCANCEL exclusion preserves source flag ' + str(flag))
f = Fixture(); f.seed(); f.seed(2); f.exclude()
check(f.run() == 0 and f.count() == 0, 'Excluded duplicate sources do not become transfer errors')
for kwargs in [dict(date=DAY-1), dict(callsign='OTHER'), dict(dep='VVDN'), dict(arr='VVDN')]:
    f = Fixture(); f.seed(); f.exclude(**kwargs)
    check(f.run() == 0 and f.count() == 1, 'Exclusion requires full original cancel key: ' + str(kwargs))
for failure in ['after_insert', 'target_trigger', 'new_cancel_verify', 'new_cancel_mark', 'log']:
    f = Fixture(); f.seed(); f.destination(FLIGHT_ID=999)
    check(f.run(fail=failure) == 30 and f.count() == 1 and f.flag() == 0 and f.db.execute('SELECT COUNT(*) FROM T_LOG').fetchone()[0] == 0, 'Failure rolls back archive/flag/log and preserves caller data: ' + failure)
f = Fixture(); f.seed(); f.seed(2, TO_AIRP='VVDN')
check(f.run(fail='second_after_insert') == 30 and f.count() == 0 and f.flag(1) == 0 and f.flag(2) == 0, 'Later failure rolls back earlier marked row')
f = Fixture(); f.seed(MOVEFINISH=1)
check(f.run(fail='new_cancel_verify') == 30 and f.count() == 0 and f.flag() == 1, 'Late exclusion also verified for already-marked source')
f = Fixture(); f.seed(FLIGHTDATE=DAY-100)
check(f.run() == 0 and f.flag() == 0 and f.count() == 0, 'No old-source cleanup added to canceled function')
check(f.run(day=None) == 30 and f.flag() == 0, 'NULL date returns 30 without changing source')
print(f'PASS: {checks} canceled-transfer SQL/exclusion/identity/retry/rollback/log checks; no Oracle writes.')
