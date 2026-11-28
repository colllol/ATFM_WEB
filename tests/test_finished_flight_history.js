'use strict';
const assert = require('assert/strict');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const root = path.join(__dirname, '..');
const isReview = process.argv.includes('--review');
const source = fs.readFileSync(path.join(root, 'prjApplication/FinishFlights/',
    isReview ? 'ListFinishedFlights.aspx' : 'ListFinishedFlightAccepts.aspx'), 'utf8').replace(/\r\n/g, '\n');
const block = source.match(/^    <!-- BEGIN finished flight history -->\n[\s\S]*?^    <!-- END finished flight history -->\n/m);
assert.ok(block);
const code = block[0].match(/<script>([\s\S]*?)<\/script>/)[1];
const restored = source.replace(block[0], '')
    .replace(/action-buttons finished-flight-actions/g, 'action-buttons')
    .replace(/                        \+ renderFinishedFlightHistoryButton\(b\.FLIGHT_ID\)\n                        \+ "<\/div>"\n/g, '');
const beforeHash = process.argv.find(arg => arg.startsWith('--before-sha='));
if (beforeHash) {
    assert.equal(crypto.createHash('sha256').update(restored).digest('hex'),
        beforeHash.slice('--before-sha='.length), 'All existing page changes preserved');
}
const cs = fs.readFileSync(path.join(root, 'prjApplication/FinishFlights/ListFinishedFlights.aspx.cs'));
assert.equal(crypto.createHash('sha256').update(cs).digest('hex'),
    '088b01c47a1c4ad360c264484b8266c0e86dc9a63bd2373577752c42d1327b54', 'Shared code-behind unchanged');
let checks = beforeHash ? 3 : 2;
function check(value, label) { assert.ok(value, label); checks++; }
if (isReview) {
    check(/#btnDeleteByChecked,[\s\S]*?#tblSource a\[title="Delete"\] \{ display: none !important; \}/.test(block[0]), 'Review Delete controls stay CSS-hidden, History remains separate');
    const accepted = fs.readFileSync(path.join(root, 'prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx'), 'utf8');
    const acceptedBlock = accepted.match(/<!-- BEGIN finished flight history -->[\s\S]*?<!-- END finished flight history -->/)[0];
    check(code === acceptedBlock.match(/<script>([\s\S]*?)<\/script>/)[1].replace(/\r\n/g, '\n'), 'Review page uses identical read-only history JavaScript');
}
function setup() {
    const state = { elements: {}, requests: [], events: {}, focused: [], connected: true };
    function element(key) {
        if (!state.elements[key]) state.elements[key] = { attrs: {}, classes: new Set(), html: '', text: '' };
        return state.elements[key];
    }
    const document = {
        documentElement: { contains() { return state.connected; } },
        getElementById(id) { return { focus() { state.focused.push(id); } }; }
    };
    function $(selector) {
        const key = selector === document ? 'document' : selector;
        const node = typeof selector === 'object' && selector !== document ? selector : element(key);
        return {
            attr(name, value) {
                if (arguments.length > 1) { node.attrs[name] = value; return this; }
                return node.attrs[name];
            },
            addClass(name) { node.classes.add(name); return this; },
            removeClass(name) { node.classes.delete(name); return this; },
            empty() { node.html = ''; node.text = ''; return this; },
            html(value) { if (arguments.length) { node.html = value; return this; } return node.html; },
            text(value) { if (arguments.length) { node.text = value; return this; } return node.text; },
            closest() { return { find() { return { first() { return { val() { return node.callsign; } }; } }; } }; },
            off(name) { delete state.events[name]; return this; },
            on(name, fn) { state.events[name] = fn; return this; },
            prop() { return false; },
            paging() { return this; }
        };
    }
    $.isArray = Array.isArray;
    $.each = (rows, fn) => rows.forEach((row, index) => fn(index, row));
    $.ajax = options => {
        const callbacks = { done: [], fail: [], always: [] };
        const request = { options, aborted: false };
        for (const key of Object.keys(callbacks)) request[key] = fn => { callbacks[key].push(fn); return request; };
        request.resolve = data => { callbacks.done.forEach(fn => fn(data)); callbacks.always.forEach(fn => fn()); };
        request.reject = (xhr, status) => { callbacks.fail.forEach(fn => fn(xhr, status)); callbacks.always.forEach(fn => fn()); };
        request.abort = () => { request.aborted = true; request.reject({}, 'abort'); };
        state.requests.push(request);
        return request;
    };
    const sandbox = { $, document, urlApi: 'https://example.test/ATFM_API/', pageSize: 100, ddlPageSize: { value: '100' },
        returnEmpty: value => value == null ? '' : value };
    vm.createContext(sandbox);
    vm.runInContext(code, sandbox, { timeout: 1000 });
    if (!isReview) {
        const deleteRenderer = source.slice(source.indexOf('function renderFinishedAcceptedDeleteButton(record)'), source.indexOf('function readFinishedAcceptedDeleteResult(response)'));
        vm.runInContext(deleteRenderer, sandbox, { timeout: 1000 });
    }
    vm.runInContext("Date.prototype.format = function () { return '19-11-2026'; };", sandbox);
    const render = source.slice(source.indexOf('function Render2Table(data)'), source.indexOf('function RenderTable(data)'));
    vm.runInContext(render, sandbox, { timeout: 1000 });
    function button(id, callsign) {
        return { attrs: { 'data-flight-id': id }, callsign, focus() { state.focused.push('opener-' + id); } };
    }
    return { sandbox, state, element, button };
}
function history(id, change) {
    return { HISTORY_ID: '9007199254740993', FLIGHT_ID: id, OLD_FLIGHT_ID: id,
        ACTION_TYPE: 'UPDATE', CALLSIGN: 'HVN7203', FLIGHTDATE: '19-11-2026',
        ACTION_USER: 'USER1', ACTION_DATE: '19-11-2026 10:00:00 +07:00',
        CHANGE_DETAIL: change || 'ETD: [0800] -> [0900]\nATA: [(empty)] -> [1000]' };
}
{
    const { sandbox: s, state: st, element, button } = setup();
    const b = button('501', 'HVN7203');
    check(s.showFinishedFlightHistory(b) === false, 'Click prevents default form behavior');
    const request = st.requests[0];
    check(request.options.method === 'PUT', 'Read-only history procedure uses API PUT');
    check(request.options.url === 'https://example.test/ATFM_API/api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ListHistoryFinishedFlight', 'Correct API endpoint');
    assert.deepEqual(JSON.parse(request.options.data), { P_FLIGHT_ID: '501' }); checks++;
    check(element('#finishedFlightHistoryTitle').text.includes('HVN7203') && element('#finishedFlightHistoryTitle').text.includes('501'), 'Title identifies clicked flight');
    check(element('#finishedFlightHistoryBackdrop').attrs['aria-hidden'] === 'false', 'Popup opens accessibly');
    check(element('#finishedFlightHistoryMessage').text.includes('Đang tải'), 'Loading shown');
    const change = 'ROUTE: [A] -> [B]\n' + '<img src=x onerror=alert(1)>' + 'Nội dung '.repeat(700);
    request.resolve({ Code: '00', ListValue: [history('501', change)] });
    const html = element('#finishedFlightHistoryBody').html;
    check(html.includes('Cập nhật') && html.includes('USER1') && html.includes('+07:00'), 'Action, user and server timezone displayed');
    check(!html.includes('<img') && html.includes('&lt;img'), 'History text safely HTML-encoded');
    check(html.includes('Nội dung '.repeat(700)), 'History over 4000 characters retained in full');
    check(html.includes('\n') && block[0].includes('white-space: pre-wrap'), 'Field changes keep readable line breaks');
    check(element('#finishedFlightHistoryMessage').text.includes('1 lần'), 'History count shown');
    st.events['keydown.finishedFlightHistory']({ key: 'Escape' });
    check(element('#finishedFlightHistoryBackdrop').attrs['aria-hidden'] === 'true', 'Escape closes popup');
    check(st.focused.includes('opener-501'), 'Keyboard focus returns to clicked history button');
}
{
    const { sandbox: s, state: st, element, button } = setup();
    s.showFinishedFlightHistory(button('501', 'A'));
    s.showFinishedFlightHistory(button('502', 'B'));
    check(st.requests[0].aborted, 'Previous history request aborted on another row');
    st.requests[1].resolve({ Code: '00', ListValue: JSON.stringify([history('502', 'SECOND')]) });
    st.requests[0].resolve({ Code: '00', ListValue: [history('501', 'STALE')] });
    check(element('#finishedFlightHistoryBody').html.includes('SECOND') && !element('#finishedFlightHistoryBody').html.includes('STALE'), 'Late response cannot overwrite another flight');
    s.showFinishedFlightHistory(button('503', 'C'));
    s.closeFinishedFlightHistory();
    st.requests[2].resolve({ Code: '00', ListValue: [history('503', 'CLOSED')] });
    check(st.requests[2].aborted && !element('#finishedFlightHistoryBody').html.includes('CLOSED'), 'Closing aborts pending request and ignores later response');
}
for (const data of [
    { Code: '-99', Message: 'Missing procedure' },
    { Code: '00', ListValue: 'not json' },
    { Code: '00', ListValue: {} },
    { Code: '00', ListValue: [history('999', 'WRONG')] }
]) {
    const { sandbox: s, state: st, element, button } = setup();
    s.showFinishedFlightHistory(button('501', 'A'));
    st.requests[0].resolve(data);
    check(element('#finishedFlightHistoryMessage').classes.has('text-danger'), 'Error is explicit');
    check(element('#finishedFlightHistoryBody').html === '', 'No wrong/stale history rendered on API error');
}
for (const rows of [[], null, '[]']) {
    const { sandbox: s, state: st, element, button } = setup();
    s.showFinishedFlightHistory(button('501', 'A'));
    st.requests[0].resolve({ Code: '00', ListValue: rows });
    check(element('#finishedFlightHistoryMessage').text.includes('Chưa có lịch sử'), 'Empty history is not an API failure');
}
{
    const { sandbox: s, state: st, element, button } = setup();
    s.showFinishedFlightHistory(button('501', 'A'));
    st.requests[0].reject({}, 'error');
    check(element('#finishedFlightHistoryMessage').classes.has('text-danger'), 'HTTP error displayed');
    s.showFinishedFlightHistory(button('502', 'B'));
    st.requests[1].resolve({ Code: '00', ListValue: [{ ...history('501', 'OLD ID'), OLD_FLIGHT_ID: '502' }] });
    check(element('#finishedFlightHistoryBody').html.includes('OLD ID'), 'Rekey history accepted only for matching old/current flight ID');
    for (const id of ['', '0', '-1', '1e3', '1.5', '1" onclick="bad', null]) {
        check(s.renderFinishedFlightHistoryButton(id) === '', 'Invalid key produces no injectable button');
        const count = st.requests.length;
        s.showFinishedFlightHistory(button(id, 'A'));
        check(st.requests.length === count, 'Invalid key never sent to API');
    }
    check(s.renderFinishedFlightHistoryButton('9007199254740993').includes('data-flight-id="9007199254740993"'), 'Large numeric ID remains exact string');
    const row = { FLIGHTNBR: 'HVN7203', FROM_AIRP: 'VVNB', TO_AIRP: 'VVTS', FLIGHTDATE: '2026-11-19', FLIGHT_PK: 999 };
    const html = s.Render2Table({ ListValue: [{ ...row, FLIGHT_ID: 501, RNUM: 1 }, { ...row, FLIGHT_ID: 502, RNUM: 2 }] });
    check((html.match(/class="finished-flight-history-button"/g) || []).length === 2, 'Icon present in normal and duplicate-highlight row branches');
    check(html.includes('data-flight-id="501"') && html.includes('data-flight-id="502"') && !html.includes('data-flight-id="999"'), 'History key is FLIGHT_ID, never FLIGHT_PK');
    if (isReview) {
        const renderer = source.slice(source.indexOf('function Render2Table(data)'), source.indexOf('function RenderTable(data)'));
        const expectedDeletes = (renderer.match(/^[ \t]*\+ "<i[^\n]*btnDeleteOnclick\(/gm) || []).length;
        check([1, 2].includes(expectedDeletes) && (html.match(/fa-trash-o/g) || []).length === expectedDeletes
            && html.includes('btnDeleteOnclick(501)') && html.includes('btnDeleteOnclick(502)') === (expectedDeletes === 2),
            'Existing Delete markup is preserved; review CSS hides these controls');
    } else {
        check((html.match(/fa-trash-o/g) || []).length === 2 && (html.match(/deleteFinishedAcceptedRow\(this\)/g) || []).length === 2, 'Physical-row delete actions remain adjacent to history');
    }
    check((html.match(/finished-flight-actions/g) || []).length === 2 && (html.match(/<\/div><\/td>/g) || []).length === 2, 'Action groups closed and fit both icons');
    check(block[0].includes('min-width: 64px !important'), 'Action column reserves enough width');
}
console.log('PASS: ' + checks + ' checks; history UI/API, both row branches, escaping, large content, stale requests; existing page/C# preserved.');
