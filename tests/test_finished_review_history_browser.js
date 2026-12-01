'use strict';
// Actual review renderer, history markup/CSS and read-only JS. All API responses are synthetic.
const fs=require('fs'),path=require('path'),http=require('http'),cp=require('child_process'),os=require('os'),assert=require('assert/strict'),vm=require('vm');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/FinishFlights/ListFinishedFlights.aspx'),'utf8');
const block=source.match(/    <!-- BEGIN finished flight history -->[\s\S]*?    <!-- END finished flight history -->/)[0];
const historyCode=block.match(/<script>([\s\S]*?)<\/script>/)[1];
const markup=block.replace(/<script>[\s\S]*?<\/script>/,'');
const styles=Array.from(source.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi),m=>m[1]).join('\n');
const a=source.indexOf('        function Render2Table(data)'),b=source.indexOf('        function RenderTable(data)',a);
const attrs=source.slice(source.indexOf('        function finishedSelectedRowAttributes('),source.indexOf('        function acceptFinishedSelectedRows('));
const renderer=attrs+source.slice(a,b);new vm.Script(historyCode+renderer);
const expectedDeletes=(renderer.match(/^[ \t]*\+ "<i[^\n]*btnDeleteOnclick\(/gm)||[]).length;
assert([1,2].includes(expectedDeletes),'existing page has one or both Delete branches enabled');
const mobile=process.argv.includes('--mobile'),profile=path.join(os.tmpdir(),'atfm-review-history-'+Date.now());
let result,finish;const done=new Promise(resolve=>{finish=resolve;});
const html=String.raw`<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="stylesheet" href="/bootstrap.css"><style>${styles}body{font:13px Arial;margin:16px}#main-table-wrap{overflow:auto;max-width:100%}#tblSource{min-width:1100px!important}.fa-history:before{content:'↶'}.fa-trash-o:before{content:'▣'}</style>
<h3>Finished — lịch sử thay đổi</h3><button id="btnDeleteByChecked">DELETE</button><input type="checkbox" id="chkKhbDelete"><select id="ddlPageSize"><option>100</option></select><div id="exportPopupBackdrop" class="export-popup-backdrop"></div>
<div id="main-table-wrap"><table id="tblSource" data-pageindex="1"><tbody></tbody></table></div>${markup}
<script src="/jquery.js"></script><script>
var urlApi='/fake-read-api/',pageSize=100,ddlPageSize=document.getElementById('ddlPageSize'),requests=[],deletes=[],errors=[];
Date.prototype.format=function(){return '28-11-2026';};$.fn.paging=function(){return this;};function returnEmpty(v){return v==null?'':v;}function btnDeleteOnclick(id){deletes.push(id);}function checkIsUpdate(){}function binAutocomplete(){}
addEventListener('error',e=>errors.push(e.message));addEventListener('unhandledrejection',e=>errors.push(String(e.reason)));
$.ajax=function(o){const d=$.Deferred(),r={options:o,aborted:false,resolve:v=>d.resolve(v),reject:()=>d.reject({},'error')};d.abort=()=>{r.aborted=true;d.reject({},'abort');};requests.push(r);return d;};
${historyCode}
${renderer}
function record(id,callsign){return {FLIGHT_ID:id,FLIGHT_PK:999,RNUM:1,OPER_ID:'HVN',FLIGHTNBR:callsign||'HVN7203',REGISTRATION:'VN123',REAL_CRAFT_TYPE:'A321',CRAFT_TYPE:'A321',CRAFT_ID:1,PURPOSE:'PAX',PERMTYPE:'LD',FROM_AIRP:'VVNB',TO_AIRP:'VVTS',FLIGHTDATE:'2026-11-28T00:00:00',ATD:'280800',ATA:'281000',VIA:'Q1',FPL_VIA:'Q1',REMARK:'KEEP',LASTUSER:'USER',ETD:'280755',ETA:'281005'};}
function draw(rows){$('#tblSource tbody').html(Render2Table({ListValue:rows||[record(501),record(502)]}));}
function history(id,text){return {FLIGHT_ID:id,OLD_FLIGHT_ID:id,ACTION_TYPE:'UPDATE',CALLSIGN:'HVN7203',FLIGHTDATE:'28-11-2026',ACTION_USER:'USER',ACTION_DATE:'28-11-2026 08:10:00',CHANGE_DETAIL:text||'ETD: [0800] -> [0900]\nATA: [(empty)] -> [1000]'};}
</script><script>
(async()=>{let checks=0;const ok=(v,m)=>{if(!v)throw Error(m);checks++;};const buttons=()=>Array.from(document.querySelectorAll('.finished-flight-history-button'));
try{
draw();ok(buttons().length===2,'history icon on normal and duplicate-highlight branches');
ok(document.querySelectorAll('#tblSource .fa-trash-o').length===${expectedDeletes}&&Array.from(document.querySelectorAll('#tblSource .fa-trash-o')).every(b=>getComputedStyle(b).display==='none'),'all persisted-row Delete icons hidden');
ok(buttons().every(b=>getComputedStyle(b).display!=='none'),'History icons remain visible');
$('#btnDeleteByChecked').show();ok(getComputedStyle(document.getElementById('btnDeleteByChecked')).display==='none','bulk Delete cannot reappear after a normal show call');
const temp=document.createElement('a');temp.title='Delete';temp.innerHTML='<i id="btnDelete_99" class="fa-trash-o"></i>';buttons()[0].parentNode.appendChild(temp);ok(getComputedStyle(temp).display==='none'&&getComputedStyle(temp.firstChild).display==='none','F7 temporary-row Delete hidden too');temp.remove();
ok(buttons().every(b=>b.type==='button'&&b.getAttribute('aria-label').includes('lịch sử')),'accessible non-submit buttons');
ok(deletes.length===0&&requests.length===0,'hidden Delete sends no request');
const opener=buttons()[0],input=document.querySelector('[id^=txtREMARK]');input.value='UNSAVED';$('#tblSource tbody tr').first().attr('data-isUpdate','true');opener.click();
ok($('#finishedFlightHistoryBackdrop').hasClass('is-open')&&$('#finishedFlightHistoryBackdrop').attr('aria-hidden')==='false','history opens');
ok(document.activeElement.id==='finishedFlightHistoryClose','focus moves to close button');
const request=requests.at(-1),p=JSON.parse(request.options.data);
ok(request.options.method==='PUT'&&request.options.url==='/fake-read-api/api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ListHistoryFinishedFlight'&&p.P_FLIGHT_ID==='501'&&Object.keys(p).length===1,'only read API and clicked FLIGHT_ID sent');
const detail='ROUTE: [A] -> [B]\n<img src=x onerror=alert(1)>\n'+'Nội dung '.repeat(700);
request.resolve({Code:'00',ListValue:[history('501',detail)]});
ok($('#finishedFlightHistoryBody tr').length===1&&$('#finishedFlightHistoryBody').text().includes(detail),'full Unicode content and line breaks retained');
ok(!document.querySelector('#finishedFlightHistoryBody img'),'history HTML is inert text');
ok($('#finishedFlightHistoryMessage').text().includes('1 lần'),'count displayed');
const popup=document.querySelector('.finished-flight-history-popup').getBoundingClientRect();ok(popup.left>=0&&popup.right<=innerWidth+1,'popup fits viewport');
ok(getComputedStyle(document.querySelector('.finished-flight-history-detail')).whiteSpace==='pre-wrap','changes keep line breaks');
if(innerWidth<850){const body=document.querySelector('.finished-flight-history-popup .export-popup-body');ok(body.scrollWidth>body.clientWidth&&getComputedStyle(body).overflowX==='auto','wide history table scrolls inside popup');}
document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true}));ok(!$('#finishedFlightHistoryBackdrop').hasClass('is-open')&&document.activeElement===opener,'Escape closes and restores clicked-button focus');
ok(input.value==='UNSAVED'&&$('#tblSource tbody tr').first().attr('data-isUpdate')==='true','viewing history preserves unsaved changes and flags');
buttons()[0].click();const old=requests.at(-1);buttons()[1].click();ok(old.aborted,'opening another row aborts previous history request');requests.at(-1).resolve({Code:'00',ListValue:JSON.stringify([history('502','SECOND')])});old.resolve({Code:'00',ListValue:[history('501','STALE')]});ok($('#finishedFlightHistoryBody').text().includes('SECOND')&&!$('#finishedFlightHistoryBody').text().includes('STALE'),'late result cannot overwrite other row');
document.querySelector('.finished-flight-history-popup .export-popup-header').click();ok($('#finishedFlightHistoryBackdrop').hasClass('is-open'),'click inside does not close');document.getElementById('finishedFlightHistoryBackdrop').click();ok(!$('#finishedFlightHistoryBackdrop').hasClass('is-open'),'backdrop closes popup');
buttons()[0].click();const closing=requests.at(-1);document.getElementById('finishedFlightHistoryClose').click();closing.resolve({Code:'00',ListValue:[history('501','CLOSED')]});ok(closing.aborted&&!$('#finishedFlightHistoryBody').text().includes('CLOSED'),'close cancels request and ignores later response');
for(const response of [{Code:'-99',Message:'Missing store'},{Code:'00',ListValue:{}},{Code:'00',ListValue:[history('999','WRONG')]}]){buttons()[0].click();requests.at(-1).resolve(response);ok($('#finishedFlightHistoryMessage').hasClass('text-danger')&&$('#finishedFlightHistoryBody tr').length===0,'error or wrong flight never shown as valid history');}
buttons()[0].click();requests.at(-1).reject();ok($('#finishedFlightHistoryMessage').hasClass('text-danger'),'network error displayed');
buttons()[0].click();requests.at(-1).resolve({Code:'00',ListValue:[]});ok($('#finishedFlightHistoryMessage').text().includes('Chưa có lịch sử'),'empty history explained');closeFinishedFlightHistory();
draw([record(501,'FIRST'),record(501,'SECOND')]);buttons()[1].click();ok($('#finishedFlightHistoryTitle').text().includes('SECOND')&&JSON.parse(requests.at(-1).options.data).P_FLIGHT_ID==='501','duplicate DOM IDs use actual clicked row for title, history keyed by FLIGHT_ID');
requests.at(-1).resolve({Code:'00',ListValue:[history('501')]});closeFinishedFlightHistory();ok($('#exportPopupBackdrop').attr('class')==='export-popup-backdrop','history close does not alter export popup');
buttons()[0].click();buttons()[0].remove();closeFinishedFlightHistory();ok(!$('#finishedFlightHistoryBackdrop').hasClass('is-open'),'closing safely handles removed opener');
ok(requests.every(r=>r.options.url.includes('storeName=ListHistoryFinishedFlight'))&&deletes.length===0,'viewing history sends no mutation requests');ok(document.documentElement.scrollWidth<=innerWidth+2,'page itself does not overflow');ok(errors.length===0,'no runtime errors');
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors.concat(String(e.stack||e))})});}})();</script>`;
const server=http.createServer((req,res)=>{if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript');res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));return;}if(req.url==='/bootstrap.css'){res.setHeader('Content-Type','text/css');res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/css/bootstrap.min.css')));return;}if(req.url==='/results'){let b='';req.on('data',c=>{b+=c;});req.on('end',()=>{result=JSON.parse(b);res.end('OK');finish();});return;}if(req.url.startsWith('/fake-read-api/'))throw Error('Unexpected real API request');res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const child=cp.spawn(process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'480,1000':'1450,1000'),'--virtual-time-budget=12000','--screenshot='+profile+'.png','http://127.0.0.1:'+server.address().port+'/'],{windowsHide:true,stdio:['ignore','ignore','pipe']});let diagnostic='';child.stderr.on('data',d=>{diagnostic=(diagnostic+d).slice(-1000);});const timer=setTimeout(()=>{result={errors:['timeout '+diagnostic]};finish();},45000);child.once('error',e=>{result={errors:[String(e)]};finish();});child.once('exit',c=>{if(!result){result={errors:['browser exited '+c+' '+diagnostic]};finish();}});try{await done;clearTimeout(timer);assert.deepEqual(result.errors,[]);await new Promise(r=>{if(child.exitCode!==null)return r();child.once('exit',r);setTimeout(r,6000);});console.log(JSON.stringify({mode:mobile?'mobile':'desktop',...result}));}finally{child.kill();server.close();}})().catch(e=>{console.error(e);process.exitCode=1;});
