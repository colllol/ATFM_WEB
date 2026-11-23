"""Compile real SQL, exercise a mutation-free in-memory copy only. Never deploy or insert real data."""
import re
import sys
import textwrap
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from db_config import get_connection_info
import oracledb

ROOT=Path(__file__).resolve().parents[1]
PACKAGE_SPEC=(ROOT/'Database/Oracle/20261123_FINISHED_ACCEPT_PKG_spec.sql').read_text(encoding='utf-8-sig')
PACKAGE_BODY=(ROOT/'Database/Oracle/20261123_FINISHED_ACCEPT_PKG_body.sql').read_text(encoding='utf-8-sig')
def procedure_text(sql):
    start=re.search(r'(?m)^[ \t]*PROCEDURE InsertFinishedFlightAccepted\b',sql).start()
    return textwrap.dedent(sql[start:sql.rindex('END FINISHED_ACCEPT_PKG;')]).strip()
BODY=procedure_text(PACKAGE_BODY)
SPEC=procedure_text(PACKAGE_SPEC)
checks=0
def check(value):
    global checks
    assert value
    checks+=1

strip_comments=lambda s:re.sub(r'--[^\n]*','',s)
check(bool(re.search(r'CREATE OR REPLACE PACKAGE ATFM\.FINISHED_ACCEPT_PKG\s+AUTHID DEFINER\s+AS',PACKAGE_SPEC)))
check(bool(re.search(r'CREATE OR REPLACE PACKAGE BODY ATFM\.FINISHED_ACCEPT_PKG\s+AS',PACKAGE_BODY)))
check(PACKAGE_SPEC.rstrip().endswith('END FINISHED_ACCEPT_PKG;\n/'))
check(PACKAGE_BODY.rstrip().endswith('END FINISHED_ACCEPT_PKG;\n/'))
check('A_TEST_SEARCH' not in strip_comments(PACKAGE_SPEC+PACKAGE_BODY))
check(len('FINISHED_ACCEPT_PKG')<=30)
legacy=(ROOT/'Database/Oracle/20261123_A_TEST_SEARCH_InsertFinishedFlightAccepted_body.sql').read_text(encoding='utf-8-sig')
check(BODY==legacy[legacy.index('PROCEDURE InsertFinishedFlightAccepted'):].strip())
check(re.findall(r'P_\w+ (?:IN|OUT) \w+',SPEC)==re.findall(r'P_\w+ (?:IN|OUT) \w+',BODY[:BODY.index('\nIS\n')]))
check('ISACCEPTED\n' in BODY and 'P_FROM_AIRP,1' in BODY)
check('RETURNING FLIGHT_ID,ISACCEPTED INTO L_ID,L_ACCEPTED' in BODY)
check('NVL(L_ACCEPTED,0)<>1' in BODY)
check(BODY.index('INSERT INTO T_FINISHED_FLIGHTS')<BODY.index('INSERT INTO T_ACTIONHISTORY')<BODY.index('    COMMIT;')<BODY.index('    P_OUT_ID:=L_ID;'))
check('ROLLBACK TO INSERT_FINISHED_ACCEPTED_BEGIN' in BODY)
check(not re.search(r'\bUPDATE\s+T_FINISHED_FLIGHTS|\bALTER\s+TABLE|oInsert\s*\(',re.sub(r'--[^\n]*','',BODY),re.I))
check('P_ISACCEPTED' not in SPEC and len('InsertFinishedFlightAccepted')<=30)
check('P_OUT_ID OUT NUMBER' in SPEC and 'P_OUT_ID OUT NUMBER' in BODY)
check('P_OUT_CURSOR' not in re.sub(r'--[^\n]*','',BODY+SPEC) and 'OPEN P_OUT' not in BODY)
check(len(re.findall(r'INSERT INTO T_FINISHED_FLIGHTS\b',BODY))==1)
params=re.findall(r'\b(P_\w+) IN VARCHAR2',SPEC)
check(len(params)==21)
sim=BODY.replace('SAVEPOINT INSERT_FINISHED_ACCEPTED_BEGIN;','NULL;').replace('ROLLBACK TO INSERT_FINISHED_ACCEPTED_BEGIN;','NULL;').replace('    COMMIT;','    -- simulated commit\n    NULL;')
sim,n=re.subn(r'INSERT INTO T_FINISHED_FLIGHTS\s*\(.*?RETURNING FLIGHT_ID,ISACCEPTED INTO L_ID,L_ACCEPTED;', 'L_ID:=900001; L_ACCEPTED:=1;',sim,flags=re.S);check(n==1)
sim,n=re.subn(r'INSERT INTO T_ACTIONHISTORY\(.*?SESSION_USER\x27\),0\);','NULL;',sim,flags=re.S);check(n==1)
check(not re.search(r'\bINSERT INTO\b|\bCOMMIT\s*;|\bSAVEPOINT\b|\bROLLBACK\b',re.sub(r'--[^\n]*','',sim),re.I))
u,p,dsn=get_connection_info();args=oracledb.ConnectParams();args.parse_connect_string(dsn);args.set(tcp_connect_timeout=4,retry_count=0)
with oracledb.connect(user=u,password=p,params=args) as c:
    c.call_timeout=12000
    # Compile the exact new public declaration + implementation as a local forward declaration.
    # BEGIN NULL never invokes the procedure; no CREATE PACKAGE / DDL or table DML.
    c.cursor().execute('DECLARE '+SPEC+'\n'+BODY+' BEGIN NULL; END;');checks+=1
    def run(body=sim,**overrides):
        assert body!=BODY
        values={name:'' for name in params}
        values.update(P_FLIGHTDATE='2026-11-23',P_FLIGHTNBR='HVN1641',P_OPER_ID='HVN',P_PERMTYPE='LD',P_PURPOSE='PAX',P_FROM_AIRP='VVNB',P_TO_AIRP='VVCA',P_ETD='0010',P_CRAFT_ID='0',P_LASTUSER='admin')
        values.update(overrides);cur=c.cursor();out=cur.var(oracledb.DB_TYPE_NUMBER)
        cur.execute('DECLARE '+body+' BEGIN InsertFinishedFlightAccepted('+','.join(k+'=>:'+k for k in params)+',P_OUT_ID=>:o); END;',**values,o=out)
        result=out.getvalue();cur.close();check(isinstance(result,(int,float)));return result
    check(run()==900001)
    for values in [dict(P_FLIGHTDATE='2026-02-30'),dict(P_FLIGHTDATE='23/11/2026'),dict(P_FLIGHTNBR=''),dict(P_PURPOSE=''),dict(P_ETD='123'),dict(P_FROM_AIRP='X'),dict(P_TO_AIRP='X'),dict(P_CRAFT_ID='x'),dict(P_VALIDHOURS='100'),dict(P_OPER_ID='ABCD'),dict(P_VIA='x'*501),dict(P_REMARK='x'*1001),dict(P_LASTUSER='x'*11)]:
        check(run(**values)==-2)
    for values in [dict(P_FLIGHTDATE='2024-02-29'),dict(P_CRAFT_ID='',P_VALIDHOURS=''),dict(P_CRAFT_ID='123',P_VALIDHOURS='24'),dict(P_VIA='A\nB',P_REMARK='Mixed case kept')]:
        check(run(**values)==900001)
    rejected=sim.replace('L_ID:=900001; L_ACCEPTED:=1;','L_ID:=900001; L_ACCEPTED:=0;')
    check(run(rejected)==-3)
    audit_error=sim.replace('    -- simulated commit',"    RAISE_APPLICATION_ERROR(-20199,'SIMULATED AUDIT FAILURE');\n    -- simulated commit")
    check(run(audit_error)==-3)
    # Read-only assertion: shared table default remains the pre-existing 0.
    cur=c.cursor();cur.execute("select data_default from user_tab_columns where table_name='T_FINISHED_FLIGHTS' and column_name='ISACCEPTED'");check(cur.fetchone()[0].strip()=='0')
    print('PASS:',checks,'Oracle checks; standalone spec/procedure checked and locally compiled, logic unchanged; runtime used mutation-free copies only. No package deployment or real inserts.')
