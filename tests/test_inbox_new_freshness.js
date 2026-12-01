const assert = require('assert/strict');
const fs = require('fs');
const path = require('path');
const harness = require('./inbox_new_harness')();
const ctx = harness.api, warning = harness.element('inboxDataWarning');
let count = 0;
function eq(actual, expected, name) { assert.equal(actual, expected, name); count++; }
function ok(value, name) { assert.ok(value, name); count++; }
const clock = (day, hour, minute, second = 0) => new Date(2026, 10, day, hour, minute, second);
function response(nbr) { return [{ NBR: nbr }]; }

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
eq(warning.props.hidden, false, 'Show stale status');
ok(warning.attrs.title.includes('14:54') && warning.attrs.title.includes('4 phút'), 'Tooltip explains message time and delay');
ctx.updateInboxDataWarning(response('0558021 161458'), clock(16, 14, 58));
eq(warning.props.hidden, true, 'Fresh message clears old warning');
ctx.updateInboxDataWarning(response('0558020 161454'), clock(16, 14, 58));
ctx.updateInboxDataWarning([{ NBR: 'TB4276326' }, { NBR: 'X 161454' }], clock(16, 14, 58));
eq(warning.props.hidden, true, 'Invalid newest row: do not scan older rows');
ctx.updateInboxDataWarning([{ NBR: 'X 161454' }, { NBR: 'X 161458' }], clock(16, 14, 58));
eq(warning.props.hidden, false, 'Only first/newest row determines warning');
for (const data of [null, [], [null]]) {
    ctx.updateInboxDataWarning(data, clock(16, 14, 58));
    eq(warning.props.hidden, true, 'No valid newest row: hide status');
}

const page = fs.readFileSync(path.join(__dirname, '../prjApplication/Receive_LogFile/InboxNew.aspx'), 'utf8');
ok(page.includes('role="status" aria-live="polite"'), 'Warning is accessible, non-blocking text');
ok(page.includes('KIỂM TRA DỮ LIỆU'), 'Use requested warning label');
console.log('PASS: ' + count + ' InboxNew freshness checks.');
