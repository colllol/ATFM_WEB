const fs = require('fs');
const vm = require('vm');
const assert = require('assert/strict');
const page = fs.readFileSync('prjApplication/Receive_LogFile/InboxNew.aspx', 'utf8');
const block = /        \/\/ Inbox freshness warning\r?\n([\s\S]*?)        \/\/ End inbox freshness warning/.exec(page);
assert.ok(block, 'Freshness implementation must be present');
for (const match of page.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g)) new vm.Script(match[1]);
const warning = { hidden: true, title: '' }, events = {};
let ready;
const document = {};
const eventTarget = {
    ready(callback) { ready = callback; return this; },
    off() { Object.keys(events).forEach(key => delete events[key]); return this; },
    on(name, callback) { events[name] = callback; return this; }
};
function $(selector) {
    if (selector === document) return eventTarget;
    assert.equal(selector, '#inboxDataWarning');
    return {
        prop(name, value) { warning[name] = value; return this; },
        attr(name, value) { warning[name] = value; return this; }
    };
}
const ctx = { $, document, Date, Math, String, Array, parseInt, isNaN, Infinity };
vm.createContext(ctx);
vm.runInContext(block[1], ctx);
let count = 0;
function eq(actual, expected, name) { assert.equal(actual, expected, name); count++; }
function ok(value, name) { assert.ok(value, name); count++; }
const clock = (day, hour, minute, second = 0) => new Date(2026, 10, day, hour, minute, second);
function response(nbr) { return { Code: '00', ListValue: [{ NBR: nbr }] }; }

eq(ctx.getInboxFreshnessState('0558020 161454', clock(16, 14, 54)).stale, false, '14:54 at 14:54 is current');
eq(ctx.getInboxFreshnessState('0558020 161454', clock(16, 14, 56, 59)).stale, false, 'Under three minutes: no warning');
eq(ctx.getInboxFreshnessState('0558020 161454', clock(16, 14, 57)).stale, true, 'Exactly three minutes: warn');
eq(ctx.getInboxFreshnessState('0558020 161454', clock(16, 14, 58)).ageMinutes, 4, 'Extract 1454 from DDHHmm');
eq(ctx.getInboxFreshnessState('KVA4757 161453', clock(16, 14, 58)).timeText, '14:53', 'Alphanumeric CID supported');
eq(ctx.getInboxFreshnessState('0558020\t161454', clock(16, 14, 58)).stale, true, 'Tab separator supported');
for (const value of ['TB4276326', 'TB4276325', '', null, 'X 16145', 'X 1614540', 'X 002359', 'X 322359', 'X 162454', 'X 161460', 'X 161454 tail']) {
    eq(ctx.getInboxFreshnessState(value, clock(16, 14, 58)), null, 'Ignore malformed value ' + value);
}
eq(ctx.getInboxFreshnessState('X 161500', clock(16, 14, 58)), null, 'Future time: skip');
eq(ctx.getInboxFreshnessState('X 162359', clock(17, 0, 1)).stale, false, 'Midnight: two minutes, not 24 hours');
eq(ctx.getInboxFreshnessState('X 162359', clock(17, 0, 2)).stale, true, 'Midnight: exactly three minutes');
eq(ctx.getInboxFreshnessState('X 312358', new Date(2026, 10, 1, 0, 2)).ageMinutes, 4, 'Previous month rollover');
eq(ctx.getInboxFreshnessState('X 312358', new Date(2027, 0, 1, 0, 2)).ageMinutes, 4, 'Previous year rollover');
const invalidClock = new Date('bad');
eq(ctx.getInboxFreshnessState('X 161454', invalidClock), null, 'Invalid browser date: skip');

ctx.updateInboxDataWarning(response('0558020 161454'), clock(16, 14, 58));
eq(warning.hidden, false, 'Show stale status');
ok(warning.title.includes('14:54') && warning.title.includes('4 phút'), 'Tooltip explains message time and delay');
ctx.updateInboxDataWarning(response('0558021 161458'), clock(16, 14, 58));
eq(warning.hidden, true, 'Fresh message clears old warning');
ctx.updateInboxDataWarning(response('0558020 161454'), clock(16, 14, 58));
ctx.updateInboxDataWarning({ Code: '00', ListValue: [{ NBR: 'TB4276326' }, { NBR: 'X 161454' }] }, clock(16, 14, 58));
eq(warning.hidden, true, 'Invalid newest row: do not scan older rows');
ctx.updateInboxDataWarning({ Code: '00', ListValue: [{ NBR: 'X 161454' }, { NBR: 'X 161458' }] }, clock(16, 14, 58));
eq(warning.hidden, false, 'Only first/newest row determines warning');
for (const data of [null, { Code: '00', ListValue: [] }, { Code: '-99', ListValue: [{ NBR: 'X 161454' }] }, { ListValue: 'bad' }]) {
    ctx.updateInboxDataWarning(data, clock(16, 14, 58));
    eq(warning.hidden, true, 'No valid newest row: hide status');
}

const live = { url: '/api/ApiExtension/ExcuteTable?packageName=MESSAGE_PKG&storeName=GetInboxBySearch' };
const archived = { url: '/api/ApiExtension/ExcuteTable?packageName=MESSAGE_PKG&storeName=GetInboxBySearchLogFile' };
eq(ctx.isInboxFreshnessRequest(live), true, 'Live inbox request detected');
eq(ctx.isInboxFreshnessRequest(archived), true, 'Archived inbox request detected');
eq(ctx.isInboxFreshnessRequest({ url: '/api?packageName=MESSAGE_PKG&storeName=GetInboxDetailBy' }), false, 'Ignore detail request');
eq(ctx.isInboxFreshnessRequest({ url: '/api?packageName=OTHER&storeName=GetInboxBySearch' }), false, 'Ignore other package');
eq(ctx.isInboxFreshnessRequest({ url: '/api?packageName=MESSAGE_PKG&storeName=GetInboxBySearchOther' }), false, 'Ignore similar procedure name');
ok(typeof ready === 'function', 'Event registration waits for page initialization');
ready();
const originalUpdate = ctx.updateInboxDataWarning;
const observed = [];
ctx.updateInboxDataWarning = data => observed.push(data);
events['ajaxSuccess.inboxDataFreshness'](null, {}, live, response('X 161454'));
events['ajaxSuccess.inboxDataFreshness'](null, {}, archived, response('X 161454'));
eq(observed.length, 2, 'Both reload routes trigger freshness check after success');
events['ajaxSuccess.inboxDataFreshness'](null, {}, { url: '/other' }, {});
eq(observed.length, 2, 'Unrelated requests cannot alter warning');
events['ajaxError.inboxDataFreshness'](null, {}, live);
eq(observed[2], null, 'Network error clears warning instead of reporting false freshness');
ready();
eq(Object.keys(events).length, 2, 'Repeated initialization does not duplicate handlers');
ctx.updateInboxDataWarning = originalUpdate;
ok(page.includes('role="status" aria-live="polite"'), 'Warning is accessible, non-blocking text');
ok(page.includes('KIỂM TRA DỮ LIỆU'), 'Use requested warning label');
console.log('PASS: ' + count + ' InboxNew freshness checks.');
