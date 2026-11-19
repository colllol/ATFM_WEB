"""Validate real movement counts on Oracle using SELECT/local procedures only."""
import datetime
import pathlib
import re
import sys
import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from db_config import get_connection_info

source = (ROOT / "Database/Oracle/20261118_A_TEST_SEARCH_ChartReportAirports.sql").read_text(encoding="utf-8")
body = re.findall(r"/\*\s*(PROCEDURE ChartReportAirports\b.*?)\*/", source, re.S)[1].strip()
assert not re.search(r"\b(INSERT|UPDATE|DELETE|COMMIT|EXECUTE\s+IMMEDIATE)\b", body, re.I)
query = body.split("OPEN P_OUT_CURSOR FOR", 1)[1].split(";", 1)[0]
for key in ["V_DAY", "V_AIRPORT"]:
    query = re.sub(r"\b" + key + r"\b", ":" + key.lower(), query)
fixtures = """WITH RAW_FLIGHTS AS (
 SELECT DATE '2026-11-18' FLIGHTDATE, 'LD' PERMTYPE, CAST(NULL AS VARCHAR2(10)) LETTER_TYPE,
        CAST(NULL AS VARCHAR2(10)) ATD, CAST(NULL AS VARCHAR2(10)) ATA, 'VVNB' FROM_AIRP, 'VVTS' TO_AIRP FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', 'DEP', '180700', NULL, 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', 'ARR', NULL, '180900', 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', 'ARR', '180700', '180900', 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', 'CNL', '180700', '180900', 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', ' cnl ', '180700', NULL, 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', 'DEP', '180700', NULL, 'VVNB', 'ZGGG' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', 'ARR', NULL, '180900', 'ZGGG', 'VVNB' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', 'ARR', '180700', '180900', 'ZGGG', 'VTBS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'O/F', 'ARR', '180700', '180900', 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', NULL, NULL, '180900', NULL, 'VVNB' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', NULL, '180700', NULL, 'VVTS', NULL FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'LD', 'CNL', NULL, NULL, 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-17'+86399/86400, 'LD', 'ARR', '170700', '170900', 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-19', 'LD', 'ARR', '190700', '190900', 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18'+86399/86400, 'LD', 'ARR', '182000', '182359', 'VVCR', 'VVNB' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', ' ld ', NULL, ' ', '180900', ' vvts ', ' vvnb ' FROM DUAL
), T_DAY_FLIGHTS_GOINGON AS (
 SELECT F.*, 'TEST' || ROWNUM FLIGHTNBR FROM RAW_FLIGHTS F
), T_FLIGHTCANCEL AS (
 SELECT CAST(NULL AS VARCHAR2(20)) FLIGHTDATE, CAST(NULL AS VARCHAR2(20)) CALLSIGN,
        CAST(NULL AS VARCHAR2(10)) FROM_AIRP, CAST(NULL AS VARCHAR2(10)) TO_AIRP
 FROM DUAL WHERE 1=0
), SOURCE_ROWS AS"""
synthetic = query.replace("WITH SOURCE_ROWS AS", fixtures, 1)
assert synthetic != query
user, password, dsn = get_connection_info()
with oracledb.connect(user=user, password=password, dsn=dsn, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 15000
    with connection.cursor() as cursor:
        declarations = "DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + body
        cursor.execute(declarations + "\nBEGIN NULL; END;")
        expected = [("VVNB", 3, 4, 7), ("VVTS", 1, 2, 3), ("VVCR", 1, 0, 1)]
        for airport in [None, "VVNB", "VVTS", "VVCR", "NONE"]:
            cursor.execute(synthetic, v_day=datetime.datetime(2026, 11, 18), v_airport=airport)
            assert cursor.fetchall() == [row for row in expected if airport is None or row[0] == airport], airport
        print("PASS: 17 fixtures/5 filters: actual side only, domestic in-progress, CNL priority, LD, whitespace and day boundaries", flush=True)
        for airport in ["ALL", " vvnb "]:
            with connection.cursor() as output:
                cursor.execute(declarations + "\nBEGIN ChartReportAirports(:airport,:output); END;", airport=airport, output=output)
                actual = output.fetchall()
                assert all(row[1] + row[2] == row[3] and row[3] > 0 for row in actual)
                assert len({row[0] for row in actual}) == len(actual)
                selected = None if airport == "ALL" else airport.strip().upper()
                totals = []
                for time, side in [("ATD", "FROM_AIRP"), ("ATA", "TO_AIRP")]:
                    cursor.execute("SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON G WHERE FLIGHTDATE>=TRUNC(SYSDATE) "
                                   "AND FLIGHTDATE<TRUNC(SYSDATE)+1 AND UPPER(TRIM(PERMTYPE))='LD' "
                                   "AND NOT EXISTS (SELECT 1 FROM T_FLIGHTCANCEL B "
                                   "WHERE B.FLIGHTDATE=TO_CHAR(G.FLIGHTDATE,'DD-Mon-YY') AND B.CALLSIGN=G.FLIGHTNBR "
                                   "AND B.FROM_AIRP=G.FROM_AIRP AND B.TO_AIRP=G.TO_AIRP) "
                                   "AND NVL(UPPER(TRIM(LETTER_TYPE)),'-')<>'CNL' AND TRIM(" + time + ") IS NOT NULL "
                                   "AND UPPER(TRIM(" + side + ")) LIKE 'VV%' "
                                   "AND (:airport IS NULL OR UPPER(TRIM(" + side + "))=:airport)", airport=selected)
                    totals.append(cursor.fetchone()[0])
                assert sum(row[1] for row in actual) == totals[0]
                assert sum(row[2] for row in actual) == totals[1]
        print("PASS: local procedure compile and 2 live read-only reconciliations; no package deployed", flush=True)
