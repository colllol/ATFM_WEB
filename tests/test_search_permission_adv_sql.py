"""Read-only/local-procedure checks; never deploy a package or modify data."""
import datetime as dt
import hashlib
import pathlib
import re
import sys
import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from db_config import get_connection_info

cs = (ROOT / "prjApplication/Permission/SearchPermissionAdv.aspx.cs").read_bytes()
exporter = (ROOT / "prjApplication/Permission/SearchPermissionAdvExport.ashx.cs").read_bytes()
assert hashlib.sha256(cs).hexdigest() == "4030a819b2e1565a163015a9ebd1b14d8a549c22730f89ebe96423290a56f1f2"
assert hashlib.sha256(exporter).hexdigest() == "6d0c520d6cb9de8c260732b60ec897d8387e31ab0b0a7fe45243252cd709f9a9"
cs = cs.decode("utf-8")
exporter = exporter.decode("utf-8")
old_summary = re.search(r'const string sql = @"(.*?)";', cs, re.S)[1]
old_details = re.search(r'string sql = sourceType == "SC" \? @"(.*?)" : @"(.*?)";', cs, re.S)
old_export = re.search(r'private static string BuildExportSql\(\).*?return @"(.*?)";', exporter, re.S)[1]
originals = [value.replace('""', '"') for value in [old_summary, old_details[1], old_details[2], old_export]]
source = (ROOT / "Database/Oracle/20261119_A_TEST_SEARCH_SearchPermissionAdv.sql").read_text(encoding="utf-8")
spec, body = [s.strip() for s in re.findall(r"/\*\s*(PROCEDURE SearchPermissionAdv\b.*?)\*/", source, re.S)]
assert spec.split(")")[0] == body.split(")")[0]
assert not re.search(r"\b(INSERT|UPDATE|DELETE|COMMIT|EXECUTE\s+IMMEDIATE)\b", body, re.I)
queries = re.findall(r"OPEN P_OUT_CURSOR FOR\s*(SELECT.*?);", body, re.S)
assert len(queries) == 4
mapping = dict(selectedDate="V_SELECTED_DATE", nextDate="V_NEXT_DATE", useTimeFilter="V_USE_TIME_FILTER",
    useDetailFilter="V_USE_DETAIL_FILTER", fromHhmm="V_FROM_HHMM", toHhmm="V_TO_HHMM",
    fromAirp="V_FROM_AIRP", toAirp="V_TO_AIRP", via="V_VIA", remark="V_REMARK", permId="V_PERM_ID",
    permNbr="V_PERMNBR", author="V_AUTHOR", pType="V_PTYPE", fType="V_FTYPE", numberFilter="V_NUMBER_FILTER",
    versionFilter="V_VERSION_FILTER", masterDate="V_MASTER_DATE", oper="V_OPER")
def tokens(text):
    return [token if token.startswith("'") else token.upper() for token in
            re.findall(r"'(?:''|[^'])*'|--[^\r\n]*|\s+|[A-Za-z_][A-Za-z0-9_$#]*|[0-9]+|.", text)
            if not token.isspace() and not token.startswith("--")]

references = []
for index, (query, original) in enumerate(zip(queries, originals)):
    old_status = "NVL(TRIM(d.STATUS), '-') STATUS_VALUE"
    if index == 0:
        restored = query
        reference = original
    elif index == 3:
        restored = query.replace("m.ISACCEPT ISACCEPT", old_status)
        assert query.count("m.ISACCEPT ISACCEPT") == 2
        reference = original.replace(old_status, "m.ISACCEPT ISACCEPT")
    else:
        table = "T_PERMMASTER_SC" if index == 1 else "T_PERMMASTER_NO"
        projection = ("(SELECT MAX(m.ISACCEPT) FROM " + table + " m\n"
            "                        WHERE m.PERM_ID = d.PERM_ID AND m.ISACCEPT = 1) ISACCEPT")
        assert query.count(projection) == 1
        restored = query.replace(projection, old_status)
        reference = original.replace(old_status, projection)
    if index in (0, 3):
        restored, count = re.subn(r"WHERE m\.ISACCEPT = 1 AND m\.PERMDATE", "WHERE m.PERMDATE", restored)
        assert count == 2
        reference = reference.replace("WHERE m.PERMDATE >= :selectedDate",
            "WHERE m.ISACCEPT = 1 AND m.PERMDATE >= :selectedDate")
    else:
        table = "T_PERMMASTER_SC" if index == 1 else "T_PERMMASTER_NO"
        pattern = r"\s+AND EXISTS \(SELECT 1 FROM " + table + r" m WHERE m\.PERM_ID = d\.PERM_ID AND m\.ISACCEPT = 1\)"
        restored, count = re.subn(pattern, "", restored)
        assert count == 1
        reference = reference.replace("WHERE d.PERM_ID = :permId", "WHERE d.PERM_ID = :permId AND EXISTS "
            "(SELECT 1 FROM " + table + " m WHERE m.PERM_ID = d.PERM_ID AND m.ISACCEPT = 1)")
    for name, variable in mapping.items():
        restored = re.sub(r"\b" + variable + r"\b", ":" + name, restored)
    assert tokens(restored) == tokens(original), index
    references.append(reference)
print("PASS: C# unchanged; all 4 SQL queries identical after reversing binds, accepted-only guards and the STATUS-to-master-ISACCEPT projection change", flush=True)

def date(value):
    return dt.datetime.fromisoformat(value)

master_types = dict(PERM_ID="NUMBER", PERMNBR_ID="VARCHAR2(100)", PERMNBR="VARCHAR2(100)",
    AUTHOR_ID="VARCHAR2(20)", PERMTYPE="VARCHAR2(10)", FLIGHTTYPE="VARCHAR2(10)", VERSION="VARCHAR2(10)",
    PERMDATE="DATE", OPER_ID="VARCHAR2(10)", ISACCEPT="NUMBER")
def master(id_, kind, accepted=1, day="2026-11-19", name=None):
    return dict(PERM_ID=id_, PERMNBR_ID=name, PERMNBR=kind + str(id_), AUTHOR_ID="CAA",
        PERMTYPE="LD", FLIGHTTYPE=kind, VERSION="A", PERMDATE=date(day), OPER_ID="HVN", ISACCEPT=accepted)

sc_masters = [master(101, "SC", name="LD SC101"), master(102, "SC", 0), master(103, "SC", None),
    master(104, "SC", name="EMPTY SC"), master(105, "SC", day="2026-11-20"),
    master(106, "SC", day="2026-11-19T23:59:59")]
no_masters = [master(101, "NO", name="LD NO101"), master(102, "NO", 0), master(103, "NO", None),
    master(104, "NO", name="EMPTY NO"), master(105, "NO", day="2026-11-18")]
detail_types = dict(ID="NUMBER", PERM_ID="NUMBER", FLIGHT_PK="NUMBER", FLIGHTNBR="VARCHAR2(30)",
    REGISTRATION="VARCHAR2(20)", FROM_AIRP="VARCHAR2(10)", TO_AIRP="VARCHAR2(10)", ETD="VARCHAR2(10)",
    ETA="VARCHAR2(10)", DAYSFLIGHT="VARCHAR2(200)", BEGINDATE="DATE", ENDDATE="DATE", MAX_DATE="DATE",
    CRAFT_ID="NUMBER", PURPOSE_ID="VARCHAR2(10)", MTOW="NUMBER", VIA="VARCHAR2(100)", REMARK="VARCHAR2(100)",
    STATUS="VARCHAR2(10)", LASTUSER="VARCHAR2(20)", LASTMODIFY="DATE",
    **{"DAY" + str(day): "VARCHAR2(1)" for day in range(1, 8)})
def detail(id_, perm, **updates):
    row = dict(ID=id_, PERM_ID=perm, FLIGHT_PK=id_ + 1000, FLIGHTNBR="HVN7203",
        REGISTRATION="VNA001", FROM_AIRP="VVNB", TO_AIRP="VVTS", ETD="0345", ETA="0550",
        DAYSFLIGHT="19/11/2026", BEGINDATE=date("2026-11-01"), ENDDATE=date("2026-11-30"),
        MAX_DATE=date("2026-11-19"), CRAFT_ID=1, PURPOSE_ID="PAX", MTOW=123.5, VIA="R474", REMARK="ALPHA",
        STATUS="0", LASTUSER="USER1", LASTMODIFY=date("2026-11-19T12:00:00"),
        **{"DAY" + str(day): "1" if day == 1 else "0" for day in range(1, 8)})
    row.update(updates)
    return row

sc_details = [detail(1, 101), detail(2, 101, FROM_AIRP="VVTS", TO_AIRP="VVNB", ETD="0900", ETA="1100", VIA="A1", REMARK="BETA"),
    detail(3, 101, ETD=None, ETA=None), detail(4, 102), detail(5, 103), detail(6, 106)]
no_details = [detail(11, 101, ETD="0600", ETA="0830"), detail(12, 101, ETD="2330", ETA="0100", CRAFT_ID=999),
    detail(13, 102), detail(14, 103), detail(15, 105)]
def literal(value):
    if value is None: return "NULL"
    if isinstance(value, dt.datetime):
        return "TO_DATE('" + value.strftime("%Y-%m-%d %H:%M:%S") + "','YYYY-MM-DD HH24:MI:SS')"
    if isinstance(value, (int, float)): return str(value)
    return "'" + value.replace("'", "''") + "'"

def cte(name, rows, fields):
    return name + " AS (" + "\nUNION ALL\n".join("SELECT " + ", ".join(
        "CAST(" + literal(row.get(key)) + " AS " + kind + ") " + key for key, kind in fields.items()) + " FROM DUAL"
        for row in rows) + ")"

fixtures = "WITH " + ",\n".join([
    cte("T_PERMMASTER_SC", sc_masters, master_types), cte("T_PERMMASTER_NO", no_masters, master_types),
    cte("T_PERMDETAIL_SC", sc_details, detail_types), cte("T_PERMDETAIL_NO", no_details, detail_types),
    cte("M_FPAUTHOR", [dict(AUTHOR_CODE="CAA", AUTHOR_NAME="CUC HK")],
        dict(AUTHOR_CODE="VARCHAR2(20)", AUTHOR_NAME="VARCHAR2(50)")),
    cte("M_CRAFT_TYPE", [dict(CRAFT_ID=1, MA="A321")], dict(CRAFT_ID="NUMBER", MA="VARCHAR2(20)"))
]) + "\n"
synthetic = body.replace("OPEN P_OUT_CURSOR FOR", "OPEN P_OUT_CURSOR FOR\n" + fixtures)
inputs = re.findall(r"\b(P_[A-Z_]+)\s+IN\b", spec)
assert len(inputs) == 19 and len(set(inputs)) == 19
def normalize(value):
    return (value or "").strip().upper() or None

def benchmark_binds(params):
    begin = date(params.get("P_FROM_PERMISSION_DATE", "2026-11-19"))
    end = date(params.get("P_TO_PERMISSION_DATE", "2026-11-19")) + dt.timedelta(days=1)
    first, last = normalize(params.get("P_FROM_TIME")), normalize(params.get("P_TO_TIME"))
    detail_filter = any(params.get(k) for k in ["P_FROM_TIME", "P_TO_TIME", "P_FROM_AIRP", "P_TO_AIRP", "P_VIA", "P_REMARK"])
    return dict(selectedDate=begin, nextDate=end, useTimeFilter=1 if first or last else 0,
        useDetailFilter=1 if detail_filter else 0, fromHhmm=(first or "0000").replace(":", ""),
        toHhmm=(last or "2359").replace(":", ""), fromAirp=normalize(params.get("P_FROM_AIRP")),
        toAirp=normalize(params.get("P_TO_AIRP")), via=normalize(params.get("P_VIA")),
        remark=normalize(params.get("P_REMARK")), permId=params.get("P_PERM_ID", 101),
        permNbr=normalize(params.get("P_PERMNBR")), author=normalize(params.get("P_AUTHOR")),
        pType=normalize(params.get("P_PTYPE")), fType=normalize(params.get("P_FTYPE")),
        numberFilter=normalize(params.get("P_NUMBER")), versionFilter=normalize(params.get("P_VERSION")),
        masterDate=normalize(params.get("P_MASTER_DATE")), oper=normalize(params.get("P_OPER")))

if "--static-only" in sys.argv:
    print("PASS: 19 input parameters unchanged; read-only SQL/SC-NO master ISACCEPT projections checked; database checks not run", flush=True)
    sys.exit(0)

user, password, dsn = get_connection_info()
with oracledb.connect(user=user, password=password, dsn=dsn, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 20000
    with connection.cursor() as cursor:
        cursor.execute("DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + body + "\nBEGIN NULL; END;")
        def call(params, fixture=True):
            args = {name.lower(): params.get(name) for name in inputs}
            if params.get("P_MODE", "SEARCH") != "DETAIL":
                args["p_from_permission_date"] = params.get("P_FROM_PERMISSION_DATE", "2026-11-19")
                args["p_to_permission_date"] = params.get("P_TO_PERMISSION_DATE", "2026-11-19")
            with connection.cursor() as output:
                args["output_cursor"] = output
                named = ", ".join(name + " => :" + name.lower() for name in inputs)
                cursor.execute("DECLARE TYPE T_CURSOR IS REF CURSOR;\n" + (synthetic if fixture else body)
                    + "\nBEGIN SearchPermissionAdv(" + named + ", P_OUT_CURSOR => :output_cursor); END;", args)
                names = [col[0] for col in output.description]
                return [dict(zip(names, row)) for row in output.fetchall()]
        comparison_count = [0]
        def compare(params, fixture=True):
            actual = call(params, fixture)
            mode = params.get("P_MODE", "SEARCH")
            index = 0 if mode == "SEARCH" else 3 if mode == "EXPORT" else 1 if params["P_SOURCE_TYPE"] == "SC" else 2
            binds = benchmark_binds(params)
            required = set(re.findall(r"(?<![A-Z]):([A-Za-z][A-Za-z0-9]*)\b", re.sub(r"'(?:''|[^'])*'", "''", references[index])))
            cursor.execute((fixtures if fixture else "") + references[index], {key: binds[key] for key in required})
            expected = [dict(zip([c[0] for c in cursor.description], row)) for row in cursor.fetchall()]
            assert actual == expected, params
            comparison_count[0] += 1
            return actual

        rows = compare({})
        assert len(rows) == 5 and sum(r["DETAIL_COUNT"] for r in rows) == 6
        assert len([r for r in rows if r["DETAIL_COUNT"] == 0]) == 2
        assert all(r["PERM_ID"] not in (102, 103) for r in rows)
        search_cases = [
            {"P_FROM_TIME": "0800", "P_TO_TIME": "10:00"}, {"P_FROM_TIME": "0900"},
            {"P_TO_TIME": "0400"}, {"P_FROM_AIRP": " nb "}, {"P_TO_AIRP": "NB"},
            {"P_VIA": "r474"}, {"P_REMARK": "alp"}, {"P_REMARK": "BETA"},
            {"P_FROM_TIME": "08:00", "P_TO_TIME": "10:00", "P_FROM_AIRP": "VVNB", "P_VIA": "R474"},
            {"P_FROM_PERMISSION_DATE": "2026-11-18", "P_TO_PERMISSION_DATE": "2026-11-20"},
            {"P_FROM_PERMISSION_DATE": "2026-11-20", "P_TO_PERMISSION_DATE": "2026-11-20"},
            {"P_REMARK": "x' OR '1'='1"},
        ]
        for params in search_cases: compare(params)
        for source_type in ["SC", "NO"]:
            for perm_id in [101, 102, 103, 104, 999]:
                result = compare({"P_MODE": "DETAIL", "P_SOURCE_TYPE": source_type, "P_PERM_ID": perm_id})
                if perm_id in [102, 103, 104, 999]: assert not result
            compare({"P_MODE": "DETAIL", "P_SOURCE_TYPE": source_type, "P_PERM_ID": 101, "P_FROM_TIME": "0800", "P_TO_TIME": "1000"})
        sc = call({"P_MODE": "DETAIL", "P_SOURCE_TYPE": "SC", "P_PERM_ID": 101})
        no = call({"P_MODE": "DETAIL", "P_SOURCE_TYPE": "NO", "P_PERM_ID": 101})
        assert [r["ID"] for r in sc] == [1, 2, 3] and [r["ID"] for r in no] == [11, 12]
        assert sc[0]["ETD"] == "0345" and no[1]["CRAFT_NAME"] == "999"
        assert all(row["ISACCEPT"] == 1 and "STATUS_VALUE" not in row for row in sc + no)
        exported = compare({"P_MODE": "EXPORT"})
        assert len(exported) == 8 and len(exported[0]) == 29
        assert sum(r["DETAIL_ID"] is None for r in exported) == 2
        assert all(row["ISACCEPT"] == 1 and "STATUS_VALUE" not in row for row in exported)
        export_filters = {"P_PERMNBR": "LD", "P_AUTHOR": "CUC", "P_PTYPE": "LD", "P_FTYPE": "SC",
            "P_NUMBER": "101", "P_VERSION": "A", "P_MASTER_DATE": "19-11", "P_OPER": "HVN"}
        for key, value in export_filters.items(): compare({"P_MODE": "EXPORT", key: value})
        compare(dict(P_MODE="EXPORT", **export_filters))
        compare({"P_MODE": "EXPORT", "P_FROM_TIME": "0800", "P_TO_TIME": "1000", "P_VIA": "R474"})
        invalid = [
            {"P_MODE": "OTHER"}, {"P_MODE": "DETAIL", "P_SOURCE_TYPE": "BAD", "P_PERM_ID": 101},
            {"P_MODE": "DETAIL", "P_SOURCE_TYPE": "SC", "P_PERM_ID": 0},
            {"P_MODE": "DETAIL", "P_SOURCE_TYPE": "NO", "P_PERM_ID": 1.5},
            {"P_FROM_PERMISSION_DATE": "2026-02-31"}, {"P_TO_PERMISSION_DATE": "19-11-2026"},
            {"P_FROM_PERMISSION_DATE": "2026-11-20", "P_TO_PERMISSION_DATE": "2026-11-19"},
            {"P_FROM_TIME": "2400"}, {"P_FROM_TIME": "1200", "P_TO_TIME": "1100"},
        ]
        for params in invalid:
            try:
                call(params)
                raise AssertionError("Invalid input accepted: " + str(params))
            except oracledb.DatabaseError as error:
                assert error.args[0].code in range(20091, 20097)
        print("PASS: 11 master/11 detail fixtures; " + str(comparison_count[0]) + " query comparisons, 9 invalid inputs; accepted-only SC/NO, overlapping IDs, zero-detail permissions, all export filters", flush=True)
        for params in [{}, {"P_MODE": "DETAIL", "P_SOURCE_TYPE": "NO", "P_PERM_ID": 1}, {"P_MODE": "EXPORT", "P_PERMNBR": "__CODEX_NO_MATCH__"}]:
            compare(params, fixture=False)
        print("PASS: local procedure compilation and 3 live read-only comparisons; no package deployed", flush=True)
