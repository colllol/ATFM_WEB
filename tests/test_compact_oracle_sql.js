const assert = require('assert/strict');
const { lexOracle, compactOracle, verifyTokens, tokenHash } = require('../tools/compact_oracle_sql');
let count = 0;
function check(input) {
    const output = compactOracle(input);
    assert.equal(verifyTokens(input, output), lexOracle(input).length);
    assert.equal(tokenHash(input), tokenHash(output));
    count++;
    return output;
}
check("BEGIN\n  a := 'a  b -- keep /* text */'; -- omit\nEND;\n");
check("SELECT 'it''s', N'Điện văn', n'ABC', \"Mixed Case\".\"A\"\"B\" FROM DUAL;");
check("SELECT q'[a ' -- /* b]', Q'{x } y}', nq'<N '' text>', q'!a  b!' FROM dual;");
check("BEGIN a := 'first\r\n  second'; END;");
check('SELECT a /* old comment */ . b, 1- -2, 1 / * / 2 FROM x;');
check('SELECT /*+ INDEX(t ix) */ a FROM t;');
const hint = check('SELECT --+ INDEX(t ix)\n a\n FROM t;');
assert.ok(/--\+ INDEX\(t ix\)\n/.test(hint)); count++;
check('BEGIN x:=1.25e-3; y:=.5; z:=1D; FOR i IN 1..10 LOOP NULL; END LOOP; END;');
check('BEGIN\n NULL;\nEND;\n/\n');
assert.throws(() => compactOracle("BEGIN x:='broken; END;"), /Unterminated/); count++;
assert.throws(() => compactOracle('SELECT /* broken'), /Unterminated/); count++;
assert.throws(() => verifyTokens('SELECT 1 FROM dual;', 'SELECT 2 FROM dual;'), /Changed token/); count++;
assert.throws(() => verifyTokens("SELECT 'a  b' FROM dual;", "SELECT 'a b' FROM dual;"), /Changed token/); count++;
const stripped = check('BEGIN\n -- historical code\n /* old statement */ NULL;\nEND;');
assert.ok(!stripped.includes('historical')); count++;
console.log('PASS: ' + count + ' Oracle compaction checks.');
