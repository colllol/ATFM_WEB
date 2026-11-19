'use strict';
const assert = require('assert/strict');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const root = path.join(__dirname, '..');
const source = fs.readFileSync(path.join(root, 'prjApplication/Permission/SearchPermissionAdv.js'), 'utf8').replace(/\r\n/g, '\n');
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
assert.equal(hash(fs.readFileSync(path.join(root, 'prjApplication/Permission/SearchPermissionAdv.aspx.cs'))),
    '4030a819b2e1565a163015a9ebd1b14d8a549c22730f89ebe96423290a56f1f2', 'C# WebMethods unchanged');
assert.equal(hash(fs.readFileSync(path.join(root, 'prjApplication/Permission/SearchPermissionAdvExport.ashx.cs'))),
    '6d0c520d6cb9de8c260732b60ec897d8387e31ab0b0a7fe45243252cd709f9a9', 'C# export handler unchanged');
const page = fs.readFileSync(path.join(root, 'prjApplication/Permission/SearchPermissionAdv.aspx'), 'utf8');
assert.equal(hash(page.replace('SearchPermissionAdv.js?v=20261119-3', 'SearchPermissionAdv.js?v=20261019-1')
    .replace('<th>ISACCEPT</th>', '<th>STATUS</th>')
    .replace(/[ \t]+(?=\r?$)/gm, '')),
    'e7fc05b70b858bb210b8ca34cbb0d6b5842f869e64439e458ab19f0916a760c1', 'ASPX only changes status heading and JavaScript cache version; incidental trailing whitespace ignored');
let unchanged = source.slice(0, source.indexOf('    function post(')) + source.slice(source.indexOf('    function esc('));
unchanged = unchanged.slice(0, unchanged.indexOf('    function exportExcel('))
    + unchanged.slice(unchanged.indexOf('    function flightRowsHtml('));
unchanged = unchanged.replace('    var exportPending = false;\n', '')
    .replace(/flight\.IsAccept/g, 'flight.Status').replace(/<th>ISACCEPT<\/th>/g, '<th>STATUS</th>')
    .replace("document.getElementById('spaExportExcel').disabled = !enabled || exportPending;",
        "document.getElementById('spaExportExcel').disabled = !enabled;");
assert.equal(hash(unchanged), 'e1f44dad28f2d8bd1b6df1f28a6b19b625e4706c9faebead02b33221e779dd77',
    'Search/render/column filters/paging/detail cache/PDF/initialization unchanged');
assert.ok(!source.includes("window.location.pathname + '/' + method") && !source.includes('SearchPermissionAdvExport.ashx'),
    'No direct WebMethod/handler data calls remain');
let checks = 5;
function check(condition, message) { assert.ok(condition, message); checks++; }
const script = source.slice(0, source.indexOf("    if (document.readyState === 'loading')")) + [
    'window.testAdv = { post:post, search:search, exportExcel:exportExcel,',
    'downloadExcelRows:downloadExcelRows, getPermissionDetail:getPermissionDetail,',
    'flightRowsHtml:flightRowsHtml, inlineFlightRowsHtml:inlineFlightRowsHtml,',
    'popupDetailTableHeadHtml:popupDetailTableHeadHtml, inlineDetailTableHeadHtml:inlineDetailTableHeadHtml,',
    'applyColumnFilters:applyColumnFilters, init:init,',
    'state:function(){return {permissions:permissions,filtered:filteredPermissions,',
    'activeFrom:activeFromPermissionDate,activeTo:activeToPermissionDate,fromTime:activeFromTime,toTime:activeToTime};},',
    'seed:function(items){permissions=items;filteredPermissions=items;',
    "activeFromPermissionDate='2026-11-01';activeToPermissionDate='2026-11-19';",
    "activeFromTime='08:00';activeToTime='10:00';activeFromAirp='VVNB';activeToAirp='VVTS';",
    "activeVia='R474';activeRemark='TEST';}};})();"
].join('\n');
function setup() {
    const state = { nodes: {}, filters: [], requests: [], alerts: [], blobs: [], downloads: [], timers: [], revoked: [] };
    const encode = value => String(value).replace(/[&<>"']/g, ch =>
        ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[ch]);
    function element(id) {
        if (!state.nodes[id]) state.nodes[id] = { id, value: '', disabled: false, hidden: false,
            style: {}, innerHTML: '', textContent: '', attrs: {}, listeners: {},
            focus() {}, addEventListener(name, fn) { this.listeners[name] = fn; },
            querySelectorAll() { return []; }, getAttribute(name) { return this.attrs[name]; } };
        return state.nodes[id];
    }
    function filter(field, value) {
        const node = { value, getAttribute() { return field; }, addEventListener() {} };
        state.filters.push(node); return node;
    }
    const document = {
        getElementById: element, querySelectorAll() { return state.filters; },
        querySelector(selector) {
            const field = selector.match(/data-filter-field="([^"]+)"/)[1];
            return state.filters.find(node => node.getAttribute() === field) || null;
        },
        createElement(tag) {
            if (tag === 'div') {
                let value = '';
                return { set textContent(text) { value = text; }, get innerHTML() { return encode(value); } };
            }
            return { style: {}, click() { state.downloads.push(this); } };
        },
        body: { style: {}, appendChild() {}, removeChild() {} }, addEventListener() {}
    };
    const window = { reportApiBase: 'https://example.test/ATFM_API/', location: { pathname: '/atfm_web/Permission/SearchPermissionAdv.aspx' },
        URL: { createObjectURL(blob) { state.blobs.push(blob); return 'blob:adv-test'; },
            revokeObjectURL(url) { state.revoked.push(url); } },
        setTimeout(fn, ms) { state.timers.push({ fn, ms }); } };
    function fetch(url, options) {
        let resolve, reject;
        const promise = new Promise((a, b) => { resolve = a; reject = b; });
        state.requests.push({ url, options, reject, resolve(data, status = 200, raw) {
            resolve({ ok: status >= 200 && status < 300, status,
                text: () => Promise.resolve(raw === undefined ? JSON.stringify(data) : raw) });
        } });
        return promise;
    }
    const sandbox = { document, window, fetch, alert: message => state.alerts.push(message),
        Blob: function(parts, options) { this.parts = parts; this.type = options.type; } };
    vm.createContext(sandbox);
    vm.runInContext(script, sandbox, { timeout: 1000 });
    return { state, api: window.testAdv, element, filter, window };
}
const flush = () => new Promise(resolve => setImmediate(resolve));
const summary = (id = 101, sourceType = 'SC') => ({
    SOURCE_TYPE: sourceType, PERM_ID: id, PERMNBR: 'LD TEST', AUTHOR: 'CAA', PTYPE: 'LD',
    FTYPE: sourceType, PERM_NUMBER: '123', VERSION_NAME: 'A', PERMISSION_DATE: '19-11-2026',
    OPER: 'HVN', DETAIL_COUNT: 2
});
async function run() {
    {
        const { api, state } = setup();
        const data = { fromPermissionDate: '2026-11-01', toPermissionDate: '2026-11-19',
            fromTime: '08:00', toTime: '', fromAirp: ' vvnb ', toAirp: 'VVTS', via: 'r474', remark: 'test' };
        const pending = api.post('SearchByPermissionDate', data), req = state.requests[0];
        check(req.options.method === 'PUT' && req.url.endsWith('api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=SearchPermissionAdv'), 'Correct stored-procedure API');
        const params = JSON.parse(req.options.body);
        const sql = fs.readFileSync(path.join(root, 'Database/Oracle/20261119_A_TEST_SEARCH_SearchPermissionAdv.sql'), 'utf8');
        const spec = sql.match(/\/\*\s*(PROCEDURE SearchPermissionAdv[\s\S]*?)\*\//)[1];
        assert.deepEqual(Object.keys(params), [...spec.matchAll(/\b(P_[A-Z_]+)\s+IN\b/g)].map(m => m[1])); checks++;
        check(params.P_MODE === 'SEARCH' && params.P_FROM_PERMISSION_DATE === data.fromPermissionDate && params.P_TO_PERMISSION_DATE === data.toPermissionDate, 'Date range transported without timezone conversion');
        check(params.P_PERM_ID === 0, 'SEARCH sends numeric zero, not JSON null');
        check(params.P_FROM_TIME === '08:00' && params.P_TO_TIME === '' && params.P_VIA === 'R474' && params.P_FROM_AIRP === 'VVNB', 'Filters normalized like the existing C#');
        req.resolve({ Code: '00', ListValue: JSON.stringify([summary()]) });
        const result = await pending;
        check(result.Items[0].PermId === 101 && result.Items[0].DetailCount === 2 && result.Items[0].Version === 'A', 'Summary adapted to old UI contract');
        check(result.FromPermissionDate === '01-11-2026' && result.ToPermissionDate === '19-11-2026', 'Date captions retained');
        check(result.HasTimeFilter && result.FromTime === '08:00' && result.ToTime === '23:59', 'Open-ended time defaults retained');
        check(result.FromAirp === 'VVNB' && result.Via === 'R474' && result.Remark === 'TEST', 'Normalized active filters retained');
    }
    {
        const { api, state } = setup();
        const pending = api.post('GetPermissionDetail', { sourceType: 'NO', permId: 101, fromTime: '', toTime: '', fromAirp: '', toAirp: '', via: '', remark: '' });
        const params = JSON.parse(state.requests[0].options.body);
        check(params.P_MODE === 'DETAIL' && params.P_SOURCE_TYPE === 'NO' && params.P_PERM_ID === 101, 'Detail uses explicit SC/NO, not overlapping ID inference');
        state.requests[0].resolve({ Code: '00', ListValue: [{ ID: 201, FLIGHT_PK: 301, FLIGHTNBR: 'HVN7203',
            ETD: '0345', ETA: '0550', DAYS_FLIGHT: '19/11/2026', CRAFT_NAME: 'A321', PURPOSE_ID: 'PAX',
            REGISTRATION: null, LAST_USER: 'TEST', LAST_MODIFY: '-', MTOW: 123.5,
            ISACCEPT: 1, STATUS_VALUE: '0' }] });
        const data = await pending;
        check(data.SourceType === 'NO' && data.Flights[0].Callsign === 'HVN7203' && data.Flights[0].FlightPk === 301, 'Detail popup/inline format retained');
        check(data.Flights[0].Etd === '0345' && data.Flights[0].Eta === '0550', 'Time leading zeros retained');
        check(data.Flights[0].Registration === '' && data.Flights[0].Mtow === '123.5', 'Null/string conversion matches C#');
        check(data.Flights[0].IsAccept === '1' && !Object.hasOwn(data.Flights[0], 'Status'),
            'DETAIL displays ISACCEPT from API, never the old STATUS_VALUE');
        const cached1 = api.getPermissionDetail('SC', 101), cached2 = api.getPermissionDetail('SC', 101);
        check(cached1 === cached2 && state.requests.length === 2, 'Existing detail cache retained');
        const scParams = JSON.parse(state.requests[1].options.body);
        check(scParams.P_MODE === 'DETAIL' && scParams.P_SOURCE_TYPE === 'SC' && scParams.P_PERM_ID === 101,
            'SC DETAIL also sends the actual permission ID');
        state.requests[1].resolve({ Code: '00', ListValue: [] });
        check((await cached1).Flights.length === 0, 'Empty detail supported');
    }
    {
        const { api, state, element, filter } = setup();
        element('spaFromPermissionDate').value = '2026-11-01'; element('spaToPermissionDate').value = '2026-11-19';
        api.search();
        state.requests[0].resolve({ Code: '00', ListValue: Array.from({ length: 250 }, (_, i) => summary(i + 1, i % 2 ? 'NO' : 'SC')) });
        await flush();
        check(api.state().permissions.length === 250 && element('spaPageInfo').textContent === 'Trang 1/3', 'All masters loaded; client pagination retained');
        filter('FType', 'NO'); api.applyColumnFilters();
        check(api.state().filtered.length === 125 && element('spaPageInfo').textContent === 'Trang 1/2', 'Column filters and pagination unchanged');
        check(element('spaTotal').textContent.includes('250'), 'Filtered flights count retained');
    }
    {
        const { api, state, element, filter } = setup();
        api.seed([summary()]); filter('PermNbr', 'LD'); filter('FType', 'SC'); filter('PermissionDate', '19-11');
        const pending = api.exportExcel(); api.exportExcel();
        check(state.requests.length === 1 && element('spaExportExcel').disabled, 'No duplicate export while pending');
        const params = JSON.parse(state.requests[0].options.body);
        check(params.P_MODE === 'EXPORT' && params.P_PERMNBR === 'LD' && params.P_FTYPE === 'SC' && params.P_MASTER_DATE === '19-11', 'Column filters sent to export mode');
        check(params.P_PERM_ID === 0, 'EXPORT sends numeric zero, not JSON null');
        check(params.P_FROM_TIME === '08:00' && params.P_FROM_AIRP === 'VVNB' && params.P_REMARK === 'TEST', 'Export uses last search, not unsent edits');
        const rows = Array.from({ length: 1200 }, () => ({ SOURCE_TYPE: 'SC', PERM_ID: 101, PERMNBR: 'LD TEST',
            CALLSIGN: '<HVN7203>', ETD: '0345', ETA: '0550', REMARK: 'Ghi chú tiếng Việt & nội dung', MTOW: 0,
            ISACCEPT: 1, STATUS_VALUE: 'OLD_STATUS' }));
        state.requests[0].resolve({ Code: '00', ListValue: rows }); await pending;
        check(state.downloads.length === 1 && !element('spaExportExcel').disabled, 'Download generated and export restored');
        const html = state.blobs[0].parts.join('');
        check((html.match(/<tr>/g) || []).length === 1201, 'Excel exports all rows, not the current page');
        check((html.match(/<th>/g) || []).length === 29 && (html.match(/<td>/g) || []).length === 29 * 1200, 'All 29 export columns retained');
        check(html.includes('<th>ISACCEPT</th>') && !html.includes('<th>STATUS</th>') && !html.includes('OLD_STATUS'),
            'Excel uses the ISACCEPT header/value, not legacy status');
        check([...html.matchAll(/<tr>([\s\S]*?)<\/tr>/g)].slice(1).every(row =>
            [...row[1].matchAll(/<td>([\s\S]*?)<\/td>/g)][26][1] === '1'), 'Excel exports ISACCEPT for every row');
        check(html.includes('>0345<') && html.includes('>0550<') && html.includes('mso-number-format:"\\@"'), 'Excel times remain text');
        check(html.includes('&lt;HVN7203&gt;') && html.includes('Ghi chú tiếng Việt &amp; nội dung'), 'Excel escaped without dropping Unicode');
        check(html.includes('<td>0</td>') && html.includes('<td></td>'), 'Zero and empty cells retained');
        check(state.downloads[0].download === 'SearchPermissionAdv_20261101_20261119.xls', 'Original filename retained');
        check(state.blobs[0].parts[0] === '\ufeff' && state.blobs[0].type.includes('charset=utf-8'), 'UTF-8 BOM retained');
        check(state.timers[0].ms === 2000 && state.revoked.length === 0, 'URL not revoked too early');
        state.timers[0].fn(); check(state.revoked[0] === 'blob:adv-test', 'Download URL cleaned');
    }
    for (const sourceType of ['SC', 'NO']) {
        const { api, state } = setup();
        for (const value of [1, 0, null]) {
            const pending = api.post('GetPermissionDetail', { sourceType, permId: 234651 });
            state.requests[state.requests.length - 1].resolve({ Code: '00', ListValue: [{ ISACCEPT: value, STATUS_VALUE: 'WRONG_STATUS' }] });
            const result = await pending;
            const expected = value == null ? '' : String(value);
            check(result.Flights[0].IsAccept === expected, sourceType + ' retains ISACCEPT zero/null without guessing status');
            for (const [renderHead, renderRows] of [[api.popupDetailTableHeadHtml, api.flightRowsHtml],
                [api.inlineDetailTableHeadHtml, api.inlineFlightRowsHtml]]) {
                const head = renderHead(sourceType), html = renderRows(result);
                const cells = [...html.matchAll(/<td(?:\s[^>]*)?>([\s\S]*?)<\/td>/g)];
                check(head.includes('<th>ISACCEPT</th>') && !head.includes('<th>STATUS</th>'), sourceType + ' detail heading is ISACCEPT');
                check(cells[cells.length - 2][1] === (expected || '-') && !html.includes('WRONG_STATUS'), sourceType + ' detail cell uses actual ISACCEPT');
            }
        }
    }
    for (const method of ['SearchByPermissionDate', 'ExportPermissions']) {
        for (const permId of [undefined, null, 0, 234651, '234651']) {
            const { api, state } = setup();
            const pending = api.post(method, { fromPermissionDate: '2026-11-19',
                toPermissionDate: '2026-11-19', permId });
            const params = JSON.parse(state.requests[0].options.body);
            check(params.P_PERM_ID === 0 && typeof params.P_PERM_ID === 'number',
                method + ' ignores absent/null/stale IDs and always sends numeric zero: ' + permId);
            state.requests[0].resolve({ Code: '00', ListValue: [] });
            await pending;
        }
    }
    for (const bad of [
        { payload: { Code: '-99', Message: 'Oracle error' }, text: 'Oracle error' },
        { payload: { Code: '00', ListValue: {} }, text: 'không hợp lệ' },
        { payload: { Code: '00', ListValue: 'bad json' }, text: 'không hợp lệ' },
        { payload: { Message: 'Unauthorized' }, status: 401, text: 'Unauthorized' },
        { raw: '<html>login</html>', text: 'không hợp lệ' }
    ]) {
        const { api, state } = setup();
        const promise = api.post('SearchByPermissionDate', { fromPermissionDate: '2026-11-01', toPermissionDate: '2026-11-19' });
        state.requests[0].resolve(bad.payload, bad.status || 200, bad.raw);
        await assert.rejects(promise, error => error.message.includes(bad.text)); checks++;
    }
    {
        const { api, state, window } = setup(); window.reportApiBase = '';
        await assert.rejects(api.post('SearchByPermissionDate', {}), /cấu hình/); checks++;
        check(state.requests.length === 0, 'Missing API configuration never falls back to C#');
    }
    {
        const { api, state, element } = setup(); api.seed([summary()]);
        const pending = api.exportExcel(); state.requests[0].reject(new Error('Network failed')); await pending;
        check(state.blobs.length === 0 && state.alerts[0] === 'Network failed', 'Failed export downloads no partial file');
        check(!element('spaExportExcel').disabled, 'Export restored after network error');
    }
    console.log('PASS: ' + checks + ' checks; SEARCH/DETAIL/EXPORT API, filters/paging/cache/PDF unchanged, full Excel and C# preserved.');
}
run().catch(error => { console.error(error); process.exitCode = 1; });
