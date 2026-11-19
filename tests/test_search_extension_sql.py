"""SELECT/local-procedure checks only; never deploy or change Oracle data."""
import datetime as dt
import hashlib
import pathlib
import re
import sys

import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from db_config import get_connection_info

cs_bytes = (ROOT / "prjApplication/Permission/SearchExtension.aspx.cs").read_bytes()
assert hashlib.sha256(cs_bytes).hexdigest() == "527ffdfe3f508e1756e6f3b08aa49e1635639585f06e3e9ec433d6a7e9dec491"
old_query = re.search(r'const string sql = @"(.*?)";', cs_bytes.decode("utf-8"), re.S)[1].replace('""', '"')
source = (ROOT / "Database/Oracle/20261119_A_TEST_SEARCH_SearchPermissions.sql").read_text(encoding="utf-8")
spec, body = [part.strip() for part in re.findall(r"/\*\s*(PROCEDURE SearchPermissions\b.*?)\*/", source, re.S)]
assert spec.split(")")[:1] == body.split(")")[:1], "Matching declaration/body signatures"
assert not re.search(r"\b(INSERT|UPDATE|DELETE|COMMIT|EXECUTE\s+IMMEDIATE)\b", body, re.I)
query = body.split("OPEN P_OUT_CURSOR FOR", 1)[1].rsplit("END SearchPermissions;", 1)[0].strip().removesuffix(";")
mapping = {
    "flightNbr": "V_FLIGHTNBR", "fromAirp": "V_FROM_AIRP", "toAirp": "V_TO_AIRP",
    "craft": "V_CRAFT", "via": "V_VIA", "useEtdFilter": "V_USE_ETD_FILTER",
    "fromEtd": "V_FROM_ETD", "toEtd": "V_TO_ETD", "useEtaFilter": "V_USE_ETA_FILTER",
    "fromEta": "V_FROM_ETA", "toEta": "V_TO_ETA", "flightType": "V_FLIGHT_TYPE",
    "permType": "V_PERMTYPE", "purpose": "V_PURPOSE", "remark": "V_REMARK",
    "fromFlightDate": "V_FROM_FLIGHTDATE", "toFlightDate": "V_TO_FLIGHTDATE",
    "firstRow": "V_FIRST_ROW", "lastRow": "V_LAST_ROW",
}
def tokens(sql):
    found = re.findall(r"'(?:''|[^'])*'|--[^\r\n]*|\s+|[A-Za-z_][A-Za-z0-9_$#]*|[0-9]+|.", sql)
    return [token if token.startswith("'") else token.upper()
            for token in found if not token.isspace() and not token.startswith("--")]

restored_query = query
restored_query, accepted_guards = re.subn(r"WHERE m\.ISACCEPT = 1\s+AND", "WHERE", restored_query)
assert accepted_guards == 2, "Both SC and NO filter master ISACCEPT=1 before counts/paging"
for bind, variable in mapping.items():
    restored_query = re.sub(r"\b" + variable + r"\b", ":" + bind, restored_query)
assert tokens(restored_query) == tokens(old_query), "Every SELECT/filter/order/page SQL token retained"
print("PASS: C# unchanged; only two ISACCEPT=1 guards added to the original SELECT/filter/order/page logic", flush=True)
accepted_old_query, guards = re.subn(r"WHERE\s+\(:flightNbr", "WHERE m.ISACCEPT = 1 AND (:flightNbr", old_query)
assert guards == 2

def date(value):
    return dt.date.fromisoformat(value)

masters_sc = [
    dict(PERM_ID=1001, PERMNBR_ID="LD SC1", PERMNBR="SC1", PERMDATE=date("2026-11-10"),
         VALIDHOURS=24, PERMTYPE="LD", FLIGHTTYPE="SC", OPER_ID="HVN", ISACCEPT=1),
    dict(PERM_ID=1002, PERMNBR_ID=None, PERMNBR="OF SC2", PERMDATE=date("2026-11-09"),
         VALIDHOURS=48, PERMTYPE="O/F", FLIGHTTYPE="SC", OPER_ID="HVN", ISACCEPT=1),
    dict(PERM_ID=1003, PERMNBR_ID="UNACCEPTED SC", PERMDATE=date("2026-11-25"),
         VALIDHOURS=24, PERMTYPE="LD", FLIGHTTYPE="SC", OPER_ID="HVN", ISACCEPT=0),
    dict(PERM_ID=1004, PERMNBR_ID="NULL SC", PERMDATE=date("2026-11-25"),
         VALIDHOURS=24, PERMTYPE="LD", FLIGHTTYPE="SC", OPER_ID="HVN", ISACCEPT=None),
]
masters_no = [
    dict(PERM_ID=2001, PERMNBR_ID="LD NO1", PERMNBR="NO1", PERMDATE=date("2026-11-11"),
         VALIDHOURS=72, PERMTYPE="LD", FLIGHTTYPE="NO", OPER_ID="VJC", ISACCEPT=1),
    dict(PERM_ID=2002, PERMNBR_ID=None, PERMNBR="LD NO2", PERMDATE=date("2026-11-20"),
         VALIDHOURS=24, PERMTYPE="LD", FLIGHTTYPE="NO", OPER_ID="BAV", ISACCEPT=1),
    dict(PERM_ID=2003, PERMNBR_ID="UNACCEPTED NO", PERMDATE=date("2026-11-25"),
         VALIDHOURS=24, PERMTYPE="LD", FLIGHTTYPE="NO", OPER_ID="VJC", ISACCEPT=0),
    dict(PERM_ID=2004, PERMNBR_ID="NULL NO", PERMDATE=date("2026-11-25"),
         VALIDHOURS=24, PERMTYPE="LD", FLIGHTTYPE="NO", OPER_ID="VJC", ISACCEPT=None),
]
def detail(id_, perm, callsign, weekday=None, **overrides):
    row = dict(ID=id_, PERM_ID=perm, FLIGHTNBR=callsign, FROM_AIRP="VVNB", TO_AIRP="VVTS",
               ETD="0345", ETA="0550", PURPOSE_ID="PAX", CRAFT_ID=1, VIA="R474 A1", REMARK="Alpha",
               BEGINDATE=date("2026-11-01"), ENDDATE=date("2026-11-30"), MAX_DATE=None, DAYSFLIGHT=None)
    row.update({"DAY" + str(day): "1" if weekday == day else "0" for day in range(1, 8)})
    row.update(overrides)
    return row

details_sc = [
    detail(11, 1001, "HVN7203", 1),
    detail(12, 1001, "VJC7203", 2, ETD="0800", ETA="1000"),
    detail(13, 1002, "HVN8001", 7, TO_AIRP="ZGGG", ETD="815", ETA="1100", CRAFT_ID=2, REMARK="Beta"),
    detail(14, 1001, "BAV0001", CRAFT_ID=None, ETD=None, ETA=None),
    detail(15, 1003, "HVN7203", 1),
    detail(16, 1004, "HVN7203", 1),
]
details_no = [
    detail(21, 2001, "HVN7203", MAX_DATE=date("2026-11-19"), DAYSFLIGHT="18/11/2026\n19/11/2026", ETD="0800", ETA="1000"),
    detail(22, 2002, "BAV0002", DAYSFLIGHT="28-NOV-2025", ETD="1500", ETA="1700", CRAFT_ID=2, REMARK="Gamma"),
    detail(23, 2001, "BAV0999", MAX_DATE=date("2026-11-16"), DAYSFLIGHT="16/11/2026", TO_AIRP="ZGGG", ETD="2330", ETA="0100"),
    detail(24, 2003, "HVN7203", MAX_DATE=date("2026-11-19")),
    detail(25, 2004, "HVN7203", MAX_DATE=date("2026-11-19")),
]
crafts = [dict(CRAFT_ID=1, MA="A321"), dict(CRAFT_ID=2, MA="B738")]
master_types = dict(PERM_ID="NUMBER", PERMNBR_ID="VARCHAR2(100)", PERMNBR="VARCHAR2(100)",
                    PERMDATE="DATE", VALIDHOURS="NUMBER", PERMTYPE="VARCHAR2(10)",
                    FLIGHTTYPE="VARCHAR2(10)", OPER_ID="VARCHAR2(10)", ISACCEPT="NUMBER")
detail_types = dict(ID="NUMBER", PERM_ID="NUMBER", FLIGHTNBR="VARCHAR2(30)", FROM_AIRP="VARCHAR2(10)",
                    TO_AIRP="VARCHAR2(10)", ETD="VARCHAR2(10)", ETA="VARCHAR2(10)",
                    PURPOSE_ID="VARCHAR2(20)", CRAFT_ID="NUMBER", VIA="VARCHAR2(100)",
                    REMARK="VARCHAR2(100)", BEGINDATE="DATE", ENDDATE="DATE", MAX_DATE="DATE",
                    DAYSFLIGHT="VARCHAR2(200)", **{"DAY" + str(day): "VARCHAR2(1)" for day in range(1, 8)})
def literal(value):
    if value is None:
        return "NULL"
    if isinstance(value, dt.date):
        return "DATE '" + value.isoformat() + "'"
    if isinstance(value, int):
        return str(value)
    return "'" + value.replace("'", "''") + "'"

def cte(name, rows, types):
    selects = ["SELECT " + ", ".join("CAST(" + literal(row.get(key)) + " AS " + sql_type + ") " + key
                                   for key, sql_type in types.items()) + " FROM DUAL" for row in rows]
    return name + " AS (" + "\nUNION ALL\n".join(selects) + ")"

fixtures = "WITH " + ",\n".join([
    cte("T_PERMMASTER_SC", masters_sc, master_types), cte("T_PERMDETAIL_SC", details_sc, detail_types),
    cte("T_PERMMASTER_NO", masters_no, master_types), cte("T_PERMDETAIL_NO", details_no, detail_types),
    cte("M_CRAFT_TYPE", crafts, dict(CRAFT_ID="NUMBER", MA="VARCHAR2(20)")),
]) + "\n"
fixture_body = body.replace("OPEN P_OUT_CURSOR FOR", "OPEN P_OUT_CURSOR FOR\n" + fixtures, 1)
input_names = re.findall(r"\b(P_[A-Z_]+)\s+IN\b", spec)
assert len(input_names) == 17 and len(set(input_names)) == 17
fields = ["RNUM", "RECORD_SUM", "SOURCE_TYPE", "PERM_ID", "PERMNBR_ID", "PERMDATE",
          "DAYLY", "VALIDDATE", "VALIDDATEPER", "FLIGHTNBR", "FROM_AIRP", "TO_AIRP",
          "ETD", "ETA", "PERMTYPE", "FTYPE", "OPER_ID", "PURPOSE_ID", "CRAFT", "VIA", "REMARK"]
def parse_date(value):
    if not value or not value.strip():
        return None
    for fmt in ["%d-%m-%Y", "%d/%m/%Y", "%Y-%m-%d"]:
        try:
            return dt.datetime.strptime(value.strip(), fmt).date()
        except ValueError:
            pass
    raise ValueError(value)

def normalize(value):
    return (value or "").strip().upper()

def expected_rows(params):
    result = []
    lower, upper = parse_date(params.get("P_FROM_FLIGHTDATE")), parse_date(params.get("P_TO_FLIGHTDATE"))
    for source_type, masters, details in [("SC", masters_sc, details_sc), ("NO", masters_no, details_no)]:
        for row in details:
            master = next(m for m in masters if m["PERM_ID"] == row["PERM_ID"])
            if master.get("ISACCEPT") != 1:
                continue
            craft = next((c["MA"] for c in crafts if c["CRAFT_ID"] == row["CRAFT_ID"]), "")
            values = dict(row, **{key: value for key, value in master.items() if key != "PERM_ID"}, CRAFT=craft)
            contains = {"P_FLIGHTNBR": "FLIGHTNBR", "P_FROM_AIRP": "FROM_AIRP", "P_TO_AIRP": "TO_AIRP",
                        "P_CRAFT": "CRAFT", "P_VIA": "VIA", "P_REMARK": "REMARK"}
            if any(normalize(params.get(p)) not in normalize(values.get(col)) for p, col in contains.items()):
                continue
            exact = {"P_FLIGHT_TYPE": "FLIGHTTYPE", "P_PERMTYPE": "PERMTYPE", "P_PURPOSE": "PURPOSE_ID"}
            if any(normalize(params.get(p)) and normalize(params[p]) != normalize(values.get(col)) for p, col in exact.items()):
                continue
            time_ok = True
            for label in ["ETD", "ETA"]:
                first, last = normalize(params.get("P_FROM_" + label)), normalize(params.get("P_TO_" + label))
                if first or last:
                    value = normalize(row.get(label))
                    time_ok &= bool(value) and (first.replace(":", "") or "0000") <= value.zfill(4)[:4] <= (last.replace(":", "") or "2359")
            if not time_ok:
                continue
            if lower or upper:
                if source_type == "SC":
                    start = max(lower or row["BEGINDATE"], row["BEGINDATE"])
                    end = min(upper or row["ENDDATE"], row["ENDDATE"])
                    # Preserve the existing SQL's Oracle MOD behavior, including negative
                    # offsets to an earlier weekday; this migration does not fix that logic.
                    if start > end or not any(row["DAY" + str(day)] != "0"
                        and start + dt.timedelta(days=day - start.isoweekday()) <= end
                        for day in range(1, 8)):
                        continue
                else:
                    day = row["MAX_DATE"] or master["PERMDATE"]
                    if not ((lower or day) <= day <= (upper or day)):
                        continue
            result.append((master["PERMDATE"], master["PERM_ID"], row["ID"], source_type, row))
    result.sort(key=lambda row: row[:3], reverse=True)
    size = params.get("P_PAGE_SIZE") or 500
    size = 500 if size <= 0 else min(size, 1000)
    index = max(params.get("P_PAGE_INDEX") or 0, 0)
    return result[index * size:(index + 1) * size], len(result)

user, password, dsn = get_connection_info()
with oracledb.connect(user=user, password=password, dsn=dsn, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 20000
    with connection.cursor() as cursor:
        cursor.execute("DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + body + "\nBEGIN NULL; END;")
        def call(params, synthetic=True):
            args = {name.lower(): params.get(name) for name in input_names}
            with connection.cursor() as output:
                args["output_cursor"] = output
                call_args = ", ".join(name + " => :" + name.lower() for name in input_names)
                call_args += ", P_OUT_CURSOR => :output_cursor"
                cursor.execute("DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + (fixture_body if synthetic else body)
                               + "\nBEGIN SearchPermissions(" + call_args + "); END;", args)
                names = [column[0] for column in output.description]
                assert names == fields, names
                return [dict(zip(names, row)) for row in output.fetchall()]
        cases = [
            {}, {"P_FLIGHTNBR": "7203"}, {"P_FLIGHTNBR": " hvn7203 "},
            {"P_FROM_AIRP": "vvn"}, {"P_TO_AIRP": "zgg"}, {"P_CRAFT": "a321"},
            {"P_VIA": "r474"}, {"P_REMARK": "ALPH"}, {"P_PURPOSE": "pax"},
            {"P_PERMTYPE": "O/F"}, {"P_FLIGHT_TYPE": "NO"},
            {"P_FROM_ETD": "08:00", "P_TO_ETD": "0900"},
            {"P_FROM_ETA": "1000", "P_TO_ETA": "11:00"},
            {"P_TO_ETD": "0400"}, {"P_FROM_ETA": "1700"},
            {"P_FROM_FLIGHTDATE": "16-11-2026", "P_TO_FLIGHTDATE": "16-11-2026"},
            {"P_FROM_FLIGHTDATE": "17/11/2026", "P_TO_FLIGHTDATE": "2026-11-17"},
            {"P_FROM_FLIGHTDATE": "22-11-2026", "P_TO_FLIGHTDATE": "22-11-2026"},
            {"P_FROM_FLIGHTDATE": "2026-11-16", "P_TO_FLIGHTDATE": "2026-11-22"},
            {"P_FROM_FLIGHTDATE": "20-11-2026"}, {"P_TO_FLIGHTDATE": "10-11-2026"},
            {"P_PAGE_SIZE": 2, "P_PAGE_INDEX": 0}, {"P_PAGE_SIZE": 2, "P_PAGE_INDEX": 1},
            {"P_PAGE_SIZE": 2, "P_PAGE_INDEX": 3}, {"P_PAGE_SIZE": 2, "P_PAGE_INDEX": 4},
            {"P_PAGE_SIZE": 1001}, {"P_PAGE_SIZE": -1, "P_PAGE_INDEX": -1},
            {"P_FLIGHTNBR": "x' OR '1'='1"}, {"P_FLIGHTNBR": "NONE"},
            {"P_FLIGHTNBR": "7203", "P_FROM_ETD": "0800", "P_TO_ETD": "0900", "P_FROM_ETA": "1000", "P_TO_ETA": "1100"},
        ]
        for params in cases:
            actual = call(params)
            expected, total = expected_rows(params)
            assert [(r["SOURCE_TYPE"], r["PERM_ID"], r["FLIGHTNBR"], r["ETD"], r["ETA"]) for r in actual] == [
                (source_type, perm_id, row["FLIGHTNBR"], row["ETD"], row["ETA"])
                for _, perm_id, _, source_type, row in expected], params
            assert all(r["RECORD_SUM"] == total for r in actual), params
            size = params.get("P_PAGE_SIZE") or 500
            size = 500 if size <= 0 else min(size, 1000)
            first = max(params.get("P_PAGE_INDEX") or 0, 0) * size + 1
            assert [r["RNUM"] for r in actual] == list(range(first, first + len(actual))), params
        rows = call({})
        assert len(rows) == 7 and all(row["RECORD_SUM"] == 7 for row in rows)
        assert not {1003, 1004, 2003, 2004}.intersection(row["PERM_ID"] for row in rows)
        no = next(r for r in rows if r["PERM_ID"] == 2002)
        assert no["DAYLY"] == no["VALIDDATE"] == no["VALIDDATEPER"] == "28-NOV-2025"
        assert next(r for r in rows if r["SOURCE_TYPE"] == "SC" and r["FLIGHTNBR"] == "HVN7203")["ETD"] == "0345"
        invalid = [
            {"P_FROM_FLIGHTDATE": "31-02-2026"}, {"P_TO_FLIGHTDATE": "1-11-2026"},
            {"P_FROM_FLIGHTDATE": "20-11-2026", "P_TO_FLIGHTDATE": "19-11-2026"},
            {"P_FROM_ETD": "2400"}, {"P_TO_ETA": "10:60"},
            {"P_FROM_ETD": "0900", "P_TO_ETD": "0800"},
            {"P_FROM_ETA": "1200", "P_TO_ETA": "1100"},
        ]
        for params in invalid:
            try:
                call(params)
                raise AssertionError("Invalid filter accepted: " + str(params))
            except oracledb.DatabaseError as error:
                assert error.args[0].code in (20071, 20072, 20073, 20074), error
        print("PASS: 11 fixture flights (7 accepted, 4 ISACCEPT=0/NULL) / " + str(len(cases)) + " searches/pages and " + str(len(invalid))
              + " invalid inputs; accepted-only rows/counts/paging and all previous filters", flush=True)
        for callsign in ["HVN7203", "__CODEX_NO_MATCH__"]:
            actual = call({"P_FLIGHTNBR": callsign, "P_PAGE_SIZE": 3}, synthetic=False)
            old_binds = dict(flightNbr=callsign, fromAirp=None, toAirp=None, craft=None, via=None,
                useEtdFilter=0, fromEtd="0000", toEtd="2359", useEtaFilter=0, fromEta="0000", toEta="2359",
                flightType=None, permType=None, purpose=None, remark=None, fromFlightDate=None, toFlightDate=None,
                firstRow=1, lastRow=3)
            cursor.setinputsizes(fromFlightDate=oracledb.DB_TYPE_DATE, toFlightDate=oracledb.DB_TYPE_DATE)
            cursor.execute(accepted_old_query, old_binds)
            previous = [dict(zip(fields, row)) for row in cursor.fetchall()]
            assert actual == previous, callsign
        print("PASS: local compilation and 2 live read-only comparisons with original SELECT plus accepted-only guards; no package deployed", flush=True)
