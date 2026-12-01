'use strict';
const assert = require('node:assert/strict'), fs = require('node:fs'), path = require('node:path'), vm = require('node:vm');
const root = path.join(__dirname, '..');
const source = fs.readFileSync(path.join(root, 'prjApplication/ReportNew/ChartReportHourly.js'), 'utf8');
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
function fixture(mode = 'ETD_ETA', overrides = {}) {
    return { Code: '00', ListValue: Array.from({ length: 24 }, (_, h) => Object.assign({ REPORT_DAY: '2026-11-22', UTC_NOW: '2026-11-22T12:30:00Z', AIRPORT: 'ALL', PERMTYPE: 'LD', TIME_BASIS: mode,
        HOUR_NO: h, DEPARTURES: h, ARRIVALS: 24 - h, TOTAL: 24, HOUR_STATE: mode === 'ETD_ETA' ? 'PLAN' : h < 12 ? 'CLOSED' : h === 12 ? 'CURRENT' : 'FUTURE',
        MISSING_COUNT: 0, INVALID_COUNT: 0, CONFLICT_COUNT: 0, ASSUMED_DATE_COUNT: 0, DUPLICATE_ROWS: 0, SOURCE_ROWS: 24 },
        mode === 'ATD_ATA' && h > 12 ? { DEPARTURES: 0, ARRIVALS: 0, TOTAL: 0 } : {}, overrides)) };
}
function setup() {
    const requests = [], styles = {}, selections = [];
    const doc = { head: { appendChild: node => { styles[node.id] = node; } }, getElementById: id => styles[id] || null,
        createElement: () => ({ textContent: '', className: '' }) };
    function node() { return { style: {}, hidden: true, textContent: '', getBoundingClientRect: () => ({ left: 10, top: 200, width: 35 }) }; }
    const host = { ownerDocument: doc, classList: { add() {} }, children: [], nodes: {}, hours: [],
        appendChild: n => host.children.push(n), getBoundingClientRect: () => ({ left: 0, top: 0, width: 1000 }),
        querySelector: s => host.nodes[s] || null, querySelectorAll: () => host.hours };
    Object.defineProperty(host, 'innerHTML', { get() { return this.html; }, set(value) {
        this.html = value; this.children = [];
        this.nodes = { '.rh-mode': node(), '.rh-type': node(), '.rh-tooltip': node(), '.rh-detail': node() };
        if (value.includes('rh-retry')) this.nodes['.rh-retry'] = node();
        this.hours = Array.from(value.matchAll(/data-hour="(\d+)"/g), m => Object.assign(node(), { getAttribute: () => m[1] }));
    } });
    const win = { reportApiBase: 'https://example.test/ATFM_API', jQuery: { ajax: options => {
        const callbacks = {}, request = { done(fn) { callbacks.done = fn; return this; }, fail(fn) { callbacks.fail = fn; return this; },
            abort() { if (callbacks.fail) callbacks.fail({}, 'abort'); }, resolve(data) { callbacks.done(data); }, reject(status) { callbacks.fail({}, status); } };
        requests.push({ options, request }); return request;
    } } };
    vm.runInNewContext(source, { window: win });
    return { win, host, requests, selections, create: () => win.ChartReportHourly.create(host, { airport: 'ALL', permType: 'LD', onSelectionChange: v => selections.push(v) }) };
}
let t = setup(), api = t.win.ChartReportHourly;
let data = api.parse(fixture(), { airport: 'ALL', permType: 'LD', mode: 'ETD_ETA' });
check(data.hours.length === 24 && data.hours[0].hour === 0 && data.hours[23].hour === 23, '24 ordered hours');
check(api.extrema(data).max.length === 24 && api.extrema(data).min.length === 24, 'All tied hours retained');
data.hours[5].departures = 100; data.hours[5].total = 119; data.hours[2].total = 0;
check(api.extrema(data).max[0].hour === 5 && api.extrema(data).min[0].hour === 2, 'Extrema use combined departures plus arrivals, including zero');
let actual = api.parse(fixture('ATD_ATA'));
actual.hours[12].total = 999;
check(api.extrema(actual).max.every(h => h.hour < 12) && api.extrema(actual).min.every(h => h.hour < 12), 'Current/future hours excluded from extrema');
actual.hours.forEach(h => { if (h.state === 'CLOSED') h.total = 0; });
check(api.extrema(actual).max.length === 0, 'No fabricated peak when all completed hours have zero movements');
for (const type of ['bar', 'line', 'area', 'heatmap']) {
    const html = api.plot(data, type);
    check((html.match(/data-hour=/g) || []).length === 24 && html.includes('00') && html.includes('23'), type + ' has 24 inspectable groups');
    check(html.includes('tabindex="0"') && html.includes('aria-label='), type + ' keyboard/accessibility labels');
    if (type === 'bar') check((html.match(/rx="2"/g) || []).length === 48, 'Two bars per hour, not stacked');
    if (type === 'line') check((html.match(/<polyline /g) || []).length === 2 && !html.includes('<polygon'), 'Two line series');
    if (type === 'area') check((html.match(/<polygon /g) || []).length === 2, 'Two unstacked area series');
    if (type === 'heatmap') check((html.match(/height="49"/g) || []).length === 48, 'Two heatmap rows x 24 cells');
}
let bad = [null, {}, { Code: '-99', Message: 'Backend error' }, { Code: '00', ListValue: [] }];
for (const modify of [r => { r[1].HOUR_NO = 0; }, r => { r[0].DEPARTURES = null; }, r => { r[0].ARRIVALS = -1; }, r => { r[0].TOTAL = 99; }, r => { r[0].TIME_BASIS = 'BAD'; }, r => { r[0].HOUR_STATE = 'FUTURE'; }, r => { r[0].REPORT_DAY = ''; }, r => { r[1].MISSING_COUNT = 1; }, r => { r[0].PERMTYPE = 'X'; }]) {
    const f = fixture(); modify(f.ListValue); bad.push(f);
}
for (const value of bad) { assert.throws(() => api.parse(value)); checks++; }
assert.throws(() => api.parse(fixture(), { airport: 'VVNB', mode: 'ETD_ETA', permType: 'LD' })); checks++;
t = setup(); let controller = t.create();
check(t.requests.length === 1 && t.requests[0].options.method === 'PUT', 'API PUT on initial load');
check(t.requests[0].options.url.endsWith('api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ChartReportHourly'), 'Separate Oracle procedure API');
assert.deepEqual(JSON.parse(t.requests[0].options.data), { P_AIRPORT: 'ALL', P_PERMTYPE: 'LD', P_TIME_BASIS: 'ETD_ETA', P_REPORT_DAY: '' }); checks++;
check(t.host.html.includes('Đang tải') && !t.host.html.includes('<svg'), 'Loading is not rendered as zero or sample data');
t.requests[0].request.resolve(fixture());
check(t.host.html.includes('ETD - ETA') && t.host.html.includes('ATD - ATA') && (t.host.html.match(/rh-mode/g) || []).length === 1, 'Exactly paired time selectors');
check(t.host.html.includes('Biểu đồ cột') && t.host.html.includes('Biểu đồ đường') && t.host.html.includes('Biểu đồ miền') && t.host.html.includes('Bản đồ nhiệt'), 'Four presentation types');
const types = t.host.nodes['.rh-type']; types.value = 'line'; types.onchange.call(types);
check(t.requests.length === 1 && t.host.html.includes('<polyline'), 'Changing chart type does not refetch');
const hour = t.host.hours[2]; hour.onclick({ clientX: 400, clientY: 300 });
check(t.host.nodes['.rh-detail'].textContent.includes('02:00–03:00') && t.host.nodes['.rh-tooltip'].hidden === false, 'Pointer/touch detail includes both movements');
hour.onkeydown({ key: 'Enter', preventDefault() {} }); checks++;
let mode = t.host.nodes['.rh-mode']; mode.value = 'ATD_ATA'; mode.onchange.call(mode);
check(t.requests.length === 2 && JSON.parse(t.requests[1].options.data).P_TIME_BASIS === 'ATD_ATA', 'Switching mode refetches paired actual events');
mode = t.host.nodes['.rh-mode']; mode.value = 'ETD_ETA'; mode.onchange.call(mode);
t.requests[1].request.resolve(fixture('ATD_ATA'));
check(t.host.html.includes('Đang tải'), 'Late stale reply ignored');
t.requests[2].request.resolve(fixture());
check(t.host.html.includes('<polyline'), 'Presentation retained across data reload');
controller.destroy(); t.requests[2].request.resolve({ Code: '-99' });
check(!t.host.html.includes('Backend error'), 'Destroyed chart does not update DOM');
t = setup(); controller = t.create(); t.requests[0].request.reject('timeout');
check(t.host.html.includes('quá thời gian') && t.host.nodes['.rh-retry'], 'Timeout shows error and retry, not sample bars');
t.host.nodes['.rh-retry'].onclick(); t.requests[1].request.resolve(fixture());
check(t.host.html.includes('<svg'), 'Retry recovers');
t = setup(); delete t.win.reportApiBase; t.create();
check(t.requests.length === 0 && t.host.html.includes('Thiếu thư viện'), 'Missing API configuration is explicit');

const dashboard = fs.readFileSync(path.join(root, 'prjApplication/ReportNew/Dashboard.js'), 'utf8');
check(dashboard.includes("dataType: 'script'") && dashboard.includes('ChartReportHourly.js?v=20261122-1'), 'JS-only lazy module inclusion, no ASPX/C# dependency');
const mountSource = dashboard.slice(dashboard.indexOf('function mountHourly()'), dashboard.indexOf('function renderLayout()'));
const holder = { innerHTML: '' }, calls = [], requests = [];
let activeHolder = holder;
const win = { reportApiBase: '/api/', jQuery: { ajax: opts => {
    const handlers = {}; const p = { done(fn) { handlers.done = fn; return this; }, fail(fn) { handlers.fail = fn; return this; } };
    requests.push({ opts, handlers }); return p;
} } };
const context = vm.createContext({ app: { querySelector: () => activeHolder }, window: win, hourlyFilters: { airport: 'VVNB', permType: 'O/F' }, hourlyChoice: { mode: 'ATD_ATA', type: 'area' }, hourlyModuleRequest: null, hourlyReport: null });
vm.runInContext(mountSource, context); context.mountHourly();
check(requests.length === 1 && holder.innerHTML.includes('Đang tải'), 'Lazy loading starts locally without blocking sibling charts');
win.ChartReportHourly = { create: (h, opts) => { calls.push({ h, opts }); return { destroy() {} }; } };
requests[0].handlers.done();
check(calls.length === 1 && calls[0].opts.airport === 'VVNB' && calls[0].opts.permType === 'O/F' && calls[0].opts.mode === 'ATD_ATA', 'Global filter snapshot and paired selector passed to component');
activeHolder = {}; requests[0].handlers.done();
check(calls.length === 1, 'Stale detached dashboard cannot mount component');
console.log('PASS: ' + checks + ' hourly parser/chart-types/events/API/race/integration checks.');
