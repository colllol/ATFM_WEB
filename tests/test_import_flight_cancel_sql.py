"""Oracle 12.1 compile/read-only checks. IMPORT is exercised only after removing all DML/locks/transaction statements in an in-memory test copy; no package deployed."""
import json
import re
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from db_config import get_connection_info
import oracledb

ROOT = Path(__file__).resolve().parents[1]
BODY = (ROOT / 'Database/Oracle/20261122_A_TEST_SEARCH_ImportFlightCancelSafe_body.sql').read_text(encoding='utf-8-sig')
BODY = BODY[BODY.index('PROCEDURE ImportFlightCancelSafe'):]
WRAPPER = (ROOT / 'Database/Oracle/20261122_A_TEST_SEARCH_INERT_T_FLIGHTCANCEL_safe_body.sql').read_text(encoding='utf-8-sig')
WRAPPER = WRAPPER[WRAPPER.index('PROCEDURE INERT_T_FLIGHTCANCEL'):]
checks = 0

def check(value):
    global checks
    assert value
    checks += 1

def row(day='11/7/2026', n=1, **kw):
    return dict(ROW_NO=n, FLIGHTDATE=day, CALLSIGN='QATEST'+str(n), FROM_AIRP='VVNB', TO_AIRP='VVTS', ETD='800', ETD_PERM='', REMARK='', OPER_ID='HVN', **kw)

u, p, dsn = get_connection_info()
params = oracledb.ConnectParams(); params.parse_connect_string(dsn); params.set(tcp_connect_timeout=4, retry_count=0)
with oracledb.connect(user=u, password=p, params=params) as conn:
    conn.call_timeout = 15000
    # Compilation is genuine production SQL, but neither procedure is called.
    conn.cursor().execute('DECLARE TYPE T_CURSOR IS REF CURSOR; '+BODY+WRAPPER+' BEGIN NULL; END;')
    checks += 1
    def run(mode, rows=None, body=BODY, day='2026-07-11', op='HVN'):
        assert mode in ('VALIDATE','LIST','LOOKUPS') or body != BODY
        out = conn.cursor()
        conn.cursor().execute('DECLARE TYPE T_CURSOR IS REF CURSOR; '+body+'''
          BEGIN ImportFlightCancelSafe(P_MODE=>:m,P_ROWS_JSON=>:j,P_OPER=>:o,P_DATE=>:d,
            P_PAGE_INDEX=>0,P_PAGE_SIZE=>100,P_USER=>'LOCAL_QA',P_OUT_CURSOR=>:c); END;''',
            m=mode, j=json.dumps(rows or [],ensure_ascii=False), o=op, d=day, c=out)
        names = [x[0] for x in out.description]
        data = [dict(zip(names,r)) for r in out]
        out.close()
        return data

    for date in ['11/07/2026','11/7/2026','11-Jul-26','11-JUL-26']:
        a=run('VALIDATE',[row(date)])[0]
        check(a['STATUS']=='READY' and a['FLIGHTDATE']=='11-Jul-26' and a['ETD']=='0800')
    a=row(); a.update(FROM_AIRP='HAN',TO_AIRP='SGN',ETD_PERM='8:05',REMARK='A\tB\n"C" \\ end')
    b=run('VALIDATE',[a])[0]
    check(b['FROM_AIRP']=='VVNB' and b['TO_AIRP']=='VVTS' and b['ETD_PERM']=='0805' and b['REMARK']==a['REMARK'])
    for update in [dict(FLIGHTDATE='31/4/2026'),dict(ETD='2400'),dict(TO_AIRP=''),dict(OPER_ID='BAD'),dict(ETD_PERM='2500'),dict(REMARK='x'*501)]:
        a=row(); a.update(update); b=run('VALIDATE',[a])[0]
        # JSON_TABLE rejects overlength fields at cursor parse; otherwise row is INVALID.
        check(b['STATUS'] in ('INVALID','ERROR'))
    a=row(); b=row(n=2); b.update(ETD='2500')
    check([x['STATUS'] for x in run('VALIDATE',[a,b])]==['NOT_SAVED','INVALID'])
    a=row();b=row(n=2);b.update(CALLSIGN=a['CALLSIGN'])
    check([x['STATUS'] for x in run('VALIDATE',[a,b])]==['READY','DUPLICATE'])
    b['ETD']='0900';check(run('VALIDATE',[a,b])[1]['STATUS']=='INVALID')
    check(run('VALIDATE',[row(n=i+1) for i in range(11)])[0]['ROW_NO']==0)
    check(run('VALIDATE',[row()],op='ZZNOTANOPER')[0]['STATUS']=='INVALID')
    check(any(x['OPER_ID']=='HVN' for x in run('LOOKUPS')))
    check(all(x['STATUS']=='EXISTING' and x['FLIGHTDATE_ISO']=='2026-07-11' and x['OPER_ID']=='HVN' for x in run('LIST')))
    # Read-only fixture replaces only duplicate source, not real data.
    for stored_date in ['11/07/2026','11/7/2026','11-Jul-26','11-JUL-26','2026-07-11','11-Jul-2026']:
        fixture="(SELECT 77 ID,'"+stored_date+"' FLIGHTDATE,' qa-test1 ' CALLSIGN,'HAN' FROM_AIRP,'SGN' TO_AIRP FROM DUAL) C"
        fixture_body=BODY.replace('FROM T_FLIGHTCANCEL C\n        WHERE','FROM '+fixture+'\n        WHERE',1)
        a=run('VALIDATE',[row()],body=fixture_body)[0]
        check(a['STATUS']=='DUPLICATE' and a['ID']==77)
    cur=conn.cursor()
    for s in ['11/07/2026','11/7/2026','11-Jul-26','11-JUL-26','2026-07-11','11-Jul-2026']:
        cur.execute(r"""select case when regexp_replace(replace(upper(regexp_replace(:s,'[[:space:]]','')),'/','-'),'(^|-)0([0-9])','\1\2') in
          (to_char(date '2026-07-11','FMDD-MON-RR','NLS_DATE_LANGUAGE=ENGLISH'),to_char(date '2026-07-11','FMDD-MON-YYYY','NLS_DATE_LANGUAGE=ENGLISH'),
           to_char(date '2026-07-11','FMDD-MM-YYYY'),to_char(date '2026-07-11','FMYYYY-MM-DD')) then 1 else 0 end from dual""",s=s)
        check(cur.fetchone()[0]==1)
    # Replace all mutations in a TEST COPY only. No real insert or lock below.
    sim=BODY.replace('SAVEPOINT IMPORT_FLIGHT_CANCEL_BEGIN;','NULL;').replace('LOCK TABLE T_FLIGHTCANCEL IN SHARE ROW EXCLUSIVE MODE NOWAIT;','NULL;')
    sim,n=re.subn(r'INSERT INTO T_FLIGHTCANCEL \(FLIGHTDATE.*?RETURNING ID INTO V_ID;', 'V_ID:=900000+I;',sim,flags=re.S);check(n==1)
    sim,n=re.subn(r'INSERT INTO T_LOG\(NAME,SQLCODE,ERR\).*?V_AUDIT\);','NULL;',sim,flags=re.S);check(n==1)
    sim=sim.replace('COMMIT;','NULL;').replace('ROLLBACK TO IMPORT_FLIGHT_CANCEL_BEGIN;','NULL;')
    check(not re.search(r'\b(INSERT INTO|LOCK TABLE|SAVEPOINT|ROLLBACK TO|\n    COMMIT;)\b',sim))
    a=run('IMPORT',[row()],body=sim)[0];check(a['STATUS']=='SAVED' and a['ID']==900001)
    failure=sim.replace('V_ID:=900000+I;',"IF I=2 THEN RAISE_APPLICATION_ERROR(-20150,'SIMULATED INSERT ERROR'); END IF; V_ID:=900000+I;")
    a=run('IMPORT',[row(n=1),row(n=2)],body=failure);check([x['STATUS'] for x in a]==['ERROR','ERROR'] and all(x['ID'] is None for x in a))
    busy=sim.replace('    TYPE T_ROW IS RECORD (','    LOCK_BUSY EXCEPTION; PRAGMA EXCEPTION_INIT(LOCK_BUSY,-54);\n    TYPE T_ROW IS RECORD (').replace('    V_TRANSACTION:=TRUE;','    V_TRANSACTION:=TRUE; RAISE LOCK_BUSY;')
    check(run('IMPORT',[row()],body=busy)[0]['STATUS']=='BUSY')
    print('PASS:',checks,'Oracle checks; original compiled, reads tested, writes simulated only. Oracle',conn.version)
