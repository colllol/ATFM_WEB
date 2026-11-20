"""Validate audit logic and history SELECT without creating objects or writing data."""
import datetime as dt
import pathlib
import re
import sys

import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from db_config import get_connection_info

ddl = (ROOT / "Database/Oracle/20261119_T_FINISHED_FLIGHT_HISTORY.sql").read_text(encoding="utf-8")
api = (ROOT / "Database/Oracle/20261119_A_TEST_SEARCH_ListHistoryFinishedFlight.sql").read_text(encoding="utf-8")
trigger = re.search(r"CREATE OR REPLACE TRIGGER TRG_FINISHED_FLIGHT_HISTORY\b.*?\n/\n", ddl, re.S)[0]
assert "AFTER INSERT OR UPDATE ON T_FINISHED_FLIGHTS" in trigger
assert "FOR EACH ROW\nDISABLE\nDECLARE" in trigger
assert not re.search(r"\b(COMMIT|ROLLBACK|AUTONOMOUS_TRANSACTION)\b", trigger, re.I)
assert "WHEN OTHERS" not in trigger, "Do not swallow audit errors"
assert "UPDATE T_FINISHED_FLIGHTS" not in trigger, "No source-row recursion"
assert "L_CHANGE_DETAIL IS NULL THEN RETURN" in trigger, "Ignore business no-op"
assert "UPDATING('LASTUSER')" in trigger, "Do not attribute SQL/job edits to a stale LASTUSER"
assert "IF INSERTING OR UPDATING('LASTUSER')" in trigger
assert "L_OLD_FLIGHT_ID := :NEW.FLIGHT_ID" in trigger, "INSERT compatible with old ID NOT NULL"
assert "ALTER TRIGGER T_FINISHED_FLIGHTS_HIS" not in ddl, "Existing disabled trigger untouched"
assert ddl.index("AND STATUS = 'VALID'") < ddl.index("ALTER TRIGGER TRG_FINISHED_FLIGHT_HISTORY ENABLE")
calls = re.findall(r"APPEND_CHANGE\('([^']+)',[^\n]*?:OLD\.([A-Z_]+)[^\n]*?:NEW\.([A-Z_]+)", trigger)
assert len(calls) == 30 and all(old == new for _, old, new in calls)
assert len({old for _, old, _ in calls}) == 30
spec, body = [part.strip() for part in re.findall(r"/\*\s*(PROCEDURE ListHistoryFinishedFlight\b.*?)\*/", api, re.S)]
assert spec.split(")")[0] == body.split(")")[0]
assert "DBMS_LOB.SUBSTR" not in body and "H.CHANGE_DETAIL" in body
assert not re.search(r"\b(INSERT|UPDATE|DELETE|COMMIT|EXECUTE\s+IMMEDIATE)\b", body, re.I)
assert "ORDER BY H.ACTION_DATE DESC, H.HISTORY_ID DESC" in body

# Reuse the exact trigger declarations/field comparisons/actor logic in a LOCAL
# procedure. Replace only :OLD/:NEW, the trigger predicate and the final INSERT
# with output captures. No CREATE TRIGGER/INSERT/UPDATE is executed by this test.
logic = trigger.split("DECLARE\n", 1)[1].split("    INSERT INTO T_FINISHED_FLIGHT_HISTORY", 1)[0]
logic = logic.replace(":OLD.", "R_OLD.").replace(":NEW.", "R_NEW.")
logic = logic.replace("UPDATING('LASTUSER')", "P_LASTUSER_UPDATED = 1")
logic = logic.replace("INSERTING", "P_INSERTING = 1")
logic += "\n    P_DETAIL := L_CHANGE_DETAIL;\n    P_USER := L_ACTION_USER;\n    P_ACTION := L_ACTION_TYPE;\n    P_OLD_ID := L_OLD_FLIGHT_ID;\nEND AUDIT_ROW;\n"
local_audit = """PROCEDURE AUDIT_ROW(
 R_OLD IN T_FINISHED_FLIGHTS%ROWTYPE, R_NEW IN T_FINISHED_FLIGHTS%ROWTYPE,
 P_LASTUSER_UPDATED IN NUMBER, P_INSERTING IN NUMBER, P_DETAIL OUT CLOB,
 P_USER OUT VARCHAR2, P_ACTION OUT VARCHAR2, P_OLD_ID OUT NUMBER) IS
""" + logic
assert not re.search(r"\b(INSERT\s+INTO|UPDATE\s+T_|DELETE\s+FROM|EXECUTE\s+IMMEDIATE)\b", local_audit, re.I)

if "--offline" in sys.argv:
    print("PASS: static INSERT/UPDATE trigger safety, 30 fields, transaction, actor, old ID and cursor contract checks; no connection made")
    raise SystemExit(0)

user, password, dsn = get_connection_info()
with oracledb.connect(user=user, password=password, dsn=dsn, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 20000
    with connection.cursor() as cursor:
        cursor.execute("SELECT COLUMN_NAME, DATA_TYPE, NULLABLE FROM USER_TAB_COLUMNS "
                       "WHERE TABLE_NAME='T_FINISHED_FLIGHTS' ORDER BY COLUMN_ID")
        columns = {name: (kind, nullable) for name, kind, nullable in cursor.fetchall()}
        assert set(columns) - {"LASTUSER", "LASTMODIFY"} == {col for _, col, _ in calls}, "Every business column tracked"
        cursor.execute("SELECT COALESCE(TRIM(SYS_CONTEXT('USERENV','CLIENT_IDENTIFIER')), "
                       "SYS_CONTEXT('USERENV','SESSION_USER')) FROM DUAL")
        fallback_user = cursor.fetchone()[0]
        cursor.execute("ALTER SESSION SET NLS_NUMERIC_CHARACTERS=',.'")
        def text(value):
            return value.read() if hasattr(value, "read") else value

        def audit(old_values=None, new_values=None, user_updated=True, inserting=False, with_context=False):
            old_values = old_values or {}
            new_values = new_values or {}
            binds = {"lastuser_updated": 1 if user_updated else 0, "inserting": 1 if inserting else 0}
            assignments = [
                "R0.FLIGHT_ID := 501;", "R0.FLIGHTNBR := 'HVN7203';",
                "R0.FLIGHTDATE := DATE '2026-11-19';", "R0.ISACCEPTED := 1;",
                "R0.LASTUSER := 'OLDUSER';",
            ]
            for index, (column, value) in enumerate(old_values.items()):
                assignments.append("R0." + column + " := :old_" + str(index) + ";")
                binds["old_" + str(index)] = value
            assignments.append("R1 := R0;")
            if inserting:
                # Oracle :OLD fields are NULL for an INSERT.
                assignments.extend("R0." + column + " := NULL;" for column in columns)
            if user_updated:
                assignments.append("R1.LASTUSER := 'USER1';")
            for index, (column, value) in enumerate(new_values.items()):
                assignments.append("R1." + column + " := :new_" + str(index) + ";")
                binds["new_" + str(index)] = value
            out_detail = cursor.var(oracledb.DB_TYPE_CLOB)
            out_user = cursor.var(str, size=400)
            out_action = cursor.var(str, size=10)
            out_old_id = cursor.var(oracledb.DB_TYPE_NUMBER)
            binds.update(detail=out_detail, action_user=out_user, action=out_action, old_id=out_old_id)
            cursor.execute("DECLARE R0 T_FINISHED_FLIGHTS%ROWTYPE; R1 T_FINISHED_FLIGHTS%ROWTYPE;\n"
                           + local_audit + "\nBEGIN\n" + "\n".join(assignments)
                           + "\nAUDIT_ROW(R0, R1, :lastuser_updated, :inserting, :detail, :action_user, :action, :old_id);\nEND;", binds)
            result = (text(out_detail.getvalue()), out_user.getvalue())
            return result + (out_action.getvalue(), out_old_id.getvalue()) if with_context else result

        count = 0
        assert audit() == (None, None)
        count += 1
        assert audit(new_values={"LASTMODIFY": dt.datetime(2026, 11, 19, 12, 30)}) == (None, None)
        count += 1
        for label, column, _ in calls:
            kind, nullable = columns[column]
            if kind == "NUMBER":
                old, new = (123.5, 124.75) if column == "MTOW" else (1, 2)
                if column in ("ISACCEPTED", "CHECKED_ROUTE", "ISMESSAGEBIND"):
                    old, new = 0, 1
            elif kind == "DATE":
                old, new = dt.datetime(2026, 11, 19, 10, 11, 12), dt.datetime(2026, 11, 20, 10, 11, 13)
            else:
                old, new = "A", "B"
            result, actor = audit({column: old}, {column: new})
            assert result and result.startswith(label + ": [") and "] -> [" in result, (column, result)
            assert actor == "USER1"
            if column == "MTOW":
                assert "[123.5] -> [124.75]" in result, "Number text independent of session NLS"
            if kind == "DATE":
                assert "19-11-2026 10:11:12" in result and "20-11-2026 10:11:13" in result
            count += 1
            if nullable == "Y":
                result, _ = audit({column: None}, {column: new})
                assert "(empty)" in result, column
                result, _ = audit({column: old}, {column: None})
                assert "(empty)" in result, column
                count += 2
        result, actor = audit({"ETD": "0800"}, {"ETD": "0900"}, user_updated=False)
        assert actor == fallback_user and actor != "OLDUSER"
        count += 1
        result, actor = audit({"ETD": "0800"}, {"ETD": "0900", "LASTUSER": None})
        assert actor == fallback_user
        count += 1
        result, _ = audit(
            {"REMARK": "A" * 1000, "VIA": "B" * 500, "FPL_VIA": "C" * 500},
            {"REMARK": "D" * 1000, "VIA": "E" * 500, "FPL_VIA": "F" * 500})
        assert len(result) > 4000 and "F" * 500 in result and "D" * 1000 in result
        assert result.count(" -> ") == 3
        count += 1
        detail, actor, action, old_id = audit(new_values={"LASTUSER": "IMPORTER", "ETD": "0800"},
                                            user_updated=False, inserting=True, with_context=True)
        assert detail.startswith("NEW FLIGHT\n") and "ETD: [(empty)] -> [0800]" in detail
        assert actor == "IMPORTER" and action == "INSERT" and old_id == 501
        count += 1
        detail, actor, action, old_id = audit(new_values={"LASTUSER": None}, inserting=True, with_context=True)
        assert detail.startswith("NEW FLIGHT") and actor == fallback_user and action == "INSERT" and old_id == 501
        count += 1
        detail, actor, action, old_id = audit(new_values={"FLIGHT_ID": 502}, with_context=True)
        assert action == "UPDATE" and old_id == 501 and "[501] -> [502]" in detail
        count += 1
        print("PASS: local audit logic / " + str(count) + " cases; all 30 fields, nulls, dates, NLS, actors, CLOB >4000; no data changed", flush=True)

        def literal(value):
            return "'" + value.replace("'", "''") + "'"

        full_detail = "ROUTE: [A] -> [B]\n" + "Ghi chú lịch sử <>& " * 400
        lob = " || ".join("TO_CLOB(" + literal(full_detail[i:i + 700]) + ")"
                          for i in range(0, len(full_detail), 700))
        fixtures = """WITH T_FINISHED_FLIGHT_HISTORY AS (
 SELECT 11 HISTORY_ID, 501 FLIGHT_ID, 501 OLD_FLIGHT_ID, 101 FLIGHT_PK, 201 PERM_ID,
        'UPDATE' ACTION_TYPE, 'HVN7203' CALLSIGN, DATE '2026-11-19' FLIGHTDATE,
        'USER1' ACTION_USER, 'ATFM' DB_USER,
        TO_TIMESTAMP_TZ('2026-11-19 10:00:00 +07:00','YYYY-MM-DD HH24:MI:SS TZH:TZM') ACTION_DATE,
        """ + lob + """ CHANGE_DETAIL FROM DUAL
 UNION ALL
 SELECT 12, 501, 501, 101, 201, 'UPDATE', 'HVN7203', DATE '2026-11-19', 'USER2', 'ATFM',
        TO_TIMESTAMP_TZ('2026-11-19 11:00:00 +07:00','YYYY-MM-DD HH24:MI:SS TZH:TZM'), TO_CLOB('SECOND') FROM DUAL
 UNION ALL
 SELECT 13, 501, 501, 101, 201, 'UPDATE', 'HVN7203', DATE '2026-11-19', 'USER3', 'ATFM',
        TO_TIMESTAMP_TZ('2026-11-19 11:00:00 +07:00','YYYY-MM-DD HH24:MI:SS TZH:TZM'), TO_CLOB('THIRD') FROM DUAL
 UNION ALL
 SELECT 14, 502, 500, 102, 202, 'UPDATE', 'VJC001', DATE '2026-11-19', 'USER4', 'ATFM',
        TO_TIMESTAMP_TZ('2026-11-19 12:00:00 +07:00','YYYY-MM-DD HH24:MI:SS TZH:TZM'), TO_CLOB('OTHER FLIGHT') FROM DUAL
 UNION ALL
 SELECT 15, 9007199254740993, 9007199254740993, 103, 203, 'UPDATE', 'BAV001', DATE '2026-11-19', 'USER5', 'ATFM',
        TO_TIMESTAMP_TZ('2026-11-19 12:00:00 +07:00','YYYY-MM-DD HH24:MI:SS TZH:TZM'), TO_CLOB('LARGE ID') FROM DUAL
)
"""
        synthetic = body.replace("OPEN P_OUT_CURSOR FOR", "OPEN P_OUT_CURSOR FOR\n" + fixtures, 1)
        def lookup(flight_id):
            with connection.cursor() as output:
                cursor.execute("DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + synthetic
                               + "\nBEGIN ListHistoryFinishedFlight(:id, :output); END;", id=flight_id, output=output)
                names = [column[0] for column in output.description]
                return [dict(zip(names, [text(value) for value in row])) for row in output.fetchall()]

        rows = lookup(501)
        assert [row["HISTORY_ID"] for row in rows] == ["13", "12", "11"]
        assert rows[-1]["CHANGE_DETAIL"] == full_detail and len(full_detail) > 4000
        assert rows[0]["ACTION_DATE"] == "19-11-2026 11:00:00 +07:00"
        assert lookup(999) == []
        assert [row["HISTORY_ID"] for row in lookup(502)] == ["14"]
        assert [row["HISTORY_ID"] for row in lookup(500)] == ["14"]
        assert lookup(9007199254740993)[0]["FLIGHT_ID"] == "9007199254740993"
        for invalid in [None, 0, -1, 1.5]:
            try:
                lookup(invalid)
                raise AssertionError("Invalid flight ID accepted")
            except oracledb.DatabaseError as error:
                assert error.args[0].code == 20081
        print("PASS: history SELECT/local procedure / 5 fixture records, sorting, flight isolation, CLOB, exact large IDs and invalid keys; no package/trigger deployed", flush=True)
