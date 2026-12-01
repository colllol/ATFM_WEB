'use strict';
// Actual F7 handler + actual insert functions + real jQuery; AJAX is an in-memory fixture only.
const fs=require('fs'),path=require('path'),http=require('http'),os=require('os'),cp=require('child_process'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx'),'utf8');
function section(a,b){const i=source.indexOf(a);return source.slice(i,source.indexOf(b,i));}
const insert=section('// BEGIN approved insert:','        function getAdvancedUpdateSelectedRows()').replace(/<%=[\s\S]*?%>/g,'QA_USER');
const helpers=section('// BEGIN scoped finished accepted Update validation','// END scoped finished accepted Update validation');
const keys=section('window.onkeydown = function (e)', '</script>');
const mobile=process.argv.includes('--mobile'),profile=path.join(os.tmpdir(),'atfm-accepted-insert-'+Date.now()),screenshot=profile+'.png';
let result,finish;const complete=new Promise(r=>finish=r);
const html=String.raw`<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px Arial;margin:18px}#wrap{overflow:auto;max-width:100%}td,th{border:1px solid #ddd;padding:4px}input{width:100px}#qaStatus{white-space:pre-wrap;margin:12px;color:#17694e}#header{display:none}</style></head><body>
<h2>F7 → Insert đã duyệt</h2><button id="insert" onclick="btnInsertList_Onclick()">INSERT</button><div id="qaStatus"></div><div id="header"></div>
<div id="wrap"><table id="tblSource"><thead><tr><th colspan="21">Danh sách thử nghiệm</th></tr><tr><th>STT</th><th>Chọn</th><th>OPER</th><th>CALLSIGN</th><th>REGIS</th><th>R_CRAFT</th><th>F_CRAFT</th><th>PURPOSE</th><th>P_TYPE</th><th>FROM</th><th>TO</th><th>DATE</th><th>ATD</th><th>ATA</th><th>VIA</th><th>FPL_VIA</th><th>REMARK</th><th>USER</th><th>ETD</th><th>ETA</th></tr></thead><tbody></tbody></table></div>
<script src="/jquery.js"></script><script>
var rowId=0,isTarget=true,urlApi='/old-api/';window.reportApiBase='/not-real/';window.qaRequests=[];window.qaAlerts=[];window.qaErrors=[];
var responses=[],nextId=9000,onRequest=null,searches=0,clears=0;
window.alert=s=>{qaAlerts.push(s);document.getElementById('qaStatus').textContent=s;};
window.confirm=()=>true;window.checkIsUpdate=function(){};window.reloadCheckValid=function(){};window.binAutocomplete=function(){};window.onmouseoverInput=function(){};window.onmouseoutInput=function(){};
$.fn.ValidateTip=function(){return this;};$.fn.multiDate=function(){return this;};
window.checkValidCustomMinlenght=function(){throw new Error('Global validator must not run');};
window.btnSearch_OnClick=function(){searches++;};window.btnClearValue_OnClick=function(){clears++;};
Date.prototype.format=function(){return this.getFullYear()+'-'+('0'+(this.getMonth()+1)).slice(-2)+'-'+('0'+this.getDate()).slice(-2);};
$.ajax=function(o){
 const p=JSON.parse(o.data);qaRequests.push({url:o.url,method:o.method,contentType:o.contentType,payload:p});if(onRequest)onRequest();
 const d=$.Deferred(),r=responses.length?responses.shift():{Code:'00',ListValue:String(++nextId)};
 if(r==='NETWORK_ERROR')d.reject({},'error');else d.resolve(r);return d.promise();
};
addEventListener('error',e=>qaErrors.push(e.message));addEventListener('unhandledrejection',e=>qaErrors.push(String(e.reason)));
</script><script>${helpers}
${insert}
${keys}</script><script>
(async()=>{let checks=0;const el=id=>document.getElementById(id);
function ok(x,s){if(!x)throw new Error(s);checks++;}
function reset(){el('tblSource').tBodies[0].innerHTML='';qaRequests.length=0;qaAlerts.length=0;responses=[];onRequest=null;searches=0;clears=0;rowId=0;finishedAcceptedInsertBusy=false;}
const values={txtOPER_ID:'HVN',txtFLIGHTNBR:'HVN1641',txtREGISTRATION:'VN123',txtREALCRAFT:'A321',txtPERMCRAFT:'A321',txtPURPOSE:'PAX',txtPERMTYPE:'LD',txtFROM_AIRP:'VVNB',txtTO_AIRP:'VVCA',txtFLIGHTDATE:'23-11-2026',txtATD:'230010',txtATA:'230140',txtVIA:'R1',txtFPLVIA:'R1',txtREMARK:'Mixed case kept',txtETD:'0010',txtETA:'0140'};
function get(row,key){return row.querySelector('[id^="'+key+'"]');}
function fill(row,changes={}){Object.entries({...values,...changes}).forEach(([k,v])=>get(row,k).value=v);get(row,'txtPERMCRAFT').setAttribute('data-craftid','12');return row;}
function f7(){window.onkeydown({which:118,keyCode:118});return el('tblSource').tBodies[0].lastElementChild;}
function copy(){const first=el('tblSource').tBodies[0].firstElementChild;rowId=first.id;return f7();}
function click(){el('insert').click();}
function saved(id='9001'){return {Code:'00',ListValue:id};}
try{
reset();let row=fill(f7());ok(row&&row.getAttribute('data-isInsert')==='true','real F7 creates draft row');click();
ok(qaRequests.length===1&&qaRequests[0].url.endsWith('api/ApiExtension/ExcutePostReturnInt?packageName=FINISHED_ACCEPT_PKG&storeName=InsertFinishedFlightAccepted'),'F7 routes to standalone package/scalar endpoint, not A_TEST_SEARCH or ExcuteTable');
ok(qaRequests[0].method==='PUT'&&qaRequests[0].contentType.includes('application/json'),'generic API JSON contract');
ok(Object.keys(qaRequests[0].payload).length===21&&Object.values(qaRequests[0].payload).every(x=>typeof x==='string'),'all 21 parameters are strings, no JSON null');
ok(qaRequests[0].payload.P_FLIGHTDATE==='2026-11-23'&&qaRequests[0].payload.P_ETD==='0010','date normalized, time zeros kept');
ok(qaRequests[0].payload.P_ATD==='230010'&&qaRequests[0].payload.P_ATA==='230140'&&qaRequests[0].payload.P_REMARK==='Mixed case kept','actual times and remark preserved');
ok(!('P_FLIGHT_ID' in qaRequests[0].payload)&&!('P_ISACCEPTED' in qaRequests[0].payload),'DB creates ID and hardcodes approval, not a hidden client flag');
ok(row.getAttribute('data-isInsert')==='false'&&row.getAttribute('data-new-finished-id')==='9001','confirmed saved row no longer a draft');
ok(searches===1&&qaAlerts.at(-1).includes('ISACCEPTED=1'),'accepted list reloaded after confirmed save');click();ok(qaRequests.length===1,'queued duplicate click does not insert again');
reset();let original=fill(f7());original.id='501';original.setAttribute('data-isInsert','false');row=copy();get(row,'txtFLIGHTNBR').value='HVN1820';click();
ok(qaRequests.length===1&&qaRequests[0].payload.P_FLIGHTNBR==='HVN1820','real F7 copy inserts only new draft');
ok(qaRequests[0].payload.P_CRAFT_ID==='12','F7 copied craft ID retained');ok(!original.hasAttribute('data-new-finished-id'),'copied source row not changed/accepted again');
reset();original=fill(f7(),{txtFLIGHTNBR:'8416',txtETD:'142315',txtETA:'140125+',txtATD:'142340',txtATA:'150145'});original.id='503';original.setAttribute('data-isInsert','false');row=copy();
ok(/abc$/.test(get(row,'txtETA').id)&&get(row,'txtETA').value==='140125+','screenshot regression: F7 clone retains ETA suffix and 7-char value');
ok(['txtETD','txtETA','txtATD','txtATA'].every(key=>get(row,key).maxLength===10),'all F7 time inputs use procedure-compatible 10-char limit');click();
ok(qaRequests.length===1&&qaRequests[0].payload.P_ETA==='140125+'&&qaRequests[0].payload.P_FLIGHTNBR==='8416','copied ETA DDHHMM+ passes preflight and sends unchanged exactly once');
ok(get(original,'txtETA').value==='140125+'&&!original.hasAttribute('data-new-finished-id'),'source flight untouched');
for(const name of ['ETD','ETA','ATD','ATA']){
reset();row=fill(f7(),{['txt'+name]:'140125+'});click();ok(qaRequests.length===1&&qaRequests[0].payload['P_'+name]==='140125+',name+' trailing plus not truncated or removed');
}
reset();original=fill(f7());original.id='504';original.setAttribute('data-isInsert','false');row=copy();get(row,'txtETA').value='12345678901';click();
ok(qaRequests.length===0&&qaAlerts.at(-1).includes('ETA: Tối đa 10 ký tự.')&&!qaAlerts.at(-1).includes('abc:'),'over-limit copied value blocked with field name, not generated DOM ID');
reset();original=f7();original.id='502';original.setAttribute('data-isInsert','false');row=fill(copy());click();ok(qaRequests.length===1,'unrelated old row with missing data does not block valid new row');
reset();row=fill(f7(),{txtFLIGHTDATE:'31-11-2026'});click();ok(qaRequests.length===0&&qaAlerts.at(-1).includes('FLIGHTDATE'),'invalid draft date blocked before API');
reset();row=fill(f7());let second=fill(copy(),{txtFLIGHTNBR:'HVN1820',txtETD:'123'});click();ok(qaRequests.length===0,'validate all new rows before first insert');
reset();row=fill(f7());second=fill(copy(),{txtFLIGHTNBR:'HVN1820'});responses=[saved('9101'),{Code:'00',ListValue:'-3'}];click();
ok(qaRequests.length===2&&row.getAttribute('data-isInsert')==='false'&&second.getAttribute('data-isInsert')==='true','partial success keeps failed draft and marks saved row');
ok(searches===0&&qaAlerts.at(-1).includes('1/2')&&qaAlerts.at(-1).includes('rollback'),'no refresh loses unsaved drafts after rollback');
ok(get(row,'txtFLIGHTNBR').readOnly&&row.querySelector('[type="checkbox"]').disabled&&row.getAttribute('data-isUpdate')==='false','saved draft cannot update temporary ID while remaining drafts are kept');
ok(!get(second,'txtFLIGHTNBR').readOnly&&!second.querySelector('[type="checkbox"]').disabled,'known-failed draft remains editable');
click();ok(qaRequests.length===3&&qaRequests[2].payload.P_FLIGHTNBR==='HVN1820','manual retry only sends remaining known-failed row');
reset();row=fill(f7());second=fill(copy(),{txtFLIGHTNBR:'HVN1820'});let third=fill(copy(),{txtFLIGHTNBR:'HVN158'});responses=[{Code:'00',ListValue:'-2'}];click();
ok(qaRequests.length===1&&searches===0,'stop after first known failure; pending rows not sent');
reset();row=fill(f7());responses=['NETWORK_ERROR'];click();ok(qaRequests.length===1&&row.getAttribute('data-accepted-insert-unknown')==='true','lost response marked unknown');
ok(get(row,'txtFLIGHTNBR').readOnly&&row.querySelector('[type="checkbox"]').disabled,'unknown draft frozen until inspection/reload; cannot Update ADV temporary ID');
ok(qaAlerts.at(-1).includes('Chưa xác định')&&searches===0,'unknown response not reported as saved');click();ok(qaRequests.length===1,'no automatic/manual blind retry of unknown draft');
reset();row=fill(f7());responses=[{Code:'-99',Message:'Package not installed'}];click();ok(qaRequests.length===1&&row.getAttribute('data-isInsert')==='true','missing procedure cannot fallback to legacy insert');
ok(qaRequests.every(q=>!q.url.includes('FinishedFlights/Insert')),'old default-0 API never called');
reset();row=fill(f7());responses=[saved('0')];click();ok(!row.hasAttribute('data-new-finished-id')&&row.hasAttribute('data-accepted-insert-unknown'),'zero is not a saved ID');
reset();row=fill(f7());responses=[saved('-1')];click();click();ok(qaRequests.length===1&&row.hasAttribute('data-accepted-insert-unknown'),'provider -1 cannot be blindly retried even if Code=00');
reset();row=fill(f7());responses=[{Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:'9123',ISACCEPTED:1}]}];click();ok(row.hasAttribute('data-accepted-insert-unknown'),'old cursor-shaped response is rejected; deployment mismatch not marked saved');
reset();row=fill(f7());onRequest=()=>btnInsertList_Onclick();click();ok(qaRequests.length===1&&!finishedAcceptedInsertBusy,'reentrant guard prevents duplicate request and unlocks');
reset();row=fill(f7(),{txtFLIGHTDATE:'1/2/2026'});get(row,'txtPERMCRAFT').removeAttribute('data-craftid');click();ok(qaRequests[0].payload.P_CRAFT_ID===''&&qaRequests[0].payload.P_VALIDHOURS==='','missing numeric values sent as empty strings, not null');
ok(qaRequests[0].payload.P_FLIGHTDATE==='2026-02-01','single digit input date normalized');
// Alternate insert function on the same Accepts page must also use the dedicated store.
reset();row=fill(f7());row.setAttribute('data-isInsert','false');row.setAttribute('isInsertFlight','true');
Object.entries({...values,txtCRAFT_TYPE:'',txtCRAFT_ID:''}).forEach(([key,value])=>{let n=el(key);if(!n){n=document.createElement('input');n.id=key;el('header').appendChild(n);}n.value=value;if(key==='txtCRAFT_ID')n.setAttribute('data-craftid','12');});
btnInsertFlight_Onclick();ok(qaRequests.length===1&&qaRequests[0].url.includes('InsertFinishedFlightAccepted'),'alternate new-flight path also approved');
ok(row.getAttribute('isInsertFlight')==='false'&&clears===1&&searches===1,'alternate path marks saved then clears/reloads');
ok(qaErrors.length===0,'no runtime errors '+qaErrors.join(';'));
reset();row=fill(f7());click();ok(document.documentElement.scrollWidth<=innerWidth+2,'table scroll contained');
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(String(e.stack||e))})});}
})();</script></body></html>`;
const server=http.createServer((req,res)=>{
 if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript; charset=utf-8');res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));return;}
 if(req.url==='/results'){let s='';req.on('data',c=>s+=c);req.on('end',()=>{result=JSON.parse(s);res.end('OK');finish();});return;}
 if(req.url.startsWith('/not-real/')||req.url.startsWith('/old-api/'))throw new Error('AJAX fixture override failed');
 res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const child=cp.spawn('C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'500,1600':'1400,1600'),'--virtual-time-budget=5000','--screenshot='+screenshot,'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:['ignore','ignore','pipe']});
 let diagnostic='';child.stderr.on('data',d=>diagnostic=(diagnostic+d).slice(-1500));let timer;
 const timeout=new Promise((_,j)=>{timer=setTimeout(()=>j(new Error('Browser timeout '+diagnostic)),45000);});
 const exited=new Promise((_,j)=>{child.once('error',j);child.once('exit',c=>{if(!result)j(new Error('Browser exited '+c+' without result. '+diagnostic));});});
 try{await Promise.race([complete,timeout,exited]);assert.deepEqual(result.errors,[]);console.log('PASS:',result.checks,'actual-F7/browser checks with in-memory API only. No real inserts.');
  await new Promise(r=>{if(child.exitCode!==null)return r();child.on('exit',r);setTimeout(r,6000);});console.log('Screenshot:',screenshot);
 }finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
