"""Read-only Oracle tests. Anonymous local procedure, no package deployment or DML."""
import datetime as dt
import pathlib
import re
import sys
import time
import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from db_config import get_connection_info

body = (ROOT / 'Database/Oracle/20261122_A_TEST_SEARCH_FlightTrendSummary_body.sql').read_text(encoding='utf-8')
body = body[body.index('PROCEDURE FlightTrendSummary'):]
spec = (ROOT / 'Database/Oracle/20261122_A_TEST_SEARCH_FlightTrendSummary_declaration.sql').read_text(encoding='utf-8')
spec = spec[spec.index('PROCEDURE FlightTrendSummary'):].strip().rstrip(';')
assert body.split('\nIS', 1)[0].strip() == spec
clean = re.sub(r'--[^\n]*', '', body)
assert not re.search(r'\b(INSERT|UPDATE|DELETE|MERGE|COMMIT|EXECUTE\s+IMMEDIATE)\b', clean, re.I)
assert set(re.findall(r'FROM (T_\w+)', clean)) == {'T_FINISHED_FLIGHTS'}

COLUMNS = ['FLIGHT_ID', 'FLIGHTDATE', 'FLIGHTNBR', 'REGISTRATION', 'FROM_AIRP', 'TO_AIRP', 'ETD', 'ETA', 'ATD', 'ATA', 'OPER_ID', 'PERMTYPE']
def row(i, day='2026-11-20', **kw):
    r = dict(FLIGHT_ID=i, FLIGHTDATE=day, FLIGHTNBR='TEST'+str(i), REGISTRATION='REG', FROM_AIRP='VVNB', TO_AIRP='VVTS', ETD='0800', ETA='1000', ATD=None, ATA=None, OPER_ID='HVN', PERMTYPE='LD')
    r.update(kw)
    return r

def literal(k, v):
    if v is None: return 'CAST(NULL AS ' + ('DATE' if k == 'FLIGHTDATE' else 'NUMBER' if k == 'FLIGHT_ID' else 'VARCHAR2(100)') + ')'
    if k == 'FLIGHTDATE': return "TO_DATE('" + v + "','YYYY-MM-DD" + (' HH24:MI:SS' if len(v) > 10 else '') + "')"
    if isinstance(v, int): return str(v)
    return "'" + v.replace("'", "''") + "'"

def fixture(rows):
    selects = ['SELECT ' + ','.join(literal(k, r[k]) + ' ' + k for k in COLUMNS) + ' FROM DUAL' for r in rows]
    if not selects: selects = ['SELECT ' + ','.join(literal(k, None)+' '+k for k in COLUMNS) + ' FROM DUAL WHERE 1=0']
    result = body.replace('FROM T_FINISHED_FLIGHTS F', 'FROM (' + '\nUNION ALL\n'.join(selects) + ') F')
    result = result.replace('F.ROWID', 'F.FLIGHT_ID')  # fixture has no physical ROWID; real-schema compile checks production SQL.
    return result.replace('TRUNC(CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE))', "DATE '2026-11-22'")

checks = 0
u, p, dsn = get_connection_info()
params = oracledb.ConnectParams(); params.parse_connect_string(dsn); params.set(tcp_connect_timeout=4, retry_count=0)
with oracledb.connect(user=u, password=p, params=params) as conn:
    conn.call_timeout = 30000
    with conn.cursor() as cursor:
        cursor.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n' + body + '\nBEGIN NULL; END;')
        def run(rows=(), code=None, **overrides):
            global checks
            args = dict(M='SUMMARY', F='2026-11-19', T='2026-11-21', P='DAY', C='YEAR', A='ALL', OP='ALL', PT='LD', S='CURRENT', DF='', DT='', PI=0, PS=100)
            args.update(overrides)
            try:
                with conn.cursor() as out:
                    cursor.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n' + fixture(rows) + '\nBEGIN FlightTrendSummary(:M,:F,:T,:P,:C,:A,:OP,:PT,:S,:DF,:DT,:PI,:PS,:O); END;', **args, O=out)
                    names = [c[0] for c in out.description]
                    result = [dict(zip(names, r)) for r in out.fetchall()]
                assert not code, ('Expected Oracle error', code)
                checks += 1
                return result
            except oracledb.DatabaseError as e:
                assert code and code in str(e), (overrides, str(e))
                checks += 1

        def counts(result, side='CURRENT'):
            return {r['ITEM_KEY']: r['FLIGHT_COUNT'] for r in result if r['ROW_KIND']=='DAY' and r['PERIOD_SIDE']==side}

        rows = [row(1), row(2, day='2026-11-20 23:59:59'), row(3, day='2025-11-20'), row(4, day='2026-11-22')]
        r = run(rows)
        assert counts(r) == {'2026-11-19':0, '2026-11-20':2, '2026-11-21':0}
        assert counts(r, 'COMPARE')['2025-11-20'] == 1
        assert sum(x['HAS_DATA'] for x in r if x['ROW_KIND']=='DAY') == 2
        assert sum(x['FLIGHT_COUNT'] for x in r if x['ROW_KIND']=='OPERATOR') == 3
        assert all(set(x)=={'ROW_KIND','PERIOD_SIDE','ITEM_KEY','ITEM_VALUE','FLIGHT_COUNT','HAS_DATA'} for x in r)
        assert sum(counts(run([row(1), row(1)])).values()) == 2  # explicit COUNT(*), no silent dedup
        assert sum(counts(run([row(1, ATD=None, ATA=None)])).values()) == 1  # archive is authoritative
        assert sum(counts(run([row(1, PERMTYPE='O/F')])).values()) == 0
        assert sum(counts(run([row(1, PERMTYPE=' o/f ')], PT='O/F')).values()) == 1
        assert sum(counts(run([row(1, PERMTYPE='O/F')], PT='ALL')).values()) == 1
        assert sum(counts(run(rows, A='VVNB')).values()) == 2
        assert sum(counts(run(rows, A='VVTS')).values()) == 2
        assert sum(counts(run(rows, A='VVDN')).values()) == 0
        assert sum(counts(run(rows, OP='VJC')).values()) == 0
        assert sum(counts(run([row(1, OPER_ID=' hvn ')], OP='HVN')).values()) == 1
        r = run([row(1, OPER_ID=None)])
        assert any(x['ROW_KIND']=='OPERATOR' and x['ITEM_KEY']=='(UNKNOWN)' for x in r)
        r = run(rows, C='PREVIOUS')
        meta = {x['ITEM_KEY']: x['ITEM_VALUE'] for x in r if x['ROW_KIND']=='META'}
        assert (meta['COMPARE_FROM'],meta['COMPARE_TO']) == ('2026-11-16','2026-11-18')
        for f,t,old_from,old_to in [('2025-02-28','2025-03-01','2024-02-28','2024-03-01'),('2024-02-28','2024-03-01','2023-02-28','2023-03-01'),('2024-02-29','2024-02-29','2023-02-28','2023-02-28')]:
            r = run(F=f,T=t); meta = {x['ITEM_KEY']:x['ITEM_VALUE'] for x in r if x['ROW_KIND']=='META'}
            assert (meta['COMPARE_FROM'],meta['COMPARE_TO']) == (old_from,old_to)
            assert len(counts(r,'COMPARE')) == (dt.date.fromisoformat(old_to)-dt.date.fromisoformat(old_from)).days+1
        r = run(F='',T=''); meta = {x['ITEM_KEY']:x['ITEM_VALUE'] for x in r if x['ROW_KIND']=='META'}
        assert (meta['FROM_DATE'],meta['TO_DATE']) == ('2026-10-23','2026-11-21')
        detail = run(rows, M='DETAIL', DF='2026-11-20', DT='2026-11-20', PS=1)
        assert len(detail)==1 and detail[0]['TOTAL_ROWS']==2 and detail[0]['FLIGHT_ID']==1
        detail = run(rows, M='DETAIL', DF='2026-11-20', DT='2026-11-20', PS=1, PI=1)
        assert detail[0]['FLIGHT_ID']==2
        assert not run(rows, M='DETAIL', DF='2026-11-19', DT='2026-11-19')
        assert len(run(rows, M='DETAIL', S='COMPARE', DF='2025-11-20', DT='2025-11-20'))==1
        for overrides in [dict(P='X'),dict(C='X'),dict(A="VVNB'"),dict(OP='<script>'),dict(PT='NO'),dict(M='X')]: run(code='ORA-20092',**overrides)
        for overrides in [dict(F='2026-02-30'),dict(F='20-11-2026')]: run(code='ORA-20091',**overrides)
        for overrides in [dict(F='2026-11-22'),dict(T='2026-11-22'),dict(F='2020-01-01'),dict(F='1900-01-01')]: run(code='ORA-20093',**overrides)
        for overrides in [dict(DF='2026-11-18', DT='2026-11-20'),dict(DF='',DT=''),dict(S='BAD'),dict(PI=-1),dict(PI=0.5),dict(PS=201)]: run(M='DETAIL',code='ORA-20094',**overrides)
        # Real source: only SELECT in a local procedure; never CREATE/REPLACE package.
        cursor.execute('SELECT LEAST(MAX(FLIGHTDATE), TRUNC(CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE))-1) FROM T_FINISHED_FLIGHTS')
        latest = cursor.fetchone()[0]
        if latest:
            start = time.monotonic()
            with conn.cursor() as out:
                cursor.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n'+body+'\nBEGIN FlightTrendSummary(P_FROM_DATE=>:F,P_TO_DATE=>:T,P_PERIOD=>\'DAY\',P_OUT_CURSOR=>:O); END;', F=(latest-dt.timedelta(days=6)).strftime('%Y-%m-%d'), T=latest.strftime('%Y-%m-%d'), O=out)
                real = out.fetchall()
            print('Read-only real-source 7-day query:',len(real),'summary rows;',round(time.monotonic()-start,2),'seconds.')
        print('PASS:', checks, 'Oracle fixture/filter/calendar/detail/error tests; anonymous compile; no DDL/DML/package deployment.')
