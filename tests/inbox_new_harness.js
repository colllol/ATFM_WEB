'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const source = fs.readFileSync(path.join(__dirname, '../prjApplication/Receive_LogFile/InboxNew.js'), 'utf8');

module.exports = function setup() {
    const state = { nodes: {}, requests: [], timers: new Map(), nextTimer: 0,
        ready: [], now: new Date(2026, 10, 19, 14, 58, 0), document: { hidden: false } };
    function node(id) {
        return { id, value: '', textValue: '', props: {}, attrs: {}, styles: {}, classes: new Set(),
            events: {}, children: [], scroll: 0, parentNode: null };
    }
    function element(id) { return state.nodes[id] || (state.nodes[id] = node(id)); }
    function collection(nodes) {
        return { length: nodes.length,
            val(value) { if (!arguments.length) return nodes[0] && nodes[0].value; nodes.forEach(n => n.value = value); return this; },
            text(value) { if (!arguments.length) return nodes[0] && nodes[0].textValue; nodes.forEach(n => n.textValue = String(value)); return this; },
            prop(key, value) { if (arguments.length === 1) return nodes[0] && nodes[0].props[key]; nodes.forEach(n => n.props[key] = value); return this; },
            attr(key, value) { if (arguments.length === 1) return nodes[0] && nodes[0].attrs[key]; nodes.forEach(n => n.attrs[key] = value); return this; },
            css(key, value) { nodes.forEach(n => n.styles[key] = value); return this; },
            on(name, fn) { nodes.forEach(n => n.events[name] = fn); return this; },
            ready(fn) { state.ready.push(fn); return this; },
            multiDate() { nodes.forEach(n => n.multiDate = true); return this; },
            addClass(name) { nodes.forEach(n => n.classes.add(name)); return this; },
            removeClass(name) { nodes.forEach(n => n.classes.delete(name)); return this; },
            empty() { nodes.forEach(n => n.children = []); return this; },
            append(child) { nodes.forEach(n => child._nodes.forEach(c => { n.children.push(c); c.parentNode = n; })); return this; },
            parent() { return collection(nodes.map(n => n.parentNode || element(n.id + ':parent'))); },
            scrollTop(value) { if (!arguments.length) return nodes[0] && nodes[0].scroll; nodes.forEach(n => n.scroll = value); return this; },
            _nodes: nodes
        };
    }
    const window = { reportApiBase: 'https://example.test/ATFM_API',
        setInterval(fn, ms) { const id = ++state.nextTimer; state.timers.set(id, { fn, ms }); return id; },
        clearInterval(id) { state.timers.delete(id); } };
    function $(selector) {
        if (selector === state.document) return collection([element('document')]);
        if (selector === window) return collection([element('window')]);
        if (selector === '<div>') return collection([node('item')]);
        if (selector === '#lblNbr div') return collection(element('lblNbr').children);
        return collection(selector.split(',').map(s => element(s.trim().slice(1))));
    }
    $.fn = { multiDate() {} };
    $.ajax = options => {
        const handlers = { done: [], fail: [], always: [] };
        const request = { options, params: JSON.parse(options.data), readyState: 1, aborted: false,
            store: new URL(options.url).searchParams.get('storeName'),
            done(fn) { handlers.done.push(fn); return this; },
            fail(fn) { handlers.fail.push(fn); return this; },
            always(fn) { handlers.always.push(fn); return this; },
            resolve(data, force = false) {
                if (this.aborted && !force) return;
                this.readyState = 4;
                handlers.done.forEach(fn => fn(data)); handlers.always.forEach(fn => fn());
            },
            reject(status = 'error', http = 500, message) {
                this.readyState = 4;
                const xhr = { status: http, responseJSON: message ? { Message: message } : null };
                handlers.fail.forEach(fn => fn(xhr, status)); handlers.always.forEach(fn => fn());
            },
            abort() { this.aborted = true; this.reject('abort', 0); }
        };
        state.requests.push(request);
        return request;
    };
    class TestDate extends Date {
        constructor(...args) { super(...(args.length ? args : [state.now])); }
        static now() { return state.now.getTime(); }
    }
    const sandbox = { window, document: state.document, jQuery: $, Date: TestDate };
    const script = source.replace('    $(document).ready(init);', `
    window.inboxTest = { parseInboxCidTimestamp:parseInboxCidTimestamp,
        getInboxFreshnessState:getInboxFreshnessState, updateInboxDataWarning:updateInboxDataWarning,
        rowsFrom:rowsFrom, getAddress:getAddress, formatReceived:formatReceived, readSearch:readSearch,
        refresh:refresh, stop:stop, state:function(){return {activeSearch:activeSearch,selectedKey:selectedKey};} };
    $(document).ready(init);`);
    vm.createContext(sandbox);
    vm.runInContext(script, sandbox, { timeout: 1000 });
    return { state, window, element, api: window.inboxTest,
        init() { state.ready.forEach(fn => fn()); },
        tick() { [...state.timers.values()].forEach(t => t.fn()); },
        latest(store) { return state.requests.filter(r => r.store === store).at(-1); },
        click(index) { element('lblNbr').children[index].events.click(); } };
};
