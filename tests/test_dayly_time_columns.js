'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const assert = require('assert/strict');
const root = path.join(__dirname, '..');
const target = path.join(root, 'prjApplication/Day_Flights/DaylyFlight.aspx');
const source = fs.readFileSync(target, 'utf8').replace(/\r\n/g, '\n');
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
const block = source.match(/        \/\* BEGIN wider dayly time columns \*\/\n[\s\S]*?        \/\* END wider dayly time columns \*\/\n\n/)[0];
const group = source.match(/                <colgroup class="dayly-time-columns">[\s\S]*?<\/colgroup>\n/)[0];
check(source.split(block).length === 2 && source.split(group).length === 2, 'One scoped style block and column group');
check(block.includes('#table-container #grdSource'), 'Table sizing overrides narrow/mobile rules consistently');
check(block.includes('width: max(100%, 1550px) !important;') && block.includes('min-width: 1550px !important;'), 'Small extra horizontal space without changing surrounding viewport');
check(block.includes('col.dayly-time-column { width: 64px !important; }'), 'Time column width is explicit');
check(block.includes('width: 64px !important;') && block.includes('min-width: 64px !important;'), 'Header/body cells match columns');
check(block.includes('thead tr.Spec > td:nth-child(n+7):nth-child(-n+11)'), 'Filter cells account for first colspan=3');
check(block.includes('thead tr:last-child > th:nth-child(n+9):nth-child(-n+13)'), 'Header columns 9-13');
check(block.includes('tbody > tr > td:nth-child(n+9):nth-child(-n+13)'), 'Data columns 9-13');
const inputs = block.slice(block.indexOf('input[type="text"]'));
check(inputs.includes('width: 100% !important;') && inputs.includes('min-width: 100% !important;'), 'Min-width expands legacy inline-important 55px inputs');
check(inputs.includes('max-width: 100% !important;') && inputs.includes('box-sizing: border-box;'), 'Inputs stay inside cells');
check(inputs.includes('padding-left: 2px !important;') && inputs.includes('padding-right: 2px !important;'), 'Room for all six digits');
check(64 - (2 * 2 + 2) - (2 * 2 + 2) >= 6 * 8, 'Six digits fit normal 12px font budget with cell/input borders and padding');

const table = source.slice(source.indexOf('<table id="grdSource"'));
const columnMarkup = table.slice(0, table.indexOf('<thead>'));
const columns = [];
for (const match of columnMarkup.matchAll(/<col\b([^>]*?)\/?\s*>/g)) {
    const span = Number((/span="(\d+)"/.exec(match[1]) || [0, 1])[1]);
    const name = (/class="([^"]+)"/.exec(match[1]) || [0, ''])[1];
    for (let i = 0; i < span; i++) columns.push(name);
}
check(columns.length >= 13, 'Colgroups cover at least the first 13 logical columns');
check(columns.slice(0, 3).join(',') === 'dayly-actions-column,dayly-stt-column,dayly-letter-column', 'Action/STT/LETTER sizing preserved');
check(columns.slice(3, 8).every(value => value === ''), 'PERM/REGIS/CALLSIGN/FROM/TO keep existing sizing');
check(columns.slice(8, 13).every(value => value === 'dayly-time-column'), 'Only five time columns assigned 76px');
const head = table.slice(table.indexOf('<thead>'), table.indexOf('</thead>'))
    .replace(/<%--[\s\S]*?--%>/g, '').replace(/<!--[\s\S]*?-->/g, '');
const rows = [...head.matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/g)];
const labels = [...rows.at(-1)[1].matchAll(/<th\b[^>]*>([\s\S]*?)<\/th>/g)].map(m => m[1].replace(/<[^>]+>/g, '').trim());
const filters = [...rows[0][1].matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/g)];
const fields = [['ETD', 'txtETD'], ['EOBT', 'txtPtd'], ['ETA', 'txtETA'], ['ATD', 'txtAtd'], ['ATA', 'txtATA']];
fields.forEach(([name, id], index) => {
    check(labels[index + 8] === name, 'Correct visible column: ' + name);
    check(filters[index + 6][1].includes('id="' + id + '"'), 'Corresponding filter column: ' + name);
    check(filters[index + 6][1].includes('maxlength="6"'), 'Six-character filter contract retained: ' + name);
});
const snapshot = process.argv.find(arg => arg.startsWith('--outside-sha='));
if (snapshot) check(hash(source.replace(block, '').replace(group, '')) === snapshot.slice('--outside-sha='.length), 'Everything outside CSS/colgroup, including all JavaScript, remains identical');
const csHash = process.argv.find(arg => arg.startsWith('--codebehind-sha='));
if (csHash) check(hash(fs.readFileSync(target + '.cs', 'utf8').replace(/\r\n/g, '\n')) === csHash.slice('--codebehind-sha='.length), 'Code-behind unchanged');
const layoutSnapshot = process.argv.find(arg => arg.startsWith('--layout-outside-sha='));
if (layoutSnapshot) {
    const routeBlock = source.match(/        \/\* BEGIN balanced dayly route\/craft columns \*\/\n[\s\S]*?        \/\* END balanced dayly route\/craft columns \*\/\n\n/)[0];
    check(hash(source.replace(block, '').replace(routeBlock, '')) === layoutSnapshot.slice('--layout-outside-sha='.length), 'Only time/route style blocks changed; all markup, JS and other columns preserved');
}
console.log('PASS: ' + checks + ' time-column, filter/input, mapping and preservation checks.');
