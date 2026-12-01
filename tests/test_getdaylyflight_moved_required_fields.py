"""Test all 12 exact moved CASEs from the user's procedure. No live flight DML."""
import hashlib
import itertools
import pathlib
import re
import sqlite3
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
FILE = ROOT/'Database/Oracle/20261129_FLIGHT_DAYFLIGHT_GetDaylyFlight_GetAll_moved_require_fields.sql'
text = FILE.read_text(encoding='utf-8-sig')
body = text[text.index('PROCEDURE GetDaylyFlight_GetAll('):].rstrip()+'\n'
pattern = r'CASE\s+WHEN a\.FLIGHT_ID IS NOT NULL[\s\S]*?THEN 1\s+ELSE 0\s+END'
cases = re.findall(pattern, body)
guard = r'OR \(\n[ \t]+a\.CRAFT_TYPE IS NOT NULL\n[ \t]+AND a\.REGISTRATION IS NOT NULL\n[ \t]+AND \( '
restored, count = re.subn(guard, 'OR ', body)
restored, closing_count = re.subn(r'\n[ \t]+\)\n[ \t]+\)\n[ \t]+\)(?=\s+THEN 1)', ' )', restored)
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


check(len(cases)==12 and count==12 and closing_count==12, 'Exactly 12 completion groups updated; CNL stays independent')
check(hashlib.sha256(restored.encode('utf-8')).hexdigest()=='b98070984c871624710a2471b1d8a2d9ff5ad971ea7fe7909bae255865a822ad', 'Removing only completion guards/wrappers recovers exact supplied procedure (normalized EOF/LF)')
check(len(set(re.sub(r'\s+', ' ', c).strip() for c in cases))==1, 'All COUNT/cursor QN/QT/default branches use identical moved expression')
check(body.count('a.CRAFT_TYPE IS NOT NULL')==12 and body.count('a.REGISTRATION IS NOT NULL')==12, 'Only CASE guards added, no global WHERE row exclusion')
check(not re.search(r'\b(INSERT|UPDATE|DELETE|COMMIT|ROLLBACK)\b', re.sub(r'--[^\n]*', '', body), re.I), 'Procedure remains read-only and does not change MOVEFINISH')
for i, case in enumerate(cases, 1):
    check(bool(re.search(guard, case)) and case.index("LIKE '%CNL%'") < case.index('a.CRAFT_TYPE IS NOT NULL'), 'Both requirements belong only to completion, after the independent CNL branch: CASE '+str(i))

FIELDS = ['SAMPLE_ID','FLIGHT_ID','CRAFT_TYPE','REGISTRATION','LETTER_TYPE','REMARK','FROM_AIRP','TO_AIRP','PERMTYPE','ATD','ATA']
db = sqlite3.connect(':memory:')
db.create_function('NVL', 2, lambda v, fallback: fallback if v is None else v)
db.create_function('TRIM', 1, lambda v: (v.strip(' ') or None) if v is not None else None)
db.execute('CREATE TABLE samples ('+','.join(FIELDS)+')')


def norm(value):
    return (value or '').strip(' ').upper()


def legacy_moved(row):
    f = norm(row['FROM_AIRP']); t = norm(row['TO_AIRP'])
    return int(bool(row['FLIGHT_ID'] is not None and (
        norm(row['LETTER_TYPE'])=='CNL' or 'CNL' in (row['REMARK'] or '').upper()
        or (f.startswith('VV') and t.startswith('VV') and norm(row['ATD']) and norm(row['ATA']))
        or (norm(row['PERMTYPE'])=='LD' and f.startswith('VV') and t and not t.startswith('VV') and norm(row['ATD']))
        or (norm(row['PERMTYPE'])=='LD' and f and not f.startswith('VV') and t.startswith('VV') and norm(row['ATA']))
    )))


def canceled(row):
    return norm(row['LETTER_TYPE'])=='CNL' or 'CNL' in (row['REMARK'] or '').upper()


def required_moved(row):
    return int(bool(legacy_moved(row) and (canceled(row) or (
        row['CRAFT_TYPE'] not in (None,'') and row['REGISTRATION'] not in (None,'')
    ))))


profiles = [
    dict(FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD='270100',ATA='270300'),
    dict(FROM_AIRP='VVNB',TO_AIRP='VHHH',PERMTYPE='LD',ATD='270100',ATA=None),
    dict(FROM_AIRP='VHHH',TO_AIRP='VVNB',PERMTYPE='LD',ATD=None,ATA='270300'),
    dict(FROM_AIRP='VHHH',TO_AIRP='WMKK',PERMTYPE='O/F',ATD='270100',ATA='270300'),
    dict(FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD=None,ATA='270300'),
    dict(FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD='270100',ATA=None),
    dict(FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD='   ',ATA='270300'),
    dict(FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD='------',ATA='------'),
    dict(FROM_AIRP='VVNB',TO_AIRP='VHHH',PERMTYPE='O/F',ATD='270100',ATA=None),
    dict(FROM_AIRP=None,TO_AIRP='VVNB',PERMTYPE='LD',ATD=None,ATA='270300'),
    dict(FROM_AIRP='VVNB',TO_AIRP=None,PERMTYPE='LD',ATD='270100',ATA=None),
]
statuses = [('ARR',None),('CNL',None),(' cnl ',None),('FPL','OLD CNL NOTE')]
rows = []
for profile, status, craft, reg, flight_id in itertools.product(profiles,statuses,['A350',None,'','   '],['VN123',None,'','   '],[100,None]):
    row = dict(profile, SAMPLE_ID=len(rows)+1,FLIGHT_ID=flight_id,CRAFT_TYPE=craft,
               REGISTRATION=reg,LETTER_TYPE=status[0],REMARK=status[1])
    # Model Oracle's empty VARCHAR2=NULL, not SQLite's separate empty string.
    row = {k:None if v=='' else v for k,v in row.items()}
    rows.append(row)
db.executemany('INSERT INTO samples VALUES ('+','.join('?' for _ in FIELDS)+')', [[row[f] for f in FIELDS] for row in rows])
expected = [required_moved(row) for row in rows]
for i, case in enumerate(cases, 1):
    actual = [r[0] for r in db.execute('SELECT '+case+' FROM samples a ORDER BY a.SAMPLE_ID')]
    check(actual==expected, 'Exact CASE '+str(i)+' matches legacy conditions plus guards on '+str(len(rows))+' NULL/empty/spaces/CNL/route/time fixtures')
    moved = db.execute('SELECT COUNT(*) FROM samples a WHERE 1 = '+case).fetchone()[0]
    not_moved = db.execute('SELECT COUNT(*) FROM samples a WHERE 0 = '+case).fetchone()[0]
    check(moved==sum(expected) and moved+not_moved==len(rows), 'Moved/Not moved remain complementary without dropping missing-field rows: CASE '+str(i))

# CNL and legacy REMARK cancellation must retain exactly the original classification.
check(all(e==legacy_moved(r) for r,e in zip(rows,expected) if canceled(r)), 'CNL/REMARK CNL classification unchanged for every NULL/empty/ID fixture')
check(any(norm(r['LETTER_TYPE'])=='CNL' and r['CRAFT_TYPE'] is None and r['REGISTRATION'] is None and e for r,e in zip(rows,expected)), 'CNL remains moved with both fields missing and a valid FLIGHT_ID')
check(all(not e for r,e in zip(rows,expected) if not canceled(r) and (r['CRAFT_TYPE'] is None or r['REGISTRATION'] is None)), 'Non-CNL completion requires both fields')
check(any(r['CRAFT_TYPE']=='   ' and r['REGISTRATION']=='   ' and e for r,e in zip(rows,expected)), 'Literal IS NOT NULL, not unrequested TRIM validation')

if '--oracle' in sys.argv:
    sys.path.insert(0, str(ROOT/'tools'))
    from db_config import get_connection_info
    import oracledb
    user,password,dsn = get_connection_info()
    params = oracledb.ConnectParams(); params.parse_connect_string(dsn)
    params.set(tcp_connect_timeout=4,retry_count=0)
    # Typed, generated samples only: never select real flight data or call the procedure.
    native_rows = [
        dict(FLIGHT_ID=100,CRAFT_TYPE='A350',REGISTRATION='VN123',LETTER_TYPE='ARR',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD='270100',ATA='270300'),
        dict(FLIGHT_ID=100,CRAFT_TYPE=None,REGISTRATION='VN123',LETTER_TYPE='ARR',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD='270100',ATA='270300'),
        dict(FLIGHT_ID=100,CRAFT_TYPE='A350',REGISTRATION=None,LETTER_TYPE='ARR',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD='270100',ATA='270300'),
        dict(FLIGHT_ID=100,CRAFT_TYPE=None,REGISTRATION=None,LETTER_TYPE='CNL',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD=None,ATA=None),
        dict(FLIGHT_ID=100,CRAFT_TYPE='A350',REGISTRATION='VN123',LETTER_TYPE='CNL',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD=None,ATA=None),
        dict(FLIGHT_ID=100,CRAFT_TYPE='A350',REGISTRATION='VN123',LETTER_TYPE='DEP',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VHHH',PERMTYPE='LD',ATD='270100',ATA=None),
        dict(FLIGHT_ID=100,CRAFT_TYPE='A350',REGISTRATION='VN123',LETTER_TYPE='ARR',REMARK=None,FROM_AIRP='VHHH',TO_AIRP='VVNB',PERMTYPE='LD',ATD=None,ATA='270300'),
        dict(FLIGHT_ID=100,CRAFT_TYPE='A350',REGISTRATION='VN123',LETTER_TYPE='FPL',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD=None,ATA=None),
        dict(FLIGHT_ID=100,CRAFT_TYPE='   ',REGISTRATION='   ',LETTER_TYPE='ARR',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD='270100',ATA='270300'),
        dict(FLIGHT_ID=100,CRAFT_TYPE='',REGISTRATION='VN123',LETTER_TYPE='CNL',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD=None,ATA=None),
        dict(FLIGHT_ID=100,CRAFT_TYPE='A350',REGISTRATION='',LETTER_TYPE='CNL',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD=None,ATA=None),
        dict(FLIGHT_ID=None,CRAFT_TYPE='A350',REGISTRATION='VN123',LETTER_TYPE='CNL',REMARK=None,FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD=None,ATA=None),
        dict(FLIGHT_ID=100,CRAFT_TYPE=None,REGISTRATION=None,LETTER_TYPE='FPL',REMARK='OLD CNL NOTE',FROM_AIRP='VVNB',TO_AIRP='VVTS',PERMTYPE='LD',ATD=None,ATA=None),
    ]
    selects=[]; binds={}
    for i,row in enumerate(native_rows,1):
        expressions=[str(i)+' SAMPLE_ID']
        for field,value in row.items():
            name=field+str(i); binds[name]=value
            expressions.append('CAST(:'+name+' AS '+('NUMBER' if field=='FLIGHT_ID' else 'VARCHAR2(100)')+') '+field)
        selects.append('SELECT '+','.join(expressions)+' FROM DUAL')
    cte='WITH samples AS ('+' UNION ALL '.join(selects)+') '
    native_expected=[required_moved(r) for r in native_rows]
    with oracledb.connect(user=user,password=password,params=params) as connection:
        connection.call_timeout=12000
        cursor=connection.cursor()
        for i,case in enumerate(cases,1):
            cursor.execute(cte+'SELECT '+case+' AS moved FROM samples a ORDER BY a.SAMPLE_ID', binds)
            check([r[0] for r in cursor.fetchall()]==native_expected, 'Native Oracle exact CASE '+str(i)+' passes'+str(len(native_rows))+' typed DUAL fixtures')
        connection.rollback()

print(f'PASS: {checks} checks; all12 CASEs, {len(rows)} fixtures per CASE, optional native DUAL only; no live flight DML or deployment.')
