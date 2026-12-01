"""Run the exact aggregate SELECTs against in-memory fixtures; no server writes.

SQLite is used only for portable SQL fixtures, with Oracle empty-string/date
semantics supplied for the functions used here. Oracle compile/live checks
remain in test_chart_report_today.py and test_chart_report_airports.py.
"""
import datetime as dt
import hashlib
import pathlib
import re
import sqlite3

ROOT = pathlib.Path(__file__).resolve().parents[1]
DAY = dt.datetime(2026, 11, 19)
checks = 0


def check(value):
    global checks
    assert value
    checks += 1


PREDICATE = """AND NOT EXISTS (
    SELECT 1 FROM T_FLIGHTCANCEL B
    WHERE B.FLIGHTDATE = TO_CHAR(G.FLIGHTDATE, 'DD-Mon-YY')
      AND B.CALLSIGN = G.FLIGHTNBR
      AND B.FROM_AIRP = G.FROM_AIRP
      AND B.TO_AIRP = G.TO_AIRP
)"""


def tokens(sql):
    return re.findall(r"'(?:''|[^'])*'|[A-Za-z_][A-Za-z_0-9]*|\d+|[^\s]", sql)


queries = {}
for name, old_hash in [
    ("ChartReport", "79ddb348531dc302a52dbce9a8d573046712b15f886ef1413d6baf36edd0274e"),
    ("ChartReportAirports", "408f17d5fe7b57f8ddeea9f21c68dd3cf126694bab7695063bc5fbefb93ea8d8"),
]:
    text = (ROOT / f"Database/Oracle/20261118_A_TEST_SEARCH_{name}.sql").read_text(encoding="utf-8")
    blocks = re.findall(r"/\*\s*(PROCEDURE\b.*?)\*/", text, re.S)
    check(len(blocks) == 2)
    body_tokens = "\n".join(tokens(blocks[1]))
    predicate_tokens = "\n".join(tokens(PREDICATE))
    check(body_tokens.count(predicate_tokens) == 1)
    restored = body_tokens.replace(predicate_tokens + "\n", "", 1)
    check(hashlib.sha256(restored.encode()).hexdigest() == old_hash)
    check(not re.search(r"\b(INSERT|UPDATE|DELETE|COMMIT|EXECUTE\s+IMMEDIATE)\b", blocks[1], re.I))
    query = blocks[1].split("OPEN P_OUT_CURSOR FOR", 1)[1].split(";", 1)[0]
    for variable in ["V_DAY", "V_AIRPORT", "V_PERMTYPE"]:
        query = re.sub(r"\b" + variable + r"\b", ":" + variable.lower(), query)
    check(query.index("NOT EXISTS") < query.index("GROUP BY" if name.endswith("Airports") else "COUNT(*)"))
    queries[name] = query

# ID, day offset, seconds, permit, letter, ATD, ATA, callsign, FROM, TO, state.
flights = [
    (1, 0, 43200, 'LD', 'ARR', '190700', '190900', 'F1', 'VVNB', 'VVTS', 'COMPLETED'),
    (2, 0, 0, 'LD', 'FPL', None, None, 'F2', 'VVNB', 'VVTS', 'INCOMPLETE'),
    (3, 0, 0, 'LD', 'CNL', '190700', None, 'F3', 'VVNB', 'ZGGG', 'CANCELLED'),
    (4, 0, 0, 'LD', 'ARR', None, '190900', 'F4', 'ZGGG', 'VVNB', 'COMPLETED'),
    (5, 0, 0, 'LD', 'ARR', '190700', '190900', 'F5', 'VVNB', 'VVTS', 'COMPLETED'),
    (6, 0, 0, 'LD', 'DEP', '190700', None, 'F6', 'VVNB', 'VVTS', 'INCOMPLETE'),
    (7, 0, 0, 'LD', 'DEP', '190700', None, 'F7', 'VVNB', 'ZGGG', 'COMPLETED'),
    (8, 0, 0, 'LD', 'ARR', None, '190900', 'F8', 'ZGGG', 'VVTS', 'COMPLETED'),
    (9, 0, 0, 'LD', 'CNL', '190700', '190900', 'F9', 'VVNB', 'VVTS', 'CANCELLED'),
    (10, 0, 0, 'O/F', 'DEP', '190700', None, 'F10', 'VVNB', 'ZGGG', 'COMPLETED'),
    (11, 0, 0, 'O/F', 'FPL', None, None, 'F11', 'ZGGG', 'VTBS', 'INCOMPLETE'),
    (12, 0, 0, 'O/F', 'CNL', None, None, 'F12', 'ZGGG', 'VTBS', 'CANCELLED'),
    (13, 0, 0, 'LD', 'ARR', '190700', '190900', None, 'VVNB', 'VVTS', 'COMPLETED'),
    (14, -1, 0, 'LD', 'ARR', '180700', '180900', 'F14', 'VVNB', 'VVTS', 'COMPLETED'),
    (15, 0, 0, 'O/F', 'ARR', None, '190900', 'F15', 'ZGGG', 'VVTS', 'COMPLETED'),
    (16, 1, 0, 'LD', 'ARR', '200700', '200900', 'F16', 'VVNB', 'VVTS', 'COMPLETED'),
    (17, 0, 0, 'LD', 'ARR', '190700', '190900', 'F1', 'VVNB', 'VVTS', 'COMPLETED'),
]
cancelled_ids = {1, 2, 3, 4, 10, 17}
connection = sqlite3.connect(":memory:")
connection.create_function("TRIM", 1, lambda v: None if v is None or not str(v).strip() else str(v).strip())
connection.create_function("NVL", 2, lambda a, b: b if a is None else a)


def to_char(value, fmt):
    date = DAY + dt.timedelta(days=value)
    if fmt == "YYYY-MM-DD":
        return date.strftime("%Y-%m-%d")
    assert fmt == "DD-Mon-YY"
    return f"{date.day:02d}-Nov-{date.year % 100:02d}"


connection.create_function("TO_CHAR", 2, to_char)
connection.execute("CREATE TABLE T_DAY_FLIGHTS_GOINGON (ID, FLIGHTDATE, PERMTYPE, LETTER_TYPE, ATD, ATA, FLIGHTNBR, FROM_AIRP, TO_AIRP)")
connection.execute("CREATE TABLE T_FLIGHTCANCEL (FLIGHTDATE, CALLSIGN, FROM_AIRP, TO_AIRP)")
connection.executemany("INSERT INTO T_DAY_FLIGHTS_GOINGON VALUES (?,?,?,?,?,?,?,?,?)",
                       [(r[0], r[1] + r[2] / 86400, *r[3:10]) for r in flights])
date_text = to_char(0, "DD-Mon-YY")
connection.executemany("INSERT INTO T_FLIGHTCANCEL VALUES (?,?,?,?)", [
    (date_text, 'F1', 'VVNB', 'VVTS'), (date_text, 'F1', 'VVNB', 'VVTS'),
    (date_text, 'F2', 'VVNB', 'VVTS'), (date_text, 'F3', 'VVNB', 'ZGGG'),
    (date_text, 'F4', 'ZGGG', 'VVNB'), (date_text, 'F4', 'ZGGG', 'VVNB'),
    (date_text, 'F10', 'VVNB', 'ZGGG'),
    ('18-Nov-26', 'F5', 'VVNB', 'VVTS'),  # Different day must remain.
    (date_text, 'OTHER', 'VVNB', 'VVTS'),  # Different callsign must remain.
    (date_text, 'F7', 'VVCR', 'ZGGG'),  # Different FROM must remain.
    (date_text, 'F8', 'ZGGG', 'VVNB'),  # Different TO must remain.
    (date_text, None, 'VVNB', 'VVTS'),  # SQL NULL never equals NULL.
    (date_text, 'F15', 'zggg', 'VVTS'),  # Do not add case folding to user's match.
])
for permit in ['LD', 'O/F']:
    for airport in [None, 'VVNB', 'VVTS', 'ZGGG', 'VTBS', 'NONE']:
        selected = [r for r in flights if r[1] == 0 and r[0] not in cancelled_ids and r[3] == permit
                    and (airport is None or airport in r[8:10])]
        row = connection.execute(queries['ChartReport'], {'v_day': 0, 'v_airport': airport, 'v_permtype': permit}).fetchone()
        expected = (len(selected), *[sum(r[10] == state for r in selected) for state in ['COMPLETED', 'INCOMPLETE', 'CANCELLED']])
        check(row == ('2026-11-19', permit, *expected))
        check(row[2] == sum(row[3:]))

# Explicit remaining LD actual movements; CNL contributes neither side.
expected_movements = {'VVNB': (4, 0, 4), 'VVTS': (0, 3, 3)}
for airport in [None, 'VVNB', 'VVTS', 'ZGGG', 'NONE']:
    actual = connection.execute(queries['ChartReportAirports'], {'v_day': 0, 'v_airport': airport}).fetchall()
    expected = [(code, *totals) for code, totals in expected_movements.items() if airport is None or code == airport]
    check(actual == expected)
    check(all(row[1] + row[2] == row[3] for row in actual))
print(f"PASS: {checks} SQL/preservation checks, 17 flights, 13 cancellation rows, 12 KPI and 5 airport aggregates; in-memory only.")
