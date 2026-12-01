const fs = require('fs');
const vm = require('vm');
const assert = require('assert/strict');
const page = fs.readFileSync('prjApplication/MessManagement/SendMessAMHS.aspx', 'utf8');
const script = /<script>([\s\S]*?)<\/script>/.exec(page)[1];
new vm.Script(script);
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
function equal(a, b, message) { assert.equal(a, b, message); checks++; }
function deferred() {
    let state = '', args, done = [], fail = [], always = [];
    const api = {};
    function add(list, expected, callback) {
        if (state === expected || (expected === 'always' && state)) callback(...args);
        else if (!state) list.push(callback);
        return api;
    }
    api.done = cb => add(done, 'done', cb);
    api.fail = cb => add(fail, 'fail', cb);
    api.always = cb => add(always, 'always', cb);
    api.resolve = (...a) => { if (!state) { state = 'done'; args = a; done.forEach(cb => cb(...a)); always.forEach(cb => cb(...a)); } return api; };
    api.reject = (...a) => { if (!state) { state = 'fail'; args = a; fail.forEach(cb => cb(...a)); always.forEach(cb => cb(...a)); } return api; };
    api.promise = () => api;
    return api;
}
function harness(responder) {
    const elements = {}, requests = [], alerts = [], downloads = [];
    function element(selector) {
        if (!elements[selector]) {
            elements[selector] = {
                value: '', markup: '', label: '', props: {},
                val(v) { if (arguments.length) { this.value = v; return this; } return this.value; },
                html(v) { if (arguments.length) { this.markup = v; return this; } return this.markup; },
                text(v) { if (arguments.length) { this.label = v; return this; } return this.label; },
                prop(name, v) { if (arguments.length > 1) { this.props[name] = v; return this; } return this.props[name]; },
                focus() {}, on() {}, attr() { return this; }
            };
        }
        return elements[selector];
    }
    function $(selector) {
        if (typeof selector === 'function') return;
        if (selector === '<div/>') {
            let value = '';
            return {
                text(v) { value = String(v); return this; },
                html() { return value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;'); }
            };
        }
        return element(selector);
    }
    $.trim = value => String(value || '').trim();
    $.each = (rows, callback) => rows.forEach((row, index) => callback(index, row));
    $.Deferred = deferred;
    $.ajax = options => {
        const result = deferred(), body = JSON.parse(options.data);
        requests.push({ options, body });
        setImmediate(() => {
            try {
                const response = responder(body, requests.length);
                if (response instanceof Error) result.reject(response, 'error');
                else result.resolve(response);
            } catch (error) { result.reject(error, 'error'); }
        });
        return result;
    };
    const ctx = { $, window: { reportApiBase: '/api/' }, document: {}, console, Date, JSON, Object,
        String, Array, Math, parseInt, isNaN, alert: message => alerts.push(message) };
    vm.createContext(ctx);
    vm.runInContext(script, ctx);
    ctx.downloadAmhsOutboxExcel = (rows, request) => downloads.push({ rows, request });
    element('#txtAmhsFromDate').value = '15-11-2026';
    element('#txtAmhsToDate').value = '15-11-2026';
    element('#ddlAmhsPageSize').value = '100';
    return { ctx, element, requests, alerts, downloads };
}
const tick = () => new Promise(resolve => setImmediate(resolve));
async function settle() { for (let i = 0; i < 8; i++) await tick(); }
function row(id, total = 1) {
    return { ID: id, RNUM: id, SUMRECORD: total, SNAPSHOT_MAX_ID: 9000, CONTENT: 'Message <script>x</script>',
        FROM_ADDRESS: 'VVVVZGZX', RECIPIENT_ADDRESS: 'VVNBZQZX\nA&B<Z>\n', ADDRESS_COUNT: 2, SEND_COUNT: 3,
        EXPORTED_AT: '2026-11-15T12:00:00', PRIORITY: 0, SUBJECT: 'Test', ATTACH: 0 };
}
(async () => {
    let h = harness(() => ({ Code: '00', ListValue: [row(1)] }));
    h.ctx.renderAmhsOutboxRows([row(1)]);
    const html = h.element('#tblAmhsOutbox tbody').markup;
    equal((html.match(/<tr /g) || []).length, 1, 'One result group is one row');
    equal((html.match(/<td[ >]/g) || []).length, 9, 'Keep nine columns aligned');
    check(html.includes('amhs-recipient-cell'), 'Recipients wrap in one scrollable cell');
    check(html.includes('VVNBZQZX\nA&amp;B&lt;Z&gt;'), 'All recipient lines are escaped, not truncated');
    check(html.includes('2 địa chỉ'), 'Show unique recipient count');
    check(!html.includes('<script>x</script>'), 'Content is HTML encoded');
    const excel = h.ctx.buildAmhsOutboxExportTable([row(1)]);
    check(excel.includes('RECIPIENT ADDRESSES'), 'Excel header names addresses, not count');
    check(excel.includes('mso-data-placement:same-cell'), 'Excel line breaks stay in the same cell');
    equal((excel.match(/<td[ >]/g) || []).length, 9, 'Excel keeps nine columns');

    h.ctx.loadAmhsOutbox();
    await settle();
    equal(h.ctx.amhsOutboxTotalRecords, 1, 'Total is number of groups from server');
    equal(h.ctx.amhsOutboxSnapshotId, 9000, 'Save first-page high-water mark');
    check(h.requests[0].options.url.includes('SEND_AMHS_GROUP_PKG'), 'Use separate grouped API');
    check(h.element('#amhsOutboxTotal').label.includes('1 nhóm điện văn'), 'Summary describes grouped rows');
    h.ctx.changeAmhsOutboxPage(1);
    await settle();
    equal(h.requests[1].body.P_MAX_ID, 9000, 'Carry snapshot ID when paging');
    equal(h.requests[1].body.P_PAGE_INDEX, 1, 'Next page advances one group page');
    h.ctx.searchAmhsOutbox();
    await settle();
    equal(h.requests[2].body.P_MAX_ID, undefined, 'New search omits empty high-water mark');
    check(!Object.prototype.hasOwnProperty.call(h.requests[0].body, 'P_MAX_ID'), 'First load never sends explicit null NUMBER');

    h = harness(request => ({ Code: '00', ListValue: request.P_PAGE_INDEX === 0
        ? Array.from({ length: 500 }, (_, i) => row(i + 1, 501)) : [row(501, 501)] }));
    h.ctx.exportAmhsOutbox();
    await settle();
    equal(h.requests.length, 2, 'Export loads beyond first 500 groups');
    check(!Object.prototype.hasOwnProperty.call(h.requests[0].body, 'P_MAX_ID'), 'First export page omits empty numeric parameter');
    equal(h.requests[1].body.P_MAX_ID, 9000, 'Export pages share a high-water mark');
    equal(h.downloads[0].rows.length, 501, 'Excel receives every group');
    equal(h.ctx.amhsOutboxExporting, false, 'Export unlocks UI');
    equal(h.alerts.length, 0, 'Successful export has no error');

    h = harness(request => request.P_MAX_ID === null
        ? { Code: '-99', Message: 'Cannot bind null NUMBER' }
        : { Code: '00', ListValue: [row(1)] });
    h.ctx.loadAmhsOutbox();
    await settle();
    equal(h.alerts.length, 0, 'API rejecting null NUMBER still loads successfully');

    h = harness(request => request.P_PAGE_INDEX === 0
        ? { Code: '00', ListValue: [row(1, 2)] } : new Error('offline'));
    h.ctx.exportAmhsOutbox();
    await settle();
    equal(h.downloads.length, 0, 'Do not download partial export after a failed page');
    check(h.alerts.length > 0, 'Show export page failure');

    h = harness(() => ({ Code: '00', ListValue: [row(1, 2)] }));
    h.ctx.exportAmhsOutbox();
    await settle();
    equal(h.downloads.length, 0, 'Reject duplicate groups across pages');
    check(h.alerts[0].includes('trùng'), 'Explain duplicate-page failure');

    const sql = fs.readFileSync('Database/Oracle/20261115_SEND_AMHS_GROUP_PKG.sql', 'utf8');
    check(sql.includes('PARTITION BY H.CONTENT, H.FROM_ADDRESS'), 'Group by full content and sender');
    check(!/SUBSTR\s*\(\s*H\.CONTENT/i.test(sql), 'Never truncate content to form group keys');
    check(sql.includes('SELECT DISTINCT GROUP_ID, TRIM(RECIPIENT_ADDRESS)'), 'Deduplicate addresses within group');
    check(sql.includes('XMLCAST(XMLAGG('), 'Aggregate large recipient lists as CLOB');
    check(sql.indexOf('GROUP_STATS AS') < sql.indexOf('RNUM BETWEEN'), 'Group before pagination');
    check(sql.includes('WHERE G.MATCHES_SEARCH = 1'), 'Apply search after collecting all group recipients');
    console.log('PASS: ' + checks + ' SendMessAMHS checks.');
})().catch(error => { console.error(error); process.exitCode = 1; });
