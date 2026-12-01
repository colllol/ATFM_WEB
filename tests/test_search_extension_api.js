'use strict';
const assert = require('assert/strict');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const root = path.join(__dirname, '..');
const page = fs.readFileSync(path.join(root, 'prjApplication/Permission/SearchExtension.aspx'), 'utf8');
const codeBehind = fs.readFileSync(path.join(root, 'prjApplication/Permission/SearchExtension.aspx.cs'));
assert.equal(crypto.createHash('sha256').update(codeBehind).digest('hex'),
    '527ffdfe3f508e1756e6f3b08aa49e1635639585f06e3e9ec433d6a7e9dec491', 'C# unchanged');
const code = page.slice(page.indexOf('function btnSearchExtension_Click()'),
    page.indexOf('function initializeSearchExtensionScrollControls()'));
assert.ok(!page.includes('SearchExtension.aspx/SearchPermissions'), 'No remaining legacy search/export endpoint');
assert.equal((code.match(/method: ["']PUT["']/g) || []).length, 2, 'Search and export both use PUT');
const nonJs = page.replace(/\r\n/g, '\n').replace(/(<script\b[^>]*>)[\s\S]*?(<\/script>)/gi, '$1$2');
assert.equal(crypto.createHash('sha256').update(nonJs).digest('hex'),
    'e779647745d75852205bddaa9ab02f0b544d829b319ca2aa4ca93bdbf8380981', 'HTML/CSS/ASPX compact-column layout baseline');
assert.equal(crypto.createHash('sha256').update([...page.replace(/\r\n/g, '\n')
    .matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)].map(m => m[1]).join('\n')).digest('hex'),
    'e2ac387e848d09751cc273e8d4fcace075ab13a70916b0a6733ca85c27a04374', 'All existing JavaScript unchanged by column resize');
const sql = fs.readFileSync(path.join(root, 'Database/Oracle/20261119_A_TEST_SEARCH_SearchPermissions.sql'), 'utf8');
const spec = sql.match(/\/\*\s*(PROCEDURE SearchPermissions[\s\S]*?)\*\//)[1];
const procedureInputs = [...spec.matchAll(/\b(P_[A-Z_]+)\s+IN\b/g)].map(match => match[1]);
let checks = 5;
function check(condition, message) {
    assert.ok(condition, message);
    checks++;
}
function setup() {
    const state = { requests: [], alerts: [], attrs: {}, values: {}, props: {}, rows: [],
        paging: 0, loading: 0, stopped: 0, exports: [], blobs: [], downloads: [] };
    const defaults = {
        sCallSign: ' 7203 ', sFrom_Airp: ' VVNB ', sTo_Airp: 'VVTS',
        sCraft: 'A321', sVia: 'R474', sFromFlightDate: '01-10-2026', sToFlightDate: '19-11-2026',
        sEtdRange: '08:00 09:00', sEtaRange: '1000 1130', sFlightType: 'SC',
        sPermType: 'LD', sPurpose: 'PAX', sRemark: 'TEST'
    };
    Object.keys(defaults).forEach(id => { state.values['#' + id] = defaults[id]; });
    function $(selector) {
        return {
            val(value) {
                if (arguments.length) {
                    String(selector).split(',').forEach(key => { state.values[key.trim()] = value; });
                    return this;
                }
                return state.values[selector] || '';
            },
            attr(key, value) {
                const name = selector + ':' + key.toLowerCase();
                if (arguments.length > 1) { state.attrs[name] = value; return this; }
                return state.attrs[name];
            },
            prop(key, value) {
                const name = selector + ':' + key;
                if (arguments.length > 1) { state.props[name] = value; return this; }
                return state.props[name];
            },
            remove() { if (selector === '#tblSource tbody tr') state.rows = []; return this; },
            append(html) { state.rows.push(html); return this; },
            paging() { state.paging++; return this; },
            trigger() { return this; },
            focus() { return this; }
        };
    }
    $.trim = value => String(value == null ? '' : value).trim();
    $.isArray = Array.isArray;
    $.each = (values, fn) => values.forEach((value, index) => fn(index, value));
    $.ajax = options => {
        const handlers = { done: [], fail: [], always: [] };
        const request = { options };
        for (const name of Object.keys(handlers)) {
            request[name] = fn => { handlers[name].push(fn); return request; };
        }
        request.resolve = value => {
            handlers.done.forEach(fn => fn(value));
            if (options.complete) options.complete();
            handlers.always.forEach(fn => fn());
        };
        request.reject = xhr => {
            handlers.fail.forEach(fn => fn(xhr));
            if (options.complete) options.complete();
            handlers.always.forEach(fn => fn());
        };
        state.requests.push(request);
        if (options.beforeSend) options.beforeSend();
        return request;
    };
    const sandbox = {
        $, alert: message => state.alerts.push(message),
        urlApi: 'https://example.test/ATFM_API/',
        window: { URL: {
            createObjectURL(blob) { state.blobs.push(blob); return 'blob:search-test'; },
            revokeObjectURL() {}
        } },
        document: {
            getElementById(id) {
                return {
                    get value() { return state.values['#' + id] || ''; },
                    set value(value) { state.values['#' + id] = value; },
                    focus() {}
                };
            },
            createElement() { return { click() { state.downloads.push(this); } }; },
            body: { appendChild() {}, removeChild() {} }
        },
        Blob: function(parts, options) { this.parts = parts; this.type = options.type; },
        preloadImg() { state.loading++; },
        unLoadingData() { state.stopped++; }
    };
    vm.createContext(sandbox);
    vm.runInContext("Date.prototype.format = function () { return '19-11-2026'; };", sandbox);
    vm.runInContext(code, sandbox, { timeout: 1000 });
    sandbox.exportSearchExtensionExcel = items => state.exports.push(JSON.parse(JSON.stringify(items)));
    return { sandbox, state };
}
function item(id, total) {
    return { RNUM: id, RECORD_SUM: total, SOURCE_TYPE: 'SC', PERM_ID: id,
        PERMNBR_ID: 'LD ' + id, PERMDATE: '2026-11-19', FLIGHTNBR: 'HVN7203',
        FROM_AIRP: 'VVNB', TO_AIRP: 'VVTS', ETD: '0800', ETA: '1000' };
}
{
    const { sandbox: s, state: st } = setup();
    s.btnSearchExtension_Click();
    check(st.requests.length === 1, 'Search sends one API request');
    const req = st.requests[0].options;
    check(req.method === 'PUT', 'Search HTTP method');
    check(req.url === 'https://example.test/ATFM_API/api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=SearchPermissions',
        'Correct configured API base/package/procedure');
    const payload = JSON.parse(req.data);
    const expected = { P_FLIGHTNBR: '7203', P_FROM_AIRP: 'VVNB', P_TO_AIRP: 'VVTS',
        P_CRAFT: 'A321', P_VIA: 'R474', P_FROM_FLIGHTDATE: '01-10-2026', P_TO_FLIGHTDATE: '19-11-2026',
        P_FROM_ETD: '0800', P_TO_ETD: '0900', P_FROM_ETA: '1000', P_TO_ETA: '1130',
        P_FLIGHT_TYPE: 'SC', P_PERMTYPE: 'LD', P_PURPOSE: 'PAX', P_REMARK: 'TEST',
        P_PAGE_SIZE: 500, P_PAGE_INDEX: 0 };
    assert.deepEqual(payload, expected); checks++;
    assert.deepEqual(Object.keys(payload), procedureInputs); checks++;
    check(!('request' in payload), 'Flat procedure parameters, not WebMethod request envelope');
    st.requests[0].resolve({ Code: '00', ListValue: [item(1, 1250), item(2, 1250)] });
    check(st.attrs['#tblSource:data-total'] === 1250, 'Total from RECORD_SUM, not page length');
    check(st.rows.length === 2 && st.rows[0].includes('HVN7203'), 'Existing result renderer receives API rows');
    check(st.paging === 1 && st.loading === 1 && st.stopped === 1, 'Loading and paging retained');
    check(st.rows[0].includes("data-source-type='SC'"), 'Permission source link retained');
    st.attrs['#tblSource:data-pageindex'] = 3;
    s.LoadDataBySearch();
    const page3 = JSON.parse(st.requests[1].options.data);
    check(page3.P_PAGE_INDEX === 2 && page3.P_PAGE_SIZE === 500, 'UI one-based page converted to zero-based API index');
    delete page3.P_PAGE_INDEX; delete payload.P_PAGE_INDEX;
    assert.deepEqual(page3, payload); checks++;
    s.urlApi = 'https://example.test/ATFM_API';
    check(s.getSearchPermissionsApiUrl().includes('/ATFM_API/api/'), 'API URL handles missing trailing slash');
}
{
    const { sandbox: s } = setup();
    for (const list of [[item(1, 8)], JSON.stringify([item(1, 8)])]) {
        const parsed = s.readSearchPermissionsApiResponse({ Code: '00', ListValue: list });
        check(parsed.Code === '00' && parsed.Total === 8 && parsed.Items[0].RNUM === 1,
            'Array and JSON-string ListValue accepted');
    }
    check(s.readSearchPermissionsApiResponse({ d: { Code: '00', ListValue: [item(1, 8)] } }).Total === 8,
        'Optional response envelope accepted');
    for (const list of [[], '[]', null]) {
        const data = s.readSearchPermissionsApiResponse({ Code: '00', ListValue: list });
        check(data.Code === '00' && data.Total === 0 && data.Items.length === 0, 'Empty response matches old behavior');
    }
    for (const list of ['not json', {}, [item(1, 'NaN')], [item(1, -1)], [item(1, 1.5)], [item(1, 0)]]) {
        check(s.readSearchPermissionsApiResponse({ Code: '00', ListValue: list }).Code !== '00', 'Malformed result rejected');
    }
    const error = s.readSearchPermissionsApiResponse({ Code: '-99', Message: 'Oracle failure', ListValue: null });
    check(error.Code === '-99' && error.Message === 'Oracle failure', 'API error not mistaken for empty success');
}
{
    const { sandbox: s, state: st } = setup();
    s.LoadDataBySearch();
    st.requests[0].resolve({ Code: '-99', Message: 'Procedure not installed' });
    check(st.alerts[0] === 'Procedure not installed' && st.attrs['#tblSource:data-total'] === '0',
        'Database/API error shown without stale total');
    s.LoadDataBySearch();
    st.requests[1].reject({ responseJSON: { Message: 'Unauthorized' } });
    check(st.alerts[1].includes('Unauthorized') && st.rows.length === 0, 'HTTP failure clears stale rows');
}
{
    const { sandbox: s, state: st } = setup();
    s.btnExportSearchExten_Click();
    check(st.props['#btnExportSearchExten:disabled'] === true, 'Export disabled while fetching');
    const first = JSON.parse(st.requests[0].options.data);
    check(first.P_PAGE_SIZE === 1000 && first.P_PAGE_INDEX === 0, 'Export starts from first 1000-row page');
    st.requests[0].resolve({ Code: '00', ListValue: [item(1, 3), item(2, 3)] });
    check(st.requests.length === 2 && st.exports.length === 0, 'Export fetches subsequent pages');
    check(st.props['#btnExportSearchExten:disabled'] === true, 'Export stays disabled between pages');
    const second = JSON.parse(st.requests[1].options.data);
    check(second.P_PAGE_INDEX === 1, 'Export increments zero-based API page index');
    delete first.P_PAGE_INDEX; delete second.P_PAGE_INDEX;
    assert.deepEqual(first, second); checks++;
    check(st.requests.every(r => r.options.method === 'PUT' && r.options.url.includes('storeName=SearchPermissions')),
        'Every export page uses same stored procedure');
    st.requests[1].resolve({ Code: '00', ListValue: JSON.stringify([item(3, 3)]) });
    check(st.exports.length === 1 && st.exports[0].length === 3, 'All export pages combined once');
    check(st.props['#btnExportSearchExten:disabled'] === false, 'Export enabled after success');
}
for (const mode of ['api', 'http', 'empty']) {
    const { sandbox: s, state: st } = setup();
    s.btnExportSearchExten_Click();
    if (mode === 'api') st.requests[0].resolve({ Code: '-99', Message: 'Oracle failure' });
    else if (mode === 'http') st.requests[0].reject({ responseJSON: { Message: 'HTTP failure' } });
    else st.requests[0].resolve({ Code: '00', ListValue: [] });
    check(st.props['#btnExportSearchExten:disabled'] === false, 'Export restored after ' + mode);
    check(mode === 'empty' ? st.exports.length === 1 && st.exports[0].length === 0 : st.exports.length === 0,
        'No partial/error file after ' + mode);
}
for (const invalid of [
    { sEtdRange: '2500 2600' }, { sEtaRange: '1100 1000' },
    { sFromFlightDate: '31-02-2026' }, { sFromFlightDate: '20-11-2026', sToFlightDate: '19-11-2026' }
]) {
    const { sandbox: s, state: st } = setup();
    Object.keys(invalid).forEach(key => { st.values['#' + key] = invalid[key]; });
    s.btnSearchExtension_Click();
    s.btnExportSearchExten_Click();
    check(st.requests.length === 0 && st.alerts.length === 2, 'Existing date/time validation blocks invalid API calls');
}
{
    const { sandbox: s, state: st } = setup();
    s.btnClearSearchExten_Click();
    const request = s.getSearchPermissionsApiRequest(s.getObjectSearch());
    check(Object.keys(request).filter(key => key !== 'P_PAGE_SIZE' && key !== 'P_PAGE_INDEX')
        .every(key => request[key] === ''), 'Clear still clears every filter');
    // Check the unchanged Excel implementation still marks ETD/ETA as text.
    check(code.includes('mso-number-format:') && code.includes("key === 'ETD' || key === 'ETA'"),
        'Excel leading-zero time formatting retained');
}
console.log('PASS: ' + checks + ' checks; API search/export, all filters, paging, responses/errors; C# unchanged.');
