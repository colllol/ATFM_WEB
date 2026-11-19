"""Compile anonymous local procedures and run SELECT-only fixtures. No package deployment or DML."""
import datetime as dt
import pathlib
import re
import sys
import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from db_config import get_connection_info

source = (ROOT / "Database/Oracle/20261119_INBOX_NEW_PKG.sql").read_text(encoding="utf-8")
body = re.search(r"CREATE OR REPLACE PACKAGE BODY ATFM.INBOX_NEW_PKG AS\s*(.*?)END INBOX_NEW_PKG;", source, re.S)[1]
assert not re.search(r"\b(INSERT|UPDATE|DELETE|COMMIT|EXECUTE\s+IMMEDIATE)\b", body, re.I)
assert "FROM T_RECEIVE_LOGFILE" not in body.split("PROCEDURE LatestInbox")[1].split("PROCEDURE GetInboxDetail")[0]
assert "WHERE V_FROM_DATE < V_MONTH_START" in body
assert "AND r.LETTERNBR_PK < LEAST(V_TO_DATE, V_MONTH_START)" in body
assert "INSTR(CALLSIGN, V_CALLSIGN) > 0" in body
assert "FROM_AIRP = V_FROM_AIRP" in body and "TO_AIRP = V_TO_AIRP" in body
assert "LETTER_TYPE = V_LETTER_TYPE" in body
print("PASS: query-only package; precise flight-field filters, pre-pagination filtering and independent live freshness", flush=True)
if "--static-only" in sys.argv:
    sys.exit(0)

def row(id_, when, content, nbr=None, **extra):
    return dict(ID=id_, LETTERNBR_PK=dt.datetime.fromisoformat(when), CONTENT=content,
        NBR=nbr or "CID" + str(id_) + " " + dt.datetime.fromisoformat(when).strftime("%d%H%M"),
        FROM_PL="VVNBZPZX", ORIGIN="TEST", **extra)

live = [
    row(1, "2026-11-19T10:00:00", "ZCZC X 191000\nFF VVNBZPZX\n191000 VVTSZPZX\n(FPL-HVN7203-IS\n-A320/M-SDE1FGHIRWY/LB1\n-VVNB0345\n-N0450F290 R474 VVDN\n-VVTS0205 VVCR\n-DOF/261119)\nNNNN"),
    row(2, "2026-11-19T10:01:00", "(DEP-KME935/A1605-VDTI0142-ZGGG-DOF/261102)"),
    row(3, "2026-11-19T10:02:00", "(ARR-HVN7203-VVTS0345-VVNB0550)"),
    row(4, "2026-11-19T10:03:00", "(CNL-HVN7203-VVNB0345-VVTS-DOF/261119)"),
    row(5, "2026-11-19T10:04:00", "(DLA-HVN7203-VVNB0400-VVTS-DOF/261119)"),
    row(6, "2026-11-19T10:05:00", "(CHG-HVN7203-VVNB0345-VVTS-DOF/261119-18/RMK VVDN)"),
    row(7, "2026-11-19T23:59:59", "non-flight text HVN7203 VVNB VVTS", nbr="TB4276326"),
    row(8, "2026-11-20T00:00:00", "(DEP-HVN999-VVNB0001-VVTS)"),
    row(9, "2026-10-31T23:59:00", "(ARR-HVN111-VVTS2200-VVNB2359)"),
    row(10, "2026-11-01T00:01:00", "(DEP-HVN222-VVNB0001-VVTS)"),
]
archive = [dict(live[8]), row(11, "2026-10-31T10:00:00", "(ARR-HVN333-VVDN0900-VVNB1000)"),
    row(2, "2026-10-30T10:00:00", "(DEP-OLD935-VVNB1000-VVTS)"),
    row(12, "2026-11-19T22:00:00", "(ARR-ARCHIVEDCURRENT-VVTS2100-VVNB2200)")]

def literal(value):
    if value is None: return "NULL"
    if isinstance(value, dt.datetime): return "TO_DATE('" + value.strftime("%Y-%m-%d %H:%M:%S") + "','YYYY-MM-DD HH24:MI:SS')"
    if isinstance(value, int): return str(value)
    return "'" + value.replace("'", "''") + "'"

fields = dict(ID="NUMBER", LETTERNBR_PK="DATE", CONTENT="VARCHAR2(2000)", NBR="VARCHAR2(100)", FROM_PL="VARCHAR2(20)", ORIGIN="VARCHAR2(20)")
def cte(name, rows):
    return name + " AS (" + " UNION ALL ".join("SELECT " + ",".join(
        "CAST(" + literal(row[k]) + " AS " + kind + ") " + k for k, kind in fields.items()) + " FROM DUAL" for row in rows) + ")"
fixtures = cte("T_RECEIVE_LOG", live) + "," + cte("T_RECEIVE_LOGFILE", archive)

def inject(match):
    return "OPEN P_OUT FOR WITH " + fixtures + ("," if match[1] else " ")
synthetic = re.sub(r"OPEN P_OUT FOR\s*(WITH\s+)?", inject, body).replace("TRUNC(SYSDATE, 'MM')", "DATE '2026-11-01'")

u, p, d = get_connection_info()
checks = 0
with oracledb.connect(user=u, password=p, dsn=d, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 20000
    with connection.cursor() as cursor:
        declaration = "DECLARE TYPE T_CURSOR IS REF CURSOR;\n"
        cursor.execute(declaration + body + "\nBEGIN NULL; END;")
        def call(name, values, fixture=True):
            with connection.cursor() as output:
                binds = dict(values, OUTPUT=output)
                arguments = ",".join(k + "=>:" + k for k in values) + ("," if values else "") + "P_OUT=>:OUTPUT"
                cursor.execute(declaration + (synthetic if fixture else body) + "\nBEGIN " + name + "(" + arguments + "); END;", binds)
                return [dict(zip([col[0] for col in output.description], row)) for row in output.fetchall()]
        def search(**values):
            params = dict(P_FROMDATE="2026-11-19", P_TODATE="2026-11-19", P_CALLSIGN="", P_FROM_AIRP="", P_TO_AIRP="", P_LETTER_TYPE="", P_START=1, P_END=100)
            params.update(values)
            return call("SearchInbox", params)
        def check(value):
            global checks
            assert value
            checks += 1

        rows = search()
        check([r["ID"] for r in rows] == ['7', '6', '5', '4', '3', '2', '1'])
        check(all(r["TOTAL_RECORDS"] == 7 and r["SOURCE_STORE"] == 'LIVE' for r in rows))
        check([r["ID"] for r in search(P_CALLSIGN="7203")] == ['6', '5', '4', '3', '1'])
        check([r["ID"] for r in search(P_CALLSIGN=" kme935 ")] == ['2'])
        check(search(P_CALLSIGN="IGA") == [])
        check(search(P_FROM_AIRP="VVDN") == [])  # Appears only in route / RMK, not departure.
        check([r["ID"] for r in search(P_FROM_AIRP=" vvts ")] == ['3'])
        check([r["ID"] for r in search(P_TO_AIRP="VVNB")] == ['3'])
        check([r["ID"] for r in search(P_CALLSIGN="935", P_FROM_AIRP="VDTI", P_TO_AIRP="ZGGG", P_LETTER_TYPE="DEP")] == ['2'])
        for i, kind in enumerate(['FPL', 'DEP', 'ARR', 'CNL', 'DLA', 'CHG'], 1):
            typed = search(P_LETTER_TYPE=kind.lower())
            check(len(typed) == 1 and typed[0]['ID'] == str(i) and typed[0]['LETTER_TYPE'] == kind)
        fpl = search(P_LETTER_TYPE='FPL')[0]
        check((fpl['CALLSIGN'], fpl['FROM_AIRP'], fpl['TO_AIRP']) == ('HVN7203', 'VVNB', 'VVTS'))
        check(len(search(P_LETTER_TYPE='--')) == 7)
        page = search(P_CALLSIGN='7203', P_START=2, P_END=3)
        check([r['ID'] for r in page] == ['5', '4'] and all(r['TOTAL_RECORDS'] == 5 for r in page))
        cross = search(P_FROMDATE='2026-10-31', P_TODATE='2026-11-01')
        check([r['ID'] for r in cross] == ['10', '9', '11'])
        check(cross[1]['SOURCE_STORE'] == 'LIVE' and cross[2]['SOURCE_STORE'] == 'ARCHIVE')
        check(call('LatestInbox', {})[0]['ID'] == '8')
        check(call('GetInboxDetail', dict(P_ID=2, P_SOURCE='LIVE'))[0]['CONTENT'].startswith('(DEP-KME935'))
        check(call('GetInboxDetail', dict(P_ID=2, P_SOURCE='ARCHIVE'))[0]['CONTENT'].startswith('(DEP-OLD935'))
        check(call('GetInboxDetail', dict(P_ID=999, P_SOURCE='LIVE')) == [])
        for bad in [dict(P_FROMDATE='2026-02-30'), dict(P_TODATE='19-11-2026'), dict(P_FROMDATE='2026-11-20'),
            dict(P_START=0), dict(P_END=1001), dict(P_START=1.5), dict(P_CALLSIGN="X' OR 1=1"),
            dict(P_FROM_AIRP='VV'), dict(P_TO_AIRP='V1TS'), dict(P_LETTER_TYPE='XXX')]:
            try:
                search(**bad)
                raise AssertionError('Invalid input accepted: ' + str(bad))
            except oracledb.DatabaseError as error:
                check(error.args[0].code in range(20081, 20087))
        for bad in [dict(P_ID=0, P_SOURCE='LIVE'), dict(P_ID=1, P_SOURCE='XXX')]:
            try:
                call('GetInboxDetail', bad)
                raise AssertionError('Invalid detail input accepted')
            except oracledb.DatabaseError as error:
                check(error.args[0].code in (20087, 20088))
        # Bounded live query on the indexed receiver only; no archive scan here.
        current = call('LatestInbox', {}, fixture=False)
        check(len(current) <= 1)
        print('PASS:', checks, 'Oracle fixture/input assertions; all 3 procedures compiled locally, live latest SELECT verified; no DDL/DML or deployment.', flush=True)
