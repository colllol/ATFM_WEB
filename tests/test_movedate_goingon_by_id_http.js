'use strict';
// Actual popup/control code + real jQuery/XHR; only a localhost API fixture, no Oracle DML.
const fs=require('fs'),path=require('path'),http=require('http'),os=require('os'),cp=require('child_process'),assert=require('assert/strict'),vm=require('vm');
const root=path.resolve(__dirname,'..'),page=fs.readFileSync(path.join(root,'prjApplication/Day_Flights/DaylyFlight.aspx'),'utf8');
function part(a,b){const i=page.indexOf(a);assert(i>=0);return page.slice(i,page.indexOf(b,i));}
const code=(part('        var daylyMoveFlightBusy =','        function btnUpdate()')+part('        function btnClearInput()','    </script>')+part('        function viewPopupInfoExtensionInsert(ele)','        function btnUpdateStatusLetter(id)')).replace(/<%=[\s\S]*?%>/g,'QA_USER');
const button=page.match(/<button id="btnMoveFinishFlight"[\s\S]*?<\/button>/)[0];
const mobile=process.argv.includes('--mobile');let result,finish,fail;const done=new Promise((r,j)=>{finish=r;fail=j;}),writes=[],reads=[];
const fields=[...new Set([...code.matchAll(/#(txt_[A-Za-z0-9_]+)/g)].map(m=>m[1]))];
const html=String.raw`<!doctype html><meta charset="utf-8"><title>Move Date by row ID fixture</title>
<div id="popFlightInfoInsert"><span id="idBnr"></span>${button}<button type="button" id="btnFinishFlight" onclick="fnFinishFlight()">Finished</button><button id="btnUpdateInfoChange"></button><button id="btnSaveInfoChange"></button>
<select id="ddlSelectPop"><option value="--">--</option><option value="FPL">FPL</option><option value="CNL">CNL</option></select><select id="ddlDateFlight"><option>26/11/2026</option></select>
${fields.map(id=>'<input id="'+id+'">').join('')}</div><table id="rows"><tbody>${['901','902','903'].map(id=>'<tr data-id="'+id+'" data-flight-id="17450850"><td><button type="button" data-id="17450850" onclick="viewPopupInfoExtensionInsert(this)">Open '+id+'</button></td></tr>').join('')}</tbody></table>
<script src="/jquery.js"></script><script>
var urlApi='/fixture/',phanCach='|',phanCachArg='#',lbidBnr=document.getElementById('idBnr'),searches=0,hidden=0,alerts=[],errors=[];
function GetArgWithPostBack(){}function btnSearch_Onclick(){searches++;}
window.alert=s=>alerts.push(s);window.confirm=()=>true;
$.fn.modal=function(action){if(action==='hide')hidden++;return this;};
Date.prototype.format=function(p){return p==='dd'?('0'+this.getDate()).slice(-2):('0'+this.getDate()).slice(-2)+'-'+('0'+(this.getMonth()+1)).slice(-2)+'-'+this.getFullYear();};
addEventListener('error',e=>errors.push(e.message));
${code}
;
(async()=>{let checks=0;function ok(v,m){if(!v)throw Error(m);checks++;}async function until(fn){for(let i=0;i<200;i++){if(fn())return;await new Promise(r=>setTimeout(r,10));}throw Error('wait timed out');}
function open(id){document.querySelector('tr[data-id="'+id+'"] button').click();}
const move=()=>document.getElementById('btnMoveFinishFlight').click();
try{
open('901');move();ok(!daylyMoveFlightBusy,'no Move Date before selected-row API load');
await until(()=>$('#btnMoveFinishFlight').attr('data-source-row-id')==='901');
ok($('#txt_FID').val()==='17450850','legacy flight ID retained separately');
$('#txt_popCAllSIGN').val('UNSAVED');move();move();document.getElementById('btnFinishFlight').click();
ok(daylyMoveFlightBusy&&$('#btnMoveFinishFlight').prop('disabled')&&!$('#btnFinishFlight').prop('disabled'),'shared write lock, only Date button disabled');
await until(()=>!daylyMoveFlightBusy);ok(searches===1&&hidden===1&&daylyMovedDateRowIds['901'],'one success closes/refreshes popup');
move();ok(!$('#btnMoveFinishFlight').attr('data-source-row-id'),'stale button cannot reuse prior ID');
open('901');await until(()=>$('#btnMoveFinishFlight').attr('data-source-row-id')==='901');move();ok(!daylyMoveFlightBusy,'known completed ID not resent');
open('902');await until(()=>$('#btnMoveFinishFlight').attr('data-source-row-id')==='902');move();await until(()=>!daylyMoveFlightBusy);
ok(searches===2&&hidden===2&&alerts.some(s=>s.includes('đã tồn tại')),'existing next-day row handled without new duplicate');
open('903');await until(()=>$('#btnMoveFinishFlight').attr('data-source-row-id')==='903');move();await until(()=>!daylyMoveFlightBusy);
ok(daylyMoveDateUnknownRowIds['903']&&searches===2&&hidden===2,'HTTP error keeps popup, marks unknown');move();
ok(!daylyMoveFlightBusy&&alerts.some(s=>s.includes('không tự gửi lại')),'unknown response not retried blindly');
ok(errors.length===0,'no runtime errors '+errors.join(';'));
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors.concat(String(e.stack||e))})});}
})();</script>`;
for(const m of html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi))new vm.Script(m[1]);
const server=http.createServer((req,res)=>{
 if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript');return res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));}
 if(req.url.startsWith('/fixture/')){
  if(req.method==='GET'){
   try{assert.equal(req.url,'/fixture/api/DayFlights/GetPerm_GoingOnBy?ID=17450850');reads.push(req.url);
   res.setHeader('Content-Type','application/json');res.end(JSON.stringify({Code:'00',ListValue:['900','901','902','903'].map(ID=>({ID,FLIGHT_ID:17450850,LETTER_TYPE:ID==='900'?'CNL':'FPL',FLIGHTNBR:'FL'+ID,FLIGHTDATE:'2026-11-26',ETD:'2350',ETA:'0125'}))}));}catch(e){res.statusCode=500;res.end('FAIL');fail(e);}return;
  }
  let body='';req.on('data',c=>body+=c);req.on('end',()=>{try{
   assert.equal(req.method,'PUT');assert.equal(req.url,'/fixture/api/ApiExtension/ExcutePostReturnInt?packageName=PKG_DaylyFlight_New&storeName=MOVEDATE_GOINGON_ByID');
   const p=JSON.parse(body);assert.deepEqual(Object.keys(p).sort(),['P_ID','P_USER']);assert.equal(p.P_USER,'QA_USER');assert(['901','902','903'].includes(p.P_ID));writes.push(p.P_ID);
   setTimeout(()=>{if(p.P_ID==='903'){res.statusCode=500;res.end('fixture failure');}else{res.setHeader('Content-Type','application/json');res.end(JSON.stringify({Code:'00',ListValue:p.P_ID==='902'?'2':'1'}));}},50);
  }catch(e){res.statusCode=500;res.end('FAIL');fail(e);}});return;
 }
 if(req.url==='/results'){let b='';req.on('data',c=>b+=c);req.on('end',()=>{result=JSON.parse(b);res.end('OK');finish();});return;}
 res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const child=cp.spawn(process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+path.join(os.tmpdir(),'dayly-movedate-'+Date.now()),'--window-size='+(mobile?'500,1200':'1400,1200'),'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:'ignore'});
 let timer;child.once('error',fail);try{await Promise.race([done,new Promise((_,j)=>timer=setTimeout(()=>j(Error('browser timeout')),35000))]);assert.deepEqual(result.errors,[]);assert.deepEqual(writes,['901','902','903']);assert.equal(reads.length,4);console.log('PASS:',result.checks,'real-browser popup checks, 3 scalar HTTP PUTs with exact row IDs; no production API/Oracle DML.');}finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
