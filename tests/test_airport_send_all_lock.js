'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const crypto = require('crypto');
const assert = require('assert/strict');
const root = path.join(__dirname, '..');
const p = 'prjApplication/MessManagement/MessManagementAirPort.aspx';
const page = fs.readFileSync(path.join(root, p), 'utf8').replace(/\r\n/g, '\n');
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
let checks = 0;
function eq(a, b, message) { assert.equal(a, b, message); checks++; }
function check(value, message) { assert.ok(value, message); checks++; }
const outside = process.argv.find(arg => arg.startsWith('--outside-sha='));
if (outside) {
    const original = page.replace(/        \/\/ Send All duplicate-click guard\n[\s\S]*?        \/\/ End Send All duplicate-click guard\n/, '')
        .replace(/            if \(airportBulkSendBusy\) return false;\n/g, '')
        .replace("            return startAirportBulkSend('btnSendAll_Onclick', 'btnSendAll', 'loaddingSendAll');",
            "            preloadImgAfterButton('btnSendAll', 'loaddingSendAll');\n"
            + '            GetArgWithPostBack(\n'
            + "                messType + phanCach + $('#txtAddress').val() + phanCach + $('#txtOrigin').val()\n"
            + "                + phanCachArg + 'btnSendAll_Onclick',\n"
            + "                'btnSendAll_Onclick');")
        .replace("            return startAirportBulkSend('btnSendAllAMHS_Onclick', 'btnSendAllAMHS', 'loaddingSendAllAMHS');",
            "            preloadImgAfterButton('btnSendAllAMHS', 'loaddingSendAllAMHS');\n"
            + '            GetArgWithPostBack(\n'
            + "                messType + phanCach + $('#txtAddress').val() + phanCach + $('#txtOrigin').val()\n"
            + "                + phanCachArg + 'btnSendAllAMHS_Onclick',\n"
            + "                'btnSendAllAMHS_Onclick');")
        .replace("                finishAirportBulkSend(resulf, context);",
            "                unLoadingData('loaddingSendAll');\n                alert(resulf);")
        .replace("                finishAirportBulkSend(resulf, context);",
            "                unLoadingData('loaddingSendAllAMHS');\n                alert(resulf);");
    eq(hash(original), outside.slice('--outside-sha='.length), 'All existing markup, send payloads and user edits outside lock/reload are preserved');
}
for (const [file, expected] of [
    [p + '.cs', '9f78250022d5821c196c9c7308c999c2c2a60f6886a2d527f477888c390286e6'],
    [p + '.designer.cs', 'c42df62490e74dcc4fde2b67638298c56ad4b407e78d0b9930d53cd702e00083']
]) eq(hash(fs.readFileSync(path.join(root, file), 'utf8').replace(/\r\n/g, '\n')), expected, 'No C#/designer changes: ' + file);
const script = [...page.matchAll(/<script\s*>([\s\S]*?)<\/script>/g)].map(m => m[1])
    .find(s => s.includes('function btnOnclickAll()')).replace(/<%=[\s\S]*?%>/g, token => {
        if (token.includes('_phanCachArg')) return '_____';
        if (token.includes('_phanCach')) return '::::';
        if (token.includes('txtBEGINDATE.ClientID')) return 'dateInput';
        if (token.includes('btnOption.ClientID')) return 'selectButton';
        if (token.includes('ApplicationPath.API')) return 'https://example.test/ATFM_API/';
        throw new Error('Unexpected server expression: ' + token);
    });

function setup() {
    const state = { calls: [], alerts: [], confirms: [], preload: [], removed: [], refreshDates: [], reloads: 0,
        confirm: true, failPreload: false, failSend: false, confirmHook: null, callbackHook: null };
    const nodes = { btnSendAll: { disabled: false, attrs: {} }, btnSendAllAMHS: { disabled: false, attrs: {} },
        dateInput: { value: '05/11/2026' }, selectButton: { disabled: false, click() { state.refreshDates.push(nodes.dateInput ? nodes.dateInput.value : null); } },
        txtAddress: { value: 'FF VVNBZPZX VVDNZPZX' }, txtOrigin: { value: 'VVVVZGZX' }, txtContent: { value: 'EDITED CONTENT' } };
    function $(selector) {
        const list = selector.split(',').map(s => nodes[s.trim().slice(1)]).filter(Boolean);
        return { prop(name, value) { list.forEach(n => n[name] = value); return this; },
            attr(name, value) { list.forEach(n => n.attrs[name] = value); return this; },
            val(value) { if (!arguments.length) return list[0] && list[0].value; list.forEach(n => n.value = value); return this; },
            html() { return this; } };
    }
    $.trim = value => String(value || '').trim();
    const ctx = { $, document: { getElementById(id) { return nodes[id] || null; } },
        window: { location: { reload() { state.reloads++; } } },
        alert(message) { state.alerts.push(message); },
        confirm(message) { state.confirms.push(message); if (state.confirmHook) state.confirmHook(); return state.confirm; },
        preloadImgAfterButton(button, spinner) { if (state.failPreload) throw Error('Preload failed'); state.preload.push({ button, spinner }); },
        unLoadingData(spinner) { state.removed.push(spinner); },
        GetArgWithPostBack(payload, context) {
            state.calls.push({ payload, context });
            if (state.failSend) throw Error('Unknown send outcome');
            if (state.callbackHook) state.callbackHook(context);
        } };
    vm.createContext(ctx); vm.runInContext(script, ctx, { timeout: 1000 });
    ctx.messType = 'VVNB';
    return { state, nodes, ctx };
}
{
    const h = setup();
    h.ctx.btnOnclickAll(); h.ctx.btnOnclickAll(); h.ctx.btnOnAMHSclickAll();
    eq(h.state.calls.length, 1, 'Double clicks and cross-channel clicks send only once');
    eq(h.state.confirms.length, 1, 'Duplicate clicks do not open more confirmation dialogs');
    eq(h.state.calls[0].payload, 'VVNB::::FF VVNBZPZX VVDNZPZX::::VVVVZGZX_____btnSendAll_Onclick', 'AFTN payload remains unchanged');
    eq(h.state.calls[0].context, 'btnSendAll_Onclick', 'AFTN callback context unchanged');
    check(h.nodes.btnSendAll.disabled && h.nodes.btnSendAllAMHS.disabled, 'Both bulk buttons are locked');
    eq(h.nodes.btnSendAll.attrs['aria-busy'], 'true', 'Busy state is exposed accessibly');
    eq(h.state.preload.length, 1, 'Only one spinner');
    h.nodes.dateInput.value = '20/11/2026';
    h.ctx.DisplayResult('Đã gửi thành công.', 'btnSendAll_Onclick');
    eq(h.state.alerts.at(-1), 'Đã gửi thành công.', 'Result is shown before refreshing');
    eq(h.state.refreshDates[0], '05/11/2026', 'Refresh keeps the date of the completed batch');
    eq(h.state.reloads, 0, 'Use Select postback instead of GET reload resetting date');
    eq(h.state.removed.at(-1), 'loaddingSendAll', 'AFTN spinner removed');
    check(h.ctx.airportBulkSendBusy, 'Keep lock until navigation finishes');
    h.ctx.DisplayResult('Duplicate result', 'btnSendAll_Onclick'); h.ctx.btnOnclickAll();
    eq(h.state.alerts.length, 1, 'Duplicate completion is ignored');
    eq(h.state.refreshDates.length, 1, 'Only one status refresh');
    eq(h.state.calls.length, 1, 'Queued click after completion cannot resend before navigation');
}
{
    const h = setup(); h.ctx.btnOnAMHSclickAll(); h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 1, 'AMHS bulk lock also blocks AFTN');
    eq(h.state.calls[0].context, 'btnSendAllAMHS_Onclick', 'AMHS context preserved');
    h.ctx.DisplayResult('Đã gửi một phần, dừng do lỗi.', 'btnSendAllAMHS_Onclick');
    eq(h.state.refreshDates.length, 1, 'Partial/error result also refreshes persisted statuses');
    eq(h.state.removed.at(-1), 'loaddingSendAllAMHS', 'AMHS spinner removed');
}
for (const invalid of ['airport', 'address', 'length', 'cancel']) {
    const h = setup();
    if (invalid === 'airport') h.ctx.messType = ' ';
    if (invalid === 'address') h.nodes.txtAddress.value = '   ';
    if (invalid === 'length') h.nodes.txtAddress.value = 'X'.repeat(3800);
    if (invalid === 'cancel') h.state.confirm = false;
    h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 0, invalid + ' never sends');
    check(!h.ctx.airportBulkSendBusy && !h.nodes.btnSendAll.disabled, invalid + ' does not leave an unintended lock');
}
{
    const h = setup();
    h.ctx.DisplayResult('Old callback', 'btnSendAll_Onclick');
    eq(h.state.refreshDates.length, 0, 'Unsolicited/stale result cannot trigger refresh');
    h.ctx.btnOnclickAll(); h.ctx.DisplayResult('Other channel', 'btnSendAllAMHS_Onclick');
    eq(h.state.refreshDates.length, 0, 'Wrong callback context cannot complete active operation');
    h.ctx.DisplayResult('Normal single Send', 'btnSend_Onclick');
    eq(h.state.alerts.at(-1), 'Normal single Send', 'Single Send behavior unchanged');
    eq(h.state.refreshDates.length, 0, 'Single Send does not trigger bulk refresh');
}
{
    const h = setup(); h.state.failPreload = true; h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 0, 'Pre-request failure makes no send call');
    check(!h.ctx.airportBulkSendBusy && !h.nodes.btnSendAll.disabled, 'Known pre-request failure unlocks for retry');
    h.state.failPreload = false; h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 1, 'Retry works after a known unsent failure');
}
{
    const h = setup(); h.state.failSend = true; h.ctx.btnOnclickAll(); h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 1, 'Unknown send result never automatically unlocks or retries');
    check(h.ctx.airportBulkSendBusy && h.nodes.btnSendAll.disabled, 'Unknown outcome remains safely locked');
    check(h.state.alerts[0].includes('Chưa xác định'), 'Unknown result is explicitly reported');
    eq(h.state.refreshDates.length, 0, 'Do not claim an incomplete/unknown send has finished');
}
{
    const h = setup(); h.state.callbackHook = context => h.ctx.DisplayResult('Completed synchronously', context);
    h.ctx.btnOnclickAll(); h.ctx.btnOnclickAll();
    eq(h.state.calls.length, 1, 'Synchronous completion still cannot enable a second send');
    eq(h.state.refreshDates.length, 1, 'Synchronous completion triggers one refresh');
}
{
    const h = setup(); delete h.nodes.btnSendAllAMHS; delete h.nodes.selectButton;
    h.ctx.btnOnclickAll(); h.ctx.DisplayResult('OK', 'btnSendAll_Onclick');
    eq(h.state.calls.length, 1, 'Hidden AMHS button causes no error');
    eq(h.state.reloads, 1, 'Fallback reload only if Select control cannot be found');
}
console.log('PASS: ' + checks + ' Send All lock/completion/date-preserving-refresh assertions; all sends/postbacks mocked.');
