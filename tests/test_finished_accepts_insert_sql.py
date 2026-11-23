"""Compile real SQL, exercise a mutation-free in-memory copy only. Never deploy or insert real data."""
import json
import re
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from db_config import get_connection_info
import oracledb

ROOT=Path(__file__).resolve().parents[1]
BODY=(ROOT/'Database/Oracle/20261123_A_TEST_SEARCH_InsertFinishedFlightAccepted_body.sql').read_text(encoding='utf-8-sig')
BODY=BODY[BODY.index('PROCEDURE InsertFinishedFlightAccepted'):]
SPEC=(ROOT/'Database/Oracle/20261123_A_TEST_SEARCH_InsertFinishedFlightAccepted_declaration.sql').read_text(encoding='utf-8-sig')
checks=0
def check(value):
    global checks
    assert value
    checks+=1

check('ISACCEPTED\n' in BODY and 'P_FROM_AIRP,1' in BODY)
check('RETURNING FLIGHT_ID,ISACCEPTED INTO L_ID,L_ACCEPTED' in BODY)
check('NVL(L_ACCEPTED,0)<>1' in BODY)
check(BODY.index('INSERT INTO T_FINISHED_FLIGHTS')<BODY.index('INSERT INTO T_ACTIONHISTORY')<BODY.index('OPEN P_OUT_CURSOR')<BODY.index('    COMMIT;'))
check('ROLLBACK TO INSERT_FINISHED_ACCEPTED_BEGIN' in BODY)
check(not re.search(r'\bUPDATE\s+T_FINISHED_FLIGHTS|\bALTER\s+TABLE|oInsert\s*\(',re.sub(r'--[^\n]*','',BODY),re.I))
check('P_ISACCEPTED' not in SPEC and len('InsertFinishedFlightAccepted')<=30)
params=re.findall(r'\b(P_\w+) IN VARCHAR2',SPEC)
check(len(params)==21)
sim=BODY.replace('SAVEPOINT INSERT_FINISHED_ACCEPTED_BEGIN;','NULL;').replace('ROLLBACK TO INSERT_FINISHED_ACCEPTED_BEGIN;','NULL;').replace('    COMMIT;','    NULL;')
sim,n=re.subn(r'INSERT INTO T_FINISHED_FLIGHTS\s*\(.*?RETURNING FLIGHT_ID,ISACCEPTED INTO L_ID,L_ACCEPTED;', 'L_ID:=900001; L_ACCEPTED:=1;',sim,flags=re.S);check(n==1)
sim,n=re.subn(r'INSERT INTO T_ACTIONHISTORY\(.*?SESSION_USER\x27\),0\);','NULL;',sim,flags=re.S);check(n==1)
check(not re.search(r'\bINSERT INTO\b|\bCOMMIT\s*;|\bSAVEPOINT\b|\bROLLBACK\b',re.sub(r'--[^\n]*','',sim),re.I))
u,p,dsn=get_connection_info();args=oracledb.ConnectParams();args.parse_connect_string(dsn);args.set(tcp_connect_timeout=4,retry_count=0)
with oracledb.connect(user=u,password=p,params=args) as c:
    c.call_timeout=12000
    c.cursor().execute('DECLARE TYPE T_CURSOR IS REF CURSOR; '+BODY+' BEGIN NULL; END;');checks+=1
    def run(body=sim,**overrides):
        assert body!=BODY
        values={name:'' for name in params}
        values.update(P_FLIGHTDATE='2026-11-23',P_FLIGHTNBR='HVN1641',P_OPER_ID='HVN',P_PERMTYPE='LD',P_PURPOSE='PAX',P_FROM_AIRP='VVNB',P_TO_AIRP='VVCA',P_ETD='0010',P_CRAFT_ID='0',P_LASTUSER='admin')
        values.update(overrides);out=c.cursor()
        c.cursor().execute('DECLARE TYPE T_CURSOR IS REF CURSOR; '+body+' BEGIN InsertFinishedFlightAccepted('+','.join(k+'=>:'+k for k in params)+',P_OUT_CURSOR=>:o); END;',**values,o=out)
        names=[d[0] for d in out.description];rows=[dict(zip(names,r)) for r in out];out.close();check(len(rows)==1);return rows[0]
    r=run();check(r['STATUS']=='SAVED' and r['ISACCEPTED']==1 and r['FLIGHT_ID']=='900001')
    for values in [dict(P_FLIGHTDATE='2026-02-30'),dict(P_FLIGHTDATE='23/11/2026'),dict(P_FLIGHTNBR=''),dict(P_PURPOSE=''),dict(P_ETD='123'),dict(P_FROM_AIRP='X'),dict(P_TO_AIRP='X'),dict(P_CRAFT_ID='x'),dict(P_VALIDHOURS='100'),dict(P_OPER_ID='ABCD'),dict(P_VIA='x'*501),dict(P_REMARK='x'*1001),dict(P_LASTUSER='x'*11)]:
        r=run(**values);check(r['STATUS']=='INVALID' and r['FLIGHT_ID'] is None and r['ISACCEPTED'] is None)
    for values in [dict(P_FLIGHTDATE='2024-02-29'),dict(P_CRAFT_ID='',P_VALIDHOURS=''),dict(P_CRAFT_ID='123',P_VALIDHOURS='24'),dict(P_VIA='A\nB',P_REMARK='Mixed case kept')]:
        check(run(**values)['STATUS']=='SAVED')
    rejected=sim.replace('L_ID:=900001; L_ACCEPTED:=1;','L_ID:=900001; L_ACCEPTED:=0;')
    r=run(rejected);check(r['STATUS']=='ERROR' and r['FLIGHT_ID'] is None and r['ISACCEPTED'] is None)
    audit_error=sim.replace('    -- Tao cursor truoc commit;',"    RAISE_APPLICATION_ERROR(-20199,'SIMULATED AUDIT FAILURE');\n    -- Tao cursor truoc commit;")
    r=run(audit_error);check(r['STATUS']=='ERROR' and r['FLIGHT_ID'] is None)
    # Read-only assertion: shared table default remains the pre-existing 0.
    cur=c.cursor();cur.execute("select data_default from user_tab_columns where table_name='T_FINISHED_FLIGHTS' and column_name='ISACCEPTED'");check(cur.fetchone()[0].strip()=='0')
    print('PASS:',checks,'Oracle checks; original compiled, runtime tests used mutation-free copies only. No deployment or real inserts.')
