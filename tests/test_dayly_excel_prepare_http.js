'use strict';
// Actual Export handler/date/result helpers with real jQuery/XHR to a localhost fixture.
const fs=require('fs'),path=require('path'),http=require('http'),cp=require('child_process'),os=require('os'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/Day_Flights/DaylyFlight.aspx'),'utf8');
function part(a,b){const i=source.indexOf(a);assert(i>=0,a);return source.slice(i,source.indexOf(b,i));}
const code=(part('        var daylyExcelExportPreparing =','        function btnExportSumOF_Onclick()')+part('        function getFinishedExportResultCode(response)','        function LoadDataGrid_Finished()')).replace(/<%=[\s\S]*?%>/g,'QA_USER');
let result,finish,fail;const done=new Promise((r,j)=>{finish=r;fail=j;}),requests=[];
const html=String.raw`<!doctype html><meta charset="utf-8"><body><button id="export" onclick="btnExport_Onclick()">Export Excel</button><select id="ddlDateFlight">${['26','27','28','29','30'].map(d=>'<option>'+d+'/11/2026</option>').join('')}</select><script src="/jquery.js"></script><script>
var urlApi='/fixture/',phanCachArg='|#|',calls=[],alerts=[],shows=0,hides=0,accept=true,filter={FLIGHTNBR:'HVN7203',LETTER_TYPE:'CNL',STT:'2',RowStart:1,RowFinish:100};
window.alert=s=>alerts.push(s);window.confirm=()=>accept;
function getValueSearchDaylyFlight(){return $.extend({},filter,{FLIGHTDATE:$('#ddlDateFlight option:selected').text()});}
function showFinishedExportLoading(){shows++;}function hideFinishedExportLoading(){hides++;}
function GetArgWithPostBack(argument,context){calls.push({argument,context});}
${code}
(async()=>{let checks=0;function ok(v,m){if(!v)throw Error(m);checks++;}async function until(fn){for(let i=0;i<300;i++){if(fn())return;await new Promise(r=>setTimeout(r,10));}throw Error('wait timed out');}
function click(){document.getElementById('export').click();}
try{click();click();ok(daylyExcelExportPreparing&&shows===1&&calls.length===0,'one preparation, export not started early');
filter.FLIGHTNBR='CHANGED';$('#ddlDateFlight').prop('selectedIndex',1);await until(()=>!daylyExcelExportPreparing);
ok(calls.length===1&&hides===1,'success returns to existing Excel flow once');
var exported=JSON.parse(calls[0].argument.split('|#|')[0]);ok(exported.FLIGHTDATE==='26/11/2026'&&exported.FLIGHTNBR==='HVN7203'&&exported.LETTER_TYPE==='CNL'&&exported.STT==='2','captured date and current user filters retained');
ok(calls[0].context==='btnExport_Onclick','original server callback context retained');
click();await until(()=>!daylyExcelExportPreparing);ok(calls.length===1&&alerts.some(s=>s.includes('-1')),'procedure -1 blocks Excel');
$('#ddlDateFlight').prop('selectedIndex',2);click();await until(()=>!daylyExcelExportPreparing);ok(calls.length===1&&alerts.some(s=>s.includes('Kiểm tra trạng thái')),'HTTP failure blocks Excel and warns about unknown write result');
$('#ddlDateFlight').prop('selectedIndex',3);click();await until(()=>!daylyExcelExportPreparing);ok(calls.length===1,'API failure code blocks Excel even with value 1');
accept=false;click();ok(!daylyExcelExportPreparing&&shows===4,'cancel confirmation sends nothing');accept=true;
$('#ddlDateFlight').prop('selectedIndex',4);click();await until(()=>!daylyExcelExportPreparing);ok(calls.length===2&&shows===5&&hides===5,'later confirmed export works, all overlays released');
await fetch('/results',{method:'POST',body:JSON.stringify({checks})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,error:String(e.stack||e)})});}})();</script></body>`;
const server=http.createServer((req,res)=>{
 if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript');return res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));}
 if(req.url.startsWith('/fixture/')){let body='';req.on('data',c=>body+=c);req.on('end',()=>{try{assert.equal(req.method,'PUT');assert.equal(req.url,'/fixture/api/ApiExtension/ExcuteReturnInt?packageName=MAKE_FINISHED&storeName=make_finished_flights_news4day');assert(req.headers['content-type'].startsWith('application/json'));
 const p=JSON.parse(body);assert.deepEqual(Object.keys(p).sort(),['P_DATE','P_STRING']);assert.equal(p.P_STRING,'QA_USER');requests.push(p.P_DATE);
 setTimeout(()=>{res.setHeader('Content-Type','application/json');if(p.P_DATE==='28-11-2026'){res.statusCode=500;res.end(JSON.stringify({Message:'fixture HTTP failure'}));}else res.end(JSON.stringify({Code:p.P_DATE==='29-11-2026'?'-99':'00',ListValue:p.P_DATE==='27-11-2026'?'-1':'1'}));},40);
 }catch(e){res.statusCode=500;res.end('FAIL');fail(e);}});return;}
 if(req.url==='/results'){let b='';req.on('data',c=>b+=c);req.on('end',()=>{result=JSON.parse(b);res.end('OK');finish();});return;}
 res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const child=cp.spawn(process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+path.join(os.tmpdir(),'dayly-excel-prepare-'+Date.now()),'--window-size='+(process.argv.includes('--mobile')?'500,1200':'1400,1200'),'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:'ignore'});let timer;child.once('error',fail);
try{await Promise.race([done,new Promise((_,j)=>timer=setTimeout(()=>j(Error('browser timeout')),35000))]);assert(!result.error,result.error);assert.deepEqual(requests,['26-11-2026','27-11-2026','28-11-2026','29-11-2026','30-11-2026']);console.log('PASS:',result.checks,'real browser Excel prepare checks, 5 local PUTs, no live API/Oracle DML.');}finally{clearTimeout(timer);child.kill();server.close();}})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
