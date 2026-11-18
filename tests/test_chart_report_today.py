"""Read-only Oracle checks for A_TEST_SEARCH.ChartReport, no package DDL/DML."""
import datetime
import pathlib
import re
import sys
import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from db_config import get_connection_info

source = (ROOT / "Database/Oracle/20261118_A_TEST_SEARCH_ChartReport.sql").read_text(encoding="utf-8")
blocks = re.findall(r"/\*\s*(PROCEDURE ChartReport\b.*?)\*/", source, re.S)
assert len(blocks) == 2
body = blocks[1].strip()
assert not re.search(r"\b(INSERT|UPDATE|DELETE|COMMIT|EXECUTE\s+IMMEDIATE)\b", body, re.I)
query = re.sub(r"--[^\n]*", "", body).split("OPEN P_OUT_CURSOR FOR", 1)[1].split(";", 1)[0]
for name in ["V_DAY", "V_AIRPORT"]:
    query = re.sub(r"\b" + name + r"\b", ":" + name.lower(), query)
fixtures = """WITH T_DAY_FLIGHTS_GOINGON AS (
 SELECT DATE '2026-11-18' FLIGHTDATE, CAST(NULL AS VARCHAR2(10)) LETTER_TYPE,
        CAST(NULL AS VARCHAR2(10)) ATD, CAST(NULL AS VARCHAR2(10)) ATA, 'VVNB' FROM_AIRP, 'VVTS' TO_AIRP FROM DUAL
 UNION ALL SELECT DATE '2026-11-18'+0.5, 'DEP', '180700', ' ', 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'CNL', '180700', NULL, 'VVTS', 'VVNB' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', ' cnl ', NULL, NULL, 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'ARR', '180700', '180900', 'VVTS', 'VVDN' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18', 'ARR', NULL, '180900', 'ZGGG', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-17'+86399/86400, 'DEP', NULL, NULL, 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-19', 'CNL', NULL, NULL, 'VVNB', 'VVTS' FROM DUAL
 UNION ALL SELECT DATE '2026-11-18'+86399/86400, NULL, ' ', ' ', 'VVCR', 'VVNB' FROM DUAL
) """
user, password, dsn = get_connection_info()
with oracledb.connect(user=user, password=password, dsn=dsn, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 15000
    with connection.cursor() as cursor:
        cursor.execute("SELECT COLUMN_NAME, DATA_TYPE FROM USER_TAB_COLUMNS WHERE TABLE_NAME='T_DAY_FLIGHTS_GOINGON' "
                       "AND COLUMN_NAME IN ('FLIGHTDATE','LETTER_TYPE','ATD','ATA','FROM_AIRP','TO_AIRP')")
        columns = dict(cursor)
        assert len(columns) == 6 and columns["FLIGHTDATE"] == "DATE", columns
        declarations = "DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + body
        cursor.execute(declarations + "\nBEGIN NULL; END;")
        for airport, expected in [(None, (7, 1, 2, 2)), ("VVNB", (5, 1, 2, 2)),
                                  ("VVTS", (6, 1, 1, 2)), ("VVDN", (1, 0, 0, 0)), ("NONE", (0, 0, 0, 0))]:
            cursor.execute(fixtures + query, v_day=datetime.datetime(2026, 11, 18), v_airport=airport)
            row = cursor.fetchone()
            assert row == ("2026-11-18",) + expected, (airport, row)
        print("PASS: 5 synthetic aggregates, CNL priority, ATD/ATA, date boundaries, airport filter and empty data", flush=True)
        cursor.execute("SELECT TRUNC(SYSDATE) FROM DUAL")
        today = cursor.fetchone()[0]
        for airport in ["ALL", " vvnb "]:
            with connection.cursor() as output:
                cursor.execute(declarations + "\nBEGIN ChartReport(:airport,:output); END;", airport=airport, output=output)
                rows = output.fetchall()
                assert len(rows) == 1
                row = rows[0]
                assert row[0] == today.strftime("%Y-%m-%d")
                assert 0 <= row[2] + row[3] + row[4] <= row[1]
                normalized = airport.strip().upper()
                cursor.execute("SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON WHERE FLIGHTDATE>=:day AND FLIGHTDATE<:day+1 "
                               "AND (:a='ALL' OR UPPER(TRIM(FROM_AIRP))=:a OR UPPER(TRIM(TO_AIRP))=:a)", day=today, a=normalized)
                assert row[1] == cursor.fetchone()[0]
        print("PASS: actual table, local procedure compile and 2 current-day read-only calls; no package deployed", flush=True)
