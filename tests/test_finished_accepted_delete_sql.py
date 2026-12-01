"""Synthetic rows only. --oracle compiles local code and dry-runs the patch with DDL disabled."""
import datetime
import hashlib
import json
import pathlib
import re
import sqlite3
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261127_FINISHED_ACCEPT_PKG_body.sql').read_text(encoding='utf-8-sig')
spec = (ROOT / 'Database/Oracle/20261127_FINISHED_ACCEPT_PKG_spec.sql').read_text(encoding='utf-8-sig')
patch = (ROOT / 'Database/Oracle/20261127_FINISHED_STATUS_PKG_delete_token_patch.sql').read_text(encoding='utf-8-sig')
proc = re.search(r'    PROCEDURE DeleteFinishedAcceptedByRowid\b.*?END DeleteFinishedAcceptedByRowid;', sql, re.S)[0]
helper = re.search(r'        FUNCTION BUILD_DELETE_VERSION_EXPR\b.*?END BUILD_DELETE_VERSION_EXPR;', proc, re.S)[0]
old = (ROOT / 'Database/Oracle/20261123_FINISHED_ACCEPT_PKG_body.sql').read_text(encoding='utf-8-sig')
old_insert = re.search(r'    PROCEDURE InsertFinishedFlightAccepted\b.*?END InsertFinishedFlightAccepted;', old, re.S)[0]
checks = 0


def check(ok, message=''):
    global checks
    assert ok, message
    checks += 1


check(old_insert == re.search(r'    PROCEDURE InsertFinishedFlightAccepted\b.*?END InsertFinishedFlightAccepted;', sql, re.S)[0], 'existing insert unchanged')
check(helper == re.search(r'        FUNCTION BUILD_DELETE_VERSION_EXPR\b.*?END BUILD_DELETE_VERSION_EXPR;', patch, re.S)[0], 'list and delete generate identical snapshots')
check(re.search(r'PROCEDURE DeleteFinishedAcceptedByRowid.*?\)', proc, re.S)[0] == re.search(r'PROCEDURE DeleteFinishedAcceptedByRowid.*?\)', spec, re.S)[0], 'spec/body signature')
check('FOR UPDATE NOWAIT' in proc and 'WHEN E_LOCKED' in proc and 'P_OUT := -4' in proc, 'row lock before delete')
check(proc.index('L_VERSION<>UPPER(P_ROW_VERSION)') < proc.index('DELETE FROM T_FINISHED_FLIGHTS'), 'stale check before mutation')
check(proc.index('INSERT INTO T_ACTIONHISTORY') < proc.index('        COMMIT;'), 'audit and delete before single commit')
check(len(re.findall(r'^        COMMIT;', proc, re.M)) == 1 and 'AUTONOMOUS_TRANSACTION' not in proc, 'one atomic transaction')
check('SQL%ROWCOUNT<>1' in proc and 'ROLLBACK TO DELETE_FINISHED_ACCEPTED_BEGIN' in proc, 'exact one or rollback')
check('DELETE FROM T_CANCELED' not in proc and 'T_DAY_FLIGHTS_GOINGON' not in proc, 'no other flight table mutation')
check('EXECUTE IMMEDIATE L_SQL;' in patch and 'Live SELECT differs from expected pattern' in patch, 'guarded live-body patch')

columns = ['FLIGHT_ID','FLIGHT_PK','PERM_ID','PERMNBR','OPER_ID','PERMTYPE','FLIGHT_TYPE','PURPOSE','CRAFT_ID','MTOW','VALIDHOURS','DATE_OLD','FLIGHTDATE','FLIGHTNBR','REGISTRATION','FROM_AIRP','TO_AIRP','ETD','ETA','ATD','ATA','VIA','LASTUSER','LASTMODIFY','CRAFT_TYPE','REMARK','FPL_VIA','STT','REAL_CRAFT_TYPE','CHECKED_ROUTE','ISMESSAGEBIND','ISACCEPTED']
numeric = {'FLIGHT_ID','FLIGHT_PK','PERM_ID','CRAFT_ID','MTOW','VALIDHOURS','STT','CHECKED_ROUTE','ISMESSAGEBIND','ISACCEPTED'}
dates = {'FLIGHTDATE','DATE_OLD','LASTMODIFY'}
rid1, rid2 = 'A'*17+'B', 'A'*17+'C'


def expression(alias, rowid):
    return 'RAWTOHEX(STANDARD_HASH(' + rowid + ''.join("||'|'||NVL(RAWTOHEX(STANDARD_HASH(" + alias + '."' + c + '",\'SHA256\')),\'~\')' for c in columns) + ",'SHA256'))"


db = sqlite3.connect(':memory:')
db.row_factory = sqlite3.Row
db.create_function('STANDARD_HASH', 2, lambda v, alg: None if v is None else hashlib.sha256(str(v).encode()).digest())
db.create_function('RAWTOHEX', 1, lambda v: None if v is None else v.hex().upper())
db.create_function('NVL', 2, lambda a, b: b if a is None else a)
db.execute('CREATE TABLE T_FINISHED_FLIGHTS (DELETE_ROW_ID TEXT UNIQUE,' + ','.join(c+' '+('INTEGER' if c in numeric else 'TEXT') for c in columns) + ')')
db.execute('CREATE TABLE T_ACTIONHISTORY(USERID,FULLNAME,HOSTIP,DATEMODIFY,ACTIONSCODE,NEWS_ID,NOTES,MENU_ID)')
base = {c: None for c in columns}
base.update(FLIGHT_ID=30594415, FLIGHTDATE='2026-11-20 00:00:00', FLIGHTNBR='HVN10', FROM_AIRP='LFPG', TO_AIRP='VVTS', ETD='201035', ETA='211114', ISACCEPTED=1)
delete_sql = re.search(r'DELETE FROM T_FINISHED_FLIGHTS f\s+WHERE.*?;', proc, re.S)[0]
delete_sql = delete_sql.replace('T_FINISHED_FLIGHTS f', 'T_FINISHED_FLIGHTS AS f').replace('f.ROWID','f.DELETE_ROW_ID').replace('L_RID',':rid').replace('L_FLIGHT_ID',':fid')
audit_sql = re.search(r'INSERT INTO T_ACTIONHISTORY.*?;', proc, re.S)[0]
for a,b in [('L_ROW.FLIGHT_ID',':fid'),('L_USER_ID',':user_id'),('TRIM(P_USER)','TRIM(:user)'),('P_HOSTIP',':ip'),('SYSDATE','CURRENT_TIMESTAMP'),('L_NOTES',':notes'),('L_MENU_ID',':menu')]:
    audit_sql = audit_sql.replace(a,b)


def reset():
    db.execute('DELETE FROM T_FINISHED_FLIGHTS')
    db.execute('DELETE FROM T_ACTIONHISTORY')
    for rid in [rid1,rid2]:
        db.execute('INSERT INTO T_FINISHED_FLIGHTS VALUES(' + ','.join(['?']*(len(columns)+1)) + ')', [rid]+[base[c] for c in columns])
    db.commit()


def version(rid):
    return db.execute('SELECT '+expression('f','f.DELETE_ROW_ID')+' FROM T_FINISHED_FLIGHTS f WHERE DELETE_ROW_ID=?',(rid,)).fetchone()[0]


def run(rid, token, fid=30594415, audit_fail=False):
    if not re.fullmatch(r'[A-Za-z0-9+/]{18}',rid or '') or not re.fullmatch(r'[A-Fa-f0-9]{64}',token or '') or fid <= 0:
        return -2
    db.execute('SAVEPOINT test_delete')
    row=db.execute('SELECT * FROM T_FINISHED_FLIGHTS WHERE DELETE_ROW_ID=? AND FLIGHT_ID=? AND ISACCEPTED=1',(rid,fid)).fetchone()
    if row is None or version(rid) != token.upper():
        db.execute('ROLLBACK TO test_delete');return 0
    try:
        count=db.execute(delete_sql,dict(rid=rid,fid=fid)).rowcount
        if count != 1: raise ValueError('row count')
        if audit_fail: raise ValueError('audit rejected')
        db.execute(audit_sql,dict(fid=row['FLIGHT_ID'],user_id=7,user='admin',ip='127.0.0.1',notes='ROW_ID='+rid+'; ROW_VERSION='+token,menu=905))
        db.commit();return 1
    except Exception:
        db.execute('ROLLBACK TO test_delete');return -3


reset();v1,v2=version(rid1),version(rid2)
check(v1 != v2,'identical duplicate rows get distinct physical tokens')
check(run(rid2,v2)==1,'delete selected second duplicate')
check(db.execute('SELECT DELETE_ROW_ID FROM T_FINISHED_FLIGHTS').fetchone()[0]==rid1,'first duplicate preserved')
check(db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0]==1,'one committed audit')
check(rid2 in db.execute('SELECT NOTES FROM T_ACTIONHISTORY').fetchone()[0],'audit identifies exact physical row')
check(run(rid2,v2)==0 and db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0]==1,'retry cannot delete sibling or create another audit')
reset();v1=version(rid1);check(run(rid1,v1,audit_fail=True)==-3,'audit failure')
check(db.execute('SELECT COUNT(*) FROM T_FINISHED_FLIGHTS').fetchone()[0]==2 and db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0]==0,'delete rolled back when audit fails')
for col in columns:
    reset();v=version(rid1)
    val=99 if col in numeric else 'changed'
    db.execute('UPDATE T_FINISHED_FLIGHTS SET '+col+'=? WHERE DELETE_ROW_ID=?',(val,rid1));db.commit()
    check(run(rid1,v)==0,'stale change detected: '+col)
    check(db.execute('SELECT COUNT(*) FROM T_FINISHED_FLIGHTS').fetchone()[0]==2,'stale retains both rows')
reset();v=version(rid1)
check(run(rid1,v,fid=11)==0,'wrong business key refused')
check(run('invalid',v)==-2 and run(rid1,'x')==-2,'malformed tokens refused')
check(run(rid1,v.lower())==1,'hex version case normalized')

if '--oracle' in sys.argv:
    sys.path.insert(0,str(ROOT/'tools'))
    import oracledb
    from db_config import get_connection_info
    u,p,d=get_connection_info();params=oracledb.ConnectParams();params.parse_connect_string(d);params.set(tcp_connect_timeout=4,retry_count=0)
    with oracledb.connect(user=u,password=p,params=params) as connection:
        connection.call_timeout=20000;cur=connection.cursor()
        cur.execute('DECLARE\n'+proc+'\nBEGIN NULL; END;')
        check(True,'delete compiled locally without invocation')
        out=cur.var(str,32767)
        cur.execute('DECLARE\n'+helper+"\nBEGIN :o:=BUILD_DELETE_VERSION_EXPR('f','f.DELETE_ROW_ID'); END;",o=out)
        expr=out.getvalue()
        check(expr==expression('f','f.DELETE_ROW_ID'),'native metadata generates expected canonical expression')
        projection=[];values={}
        for i,col in enumerate(columns):
            values['v'+str(i)]=base[col]
            cast='NUMBER' if col in numeric else 'DATE' if col in dates else 'VARCHAR2(4000)'
            if col in dates:
                projection.append("TO_DATE(:v%d,'YYYY-MM-DD HH24:MI:SS') \"%s\""%(i,col))
            else: projection.append('CAST(:v%d AS %s) "%s"'%(i,cast,col))
        query="SELECT "+expr+" FROM (SELECT :rid DELETE_ROW_ID,"+','.join(projection)+' FROM dual) f'
        cur.execute(query,dict(values,rid=rid1));native_v=cur.fetchone()[0]
        cur.execute(query,dict(values,rid=rid2));check(cur.fetchone()[0]!=native_v,'native hashes distinguish physical rows')
        changed=dict(values);changed['v'+str(columns.index('REMARK'))]='new text'
        cur.execute(query,dict(changed,rid=rid1));check(cur.fetchone()[0]!=native_v,'native hash detects non-key changes without LASTMODIFY update')
        package=(ROOT/'Database/Oracle/20260728_T_FINISHED_FLIGHTS_isaccepted.sql').read_text(encoding='utf-8-sig')
        source=re.search(r'CREATE OR REPLACE (PACKAGE BODY.*?END FINISHED_STATUS_PKG;)',package,re.S)[1]
        dry=patch.strip().removesuffix('/').rstrip()
        loop=re.search(r'    FOR R IN \(SELECT TEXT FROM USER_SOURCE.*?    END LOOP;',dry,re.S)[0]
        dry=dry.replace(loop,'    DBMS_LOB.APPEND(L_BODY,:source);')
        check(dry.count('    EXECUTE IMMEDIATE L_SQL;')==1,'exactly one DDL point')
        dry=dry.replace('    EXECUTE IMMEDIATE L_SQL;','    :patched := L_SQL;')
        dry=dry.replace("BEGIN\n    IF SYS_CONTEXT", "BEGIN\n    :patched := NULL;\n    IF SYS_CONTEXT", 1)
        dry=re.sub(r'    SELECT COUNT\(\*\) INTO L_ERRORS FROM USER_ERRORS.*?    END IF;', '', dry, count=1, flags=re.S)
        check('EXECUTE IMMEDIATE' not in dry,'dry run cannot execute DDL')
        def dryrun(text):
            incoming=cur.var(oracledb.DB_TYPE_CLOB);incoming.setvalue(0,text)
            outgoing=cur.var(oracledb.DB_TYPE_CLOB)
            cur.execute(dry,source=incoming,patched=outgoing)
            val=outgoing.getvalue();return val.read() if val is not None else None
        patched=dryrun(source)
        check(patched.count('AS DELETE_ROW_VERSION')==1 and patched.count('AS DELETE_ROW_ID')==1,'native dry patch columns')
        newproc=re.search(r'PROCEDURE GET_FINISHED_FLIGHTS\b.*?END GET_FINISHED_FLIGHTS;',patched,re.S)[0]
        parse_date=re.search(r'FUNCTION PARSE_DATE\b.*?END PARSE_DATE;',source,re.S)[0]
        cur.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n'+parse_date+'\n'+newproc+'\nBEGIN NULL; END;')
        check(True,'patched getter compiles locally, not invoked')
        check(dryrun(patched.removeprefix('CREATE OR REPLACE ')) is None,'patch idempotent without DDL')
        for bad_source in [source.replace('page_data.*','page_data.FLIGHT_ID',1), source.replace('PROCEDURE GET_FINISHED_FLIGHTS','PROCEDURE OTHER_FLIGHTS',1)]:
            try:
                dryrun(bad_source)
                check(False,'unsupported source must be refused')
            except oracledb.DatabaseError as error:
                check(error.args[0].code==20184,'unsupported source rejected before DDL')
        old_token=patched.removeprefix('CREATE OR REPLACE ').replace('STANDARD_HASH(page_data.DELETE_ROW_ID',"STANDARD_HASH('old-version'",1)
        check(dryrun(old_token)==patched,'only marked token expression refreshed when metadata/version differs')
        check('t.FLIGHT_ID, t.ROWID' in patched,'stable physical pagination tie breaker')
        # Remove only the three intended changes: every pre-existing filter/other procedure must match.
        restored=patched.removeprefix('CREATE OR REPLACE ')
        list_expr='CASE WHEN NVL(P_ISACCEPTED,0)=1 AND NVL(PAGESIZE,100)<100000 THEN '+expr.replace('f.','page_data.')+' ELSE CAST(NULL AS VARCHAR2(64)) END'
        restored=restored.replace(', /* FAA_DELETE_TOKEN_BEGIN */ '+list_expr+' /* FAA_DELETE_TOKEN_END */ AS DELETE_ROW_VERSION','')
        # Compare normalized tokens, because patch deliberately compacts whitespace around SELECT/FROM.
        restored=restored.replace(', ROWIDTOCHAR(t.ROWID) AS DELETE_ROW_ID','').replace('t.FLIGHT_ID, t.ROWID','t.FLIGHT_ID')
        check(re.sub(r'\s+','',restored)==re.sub(r'\s+','',source),'all filters/other procedures preserved')
        check('NVL(P_ISACCEPTED,0)=1 AND NVL(PAGESIZE,100)<100000' in patched,'pending and 100k export skip hashing')
    print('Native Oracle: compile/select/local dry-run only; no package DDL or flight/audit DML executed.')
print('PASS:',checks,'physical-row delete SQL checks')
