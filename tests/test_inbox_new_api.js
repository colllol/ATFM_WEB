'use strict';
const assert = require('assert/strict');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const crypto = require('crypto');
const setup = require('./inbox_new_harness');
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
function eq(a, b, message) { assert.equal(a, b, message); checks++; }
const ok = rows => ({ Code: '00', ListValue: rows });
const row = (id, source = 'LIVE', nbr = 'X 191454') => ({ ID: String(id), SOURCE_STORE: source, NBR: nbr, TOTAL_RECORDS: 20 });
const root = path.join(__dirname, '..');
const page = fs.readFileSync(path.join(root, 'prjApplication/Receive_LogFile/InboxNew.aspx'), 'utf8');
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
const jsSource = fs.readFileSync(path.join(root, 'prjApplication/Receive_LogFile/InboxNew.js'), 'utf8');
const intervalMs = Number(jsSource.match(/var intervalMs = (\d+)/)[1]);
let preserved = page.replace(/\r\n/g, '\n')
    .replace('        <label for="chkInboxAutoRefresh" style="margin-left: 10px; font-weight: normal;">\n'
        + '            <input id="chkInboxAutoRefresh" type="checkbox" checked="checked" /> Tự động tải lại\n'
        + '        </label>\n', '')
    .replace('>Tự động tải lại</span>', '>Tự động tải lại: 30 giây</span>')
    .replace('InboxNew.js?v=20261119-2', 'InboxNew.js?v=20261119-1');
// The strict snapshot is optional because existing user edits are not committed.
const outside = process.argv.find(arg => arg.startsWith('--outside-sha='));
if (outside) eq(hash(preserved), outside.slice('--outside-sha='.length), 'Existing page unchanged outside toggle/status/cache version');
else check(page.includes('id="chkInboxAutoRefresh"') && page.includes('checked="checked"'), 'Auto reload checkbox is present and defaults to on');
eq(hash(fs.readFileSync(path.join(root, 'prjApplication/Receive_LogFile/InboxNew.aspx.cs'))),
    '776a4b19e2a28bc358e57fa54e1a6723deec8cd1a0794644e7e4703df5b7352d', 'C# unchanged');
eq(hash(fs.readFileSync(path.join(root, 'prjApplication/Receive_LogFile/InboxNew.aspx.designer.cs'))),
    'ef662cf7bc1029e96a59d1f1648367a1a498a46489b6f8eb896cdb77cbf8368b', 'Designer unchanged');
for (const match of page.matchAll(/<script\s*>([\s\S]*?)<\/script>/g)) new vm.Script(match[1]);
check(page.includes('InboxNew.js?v=20261119-2'), 'New JavaScript is loaded with cache version');
check(!page.includes('function LoadData(') && !page.includes('bindInboxFreshnessEvents'), 'No legacy duplicate requests/global warning listeners');
{
    const h = setup(); h.init();
    eq(h.state.requests.length, 2, 'Load list and monitor immediately without waiting for interval');
    eq(h.state.timers.size, 1, 'One refresh timer');
    eq([...h.state.timers.values()][0].ms, intervalMs, 'Timer keeps configured interval');
    eq(h.element('inboxAutoRefreshStatus').textValue, 'Tự động tải lại: ' + intervalMs / 1000 + ' giây', 'Displayed seconds come from the same configured interval');
    const search = h.latest('SearchInbox'), latest = h.latest('LatestInbox');
    assert.deepEqual(search.params, { P_FROMDATE: '2026-11-19', P_TODATE: '2026-11-19', P_CALLSIGN: '',
        P_FROM_AIRP: '', P_TO_AIRP: '', P_LETTER_TYPE: '', P_START: 1, P_END: 100 }); checks++;
    assert.deepEqual(latest.params, {}); checks++;
    for (const request of h.state.requests) {
        eq(request.options.method, 'PUT', 'Existing generic API uses PUT');
        eq(new URL(request.options.url).searchParams.get('packageName'), 'INBOX_NEW_PKG', 'Query-only package');
        eq(request.options.contentType, 'application/json; charset=utf-8', 'JSON content type prevents 415');
        eq(request.options.global, false, 'No global AJAX warning interference');
        eq(request.options.timeout, 30000, 'Requests are bounded');
    }
    search.resolve(ok(JSON.stringify([row(1, 'LIVE', '<img onerror=bad>')])));
    eq(h.element('lblNbr').children[0].textValue, '<img onerror=bad>', 'CID uses text nodes, not injected HTML/onclick');
    check(!Object.hasOwn(h.element('lblNbr').children[0].attrs, 'onclick'), 'No string-generated event handler');
    eq(h.element('inboxLoadStatus').textValue, 'Đã tải 1/20 điện văn (mới nhất trước).', 'Show displayed/total count');
    latest.resolve(ok([{ NBR: 'X 191454' }]));
    eq(h.element('inboxDataWarning').props.hidden, false, 'Global latest at 14:54 warns at 14:58');
    h.element('txtFromDateSearch').value = '31-10-2026'; h.element('txtToDateSearch').value = '19-11-2026';
    h.element('txt_popCAllSIGN').value = ' 7203 '; h.element('txt_popFROM').value = ' vvnb ';
    h.element('txt_popTO').value = 'vvts'; h.element('ddlSelectPop').value = 'fpl';
    h.window.btnSeacrch_OnClick();
    const history = h.latest('SearchInbox');
    eq(history.params.P_FROMDATE, '2026-10-31', 'Cross-month search uses full date range, not heuristic routing');
    eq(history.params.P_CALLSIGN, '7203', 'CALLSIGN has its own API parameter');
    eq(history.params.P_FROM_AIRP, 'VVNB', 'FROM is departure airport, not message origin');
    eq(history.params.P_TO_AIRP, 'VVTS', 'TO is arrival airport, not content substring');
    eq(history.params.P_LETTER_TYPE, 'FPL', 'Message-type dropdown is sent');
    check(!Object.hasOwn(history.params, 'P_NBR') && !Object.hasOwn(history.params, 'P_ORIGIN'), 'No legacy wrong parameter mappings');
    history.resolve(ok([row(2, 'ARCHIVE', 'X 311000')]));
    eq(h.element('inboxDataWarning').props.hidden, false, 'Historical/filtered list cannot change global freshness warning');
    h.element('txt_popCAllSIGN').value = 'UNSUBMITTED'; h.tick();
    eq(h.latest('SearchInbox').params.P_CALLSIGN, '7203', 'Automatic reload keeps applied filters, not unsent edits');
    const monitor = h.latest('LatestInbox'); assert.deepEqual(monitor.params, {}); checks++;
    const before = h.state.requests.length; h.tick();
    eq(h.state.requests.length, before, 'No overlapping list or monitor requests');
    monitor.resolve(ok([{ NBR: 'X 191458' }]));
    eq(h.element('inboxDataWarning').props.hidden, true, 'Current live message clears stale warning');
}
{
    const h = setup(); h.init(); const old = h.latest('SearchInbox');
    h.element('txt_popCAllSIGN').value = 'HVN7203'; h.window.btnSeacrch_OnClick();
    check(old.aborted, 'New manual search aborts previous request');
    old.resolve(ok([row(99)]), true);
    eq(h.element('lblNbr').children.length, 0, 'Late superseded search cannot overwrite result');
    eq(h.element('btnSeacrch').props.disabled, true, 'Old completion cannot release current request button');
    h.latest('SearchInbox').resolve(ok([row(1), row(2, 'ARCHIVE')]));
    h.click(0); const detail1 = h.latest('GetInboxDetail');
    assert.deepEqual(detail1.params, { P_ID: '1', P_SOURCE: 'LIVE' }); checks++;
    eq(detail1.options.contentType, 'application/json; charset=utf-8', 'Detail requests also send JSON content type');
    h.click(1); const detail2 = h.latest('GetInboxDetail');
    check(detail1.aborted, 'Changing selected message cancels old detail');
    assert.deepEqual(detail2.params, { P_ID: '2', P_SOURCE: 'ARCHIVE' }); checks++;
    detail1.resolve(ok([{ CONTENT: 'WRONG OLD DETAIL', FROM_PL: 'OLD' }]), true);
    eq(h.element('txtContent').value, '', 'Stale detail response cannot show the wrong message');
    const content = 'ZCZC X 191454\r\nFF VVDNZPZX VVTSZPZX\r\nVVNBZPZX\r\n191454 VVTSZPZX\r\n(DEP-HVN7203-VVNB1400-VVTS)\r\nNNNN';
    detail2.resolve(ok([{ CONTENT: content, LETTERNBR_PK: '2026-11-19T14:05:00', FROM_PL: 'VVTSZPZX' }]));
    eq(h.element('txtAddress').value, 'VVDNZPZX VVTSZPZX VVNBZPZX', 'Bounded address extraction handles continuation lines');
    eq(h.element('txtTimeReceive').value, '19-11-2026 14:05', 'Display actual minutes, not month');
    eq(h.element('txtContent').value, content, 'Full content preserved');
    h.element('lblNbr:parent').scroll = 70;
    h.tick(); h.latest('SearchInbox').resolve(ok([row(1), row(2, 'ARCHIVE')]));
    eq(h.element('txtContent').value, content, 'Auto refresh preserves viewed content');
    check(h.element('lblNbr').children[1].classes.has('select'), 'Auto refresh preserves selected item');
    eq(h.element('lblNbr:parent').scroll, 70, 'Auto refresh preserves scroll');
    h.tick(); h.latest('SearchInbox').resolve(ok([row(1)]));
    eq(h.element('txtContent').value, '', 'Removed selected item clears detail instead of showing unrelated content');
}
for (const edit of [
    ['txtFromDateSearch', '31-02-2026'], ['txtToDateSearch', '2026-11-19'], ['txtFromDateSearch', '20-11-2026'],
    ['txt_popFROM', 'VV'], ['txt_popTO', 'VV1B'], ['txt_popCAllSIGN', "X' OR 1=1"], ['ddlSelectPop', 'XXX']
]) {
    const h = setup(); h.init(); const before = h.state.requests.length;
    h.element(edit[0]).value = edit[1]; h.window.btnSeacrch_OnClick();
    eq(h.state.requests.length, before, 'Invalid input never calls API: ' + edit.join('='));
    eq(h.element('inboxLoadStatus').styles.color, '#c9302c', 'Input validation gives visible feedback');
}
{
    const h = setup(); h.init(); h.latest('SearchInbox').resolve(ok([row(1)]));
    h.latest('LatestInbox').resolve(ok([{ NBR: 'X 191454' }]));
    h.tick(); h.latest('SearchInbox').resolve({ Code: '-99', Message: 'Oracle query failed' });
    eq(h.element('lblNbr').children.length, 1, 'Error preserves last good list');
    eq(h.element('inboxLoadStatus').textValue, 'Oracle query failed', 'API Code -99 is not treated as success');
    h.latest('LatestInbox').reject('timeout', 0);
    eq(h.element('inboxDataWarning').props.hidden, true, 'Failed monitor clears unsupported stale assertion');
    check(h.element('inboxAutoRefreshStatus').textValue.includes('Chưa kiểm tra được'), 'Failed monitoring is visible, not reported as fresh');
    h.tick(); h.latest('LatestInbox').resolve(ok([{ NBR: 'TB4276326' }, { NBR: 'X 191454' }]));
    eq(h.element('inboxDataWarning').props.hidden, true, 'Unparseable latest never falls back to an older row');
    h.latest('SearchInbox').reject('error', 415);
    check(h.element('inboxLoadStatus').textValue.includes('415'), 'HTTP error details are visible');
    eq(h.element('btnSeacrch').props.disabled, false, 'Search is re-enabled after request failure');
    h.tick(); h.latest('SearchInbox').reject('parsererror', 200); h.latest('LatestInbox').resolve(ok([]));
    check(h.element('inboxLoadStatus').textValue.includes('JSON'), 'Malformed JSON is reported as a parsing error, not HTTP 200 connection failure');
    h.state.document.hidden = true; const count = h.state.requests.length; h.tick();
    eq(h.state.requests.length, count, 'Hidden tab does not poll');
    h.state.document.hidden = false; h.element('document').events['visibilitychange.inboxNew']();
    eq(h.state.requests.length, count + 2, 'Visible tab refreshes immediately');
    h.element('window').events['beforeunload.inboxNew']();
    eq(h.state.timers.size, 0, 'Leaving page stops timer');
    check(h.latest('SearchInbox').aborted && h.latest('LatestInbox').aborted, 'Leaving page aborts active requests');
}
{
    const h = setup(); h.init(); h.latest('SearchInbox').resolve(ok([])); h.latest('LatestInbox').resolve(ok([]));
    h.state.now = new Date(2026, 10, 20, 0, 1); h.tick();
    eq(h.latest('SearchInbox').params.P_FROMDATE, '2026-11-20', 'Untouched default date advances at midnight');
    eq(h.element('txtFromDateSearch').value, '20-11-2026', 'Date input tracks untouched default date');
    h.element('txtFromDateSearch').value = '31-10-2026'; h.element('txtToDateSearch').value = '31-10-2026';
    h.window.btnSeacrch_OnClick(); h.latest('SearchInbox').resolve(ok([])); h.latest('LatestInbox').resolve(ok([]));
    h.state.now = new Date(2026, 10, 21); h.tick();
    eq(h.latest('SearchInbox').params.P_FROMDATE, '2026-10-31', 'Explicit historical range is not changed at midnight');
}
{
    const h = setup(); h.init();
    const toggle = enabled => {
        h.element('chkInboxAutoRefresh').props.checked = enabled;
        h.element('chkInboxAutoRefresh').events['change.inboxNew']();
    };
    eq(h.element('chkInboxAutoRefresh').props.checked, true, 'Auto refresh starts enabled');
    h.latest('SearchInbox').resolve(ok([row(1)])); h.click(0);
    const detail = h.latest('GetInboxDetail');
    h.tick(); const automatic = h.latest('SearchInbox'), monitor = h.latest('LatestInbox');
    const oldTimer = [...h.state.timers.values()][0].fn;
    toggle(false);
    eq(h.state.timers.size, 0, 'Switching off clears the interval');
    check(automatic.aborted && monitor.aborted, 'Switching off cancels in-flight automatic list/monitor requests');
    check(!detail.aborted, 'Switching off leaves selected detail request running');
    eq(h.element('inboxAutoRefreshStatus').textValue, 'Tự động tải lại: Đã tắt', 'Off state is visible');
    eq(h.element('btnSeacrch').props.disabled, false, 'Search remains available after cancelling automatic load');
    detail.resolve(ok([{ CONTENT: 'VIEWED MESSAGE', FROM_PL: 'VVNBZPZX' }]));
    automatic.resolve(ok([row(999)]), true); monitor.resolve(ok([{ NBR: 'X 191454' }]), true);
    eq(h.element('txtContent').value, 'VIEWED MESSAGE', 'Late cancelled list cannot replace/clear the selected detail');
    eq(h.element('lblNbr').children[0].textValue, 'X 191454', 'Switching off preserves last good list');
    eq(h.element('inboxDataWarning').props.hidden, true, 'Cancelled monitor cannot restore frozen warning');
    const count = h.state.requests.length;
    oldTimer(); h.tick(); h.element('document').events['visibilitychange.inboxNew']();
    eq(h.state.requests.length, count, 'Queued ticks and visibility events cannot reload when off');
    h.window.btnSeacrch_OnClick();
    eq(h.state.requests.length, count + 1, 'Manual Search still works while off');
    const manual = h.latest('SearchInbox'); toggle(false);
    check(!manual.aborted, 'Turning off does not cancel a manual Search');
    manual.resolve(ok([row(1)]));
    eq(h.element('txtContent').value, 'VIEWED MESSAGE', 'Manual Search while off preserves selected detail');
    const beforeEnable = h.state.requests.length; toggle(true);
    eq(h.state.requests.length, beforeEnable + 2, 'Switching on immediately loads list and live monitor');
    eq(h.state.timers.size, 1, 'Switching on creates one interval');
    eq([...h.state.timers.values()][0].ms, intervalMs, 'Re-enabled timer keeps configured interval');
    eq(h.element('inboxAutoRefreshStatus').textValue, 'Tự động tải lại: ' + intervalMs / 1000 + ' giây', 'On status reports configured seconds');
    const currentMonitor = h.latest('LatestInbox');
    monitor.resolve(ok([]), true); h.tick();
    eq(h.latest('LatestInbox'), currentMonitor, 'Late cancelled completion cannot clear a newer monitor request');
    for (let i = 0; i < 3; i++) { toggle(false); toggle(true); }
    eq(h.state.timers.size, 1, 'Repeated switching never creates duplicate timers');
}
{
    const h = setup(); h.init();
    h.element('txt_popCAllSIGN').value = 'HVN7203'; h.window.btnSeacrch_OnClick();
    const manual = h.latest('SearchInbox');
    h.element('chkInboxAutoRefresh').props.checked = false;
    h.element('chkInboxAutoRefresh').events['change.inboxNew']();
    check(!manual.aborted, 'Manual Search pending at switch-off is not interrupted');
    eq(manual.params.P_CALLSIGN, 'HVN7203', 'Switching does not alter applied filters');
    manual.resolve(ok([row(2)]));
    eq(h.element('lblNbr').children.length, 1, 'Manual result still renders when automatic mode is off');
}
{
    const h = setup();
    eq(h.api.getAddress('malformed text without header'), '', 'Malformed content cannot hang address parser');
    eq(h.api.getAddress('FF VVNBZPZX'), 'VVNBZPZX', 'Truncated address header terminates');
    eq(h.api.formatReceived('/Date(' + new Date(2026, 10, 19, 14, 5).getTime() + ')/'), '19-11-2026 14:05', '.NET JSON dates supported');
    eq(h.api.formatReceived(null), '', 'Missing received time is not converted into a false 1970 date');
    assert.throws(() => h.api.rowsFrom({ Code: '00', ListValue: {} }), /không hợp lệ/); checks++;
    assert.throws(() => h.api.rowsFrom({ Code: '00', ListValue: 'bad json' }), /không hợp lệ/); checks++;
    h.window.reportApiBase = ''; h.init();
    eq(h.state.requests.length, 0, 'Missing API configuration makes no request');
    check(h.element('inboxLoadStatus').textValue.includes('Thiếu cấu hình'), 'Configuration error is visible');
}
console.log('PASS: ' + checks + ' InboxNew API/refresh/filter/detail assertions; C# and designer unchanged.');
