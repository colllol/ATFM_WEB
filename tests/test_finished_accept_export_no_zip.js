'use strict';
const assert = require('assert/strict');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const root = path.join(__dirname, '..');
const source = fs.readFileSync(path.join(root, 'prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx'), 'utf8').replace(/\r\n/g, '\n');
const hash = text => crypto.createHash('sha256').update(text).digest('hex');
const start = source.indexOf('        function getExportPostfix()');
const end = source.indexOf('        function RenderTableKhExport(data)', start);
const helperEnd = source.indexOf('        function generate_excel(', start);
assert.ok(start > 0 && end > start && helperEnd > start);
assert.ok(!/\b(exportZipThreshold|createZipExportBlob|zipCrc32|zipDosDateTime|writeZipLocalHeader|CompressionStream)\b/.test(source), 'ZIP code removed');
assert.ok(!source.includes('application/zip') && !source.includes("'.zip'"), 'No ZIP download');
let checks = 3;
for (const [flag, value] of [
    ['--outside-sha=', source.slice(0, start) + source.slice(end)],
    ['--helper-sha=', source.slice(start, helperEnd)]
]) {
    const arg = process.argv.find(item => item.startsWith(flag));
    if (arg) { assert.equal(hash(value), arg.slice(flag.length), 'Existing content preserved: ' + flag); checks++; }
}
function check(value, message) { assert.ok(value, message); checks++; }
function run(count, html) {
    const state = { blobs: [], links: [], timers: [], revoked: [], removed: [] };
    const body = {
        appendChild(link) { link.parentNode = body; },
        removeChild(link) { state.removed.push(link); link.parentNode = null; }
    };
    const context = {
        Date,
        Blob: function(parts, options) { this.parts = parts; this.type = options.type; state.blobs.push(this); },
        document: { body, createElement() {
            return { style: {}, click() { state.links.push(this); } };
        } },
        window: {
            URL: {
                createObjectURL() { return 'blob:excel-test'; },
                revokeObjectURL(url) { state.revoked.push(url); }
            },
            setTimeout(fn, ms) { state.timers.push({ fn, ms }); }
        },
        createZipExportBlob() { throw new Error('ZIP must never run'); },
        alert() { throw new Error('No ZIP fallback alert expected'); }
    };
    vm.createContext(context);
    vm.runInContext(source.slice(start, end), context, { timeout: 1000 });
    context.generate_excel(html, count);
    check(state.links.length === 1 && state.blobs.length === 1, 'Exactly one direct Excel download: ' + count);
    check(state.links[0].download.endsWith('.xls') && state.links[0].download.startsWith('exported_finished_flight_'), 'Existing Excel filename retained');
    check(state.blobs[0].type === 'application/vnd.ms-excel;charset=utf-8', 'Excel UTF-8 MIME retained');
    check(state.blobs[0].parts.join('') === '\ufeff' + html, 'Full HTML/title/selected columns/Unicode retained without rewriting');
    check(state.revoked.length === 0 && state.removed.length === 0, 'Download remains available before deferred cleanup');
    check(state.timers.length === 1 && state.timers[0].ms === 1000, 'Existing cleanup timer retained');
    state.timers[0].fn();
    check(state.revoked[0] === 'blob:excel-test' && state.removed[0] === state.links[0], 'Object URL/link cleaned up');
}
const html = '<table><thead><tr><th>CALLSIGN</th><th>Ghi chú</th></tr></thead>'
    + '<tbody><tr><td>HVN7203</td><td>Tiếng Việt &amp; dữ liệu</td></tr></tbody></table>';
for (const count of [undefined, 0, 1, 10000, 10001, 100000]) run(count, html);
run(10001, '<table><tbody>' + '<tr><td>0345</td></tr>'.repeat(10001) + '</tbody></table>');
check((source.match(/generate_excel\(filterExportColumns\(strHtml\), data\.ListValue\.length\)/g) || []).length === 2,
    'Finished and Cancel export flows still share the existing column-filtered download');
console.log('PASS: ' + checks + ' checks; all row counts download .xls directly, no ZIP, full content and existing flows preserved.');
