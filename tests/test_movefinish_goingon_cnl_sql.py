"""Offline mapping and DML checks; does not compile or execute Oracle PL/SQL."""
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261121_A_TEST_SEARCH_MOVEFINISH_GOINGON_body.sql').read_text(encoding='utf-8')
code = re.sub(r'--[^\n]*', '', sql).upper()
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


def statement(table):
    return re.search(r'INSERT INTO ' + table + r'\b.*?;', code, re.S)[0]


def columns(stmt):
    return re.search(r'INSERT INTO \w+\s*\((.*?)\)\s*SELECT', stmt, re.S)[1].replace('\n', '').replace(' ', '').split(',')


cancel = statement('T_CANCELED_FLIGHTS')
finished = statement('T_FINISHED_FLIGHTS')
cnl_branch, other_branch = code.split("IF V_LETTER_TYPE = 'CNL' THEN", 1)[1].split('\n    ELSE\n', 1)
check(cancel in cnl_branch and finished not in cnl_branch, 'CNL exclusively targets canceled table')
check(finished in other_branch and cancel not in other_branch, 'Other statuses retain finished branch')
check('UPPER(TRIM(G.LETTER_TYPE))' in code, 'Case/whitespace normalized')
check(not re.search(r"REMARK\b[^;]*LIKE\s*'%CNL%'", code), 'No additional remark-based cancellation heuristic')
check(code.index('FOR UPDATE') < code.index("IF V_LETTER_TYPE = 'CNL' THEN"), 'Source locked before choosing target')
check('FOR R IN' in code and 'INTO V_LETTER_TYPE' not in code, 'No exact-fetch assumption on non-unique FLIGHT_ID')
check('ORDER BY G.ID' in code, 'Deterministic source lock order')
check('V_SOURCE_COUNT = 0' in code, 'Missing source cannot report success')
check('V_CNL_COUNT > 0 AND V_CNL_COUNT < V_SOURCE_COUNT' in code, 'Mixed cancellation states rejected')
check(code.index('IF V_VARIANTS <> 1 THEN') < code.index("IF V_LETTER_TYPE = 'CNL' THEN"), 'Different source data rejected before either target branch')
check(code.count('IF SQL%ROWCOUNT <> 1 THEN') == 2, 'Both inserts must produce exactly one target')
check('ROWNUM' not in code and not re.search(r'\bMAX\s*\(', code), 'No arbitrary row selected to suppress ORA-01422')
check('SELECT DISTINCT' in cancel and 'SELECT DISTINCT' in finished, 'Identical source copies collapse in both target inserts')
check(code.count('IF PCOUNT = 0 THEN') == 2, 'Both target tables guard repeated calls')
check(code.count('COMMIT;') == 1, 'One commit, only after target insert and source update')
check(code.index('SAVEPOINT MOVEFINISH_GOINGON_BEGIN;') < code.index('FOR R IN'), 'Savepoint precedes source lock')
check('ROLLBACK TO MOVEFINISH_GOINGON_BEGIN;' in code, 'Failure restores changes from this operation')
check('P_OUT := 0' not in code and 'P_OUT := 1;' in code, 'API receives 1 or -1, not misleading zero success')
check('P_ID IS NULL OR P_ID <= 0' in code, 'Invalid identifiers rejected')
check(code.index('UPDATE T_DAY_FLIGHTS_GOINGON') > code.index(finished), 'Move flag only after successful target branch')
check(re.search(r'SET MOVEFINISH = 1,\s*LASTUSER = P_USER', code), 'History actor retained')
check(code.index('COMMIT;') < code.index('P_OUT := 1;'), 'Success is set only after commit')
check(not re.search(r'\bDELETE\b|CREATE TABLE|ALTER TABLE', code), 'No historical cleanup or schema mutation')
check('CREATE OR REPLACE PACKAGE' not in code, 'Body fragment cannot overwrite rest of package')

# Check the canceled mapping against the existing batch-cancellation flow.
batch = (ROOT / 'Database/Oracle/20260818_DAY_WORKING_REMOVE_FINISHED_optimize.sql').read_text(encoding='utf-8').upper()
batch_insert = re.search(r'INSERT INTO T_CANCELED_FLIGHTS\b.*?;', batch, re.S)[0]
check(columns(cancel) == columns(batch_insert) and len(columns(cancel)) == 25, 'Existing canceled-table column contract')
check(len(columns(finished)) == 27, 'Original finished-table column contract')
for expression in ['ADD_DAY_TO_TIME(G.FLIGHTDATE, G.ETD)', 'ADD_DAY_TO_TIME(G.FLIGHTDATE, G.ETA)',
                   'ROUTE_NAME(G.FROM_AIRP, G.TO_AIRP)', 'G.ROUTE_TT', 'C.MA, G.ISMESSAGEBIND']:
    check(expression in finished, 'Original finished mapping retained: ' + expression)

# Run each exact INSERT/SELECT with portable stand-ins for Oracle helper functions.
# This validates column counts, raw canceled times/routes and the old finished mapping.
db = sqlite3.connect(':memory:')
source_cols = list(dict.fromkeys(columns(finished) + columns(cancel) + ['ID', 'ROUTE_TT', 'LETTER_TYPE', 'MOVEFINISH', 'LASTUSER']))
db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON (' + ','.join(c + ' TEXT' for c in source_cols) + ')')
for table, stmt in [('T_CANCELED_FLIGHTS', cancel), ('T_FINISHED_FLIGHTS', finished)]:
    db.execute('CREATE TABLE ' + table + ' (' + ','.join(c + ' TEXT' + (' PRIMARY KEY' if c == 'FLIGHT_ID' else '') for c in columns(stmt)) + ')')
db.execute('CREATE TABLE M_CRAFT_TYPE (CRAFT_ID TEXT, MA TEXT)')
db.execute("INSERT INTO M_CRAFT_TYPE VALUES ('350','A350')")
db.create_function('ADD_DAY_TO_TIME', 2, lambda day, value: 'DD' + value if value else None)
db.create_function('ROUTE_NAME', 2, lambda dep, arr: dep + '-' + arr)
fixture = {'ID': '1001', 'FLIGHT_ID': '501', 'FLIGHT_PK': '999', 'PERM_ID': '123', 'FLIGHTDATE': '2026-11-21',
           'ETD': '0130', 'ETA': '0245', 'FROM_AIRP': 'VVNB', 'TO_AIRP': 'VVTS', 'CRAFT_ID': '350',
           'VIA': 'ORIGINAL VIA', 'ROUTE_TT': 'Q1', 'CRAFT_TYPE': 'A321', 'ISMESSAGEBIND': '1', 'LETTER_TYPE': 'CNL'}
seed_sql = 'INSERT INTO T_DAY_FLIGHTS_GOINGON (' + ','.join(fixture) + ') VALUES (' + ','.join('?' for _ in fixture) + ')'
variant_sql = re.search(r'SELECT COUNT\(\*\)\s+INTO V_VARIANTS\b.*?;', code, re.S)[0]
variant_sql = variant_sql.replace('INTO V_VARIANTS', '').replace('= P_ID', '= :P_ID')


def variants():
    return db.execute(variant_sql, {'P_ID': '501'}).fetchone()[0]


for copies in [1, 2, 5]:
    db.execute('DELETE FROM T_DAY_FLIGHTS_GOINGON')
    for index in range(copies):
        row = dict(fixture, ID=str(1001 + index))
        db.execute(seed_sql, list(row.values()))
    db.commit()
    check(variants() == 1, f'{copies} identical rows have one distinct flight payload')
    for table, stmt in [('T_CANCELED_FLIGHTS', cancel), ('T_FINISHED_FLIGHTS', finished)]:
        portable = stmt.replace('ATFM.DAY_WORKING.', '').replace('= P_ID', '= :P_ID')
        db.execute('SAVEPOINT check_insert')
        db.execute(portable, {'P_ID': '501'})
        check(db.execute('SELECT COUNT(*) FROM ' + table).fetchone()[0] == 1, f'{copies} source copies produce one target: ' + table)
        if table == 'T_CANCELED_FLIGHTS':
            check(db.execute('SELECT ETD,ETA,VIA,STT FROM ' + table).fetchone() == ('0130', '0245', 'ORIGINAL VIA', '1'), 'Canceled raw time/route mapping and STT=1')
        else:
            check(db.execute('SELECT ETD,ETA,VIA,FPL_VIA,REAL_CRAFT_TYPE FROM ' + table).fetchone() == ('DD0130', 'DD0245', 'VVNB-VVTS', 'Q1', 'A350'), 'Finished conversions and route/craft mappings')
        db.execute("UPDATE T_DAY_FLIGHTS_GOINGON SET MOVEFINISH='1',LASTUSER='tester' WHERE FLIGHT_ID='501'")
        check(db.execute("SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON WHERE MOVEFINISH='1' AND LASTUSER='tester'").fetchone()[0] == copies, 'All identical copies marked together')
        db.execute('ROLLBACK TO check_insert')
        db.execute('RELEASE check_insert')
        check(db.execute('SELECT COUNT(*) FROM ' + table).fetchone()[0] == 0, 'Insert rolled back without partial target data')

# Differing date, time, route or source binding must not be hidden with DISTINCT.
db.execute('DELETE FROM T_DAY_FLIGHTS_GOINGON')
db.execute(seed_sql, list(fixture.values()))
db.commit()
for field, value in [('FLIGHTDATE', '2026-11-22'), ('ETD', '0230'), ('ROUTE_TT', 'Q2'), ('FLIGHT_PK', '1000')]:
    db.execute('SAVEPOINT variant_case')
    db.execute(seed_sql, list(dict(fixture, ID='2001', **{field: value}).values()))
    check(variants() == 2, 'Different flight data rejected: ' + field)
    db.execute('ROLLBACK TO variant_case')
    db.execute('RELEASE variant_case')
db.execute(seed_sql, list(dict(fixture, ID='2001', LETTER_TYPE='FPL').values()))
counts = db.execute("SELECT COUNT(*),SUM(CASE WHEN UPPER(TRIM(LETTER_TYPE))='CNL' THEN 1 ELSE 0 END) FROM T_DAY_FLIGHTS_GOINGON WHERE FLIGHT_ID='501'").fetchone()
check(0 < counts[1] < counts[0], 'Mixed CNL/FPL copies caught before grouping')
db.execute('DELETE FROM T_DAY_FLIGHTS_GOINGON')
check(variants() == 0, 'No source variants for missing flight')
db.close()
print(f'PASS: {checks} MOVEFINISH_GOINGON branch/mapping/transaction checks; no Oracle connection or writes.')
