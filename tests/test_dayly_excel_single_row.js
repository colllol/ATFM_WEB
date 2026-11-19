'use strict';
const assert = require('assert/strict');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const target = process.argv[2];
assert.ok(target, 'Pass the DaylyFlight.aspx path');
const isProject = process.argv.includes('--project');
const beforeHashArg = process.argv.find(arg => arg.startsWith('--before-sha='));
const expectedBeforeHash = beforeHashArg ? beforeHashArg.slice('--before-sha='.length)
    : (isProject ? null : '7221b3e32002dc437aa70d4ed0eb91ca5a95b39e32d9b2411283cb5100c48249');
const source = fs.readFileSync(target, 'utf8').replace(/\r\n/g, '\n');
let patch = fs.readFileSync(path.join(__dirname,
    '../Deploy_Patches/20261119_DaylyFlight_excel_single_row.patch'), 'utf8').replace(/\r\n/g, '\n');
if (isProject) {
    const start = source.indexOf('        function exportExel(_html) {');
    const end = source.indexOf('        function destroyClickedElement', start);
    const continuationIndent = source.slice(start, end).match(/^([ \t]+)\+ "<\/thead>"/m);
    assert.ok(continuationIndent, 'Export header continuation indentation found');
    patch = patch.replace(/^([ +\-]) {20}(?=\+ )/gm, '$1' + continuationIndent[1]);
}
let checks = 0;
function check(value, message) {
    assert.ok(value, message);
    checks++;
}
function reverseExportPatch(text) {
    const hunks = [];
    let current = null;
    for (const line of patch.split('\n')) {
        if (line.startsWith('@@')) {
            current = { before: [], after: [] };
            hunks.push(current);
        } else if (current && /^[ +\-]/.test(line)) {
            if (line[0] !== '+') current.before.push(line.slice(1));
            if (line[0] !== '-') current.after.push(line.slice(1));
        }
    }
    check(hunks.length === 3, 'Three narrow JavaScript-only patch hunks');
    for (const hunk of hunks.reverse()) {
        const after = hunk.after.join('\n');
        const before = hunk.before.join('\n');
        check(text.split(after).length === 2, 'Each new patch fragment occurs exactly once');
        text = text.replace(after, before);
    }
    return text;
}
const restored = reverseExportPatch(source);
if (expectedBeforeHash) {
    check(crypto.createHash('sha256').update(restored).digest('hex') === expectedBeforeHash,
        'Every other byte (normalized line endings) matches the target file before this fix');
}
const exportStart = source.indexOf('        function exportExel(_html) {');
const exportEnd = source.indexOf('        function destroyClickedElement', exportStart);
const restoredStart = restored.indexOf('        function exportExel(_html) {');
const restoredEnd = restored.indexOf('        function destroyClickedElement', restoredStart);
check(exportStart > 0 && exportEnd > exportStart, 'Normal Excel export function found');
check(source.slice(0, exportStart) === restored.slice(0, restoredStart),
    'No changes before normal Excel export, including search/callback/MOVEFINISH');
check(source.slice(exportEnd) === restored.slice(restoredEnd),
    'No changes after normal Excel export');
function runExport(rows, original) {
    const state = { blobs: [], downloads: [], timers: [], revoked: [], removed: [] };
    const sandbox = {
        Date,
        Blob: function (parts, options) {
            this.parts = parts;
            this.type = options.type;
            state.blobs.push(this);
        },
        window: {
            URL: {
                createObjectURL() { return 'blob:dayly-test'; },
                revokeObjectURL(url) { state.revoked.push(url); }
            },
            setTimeout(fn, delay) { state.timers.push({ fn, delay }); }
        },
        document: {
            createElement(tag) {
                check(tag === 'a', 'Export only creates a download link');
                return { style: {}, click() {
                    state.downloads.push(this);
                    this.onclick({ target: this });
                } };
            },
            body: {
                appendChild() {},
                removeChild(node) { state.removed.push(node); }
            }
        }
    };
    vm.createContext(sandbox);
    const code = original ? restored : source;
    const start = code.indexOf('function generate_excel(html)');
    const end = code.indexOf('function GetObjectSearchExport()', start);
    vm.runInContext(code.slice(start, end), sandbox, { timeout: 1000 });
    sandbox.generate_excel(rows);
    check(state.blobs.length === 1 && state.downloads.length === 1, 'One file per export click');
    check(state.removed.length === 1, 'Temporary download link removed');
    check(/^exported_dbhdb_.*\.xls$/.test(state.downloads[0].download), 'Original filename pattern retained');
    if (!original) {
        check(state.timers.length === 1 && state.timers[0].delay === 2000,
            'Object URL cleanup scheduled after download');
        check(state.revoked.length === 0, 'Object URL remains valid during download');
        state.timers[0].fn();
        check(state.revoked[0] === 'blob:dayly-test', 'Object URL released afterwards');
        check(state.blobs[0].type === 'application/vnd.ms-excel;charset=utf-8', 'Excel UTF-8 MIME type');
    }
    return state.blobs[0].parts.join('');
}
function flightRow(values) {
    check(values.length === 18, 'Fixture matches 18 data columns');
    return '<tr">' + values.map(v => '<td><span>' + v + '</span></td>').join('') + '</tr>';
}
const route = '/W15/W1/R468/W2/Q2/W22/R471';
const remark = 'Nội dung ghi chú dài hơn hai mươi ký tự &amp; không bị cắt';
const splitAt20 = value => value.slice(0, 20) + '<br/><br/>' + value.slice(20);
const first = ['CNL', 'LD 0039A/W/CHK/2026', '', '<b>AFL295</b>', 'VVCR', 'UUEE',
    "'160750", "'161850", '', '', '', splitAt20(route),
    'ALL/ATS/ROUTE/IN/AIP</br>NEXT', 'A321', '', 'PAX', splitAt20(remark), 'R471'];
const second = ['CNL', 'LD 03974/CHK/2026', '', '<b>AIZ595</b>', 'LLBG', 'VVNB',
    "'162230", "'162230", "'171005", '', '', '/R471/R474',
    'ALL/ATS/ROUTE/IN/AIP\r\nNEXT', 'A320', '', 'PAX', 'Không mất nội dung', 'R471'];
const input = flightRow(first) + flightRow(second);
const before = runExport(input, true);
check(/<br|<\/br/i.test(before), 'Old exporter reproduces embedded line breaks');
const output = runExport(input, false);
check(output.charCodeAt(0) === 0xfeff, 'UTF-8 BOM retained for Vietnamese text');
check(output.includes("<meta charset='utf-8'/>"), 'UTF-8 declared in the exported document');
check(output.includes('white-space:nowrap;mso-wrap-style:none;'), 'Excel wrapping disabled');
check(!/<\/?br\b/i.test(output), 'No HTML line-break tags remain');
check(!/[\r\n\u2028\u2029]/.test(output), 'No literal line breaks remain');
check(!output.includes('<tr">'), 'Malformed renderer row opener repaired');
check((output.match(/<tr>/g) || []).length === 3, 'Two flights produce exactly two data rows plus header');
const tbody = output.match(/<tbody>([\s\S]*?)<\/tbody>/);
check(!!tbody, 'Data rows are inside tbody');
const bodyRows = tbody[1].match(/<tr>[\s\S]*?<\/tr>/g) || [];
check(bodyRows.length === 2, 'No missing or extra flights');
for (const row of bodyRows) {
    check((row.match(/<td\b/g) || []).length === 18, 'All 18 cells retained');
    check((row.match(/<td nowrap\b/g) || []).length === 18, 'Every data cell explicitly nowrap');
}
check((output.match(/<th nowrap\b/g) || []).length === (before.match(/<th\b/g) || []).length,
    'All existing headers retained and nowrap');
check(output.includes(route), 'Artificial split removed without adding spaces inside route codes');
check(output.includes(remark), 'Full long remark restored, including Unicode and HTML entities');
check(output.includes('ALL/ATS/ROUTE/IN/AIP NEXT'), 'Existing route line break becomes a space');
check(output.includes('<b>AFL295</b>') && output.includes('<b>AIZ595</b>'), 'Callsign bold formatting retained');
for (const time of ["'160750", "'161850", "'162230", "'171005"]) {
    check(output.includes(time), 'Time text/leading zero marker retained: ' + time);
}
for (const lineBreak of ['<br>', '<BR/>', '<br />', '</br>', '</BR >',
    '<br style="color:red">', '\r\n', '\r', '\n', '\u2028', '\u2029',
    '&#10;', '&#13;', '&#x0A;', '&#X0d;']) {
    const values = Array(18).fill('');
    values[3] = '<b>TEST001</b>';
    values[16] = 'A' + lineBreak + 'B';
    const html = runExport(flightRow(values), false);
    check(html.includes('A B'), 'Line break flattened: ' + JSON.stringify(lineBreak));
    check((html.match(/<tr>/g) || []).length === 2, 'Line break does not create another flight row');
}
const many = runExport(Array(6000).fill(flightRow(first)).join(''), false);
check((many.match(/<tr>/g) || []).length === 6001, 'All 6000 flights exported once, no truncation');
check(!/<\/?br\b/i.test(many), 'Large export contains no multiline cells');
const empty = runExport('', false);
check(empty.includes('<tbody></tbody>'), 'Empty result has no phantom flight row');
console.log('PASS: ' + checks + ' checks; one row per flight, full content, no wrapping, JavaScript-only change.');
