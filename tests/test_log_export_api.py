"""Read-only cursor SQL on synthetic rows; --oracle-compile never invokes the procedure."""
import math
import pathlib
import re
import sqlite3
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
BODY = ROOT / 'Database/Oracle/20261127_PKG_LOG_body.sql'
body = BODY.read_text(encoding='utf-8-sig')
page = (ROOT / 'prjApplication/Common/Log_Export.aspx').read_text(encoding='utf-8-sig')
declaration = BODY.with_name(BODY.name.replace('_body', '_declaration')).read_text(encoding='utf-8-sig')
checks = 0


def check(condition, label):
    global checks
    assert condition, label
    checks += 1


code = re.sub(r'--[^\n]*', '', body)
check(not re.search(r'\b(INSERT|DELETE|UPDATE|COMMIT|ROLLBACK|EXECUTE\s+IMMEDIATE)\b', code, re.I), 'read only, static SQL')
check(re.search(r'CREATE OR REPLACE PACKAGE ATFM\.PKG_LOG AUTHID DEFINER AS\s+TYPE T_CURSOR IS REF CURSOR;', declaration), 'standalone definer package spec with its own cursor type')
check(re.search(r'CREATE OR REPLACE PACKAGE BODY ATFM\.PKG_LOG AS', code)
      and re.search(r'END PKG_LOG;\s*/\s*$', code), 'standalone package body with SQL script terminator')
procedure = re.search(r'PROCEDURE sp_getAllExport_New\b.*?END sp_getAllExport_New;', body, re.S)[0]
original = (ROOT / 'Database/Oracle/20261127_SYS_PKG_sp_getAllExport_New_body.sql').read_text(encoding='utf-8-sig')
original_procedure = re.search(r'PROCEDURE sp_getAllExport_New\b.*?END sp_getAllExport_New;', original, re.S)[0]
check(re.sub(r'\s+', '', procedure) == re.sub(r'\s+', '', original_procedure), 'procedure logic unchanged from earlier SYS_PKG version')
check('packageName=PKG_LOG&storeName=sp_getAllExport_New' in page and 'SYS_PKG' not in page, 'client only calls PKG_LOG')
check(re.search(r'PROCEDURE.*?\)\s*;', declaration, re.S)[0].rstrip(';').split('PROCEDURE')[1].strip()
      == re.search(r'PROCEDURE.*?\)\s*IS', body, re.S)[0].rsplit('IS', 1)[0].split('PROCEDURE')[1].strip(), 'spec/body signature identical')
check('AutoEventWireup="false"' in page and 'EnableViewState="false"' in page, 'legacy automatic load disabled without DLL')
check(not re.search(r'<asp:(?:DataGrid|LinkButton|TextBox)|__doPostBack|SP_DELETE|btnAddMenu', page, re.I), 'no old controls/delete/postback')
check('protected override void OnLoad' in (ROOT / 'prjApplication/CustomObject/PageBaseCallBack.cs').read_text(encoding='utf-8-sig'), 'base auth is override, not auto-wired handler')
check('P_PAGE_INDEX must be a positive integer' in body and 'P_PAGE_SIZE must be 25, 50, 100 or 200' in body, 'paging validated')
check('Search value exceeds allowed length' in body and "v_mode NOT IN ('LIST', 'EXPORT')" in body, 'filters/mode validated')
query = re.search(r'OPEN P_OUT_CURSOR FOR\s*(WITH.*?);', body, re.S)[1]
for name in ['v_mode', 'v_name', 'v_sqlcode', 'v_content', 'v_page_index', 'v_page_size', 'v_export_max']:
    query = re.sub(r'\b' + name + r'\b', ':' + name, query)
# SQLite integer/integer truncates; Oracle NUMBER/NUMBER retains the fraction.
query = query.replace('n.TOTAL_COUNT / :v_page_size', '(1.0 * n.TOTAL_COUNT) / :v_page_size')
db = sqlite3.connect(':memory:')
db.row_factory = sqlite3.Row
db.create_function('ROWIDTOCHAR', 1, lambda x: str(x).zfill(8))
db.create_function('CEIL', 1, math.ceil)
db.create_function('LEAST', -1, min)
db.create_function('GREATEST', -1, max)
db.execute('CREATE TABLE T_LOG (NAME TEXT, SQLCODE TEXT, ERR TEXT)')
db.executemany('INSERT INTO T_LOG VALUES(?,?,?)', [('LOG_%04d' % i, str(-i % 3), 'row %04d needle' % i) for i in range(123)])


def run(mode='LIST', page=1, size=50, name=None, code=None, content=None):
    params = dict(v_mode=mode, v_page_index=page, v_page_size=size, v_export_max=20000,
                  v_name=name.upper() if name else None, v_sqlcode=code.upper() if code else None,
                  v_content=content.upper() if content else None)
    return [dict(r) for r in db.execute(query, params)]


r = run()
check(len(r) == 50 and r[0]['TOTAL_COUNT'] == 123 and r[0]['RNUM'] == 1, 'first page and total')
r = run(page=2)
check(len(r) == 50 and r[0]['RNUM'] == 51, 'second page numbering')
r = run(page=999)
check(len(r) == 23 and r[0]['PAGE_INDEX'] == 3 and r[-1]['RNUM'] == 123, 'out of range clamps to last page')
for size in [25, 50, 100, 200]:
    check(len(run(size=size)) == min(123, size), 'allowed size ' + str(size))
check(len(run(mode='EXPORT', page=2, size=25)) == 123, 'export includes all, not current page')
check(run(content='not found')[0]['ROW_KIND'] == 'META' and run(content='not found')[0]['TOTAL_COUNT'] == 0, 'empty results retain metadata')
r = run(name='log_00', code='1', content='needle')
check(len(r) == 33 and r[0]['TOTAL_COUNT'] == 33, 'case-insensitive AND contains search')
check(run(name='%')[0]['TOTAL_COUNT'] == 0, 'percent is literal, not wildcard')
check(run(content="' OR 1=1 --")[0]['TOTAL_COUNT'] == 0, 'apostrophe handled as value')
db.execute('INSERT INTO T_LOG VALUES(NULL,NULL,NULL)')
check(run(mode='EXPORT')[-1]['NAME'] is None, 'nulls last, null cells retained')
db.execute("INSERT INTO T_LOG VALUES('LITERAL_%','-20001','A < B\nline2')")
check(run(name='_%')[0]['TOTAL_COUNT'] == 1, 'underscore plus percent literal')
check(run(content='line2')[0]['ERR'] == 'A < B\nline2', 'multiline content filter')
db.execute('DELETE FROM T_LOG')
db.executemany('INSERT INTO T_LOG VALUES(?,?,?)', [('SAME', '0', 'duplicate values')] * 20100)
r = run(mode='EXPORT')
check(len(r) == 1 and r[0]['RESULT_STATUS'] == 'LIMIT' and r[0]['ROW_KIND'] == 'META'
      and r[0]['TOTAL_COUNT'] == 20100, 'export limit never truncates silently')
r = run(page=2, size=200)
check(len(r) == 200 and len({x['LOG_ROWID'] for x in r}) == 200 and r[0]['RNUM'] == 201, 'identical values keep distinct ROWIDs')
db.execute('DELETE FROM T_LOG WHERE ROWID > 20000')
check(len(run(mode='EXPORT')) == 20000, 'exact export limit allowed')
check({x['LOG_ROWID'] for x in run(page=1)}.isdisjoint({x['LOG_ROWID'] for x in run(page=2)}), 'pages do not overlap on unchanged data')
if '--oracle-compile' in sys.argv:
    sys.path.insert(0, str(ROOT / 'tools'))
    import oracledb
    from db_config import get_connection_info
    user, password, dsn = get_connection_info()
    params = oracledb.ConnectParams()
    params.parse_connect_string(dsn)
    params.set(tcp_connect_timeout=4, retry_count=0)
    with oracledb.connect(user=user, password=password, params=params) as connection:
        connection.call_timeout = 15000
        connection.cursor().execute('DECLARE TYPE T_CURSOR IS REF CURSOR;\n' + procedure + '\nBEGIN NULL; END;')
    check(True, 'Oracle local procedure compile only; no invocation or package DDL')
print('PASS: %d Log Export SQL/static checks' % checks)
