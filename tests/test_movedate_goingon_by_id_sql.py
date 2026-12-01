"""Compile without invoking Oracle DML; exercise exact statements on SQLite fixtures only."""
import datetime as dt
import re
import sqlite3
import sys
import textwrap
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
base=ROOT/'Database/Oracle/20261126_PKG_DaylyFlight_New_'
package_body=Path(str(base)+'body.sql').read_text(encoding='utf-8-sig')
package_spec=Path(str(base)+'spec.sql').read_text(encoding='utf-8-sig')
def extract(s):
    a=re.search(r'(?m)^[ \t]*PROCEDURE MOVEDATE_GOINGON_ByID\b',s).start()
    return textwrap.dedent(s[a:s.rindex('END PKG_DaylyFlight_New;')]).strip()
body=extract(package_body)
spec=extract(package_spec)
code=re.sub(r'--[^\n]*','',body)
checks=0
def check(v,m):
    global checks
    assert v,m
    checks+=1
signature=code[:code.index('\nIS')].strip()
check(bool(re.search(r'CREATE OR REPLACE PACKAGE ATFM\.PKG_DaylyFlight_New\s+AUTHID DEFINER\s+AS',package_spec)),'new standalone public spec')
check(bool(re.search(r'CREATE OR REPLACE PACKAGE BODY ATFM\.PKG_DaylyFlight_New\s+AS',package_body)),'new standalone body')
check(package_spec.rstrip().endswith('END PKG_DaylyFlight_New;\n/') and package_body.rstrip().endswith('END PKG_DaylyFlight_New;\n/'),'complete SQLPlus/DBeaver scripts')
check('A_TEST_SEARCH' not in re.sub(r'--[^\n]*','',package_spec+package_body),'no old-package dependency')
legacy=(ROOT/'Database/Oracle/20261126_A_TEST_SEARCH_MOVEDATE_GOINGON_ByID_body.sql').read_text(encoding='utf-8-sig')
legacy=legacy[legacy.index('PROCEDURE MOVEDATE_GOINGON_ByID'):].strip()
check(body==legacy.replace('A_TEST_SEARCH.MOVEDATE_GOINGON_ByID','PKG_DaylyFlight_New.MOVEDATE_GOINGON_ByID'),'business implementation unchanged except log prefix')
check(len('PKG_DaylyFlight_New')<=30 and len('MOVEDATE_GOINGON_ByID')<=30,'Oracle 12.1 name length compatibility')
check(signature==re.sub(r'--[^\n]*','',spec).strip().rstrip(';'),'spec matches implementation')
read=re.search(r'SELECT G\.\* INTO V_SOURCE.*?FOR UPDATE NOWAIT;',code,re.S)[0]
target=re.search(r'SELECT COUNT\(\*\) INTO V_COUNT.*?;',code,re.S)[0]
update=re.search(r'UPDATE T_DAY_FLIGHTS_GOINGON.*?;',code,re.S)[0]
insert=re.search(r'INSERT INTO T_DAY_FLIGHTS_GOINGON.*?RETURNING ID INTO V_ID;',code,re.S)[0]
audit=code[code.index('INSERT INTO T_ACTIONHISTORY'):code.index('    COMMIT;')].strip()
columns=re.search(r'INSERT INTO T_DAY_FLIGHTS_GOINGON\s*\((.*?)\)\s*VALUES',insert,re.S)[1].replace(' ','').replace('\n','').split(',')
expected='FLIGHT_ID,FLIGHT_PK,PERM_ID,PERMNBR,PERMTYPE,FLIGHT_TYPE,PURPOSE,CRAFT_ID,MTOW,VALIDHOURS,DATE_OLD,FLIGHTDATE,FLIGHTNBR,REGISTRATION,FROM_AIRP,TO_AIRP,ETD,ETA,ATD,ATA,VIA,STATUS,LETTERNBR_PK,NBR,LASTUSER,OPER_ID,CRAFT_TYPE,PLAN_STATUS,REMARK,STT,CODE,DOF,HASPERM,CHANGEVALUE,STATUSFLIGHT,HASTIMEVALID,CHECKCHANGE,ISFIR,ROUTE,ROUTE_TT,ISSCHEDULE,ISACCESS'.split(',')
check(columns==expected and len(columns)==42,'legacy 42-column mapping and order retained')
check('WHERE G.ID = P_ID' in read and 'WHERE ID = P_ID' in update,'lock/update exact selected row')
check('WHERE FLIGHT_ID = P_ID' not in code and 'ROWNUM' not in code.upper(),'no ambiguous FLIGHT_ID selection or arbitrary first row')
check('ID' not in columns and 'CURRVAL' not in code and 'MAX(ID)' not in code,'DB trigger generates new ID; RETURNING used')
for name in ['FLIGHT_ID','FLIGHT_PK','PERM_ID','PERMNBR','PERMTYPE','FLIGHT_TYPE','FLIGHTNBR','REGISTRATION','FROM_AIRP','TO_AIRP','ETD','ETA']:
    check(f'DECODE(D.{name}, V_SOURCE.{name}, 1, 0)' in target,'null-safe retry match '+name)
check(code.index('SAVEPOINT')<code.index(read)<code.index(target)<code.index(update)<code.index(insert)<code.index(audit)<code.index('    COMMIT;'),'atomic operation ordering')
check('ROLLBACK TO MOVEDATE_BYID_BEGIN' in code and 'P_OUT := -4' in code,'rollback and source-busy contract')
check('P_OUT := 2;' in code and code.index('P_OUT := 2;')<code.index(update),'existing target returns without rewriting source')
check(code.count('SQL%ROWCOUNT <> 1')==2,'assert both writes affect exactly one row')
check('SOURCE_ID=' in audit and 'TARGET_ID=' in audit,'audit includes physical source/destination IDs')
check(not re.search(r'\bDELETE\b|\bALTER\b|CREATE OR REPLACE PACKAGE',code,re.I),'no cleanup or whole-package overwrite')

db=sqlite3.connect(':memory:');db.row_factory=sqlite3.Row
fields=list(dict.fromkeys(columns+['ID','LETTER_TYPE','EOBT','ATDDATE','ATADATE','EOBTDATE','MOVEFINISH','ISMESSAGEBIND']))
def declaration(f):
    if f=='ID':return 'ID INTEGER PRIMARY KEY'
    if f in ['FLIGHTDATE','DATE_OLD','DOF']:return f+' REAL'
    if f in ['MOVEFINISH','ISMESSAGEBIND']:return f+' TEXT DEFAULT 0'
    return f+' TEXT'
db.execute('CREATE TABLE T_DAY_FLIGHTS_GOINGON ('+','.join(map(declaration,fields))+')')
db.execute('CREATE TABLE T_ACTIONHISTORY (ID INTEGER PRIMARY KEY,USERID,FULLNAME,HOSTIP,DATEMODIFY,ACTIONSCODE,NEWS_ID,NOTES,MENU_ID)')
db.create_function('DECODE',4,lambda a,b,t,f:t if a==b else f)
def to_char(value,fmt):
    if value is None:return None
    if fmt=='DD/MM':return dt.date.fromordinal(int(value)).strftime('%d/%m')
    raise AssertionError(fmt)
db.create_function('TO_CHAR',2,to_char)
def portable(s):
    s=s.replace(' INTO V_SOURCE','').replace(' INTO V_COUNT','').replace('FOR UPDATE NOWAIT','')
    s=s.replace('RETURNING ID INTO V_ID','RETURNING ID').replace('SYSDATE',"'FIXTURE_NOW'")
    s=re.sub(r'V_SOURCE\.(\w+)',r':SRC_\1',s)
    return re.sub(r'\b(P_ID|P_USER|V_ID)\b',r':\1',s)
def move(rowid,user='tester',fail_at=None):
    if not rowid or int(rowid)<=0 or not user or len(user.encode())>10:return -2
    db.execute('SAVEPOINT fixture')
    try:
        source=db.execute(portable(read),{'P_ID':rowid}).fetchone()
        if source is None or source['FLIGHTDATE'] is None or source['FLIGHT_ID'] is None:
            db.execute('ROLLBACK TO fixture');db.execute('RELEASE fixture');return -2
        params={'SRC_'+k:v for k,v in dict(source).items()};params.update(P_ID=rowid,P_USER=user)
        if db.execute(portable(target),params).fetchone()[0]>0:
            db.execute('ROLLBACK TO fixture');db.execute('RELEASE fixture');return 2
        cur=db.execute(portable(update),params);assert cur.rowcount==1
        if fail_at=='update':raise ValueError('fixture update failed')
        cur=db.execute(portable(insert),params);newid=cur.fetchone()[0];cur.fetchall();assert cur.rowcount==1
        params['V_ID']=newid
        if fail_at=='insert':raise ValueError('fixture insert/trigger failed')
        db.execute(portable(audit),params)
        if fail_at=='audit':raise ValueError('fixture audit failed')
        db.execute('RELEASE fixture');return 1
    except Exception:
        db.execute('ROLLBACK TO fixture');db.execute('RELEASE fixture')
        if fail_at:return -3
        raise
day=lambda s:dt.date.fromisoformat(s).toordinal()
fixture=dict(ID=1001,FLIGHT_ID='17450850',FLIGHT_PK='200',PERM_ID=None,PERMNBR='PERM',PERMTYPE='LD',FLIGHT_TYPE='NO',PURPOSE='PAX',CRAFT_ID='321',MTOW='1',VALIDHOURS='24',FLIGHTDATE=day('2026-11-30'),FLIGHTNBR='VJC712',REGISTRATION='VN1',FROM_AIRP='VVNB',TO_AIRP='VVTS',ETD='2350',ETA='0125+',ATD='302355',ATA=None,VIA='Q1',ROUTE_TT='R1',REMARK='ORIGINAL',LASTUSER='old',ISSCHEDULE='0',CODE=None,LETTER_TYPE='FPL',EOBT='302330',EOBTDATE='302330',MOVEFINISH='0')
seed='INSERT INTO T_DAY_FLIGHTS_GOINGON ('+','.join(fixture)+') VALUES ('+','.join('?' for _ in fixture)+')'
def add(**kw):
    row={**fixture,**kw};db.execute(seed,list(row.values()));db.commit()
add();add(ID=1002,REGISTRATION='VN2',LETTER_TYPE='CNL');add(ID=1003,REGISTRATION='VN3')
check(move(1002)==1,'selected CNL member from duplicate FLIGHT_ID group can move')
src=db.execute('SELECT * FROM T_DAY_FLIGHTS_GOINGON WHERE ID=1002').fetchone()
dest=db.execute("SELECT * FROM T_DAY_FLIGHTS_GOINGON WHERE CODE='CS'").fetchone();newid=dest['ID']
check(src['REMARK']=='C/SO:01/12' and src['LASTUSER']=='tester','source remark points to next day with acting user')
check(dest['DATE_OLD']==day('2026-11-30') and dest['FLIGHTDATE']==day('2026-12-01'),'date rollover matches legacy +1')
check(dest['CODE']=='CS' and dest['ISSCHEDULE']=='2' and dest['REMARK']=='C/SO:30/11','destination C/SO flags and remark')
check(dest['REGISTRATION']=='VN2' and dest['ID']!=1002,'new physical ID and correct selected data, not first row')
check(dest['FLIGHT_ID']=='17450850' and dest['FLIGHT_PK']=='200' and dest['PERM_ID'] is None,'shared IDs and nulls retained')
check((dest['ETD'],dest['ETA'],dest['ATD'],dest['ATA'])==('2350','0125+','302355',None),'time strings including plus copied untouched')
check(dest['EOBT'] is None and dest['LETTER_TYPE'] is None and dest['MOVEFINISH']=='0','omitted legacy fields retain defaults/null, not silently copied')
check(db.execute('SELECT REMARK FROM T_DAY_FLIGHTS_GOINGON WHERE ID=1001').fetchone()[0]=='ORIGINAL','unselected same-FLIGHT_ID row untouched')
log=db.execute('SELECT * FROM T_ACTIONHISTORY').fetchone()
check(log['NOTES']==f'C/S; SOURCE_ID=1002; TARGET_ID={newid}','audit links exact source/destination')
check(move(1002,'retryuser')==2 and db.execute("SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON WHERE CODE='CS'").fetchone()[0]==1,'repeat does not insert or rewrite')
check(db.execute('SELECT LASTUSER FROM T_DAY_FLIGHTS_GOINGON WHERE ID=1002').fetchone()[0]=='tester','retry leaves source user unchanged')
check(move(1001)==1,'another nonidentical row sharing FLIGHT_ID is handled independently')
check(move(newid)==1,'moving selected CS row produces next link, not original FLIGHT_ID row')
for name in ['update','insert','audit']:
    before=db.execute('SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON').fetchone()[0];logs=db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0]
    check(move(1003,fail_at=name)==-3,'simulated failure '+name)
    check(db.execute('SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON').fetchone()[0]==before and db.execute('SELECT COUNT(*) FROM T_ACTIONHISTORY').fetchone()[0]==logs,'all writes rollback '+name)
    check(db.execute('SELECT REMARK FROM T_DAY_FLIGHTS_GOINGON WHERE ID=1003').fetchone()[0]=='ORIGINAL','source remark rollback '+name)
for idx,date,targetday in [(10001,'2026-12-31','2027-01-01'),(20001,'2024-02-28','2024-02-29'),(30001,'2024-02-29','2024-03-01')]:
    add(ID=idx,FLIGHTDATE=day(date),REGISTRATION='DATE'+str(idx));check(move(idx)==1,'calendar fixture '+date)
    check(db.execute("SELECT FLIGHTDATE FROM T_DAY_FLIGHTS_GOINGON WHERE CODE='CS' AND REGISTRATION=?",('DATE'+str(idx),)).fetchone()[0]==day(targetday),'correct calendar rollover '+date)
check(move(999999)==-2 and move(0)==-2,'missing/invalid ID rejected')
check(move(1003,user='')==-2 and move(1003,user='x'*11)==-2,'invalid LASTUSER rejected before writes')
add(ID=40001,FLIGHTDATE=None);check(move(40001)==-2,'missing source date rejected')
db.close()

if '--offline' not in sys.argv:
    sys.path.insert(0,str(ROOT/'tools'))
    from db_config import get_connection_info
    import oracledb
    u,p,dsn=get_connection_info();args=oracledb.ConnectParams();args.parse_connect_string(dsn);args.set(tcp_connect_timeout=4,retry_count=0)
    with oracledb.connect(user=u,password=p,params=args) as cnn:
        cnn.call_timeout=12000
        # Forward declaration + exact implementation compile only; never invoke real procedure.
        cnn.cursor().execute('DECLARE '+re.sub(r'--[^\n]*','',spec)+'\n'+code+'\nBEGIN NULL; END;')
        check(True,'exact declaration/body compile against Oracle, no CREATE or invocation')
print(f'PASS: {checks} Move Date ID/mapping42/retry/date/rollback checks; no Oracle DML or deployment.')
