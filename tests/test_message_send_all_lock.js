'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const crypto = require('crypto');
const assert = require('assert/strict');
const root = path.join(__dirname, '..');
const p = 'prjApplication/MessManagement/MessManagement.aspx';
const page = fs.readFileSync(path.join(root, p), 'utf8').replace(/\r\n/g, '\n');
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
let checks = 0;
function eq(a, b, message) { assert.equal(a, b, message); checks++; }
function check(value, message) { assert.ok(value, message); checks++; }
const outside = process.argv.find(arg => arg.startsWith('--outside-sha='));
if (outside) {
    let original = page.replace(/        \/\/ Message Send All duplicate-click guard\n[\s\S]*?        \/\/ End Message Send All duplicate-click guard\n/, '')
        .replace(/            if \(messBulkSendBusy\) return false;\n/g, '')
        .replace('MessManagementContentSearch.js?v=20261119-2', 'MessManagementContentSearch.js?v=20261119-1');
    for (const [context, button, spinner, extra] of [
        ['btnOnclickAll', 'btnSendAll', 'loaddingSendAll', ''],
        ['btnOnAMHSclickAll', 'btnSendAllAMHS', 'loaddingSendAllAMHS', ' + phanCach + messType']
    ]) {
        const start = original.indexOf('                var sendDate =', original.indexOf('function ' + context + '()'));
        const end = original.indexOf('\n', original.indexOf('sendDate);', start));
        check(start > 0 && end > start, 'Found exact bulk-send replacement');
        original = original.slice(0, start) + "                preloadImgAfterButton('" + button + "', '" + spinner + "');\n"
            + "                GetArgWithPostBack(vn + phanCach + ld + phanCach + of + phanCach + $('#txtAddress').val() + phanCach + $('#txtOrigin').val() + phanCach + (dd == '' ? new Date().format('yyyy/mm/dd') : dd.replace(/^(\\d{2})\\/(\\d{2})\\/(\\d{4})$/, '$3/$2/$1'))"
            + extra + " + phanCachArg + '" + context + "', '" + context + "');" + original.slice(end);
        original = original.replace('                finishMessBulkSend(resulf, context);',
            "                unLoadingData('" + spinner + "');\n                alert(resulf);");
    }
    eq(hash(original), outside.slice('--outside-sha='.length), 'All existing markup, payloads and unrelated user edits preserved');
}
for (const [file, expected] of [
    [p + '.cs', '8f1bba3398513bf577ed6934b5bc92a9c5e7d07bc8fcfc0ab7a03445ce053246'],
    [p + '.designer.cs', 'd44f25e5ccfbbe5ef519b4f99a127402b6826283bcaabe9274f26fd3a396f55e']
]) eq(hash(fs.readFileSync(path.join(root, file), 'utf8').replace(/\r\n/g, '\n')), expected, 'No C#/designer changes');
let script = [...page.matchAll(/<script\s*>([\s\S]*?)<\/script>/g)].map(m => m[1])
    .find(s => s.includes('function btnOnclickAll()'));
script += '\n' + page.match(/        function checkMaxlength\(\) \{[\s\S]*?^        \}/m)[0];
script = script.replace(/<%=[\s\S]*?%>/g, token => {
    if (token.includes('_phanCachArg')) return '_____';
    if (token.includes('_phanCach')) return '::::';
    if (token.includes('txtBEGINDATE.ClientID')) return 'ctl00_MainContent_txtBEGINDATE';
    if (token.includes('ddlType.ClientID')) return 'typeInput';
    if (token.includes('btnOption.ClientID')) return 'selectButton';
    if (token.includes('ApplicationPath.API')) return 'https://example.test/ATFM_API/';
    throw Error('Unexpected server expression: ' + token);
});
function setup() {
    const state = { calls: [], alerts: [], confirms: 0, preloads: [], removed: [], refreshes: [], reloads: 0,
        confirm: true, failPreload: false, failSend: false, blockStorage: false, callbackHook: null };
    const storage = new Map();
    const nodes = { btnSendAll: { disabled: false, attrs: {} }, btnSendAllAMHS: { disabled: false, attrs: {} },
        ctl00_MainContent_txtBEGINDATE: { value: '05/11/2026' }, typeInput: { value: '1' },
        txtMessageContentSearch: { value: 'HVN7203' }, txtAddress: { value: 'FF VVNBZPZX VVDNZPZX' },
        txtOrigin: { value: 'VVVVZGZX' }, txtContent: { value: 'EDITED CONTENT' },
        chkVN: { checked: true }, chkLD: { checked: false }, chkOF: { checked: true } };
    nodes.selectButton = { disabled: false, click() { state.refreshes.push({ date: nodes.ctl00_MainContent_txtBEGINDATE.value,
        mode: nodes.typeInput.value, keyword: nodes.txtMessageContentSearch.value }); } };
    function $(selector) {
        const list = selector.split(',').map(s => nodes[s.trim().slice(1)]).filter(Boolean);
        return { prop(name, value) { if (arguments.length === 1) return list[0] && list[0][name]; list.forEach(n => n[name] = value); return this; },
            attr(name, value) { list.forEach(n => n.attrs[name] = value); return this; },
            val(value) { if (!arguments.length) return list[0] && list[0].value; list.forEach(n => n.value = value); return this; },
            html() { return this; } };
    }
    const ctx = { $, document: { getElementById(id) { return nodes[id] || null; } },
        window: { location: { pathname: '/MessManagement/MessManagement.aspx', search: '?Menu_ID=226', reload() { state.reloads++; } },
            sessionStorage: { setItem(k, v) { if (state.blockStorage) throw Error('Blocked'); storage.set(k, v); }, removeItem(k) { storage.delete(k); } } },
        alert(message) { state.alerts.push(message); }, confirm() { state.confirms++; return state.confirm; },
        preloadImgAfterButton(button, spinner) { if (state.failPreload) throw Error('Preload failed'); state.preloads.push({ button, spinner }); },
        unLoadingData(spinner) { state.removed.push(spinner); },
        GetArgWithPostBack(payload, context) { state.calls.push({ payload, context });
            if (state.failSend) throw Error('Unknown send outcome'); if (state.callbackHook) state.callbackHook(context); } };
    vm.createContext(ctx); vm.runInContext(script, ctx, { timeout: 1000 });
    vm.runInContext("Date.prototype.format = function () { return '2026/11/19'; };", ctx);
    return { state, nodes, ctx, storage };
}
for (const amhs of [false, true]) {
    const h = setup(), context = amhs ? 'btnOnAMHSclickAll' : 'btnOnclickAll';
    h.ctx[context](); h.ctx.btnOnclickAll(); h.ctx.btnOnAMHSclickAll();
    eq(h.state.calls.length, 1, 'Repeated/cross-channel clicks send once');
    eq(h.state.confirms, 1, 'Only one confirmation');
    eq(h.state.calls[0].payload, '1::::0::::1::::FF VVNBZPZX VVDNZPZX::::VVVVZGZX::::2026/11/05'
        + (amhs ? '::::OVER FLIGHTS' : '') + '_____' + context, 'Group flags, date, address, origin and AMHS type unchanged');
    eq(h.state.calls[0].context, context, 'Correct callback context');
    check(h.nodes.btnSendAll.disabled && h.nodes.btnSendAllAMHS.disabled, 'Both bulk buttons disabled');
    eq(h.nodes.btnSendAll.attrs['aria-busy'], 'true', 'Accessible busy state');
    eq(h.state.preloads.length, 1, 'One spinner');
    h.nodes.ctl00_MainContent_txtBEGINDATE.value = '20/11/2026'; h.nodes.typeInput.value = '0'; h.nodes.txtMessageContentSearch.value = 'CHANGED';
    h.ctx.DisplayResult('Wrong channel', amhs ? 'btnOnclickAll' : 'btnOnAMHSclickAll');
    eq(h.state.refreshes.length, 0, 'Wrong context ignored');
    h.ctx.DisplayResult('Đã hoàn tất', context);
    eq(h.state.alerts.at(-1), 'Đã hoàn tất', 'Shows completion result');
    assert.deepEqual(h.state.refreshes[0], { date: '05/11/2026', mode: '1', keyword: 'HVN7203' }); checks++;
    eq(h.state.removed.at(-1), amhs ? 'loaddingSendAllAMHS' : 'loaddingSendAll', 'Correct spinner removed');
    eq(h.state.reloads, 0, 'Date-preserving Select postback instead of GET reload');
    const marker = JSON.parse([...h.storage.values()][0]);
    eq(marker.keyword, 'HVN7203', 'One-time marker preserves content filter');
    check(Date.now() - marker.createdAt < 5000, 'Marker has freshness timestamp');
    h.ctx.DisplayResult('Duplicate callback', context); h.ctx[context]();
    eq(h.state.refreshes.length, 1, 'Only one refresh'); eq(h.state.calls.length, 1, 'Lock persists until document reload');
}
for (const invalid of ['length', 'contentLength', 'cancel']) {
    const h = setup();
    if (invalid === 'length') h.nodes.txtAddress.value = 'X'.repeat(3800);
    if (invalid === 'contentLength') h.nodes.txtContent.value = 'X'.repeat(1799);
    if (invalid === 'cancel') h.state.confirm = false;
    h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 0, invalid + ' sends nothing');
    check(!h.ctx.messBulkSendBusy && !h.nodes.btnSendAll.disabled, invalid + ' leaves buttons usable');
}
{
    const h = setup(); h.ctx.DisplayResult('Stale', 'btnOnclickAll');
    eq(h.state.refreshes.length, 0, 'Unsolicited result ignored');
    h.state.failPreload = true; h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 0, 'Pre-request error sends nothing');
    check(!h.ctx.messBulkSendBusy && !h.nodes.btnSendAll.disabled, 'Known unsent error unlocks');
    h.state.failPreload = false; h.ctx.btnOnclickAll(); eq(h.state.calls.length, 1, 'Retry possible after known unsent failure');
}
{
    const h = setup(); h.state.failSend = true; h.ctx.btnOnclickAll(); h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 1, 'Unknown outcome never auto-retries');
    check(h.ctx.messBulkSendBusy && h.nodes.btnSendAll.disabled, 'Unknown outcome stays locked');
    check(h.state.alerts[0].includes('Chưa xác định'), 'Unknown outcome explained');
}
{
    const h = setup(); h.state.callbackHook = context => h.ctx.DisplayResult('Partial/error completion', context);
    h.ctx.btnOnclickAll(); h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 1, 'Synchronous completion still locks queued clicks');
    eq(h.state.refreshes.length, 1, 'Partial/error completion also refreshes stored statuses');
}
{
    const h = setup(); h.state.blockStorage = true; h.ctx.btnOnclickAll(); h.ctx.DisplayResult('OK', 'btnOnclickAll');
    eq(h.state.refreshes.length, 1, 'Blocked storage does not prevent postback');
}
{
    const h = setup(); h.nodes.txtMessageContentSearch.value = ''; h.ctx.btnOnclickAll(); h.ctx.DisplayResult('OK', 'btnOnclickAll');
    eq(h.storage.size, 0, 'No unnecessary restore marker for empty content filter');
}
{
    const h = setup(); h.nodes.ctl00_MainContent_txtBEGINDATE.value = ''; h.ctx.btnOnclickAll();
    check(h.state.calls[0].payload.includes('2026/11/19'), 'Blank date retains current-date fallback');
    h.ctx.DisplayResult('OK', 'btnOnclickAll'); eq(h.state.refreshes[0].date, '19/11/2026', 'Refresh uses actual fallback send date');
}
{
    const h = setup(); delete h.nodes.selectButton; delete h.nodes.btnSendAllAMHS;
    h.ctx.btnOnclickAll(); h.ctx.DisplayResult('OK', 'btnOnclickAll');
    eq(h.state.reloads, 1, 'Fallback reload if Select unavailable; hidden AMHS harmless');
}
console.log('PASS: ' + checks + ' MessManagement Send All assertions; all sends/postbacks mocked.');
