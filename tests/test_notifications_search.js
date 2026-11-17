const fs = require('fs'), vm = require('vm'), assert = require('assert/strict');
const source = fs.readFileSync('prjApplication/SLOTS/Notifications.js', 'utf8');
let passed = 0;
function eq(a, b, name) { assert.equal(a, b, name); passed++; }
function ok(value, name) { assert.ok(value, name); passed++; }
function deferred() {
    let state, value; const callbacks = { done: [], fail: [], always: [] }, api = {};
    for (const key of Object.keys(callbacks)) api[key] = fn => {
        if (state && (key === state || key === 'always')) fn(value);
        else if (!state) callbacks[key].push(fn);
        return api;
    };
    function finish(key, data) {
        if (state) return;
        state = key; value = data;
        callbacks[key].forEach(fn => fn(data)); callbacks.always.forEach(fn => fn(data));
    }
    api.resolve = data => finish('done', data); api.reject = data => finish('fail', data);
    return api;
}
class Element {
    constructor(tag = 'div') {
        this.tagName = tag; this.children = []; this.attrs = {}; this.events = {};
        this.className = ''; this._text = ''; this._html = ''; this.value = ''; this.hidden = false; this.disabled = false;
        this.classList = {
            add: name => this.classList.toggle(name, true),
            contains: name => this.className.split(/\s+/).includes(name),
            toggle: (name, enabled) => { const set = new Set(this.className.split(/\s+/).filter(Boolean)); enabled ? set.add(name) : set.delete(name); this.className = [...set].join(' '); }
        };
    }
    get firstChild() { return this.children[0]; }
    appendChild(node) { this.children.push(node); node.parentNode = this; return node; }
    removeChild(node) { this.children.splice(this.children.indexOf(node), 1); }
    set textContent(value) { this._text = String(value); this.children = []; }
    get textContent() { return this._text + this.children.map(child => child.textContent).join(''); }
    set innerHTML(value) { this._html = value; this.children = []; }
    get innerHTML() { return this._html; }
    setAttribute(name, value) { this.attrs[name] = String(value); }
    getAttribute(name) { return this.attrs[name] == null ? null : this.attrs[name]; }
    addEventListener(name, callback) { (this.events[name] ||= []).push(callback); }
    fire(name, properties = {}) {
        const event = Object.assign({ target: this, prevented: false, preventDefault() { this.prevented = true; } }, properties);
        for (const fn of this.events[name] || []) fn.call(this, event);
        return event;
    }
    focus() { this.focused = true; }
}
function harness(items) {
    const nodes = {}, requests = [];
    const node = id => nodes[id] || (nodes[id] = new Element());
    const statuses = [-1, 0, 1].map(value => { const e = new Element('button'); e.setAttribute('data-status', value); return e; });
    const sources = ['ALL', 'AI_QUERY'].map(value => { const e = new Element('button'); e.setAttribute('data-source', value); return e; });
    const root = node('notificationsPage');
    root.setAttribute('data-endpoint', '/Handlers/Notification.ashx');
    root.querySelectorAll = selector => selector.includes('data-status') ? statuses : sources;
    const h = { node, requests, statuses, sources, items, hold: null };
    function response(data) {
        let filtered = items.filter(item => (data.source !== 'AI_QUERY' || item.SOURCE_TYPE === 'AI')
            && (data.status === -1 || item.STATUS === data.status));
        const query = String(data.q || '').toLowerCase();
        if (query) filtered = filtered.filter(item => (item.TITLE + ' ' + item.CONTENT).toLowerCase().includes(query));
        return { Code: '00', Value: items.filter(item => !item.STATUS).length,
            AIUnreadCount: items.filter(item => !item.STATUS && item.SOURCE_TYPE === 'AI').length,
            SumRecord: filtered.length, ListValue: filtered.slice((data.page - 1) * 100, data.page * 100) };
    }
    h.response = response;
    const $ = { trim: value => String(value || '').trim(), extend: (...args) => Object.assign(...args), ajaxSettings: { xhr: () => ({}) } };
    $.ajax = options => {
        const result = deferred(), data = Object.assign({}, options.data);
        requests.push({ options, data, result });
        setImmediate(() => { if (data.q !== h.hold) result.resolve(response(data)); });
        return result;
    };
    const document = { title: 'Thông báo', getElementById: node, createElement: tag => new Element(tag),
        createTextNode: text => { const e = new Element('#text'); e.textContent = text; return e; },
        createEvent: () => ({ initCustomEvent() {} }), dispatchEvent() {} };
    const window = { jQuery: $, location: { search: '', pathname: '/Notifications.aspx', hash: '' },
        history: { replaceState() {} }, setTimeout: callback => setImmediate(callback) };
    vm.runInNewContext(source, { document, window, console, Date, Object, String, Array, Math, parseInt, isNaN, decodeURIComponent, encodeURIComponent });
    return h;
}
function item(id, title, content, type = 'email', status = 0) {
    return { ID: id, TITLE: title || 'Thông báo ' + id, CONTENT: content || 'Nội dung ' + id, SOURCE_TYPE: type, STATUS: status, DATETIME: '2026-11-17T12:00:00' };
}
const tick = () => new Promise(resolve => setImmediate(resolve));
async function settle() { for (let i = 0; i < 4; i++) await tick(); }
function search(h, query) { h.node('notificationsSearch').value = query; h.node('notificationsSearchButton').fire('click'); }
(async () => {
    let list = Array.from({ length: 205 }, (_, i) => item(i + 1));
    list[150] = item(151, 'Tiêu đề đặc biệt', 'Điện văn kế hoạch', 'AI');
    let h = harness(list); await settle();
    eq(h.node('notificationsRows').children.length, 100, 'Initial list remains one server page');
    search(h, '  đặc biệt  '); await settle();
    eq(h.requests.at(-1).data.q, 'đặc biệt', 'Trimmed title keyword sent to server');
    eq(h.requests.at(-1).data.page, 1, 'Search returns to page one');
    eq(h.node('notificationsRows').children.length, 1, 'Result outside initial page can be shown');
    ok(h.node('notificationsRows').textContent.includes('Tiêu đề đặc biệt'), 'Title result displayed');
    ok(h.node('notificationsSummary').textContent.includes('Từ khóa: "đặc biệt"'), 'Show applied keyword');
    eq((h.node('notificationsSummary').textContent.match(/Từ khóa:/g) || []).length, 1, 'Applied keyword appears only once');
    ok(h.node('notificationsMarkAll').title.includes('không chỉ kết quả tìm kiếm'), 'Clarify unchanged mark-all scope');
    const composingCount = h.requests.length;
    h.node('notificationsSearch').fire('keydown', { key: 'Enter', isComposing: true }); await settle();
    eq(h.requests.length, composingCount, 'IME composition Enter does not submit search');
    h.node('notificationsSearch').value = 'ĐIỆN VĂN';
    const enter = h.node('notificationsSearch').fire('keydown', { key: 'Enter' }); await settle();
    eq(enter.prevented, true, 'Enter does not post back WebForms');
    eq(h.node('notificationsRows').children.length, 1, 'Content keyword supported');
    h.sources[1].fire('click'); await settle();
    eq(h.requests.at(-1).data.q, 'ĐIỆN VĂN', 'Keep query when changing source');
    eq(h.requests.at(-1).data.source, 'AI_QUERY', 'Combine keyword with source');
    h.statuses[1].fire('click'); await settle();
    eq(h.requests.at(-1).data.status, 0, 'Combine keyword with unread filter');
    h.node('notificationsRefresh').fire('click'); await settle();
    eq(h.requests.at(-1).data.q, 'ĐIỆN VĂN', 'Refresh preserves applied query');
    h.node('notificationsClearSearch').fire('click'); await settle();
    eq(h.requests.at(-1).data.q, '', 'Clear resets query');
    eq(h.requests.at(-1).data.source, 'AI_QUERY', 'Clear preserves source filter');
    eq(h.node('notificationsClearSearch').disabled, true, 'Clear disabled after reset');
    eq(h.node('notificationsSearch').focused, true, 'Clear returns focus to keyword');
    const before = h.requests.length;
    search(h, 'x'.repeat(251)); await settle();
    eq(h.requests.length, before, 'Reject too-long query without sending request');
    eq(h.node('notificationsError').hidden, false, 'Explain too-long query');

    h = harness(Array.from({ length: 205 }, (_, i) => item(i + 1, 'Đặc biệt ' + i, 'Nội dung', 'AI'))); await settle();
    h.sources[1].fire('click'); await settle();
    ok(h.node('notificationsPageInfo').textContent.includes('Trang 1/3'), 'AI uses total count, not page length');
    search(h, 'Đặc biệt'); await settle();
    const second = h.node('notificationsPager').children.find(button => button.getAttribute('data-page') === '2');
    h.node('notificationsPager').fire('click', { target: second }); await settle();
    eq(h.requests.at(-1).data.page, 2, 'Pagination advances filtered result');
    eq(h.requests.at(-1).data.q, 'Đặc biệt', 'Pagination preserves query');
    ok(h.node('notificationsPageInfo').textContent.includes('Trang 2/3'), 'Filtered count drives pagination');
    h.node('notificationsSearch').fire('keydown', { key: 'Escape' }); await settle();
    eq(h.requests.at(-1).data.q, '', 'Escape clears applied search');

    h = harness([item(1, 'new result', 'Nội dung')]); await settle();
    h.hold = 'old'; search(h, 'old'); await tick();
    const old = h.requests.at(-1);
    search(h, 'new');
    old.result.resolve({ Code: '00', Value: 1, SumRecord: 1, ListValue: [item(99, 'old stale result', 'Old')] });
    await settle();
    eq(h.requests.at(-1).data.q, 'new', 'Queue latest keyword while previous request is loading');
    ok(h.node('notificationsRows').textContent.includes('new result'), 'Latest result rendered');
    ok(!h.node('notificationsRows').textContent.includes('old stale result'), 'Stale keyword response ignored');
    console.log('PASS: ' + passed + ' notifications search UI checks.');
})().catch(error => { console.error(error); process.exitCode = 1; });
