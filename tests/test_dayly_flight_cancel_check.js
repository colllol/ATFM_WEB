'use strict';
const assert = require('assert/strict');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const page = fs.readFileSync(path.join(__dirname, '../prjApplication/Day_Flights/DaylyFlight.aspx'), 'utf8');
const code = page.slice(page.indexOf('var dayFlightInsertCancelCheckPending ='), page.indexOf('function UpdateInfosFlight()'))
    .replace(/<%=[\s\S]*?%>/g, 'TEST_USER');
assert.ok(code.includes('function btnInsert()') && code.includes('function insertDayFlightAfterCancelCheck('));
let checks = 0;
function deferred() {
    const callbacks = { done: [], fail: [], always: [] };
    const request = {};
    for (const kind of Object.keys(callbacks)) request[kind] = fn => { callbacks[kind].push(fn); return request; };
    request.resolve = value => { callbacks.done.forEach(fn => fn(value)); callbacks.always.forEach(fn => fn(value)); };
    request.reject = () => { callbacks.fail.forEach(fn => fn({ status: 500 })); callbacks.always.forEach(fn => fn()); };
    return request;
}
function setup() {
    const values = {
        '#txt_popCAllSIGN': ' hvn7203 ', '#txt_popFROM': ' vvnb ', '#txt_popTO': ' vvts ',
        '#txt_popPERMDATE': '18-11-2026', '#txt_popETD': '180500', '#txt_popETA': '180700'
    };
    const state = { visible: true, rows: [{}], disabled: false, alerts: [], requests: [], inserts: [], reloads: 0 };
    function $(selector) {
        if (selector === 'tr[data-isInsert="true"]') return state.rows;
        return {
            val: () => values[selector] || '',
            attr: () => '1',
            prop: (key, value) => { if (value !== undefined && key === 'disabled') state.disabled = value; return state.disabled; },
            is: () => state.visible
        };
    }
    $.trim = text => text.trim();
    $.isArray = Array.isArray;
    $.each = (items, fn) => items.forEach((item, index) => fn(index, item));
    $.ajax = options => {
        if (options.url.includes('CheckExitFlight')) {
            const request = deferred();
            state.requests.push({ options, request });
            return request;
        }
        assert.ok(options.url.endsWith('api/DayFlights/InsertManual_GoingOn'));
        state.inserts.push(options.data);
        return { always: fn => { fn({ Code: '00' }); } };
    };
    const context = vm.createContext({ $, alert: text => state.alerts.push(text), urlApi: '/api-root/',
        btnSearch_Onclick: () => state.reloads++ });
    vm.runInContext(code, context);
    return { state, values, context };
}
function result(exists, code = '00') { return { Code: code, ListValue: [{ IS_EXISTS: exists }] }; }
let test = setup();
test.context.btnInsert();
assert.equal(test.state.inserts.length, 0, 'Wait for the check before writing'); checks++;
assert.equal(test.state.disabled, true); checks++;
assert.equal(test.state.requests[0].options.url, '/api-root/api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=CheckExitFlight'); checks++;
assert.equal(test.state.requests[0].options.method, 'PUT'); checks++;
assert.equal(test.state.requests[0].options.contentType, 'application/json; charset=utf-8'); checks++;
assert.deepEqual(JSON.parse(test.state.requests[0].options.data), {
    P_CALLSIGN: 'HVN7203', P_FROM_AIRP: 'VVNB', P_TO_AIRP: 'VVTS', P_FLIGHTDATE: '2026-11-18'
}); checks++;
test.context.btnInsert();
assert.equal(test.state.requests.length, 1, 'Double click does not start another check'); checks++;
test.state.requests[0].request.resolve(result(1));
assert.equal(test.state.inserts.length, 0); checks++;
assert.match(test.state.alerts[0], /đã tồn tại.*T_FLIGHTCANCEL/); checks++;
assert.equal(test.state.disabled, false); checks++;
for (const exists of [0, '0']) {
    test = setup(); test.context.btnInsert(); test.state.requests[0].request.resolve(result(exists));
    assert.equal(test.state.inserts.length, 1); checks++;
    assert.equal(test.state.inserts[0].FLIGHTDATE, '2026/11/18'); checks++;
    assert.equal(test.state.reloads, 1); checks++;
    assert.equal(test.state.disabled, false); checks++;
}
for (const response of [null, {}, { Code: '-99', ListValue: null }, result(0, '-99'),
    { Code: '00', ListValue: [] }, { Code: '00', ListValue: [null] },
    { Code: '00', ListValue: [{ IS_EXISTS: 0 }, { IS_EXISTS: 0 }] },
    { Code: '00', ListValue: '0' }, result('unexpected')]) {
    test = setup(); test.context.btnInsert(); test.state.requests[0].request.resolve(response);
    assert.equal(test.state.inserts.length, 0); checks++;
    assert.match(test.state.alerts[0], /Không kiểm tra được/); checks++;
    assert.equal(test.state.disabled, false); checks++;
}
test = setup(); test.context.btnInsert(); test.state.requests[0].request.reject();
assert.equal(test.state.inserts.length, 0); checks++;
assert.match(test.state.alerts[0], /Không kết nối được/); checks++;
assert.equal(test.state.disabled, false); checks++;
for (const text of ['18-11-2026', '18/11/2026', '2026-11-18', '2026/11/18', ' 18/11/2026 ']) {
    test = setup(); test.values['#txt_popPERMDATE'] = text;
    assert.equal(test.context.getFlightCancelCheckValues().P_FLIGHTDATE, '2026-11-18'); checks++;
}
test = setup(); test.values['#txt_popPERMDATE'] = '7/1/2026';
assert.equal(test.context.getFlightCancelCheckValues().P_FLIGHTDATE, '2026-01-07'); checks++;
test.values['#txt_popPERMDATE'] = '29/02/2028';
assert.equal(test.context.getFlightCancelCheckValues().P_FLIGHTDATE, '2028-02-29'); checks++;
for (const text of ['', '31-11-2026', '29-02-2026', '18/13/2026', '2026-11-18T12:00:00', '01-01-0001']) {
    test = setup(); test.values['#txt_popPERMDATE'] = text; test.context.btnInsert();
    assert.equal(test.state.requests.length, 0); checks++;
    assert.match(test.state.alerts[0], /Ngày bay/); checks++;
}
for (const key of ['#txt_popCAllSIGN', '#txt_popFROM', '#txt_popTO']) {
    test = setup(); test.values[key] = ' '; test.context.btnInsert();
    assert.equal(test.state.requests.length, 0); checks++;
}
for (const key of ['#txt_popCAllSIGN', '#txt_popFROM', '#txt_popTO', '#txt_popPERMDATE']) {
    test = setup(); test.context.btnInsert(); test.values[key] = key === '#txt_popPERMDATE' ? '19-11-2026' : 'CHANGED';
    test.state.requests[0].request.resolve(result(0));
    assert.equal(test.state.inserts.length, 0); checks++;
    assert.match(test.state.alerts[0], /đã thay đổi/); checks++;
}
test = setup(); test.context.btnInsert(); test.state.visible = false; test.state.requests[0].request.resolve(result(0));
assert.equal(test.state.inserts.length, 0, 'Closing the popup cancels the save'); checks++;
test = setup(); test.context.btnInsert(); test.context.dayFlightInsertContextVersion++;
test.state.requests[0].request.resolve(result(0));
assert.equal(test.state.inserts.length, 0, 'Opening another popup invalidates the previous check'); checks++;
test = setup(); test.state.rows = []; test.context.btnInsert();
assert.equal(test.state.requests.length, 0); checks++;
assert.equal(test.state.alerts[0], 'No Insert.'); checks++;
const update = page.slice(page.indexOf('function btnUpdate()'), page.indexOf('function btnClearInput()'));
assert.ok(!update.includes('CheckExitFlight'), 'Update is not gated by the new Add check'); checks++;
console.log('PASS: ' + checks + ' DaylyFlight cancellation preflight checks.');
