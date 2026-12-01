"""SQLite behavioral fixture + source contracts; never connects to Oracle."""
from pathlib import Path
import hashlib
import re
import sqlite3

root = Path(__file__).resolve().parents[1]
body = (root / 'Database/Oracle/20261201_FINISHED_SELECTION_PKG_body.sql').read_text(encoding='utf-8')
spec = (root / 'Database/Oracle/20261201_FINISHED_SELECTION_PKG_spec.sql').read_text(encoding='utf-8')
getter = (root / 'Database/Oracle/20261201_FINISHED_STATUS_PKG_pending_snapshot_body.sql').read_text(encoding='utf-8')
old_getter = (root / 'Database/Oracle/20261127_FINISHED_STATUS_PKG_GET_FINISHED_FLIGHTS_body.sql').read_text(encoding='utf-8')
checks = 0


def check(value, message):
    global checks
    assert value, message
    checks += 1


check('PROCEDURE AcceptSelectedByRowid' in body and 'PROCEDURE AcceptSelectedByRowid' in spec, 'spec/body procedure present')
check('FOR UPDATE NOWAIT' in body and 'WHEN E_LOCKED' in body and 'P_OUT := -4' in body, 'busy row returns promptly')
check('DELETE FROM' not in body and 'INSERT INTO T_FINISHED_FLIGHTS' not in body, 'no data deletion/insertion')
check('L_VERSION<>UPPER(P_ROW_VERSION)' in body, 'optimistic snapshot required')
check(body.index('INSERT INTO T_ACTIONHISTORY') < body.index('COMMIT;'), 'audit and status commit together')
check('ROLLBACK TO ACCEPT_SELECTED_BEGIN' in body, 'failure rolls back current row')
check("IF NVL(P_ISACCEPTED,0) IN (0,1) AND NVL(PAGESIZE,100)<100000 THEN" in getter, 'pending token, export remains unhashed')
# Apart from the one guard, query/filter/pagination tokens are unchanged.
without_comments = lambda s: re.sub(r'\s+', ' ', re.sub(r'--[^\n]*|/\*[\s\S]*?\*/', '', s)).strip()
expected_getter = old_getter.replace('IF NVL(P_ISACCEPTED,0)=1 AND', 'IF NVL(P_ISACCEPTED,0) IN (0,1) AND')
check(without_comments(getter) == without_comments(expected_getter), 'getter query/filter contract preserved')

columns = re.findall(r'STANDARD_HASH\(page_data\."([A-Z_]+)"', getter)
check(len(columns) == len(set(columns)) == 32, 'all32 typed fields in snapshot')
numeric = {'FLIGHT_ID', 'FLIGHT_PK', 'PERM_ID', 'CRAFT_ID', 'MTOW', 'VALIDHOURS', 'STT', 'CHECKED_ROUTE', 'ISMESSAGEBIND', 'ISACCEPTED'}
db = sqlite3.connect(':memory:')
db.row_factory = sqlite3.Row
db.create_function('STANDARD_HASH', 2, lambda v, alg: None if v is None else hashlib.sha256(str(v).encode()).digest())
db.create_function('RAWTOHEX', 1, lambda v: None if v is None else v.hex().upper())
db.create_function('NVL', 2, lambda a, b: b if a is None else a)
db.execute('CREATE TABLE T_FINISHED_FLIGHTS(RID TEXT PRIMARY KEY,' + ','.join(c + (' INTEGER' if c in numeric else ' TEXT') for c in columns) + ')')
db.execute('CREATE TABLE T_ACTIONHISTORY(USERID,FULLNAME,HOSTIP,DATEMODIFY,ACTIONSCODE,NEWS_ID,NOTES,MENU_ID)')
update = re.search(r'UPDATE T_FINISHED_FLIGHTS f SET f.ISACCEPTED=1\s+WHERE.*?;', body, re.S)[0]
update = update.replace('T_FINISHED_FLIGHTS f', 'T_FINISHED_FLIGHTS AS f').replace('SET f.ISACCEPTED', 'SET ISACCEPTED')
update = update.replace('f.ROWID=L_RID', 'f.RID=:rid').replace('L_FLIGHT_ID', ':fid')
audit = re.search(r'INSERT INTO T_ACTIONHISTORY.*?;', body, re.S)[0]
for a, b in [('L_ROW.FLIGHT_ID', ':fid'), ('L_USER_ID', ':uid'), ('TRIM(P_USER)', 'TRIM(:user)'), ('P_HOSTIP', ':ip'), ('SYSDATE', 'CURRENT_TIMESTAMP'), ('L_NOTES', ':notes'), ('L_MENU_ID', ':menu')]:
    audit = audit.replace(a, b)
rid1, rid2 = 'AAAAAAAAAAAAAAAAA1', 'AAAAAAAAAAAAAAAAA2'
base = dict.fromkeys(columns)
base.update(FLIGHT_ID=30594415, FLIGHTDATE='2026-12-01 00:00:00', FLIGHTNBR='TEST123', FROM_AIRP='VVNB', TO_AIRP='VVTS', ISACCEPTED=0, REMARK='same', ETD='010005')
expr = "RAWTOHEX(STANDARD_HASH(f.RID" + ''.join("||'|'||NVL(RAWTOHEX(STANDARD_HASH(f.\"" + c + "\",'SHA256')),'~')" for c in columns) + ",'SHA256'))"


def reset():
    db.execute('DELETE FROM T_FINISHED_FLIGHTS')
    db.execute('DELETE FROM T_ACTIONHISTORY')
    for rid in [rid1, rid2]:
        db.execute('INSERT INTO T_FINISHED_FLIGHTS VALUES(' + ','.join('?' for _ in range(len(columns) + 1)) + ')', [rid] + [base[c] for c in columns])
    db.commit()


def version(rid):
    return db.execute('SELECT ' + expr + ' FROM T_FINISHED_FLIGHTS f WHERE RID=?', (rid,)).fetchone()[0]


def run(rid, token, fid=30594415, audit_fail=False):
    if not re.fullmatch(r'[A-Za-z0-9+/]{18}', rid or '') or not re.fullmatch(r'[A-Fa-f0-9]{64}', token or '') or fid <= 0:
        return -2
    db.execute('SAVEPOINT accept_fixture')
    row = db.execute('SELECT * FROM T_FINISHED_FLIGHTS WHERE RID=? AND FLIGHT_ID=? AND ISACCEPTED=0', (rid, fid)).fetchone()
    if row is None or version(rid) != token.upper():
        db.execute('ROLLBACK TO accept_fixture')
        return 0
    try:
        count = db.execute(update, dict(rid=rid, fid=fid)).rowcount
        if count != 1 or audit_fail:
            raise ValueError('rowcount/audit failure')
        db.execute(audit, dict(fid=fid, uid=7, user='TEST_USER', ip='127.0.0.1', notes='ROW_ID=' + rid, menu=905))
        db.commit()
        return 1
    except Exception:
        db.execute('ROLLBACK TO accept_fixture')
        return -3


reset()
v1, v2 = version(rid1), version(rid2)
check(v1 != v2, 'physical duplicates get different tokens')
check(run(rid2, v2) == 1, 'only second duplicate accepted')
check([r[0] for r in db.execute('SELECT ISACCEPTED FROM T_FINISHED_FLIGHTS ORDER BY RID')] == [0, 1], 'unchecked first duplicate untouched')
check(db.execute('SELECT COUNT(*) FROM T_FINISHED_FLIGHTS').fetchone()[0] == 2, 'no row removed')
actual = db.execute('SELECT * FROM T_FINISHED_FLIGHTS WHERE RID=?', (rid2,)).fetchone()
check(all(actual[c] == base[c] for c in columns if c != 'ISACCEPTED'), 'no content field changed')
check(db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0] == 1, 'one atomic audit')
check(run(rid2, v2) == 0 and db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0] == 1, 'idempotent retry no sibling approval/audit duplicate')
check(run(rid1, v1) == 1, 'selected sibling can be accepted independently')
for column in columns:
    reset()
    old = version(rid1)
    db.execute('UPDATE T_FINISHED_FLIGHTS SET ' + column + '=? WHERE RID=?', (99 if column in numeric else 'changed', rid1))
    db.commit()
    check(run(rid1, old) == 0, 'stale change refused: ' + column)
reset()
check(run(rid1, version(rid1), audit_fail=True) == -3, 'audit failure rolled back')
check(db.execute('SELECT ISACCEPTED FROM T_FINISHED_FLIGHTS WHERE RID=?', (rid1,)).fetchone()[0] == 0, 'status remains0 after audit failure')
check(db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0] == 0, 'no partial audit')
check(run(rid1, version(rid1), fid=999) == 0, 'wrong business ID refused')
check(run('bad', v1) == -2 and run(rid1, 'bad') == -2, 'invalid token/rowid refused')
db.execute('DELETE FROM T_FINISHED_FLIGHTS WHERE RID=?', (rid1,))
db.commit()
check(run(rid1, v1) == 0, 'deleted row cannot approve sibling')
print('PASS:', checks, 'selected accept SQL/SQLite contracts; not an Oracle compile/execution test.')
