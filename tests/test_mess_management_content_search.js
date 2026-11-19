'use strict';
const assert = require('assert/strict');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const crypto = require('crypto');
const root = path.join(__dirname, '..');
const pagePath = 'prjApplication/MessManagement/MessManagement.aspx';
const source = fs.readFileSync(path.join(root, 'prjApplication/MessManagement/MessManagementContentSearch.js'), 'utf8');
let checks = 0;
const eq = (a, b, message) => { assert.equal(a, b, message); checks++; };
const check = (value, message) => { assert.ok(value, message); checks++; };
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
let page = fs.readFileSync(path.join(root, pagePath), 'utf8').replace(/\r\n/g, '\n');
const deployedPage = page;
page = page.replace('                <input id="txtMessageContentSearch" type="text" maxlength="200" placeholder="Nhập nội dung tìm kiếm"\n'
    + '                    aria-label="Tìm nội dung điện văn" style="width:220px;height:34px;margin-right:5px;text-transform:none;"\n'
    + '                    data-date-id="<%= txtBEGINDATE.ClientID %>" data-type-id="<%= ddlType.ClientID %>" data-button-id="<%= btnOption.ClientID %>" />\n', '')
    .replace('                <span id="messageContentSearchStatus" role="status" aria-live="polite" style="display:block;color:#666;"></span>\n', '')
    .replace(/    <script src="<%= ResolveUrl\("~\/MessManagement\/MessManagementContentSearch.js\?v=20261119-[12]"\) %>"><\/script>\n/, '');
// Optional one-time worktree snapshot check: user edits outside this feature are
// deliberately not committed, so a clean checkout must not require those edits.
const preservation = process.argv.find(arg => arg.startsWith('--outside-sha='));
if (preservation) eq(hash(page), preservation.slice('--outside-sha='.length),
    'Entire existing page, send functions, callbacks, addresses and user edits unchanged outside input/status/script');
else check(deployedPage.includes('id="txtMessageContentSearch"')
    && deployedPage.includes('MessManagementContentSearch.js?v=20261119-2')
    && deployedPage.includes('OnClick="btnSelect_Click"'), 'Search field/script present; existing server Select retained');
eq(hash(fs.readFileSync(path.join(root, pagePath + '.cs'))), 'c1edb3701171dd34796114fd35e4339d483bc765b0f45ebd74f44c68a8946f3b', 'C# unchanged');
eq(hash(fs.readFileSync(path.join(root, pagePath + '.designer.cs'))), '680a690e91186650bd1ea736b1c157393b69093ce64df24031d5a71e3fecc5ec', 'Designer unchanged');

function setup(options = {}) {
    const state = { nodes: {}, ready: [], requests: [], viewed: [], serverSelects: 0 };
    const key = 'MessManagement.bulkReload:/MessManagement/MessManagement.aspx?Menu_ID=226';
    const storage = new Map(options.marker === undefined ? [] : [[key, options.marker]]);
    function make(id) {
        return { id, value: '', textValue: '', attrs: {}, styles: {}, children: [], listeners: {},
            getAttribute(name) { return this.attrs[name]; }, setAttribute(name, value) { this.attrs[name] = String(value); },
            addEventListener(name, fn, capture) { (this.listeners[name] || (this.listeners[name] = [])).push({ fn, capture }); },
            dispatch(name, fields = {}) {
                const event = { keyCode: 0, prevented: false, immediate: false,
                    preventDefault() { this.prevented = true; }, stopPropagation() {},
                    stopImmediatePropagation() { this.immediate = true; }, ...fields };
                for (const { fn } of this.listeners[name] || []) { fn(event); if (event.immediate) break; }
                return event;
            },
            click() { const event = this.dispatch('click'); if (!event.prevented && this.id === 'selectButton') state.serverSelects++; return event; }
        };
    }
    function element(id) { return state.nodes[id] || (state.nodes[id] = make(id)); }
    const document = { getElementById: element };
    const window = { reportApiBase: 'https://example.test/ATFM_API/', partNo: 'OLD', messType: 'OLD',
        location: { pathname: '/MessManagement/MessManagement.aspx', search: '?Menu_ID=226' },
        sessionStorage: { getItem(k) { if (options.blockStorage) throw Error('Blocked'); return storage.get(k) || null; },
            removeItem(k) { storage.delete(k); } },
        addEventListener(name, fn) { element('window').addEventListener(name, fn); },
        ViewContent(id, type) { state.viewed.push({ id, type, cancel: false }); window.partNo = id; window.messType = type; },
        ViewContentCL(id, type) { state.viewed.push({ id, type, cancel: true }); window.partNo = id; window.messType = type; } };
    function wrap(nodes) {
        return { nodes,
            text(value) { if (!arguments.length) return nodes[0].textValue; nodes.forEach(n => n.textValue = String(value)); return this; },
            val(value) { if (!arguments.length) return nodes[0].value; nodes.forEach(n => n.value = value); return this; },
            attr(key, value) { nodes.forEach(n => n.attrs[key] = value); return this; },
            css(key, value) { nodes.forEach(n => { if (typeof key === 'object') Object.assign(n.styles, key); else n.styles[key] = value; }); return this; },
            empty() { nodes.forEach(n => n.children = []); return this; },
            append(child) { nodes.forEach(n => n.children.push(...child.nodes)); return this; },
            on(name, fn) { nodes.forEach(n => n.addEventListener(name, fn)); return this; },
            ready(fn) { state.ready.push(fn); return this; }
        };
    }
    function $(selector) {
        if (selector === document) return wrap([element('document')]);
        if (/^<\w+>$/.test(selector)) return wrap([make(selector)]);
        return wrap([element(selector.slice(1))]);
    }
    $.ajax = options => {
        const callbacks = { done: [], fail: [], always: [] };
        const req = { options, params: JSON.parse(options.data), pending: true, aborted: false,
            store: new URL(options.url).searchParams.get('storeName'),
            done(fn) { callbacks.done.push(fn); return this; }, fail(fn) { callbacks.fail.push(fn); return this; },
            always(fn) { callbacks.always.push(fn); return this; },
            resolve(data, force = false) { if (this.aborted && !force) return; this.pending = false;
                callbacks.done.forEach(fn => fn(data)); callbacks.always.forEach(fn => fn()); },
            reject(status = 'error', http = 500, message) { this.pending = false;
                callbacks.fail.forEach(fn => fn({ status: http, responseJSON: message ? { Message: message } : null }, status));
                callbacks.always.forEach(fn => fn()); },
            abort() { if (!this.pending) return; this.aborted = true; this.reject('abort', 0); }
        };
        state.requests.push(req); return req;
    };
    const input = element('txtMessageContentSearch');
    Object.assign(input.attrs, { 'data-date-id': 'dateInput', 'data-type-id': 'typeInput', 'data-button-id': 'selectButton' });
    element('dateInput').value = '20/11/2026'; element('typeInput').value = '0';
    vm.runInNewContext(source, { window, document, jQuery: $ }, { timeout: 1000 });
    state.ready.forEach(fn => fn());
    return { state, window, element, storage,
        search(keyword) { input.value = keyword; return element('selectButton').click(); },
        rendered() { return element('tblSource tbody').children; },
        clickResult(index) { element('tblSource tbody').children[index].children[1].children[0].click(); },
        pendingDetails() { return state.requests.filter(r => /Detail/.test(r.store) && r.pending); }
    };
}
const ok = rows => ({ Code: '00', ListValue: rows });
const row = (id, type = 'HVN MESSAGE', part = 1) => ({ ID: id, MESS_TYPE: type, PART_NO: part, STATUS: 'Red' });
{
    const h = setup();
    eq(h.state.requests.length, 0, 'No API calls just for opening page');
    h.search('   '); eq(h.state.serverSelects, 1, 'Empty keyword keeps existing server Select behavior');
    h.search('7203'); const list = h.state.requests[0];
    eq(h.state.serverSelects, 1, 'Content search prevents server postback');
    eq(list.store, 'View_Message', 'Normal list uses existing API');
    assert.deepEqual(list.params, { P_DATE: '20/11/2026' }); checks++;
    check(h.element('selectButton').listeners.click[0].capture, 'Capture prevents existing inline postback');
    const items = Array.from({ length: 12 }, (_, i) => row(i + 1, i % 2 ? 'HVN MESSAGE' : 'OVER FLIGHTS', i + 1));
    list.resolve(ok(JSON.stringify([...items, row(99, 'QS MESSAGE'), row(98, 'LIVE FIRE MESSAGE')])));
    eq(h.pendingDetails().length, 4, 'At most four content reads in flight');
    let maxActive = 0;
    while (h.pendingDetails().length) {
        maxActive = Math.max(maxActive, h.pendingDetails().length);
        const req = h.pendingDetails().at(-1), id = Number(req.params.P_PARTNO);
        req.resolve(ok([{ CONTENT: [2, 8, 11].includes(id) ? 'DATA hvn7203 ROUTE' : 'NOT MATCHING' }]));
    }
    eq(maxActive, 4, 'Concurrency remains bounded while pumping all rows');
    assert.deepEqual(h.rendered().map(tr => tr.children[0].textValue), ['2', '8', '11']); checks++;
    eq(h.state.requests.length, 13, 'Read every permitted part once, not only currently visible rows');
    eq(h.window.partNo, ' ', 'Old selected message is cleared when applying filter');
    h.clickResult(1);
    assert.deepEqual(h.state.viewed[0], { id: '8', type: 'HVN MESSAGE', cancel: false }); checks++;
    check(h.element('messageContentSearchStatus').textValue.includes('Send All'), 'Scope of Send All is explicitly unchanged');
    for (const request of h.state.requests) {
        eq(request.options.method, 'PUT', 'Read API uses PUT');
        eq(new URL(request.options.url).searchParams.get('packageName'), 'FLIGHT_DAYFLIGHT', 'Existing package reused');
        eq(request.options.contentType, 'application/json; charset=utf-8', 'JSON header prevents 415');
        eq(request.options.timeout, 30000, 'Bounded API timeout');
        check(!Object.values(request.params).includes(null), 'No JSON null parameter');
        check(/^(View_Message|View_MessageDetail)$/.test(request.store), 'Never call send/mutation APIs while searching');
    }
}
{
    const h = setup(); h.element('typeInput').value = '1'; h.element('dateInput').value = '7-11-2026';
    h.search('điện');
    eq(h.state.requests[0].store, 'View_Message_Cancel', 'Cancel list uses correct existing API');
    eq(h.state.requests[0].params.P_DATE, '07/11/2026', 'Single-digit date normalized');
    eq(h.element('dateInput').value, '07/11/2026', 'Existing view/send callbacks receive the same canonical date as the search API');
    h.state.requests[0].resolve(ok([row(44, '<CANCEL TYPE>')]));
    eq(h.state.requests[1].store, 'View_MessageDetail_Cancel', 'Cancel detail uses correct API');
    assert.deepEqual(h.state.requests[1].params, { P_DATE: '07/11/2026', P_PARTNO: '44', P_MESSTYPE: '<CANCEL TYPE>' }); checks++;
    h.state.requests[1].resolve(ok([{ CONTENT: 'ĐIỆN HỦY CHUYẾN BAY'.normalize('NFD') }]));
    eq(h.rendered().length, 1, 'Case-insensitive Unicode and canonical equivalence supported');
    eq(h.rendered()[0].children[1].children[0].textValue, '<CANCEL TYPE>', 'Message type rendered as text, not HTML');
    h.clickResult(0);
    eq(h.state.viewed[0].cancel, true, 'Cancel selection retains existing ViewContentCL callback');
    h.element('dateInput').value = '08/11/2026'; h.clickResult(0);
    eq(h.state.viewed.length, 1, 'Cannot open filtered row under a different edited date');
}
{
    const h = setup(); h.search('FIRST'); const old = h.state.requests[0]; h.search('SECOND');
    check(old.aborted, 'New search cancels previous list request');
    old.resolve(ok([row(999)]), true);
    eq(h.state.requests.length, 2, 'Late old list cannot start more content requests');
    h.state.requests[1].resolve(ok([row(1), row(2)]));
    const pending = h.pendingDetails();
    h.element('txtMessageContentSearch').value = 'THIRD'; h.element('txtMessageContentSearch').dispatch('input');
    check(pending.every(r => r.aborted), 'Editing keyword cancels all in-flight content reads');
    pending.forEach(r => r.resolve(ok([{ CONTENT: 'SECOND' }]), true));
    check(!h.element('messageContentSearchStatus').textValue.includes('Tìm thấy'), 'Old content callbacks never render stale matches');
}
for (const failure of ['api', 'timeout', 'http', 'invalid', 'missingContent']) {
    const h = setup(); h.search('HVN'); h.state.requests[0].resolve(ok([row(1), row(2)]));
    h.state.requests[1].resolve(ok([{ CONTENT: 'HVN' }]));
    const req = h.state.requests[2];
    if (failure === 'api') req.resolve({ Code: '-99', Message: 'Oracle error' });
    if (failure === 'timeout') req.reject('timeout', 0);
    if (failure === 'http') req.reject('error', 415);
    if (failure === 'invalid') req.resolve({ Code: '00', ListValue: 'not json' });
    if (failure === 'missingContent') req.resolve(ok([]));
    check(h.element('messageContentSearchStatus').styles.color === '#c9302c', failure + ' is visible');
    check(!h.element('messageContentSearchStatus').textValue.includes('Tìm thấy'), failure + ' never reports partial matches as complete');
    eq(h.element('selectButton').attrs['aria-busy'], 'false', failure + ' clears busy state');
}
for (const [id, value] of [['dateInput', '31/02/2026'], ['dateInput', '2026-11-20'], ['typeInput', 'X'], ['txtMessageContentSearch', 'x'.repeat(201)]]) {
    const h = setup(); h.element(id).value = value;
    if (id !== 'txtMessageContentSearch') h.element('txtMessageContentSearch').value = 'TEST';
    const event = h.element('selectButton').click();
    eq(h.state.requests.length, 0, 'Invalid input rejected before request: ' + id);
    check(event.prevented, 'Validation never falls through to postback');
}
{
    const h = setup(); h.element('txtMessageContentSearch').value = 'A%B_';
    const event = h.element('txtMessageContentSearch').dispatch('keydown', { keyCode: 13 });
    check(event.prevented, 'Enter does not submit enclosing ASP.NET form');
    h.state.requests[0].resolve(ok([row(1), row(2)]));
    h.state.requests[1].resolve(ok([{ CONTENT: 'contains A%B_ text' }]));
    h.state.requests[2].resolve(ok([{ CONTENT: 'contains A123Bxx text' }]));
    eq(h.rendered().length, 1, 'Percent/underscore are literal content characters, not SQL wildcards');
    h.search('NONE'); h.state.requests.at(-1).resolve(ok([]));
    check(h.rendered()[0].children[0].textValue.includes('Không có điện văn'), 'Empty list produces explicit no-results row');
    h.search('TEST'); h.state.requests.at(-1).resolve(ok([row(3)]));
    h.element('typeInput').value = '1'; h.element('typeInput').dispatch('change');
    check(h.pendingDetails().length === 0, 'Changing list type cancels reads');
    check(h.rendered()[0].children[0].textValue.includes('bấm Select'), 'Changed scope requires explicit search');
    h.search('TEST'); h.element('window').dispatch('beforeunload');
    check(h.state.requests.at(-1).aborted, 'Navigation aborts requests');
}
{
    const h = setup(); h.window.reportApiBase = ''; h.search('TEST');
    eq(h.state.requests.length, 0, 'Missing API configuration sends no request');
    check(h.element('messageContentSearchStatus').textValue.includes('Thiếu cấu hình'), 'Missing API configuration is visible');
}
{
    const h = setup(); h.search('HVN'); const pending = h.state.requests[0];
    h.window.messBulkSendReloading = true;
    h.element('selectButton').click();
    eq(h.state.serverSelects, 1, 'Send All completion bypasses content filter and performs real Select postback');
    check(pending.aborted, 'Completion cancels pending content reads before navigating');
    eq(h.state.requests.length, 1, 'Completion never starts an extra content lookup instead of postback');
}
const saved = { date: '20/11/2026', mode: '0', keyword: 'HVN7203', createdAt: Date.now() };
{
    const h = setup({ marker: JSON.stringify(saved) });
    eq(h.element('txtMessageContentSearch').value, 'HVN7203', 'Valid one-time marker restores filter after Send All postback');
    eq(h.state.requests.length, 1, 'Restoring filter reads the freshly updated list');
    eq(h.state.requests[0].store, 'View_Message', 'Restore only uses read-only list API');
    eq(h.storage.size, 0, 'Restore marker consumed once, not a persistent page setting');
}
for (const marker of ['invalid JSON', 'x'.repeat(4097), 'null',
    ...[{ ...saved, date: '19/11/2026' }, { ...saved, mode: '1' },
        { ...saved, createdAt: Date.now() - 360000 }, { ...saved, createdAt: Date.now() + 60000 },
        { ...saved, createdAt: 'not a date' }, { ...saved, keyword: 'x'.repeat(201) }].map(JSON.stringify)]) {
    const h = setup({ marker });
    eq(h.state.requests.length, 0, 'Invalid, old or mismatched marker is ignored');
    eq(h.storage.size, 0, 'Invalid marker is discarded');
}
{
    const h = setup({ blockStorage: true }); h.search('TEST');
    eq(h.state.requests.length, 1, 'Blocked browser storage cannot break normal search');
}
console.log('PASS: ' + checks + ' MessManagement content-search assertions; no database/send calls, C#/designer and existing page logic preserved.');
