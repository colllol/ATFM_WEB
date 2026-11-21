'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const assert = require('assert/strict');
const root = path.join(__dirname, '..');
const target = path.join(root, 'prjApplication/Day_Flights/DaylyFlight.aspx');
const source = fs.readFileSync(target, 'utf8').replace(/\r\n/g, '\n');
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
const optionWidth = (name, fallback) => {
    const option = process.argv.find(arg => arg.startsWith('--' + name + '='));
    const width = option ? Number(option.split('=')[1]) : fallback;
    assert.ok(Number.isFinite(width) && width > 0, 'Valid width option: ' + name);
    return width;
};
const craftWidth = optionWidth('craft-width', 60);
const timeWidth = optionWidth('time-width', 64);
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
const block = source.match(/        \/\* BEGIN balanced dayly route\/craft columns \*\/\n[\s\S]*?        \/\* END balanced dayly route\/craft columns \*\/\n\n/)[0];
const group = source.match(/                <colgroup class="dayly-route-craft-columns">[\s\S]*?<\/colgroup>\n/)[0];
check(source.split(block).length === 2 && source.split(group).length === 2, 'One scoped override and column group');
for (const [name, width] of [['route', 100], ['route-fpl', 100], ['craft', craftWidth]]) {
    check(block.includes('col.dayly-' + name + '-column { width: ' + width + 'px !important; }'), name + ' fixed column width');
    check(block.includes('min-width: ' + width + 'px !important;'), name + ' cells match column');
}
check(block.includes('width: max(100%, 1700px) !important;') && block.includes('min-width: 1700px !important;'), 'Extra table space preserves the earlier time widths');
check(block.includes('thead tr.Spec > td:nth-child(n+12):nth-child(-n+15)'), 'Filter range accounts for colspan=3');
check(block.includes('thead tr:last-child > th:nth-child(n+14):nth-child(-n+17)'), 'Header targets correct four columns');
check(block.includes('tbody > tr > td:nth-child(n+14):nth-child(-n+17)'), 'Rows target correct four columns');
for (const [filter, column] of [[12, 14], [13, 15]]) {
    check(block.includes('thead tr.Spec > td:nth-child(' + filter + ')'), 'Route filter cell mapping');
    check(block.includes('tbody > tr > td:nth-child(' + column + ')'), 'Route body cell mapping');
}
check(block.includes('nth-child(n+16):nth-child(-n+17)') && block.includes('max-width: ' + craftWidth + 'px !important;'), 'Both craft cells compact');
const inputs = block.slice(block.indexOf('input[type="text"]'));
check(inputs.includes('width: 100% !important;') && inputs.includes('min-width: 100% !important;')
    && inputs.includes('max-width: 100% !important;'), 'Legacy inline-width inputs fit their new cells');
check(inputs.includes('box-sizing: border-box;') && inputs.includes('padding-left: 2px !important;'), 'Input border/padding included');
check(craftWidth - 2 * (2 * 2 + 2) >= 4 * 9, 'Compact craft column has room for four-character codes');
check(source.includes('col.dayly-time-column { width: ' + timeWidth + 'px !important; }'), 'Time columns keep their configured width when ROUTE changes');

const table = source.slice(source.indexOf('<table id="grdSource"'));
const columns = [];
for (const m of table.slice(0, table.indexOf('<thead>')).matchAll(/<col\b([^>]*?)\/?\s*>/g)) {
    const span = Number((/span="(\d+)"/.exec(m[1]) || [0, 1])[1]);
    const name = (/class="([^"]+)"/.exec(m[1]) || [0, ''])[1];
    for (let i = 0; i < span; i++) columns.push(name);
}
check(columns.length === 17, 'New colgroup starts after the first 13 columns');
check(columns.slice(8, 13).every(name => name === 'dayly-time-column'), 'Time-column mappings unchanged');
check(columns.slice(13).join(',') === 'dayly-route-column,dayly-route-fpl-column,dayly-craft-column,dayly-craft-column', 'All four widths apply to intended columns');
const head = table.slice(table.indexOf('<thead>'), table.indexOf('</thead>'))
    .replace(/<%--[\s\S]*?--%>/g, '').replace(/<!--[\s\S]*?-->/g, '');
const rows = [...head.matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/g)];
const labels = [...rows.at(-1)[1].matchAll(/<th\b[^>]*>([\s\S]*?)<\/th>/g)].map(m => m[1].replace(/<[^>]+>/g, '').trim());
const filters = [...rows[0][1].matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/g)];
for (const [index, name, id] of [[14, 'ROUTE', 'txtROUTE'], [15, 'ROUTE_FPL', 'txtROUTE_TP'], [16, 'CRAFT_T', 'ddlCRAFT_T'], [17, 'CRAFT_P', 'ddlCRAFT_TP']]) {
    check(labels[index - 1] === name, 'Visible heading mapped: ' + name);
    check(filters[index - 3][1].includes('id="' + id + '"'), 'Filter mapped: ' + name);
}
const snapshot = process.argv.find(arg => arg.startsWith('--outside-sha='));
if (snapshot) check(hash(source.replace(block, '').replace(group, '')) === snapshot.slice('--outside-sha='.length), 'All content outside layout additions preserved, including JS/data logic');
const csHash = process.argv.find(arg => arg.startsWith('--codebehind-sha='));
if (csHash) check(hash(fs.readFileSync(target + '.cs', 'utf8').replace(/\r\n/g, '\n')) === csHash.slice('--codebehind-sha='.length), 'Code-behind unchanged');
const routeSnapshot = process.argv.find(arg => arg.startsWith('--route-before-sha='));
if (routeSnapshot) {
    let restored = source.replace('col.dayly-route-column { width: 100px !important; }', 'col.dayly-route-column { width: 120px !important; }');
    restored = restored.replace(/(#grdSource tbody > tr > td:nth-child\(14\) \{\s*)width: 100px !important;\s*min-width: 100px !important;/,
        '$1width: 120px !important;\n            min-width: 120px !important;');
    check(hash(restored) === routeSnapshot.slice('--route-before-sha='.length), 'Only three ROUTE widths changed; user craft/time and all other source preserved');
}
console.log('PASS: ' + checks + ' route/craft column, filter/input, mapping and preservation checks.');
