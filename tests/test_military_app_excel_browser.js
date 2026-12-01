'use strict';
// Actual ASPX styles, toolbar, 21-column renderer and Excel code; synthetic API only.
const fs = require('fs'), path = require('path'), os = require('os'), http = require('http');
const cp = require('child_process'), assert = require('assert/strict'), vm = require('vm');
const root = path.resolve(__dirname, '..'), mobile = process.argv.includes('--mobile'), compact = process.argv.includes('--compact');
const source = fs.readFileSync(path.join(root, 'prjApplication/FinishFlights/ListFinishedFlightsMilitaryApp.aspx'), 'utf8');
assert.equal(require('crypto').createHash('sha256').update([...source.replace(/\r\n/g, '\n')
    .matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)].map(m => m[1]).join('\n')).digest('hex'),
    '6e12617816661c19af433b440f8778f0a0450b9e4e9b21e9c613083870ef3e4f', 'API/search/save/Excel JavaScript unchanged by layout change');
let syntaxChecks = 0;
for (const m of source.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)) {
    new vm.Script(m[1].replace(/<%=.*?%>/g, 'fixture')); syntaxChecks++;
}
function section(start, end) { const a = source.indexOf(start); assert(a >= 0, start); const b = source.indexOf(end, a); assert(b > a, end); return source.slice(a, b); }
const renderer = section('        function Render2Table(data)', '        function RenderTable(data)');
const search = section('        function GetObjectSearch(preservePaging)', '        function btnAccepted_OnClick()');
const dates = section('        function parseMilitarySlashDate(value)', '        function militaryAddDays(value, days)');
const excel = section('    <!-- BEGIN military app Excel:', '    <!-- END military app Excel -->').match(/<script>([\s\S]*?)<\/script>/)[1];
assert(!/ExcuteReturn|FinishedFlights\/|MAKE_FINISHED|\.zip|generate_excel\(/i.test(excel), 'new export is read-only military API, no legacy export');
const toolbar = section('    <div id="abcxyz"', '        <!--') + '</div>';
const grid = section('    <div id="exportid"', '    <div id="popMilitaryEdit"').replace(' runat="server"', '');
const css = Array.from(source.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi), m => m[1]).join('\n');
const profile = path.join(os.tmpdir(), 'atfm-military-excel-' + Date.now());
let result, finish; const done = new Promise(resolve => { finish = resolve; });
const html = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="stylesheet" href="/bootstrap.css"><style>${css}body{font:13px Arial;margin:16px}*{box-sizing:border-box}.wid_75px{width:75px}.wid_60px{width:60px}.wid_80px{width:80px}.wid_85px{width:85px}.wid_70px{width:70px}</style></head><body>
<h3>Daily Statistic — Military Accepted</h3><form onsubmit="event.preventDefault();window.submitted=true">${toolbar}${grid}</form><input type="checkbox" id="chkKhbDelete"><input id="outsideGridText" type="text" style="border:2px solid red;display:none">
<script src="/jquery.js"></script><script>
var urlApi='/fixture/', pageSize=100, isSearch=true, ddlPageSize=document.getElementById('ddlPageSize'), ddlTime_ID=document.getElementById('ddlTime');
var requests=[], alerts=[], downloads=[], blobs=[], revoked=[], errors=[];
addEventListener('error',e=>errors.push(e.message));addEventListener('unhandledrejection',e=>errors.push(String(e.reason)));
window.alert=s=>alerts.push(s);URL.createObjectURL=b=>{blobs.push(b);return 'blob:fixture';};URL.revokeObjectURL=u=>revoked.push(u);
HTMLAnchorElement.prototype.click=function(){downloads.push(this.download);};
$.fn.paging=function(){return this;};Date.prototype.format=function(){return '30-11-2026';};
function returnEmpty(v){return v==null?'':v;}function btnDeleteOnclick(){}function editMilitaryAppFlight(){}function checkIsUpdate(){}
$.ajax=function(o){const d=$.Deferred();requests.push({o,resolve:v=>d.resolve(v),reject:(x,s)=>d.reject(x,s)});return d;};
${renderer}\n${search}\n${dates}\n${excel}
</script><script>
(async()=>{let checks=0;const ok=(v,s)=>{if(!v)throw Error(s);checks++;};const el=id=>document.getElementById(id);
const message=()=>el('militaryExcelStatus').textContent, button=el('btnExportMilitaryExcel');
function record(id){return {FLIGHT_ID:id,RNUM:id,SUMRECORD:3,OPER:'MIL',FLIGHTDATE:'2026-11-30T00:00:00',CALLSIGN:'MIL00'+id,FROM_AIRP:'VVNB',TO_AIRP:'VVTS',VIA:'A1',ETD:'000015',REGIS:'VN001',RCRAFT:'A321',FCRAFT:'A321',PURPOSE:'MIL',P_TYPE:'LD',ATD:'300005',ATA:'300105',FPLVIA:'A1',REMARK:'Thông tin',ETA:'000115',USERCREATE:'USER'};}
function draw(){el('tblSource').setAttribute('data-pageindex','3');el('tblSource').setAttribute('data-total','201');$('#tblSource tbody').html(Render2Table({ListValue:[record(1)]}));}
function click(){button.click();return requests[requests.length-1];}
function value(id,v){el(id).value=v;}
try{
 draw();value('txtFromDatePicker','29/11/2026');value('txtToDatePicker','30/11/2026');
 value('txtOper',' MIL ');value('txtCALLSIGN',' MIL00 ');value('txtRegis',' VN001 ');value('txtPurpose',' MIL ');value('txtATD','300005');value('txtATA','300105');value('txtREMARK','Thông tin');value('ddlTime','3');value('txtFromTime','0000');value('txtToTime','2359');
 const labels=el('tblSource').tHead.rows[1].cells,row=el('tblSource').tBodies[0].rows[0];
 ok(labels.length===21&&row.cells.length===21,'unchanged 21-column indices');
 const textControls=Array.from(el('tblSource').querySelectorAll('tbody input[type=text],tbody textarea'));
 textControls.forEach(input=>{input.style.border='1px solid red';input.style.boxShadow='0 0 3px red';});
 ok(textControls.every(input=>getComputedStyle(input).borderTopWidth==='0px'&&getComputedStyle(input).borderRightWidth==='0px'&&getComputedStyle(input).boxShadow==='none'),'body text fields and textarea remain borderless, including inline validation');
 const focused=row.querySelector('input[type=text]');focused.focus();
 ok(getComputedStyle(focused).borderTopWidth==='0px'&&getComputedStyle(focused).boxShadow==='none','focus does not restore input border/shadow');focused.blur();
 ok(getComputedStyle(el('outsideGridText')).borderTopWidth==='2px','outside/popup text border unaffected');
 ok(parseFloat(getComputedStyle(row.cells[0]).borderTopWidth)>0,'table cell grid lines preserved');
 for(const [n,name,width] of [[10,'REGIS',72],[13,'PURPOSE',64],[15,'ATD',64],[16,'ATA',64]]){
  ok(labels[n-1].textContent===name&&getComputedStyle(labels[n-1]).display!=='none'&&getComputedStyle(row.cells[n-1]).display!=='none','visible '+name);
  ok(labels[n-1].getBoundingClientRect().width>=width&&row.cells[n-1].querySelector('input').value!=='','readable '+name);
 }
 const widths=[[6,80],[7,80],[8,56],[9,64],[10,72],[13,64],[15,64],[16,64]];
 ok(getComputedStyle(el('tblSource')).tableLayout==='fixed'&&widths.every(([n,width])=>Math.abs(labels[n-1].getBoundingClientRect().width-width)<1),'all requested columns keep exact compact widths');
 ok([2,3,4,5,6,7,8,9,12,14,15,17,19].every(i=>{const range=document.createRange();range.selectNodeContents(labels[i]);return range.getBoundingClientRect().width<=labels[i].clientWidth;}),'column labels including PURPOSE are not clipped');
 ok(labels[17].getBoundingClientRect().width>=180&&labels[17].getBoundingClientRect().width>labels[5].getBoundingClientRect().width*2,'Remark receives remaining width, wider than FROM/TO');
 const headerInputs=Array.from(el('tblSource').tHead.querySelectorAll('input[type=text]')).filter(x=>x.getBoundingClientRect().width>0);
 ok(headerInputs.every(x=>getComputedStyle(x).borderTopWidth==='1px'&&getComputedStyle(x).borderRightWidth==='1px'),'search textboxes have visible borders');
 ok(headerInputs.every(x=>{const r=x.getBoundingClientRect(),c=x.closest('th').getBoundingClientRect();return r.left>=c.left&&r.right<=c.right;}),'search textboxes fit inside narrow columns');
 el('txtATD').focus();ok(getComputedStyle(el('txtATD')).borderTopColor==='rgb(51, 122, 183)'&&getComputedStyle(el('txtATD')).borderTopWidth==='1px','focused search border remains visible');el('txtATD').blur();
 ok([8,14,15].every(i=>{const input=row.cells[i].querySelector('input');return input.clientWidth>=55;}),'six-digit time controls have enough text space');
 if(!${mobile})ok(el('exportid').scrollWidth<=el('exportid').clientWidth+1,'all visible columns fit desktop table');
 for(const n of [11,12,14,17,19])ok(getComputedStyle(labels[n-1]).display==='none','internal column still hidden '+n);
 ok(row.querySelector('[onclick*=editMilitaryAppFlight]')&&row.querySelector('[onclick*=btnDeleteOnclick]'),'existing row actions preserved');
 ok(getComputedStyle(button).display!=='none'&&button.type==='button','visible Excel button, no postback');
 const total=el('totalsfinished'),send=el('btnSendMess');
 ok(document.querySelectorAll('#totalsfinished').length===1&&send.nextElementSibling===total,'one total counter immediately after Send Mess');
 ok(getComputedStyle(total).display!=='none'&&total.getBoundingClientRect().width>0&&total.getAttribute('aria-live')==='polite','total visible and accessible');
 $('#totalsfinished').html('Tổng số : <b>201</b>');
 ok(total.textContent.includes('201')&&el('tblSource').tBodies[0].rows.length===1,'existing API total target shows whole result count, not page length');
 const oldHtml=el('tblSource').tBodies[0].innerHTML,oldPage=el('tblSource').getAttribute('data-pageindex');
 let req=click();click();ok(requests.length===1&&button.disabled&&button.getAttribute('aria-busy')==='true','repeat click locked');
 const p=JSON.parse(req.o.data);
 ok(req.o.method==='PUT'&&req.o.url===urlApi+'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=GET_FINISHED_FLIGHTS_MINITARY','existing military read endpoint');
 ok(req.o.contentType==='application/json; charset=utf-8'&&req.o.dataType==='json','JSON request');
 ok(p.P_ISACCEPTED===1&&p.P_PAGEINDEX===0&&p.P_PAGESIZE===20000,'accepted, first server page, all filtered rows');
 ok(p.P_STARTDATE==='29-11-2026'&&p.P_FINISHDATE==='30-11-2026'&&p.P_CAT_HA===3&&p.P_KHUNGGIO1==='0000'&&p.P_KHUNGGIO2==='2359','date/time filters preserved');
 ok(p.P_CALLSIGN==='MIL00'&&p.P_OPER==='MIL'&&p.P_REGIS==='VN001'&&p.P_PURPOSE==='MIL'&&p.P_ATD==='300005'&&p.P_ATA==='300105'&&p.P_REMARK==='Thông tin','field filters preserved');
 ok(isSearch===true&&el('tblSource').getAttribute('data-pageindex')===oldPage&&el('ddlPageSize').value==='100','export does not change paging/search flag');
 const records=[record(1),record(1),record(3)]; // FLIGHT_ID may repeat for different records: never deduplicate it.
 records[0].REMARK='=HYPERLINK("bad")\\n<script>bad<\\/script>';records[1].TO_AIRP='<img src=x onerror="window.xss=true">\\nVVTS';
 records[1].REGIS='VN002';records[1].PURPOSE='PAX';records[1].ATD=null;records[1].ATA=null;records[2].USERCREATE='@formula';
 value('txtCALLSIGN','CHANGED AFTER CLICK');req.resolve({Code:'00',ListValue:records});
 ok(!button.disabled&&downloads.length===1&&/\\.xls$/.test(downloads[0])&&!/zip/.test(downloads[0]),'one Excel download, lock released');
 const file=await blobs[0].text(),doc=new DOMParser().parseFromString(file,'text/html'),rows=doc.querySelectorAll('tbody tr');
 ok(rows.length===3&&doc.querySelectorAll('thead th').length===14,'all results, including duplicate FLIGHT_ID, 14 visible business columns');
 ok(Array.from(doc.querySelectorAll('thead th')).map(x=>x.textContent).join(',')==='No,OPER,FLIGHTDATE,CALLSIGN,FROM,TO,VIA,ETD,REGIS,PURPOSE,ATD,ATA,REMARK,LASTUSER','Excel headers match list');
 ok(rows[0].cells[7].textContent==='000015'&&rows[0].cells[10].textContent==='300005'&&rows[0].cells[11].textContent==='300105','six-digit times and leading zeros preserved');
 ok(rows[0].cells[8].textContent==='VN001'&&rows[0].cells[9].textContent==='MIL'&&rows[0].cells[2].textContent==='30-11-2026','correct REGIS/PURPOSE/FLIGHTDATE mapping');
 ok(rows[1].cells[10].textContent===''&&rows[1].cells[11].textContent==='','nullable actual times blank');
 ok(!doc.querySelector('script,img,input,textarea')&&rows[0].cells[12].textContent.startsWith("'=HYPERLINK")&&rows[2].cells[13].textContent==="'@formula",'escaped content and formula guards');
 ok(!/[\\r\\n\\t]/.test(rows[0].cells[12].textContent)&&rows[1].cells[5].textContent.includes('VVTS'),'one physical Excel row per flight');
 ok(rows[0].cells[7].getAttribute('style').includes('mso-number-format')&&blobs[0].type==='application/vnd.ms-excel;charset=utf-8','Excel text cells and MIME');
 ok(el('tblSource').tBodies[0].innerHTML===oldHtml&&el('tblSource').getAttribute('data-total')==='201'&&isSearch,'export does not mutate grid/totals/dirty flags');
 const count=requests.length;row.querySelector('[id^=txtATD]').value='UNSAVED';click();ok(requests.length===count&&message().includes('chưa lưu'),'focused unsaved edit blocked');draw();
 el('tblSource').tBodies[0].rows[0].setAttribute('data-isUpdate','true');click();ok(requests.length===count,'dirty flag blocked');draw();
 el('tblSource').tBodies[0].rows[0].setAttribute('isinsertflight','true');click();ok(requests.length===count,'F7 unsaved insert blocked');draw();
 value('txtFromDatePicker','31/11/2026');click();ok(requests.length===count&&alerts.length===1,'invalid date blocked');value('txtFromDatePicker','01/12/2026');click();ok(requests.length===count&&alerts.length===2,'reversed date range blocked');value('txtFromDatePicker','29/11/2026');
 for(const bad of [{Code:'-99',Message:'fixture error'},{ListValue:[]},{Code:'00',ListValue:{}},{Code:'00',ListValue:'not JSON'},{Code:'00',ListValue:[{...record(1),SUMRECORD:null}]},{Code:'00',ListValue:[{...record(1),SUMRECORD:20001}]},{Code:'00',ListValue:[record(1)]},{Code:'00',ListValue:[record(1),record(2),{...record(3),SUMRECORD:4}]}]){
  req=click();req.resolve(bad);ok(downloads.length===1&&!button.disabled&&el('militaryExcelStatus').classList.contains('text-danger'),'bad API never produces partial file');
 }
 for(const list of [[],null]){req=click();req.resolve({Code:'00',ListValue:list});ok(downloads.length===1&&!button.disabled&&message().includes('Không có dữ liệu'),'empty results, no file');}
 req=click();req.reject({status:500},'error');ok(message().includes('HTTP 500')&&!button.disabled,'network error releases lock');
 req=click();req.reject({status:0},'timeout');ok(message().includes('quá thời gian')&&!button.disabled,'timeout releases lock');
 req=click();req.resolve({Code:0,ListValue:JSON.stringify(records)});ok(downloads.length===2&&!button.disabled,'numeric success, JSON string rows and retry');
 req=click();req.resolve({Code:'00',ListValue:records.map(r=>({...r,FLIGHTDATE:'bad date'}))});ok(downloads.length===2&&message().includes('FLIGHTDATE'),'invalid date data no file');
 $('#tblSource').attr('data-pageindex','bad');isSearch=true;GetObjectSearch(true);ok($('#tblSource').attr('data-pageindex')==='bad'&&isSearch,'preserve mode does not fix grid attributes');
 const normal=GetObjectSearch();ok(normal.P_PAGEINDEX===0&&$('#tblSource').attr('data-pageindex')==='1'&&!isSearch,'normal list search behavior unchanged');
 ok(!window.xss&&!window.submitted&&errors.length===0,'no script execution or postback');
 ok(document.documentElement.scrollWidth<=innerWidth+2,'page fits viewport, horizontal scroll inside grid');
 if(innerWidth<700)ok(el('exportid').scrollWidth>el('exportid').clientWidth&&getComputedStyle(el('exportid')).overflowX==='auto','mobile table scrolls inside wrapper');
 await new Promise(r=>setTimeout(r,1100));ok(revoked.length===downloads.length,'object URLs revoked');
 await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors,requests:requests.length,downloads,screenshot:'${profile.replace(/\\/g, '\\\\')}.png'})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors.concat(e.stack)})});}})();
</script></body></html>`;
for (const m of html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)) new vm.Script(m[1]);
const server = http.createServer((req, res) => {
    if (req.url === '/jquery.js') { res.setHeader('Content-Type', 'application/javascript'); res.end(fs.readFileSync(path.join(root, 'prjApplication/Style/assets/js/jquery-2.1.4.min.js'))); return; }
    if (req.url === '/bootstrap.css') { res.setHeader('Content-Type', 'text/css'); res.end(fs.readFileSync(path.join(root, 'prjApplication/Style/assets/css/bootstrap.min.css'))); return; }
    if (req.url === '/results') { let body = ''; req.on('data', c => { body += c; }); req.on('end', () => { result = JSON.parse(body); res.end('OK'); finish(); }); return; }
    if (req.url.startsWith('/fixture/')) { result = { errors: ['Unmocked API request: ' + req.url] }; res.statusCode = 500; res.end('{}'); finish(); return; }
    res.setHeader('Content-Type', 'text/html; charset=utf-8'); res.end(html);
});
(async () => {
    await new Promise(r => server.listen(0, '127.0.0.1', r));
    const child = cp.spawn(process.env.BROWSER_EXECUTABLE || 'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',
        ['--headless=new', '--disable-gpu', '--no-first-run', '--disable-background-networking', '--disable-extensions', '--user-data-dir=' + profile,
            '--window-size=' + (mobile ? '500,1000' : compact ? '1280,1000' : '1450,1000'), '--virtual-time-budget=12000', '--screenshot=' + profile + '.png', 'http://127.0.0.1:' + server.address().port + '/'],
        { windowsHide: true, stdio: ['ignore', 'ignore', 'pipe'] });
    let diagnostic = ''; child.stderr.on('data', d => { diagnostic = (diagnostic + d).slice(-1500); });
    const timer = setTimeout(() => { result = { errors: ['timeout ' + diagnostic] }; finish(); }, 45000);
    child.once('error', e => { result = { errors: [String(e)] }; finish(); });
    child.once('exit', c => { if (!result) { result = { errors: ['browser exited ' + c + ' ' + diagnostic] }; finish(); } });
    try {
        await done; clearTimeout(timer); assert.deepEqual(result.errors, []);
        await new Promise(r => { if (child.exitCode !== null) return r(); child.once('exit', r); setTimeout(r, 5000); });
        console.log(JSON.stringify({ mode: mobile ? 'mobile' : compact ? 'compact desktop' : 'desktop', syntaxChecks, ...result }));
    } finally { child.kill(); server.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
