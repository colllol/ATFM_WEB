"""Offline guarded-rewrite fixtures; optional anonymous Oracle helper tests only. Never deploys a package."""
import pathlib
import re
import sys
import fnmatch

ROOT = pathlib.Path(__file__).resolve().parents[1]
sql = (ROOT / 'Database/Oracle/20261119_MESSAGE_PKG_inbox_origin.sql').read_text(encoding='utf-8')
original = (ROOT / 'Database/Oracle/20260718_MESSAGE_PKG_optimize_inbox_log.sql').read_text(encoding='utf-8')
old_expr = re.search(r"C_OLD_EXPR CONSTANT VARCHAR2\(512\) :=\s*'(.*?)';", sql, re.S)[1]
old_filter = re.search(r"C_OLD_FILTER CONSTANT VARCHAR2\(512\) := q'~(.*?)~';", sql, re.S)[1]
new_filter = re.search(r"C_NEW_FILTER CONSTANT VARCHAR2\(512\) := q'~(.*?)~';", sql, re.S)[1]
patterns = [re.compile(pattern.replace('[[:space:]]', r'\s'), re.I) for pattern in (old_expr, old_filter, new_filter)]
assert all(len(pattern.encode('utf-8')) <= 512 for pattern in (old_expr, old_filter, new_filter))
assert "IF USER <> 'ATFM'" in sql and 'L_VALID <> 2' in sql
assert "COLUMN_NAME = 'ORIGIN'" in sql and "STATUS = 'VALID'" in sql
assert 'ExecuteBody(L_ORIGINAL)' in sql and 'L_SEEN <> 2' in sql
assert 'IF L_CHANGED > 0 THEN' in sql and 'IF L_ATTEMPTED THEN' in sql
assert "ATTRIBUTE = 'ERROR'" in sql
checks = 0

def check(value):
    global checks
    assert value
    checks += 1

def routine(text, name):
    return re.search(r'\bPROCEDURE\s+' + name + r'\b.*?\bEND\s+' + name + r'\s*;', text, re.I | re.S)[0]

def patch(text, expected):
    refs, old, new = [len(pattern.findall(text)) for pattern in patterns]
    if old == expected and refs == expected and new == 0:
        return patterns[0].sub('UPPER(r.ORIGIN)', text)
    if old == 0 and refs == 0 and new == expected:
        return text
    raise ValueError('Unexpected procedure structure')

names = [('GetInboxBySearch', 1), ('GetInboxBySearchLogFile', 2)]
patched_source = original
for name, expected in names:
    before = routine(original, name)
    after = patch(before, expected)
    check(len(patterns[1].findall(before)) == expected)
    check(len(patterns[2].findall(after)) == expected)
    check(not patterns[0].search(after))
    restored = re.sub(r'UPPER\(r\.ORIGIN\)', lambda m: next(patterns[0].finditer(before)).group(), after)
    # Token comparison is case-insensitive outside SQL string literals.
    tokenize = lambda s: [t if t.startswith("'") else t.upper() for t in re.findall(r"'(?:''|[^'])*'|\w+|[^\s]", s)]
    check(tokenize(restored) == tokenize(before))
    check(patch(after, expected) == after)
    check(len(patterns[2].findall(patch(before.swapcase(), expected))) == expected)
    patched_source = patched_source.replace(before, after)
    for bad in [before.replace('p_origin', 'p_other'), before + '\nSELECT UPPER(r.FROM_PL) FROM DUAL;',
                before.replace('r.from_pl', 'r.sender_address').replace('r.FROM_PL', 'r.sender_address')]:
        try:
            patch(bad, expected)
            raise AssertionError('Unexpected structure was accepted')
        except ValueError:
            check(True)

check(len(patterns[2].findall(patched_source)) - len(patterns[2].findall(original)) == 3)
for name in ['GetInboxDetailBy', 'GetInboxDetailByLogFile', 'message_send_one_origin', 'message_send_one_amhs']:
    check(routine(original, name) == routine(patched_source, name))

# Verify the distinction that caused the bug: recipient FROM_PL must not match Origin.
rows = [dict(ID=1, ORIGIN='VVNBZGZX', FROM_PL='VVTSZPZX'),
        dict(ID=2, ORIGIN='VVTSZPZX', FROM_PL='VVNBZGZX'),
        dict(ID=3, ORIGIN=None, FROM_PL='VVNBZGZX')]
def search_origin(keyword):
    key = (keyword or '').strip().upper()
    return [row['ID'] for row in rows if not key or fnmatch.fnmatchcase((row['ORIGIN'] or '').upper(), '*' + key.replace('%', '*').replace('_', '?') + '*')]
check(search_origin(' vvnb ') == [1])
check(search_origin('VVTS') == [2])
check(search_origin('') == [1, 2, 3])
check(search_origin(None) == [1, 2, 3])
check(search_origin('NO_MATCH') == [])
bodies = (ROOT / 'Database/Oracle/20261119_MESSAGE_PKG_inbox_origin_bodies.sql').read_text(encoding='utf-8')
for name, expected in names:
    fragment = routine(bodies, name)
    without_comments = lambda text: re.sub(r'--[^\r\n]*', '', text)
    check(tokenize(without_comments(fragment)) == tokenize(without_comments(routine(patched_source, name))))
    check(len(patterns[2].findall(fragment)) == expected and not patterns[0].search(fragment))
print('PASS:', checks, 'offline predicate/guard/idempotence/source-preservation fixtures; no database changes.', flush=True)

if '--oracle' in sys.argv:
    sys.path.insert(0, str(ROOT / 'tools'))
    from db_config import get_connection_info
    import oracledb
    u, p, d = get_connection_info()
    # Compile and call only PatchRoutine inside an anonymous block; no DDL.
    declarations = sql.split('    PROCEDURE AppendText', 1)[0].split('DECLARE', 1)[1]
    helper = re.search(r'    FUNCTION PatchRoutine.*?    END PatchRoutine;', sql, re.S)[0]
    block = 'DECLARE\n' + declarations + helper + '\nBEGIN :RESULT := PatchRoutine(:SOURCE, :EXPECTED); END;'
    try:
        with oracledb.connect(user=u, password=p, dsn=d, tcp_connect_timeout=5, retry_count=0) as connection:
            connection.call_timeout = 10000
            with connection.cursor() as cursor:
                for name, expected in names:
                    before = routine(original, name)
                    output = cursor.var(oracledb.DB_TYPE_CLOB)
                    cursor.setinputsizes(SOURCE=oracledb.DB_TYPE_CLOB)
                    cursor.execute(block, RESULT=output, SOURCE=before, EXPECTED=expected)
                    actual = output.getvalue().read()
                    check(actual == patch(before, expected))
                print('PASS: Oracle anonymous PatchRoutine compilation/results; no package deployed.', flush=True)
    except oracledb.Error as error:
        print('Oracle helper verification unavailable:', type(error).__name__, str(error), flush=True)
        sys.exit(2)
