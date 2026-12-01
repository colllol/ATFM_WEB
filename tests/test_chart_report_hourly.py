"""Read-only Oracle procedure fixtures: no schema DDL or flight-data writes."""
import datetime as dt
import pathlib
import re
import sys
import time
import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from db_config import get_connection_info

body = (ROOT / 'Database/Oracle/20261122_A_TEST_SEARCH_ChartReportHourly_body.sql').read_text(encoding='utf-8')
body = body[body.index('PROCEDURE ChartReportHourly'):]
spec = (ROOT / 'Database/Oracle/20261122_A_TEST_SEARCH_ChartReportHourly_declaration.sql').read_text(encoding='utf-8')
spec = spec[spec.index('PROCEDURE ChartReportHourly'):].strip().rstrip(';')
assert body.split('\nIS', 1)[0].strip() == spec
assert not re.search(r'\b(INSERT|UPDATE|DELETE|MERGE|COMMIT|EXECUTE\s+IMMEDIATE)\b', re.sub(r'--[^\n]*', '', body), re.I)
query = re.search(r'FOR G IN\s*\(\s*(SELECT G.ID,.*?\n    )\) LOOP', body, re.S)[1]
columns = ['ID', 'FLIGHT_ID', 'FLIGHTDATE', 'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP', 'PERMTYPE', 'LETTER_TYPE', 'ETD', 'ETA', 'ATD', 'ATA', 'ATDDATE', 'ATADATE']
checks = 0


def row(i, **kw):
    data = dict(ID=i, FLIGHT_ID=i*10, FLIGHTDATE='2026-11-20', FLIGHTNBR='TEST'+str(i), FROM_AIRP='VVNB', TO_AIRP='VVTS', PERMTYPE='LD', LETTER_TYPE='ARR', ETD='0800', ETA='1000', ATD='200805', ATA='201015', ATDDATE=None, ATADATE=None)
    data.update(kw)
    return data


def literal(name, value):
    if value is None:
        return 'CAST(NULL AS ' + ('DATE' if name == 'FLIGHTDATE' else 'NUMBER' if name in ['ID', 'FLIGHT_ID'] else 'VARCHAR2(50)') + ')'
    if name == 'FLIGHTDATE': return "DATE '" + value + "'"
    if isinstance(value, int): return str(value)
    return "'" + value.replace("'", "''") + "'"


def fixture_body(rows, cancellations=()):
    selects = ['SELECT ' + ', '.join(literal(c, r[c]) + ' ' + c for c in columns) + ' FROM DUAL' for r in rows]
    cancel = ["SELECT '" + d + "' FLIGHTDATE, '" + call + "' CALLSIGN, '" + dep + "' FROM_AIRP, '" + arr + "' TO_AIRP FROM DUAL" for d, call, dep, arr in cancellations]
    if not cancel: cancel = ['SELECT CAST(NULL AS VARCHAR2(50)) FLIGHTDATE, CAST(NULL AS VARCHAR2(50)) CALLSIGN, CAST(NULL AS VARCHAR2(50)) FROM_AIRP, CAST(NULL AS VARCHAR2(50)) TO_AIRP FROM DUAL WHERE 1=0']
    sql = 'WITH T_DAY_FLIGHTS_GOINGON AS (' + '\nUNION ALL\n'.join(selects) + '), T_FLIGHTCANCEL AS (' + '\nUNION ALL\n'.join(cancel) + ')\n' + query
    return body.replace(query, sql, 1)


u, p, dsn = get_connection_info()
params = oracledb.ConnectParams(); params.parse_connect_string(dsn); params.set(tcp_connect_timeout=4, retry_count=0)
with oracledb.connect(user=u, password=p, params=params) as conn:
    conn.call_timeout = 30000
    with conn.cursor() as cursor:
        cursor.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n' + body + '\nBEGIN NULL; END;')

        def run(rows, mode='ETD_ETA', airport='ALL', perm='LD', day='2026-11-20', cancellations=(), clock=None):
            nonlocal_body = fixture_body(rows, cancellations)
            if clock:
                nonlocal_body = nonlocal_body.replace('CAST(SYS_EXTRACT_UTC(SYSTIMESTAMP) AS DATE)', "TO_DATE('" + clock + "','YYYY-MM-DD HH24:MI:SS')", 1)
            with conn.cursor() as out:
                cursor.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n' + nonlocal_body + '\nBEGIN ChartReportHourly(:A,:P,:M,:D,:O); END;', A=airport, P=perm, M=mode, D=day, O=out)
                names = [c[0] for c in out.description]
                result = [dict(zip(names, r)) for r in out.fetchall()]
            assert len(result) == 24 and [r['HOUR_NO'] for r in result] == list(range(24))
            assert all(r['TOTAL'] == r['DEPARTURES'] + r['ARRIVALS'] for r in result)
            return result

        def check(rows, dep, arr, **kw):
            global checks
            result = run(rows, **kw)
            actual_dep = {r['HOUR_NO']: r['DEPARTURES'] for r in result if r['DEPARTURES']}
            actual_arr = {r['HOUR_NO']: r['ARRIVALS'] for r in result if r['ARRIVALS']}
            assert (actual_dep, actual_arr) == (dep, arr), (rows, kw, actual_dep, actual_arr, dep, arr)
            checks += 1
            return result

        check([row(1)], {8: 1}, {10: 1})
        check([row(1)], {8: 1}, {10: 1}, mode='ATD_ATA')
        check([row(1)], {8: 1}, {}, airport='VVNB')
        check([row(1)], {}, {10: 1}, airport='VVTS')
        check([row(1)], {}, {}, airport='VVDN')
        check([row(1, TO_AIRP='ZGGG')], {8: 1}, {})
        check([row(1, FROM_AIRP='ZGGG')], {}, {10: 1})
        check([row(1, FROM_AIRP='ZGGG', TO_AIRP='VTBS')], {}, {})
        check([row(1, LETTER_TYPE=' cnl ')], {}, {})
        check([row(1)], {}, {}, cancellations=[('20-Nov-26', 'TEST1', 'VVNB', 'VVTS')])
        check([row(1, PERMTYPE='O/F')], {}, {})
        check([row(1, PERMTYPE=' o/f ')], {8: 1}, {10: 1}, perm='O/F')
        check([row(1, FLIGHTDATE='2026-11-19', ETD='2330', ETA='0130+', ATD='192335', ATA='200140')], {}, {1: 1})
        check([row(1, FLIGHTDATE='2026-11-19', ETD='2330', ETA='0130+', ATD='192335', ATA='200140')], {}, {1: 1}, mode='ATD_ATA')
        check([row(1, ETD='2330', ETA='0130+')], {23: 1}, {})
        check([row(1, ETD='2330', ETA='0130')], {23: 1}, {})
        check([row(1, ETD='200900', ETA='201100')], {9: 1}, {11: 1})
        check([row(1, FLIGHTDATE='2026-10-31', ETD='2330', ETA='010130')], {}, {1: 1}, day='2026-11-01')
        check([row(1, FLIGHTDATE='2026-12-31', ETD='2330', ETA='010130')], {}, {1: 1}, day='2027-01-01', clock='2027-01-02 00:00:00')
        check([row(1, FLIGHTDATE='2024-02-29', ETD='2330', ETA='010130')], {}, {1: 1}, day='2024-03-01')
        check([row(1, ETD=None, ETA='1100', ATD=None, ATA='201115')], {}, {11: 1})
        check([row(1, ETD='0800', ETA='1100', ATD=None, ATA='201115')], {}, {11: 1}, mode='ATD_ATA')
        result = check([row(1, ETD='2460', ETA='1200')], {}, {12: 1})
        assert result[0]['INVALID_COUNT'] == 1
        check([row(1, ETA='BAD')], {8: 1}, {})
        check([row(1, ATD='0830', ATDDATE='200830', ATA='1100', ATADATE='201100')], {8: 1}, {11: 1}, mode='ATD_ATA')
        result = check([row(1, ATD='0900', ATDDATE='200930', ATA='201200')], {}, {12: 1}, mode='ATD_ATA')
        assert result[0]['CONFLICT_COUNT'] == 1
        check([row(1, ATA='201015', ATADATE='211015')], {8: 1}, {10: 1}, mode='ATD_ATA')
        check([row(1, FLIGHTDATE='2026-11-19', ATD='2300', ATA='0100')], {}, {1: 1}, mode='ATD_ATA')
        check([row(1, ATD='201100', ATA='201000')], {11: 1}, {}, mode='ATD_ATA')
        check([row(1, FLIGHTDATE='2026-11-18', ETD='2300', ETA='0100+2')], {}, {1: 1})
        result = check([row(1), row(2, FLIGHT_ID=10, FLIGHTNBR='TEST1')], {8: 1}, {10: 1})
        assert result[0]['DUPLICATE_ROWS'] == 1
        check([row(1), row(2, FLIGHT_ID=10, FLIGHTNBR='TEST1', ETD='0830')], {8: 1}, {10: 1})
        result = check([row(1), row(2, FLIGHT_ID=10, FLIGHTNBR='TEST1', ETD='0900')], {}, {10: 1})
        assert result[0]['CONFLICT_COUNT'] == 1
        check([row(1, ETA=None), row(2, FLIGHT_ID=10, FLIGHTNBR='TEST1')], {8: 1}, {10: 1})
        result = check([row(1, FLIGHTDATE='2026-10-20'), row(2, FLIGHTDATE='2026-10-20', FLIGHT_ID=10, FLIGHTNBR='TEST1')], {}, {})
        assert result[0]['DUPLICATE_ROWS'] == 0
        check([row(1, FLIGHT_ID=None), row(2, FLIGHT_ID=None)], {8: 2}, {10: 2})
        check([row(1, ETD='0859'), row(2, ETD='0900')], {8: 1, 9: 1}, {10: 2})
        result = check([row(1, ATD='201300', ATA='201500')], {}, {}, mode='ATD_ATA', clock='2026-11-20 12:30:00')
        assert result[0]['INVALID_COUNT'] == 2
        assert [r['HOUR_STATE'] for r in result] == ['CLOSED']*12 + ['CURRENT'] + ['FUTURE']*11
        for params_bad in [dict(mode='X'), dict(perm='X'), dict(airport='ZGGG'), dict(day='20-11-2026')]:
            try: run([row(1)], **params_bad)
            except oracledb.DatabaseError as e: assert 'ORA-2008' in str(e)
            else: raise AssertionError(params_bad)
            checks += 1
        with conn.cursor() as out:
            start = time.monotonic()
            cursor.execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n' + body + "\nBEGIN ChartReportHourly('ALL','LD','ETD_ETA','',:O); END;", O=out)
            assert len(out.fetchall()) == 24
            print('PASS:', checks, 'Oracle fixture/filter/format/dedup/cross-day cases; current-day read:', round(time.monotonic()-start, 2), 'seconds. No package deployed or DML.', flush=True)
