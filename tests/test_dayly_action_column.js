'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const assert = require('assert/strict');
const target = process.argv[2] && !process.argv[2].startsWith('--') ? process.argv[2]
    : path.join(__dirname, '../prjApplication/Day_Flights/DaylyFlight.aspx');
const source = fs.readFileSync(target, 'utf8').replace(/\r\n/g, '\n');
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
const block = source.match(/        \/\* BEGIN compact dayly number\/status columns \*\/\n[\s\S]*?        \/\* END compact dayly number\/status columns \*\/\n\n/);
check(block, 'Explicit scoped column-width override found');
const css = block[0];
const columns = '                <colgroup>\n'
    + '                    <col class="dayly-actions-column" />\n'
    + '                    <col class="dayly-stt-column" />\n'
    + '                    <col class="dayly-letter-column" />\n'
    + '                </colgroup>\n';
check(source.split(columns).length === 2, 'One colgroup restores fixed-layout column sizing');
check(source.indexOf(columns) < source.indexOf('<thead>', source.indexOf('id="grdSource"')), 'Columns declared before first merged header');
for (const [name, width] of [['actions', 76], ['stt', 32], ['letter', 42]]) {
    check(css.includes('col.dayly-' + name + '-column { width: ' + width + 'px !important; }'), name + ' explicit column width');
}
for (const [index, width] of [[2, 32], [3, 42]]) {
    const selector = '#grdSource tbody > tr > td:nth-child(' + index + ') {';
    const body = css.slice(css.indexOf(selector)).split('}')[0];
    check(body.includes('width: ' + width + 'px !important;'), 'Body/header width aligned: ' + index);
    check(body.includes('min-width: ' + width + 'px !important;') && body.includes('max-width: ' + width + 'px !important;'), 'Consistent min/max: ' + index);
    check(body.includes('padding-left: 1px !important;') && body.includes('padding-right: 1px !important;'), 'Compact padding: ' + index);
}
const action = css.slice(css.indexOf('#grdSource tbody > tr > td:first-child {')).split('}')[0];
check(action.includes('width: 76px !important;') && action.includes('min-width: 76px !important;') && action.includes('max-width: 76px !important;'), 'Header/body action width overrides old 96px');
check(action.includes('padding-left: 3px !important;') && action.includes('padding-right: 3px !important;'), 'Narrow action padding leaves room for icons');
check(action.includes('white-space: nowrap !important;'), 'Keep action icons on one row');
check(css.includes('width: 150px !important;') && css.includes('min-width: 150px !important;'), 'Merged header matches 76 + 32 + 42');
check(76 + 32 + 42 === 150, 'Merged column sum');
check(css.includes('width: 38px !important;') && 38 + 2 + 2 === 42, 'Full LETTER filter plus padding and borders fits');
for (const id of ['btnInput', 'btnSave', 'btnClearInput']) check(source.includes('id="' + id + '"'), 'Action retained: ' + id);
check(76 >= 3 * 20 + 2 * 2 + 2 * 3 + 2, 'Action column still fits three 20px icons/gaps/padding/borders');
check(/<td colspan="3"[^>]*>/.test(source), 'Merged action header retained');
check(source.includes('columnWidths.push(referenceRow.cells[i].getBoundingClientRect().width)'), 'Sticky offsets still measure real widths, no stale hard-coded offset');
const filter = source.match(/<select id="ddlLetter_Type"[^>]*>([\s\S]*?)<\/select>/)[1];
for (const value of ['FPL', 'DEP', 'DLA', 'CHG', 'CNL', 'ARR']) check(filter.includes('value="' + value + '"'), 'Filter retained: ' + value);

const snapshot = process.argv.find(arg => arg.startsWith('--outside-sha='));
if (snapshot) {
    const restored = source.replace(css, '').replace(columns, '');
    const hash = crypto.createHash('sha256').update(restored).digest('hex');
    assert.equal(hash, snapshot.slice('--outside-sha='.length), 'All JavaScript, APIs, unrelated CSS, markup and user changes preserved');
    checks++;
}
const actionSnapshot = process.argv.find(arg => arg.startsWith('--action-outside-sha='));
if (actionSnapshot) {
    const hash = crypto.createHash('sha256').update(source.replace(css, '')).digest('hex');
    assert.equal(hash, actionSnapshot.slice('--action-outside-sha='.length), 'Only the compact column block changed; other layout, JS and data logic preserved');
    checks++;
}
console.log('PASS: ' + checks + ' column, merged-header, filter, actions and sticky-layout checks.');
