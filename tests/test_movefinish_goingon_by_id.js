'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const assert = require('assert/strict');
const page = fs.readFileSync(path.join(__dirname, '../prjApplication/Day_Flights/DaylyFlight.aspx'), 'utf8');
const controls = page.slice(page.indexOf('        var daylyMoveFlightBusy ='), page.indexOf('        function btnUpdate()'));
const clear = page.slice(page.indexOf('        function btnClearInput()'), page.indexOf('    </script>', page.indexOf('        function btnClearInput()')));
const popupStart = page.indexOf('        function viewPopupInfoExtensionInsert(ele)');
const popup = page.slice(popupStart, page.indexOf('        function btnUpdateStatusLetter(id)', popupStart));
assert.ok(controls.includes('MOVEFINISH_GOINGON_BY_ID'));
assert.ok(!popup.includes('data.ListValue[0]'), 'Do not pick the first member of a non-unique FLIGHT_ID group');
let checks = 2;
function check(value, message) { assert.ok(value, message); checks++; }
function deferred() {
    const callbacks = { done: [], fail: [], always: [] }, request = {};
    for (const key of Object.keys(callbacks)) request[key] = fn => { callbacks[key].push(fn); return request; };
    request.resolve = data => { callbacks.done.forEach(fn => fn(data)); callbacks.always.forEach(fn => fn(data)); };
    request.reject = status => { callbacks.fail.forEach(fn => fn({ status })); callbacks.always.forEach(fn => fn()); };
    return request;
}
function setup() {
    const nodes = new Map(), state = { alerts: [], requests: [], confirms: [], errors: [], accept: true };
    function element(key) {
        if (!nodes.has(key)) nodes.set(key, { value: '', attrs: {}, disabled: false, style: {} });
        return nodes.get(key);
    }
    function $(selector) {
        const node = typeof selector === 'object' ? selector : element(selector);
        const jq = {
            val(value) { if (!arguments.length) return node.value; node.value = value; return jq; },
            attr(key, value) { if (arguments.length === 1) return node.attrs[key]; node.attrs[key] = value; return jq; },
            removeAttr(keys) { keys.split(/\s+/).forEach(key => delete node.attrs[key]); return jq; },
            prop(key, value) {
                if (arguments.length === 1) return node[key];
                node[key] = value;
                if (key === 'selectedIndex' && value === 0) node.value = '--';
                return jq;
            },
            closest() { return $(node.row || { attrs: {} }); },
            addClass() { return jq; },
            text() { return '21/11/2026'; },
            find() { return { filter(fn) { return { length: ['FPL', 'DEP', 'ARR', 'DLA', 'CHG', 'CNL'].filter(value => fn.call({ value })).length }; } }; }
        };
        return jq;
    }
    $.trim = value => String(value).trim();
    $.ajax = options => {
        const request = deferred();
        state.requests.push({ options, request });
        return request;
    };
    class TestDate extends Date { format(pattern) { return pattern === 'dd' ? '21' : '21-11-2026'; } }
    const context = vm.createContext({ $, Date: TestDate, encodeURIComponent,
        alert: text => state.alerts.push(text), confirm: text => { state.confirms.push(text); return state.accept; },
        console: { error: (...args) => state.errors.push(args) }, urlApi: '/api-root/',
        dayFlightInsertContextVersion: 0,
        phanCach: '|', phanCachArg: '#', GetArgWithPostBack() {},
        document: { getElementById: id => element('#' + id) }, lbidBnr: element('#lbidBnr') });
    vm.runInContext((controls + clear + popup).replace(/<%=[\s\S]*?%>/g, 'TEST_USER'), context);
    function open(rowId, flightId = '17391159') {
        const row = { attrs: { 'data-id': rowId, 'data-flight-id': flightId } };
        context.viewPopupInfoExtensionInsert({ attrs: { 'data-id': flightId }, row });
        return state.requests.at(-1);
    }
    return { state, context, $, element, open };
}
function row(id, type, extra = {}) {
    return { ID: id, FLIGHT_ID: 17391159, LETTER_TYPE: type, MOVEFINISH: 0,
        FLIGHTDATE: '2026-11-21', FLIGHTNBR: 'TEST' + id, ETD: '0130', ETA: '0245', ...extra };
}
function ready(id = '1002', type = 'CNL') {
    const t = setup();
    t.open(id).request.resolve({ ListValue: [row(1001, 'FPL'), row(id, type)] });
    return t;
}

let t = setup();
const load = t.open('1002');
check(!t.$('#btnFinishFlight').prop('disabled'), 'Move stays enabled while selected row is loading');
t.context.fnFinishFlight();
check(t.state.requests.length === 1, 'Missing ID during load still cannot send a write');
check(t.$('#btnUpdateInfoChange').prop('disabled'), 'Do not update an uninitialized popup');
load.request.resolve({ ListValue: [row(1001, 'FPL'), row(1002, 'CNL')] });
check(t.$('#txt_popCAllSIGN').val() === 'TEST1002', 'Popup shows clicked ID, not the first FLIGHT_ID member');
check(t.$('#ddlSelectPop').val() === 'CNL', 'Popup uses clicked row status');
check(t.$('#txt_FID').val() === '17391159', 'Legacy Update keeps its existing FLIGHT_ID field');
check(t.$('#btnFinishFlight').attr('data-source-row-id') === '1002', 'Separate primary key retained for Move');
check(!t.$('#btnFinishFlight').prop('disabled'), 'Ready row can be moved');
t.context.fnFinishFlight();
let send = t.state.requests.at(-1);
check(send.options.url.endsWith('storeName=MOVEFINISH_GOINGON_BY_ID'), 'New endpoint has explicit ID semantics');
check(send.options.method === 'PUT' && send.options.contentType === 'application/json; charset=utf-8', 'Correct JSON request');
check(JSON.parse(send.options.data).P_ID === '1002', 'Send source PK, never shared FLIGHT_ID=17391159');
check(JSON.parse(send.options.data).P_USER === 'TEST_USER', 'Current actor retained');
check(!t.$('#btnFinishFlight').prop('disabled'), 'Button stays enabled while move is pending');
check(t.$('#btnFinishFlight').attr('aria-disabled') === 'false', 'Accessible button state stays enabled');
t.context.fnFinishFlight();
check(t.state.requests.length === 2, 'Repeated click cannot send twice');
send.request.resolve({ Code: '00', ListValue: 1 });
check(!t.$('#btnFinishFlight').prop('disabled'), 'Successful selected row remains enabled');
t.open('1002').request.resolve({ ListValue: [row(1002, 'CNL')] });
check(!t.$('#btnFinishFlight').prop('disabled'), 'Moved-row cache does not disable the button');
t.context.fnFinishFlight();
check(t.state.requests.length === 4, 'A completed move may be requested again after reload');

for (const result of [0, -1, null, undefined, [], [1], {}]) {
    t = ready(); t.context.fnFinishFlight(); t.state.requests.at(-1).request.resolve({ ListValue: result });
    check(!t.$('#btnFinishFlight').prop('disabled'), 'Failure permits retry: ' + JSON.stringify(result));
    check(!t.state.alerts.some(message => message.includes('success!')), 'Failure is not called success');
}
t = ready(); t.context.fnFinishFlight(); t.state.requests.at(-1).request.resolve({ ListValue: '1' });
check(!t.$('#btnFinishFlight').prop('disabled'), 'Numeric string success leaves button enabled');
t = ready(); t.context.fnFinishFlight(); t.state.requests.at(-1).request.reject(500);
check(!t.$('#btnFinishFlight').prop('disabled') && !t.context.daylyMoveFlightBusy, 'HTTP failure unlocks retry');
t = ready(); t.$('#ddlSelectPop').val('FPL'); t.context.fnFinishFlight();
check(t.state.requests.length === 1, 'Unsaved cancellation/state change cannot move old database state');
t = ready(); t.$('#ddlSelectPop').val('--'); t.context.fnFinishFlight();
check(t.state.requests.length === 1, 'Clearing the LETTER field is also an unsaved state change');
t = ready('1002', null); t.context.fnFinishFlight();
check(t.state.requests.length === 2, 'Stored null LETTER with unchanged placeholder can move as non-CNL');
t = ready(); t.state.accept = false; t.context.fnFinishFlight();
check(t.state.requests.length === 1 && !t.context.daylyMoveFlightBusy, 'Canceled confirmation makes no write request');

t = setup(); t.open(undefined);
check(t.state.requests.length === 0, 'Missing row ID never falls back to FLIGHT_ID');
t = setup(); t.open('1002').request.resolve({ ListValue: [row(1001, 'FPL')] });
check(!t.$('#btnFinishFlight').prop('disabled'), 'Missing selected row does not disable button');
t.context.fnFinishFlight(); check(t.state.requests.length === 1, 'No write after row mismatch');
t = setup(); t.open('1002').request.resolve({ ListValue: [row(1002, 'CNL', { FLIGHT_ID: 999 })] });
check(!t.$('#btnFinishFlight').prop('disabled'), 'Wrong flight group does not disable button');
t.context.fnFinishFlight();
check(t.state.requests.length === 1, 'Wrong flight group still cannot send a write');
t = setup(); t.open('1002').request.reject(503);
check(!t.$('#btnFinishFlight').prop('disabled'), 'Failed load leaves button enabled');
t.context.fnFinishFlight();
check(t.state.requests.length === 1, 'Failed load still cannot send a write');
t = setup(); t.open('1002').request.resolve({ ListValue: [row(1002, 'CNL', { MOVEFINISH: 1 })] });
check(!t.$('#btnFinishFlight').prop('disabled'), 'Already moved source row remains enabled');
t.context.fnFinishFlight();
check(t.state.requests.length === 2, 'Server-moved flag does not block retry');

t = setup(); const firstLoad = t.open('1002'); const secondLoad = t.open('1003');
firstLoad.request.resolve({ ListValue: [row(1002, 'CNL')] });
check(t.$('#btnFinishFlight').attr('data-source-row-id') === undefined, 'Old popup response cannot attach old ID');
secondLoad.request.resolve({ ListValue: [row(1003, 'DEP')] });
check(t.$('#txt_popCAllSIGN').val() === 'TEST1003', 'Newest popup wins');
t = ready(); t.context.fnFinishFlight(); send = t.state.requests.at(-1);
t.open('1003').request.resolve({ ListValue: [row(1003, 'DEP')] });
check(!t.$('#btnFinishFlight').prop('disabled'), 'New popup does not disable the Move button');
t.context.fnFinishFlight();
check(t.state.requests.length === 3, 'Busy flag still blocks overlap after switching popup');
send.request.resolve({ ListValue: 1 });
check(t.$('#btnFinishFlight').attr('data-source-row-id') === '1003' && !t.$('#btnFinishFlight').prop('disabled'), 'Old move completion does not mark another row moved');
check(t.context.daylyFindGoingOnRow([row(1002, 'CNL'), row(1002, 'DEP')], '1002') === null, 'Ambiguous duplicate ID in response rejected');
for (const id of ['', '0', '-1', '1.2', '17391159 OR 1=1', null, undefined]) check(t.context.daylyPositiveRowId(id) === '', 'Invalid PK rejected');
console.log('PASS: ' + checks + ' selected-row Move/popup/API/concurrency checks; no live API calls.');
