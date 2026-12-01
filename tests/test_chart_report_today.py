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
for name in ["V_DAY", "V_AIRPORT", "V_PERMTYPE"]:
    query = re.sub(r"\b" + name + r"\b", ":" + name.lower(), query)
# offset, seconds, type, letter, ATD, ATA, FROM, TO, expected category.
# Expected categories are explicit fixtures, not a second copy of the SQL CASE.
rows = [
    (0, 0, "LD", None, None, None, "VVNB", "VVTS", "INCOMPLETE"),
    (0, 0, "LD", "FPL", None, None, "VVNB", "VVTS", "INCOMPLETE"),
    (0, 43200, "LD", "DEP", "180700", " ", "VVNB", "VVTS", "INCOMPLETE"),
    (0, 0, "LD", "ARR", "180700", "180900", "VVNB", "VVTS", "COMPLETED"),
    (0, 0, "LD", "ARR", None, "180900", "VVNB", "VVTS", "INCOMPLETE"),
    (0, 0, "LD", "DEP", "180700", None, "VVNB", "ZGGG", "COMPLETED"),
    (0, 0, "LD", "ARR", None, "180900", "VVNB", "ZGGG", "INCOMPLETE"),
    (0, 0, "LD", "ARR", None, "180900", "ZGGG", "VVTS", "COMPLETED"),
    (0, 0, "LD", "DEP", "180700", None, "ZGGG", "VVTS", "INCOMPLETE"),
    (0, 0, "LD", None, None, "180900", "ZGGG", "VVTS", "COMPLETED"),
    (0, 0, "LD", "CNL", "180700", "180900", "VVNB", "VVTS", "CANCELLED"),
    (0, 0, "LD", " cnl ", "180700", None, "VVNB", "ZGGG", "CANCELLED"),
    (0, 0, "LD", "CNL", None, None, "VVNB", "VVTS", "CANCELLED"),
    (0, 0, "LD", None, "180700", "180900", None, "VVTS", "INCOMPLETE"),
    (0, 0, "LD", None, "180700", "180900", "VVNB", None, "INCOMPLETE"),
    (0, 0, "LD", "ARR", "180700", "180900", "ZGGG", "VTBS", "INCOMPLETE"),
    (0, 0, " ld ", " arr ", "180700", "180900", " vvts ", " vvdn ", "COMPLETED"),
    (-1, 86399, "LD", "ARR", "170700", "170900", "VVNB", "VVTS", "COMPLETED"),
    (1, 0, "LD", "CNL", None, None, "VVNB", "VVTS", "CANCELLED"),
    (0, 86399, "LD", "ARR", None, "182359", "ZGGG", "VVTS", "COMPLETED"),
    (0, 0, "O/F", "DEP", "180700", None, "VVNB", "ZGGG", "COMPLETED"),
    (0, 0, "O/F", "ARR", None, "180900", "ZGGG", "VVTS", "COMPLETED"),
    (0, 0, "O/F", "ARR", "180700", "180900", "ZGGG", "VTBS", "INCOMPLETE"),
    (0, 0, "O/F", "CNL", "180700", "180900", "VVNB", "ZGGG", "CANCELLED"),
    (0, 0, " o/f ", "FPL", None, None, "ZGGG", "VTBS", "INCOMPLETE"),
    (0, 0, "OTHER", "ARR", "180700", "180900", "VVNB", "VVTS", "COMPLETED"),
    (0, 0, None, "ARR", "180700", "180900", "VVNB", "VVTS", "COMPLETED"),
]


def literal(value):
    return "CAST(NULL AS VARCHAR2(20))" if value is None else "'" + value.replace("'", "''") + "'"


selects = []
names = ["PERMTYPE", "LETTER_TYPE", "ATD", "ATA", "FROM_AIRP", "TO_AIRP"]
for row in rows:
    selects.append("SELECT DATE '2026-11-18' + (" + str(row[0]) + ") + " + str(row[1]) + "/86400 FLIGHTDATE, "
                   + ", ".join(literal(value) + " " + name for name, value in zip(names, row[2:8])) + " FROM DUAL")
fixtures = "WITH RAW_FLIGHTS AS (\n" + "\nUNION ALL\n".join(selects) + """
), T_DAY_FLIGHTS_GOINGON AS (
 SELECT F.*, 'TEST' || ROWNUM FLIGHTNBR FROM RAW_FLIGHTS F
), T_FLIGHTCANCEL AS (
 SELECT CAST(NULL AS VARCHAR2(20)) FLIGHTDATE, CAST(NULL AS VARCHAR2(20)) CALLSIGN,
        CAST(NULL AS VARCHAR2(10)) FROM_AIRP, CAST(NULL AS VARCHAR2(10)) TO_AIRP
 FROM DUAL WHERE 1=0
), FLIGHT_STATES AS"""
synthetic = query.replace("WITH FLIGHT_STATES AS", fixtures, 1)
assert synthetic != query
user, password, dsn = get_connection_info()
with oracledb.connect(user=user, password=password, dsn=dsn, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 15000
    with connection.cursor() as cursor:
        cursor.execute("SELECT COLUMN_NAME, DATA_TYPE FROM USER_TAB_COLUMNS WHERE TABLE_NAME='T_DAY_FLIGHTS_GOINGON' "
                       "AND COLUMN_NAME IN ('FLIGHTDATE','PERMTYPE','LETTER_TYPE','ATD','ATA','FROM_AIRP','TO_AIRP')")
        columns = dict(cursor)
        assert len(columns) == 7 and columns["FLIGHTDATE"] == "DATE", columns
        declarations = "DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + body
        cursor.execute(declarations + "\nBEGIN NULL; END;")
        for perm_type in ["LD", "O/F"]:
            for airport in [None, "VVNB", "VVTS", "VVDN", "NONE"]:
                selected = [r for r in rows if r[0] == 0 and (r[2] or "").strip().upper() == perm_type
                            and (airport is None or airport in [(r[6] or "").strip().upper(), (r[7] or "").strip().upper()])]
                expected = tuple([len(selected)] + [sum(r[8] == state for r in selected)
                                                   for state in ["COMPLETED", "INCOMPLETE", "CANCELLED"]])
                cursor.execute(synthetic, v_day=datetime.datetime(2026, 11, 18), v_airport=airport, v_permtype=perm_type)
                row = cursor.fetchone()
                assert row == ("2026-11-18", perm_type) + expected, (airport, perm_type, row, expected)
                assert sum(row[3:]) == row[2]
        print("PASS: 27 flight fixtures across 10 aggregates; three route rules, CNL priority, FPL/no FPL, missing airports, LD/O/F and day boundaries", flush=True)
        cursor.execute("SELECT TRUNC(SYSDATE) FROM DUAL")
        today = cursor.fetchone()[0]
        for airport, perm_type in [("ALL", "LD"), (" vvnb ", " ld "), ("ALL", "O/F"), ("VVTS", " o/f ")]:
            with connection.cursor() as output:
                cursor.execute(declarations + "\nBEGIN ChartReport(:airport,:perm_type,:output); END;",
                               airport=airport, perm_type=perm_type, output=output)
                rows = output.fetchall()
                assert len(rows) == 1
                row = rows[0]
                assert row[0] == today.strftime("%Y-%m-%d")
                assert row[1] == perm_type.strip().upper()
                assert row[3] + row[4] + row[5] == row[2]
                normalized = airport.strip().upper()
                cursor.execute("SELECT COUNT(*) FROM T_DAY_FLIGHTS_GOINGON G WHERE FLIGHTDATE>=:day AND FLIGHTDATE<:day+1 "
                               "AND NOT EXISTS (SELECT 1 FROM T_FLIGHTCANCEL B "
                               "WHERE B.FLIGHTDATE=TO_CHAR(G.FLIGHTDATE,'DD-Mon-YY') AND B.CALLSIGN=G.FLIGHTNBR "
                               "AND B.FROM_AIRP=G.FROM_AIRP AND B.TO_AIRP=G.TO_AIRP) "
                               "AND UPPER(TRIM(PERMTYPE))=:p "
                               "AND (:a='ALL' OR UPPER(TRIM(FROM_AIRP))=:a OR UPPER(TRIM(TO_AIRP))=:a)",
                               day=today, a=normalized, p=perm_type.strip().upper())
                assert row[2] == cursor.fetchone()[0]
        with connection.cursor() as output:
            cursor.execute(declarations + "\nBEGIN ChartReport(P_AIRPORT=>'ALL',P_OUT_CURSOR=>:output); END;", output=output)
            assert output.fetchone()[1] == "LD"
        with connection.cursor() as output:
            try:
                cursor.execute(declarations + "\nBEGIN ChartReport('ALL','OTHER',:output); END;", output=output)
            except oracledb.DatabaseError as exc:
                assert "ORA-20063" in str(exc), str(exc)
            else:
                raise AssertionError("Invalid PERMTYPE was accepted")
        print("PASS: actual table, local compile, 4 current-day calls, default LD and invalid filter; no package deployed", flush=True)
