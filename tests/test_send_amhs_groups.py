"""Read-only Oracle checks. Executes local procedures in anonymous blocks, no DDL/DML."""
import pathlib
import sys

import oracledb

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from db_config import get_connection_info

source = (ROOT / "Database/Oracle/20261115_SEND_AMHS_GROUP_PKG.sql").read_text(encoding="utf-8")
body = source.split("CREATE OR REPLACE PACKAGE BODY SEND_AMHS_GROUP_PKG AS", 1)[1].split(
    "END SEND_AMHS_GROUP_PKG;", 1
)[0]
assert not any(word in body.upper() for word in ["INSERT INTO", "DELETE FROM", "UPDATE ", "COMMIT", "EXECUTE IMMEDIATE"])
block_start = "DECLARE\n TYPE T_CURSOR IS REF CURSOR;\n"
block_end = "\nBEGIN GET_PAGE(:f,:t,:search,:size,:page,:maxid,:result); END;"
fixtures = """T_SEND_AMHS AS (
 SELECT LEVEL ID, 1 OUTBOX_ORACLE_ID, LEVEL OUTBOX_ADDRESS_ORACLE_ID, 0 ATTACH,
        CASE WHEN LEVEL=24 THEN RPAD('A',3999,'A') || 'X'
             WHEN LEVEL=25 THEN RPAD('A',3999,'A') || 'Y'
             WHEN LEVEL=23 THEN 'OTHER'
             WHEN LEVEL=26 THEN NULL ELSE 'SAME' END AS CONTENT,
        CASE WHEN LEVEL=22 THEN 'OTHER_SENDER' WHEN LEVEL=26 THEN NULL ELSE 'VVVVZGZX' END FROM_ADDRESS,
        CASE WHEN LEVEL=26 THEN NULL
             WHEN LEVEL=21 THEN RPAD('ADDR0001',250,'X')
             WHEN LEVEL=20 THEN 'A&B<Z>'
             ELSE RPAD('ADDR' || LPAD(LEVEL,4,'0'),250,'X') END RECIPIENT_ADDRESS,
        0 PRIORITY, CASE WHEN LEVEL=1 THEN 'NEEDLE_OLD_SUBJECT' ELSE 'TEST' END SUBJECT,
        TIMESTAMP '2026-11-15 00:00:00' OUTBOX_TIME, 'test.tpl' TPL_FILE_NAME,
        'EXPORTED' SEND_STATUS,
        TIMESTAMP '2026-11-15 00:00:00' + NUMTODSINTERVAL(LEVEL,'SECOND') EXPORTED_AT
 FROM DUAL CONNECT BY LEVEL <= 26
), DATE_ROWS AS"""
synthetic = body.replace("WITH DATE_ROWS AS", "WITH " + fixtures)


def run(connection, sql_body, search=None, size=500, page=0, maxid=26, date="15-11-2026"):
    with connection.cursor() as cursor:
        out = cursor.var(oracledb.CURSOR)
        cursor.execute(
            block_start + sql_body + block_end,
            f=date, t=date, search=search, size=size, page=page, maxid=maxid, result=out,
        )
        result = out.getvalue()
        try:
            names = [field[0] for field in result.description]
            rows = []
            for values in result:
                row = dict(zip(names, values))
                address = row["RECIPIENT_ADDRESS"]
                if hasattr(address, "read"):
                    row["RECIPIENT_ADDRESS"] = address.read()
                rows.append(row)
            return rows
        finally:
            result.close()


user, password, dsn = get_connection_info()
with oracledb.connect(user=user, password=password, dsn=dsn, tcp_connect_timeout=5, retry_count=0) as connection:
    connection.call_timeout = 30000
    rows = run(connection, synthetic)
    assert len(rows) == 6 and all(row["SUMRECORD"] == 6 for row in rows)
    group = next(row for row in rows if row["ID"] == 21)
    assert group["SEND_COUNT"] == 21 and group["ADDRESS_COUNT"] == 20
    assert len(group["RECIPIENT_ADDRESS"]) > 4000 and "A&B<Z>" in group["RECIPIENT_ADDRESS"]
    assert "A&amp;" not in group["RECIPIENT_ADDRESS"]
    assert len([row for row in rows if row["CONTENT"] and len(row["CONTENT"]) == 4000]) == 2
    assert len([row for row in rows if row["CONTENT"] == "SAME"]) == 2
    assert next(row for row in rows if row["ID"] == 26)["ADDRESS_COUNT"] == 0
    print("PASS: exact content, sender groups, recipients deduplicated, CLOB >4000 and XML characters", flush=True)
    assert [row["ID"] for row in run(connection, synthetic, size=2)] == [26, 25]
    assert [row["ID"] for row in run(connection, synthetic, size=2, page=1)] == [24, 23]
    for term in ["ADDR0001", "NEEDLE_OLD_SUBJECT"]:
        matched = run(connection, synthetic, search=term)
        assert len(matched) == 1 and matched[0]["ADDRESS_COUNT"] == 20
    limited = run(connection, synthetic, maxid=20)
    assert len(limited) == 1 and limited[0]["ID"] == 20 and limited[0]["SEND_COUNT"] == 20
    print("PASS: pagination, group-level search and ID high-water mark", flush=True)
    with connection.cursor() as cursor:
        cursor.execute("SELECT MAX(EXPORTED_AT) FROM T_SEND_AMHS")
        latest = cursor.fetchone()[0]
    date = latest.strftime("%d-%m-%Y") if latest else "15-11-2026"
    live = run(connection, body, size=3, maxid=None, date=date)
    print("PASS: actual history query (%s grouped sample rows); no package deployed" % len(live))
