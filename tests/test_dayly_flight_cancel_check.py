"""Read-only Oracle validation; no package creation and no database DML."""
import datetime
import pathlib
import re
import sys

import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from db_config import get_connection_info

source = (ROOT / "Database/Oracle/20261118_A_TEST_SEARCH_CheckExitFlight.sql").read_text(encoding="utf-8")
blocks = re.findall(r"/\*\s*(PROCEDURE CheckExitFlight\b.*?)\*/", source, re.S)
assert len(blocks) == 2
body = blocks[1].strip()
assert not re.search(r"\b(INSERT|UPDATE|DELETE|COMMIT|EXECUTE\s+IMMEDIATE)\b", body, re.I)
declarations = "DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + body
query = re.sub(r"--[^\n]*", "", body).split("OPEN P_OUT_CURSOR FOR", 1)[1].split(";", 1)[0]
for name in ["P_CALLSIGN", "P_FROM_AIRP", "P_TO_AIRP", "V_FLIGHTDATE"]:
    query = re.sub(r"\b" + name + r"\b", ":" + name.lower(), query)
fixtures = """WITH T_FLIGHTCANCEL AS (
    SELECT :callsign CALLSIGN, :flightdate FLIGHTDATE,
           :from_airp FROM_AIRP, :to_airp TO_AIRP
    FROM DUAL WHERE :has_row = 1
) """
user, password, dsn = get_connection_info()
with oracledb.connect(user=user, password=password, dsn=dsn, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 15000
    with connection.cursor() as cursor:
        cursor.execute("SELECT COLUMN_NAME, DATA_TYPE FROM USER_TAB_COLUMNS WHERE TABLE_NAME='T_FLIGHTCANCEL' "
                       "AND COLUMN_NAME IN ('CALLSIGN','FLIGHTDATE','FROM_AIRP','TO_AIRP')")
        columns = dict(cursor)
        assert len(columns) == 4 and columns["FLIGHTDATE"] == "VARCHAR2", columns
        cursor.execute("ALTER SESSION SET NLS_DATE_FORMAT='YYYY/MM/DD' NLS_DATE_LANGUAGE='FRENCH'")
        cursor.execute(declarations + "\nBEGIN NULL; END;")
        print("PASS: actual table columns and local procedure compile (no package changes)", flush=True)
        cases = [({}, 1), ({"has_row": 0}, 0), ({"callsign": "OTHER"}, 0),
                 ({"from_airp": "VVTS"}, 0), ({"to_airp": "VVNB"}, 0),
                 ({"flightdate": "17-Nov-26"}, 0), ({"flightdate": "19-Nov-26"}, 0),
                 ({"flightdate": None}, 0), ({"flightdate": "INVALID"}, 0),
                 ({"flightdate": "31-Nov-26"}, 0)]
        for text in ["18-Nov-26", "18-NOV-2026", "18/11/2026", "18-11-2026", "2026-11-18", "2026/11/18", " 18-nov-26 "]:
            cases.append(({"flightdate": text}, 1))
        for text in ["7-Jan-26", "07-JAN-2026", "07/01/2026", "7/1/2026", "2026-01-07", "2026/1/7"]:
            cases.append(({"flightdate": text, "v_flightdate": datetime.datetime(2026, 1, 7)}, 1))
        for text in ["07-Jan-06", "07-JAN-2006", "07/01/2006", "2006-01-07"]:
            cases.append(({"flightdate": text, "v_flightdate": datetime.datetime(2006, 1, 7)}, 1))
        for changes, expected in cases:
            binds = dict(callsign=" hvn7203 ", flightdate="18-Nov-26",
                         from_airp=" vvnb ", to_airp=" vvts ", has_row=1,
                         p_callsign="HVN7203", p_from_airp="VVNB", p_to_airp="VVTS",
                         v_flightdate=datetime.datetime(2026, 11, 18))
            binds.update(changes)
            cursor.execute(fixtures + query, binds)
            assert cursor.fetchall() == [(expected,)], changes
        print("PASS:", len(cases), "synthetic Oracle cases, all keys, text date formats and invalid stored dates", flush=True)
        cursor.execute("SELECT CALLSIGN, "
                       "TO_CHAR(TO_DATE(TRIM(FLIGHTDATE),'DD-MON-RR','NLS_DATE_LANGUAGE=English'),'YYYY-MM-DD'), "
                       "FROM_AIRP, TO_AIRP FROM T_FLIGHTCANCEL WHERE ROWNUM=1")
        actual = cursor.fetchone()
        assert actual and all(actual), "Need one existing row for the positive read-only check"
        with connection.cursor() as out_cursor:
            cursor.execute(declarations + "\nBEGIN CheckExitFlight(:c,:d,:f,:t,:o); END;",
                           c=actual[0], d=actual[1], f=actual[2], t=actual[3], o=out_cursor)
            assert out_cursor.fetchall() == [(1,)]
        with connection.cursor() as out_cursor:
            cursor.execute(declarations + "\nBEGIN CheckExitFlight(:c,:d,:f,:t,:o); END;",
                           c="__ATFM_PREFLIGHT_TEST__", d="2026-11-18", f="VVNB", t="VVTS", o=out_cursor)
            assert out_cursor.fetchall() == [(0,)]
        for date, error in [("2026-02-29", "ORA-20062"), ("18-11-2026", "ORA-20062"), (None, "ORA-20061")]:
            with connection.cursor() as out_cursor:
                try:
                    cursor.execute(declarations + "\nBEGIN CheckExitFlight(:c,:d,:f,:t,:o); END;",
                                   c="HVN7203", d=date, f="VVNB", t="VVTS", o=out_cursor)
                except oracledb.DatabaseError as exc:
                    assert error in str(exc), str(exc)
                else:
                    raise AssertionError("Invalid date was accepted: " + str(date))
        for key in ["c", "f", "t"]:
            with connection.cursor() as out_cursor:
                binds = dict(c="HVN7203", d="2026-11-18", f="VVNB", t="VVTS", o=out_cursor)
                binds[key] = " "
                try:
                    cursor.execute(declarations + "\nBEGIN CheckExitFlight(:c,:d,:f,:t,:o); END;", binds)
                except oracledb.DatabaseError as exc:
                    assert "ORA-20061" in str(exc), str(exc)
                else:
                    raise AssertionError("Missing flight key was accepted: " + key)
        print("PASS: real read-only call, explicit date format and invalid-input errors", flush=True)
