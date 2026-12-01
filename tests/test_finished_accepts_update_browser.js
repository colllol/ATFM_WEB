'use strict';
// Actual jQuery + functions extracted from ASPX, with AJAX replaced by local in-memory fixtures.
const fs=require('fs'),path=require('path'),http=require('http'),os=require('os'),cp=require('child_process'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),page=fs.readFileSync(path.join(root,'prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx'),'utf8');
const start=page.indexOf('// BEGIN scoped finished accepted Update validation'),end=page.indexOf('function btnMakeFinished_Onclick()',start);
const code=page.slice(start,end).replace(/<%=[\s\S]*?%>/g,'QA_USER');
const mobile=process.argv.includes('--mobile'),profile=path.join(os.tmpdir(),'atfm-accepted-update-'+Date.now()),screenshot=profile+'.png';
let result,finish;const done=new Promise(r=>finish=r);
const html=String.raw`<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px Arial;margin:18px}#wrap{overflow:auto;max-width:100%}table{border-collapse:collapse}td,th{border:1px solid #ddd;padding:5px}input{width:105px}#qaMessage{white-space:pre-wrap;color:#ab2424;margin:12px 0}</style></head><body>
<h2>UPDATE — kiểm tra riêng trường thay đổi</h2><button type="button" id="btnUpdate" onclick="btnUpdateList_Onclick()">UPDATE</button><div id="qaMessage"></div>
<div id="wrap"><table id="tblSource"><tbody></tbody></table></div><table id="other"><tbody></tbody></table>
<script src="/jquery.js"></script><script>
var urlApi='/not-a-real-api/';window.qaRequests=[];window.qaAlerts=[];window.qaErrors=[];
window.alert=function(s){qaAlerts.push(s);document.getElementById('qaMessage').textContent=s;};
window.checkValidCustomMinlenght=function(){throw new Error('Global validation must not run');};
$.ajax=function(o){qaRequests.push({method:o.method,url:o.url,data:JSON.parse(JSON.stringify(o.data))});return $.Deferred().resolve({Code:'00'}).promise();};
addEventListener('error',e=>qaErrors.push(e.message));addEventListener('unhandledrejection',e=>qaErrors.push(String(e.reason)));
</script><script>${code}</script><script>
(async()=>{let checks=0,index=0;const el=id=>document.getElementById(id);
function ok(v,s){if(!v)throw new Error(s);checks++;}
const base={txtOPER_ID:'HVN',txtFLIGHTNBR:'HVN1641',txtREGISTRATION:'',txtREALCRAFT:'',txtPERMCRAFT:'',txtPURPOSE:'',txtPERMTYPE:'LD',txtFROM_AIRP:'VVNB',txtTO_AIRP:'VVCA',txtFLIGHTDATE:'19-11-2026',txtATD:'',txtATA:'200557',txtVIA:'R1',txtFPLVIA:'R1',txtREMARK:'same',txtETD:'',txtETA:''};
const min={txtFLIGHTNBR:2,txtPURPOSE:1,txtFROM_AIRP:2,txtTO_AIRP:2,txtFLIGHTDATE:1,txtETD:4};
const max={txtFLIGHTNBR:8,txtFLIGHTDATE:10,txtETD:6,txtETA:6,txtATD:6,txtATA:6};
function clear(){el('tblSource').tBodies[0].innerHTML='';el('other').tBodies[0].innerHTML='';qaRequests.length=0;qaAlerts.length=0;index=0;}
function row(id,changes={},old={},flag=true,target='tblSource'){
 const tr=document.createElement('tr');tr.id=id;tr.setAttribute('data-isUpdate',String(flag));const values={...base,...old};
 Object.keys(values).forEach(prefix=>{const td=document.createElement('td'),n=document.createElement('input');n.type='text';n.id=prefix+index;n.value=Object.hasOwn(changes,prefix)?changes[prefix]:values[prefix];n.setAttribute('data-oldValue',values[prefix]);n.setAttribute('data-control','_updateAll');
 if(min[prefix])n.setAttribute('data-minlenght',min[prefix]);if(max[prefix])n.setAttribute('maxlength',max[prefix]);if(prefix==='txtPERMCRAFT')n.setAttribute('data-craftid','12');td.appendChild(n);tr.appendChild(td);});
 index++;el(target).tBodies[0].appendChild(tr);return tr;
}
function input(r,prefix){return r.querySelector('[id^="'+prefix+'"]');}
function update(){el('btnUpdate').click();}
try{
clear();let r=row(101,{txtFLIGHTDATE:'20-11-2026'});row(102,{}, {},false);update();
ok(qaRequests.length===1,'date-only edit ignores missing legacy fields and unchanged row');
ok(qaRequests[0].data.FLIGHTDATE==='2026/11/20'&&qaRequests[0].data.FLIGHT_ID==='101','date and target ID passed to original API');
ok(qaRequests[0].method==='PUT'&&qaRequests[0].url.endsWith('api/FinishedFlights/Update'),'same API and method');
ok(qaRequests[0].data.PURPOSE===''&&qaRequests[0].data.ETD===''&&qaRequests[0].data.ATA==='200557','other row values preserved, no automatic time rebasing');
ok(qaRequests[0].data.CRAFT_ID==='12'&&qaRequests[0].data.LASTUSER==='QA_USER','existing payload mapping retained');
clear();r=row(101,{txtFLIGHTDATE:'20/11/2026'});row(102,{}, {},true);update();
ok(qaRequests.length===1,'stale update flag without actual edits is skipped');ok(input(r,'txtFLIGHTDATE').value==='20-11-2026','slash date normalized before building payload');
clear();r=row(101,{txtFLIGHTDATE:'20/11/2026'});let bad=row(102,{txtPURPOSE:''},{txtPURPOSE:'PAX',txtFLIGHTNBR:'HVN1820'});update();
ok(qaRequests.length===0,'all rows preflight before first request');ok(qaAlerts[0].includes('HVN1820')&&qaAlerts[0].includes('PURPOSE')&&qaAlerts[0].includes('ID=102'),'error names callsign field and ID');
ok(document.activeElement===input(bad,'txtPURPOSE'),'first invalid field focused');ok(input(r,'txtFLIGHTDATE').value==='20/11/2026','failed preflight does not normalize a different row');
clear();r=row(103,{txtFLIGHTDATE:'31-11-2026'});update();ok(qaRequests.length===0&&qaAlerts[0].includes('FLIGHTDATE'),'invalid calendar date blocked');
input(r,'txtFLIGHTDATE').value='29/02/2024';update();ok(qaRequests.length===1&&qaRequests[0].data.FLIGHTDATE==='2024/02/29','valid leap date accepted after correcting error');
ok(input(r,'txtFLIGHTDATE').style.border==='','invalid border cleared after correction');
for(const value of ['29-02-2026','29-02-1900','','2026-11-20']){clear();row(104,{txtFLIGHTDATE:value});update();ok(qaRequests.length===0&&qaAlerts[0].includes('FLIGHTDATE'),'reject invalid date '+value);}
clear();row(105,{txtFLIGHTDATE:'1/12/2026'});update();ok(qaRequests[0].data.FLIGHTDATE==='2026/12/01','single digit month/day normalized');
clear();row(106,{txtFROM_AIRP:''});update();ok(qaRequests.length===0&&qaAlerts[0].includes('FROM'),'edited required FROM still validated');
clear();row(107,{txtREGISTRATION:''},{txtREGISTRATION:'VN123'});update();ok(qaRequests.length===1&&qaRequests[0].data.REGISTRATION==='','optional field may be cleared');
clear();row(108,{txtETD:'123'},{txtETD:'123456'});update();ok(qaRequests.length===0&&qaAlerts[0].includes('ETD'),'edited ETD still obeys minimum');
clear();row(109,{txtFLIGHTDATE:'20-11-2026'},{txtETD:'123'});update();ok(qaRequests.length===1,'unchanged old short ETD does not block date-only edit');
clear();row(110,{txtFLIGHTDATE:'20-11-2026'});row(999,{txtFLIGHTDATE:'bad'}, {},true,'other');update();ok(qaRequests.length===1&&qaRequests[0].data.FLIGHT_ID==='110','another table cannot block or get updated');
clear();row(111,{txtFLIGHTDATE:'20-11-2026'});row(112,{txtFLIGHTDATE:'21-11-2026'},{txtFLIGHTNBR:'HVN1820'});update();ok(qaRequests.length===2&&qaRequests[1].data.FLIGHTDATE==='2026/11/21','multiple valid edits retain correct per-row dates');
clear();row(0,{txtFLIGHTDATE:'20-11-2026'});update();ok(qaRequests.length===0&&qaAlerts[0].includes('ID chuyến bay'),'missing/invalid target ID blocked');
clear();row(113,{txtFLIGHTDATE:'19/11/2026'});update();ok(qaRequests.length===0&&qaAlerts[0]==='No update.','format-only change does not update same day');
clear();row(114,{}, {},false);update();ok(qaRequests.length===0&&qaAlerts[0]==='No update.','unchanged table does not update');
clear();for(let i=0;i<12;i++)row(200+i,{txtPURPOSE:''},{txtPURPOSE:'PAX'});update();ok(qaRequests.length===0&&qaAlerts[0].includes('Còn 2 lỗi khác.'),'long validation list capped without partial writes');
ok(qaErrors.length===0,'no runtime errors '+qaErrors.join(';'));
clear();row(101,{txtFLIGHTDATE:'20/11/2026'});row(102,{}, {},false);update();
ok(document.documentElement.scrollWidth<=innerWidth+2,'test table scrolls within container');
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(String(e.stack||e))})});}
})();</script></body></html>`;
const server=http.createServer((req,res)=>{
 if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript; charset=utf-8');res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));return;}
 if(req.url==='/results'){let s='';req.on('data',c=>s+=c);req.on('end',()=>{result=JSON.parse(s);res.end('OK');finish();});return;}
 if(req.url.startsWith('/not-a-real-api/'))throw new Error('AJAX fixture override failed');
 res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const child=cp.spawn('C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'500,1600':'1400,1600'),'--virtual-time-budget=5000','--screenshot='+screenshot,'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:['ignore','ignore','pipe']});
 let diagnostic='';child.stderr.on('data',d=>diagnostic=(diagnostic+d).slice(-1500));let timer;
 const timeout=new Promise((_,j)=>{timer=setTimeout(()=>j(new Error('Browser timeout '+diagnostic)),45000);});
 const exited=new Promise((_,j)=>{child.once('error',j);child.once('exit',c=>{if(!result)j(new Error('Browser exited '+c+' without result. '+diagnostic));});});
 try{await Promise.race([done,timeout,exited]);assert.deepEqual(result.errors,[]);console.log('PASS:',result.checks,'real-browser checks. AJAX fixtures only, no real updates.');
  await new Promise(r=>{if(child.exitCode!==null)return r();child.on('exit',r);setTimeout(r,6000);});console.log('Screenshot:',screenshot);
 }finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
