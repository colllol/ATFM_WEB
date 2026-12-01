'use strict';
const assert = require('assert/strict');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const root = path.join(__dirname, '..');
const source = fs.readFileSync(path.join(root, 'prjApplication/ReportNew/ChartReportToday.js'), 'utf8');
let checks = 0;
function fakeDeferred() {
    let state = 'pending', value;
    const callbacks = { done: [], fail: [] }, result = {};
    for (const key of ['done', 'fail']) result[key] = fn => {
        callbacks[key].push(fn); if (state === key) fn(value); return result;
    };
    for (const [method, key] of [['resolve', 'done'], ['reject', 'fail']]) result[method] = data => {
        if (state !== 'pending') return result;
        state = key; value = data; callbacks[key].forEach(fn => fn(data)); return result;
    };
    result.promise = () => result;
    return result;
}
function setup() {
    const requests = [], chartNodes = [], holder = { outerHTML: '', nextSibling: 'GRID',
        parentNode: { insertBefore: (node, before) => chartNodes.push({ node, before }) } }, fields = [{ style: {} }, { style: {} }];
    const inputs = fields.map(field => ({ type: 'date', closest: () => field }));
    const permTypeInput = { value: '' }, inserted = [];
    const airportField = { nextSibling: 'AFTER_AIRPORT', parentNode: { insertBefore: (field, before) => inserted.push({ field, before }) } };
    const airportInput = { closest: () => airportField };
    const app = { querySelector: selector => selector === '.rn-kpis' ? holder : selector === '#rnAirport' ? airportInput : null,
        ownerDocument: { createElement: () => ({ querySelector: () => permTypeInput }) } };
    const win = { reportApiBase: 'https://example.test/atfm-api', jQuery: { Deferred: fakeDeferred, ajax: options => {
        const handlers = {}, request = {
            done: fn => { handlers.done = fn; return request; }, fail: fn => { handlers.fail = fn; return request; },
            abort: () => { if (handlers.fail) handlers.fail(); },
            resolve: value => handlers.done(value), reject: () => handlers.fail()
        };
        requests.push({ options, request }); return request;
    } } };
    vm.runInNewContext(source, { window: win });
    const api = win.ChartReportToday.create(app, inputs[0], inputs[1]);
    return { win, api, holder, fields, inputs, requests, permTypeInput, inserted, chartHost: chartNodes[0].node, chartNodes };
}
function data(changes = {}) {
    return { Code: '00', ListValue: [Object.assign({ REPORT_DAY: '2026-11-18', PERMTYPE: 'LD', TOTAL_FLIGHTS: 12,
        COMPLETED_FLIGHTS: 3, INCOMPLETE_FLIGHTS: 7, CANCELLED_FLIGHTS: 2 }, changes)] };
}
let t = setup();
assert.equal(t.permTypeInput.value, 'LD'); checks++;
assert.equal(t.inserted.length, 1); checks++;
assert.equal(t.inserted[0].before, 'AFTER_AIRPORT'); checks++;
assert.match(t.inserted[0].field.innerHTML, /<option value="LD">LD<\/option><option value="O\/F">O\/F<\/option>/); checks++;
assert.match(t.inserted[0].field.innerHTML, /thống kê và biểu đồ trạng thái/); checks++;
assert.equal(t.chartNodes.length, 1); checks++;
assert.equal(t.chartNodes[0].before, 'GRID'); checks++;
assert.equal(t.chartHost.className, 'rn-current-status-chart'); checks++;
assert.match(t.chartHost.innerHTML, /ĐANG TẢI DỮ LIỆU/); checks++;
assert.ok(!t.chartHost.innerHTML.includes('data-state=')); checks++;
assert.ok(t.fields.every(field => field.hidden && field.style.display === 'none')); checks++;
assert.ok(t.inputs.every(input => input.type === 'hidden')); checks++;
assert.ok(!t.holder.outerHTML.includes('1328')); checks++;
assert.equal((t.holder.outerHTML.match(/<strong>--<\/strong>/g) || []).length, 4); checks++;
assert.ok(!/Tổng chuyến trùng nhau|Sân bay khai thác/.test(t.holder.outerHTML)); checks++;
t.api.load(' vvnb ');
assert.equal(t.requests[0].options.method, 'PUT'); checks++;
assert.equal(t.requests[0].options.url, 'https://example.test/atfm-api/api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ChartReport'); checks++;
assert.deepEqual(JSON.parse(t.requests[0].options.data), { P_AIRPORT: 'VVNB', P_PERMTYPE: 'LD' }); checks++;
assert.equal(t.requests[0].options.contentType, 'application/json; charset=utf-8'); checks++;
assert.ok(!('P_FROM_DATE' in JSON.parse(t.requests[0].options.data))); checks++;
t.requests[0].request.resolve(data());
assert.match(t.holder.outerHTML, /Tổng số chuyến bay hôm nay<\/span><strong>12<\/strong>/); checks++;
assert.match(t.holder.outerHTML, /Chuyến bay đã hoàn thành<\/span><strong>3<\/strong>/); checks++;
assert.match(t.holder.outerHTML, /Chuyến bay chưa hoàn thành<\/span><strong>7<\/strong>/); checks++;
assert.match(t.holder.outerHTML, /Chuyến bay hủy<\/span><strong>2<\/strong>/); checks++;
assert.match(t.holder.outerHTML, /Ngày 18\/11\/2026/); checks++;
assert.match(t.chartHost.innerHTML, /data-state="completed" data-count="3" data-percent="25.0"/); checks++;
assert.match(t.chartHost.innerHTML, /data-state="incomplete" data-count="7"/); checks++;
assert.match(t.chartHost.innerHTML, /data-state="cancelled" data-count="2"/); checks++;
assert.ok(!/data-state="(delay|wait|finished)"/.test(t.chartHost.innerHTML)); checks++;
const summaryBeforeOverview = t.holder.outerHTML;
t.api.setOverview({ duplicateMovements: 745, airportCount: 22 });
assert.equal(t.holder.outerHTML, summaryBeforeOverview, 'Overview cannot add cards or overwrite summary'); checks++;
assert.equal((t.holder.outerHTML.match(/class="rn-kpi"/g) || []).length, 4); checks++;
assert.ok(!/Tổng chuyến trùng nhau|Sân bay khai thác/.test(t.holder.outerHTML)); checks++;
assert.match(t.holder.outerHTML, /Chuyến bay hủy<\/span><strong>2<\/strong>/); checks++;
for (const response of [null, {}, { Code: '-99', ListValue: null }, { Code: '-99', ListValue: data().ListValue },
    { Code: '00', ListValue: [] }, { Code: '00', ListValue: [null] },
    data({ TOTAL_FLIGHTS: null }), data({ TOTAL_FLIGHTS: ' ' }), data({ TOTAL_FLIGHTS: [] }),
    data({ TOTAL_FLIGHTS: false }), data({ TOTAL_FLIGHTS: -1 }), data({ TOTAL_FLIGHTS: 1.5 }),
    data({ TOTAL_FLIGHTS: 'NaN' }), data({ REPORT_DAY: 'bad' }), data({ TOTAL_FLIGHTS: 1 }),
    data({ TOTAL_FLIGHTS: 13 }), data({ PERMTYPE: 'OTHER' }), data({ COMPLETED_FLIGHTS: undefined })]) {
    t = setup(); t.api.load('ALL'); t.requests[0].request.resolve(response);
    assert.match(t.holder.outerHTML, /role="alert"/); checks++;
    assert.match(t.holder.outerHTML, /<strong>--<\/strong>/); checks++;
    assert.equal((t.holder.outerHTML.match(/class="rn-kpi"/g) || []).length, 4); checks++;
    assert.ok(!t.chartHost.innerHTML.includes('data-state='), 'Invalid summary must not leave old chart slices'); checks++;
}
t = setup(); t.api.load('ALL'); t.requests[0].request.reject();
assert.match(t.holder.outerHTML, /Không tải được thống kê ngày hiện tại/); checks++;
t = setup(); delete t.win.reportApiBase; t.api.load('ALL');
assert.equal(t.requests.length, 0); checks++;
assert.match(t.holder.outerHTML, /thiếu cấu hình/); checks++;
t = setup(); t.api.load('ALL'); const old = t.requests[0]; t.permTypeInput.value = 'O/F'; t.api.load('VVTS');
assert.deepEqual(JSON.parse(t.requests[1].options.data), { P_AIRPORT: 'VVTS', P_PERMTYPE: 'O/F' }); checks++;
old.request.resolve(data({ TOTAL_FLIGHTS: 999 }));
assert.ok(!t.holder.outerHTML.includes('999')); checks++;
t.requests[1].request.resolve(data({ TOTAL_FLIGHTS: '12', PERMTYPE: 'O/F' }));
assert.match(t.holder.outerHTML, /<strong>12<\/strong>/); checks++;
assert.match(t.holder.outerHTML, /18\/11\/2026 • O\/F/); checks++;
t = setup(); t.permTypeInput.value = 'O/F'; t.api.load('ALL'); t.requests[0].request.resolve(data());
assert.match(t.holder.outerHTML, /không đúng loại phép/); checks++;
t = setup(); t.permTypeInput.value = 'OTHER'; t.api.load('ALL');
assert.equal(t.requests.length, 0); checks++;
assert.match(t.holder.outerHTML, /Loại phép chỉ được chọn LD hoặc O\/F/); checks++;
t = setup(); t.api.load(''); t.requests[0].request.resolve(data({ TOTAL_FLIGHTS: 0, COMPLETED_FLIGHTS: 0, INCOMPLETE_FLIGHTS: 0, CANCELLED_FLIGHTS: 0 }));
assert.equal((t.holder.outerHTML.match(/<strong>0<\/strong>/g) || []).length, 4); checks++;
assert.equal(JSON.parse(t.requests[0].options.data).P_AIRPORT, 'ALL'); checks++;
assert.ok(!/NaN|Infinity|data-state=/.test(t.chartHost.innerHTML)); checks++;
t = setup(); t.api.load('ALL');
t.requests[0].request.resolve(data({ TOTAL_FLIGHTS: 1779, COMPLETED_FLIGHTS: 405, INCOMPLETE_FLIGHTS: 1374, CANCELLED_FLIGHTS: 0 }));
assert.match(t.chartHost.innerHTML, />1\.779<\/text>/); checks++;
assert.match(t.chartHost.innerHTML, /data-state="completed" data-count="405" data-percent="22.8"/); checks++;
assert.match(t.chartHost.innerHTML, /data-state="incomplete" data-count="1374" data-percent="77.2"/); checks++;
assert.match(t.chartHost.innerHTML, /Hủy: 0/); checks++;
assert.ok(!t.chartHost.innerHTML.includes('data-state="cancelled"')); checks++;
t.permTypeInput.value = 'O/F'; t.api.load('VVNB');
assert.ok(!t.chartHost.innerHTML.includes('data-count="405"'), 'Changing scope clears old data immediately'); checks++;
t.requests[1].request.resolve(data({ PERMTYPE: 'O/F', TOTAL_FLIGHTS: 5, COMPLETED_FLIGHTS: 0, INCOMPLETE_FLIGHTS: 0, CANCELLED_FLIGHTS: 5 }));
assert.match(t.chartHost.innerHTML, /data-state="cancelled" data-count="5" data-percent="100.0"/); checks++;

// Real airport movements use a dedicated read-only API, never legacy status counts.
t = setup(); let movements;
const beforeMovements = t.holder.outerHTML;
t.api.loadAirports(' vvnb ').done(value => { movements = value; });
assert.ok(t.requests[0].options.url.endsWith('packageName=A_TEST_SEARCH&storeName=ChartReportAirports')); checks++;
assert.equal(t.requests[0].options.method, 'PUT'); checks++;
assert.deepEqual(JSON.parse(t.requests[0].options.data), { P_AIRPORT: 'VVNB' }); checks++;
t.requests[0].request.resolve({ Code: '00', ListValue: [{ CODE: 'VVNB', DEPARTURES: 3, ARRIVALS: 4, TOTAL: 7 }] });
assert.deepEqual(JSON.parse(JSON.stringify(movements)), { airports: [{ code: 'VVNB', departures: 3, arrivals: 4, total: 7 }] }); checks++;
assert.equal(t.holder.outerHTML, beforeMovements); checks++;
t = setup(); let emptyMovements;
t.api.loadAirports('ALL').done(value => { emptyMovements = value.airports; });
t.requests[0].request.resolve({ Code: '00', ListValue: [] });
assert.equal(emptyMovements.length, 0); checks++;
for (const response of [null, {}, { Code: '-99', ListValue: [] }, { Code: '00', ListValue: null },
    { Code: '00', ListValue: [null] }, { Code: '00', ListValue: [{ CODE: 'ZGGG', DEPARTURES: 1, ARRIVALS: 0, TOTAL: 1 }] },
    { Code: '00', ListValue: [{ CODE: 'VVNB', DEPARTURES: 1, ARRIVALS: 1, TOTAL: 3 }] },
    { Code: '00', ListValue: [{ CODE: 'VVNB', DEPARTURES: 0, ARRIVALS: 0, TOTAL: 0 }] },
    { Code: '00', ListValue: [{ CODE: 'VVNB', DEPARTURES: 1, ARRIVALS: 0, TOTAL: 1 }, { CODE: 'VVNB', DEPARTURES: 1, ARRIVALS: 0, TOTAL: 1 }] }]) {
    t = setup(); let failure;
    t.api.loadAirports('ALL').fail(err => { failure = err; });
    t.requests[0].request.resolve(response);
    assert.ok(failure && typeof failure.message === 'string'); checks++;
}
t = setup(); let airportError;
t.api.loadAirports('ALL').fail(err => { airportError = err.message; }); t.requests[0].request.reject();
assert.match(airportError, /Không tải được lượt cất\/hạ/); checks++;
t = setup(); delete t.win.reportApiBase; let configurationError;
t.api.loadAirports('ALL').fail(err => { configurationError = err.message; });
assert.equal(t.requests.length, 0); checks++;
assert.match(configurationError, /Thiếu cấu hình/); checks++;

// Run the real dashboard initial loader without resolving the lower charts.
const dashboard = fs.readFileSync(path.join(root, 'prjApplication/ReportNew/Dashboard.js'), 'utf8');
const donutGuardContext = vm.createContext({ todaySummary: {}, statusItems: () => { throw new Error('Legacy status source must not be read'); } });
vm.runInContext(dashboard.slice(dashboard.indexOf('function renderDonut()'), dashboard.indexOf('function renderBars()')), donutGuardContext);
donutGuardContext.renderDonut(); checks++;
for (const currentDayMode of [true, false]) {
    let removed = 0;
    const oldCard = { parentNode: { removeChild: () => removed++ } };
    const layoutApp = { querySelector: selector => selector === '#rnDashboardDonut' ? { closest: () => oldCard }
        : selector === '.rn-grid' ? { outerHTML: '' } : {}, querySelectorAll: () => [] };
    const layoutContext = vm.createContext({ app: layoutApp, todaySummary: currentDayMode ? {} : null,
        dashboardData: { trend: { period: 'day', source: 'TEST' } }, chartTypes: { status: 'donut', airports: 'bar', trend: 'line' },
        esc: text => text, renderDonut() {}, renderAirportChart() {}, renderTrend() {}, mountHourly() {} });
    vm.runInContext(dashboard.slice(dashboard.indexOf('function renderLayout()'), dashboard.indexOf('function renderTrend(canvas')), layoutContext);
    layoutContext.renderLayout();
    assert.equal(removed, currentDayMode ? 1 : 0); checks++;
}
const previousValuesContext = vm.createContext({});
vm.runInContext(dashboard.slice(dashboard.indexOf('function getTrendPreviousValues('), dashboard.indexOf('function statusKey(')), previousValuesContext);
for (const [trend, expected] of [
    [{ previous: [7, 9] }, [7, 9]],
    [{ comparisonPeriods: [{ year: 2025, values: [3, 8] }, { year: 2024, values: [1, 2] }] }, [3, 8]],
    [{ previous: [5], comparisonPeriods: [{ values: [2] }] }, [5]],
    [{ comparisonPeriods: [] }, []], [{ comparisonPeriods: [null] }, []],
    [{ comparisonPeriods: [{ values: null }] }, []], [{}, []]
]) {
    assert.deepEqual(Array.from(previousValuesContext.getTrendPreviousValues(trend)), expected); checks++;
}
const calls = [], airportCalls = [], lowerCalls = [], filterFrom = { value: '2000-01-01' }, filterTo = { value: '2000-01-02' };
const apply = {}, airport = { value: 'ALL', style: {} }, kpis = {}, grid = {};
const app = { getAttribute: () => 'true', querySelector: selector => ({ '#rnAirport': airport,
    '#rnFrom': filterFrom, '#rnTo': filterTo, '#rnApply': apply, '.rn-kpis': kpis, '.rn-grid': grid })[selector] || null };
const pending = { done() { return this; }, fail() { return this; }, always() { return this; } };
function $() {}
$.fn = {}; $.Deferred = () => ({ promise: () => pending });
$.ajax = options => { lowerCalls.push(options); return pending; }; $.when = () => pending;
let todayNumber = 18;
class FixedDate extends Date { constructor(...args) { super(...(args.length ? args : [2026, 10, todayNumber, 10])); } }
const win = { jQuery: $, location: { search: '?fromDate=2000-01-01&toDate=2000-01-02' },
    ChartReportToday: { create: () => ({ load: code => calls.push(code), loadAirports: code => { airportCalls.push(code); return pending; }, setOverview() {} }) } };
vm.runInNewContext(dashboard, { window: win, document: { readyState: 'complete', querySelector: () => app,
    createElement: () => ({ textContent: '', get innerHTML() { return this.textContent; } }) },
    Date: FixedDate, URLSearchParams, setTimeout: fn => fn() });
assert.equal(filterFrom.value, '2026-11-18'); checks++;
assert.equal(filterTo.value, '2026-11-18'); checks++;
assert.deepEqual(calls, ['ALL']); checks++;
assert.equal(lowerCalls.length, 0, 'Current-day dashboard no longer requests legacy yearly trend'); checks++;
assert.deepEqual(airportCalls, ['ALL']); checks++;
for (const call of lowerCalls) {
    const sent = JSON.parse(call.data);
    assert.equal(sent.fromDate, '2026-11-18'); checks++;
    assert.equal(sent.toDate, '2026-11-18'); checks++;
}
assert.ok(!lowerCalls.some(call => call.url.includes('FlightStatusRate.aspx/GetData')), 'No legacy status query for current-day donut'); checks++;
assert.ok(!lowerCalls.some(call => call.url.includes('FlightOperationOverview.aspx/GetData')), 'Do not use planned flights as actual movements'); checks++;
assert.ok(!lowerCalls.some(call => call.url.includes('FlightTrendAnalysis.aspx/GetTrend'))); checks++;
// The non-current-day dashboard still keeps the old report and its full contract.
const trendLiteral = /post\(trendUrl, (\{[\s\S]+?\})\s*\)/.exec(dashboard)[1];
const trendRequest = vm.runInNewContext('(' + trendLiteral + ')', { from: filterFrom, to: filterTo, airport, trendPeriod: 'day' });
assert.equal(trendRequest.yearsBack, 1); checks++;
const trendCode = fs.readFileSync(path.join(root, 'prjApplication/ReportNew/FlightTrendAnalysis.aspx.cs'), 'utf8');
const trendSignature = /public static object GetTrend\(([^)]*)\)/.exec(trendCode);
assert.ok(trendSignature); checks++;
for (const parameter of trendSignature[1].split(',')) {
    const name = parameter.trim().split(/\s+/).pop();
    assert.ok(Object.prototype.hasOwnProperty.call(trendRequest, name), 'Dashboard must send GetTrend parameter: ' + name); checks++;
}
assert.equal(kpis.innerHTML, undefined, 'Lower-chart loading does not overwrite the new summary'); checks++;
todayNumber = 19;
apply.onclick();
assert.equal(filterFrom.value, '2026-11-19'); checks++;
assert.equal(filterTo.value, '2026-11-19'); checks++;
assert.equal(calls.length, 2); checks++;
assert.equal(lowerCalls.length, 0); checks++;
assert.equal(airportCalls.length, 2); checks++;
console.log('PASS: ' + checks + ' ChartReport today-summary and dashboard integration checks.');
