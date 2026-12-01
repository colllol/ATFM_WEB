'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const crypto = require('crypto');
const assert = require('assert/strict');
const root = path.join(__dirname, '..');
const page = fs.readFileSync(path.join(root, 'prjApplication/Receive_LogFile/Inbox.aspx'), 'utf8').replace(/\r\n/g, '\n');
const hash = text => crypto.createHash('sha256').update(text).digest('hex');
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
function eq(a, b, message) { assert.equal(a, b, message); checks++; }
check(/<input id="txtNbrSearch" type="hidden" value=""\s*\/>/.test(page), 'CID/CSN input is hidden and initially empty');
check(!/<label[^>]*for="txtNbrSearch"/.test(page), 'CID/CSN search label is removed');
check(page.includes('<label for="lblNbr">CID/CSN</label>'), 'CID/CSN message list remains visible');
check(page.includes('id="txtOriginSearch" type="text"'), 'ORIGIN search remains visible');
check(page.includes('id="txtContentSearch" type="text"'), 'Content search remains visible');
eq((page.match(/P_NBR: ''/g) || []).length, 3, 'Live, archive and Excel force empty CID filter');
check(!page.includes("P_NBR: $('#txtNbrSearch').val()"), 'Hidden stale/browser-restored CID is never submitted');
check(page.includes('ORIGIN: detail.ORIGIN'), 'Excel Origin uses the actual ORIGIN field');
check(!page.includes('ORIGIN: detail.FROM_PL'), 'Excel no longer labels recipient addresses as Origin');
check(page.includes('JSON.stringify(getSearchRequestData(start, end))'), 'Excel uses the same origin/content payload helper');
const outside = process.argv.find(arg => arg.startsWith('--outside-sha='));
if (outside) {
    const original = page.replace('        <input id="txtNbrSearch" type="hidden" value="" />',
        '        <label for="txtNbrSearch">Nbr:</label>\n        <input id="txtNbrSearch" type="text" />')
        .replace(/P_NBR: ''/g, "P_NBR: $('#txtNbrSearch').val()")
        .replace('ORIGIN: detail.ORIGIN', 'ORIGIN: detail.FROM_PL');
    eq(hash(original), outside.slice('--outside-sha='.length), 'All other page logic and existing user edits preserved');
}
for (const [file, expected] of [
    ['Inbox.aspx.cs', '580df21ab489458f7f9913335f417ddc3fcc6b512d977d08ef30d800bffd6a95'],
    ['Inbox.aspx.designer.cs', '71f36d5c696ff4af157db61b630a6667b09dd5b22a79951d24e2d473c7299df8']
]) eq(hash(fs.readFileSync(path.join(root, 'prjApplication/Receive_LogFile', file), 'utf8').replace(/\r\n/g, '\n')), expected, file + ' unchanged');

for (const script of page.matchAll(/<script\s*>([\s\S]*?)<\/script>/g)) new vm.Script(script[1]);
const functions = [...page.matchAll(/        function (formatDateForApi|getSearchRequestData|LoadData|LoadDataLogFile)\([^)]*\) \{[\s\S]*?\n        \}/g)].map(match => match[0]);
eq(functions.length, 4, 'Test real production payload functions');
function setup(origin, hidden) {
    const values = { '#txtFromDateSearch': '19-11-2026', '#txtToDateSearch': '20-11-2026',
        '#txtOriginSearch': origin, '#txtNbrSearch': hidden, '#txtContentSearch': 'HVN7203' };
    const requests = [];
    function $(selector) { return { val() { return values[selector]; }, html() { return this; }, hide() { return this; }, prop() { return this; } }; }
    $.trim = value => String(value || '').trim();
    $.ajax = options => {
        requests.push(options);
        return { readyState: 1, done() { return this; }, fail() { return this; }, always() { return this; } };
    };
    const ctx = { $, urlApi: 'https://example.test/ATFM_API/', inboxPageIndex: 3, inboxPageSize: 100,
        getInboxRequest: null, getInboxLogRequest: null, console: { log() {}, warn() {}, error() {} } };
    vm.createContext(ctx); vm.runInContext(functions.join('\n'), ctx);
    return { ctx, requests };
}
for (const origin of ['', ' vvnbzgzx ', 'VVTS', "X' OR '1'='1"]) {
    const { ctx, requests } = setup(origin, 'STALE-CID-DO-NOT-FILTER');
    const exported = ctx.getSearchRequestData(101, 200);
    eq(exported.P_NBR, '', 'Export never applies hidden CID');
    eq(exported.P_ORIGIN, origin, 'Export preserves bound Origin value');
    eq(exported.P_CONTENT, 'HVN7203', 'Content condition preserved');
    eq(exported.P_START, 101, 'Export pagination preserved');
    ctx.LoadData(); ctx.LoadDataLogFile();
    eq(requests.length, 2, 'Both live and archive paths are tested');
    for (let i = 0; i < requests.length; i++) {
        const request = requests[i], params = JSON.parse(request.data);
        eq(params.P_NBR, '', 'Live/archive never apply hidden CID');
        eq(params.P_ORIGIN, origin, 'Live/archive preserve Origin bind');
        eq(params.P_START, 201, 'List start row preserved');
        eq(params.P_END, 300, 'List end row preserved');
        eq(params.P_FROMDATE, '2026-11-19', 'From date preserved');
        eq(params.P_TODATE, '2026-11-20', 'To date preserved');
        eq(request.method, 'PUT', 'Existing API method preserved');
        eq(request.contentType, 'application/json; charset=utf-8', 'JSON request preserved');
        eq(new URL(request.url).searchParams.get('storeName'), i ? 'GetInboxBySearchLogFile' : 'GetInboxBySearch', 'Existing API procedure preserved');
    }
}
console.log('PASS: ' + checks + ' Inbox Origin/CID/Excel checks; C#/designer and existing query/pagination paths preserved.');
