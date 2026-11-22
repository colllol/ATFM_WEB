"""Oracle fixtures and one bounded read-only real query; no CREATE/DML/package deploy."""
import datetime as dt
import pathlib
import re
import sys
import time
import json
import subprocess
import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from db_config import get_connection_info
body=(ROOT/'Database/Oracle/20261122_A_TEST_SEARCH_FlightTrendSummaryYears_body.sql').read_text(encoding='utf-8')
body=body[body.index('PROCEDURE FlightTrendSummaryYears'):]
spec=(ROOT/'Database/Oracle/20261122_A_TEST_SEARCH_FlightTrendSummaryYears_declaration.sql').read_text(encoding='utf-8')
assert body.split('\nIS',1)[0].strip()==spec[spec.index('PROCEDURE FlightTrendSummaryYears'):].strip().rstrip(';')
clean=re.sub(r'--[^\n]*','',body)
assert not re.search(r'\b(INSERT|UPDATE|DELETE|MERGE|COMMIT|EXECUTE\s+IMMEDIATE)\b',clean,re.I)
assert set(re.findall(r'(?:FROM|JOIN) (T_\w+)',clean))=={'T_FINISHED_FLIGHTS'}
columns=['FLIGHT_ID','FLIGHTDATE','FLIGHTNBR','REGISTRATION','FROM_AIRP','TO_AIRP','ETD','ETA','ATD','ATA','OPER_ID','PERMTYPE']
def row(i,day='2026-11-20',**kw):
    r=dict(FLIGHT_ID=i,FLIGHTDATE=day,FLIGHTNBR='TEST'+str(i),REGISTRATION='REG',FROM_AIRP='VVNB',TO_AIRP='VVTS',ETD='0005',ETA='0200',ATD=None,ATA=None,OPER_ID='HVN',PERMTYPE='LD')
    r.update(kw);return r
def literal(k,v):
    if v is None:return 'CAST(NULL AS '+('DATE' if k=='FLIGHTDATE' else 'NUMBER' if k=='FLIGHT_ID' else 'VARCHAR2(100)')+')'
    if k=='FLIGHTDATE':return "TO_DATE('"+v+"','YYYY-MM-DD"+(' HH24:MI:SS' if len(v)>10 else '')+"')"
    if isinstance(v,int):return str(v)
    return "'"+v.replace("'","''")+"'"
def fixture(rows):
    selects=['SELECT '+','.join(literal(k,r[k])+' '+k for k in columns)+' FROM DUAL' for r in rows]
    if not selects:selects=['SELECT '+','.join(literal(k,None)+' '+k for k in columns)+' FROM DUAL WHERE 1=0']
    return body.replace('T_FINISHED_FLIGHTS F','('+'\nUNION ALL\n'.join(selects)+') F').replace('F.ROWID','F.FLIGHT_ID').replace('TRUNC(CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE))',"DATE '2026-11-22'")
checks=0
u,p,dsn=get_connection_info();params=oracledb.ConnectParams();params.parse_connect_string(dsn);params.set(tcp_connect_timeout=4,retry_count=0)
with oracledb.connect(user=u,password=p,params=params) as conn:
    conn.call_timeout=15000
    with conn.cursor() as cur:
        cur.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n'+body+'\nBEGIN NULL; END;')
        def run(rows=(),code=None,**kw):
            global checks
            a=dict(M='SUMMARY',F='2026-11-19',T='2026-11-21',P='DAY',C='YEARS',Y='2025,2024,2023',A='ALL',OP='ALL',PT='LD',S='CURRENT',DF='',DT='',PI=0,PS=100);a.update(kw)
            try:
                with conn.cursor() as out:
                    cur.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n'+fixture(rows)+'\nBEGIN FlightTrendSummaryYears(:M,:F,:T,:P,:C,:Y,:A,:OP,:PT,:S,:DF,:DT,:PI,:PS,:O); END;',**a,O=out)
                    names=[c[0] for c in out.description];result=[dict(zip(names,r)) for r in out.fetchall()]
                assert not code,('Expected error',code);checks+=1;return result
            except oracledb.DatabaseError as e:
                assert code and code in str(e),(kw,str(e));checks+=1
        def count(result,side='CURRENT'):
            return sum(r['FLIGHT_COUNT'] for r in result if r['ROW_KIND']=='DAY' and r['PERIOD_SIDE']==side)
        rows=[row(1),row(2,'2026-11-20 23:59:59'),row(3,'2025-11-20'),row(4,'2024-11-20'),row(5,'2023-11-20'),row(6,'2019-11-20')]
        r=run(rows)
        assert [count(r,s) for s in ('CURRENT','Y2025','Y2024','Y2023')]==[2,1,1,1]
        assert len([x for x in r if x['ROW_KIND']=='PERIOD'])==4
        assert len([x for x in r if x['ROW_KIND']=='DAY'])==12
        assert all(sum(x['FLIGHT_COUNT'] for x in r if x['ROW_KIND']=='OPERATOR' and x['PERIOD_SIDE']==s)==count(r,s) for s in ('CURRENT','Y2025','Y2024','Y2023'))
        r=run(rows,Y='2019,2025,2023');meta={x['ITEM_KEY']:x['ITEM_VALUE'] for x in r if x['ROW_KIND']=='META'}
        assert meta['YEARS']=='2025,2023,2019' and meta['COMPARE_FROM']=='2025-11-19' and count(r,'Y2019')==1
        assert count(run([row(1),row(1)]))==2
        assert count(run([row(1,ATD=None,ATA=None)]))==1
        assert count(run(rows,A='VVTS'))==2
        assert count(run(rows,A='VVDN'))==0
        assert count(run(rows,OP='VJC'))==0
        assert count(run([row(1,OPER_ID=' hvn ')],OP='HVN'))==1
        assert count(run([row(1,PERMTYPE='O/F')]))==0
        assert count(run([row(1,PERMTYPE=' o/f ')],PT='O/F'))==1
        assert count(run([row(1,PERMTYPE='O/F')],PT='ALL'))==1
        r=run([row(1,OPER_ID=None)])
        assert any(x['ROW_KIND']=='OPERATOR' and x['ITEM_KEY']=='(UNKNOWN)' for x in r)
        r=run(rows,Y='2025,2024,2023,2022,2019')
        assert len([x for x in r if x['ROW_KIND']=='PERIOD'])==6
        r=run(F='2025-02-28',T='2025-03-01',Y='2024,2023,2019')
        assert [x['ITEM_KEY'] for x in r if x['ROW_KIND']=='DAY' and x['PERIOD_SIDE']=='Y2024']==['2024-02-28','2024-02-29','2024-03-01']
        r=run(F='2024-02-29',T='2024-02-29',Y='2023')
        assert [x['ITEM_KEY'] for x in r if x['ROW_KIND']=='DAY' and x['PERIOD_SIDE']=='Y2023']==['2023-02-28']
        r=run(F='2025-12-01',T='2026-01-05',Y='2023')
        assert next(x['ITEM_VALUE'] for x in r if x['ROW_KIND']=='PERIOD' and x['PERIOD_SIDE']=='Y2023')=='2023-12-01|2024-01-05'
        r=run([row(1,'2025-01-01')],F='2025-01-01',T='2026-01-01',Y='2024',P='MONTH')
        assert count(r)==1 and count(r,'Y2024')==1  # overlapping range endpoints are counted once per period, not deduplicated globally.
        assert len([x for x in r if x['ROW_KIND']=='DAY' and x['PERIOD_SIDE']=='Y2024'])==367
        assert len(run(rows,M='DETAIL',S='Y2024',DF='2024-11-20',DT='2024-11-20'))==1
        r=run(rows,M='DETAIL',DF='2026-11-20',DT='2026-11-20',PS=1,PI=1)
        assert r[0]['FLIGHT_ID']==2 and r[0]['TOTAL_ROWS']==2 and r[0]['ETD']=='0005'
        assert not run(rows,M='DETAIL',S='Y2023',DF='2023-11-19',DT='2023-11-19')
        r=run(rows,C='YEAR',Y='');assert count(r,'COMPARE')==1
        r=run([row(1,'2026-11-17')],C='PREVIOUS',Y='');assert count(r,'COMPARE')==1
        for y in ['', '2025,2025','2026','2027','1899','2025, 2024','2025,2024,2023,2022,2021,2020',"2025') OR 1=1 --"]:run(code='ORA-20095',Y=y)
        run(code='ORA-20095',C='YEAR',Y='2025')
        run(code='ORA-20093',F='2025-01-01',T='2026-01-02',P='MONTH',Y='2024')
        run(code='ORA-20093',T='2026-11-22')
        for kw in [dict(S='Y2019',DF='2019-11-20',DT='2019-11-20'),dict(S='COMPARE',DF='2025-11-20',DT='2025-11-20'),dict(DF='2025-11-20',DT='2025-11-20'),dict(PI=-1),dict(PS=201)]:run(M='DETAIL',code='ORA-20094',**kw)
        run(M='DETAIL',DF='',DT='',code='ORA-20091')
        run(code='ORA-20092',A="VVNB'")
        run(code='ORA-20092',PT='BAD')
        # One bounded actual-data request. No multi-user stress test, no long-date query.
        conn.call_timeout=5000
        start=time.monotonic()
        try:
            with conn.cursor() as out:
                out.arraysize=1000
                cur.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n'+body+"\nBEGIN FlightTrendSummaryYears(P_FROM_DATE=>'2026-11-15',P_TO_DATE=>'2026-11-21',P_COMPARE=>'YEARS',P_YEARS=>'2025,2024,2023',P_OUT_CURSOR=>:O); END;",O=out)
                names=[c[0] for c in out.description];real=[dict(zip(names,r)) for r in out.fetchall()]
            print('Bounded 7-day / 3 prior years:',len(real),'summary rows;',round(time.monotonic()-start,2),'seconds; totals', {s:count(real,s) for s in ('CURRENT','Y2025','Y2024','Y2023')})
            contract=subprocess.run(['node','-e',"const fs=require('fs'),a=require('./prjApplication/ReportNew/FlightTrendAnalysisFinished.js');const r=JSON.parse(fs.readFileSync(0,'utf8'));const m=a.build(a.parse(r,{from:'2026-11-15',to:'2026-11-21',period:'DAY',compare:'YEARS',years:[2025,2024,2023],airport:'ALL',oper:'ALL',permType:'LD'}));if(m.periods.length!==4)throw Error('missing periods');console.log('Real Oracle cursor -> JavaScript model: PASS; '+m.rows.length+' points.');"],input=json.dumps({'Code':'00','ListValue':real}),text=True,capture_output=True,cwd=ROOT,timeout=10)
            assert contract.returncode==0,contract.stderr
            print(contract.stdout.strip());checks+=1
        except oracledb.DatabaseError as e: print('Bounded actual query stopped:',str(e).splitlines()[0])
        print('PASS:',checks,'Oracle multi-year/date/filter/detail/validation fixtures; schema compile; no DDL/DML/package deployment.')
