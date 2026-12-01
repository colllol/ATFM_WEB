'use strict';
// Execute the real page callbacks and scroll event with real jQuery/DOM.
// The callback transport is an in-memory queue: no application API or database is called.
const fs = require('fs'), path = require('path'), http = require('http');
const os = require('os'), cp = require('child_process'), vm = require('vm'), assert = require('assert/strict');
const root = path.resolve(__dirname, '..');
const source = fs.readFileSync(path.join(root, 'prjApplication/Day_Flights/DaylyFlight.aspx'), 'utf8');
function top(name) {
    const a = source.indexOf('        function ' + name + '(');
    const b = source.indexOf('\n        }', a);
    assert.ok(a > 0 && b > a, name);
    return source.slice(a, b + 10);
}
const eventStart = source.indexOf("            var $tableScroll = $('#table-container > .table-responsive');");
const eventEnd = source.indexOf('\n        });', eventStart);
assert.ok(eventStart > 0 && eventEnd > eventStart);
const hasMinimumFill = source.includes('        function requestDaylyRowsUntilMinimum(');
const functions = ['getValueSearchDaylyFlight', 'parseDaylyGridResponse', 'canLoadMoreDaylyRows',
    'DisplayResult', 'btnSearch_Onclick', 'LoadGrdSourceScroll'];
if (hasMinimumFill) functions.push('requestDaylyRowsUntilMinimum');
const code = functions.map(top).join('\n')
    + '\n$(function () {\n' + source.slice(eventStart, eventEnd) + '\n});';
new vm.Script(code);
const mobile = process.argv.includes('--mobile');
const profile = path.join(os.tmpdir(), 'atfm-dayly-scroll-' + Date.now());
let result, finish;
const done = new Promise(resolve => { finish = resolve; });
const html = String.raw`<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>body{font:14px Arial;margin:16px}#table-container>.table-responsive{height:320px;overflow:auto}table{border-collapse:collapse;width:100%}td{border:1px solid #ddd;padding:4px}#out{white-space:pre-wrap}</style></head><body>
<h2>DaylyFlight — kiểm tra dừng tải thêm</h2><div id="topBar1"></div><div id="totql"></div>
<select id="ddlLetter_Type"><option>CNL</option><option>ARR</option></select>
<select id="ddlDateFlight"><option value="2026-11-27">27-11-2026</option></select>
<select id="ddlPageSize"><option>50</option></select><input id="txtFLIGHTNBR" value="HVN10">
<div id="table-container"><div class="table-responsive"><table id="grdSource"><tbody></tbody></table></div></div>
<div id="advResultsBody"></div><div id="advResultsSummary"></div><button id="btnAdvLoadMore"></button><div id="advResultsScroll"></div>
<pre id="out"></pre><script src="/jquery.js"></script><script>
var isAdvancedSearch=false,advancedSearchState=null,advancedRowsLoaded=0,advancedTotalRows=0;
var advancedAppendPending=false,advancedScrollPending=false,isSroll=false,isRefresh=false,isSearch=false,sObj={};
var isScrollRequestPending=false,hasMoreScrollData=true,daylyTotalRows=0,daylyMinimumVisibleRows=30;
var appenLoad=50,phanCachArg='~',ddlPageSize=document.getElementById('ddlPageSize');
var requests=[],errors=[],scriptRan=false;
function GetArgWithPostBack(argument,context){requests.push({payload:JSON.parse(argument.split('~')[0]),context:context});}
function updateDaylyGridHeight(){} function scheduleDaylyStickyFreeze(){} function unPreLoadData(){}
function highlight_row(){} function textColorChange(){} function preLoadData(){}
function cKhungGio1(v){return v;} function cKhungGio2(v){return v;}
addEventListener('error',e=>errors.push(e.message));addEventListener('unhandledrejection',e=>errors.push(String(e.reason)));
</script><script>${code}</script><script>
$(function(){let checks=0;
const ok=(v,m)=>{if(!v)throw Error(m);checks++;};
const tbody=()=>$('#grdSource tbody'),count=()=>tbody().children('tr').length;
const scroller=document.querySelector('#table-container>.table-responsive');
Object.defineProperty(scroller,'scrollHeight',{configurable:true,value:1000});
Object.defineProperty(scroller,'clientHeight',{configurable:true,value:200});
Object.defineProperty(scroller,'scrollTop',{configurable:true,writable:true,value:0});
function scroll(){scroller.scrollTop=800;$(scroller).trigger('scroll');}
function rows(start,end,idStart,flightId){let html='';for(let n=start;n<=end;n++)html+='<tr data-RowNumber="'+n+'" data-id="'+(idStart==null?n:idStart+n-start)+'" id="'+(flightId||n)+'"><td>'+n+'</td><td>HVN'+n+'</td></tr>';return html;}
function reset(){requests=[];tbody().empty();isScrollRequestPending=false;hasMoreScrollData=true;daylyTotalRows=0;isSroll=false;isAdvancedSearch=false;advancedSearchState=null;}
function search(html,total){DisplayResult(html+'&&&&'+total,'btnSearch_Onclick');}
function respond(html){DisplayResult(html,'LoadGrdSourceScroll');}
try{
 reset();search(rows(1,70),70);
 ok(count()===70&&daylyTotalRows===70&&!hasMoreScrollData,'70/70 initial rows stop immediately');
 for(let i=0;i<10;i++)scroll();ok(requests.length===0,'extra scrolling at 70/70 sends no requests');
 hasMoreScrollData=true;scroll();ok(requests.length===0,'total guard also protects against an incorrect hasMore flag');

 reset();search(rows(1,50),70);ok(hasMoreScrollData,'50/70 has another page');
 for(let i=0;i<20;i++)scroll();ok(requests.length===1&&isScrollRequestPending,'rapid scroll has only one pending request');
 ok(requests[0].payload.RowStart===51&&requests[0].payload.RowFinish===100,'next page range is 51..100');
 ok(requests[0].payload.LETTER_TYPE==='CNL'&&requests[0].payload.FLIGHTNBR==='HVN10'
    &&requests[0].payload.FLIGHTDATE==='27-11-2026','same UI filters/date are sent');
 respond(rows(51,70)+'&&&&70');ok(count()===70&&!hasMoreScrollData&&!isScrollRequestPending,'last 20 rows appended and lock released');
 ok(!tbody().text().includes('&&&&'),'metadata never appended to the table');
 for(let i=0;i<10;i++)scroll();ok(requests.length===1,'no new request after reaching 70');

 reset();search(rows(1,70),120);scroll();respond('&&&&0');
 ok(count()===70&&daylyTotalRows===120&&!hasMoreScrollData,'empty server page stops, retains known total');
 for(let i=0;i<10;i++)scroll();ok(requests.length===1&&$('#totql').text().includes('120'),'empty page never repeats range 71..120');

 for(const empty of ['', '   ', '&&&&70', '__API_ERROR__', '<div>not a row</div>&&&&70', '<script>scriptRan=true;<\/script>&&&&70']){
  reset();search(rows(1,50),70);scroll();respond(empty);scroll();
  ok(count()===50&&!hasMoreScrollData&&requests.length===1,'non-row response stops: '+empty);
 }
 ok(!scriptRan,'response scripts do not execute');

 reset();search(rows(1,50),100);scroll();respond(rows(51,70,1)+'&&&&100');scroll();
 ok(count()===50&&!hasMoreScrollData&&requests.length===1,'repeated physical IDs do not append or repeat requests');
 reset();search(rows(1,50),100);scroll();respond(rows(1,20,1001)+'&&&&100');scroll();
 ok(count()===50&&!hasMoreScrollData&&requests.length===1,'non-advancing row numbers stop even with different IDs');
 reset();search(rows(1,50),100);scroll();respond(rows(51,55,46)+rows(56,60,56)+rows(61,65,56)+'&&&&100');
 ok(count()===55&&hasMoreScrollData,'partial overlap and in-page duplicate IDs append only five new rows');
 scroll();ok(requests[1].payload.RowStart===61,'pagination advances from last actual appended row');

 reset();search(rows(1,50,null,777),70);scroll();respond(rows(51,70,null,777)+'&&&&70');
 ok(count()===70,'different physical IDs with the same FLIGHT_ID remain legitimate separate rows');
 reset();search(rows(1,50),70);scroll();respond(rows(51,70));
 ok(count()===70&&!hasMoreScrollData,'legacy rows-only scroll response is supported');
 reset();search('',0);scroll();ok(count()===0&&requests.length===0&&!hasMoreScrollData,'zero search result never loads more');
 search(rows(1,50),70);scroll();ok(requests.length===1&&hasMoreScrollData,'new search re-enables loading after previous end');

 if (${hasMinimumFill}) {
  reset();search(rows(1,10),35);ok(requests.length===1&&isScrollRequestPending,'minimum fill starts one page');
  respond(rows(11,20)+'&&&&35');ok(requests.length===2&&isScrollRequestPending,'minimum fill continues below 30');
  respond(rows(21,30)+'&&&&35');ok(requests.length===2&&!isScrollRequestPending&&hasMoreScrollData,'minimum fill stops at 30, leaves final page available');
  scroll();respond(rows(31,35)+'&&&&35');scroll();ok(count()===35&&requests.length===3&&!hasMoreScrollData,'minimum fill and manual scroll both stop at total');
 }

 reset();search(rows(1,50),100);scroller.scrollTop=0;$(scroller).trigger('scroll');
 ok(requests.length===0,'scrolling away from bottom does not fetch');
 Object.defineProperty(scroller,'scrollHeight',{configurable:true,value:200});scroll();
 ok(requests.length===0,'a non-scrollable container does not fetch');
 Object.defineProperty(scroller,'scrollHeight',{configurable:true,value:1000});
 var parsed=parseDaylyGridResponse('<tr data-RowNumber="1"><td>A&&&&B</td></tr>&&&&1');
 ok(parsed.total===1&&parsed.rows.length===1&&parsed.rows.text()==='A&&&&B','only final delimiter is metadata');
 reset();isAdvancedSearch=true;DisplayResult(rows(1,2)+'&&&&2','btnAdvancedSearch_Onclick');
 ok(advancedRowsLoaded===2&&advancedTotalRows===2&&$('#advResultsBody tr').length===2,'advanced search branch unchanged');
 reset();search(rows(1,70),70);ok(errors.length===0,'no browser runtime errors');
 $('#out').text('PASS: '+checks+' checks. No real API requests.');
 fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors})});
}catch(e){fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors.concat(String(e.stack||e))})});}
});</script></body></html>`;
const server = http.createServer((req, res) => {
    if (req.url === '/jquery.js') {
        res.setHeader('Content-Type', 'application/javascript');
        res.end(fs.readFileSync(path.join(root, 'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));
        return;
    }
    if (req.url === '/results') {
        let body = '';
        req.on('data', data => { body += data; });
        req.on('end', () => { result = JSON.parse(body); res.end('OK'); finish(); });
        return;
    }
    if (req.url !== '/' && req.url !== '/favicon.ico') throw Error('Unexpected request: ' + req.url);
    res.setHeader('Content-Type', 'text/html; charset=utf-8'); res.end(html);
});
(async () => {
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
    const exe = process.env.BROWSER_EXECUTABLE || 'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe';
    const child = cp.spawn(exe, ['--headless=new', '--disable-gpu', '--no-first-run', '--disable-background-networking',
        '--disable-extensions', '--user-data-dir=' + profile, '--window-size=' + (mobile ? '500,900' : '1400,900'),
        '--virtual-time-budget=10000', '--screenshot=' + profile + '.png',
        'http://127.0.0.1:' + server.address().port + '/'], { windowsHide: true, stdio: ['ignore', 'ignore', 'pipe'] });
    let diagnostic = '';
    child.stderr.on('data', data => { diagnostic = (diagnostic + data).slice(-1500); });
    const timer = setTimeout(() => { result = { errors: ['timeout ' + diagnostic] }; finish(); }, 45000);
    child.once('error', error => { result = { errors: [String(error)] }; finish(); });
    child.once('exit', code => { if (!result) { result = { errors: ['browser exited ' + code + ' ' + diagnostic] }; finish(); } });
    try {
        await done; clearTimeout(timer); assert.deepEqual(result.errors, []);
        await new Promise(resolve => { if (child.exitCode !== null) return resolve(); child.once('exit', resolve); setTimeout(resolve, 6000); });
        console.log(JSON.stringify({ mode: mobile ? 'mobile' : 'desktop', ...result }));
    } finally { child.kill(); server.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
