'use strict';
const assert = require('assert/strict');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { lexOracle } = require('../tools/compact_oracle_sql');

const sqlPath = path.join(__dirname, '../Database/Oracle/20261117_FLIGHT_DAYFLIGHT_GetDaylyFlight_GetAll_compact.sql');
const tokens = lexOracle(fs.readFileSync(sqlPath, 'utf8')).map(token => token.raw);
const upper = tokens.map(token => token.toUpperCase());
const remove = new Set();
const counts = { A: 0, D: 0 };
for (let i = 0; i < tokens.length; i++) {
    if (upper[i] !== 'NOT' || upper[i + 1] !== 'EXISTS' || upper[i + 6] !== 'T_FLIGHTCANCEL') continue;
    assert.deepEqual(upper.slice(i - 5, i), ['(', 'P_LETTER_TYPE', '=', "'CNL'", 'OR']);
    assert.equal(tokens[i + 2], '(');
    let end = i + 2, depth = 0;
    for (; end < tokens.length; end++) {
        if (tokens[end] === '(') depth++;
        else if (tokens[end] === ')' && --depth === 0) break;
    }
    assert.ok(end < tokens.length, 'Cancellation subquery must close');
    assert.equal(tokens[end + 1], ')', 'CNL OR group must close before other filters');
    const predicate = upper.slice(i, end + 1).join(' ');
    const alias = /TO_CHAR \( ([AD]) \. FLIGHTDATE/.exec(predicate);
    assert.ok(alias, 'Cancellation check must retain the original flight-date alias');
    counts[alias[1]]++;
    for (let index = i - 5; index < i; index++) remove.add(index);
    remove.add(end + 1);
}
assert.deepEqual(counts, { A: 9, D: 9 }, 'Both COUNT and cursor queries must be guarded in every branch');

// Undo only the new CNL guards and compare every remaining executable token
// against the previously verified original procedure, not a second SQL rewrite.
const restored = tokens.filter((_, index) => !remove.has(index));
const hash = crypto.createHash('sha256').update(JSON.stringify(restored)).digest('hex');
assert.equal(hash, 'cb3864f0a222c3fd95d1c895ebe09616d35e3ec1ef46850364b7ffdcce700885',
    'All original statements, filters, aliases, pagination and ordering must remain unchanged');

// Oracle WHERE retains only TRUE; NULL/empty parameters must keep old behavior.
function sqlOr(left, right) {
    if (left === true || right === true) return true;
    if (left === null || right === null) return null;
    return false;
}
let truthCases = 0;
for (const letterType of ['CNL', 'FPL', 'ARR', null, '', 'cnl', ' CNL ']) {
    for (const cancellationExists of [false, true]) {
        const isCnl = letterType === null || letterType === '' ? null : letterType === 'CNL';
        const included = sqlOr(isCnl, !cancellationExists) === true;
        assert.equal(included, letterType === 'CNL' || !cancellationExists);
        truthCases++;
    }
}
console.log('PASS: 18 guarded cancellation predicates; original token hash restored; ' + truthCases + ' truth-table cases.');
