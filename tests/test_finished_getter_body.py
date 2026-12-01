"""Standalone getter body: no DDL. --oracle runs only an inline DUAL fixture copy."""
import pathlib
import re
import sys

ROOT=pathlib.Path(__file__).resolve().parents[1]
FILE=ROOT/'Database/Oracle/20261127_FINISHED_STATUS_PKG_GET_FINISHED_FLIGHTS_body.sql'
text=FILE.read_text(encoding='utf-8-sig')
getter=re.search(r'    PROCEDURE GET_FINISHED_FLIGHTS\b.*?END GET_FINISHED_FLIGHTS;',text,re.S)[0]
reference=(ROOT/'Database/Oracle/20260728_T_FINISHED_FLIGHTS_isaccepted.sql').read_text(encoding='utf-8-sig')
package=reference[reference.index('CREATE OR REPLACE PACKAGE BODY'):]
old=re.search(r'    PROCEDURE GET_FINISHED_FLIGHTS\b.*?END GET_FINISHED_FLIGHTS;',package,re.S)[0]
parse_date=re.search(r'FUNCTION PARSE_DATE\b.*?END PARSE_DATE;',package,re.S)[0]
checks=0


def check(ok,message):
    global checks
    assert ok,message
    checks+=1


check(re.search(r'PROCEDURE GET_FINISHED_FLIGHTS.*?\)\s*IS',getter,re.S)[0]==re.search(r'PROCEDURE GET_FINISHED_FLIGHTS.*?\)\s*IS',old,re.S)[0],'signature unchanged')
code=re.sub(r'--[^\n]*','',getter)
check(not re.search(r'\b(INSERT|UPDATE|DELETE|COMMIT|ROLLBACK|EXECUTE\s+IMMEDIATE|CREATE)\b',code,re.I),'read only and no dynamic SQL')
check('c_delete_schema CONSTANT' in getter and 'v_delete_schema=c_delete_schema' in getter,'schema guard')
check('NVL(P_ISACCEPTED,0)=1 AND NVL(PAGESIZE,100)<100000' in getter,'skip metadata/hash for pending/export')
snapshot=re.search(r'/\* FAA_DELETE_TOKEN_BEGIN \*/(.*?)/\* FAA_DELETE_TOKEN_END \*/',getter,re.S)[1]
columns=re.findall(r'STANDARD_HASH\(page_data\."([^"]+)",\x27SHA256\x27\)',snapshot)
manifest=re.search(r"c_delete_schema CONSTANT VARCHAR2\(4000\) := '([^']+)';",getter)[1]
meta=[part.split(':') for part in manifest.split('|')]
check(columns==[c[0] for c in meta] and len(columns)==32,'every visible schema column hashed in order')
restored=re.sub(r'        -- BEGIN delete snapshot schema guard.*?        -- END delete snapshot schema guard.\n','',getter,flags=re.S)
restored=re.sub(r'        -- BEGIN delete snapshot preflight.*?        -- END delete snapshot preflight.\n\n','',restored,flags=re.S)
restored=re.sub(r'SELECT page_data\.\*,\s*/\* FAA_DELETE_TOKEN_BEGIN \*/.*?/\* FAA_DELETE_TOKEN_END \*/ AS DELETE_ROW_VERSION','SELECT page_data.*',restored,flags=re.S)
restored=re.sub(r't\.\*,\s*ROWIDTOCHAR\(t\.ROWID\) AS DELETE_ROW_ID','t.*',restored)
restored=re.sub(r't\.FLIGHT_ID,\s*t\.ROWID','t.FLIGHT_ID',restored)
check(re.sub(r'\s+','',restored)==re.sub(r'\s+','',old),'original validation/filter/paging intact')
check(getter.index('t.*,')<getter.index('ROWIDTOCHAR(t.ROWID) AS DELETE_ROW_ID'),'old column ordinals preserved')
check(text.rstrip().endswith('END GET_FINISHED_FLIGHTS;'),'procedure snippet, no package overwrite or slash')

if '--oracle' in sys.argv:
    sys.path.insert(0,str(ROOT/'tools'))
    import oracledb
    from db_config import get_connection_info
    user,password,dsn=get_connection_info();params=oracledb.ConnectParams();params.parse_connect_string(dsn);params.set(tcp_connect_timeout=4,retry_count=0)
    with oracledb.connect(user=user,password=password,params=params) as connection:
        connection.call_timeout=20000;cur=connection.cursor()
        cur.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n'+parse_date+'\n'+getter+'\nBEGIN NULL; END;')
        check(True,'real getter compiles locally, not invoked')
        delete=(ROOT/'Database/Oracle/20261127_FINISHED_ACCEPT_PKG_body.sql').read_text(encoding='utf-8-sig')
        helper=re.search(r'        FUNCTION BUILD_DELETE_VERSION_EXPR\b.*?END BUILD_DELETE_VERSION_EXPR;',delete,re.S)[0]
        out=cur.var(str,32767)
        cur.execute('DECLARE\n'+helper+"\nBEGIN :o:=BUILD_DELETE_VERSION_EXPR('f','ROWIDTOCHAR(f.TEST_RID)'); END;",o=out)
        expression=out.getvalue()
        base=dict(FLIGHT_ID=30594415,FLIGHTDATE='2026-11-20 00:00:00',FLIGHTNBR='HVN10',FROM_AIRP='LFPG',TO_AIRP='VVTS',OPER_ID='HVN',PERMTYPE='LD',PURPOSE='PAX',REGISTRATION='VN123',ETD='201035',ETA='211114',ISACCEPTED=1)
        bind={};projection=[]
        for i,(name,data_type) in enumerate(meta):
            bind['c'+str(i)]=base.get(name)
            if name=='ISACCEPTED':
                projection.append('CAST(:fixture_status AS NUMBER) "ISACCEPTED"');continue
            if data_type=='DATE':expression_value="TO_DATE(:c%d,'YYYY-MM-DD HH24:MI:SS')"%i
            elif data_type=='NUMBER':expression_value='CAST(:c%d AS NUMBER)'%i
            else:expression_value='CAST(:c%d AS VARCHAR2(4000))'%i
            projection.append(expression_value+' "'+name+'"')
        bind.pop('c'+str(columns.index('ISACCEPTED')))
        rowsql='SELECT CHARTOROWID(:rid1) TEST_RID,'+','.join(projection)+' FROM dual UNION ALL SELECT CHARTOROWID(:rid2) TEST_RID,'+','.join(projection)+' FROM dual'
        check(getter.count('FROM T_FINISHED_FLIGHTS t')==1,'one flight source to replace in test copy')
        fixture=getter.replace('FROM T_FINISHED_FLIGHTS t','FROM ('+rowsql+') t').replace('t.ROWID','t.TEST_RID')
        rid1='AAABBBAABAAAAAAAAB';rid2='AAABBBAABAAAAAAAAC'
        values=dict(bind,rid1=rid1,rid2=rid2,fixture_status=1)
        cur.execute('SELECT ROWIDTOCHAR(f.TEST_RID),'+expression+' FROM ('+rowsql+') f',values)
        expected=dict(cur.fetchall());check(expected[rid1]!=expected[rid2],'delete helper distinguishes duplicates')
        invocation="\nBEGIN GET_FINISHED_FLIGHTS(STARTDATE=>:from_date,FINISHDATE=>:to_date,P_ISACCEPTED=>:status,PAGESIZE=>:size,PAGEINDEX=>:page,FLIGHTNBR=>:callsign,OUT_CURSOR=>:rows); END;"
        def run(status=1,size=100,page=0,callsign='',body=fixture,from_date='20-11-2026'):
            result=connection.cursor();p=dict(bind,rid1=rid1,rid2=rid2,fixture_status=status,from_date=from_date,to_date='20-11-2026',status=status,size=size,page=page,callsign=callsign,rows=result)
            cur.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n'+parse_date+'\n'+body+invocation,p)
            names=[col[0] for col in result.description];data=[dict(zip(names,row)) for row in result];result.close();return names,data
        names,data=run()
        check(len(data)==2 and all(row['SUMRECORD']==2 for row in data),'duplicate flights both retained')
        check(names[-2:]==['DELETE_ROW_ID','DELETE_ROW_VERSION'],'two new fields appended')
        check(all(row['DELETE_ROW_VERSION']==expected[row['DELETE_ROW_ID']] for row in data),'standalone snapshot exactly matches delete procedure')
        check(all(re.fullmatch('[0-9A-F]{64}',row['DELETE_ROW_VERSION']) for row in data),'SHA256 hex format')
        names,second=run(size=1,page=1)
        check(len(second)==1 and second[0]['RNUM']==2 and second[0]['DELETE_ROW_ID']==rid2,'physical tie-breaker/page2')
        check(second[0]['DELETE_ROW_VERSION']==expected[rid2],'paged token stable')
        for status,size in [(0,100),(1,100000)]:
            _,data=run(status=status,size=size)
            check(len(data)==2 and all(row['DELETE_ROW_VERSION'] is None for row in data),'pending/export do not generate deletion token')
        mismatch=fixture.replace(manifest,'mismatched-schema',1)
        _,data=run(body=mismatch)
        check(len(data)==2 and all(row['DELETE_ROW_VERSION'] is None for row in data),'schema mismatch disables delete, preserves listing')
        metadata_error=re.sub(r"SELECT LISTAGG\(COLUMN_NAME.*?COLUMN_ID IS NOT NULL;","RAISE_APPLICATION_ERROR(-20181,'fixture metadata error');",fixture,count=1,flags=re.S)
        _,data=run(body=metadata_error)
        check(len(data)==2 and all(row['DELETE_ROW_VERSION'] is None for row in data),'metadata error fails closed without hiding flights')
        _,data=run(callsign='NOTFOUND')
        check(data==[],'original CALLSIGN filter preserved')
        try:
            run(from_date='2026-11-20')
            check(False,'invalid original date format rejected')
        except oracledb.DatabaseError as error:
            check(error.args[0].code==20001,'original date validation unchanged')
    print('Oracle: local compilation + inline DUAL fixture only, no actual flight query, DML or package DDL.')
print('PASS:',checks,'standalone GET_FINISHED_FLIGHTS checks')
