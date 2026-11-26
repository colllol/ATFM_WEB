'use strict';
// Real jQuery + XMLHttpRequest to localhost fixtures. No $.ajax override, production API or Oracle DML.
const fs=require('fs'),path=require('path'),http=require('http'),os=require('os'),cp=require('child_process'),assert=require('assert/strict'),vm=require('vm');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx'),'utf8');
function section(a,b){const i=source.indexOf(a);assert(i>=0);return source.slice(i,source.indexOf(b,i));}
const insert=section('// BEGIN approved insert:','        function getAdvancedUpdateSelectedRows()').replace(/<%=[\s\S]*?%>/g,'QA_USER');
const helpers=section('// BEGIN scoped finished accepted Update validation','// END scoped finished accepted Update validation');
const keys=section('window.onkeydown = function (e)','</script>');
const mobile=process.argv.includes('--mobile'),profile=path.join(os.tmpdir(),'atfm-accepted-scalar-http-'+Date.now());
const endpoint='/fixture/api/ApiExtension/ExcutePostReturnInt?packageName=FINISHED_ACCEPT_PKG&storeName=InsertFinishedFlightAccepted';
const requests=[];let result,finish,fail,nextId=990000;
const done=new Promise((r,j)=>{finish=r;fail=j;});
const html=String.raw`<!doctype html><meta charset="utf-8"><title>Scalar Insert HTTP fixture</title>
<form><button type="button" id="insert" onclick="btnInsertList_Onclick()">Insert</button><div id="header"></div>
<table id="tblSource"><thead><tr><th>Fixture</th></tr><tr><th>Test</th></tr></thead><tbody></tbody></table></form>
<script src="/jquery.js"></script><script>
var rowId=0,isTarget=true,urlApi='/old-api/';window.reportApiBase='/fixture/';window.qaCase='one';
var notices=[],errors=[],searches=0,clears=0;
window.alert=s=>notices.push(s);window.confirm=()=>true;
window.checkIsUpdate=window.reloadCheckValid=window.binAutocomplete=window.onmouseoverInput=window.onmouseoutInput=function(){};
$.fn.ValidateTip=$.fn.multiDate=function(){return this;};
window.btnSearch_OnClick=function(){searches++;};window.btnClearValue_OnClick=function(){clears++;};
window.addEventListener('error',e=>errors.push(e.message));
$.ajaxSetup({beforeSend:function(xhr){xhr.setRequestHeader('X-QA-CASE',window.qaCase);}});
${helpers}
${insert}
${keys}
;
(async()=>{let checks=0;const ok=(v,s)=>{if(!v)throw Error(s);checks++;};
const table=document.getElementById('tblSource');
const values={txtOPER_ID:'HVN',txtFLIGHTNBR:'QA1641',txtREGISTRATION:'VN123',txtREALCRAFT:'A321',txtPERMCRAFT:'A321',txtPURPOSE:'PAX',txtPERMTYPE:'LD',txtFROM_AIRP:'VVNB',txtTO_AIRP:'VVCA',txtFLIGHTDATE:'23-11-2026',txtATD:'230010',txtATA:'230140',txtVIA:'R1',txtFPLVIA:'R1',txtREMARK:'FIXTURE ONLY',txtETD:'0010',txtETA:'0140'};
function reset(name){qaCase=name;table.tBodies[0].innerHTML='';rowId=0;notices=[];searches=0;clears=0;}
function f7(){window.onkeydown({which:118,keyCode:118});const row=table.tBodies[0].lastElementChild;Object.entries(values).forEach(([k,v])=>row.querySelector('[id^="'+k+'"]').value=v);row.querySelector('[id^="txtPERMCRAFT"]').setAttribute('data-craftid','12');return row;}
function icon(row){row.querySelector('a[title="Insert"] i').click();}
try{
reset('one');let row=f7();icon(row);
ok(row.getAttribute('data-new-finished-id')==='990001'&&row.getAttribute('data-isInsert')==='false','actual F7 plus icon saves once with returned scalar ID');
ok(searches===1&&notices[0].includes('1/1'),'one row reports 1/1 and reloads');icon(row);document.getElementById('insert').click();
ok(searches===1,'queued/second clicks do not send again');
reset('two');row=f7();rowId=row.id;let second=f7();second.querySelector('[id^="txtFLIGHTNBR"]').value='QA1820';icon(second);
ok(row.getAttribute('data-new-finished-id')==='990002'&&second.getAttribute('data-new-finished-id')==='990003','two drafts each receive exactly one distinct ID');
ok(searches===1&&notices[0].includes('2/2'),'two rows report 2/2, reload once');
reset('unknown');row=f7();icon(row);icon(row);
ok(row.hasAttribute('data-accepted-insert-unknown')&&!row.hasAttribute('data-new-finished-id'),'real HTTP Code=00/ListValue=-1 is unknown, no retry');
ok(searches===0&&notices.some(x=>x.includes('Chưa xác định')),'unknown is not success');
reset('old-cursor');row=f7();icon(row);
ok(row.hasAttribute('data-accepted-insert-unknown')&&searches===0,'legacy cursor response rejected');
reset('rollback');row=f7();icon(row);
ok(row.getAttribute('data-isInsert')==='true'&&!row.hasAttribute('data-accepted-insert-unknown'),'confirmed rollback keeps editable draft');
qaCase='fixed';icon(row);ok(row.getAttribute('data-new-finished-id')==='990004','corrected draft sent once and saved');
reset('alternate');row=f7();row.setAttribute('data-isInsert','false');row.setAttribute('isInsertFlight','true');
Object.entries({...values,txtCRAFT_TYPE:'',txtCRAFT_ID:''}).forEach(([k,v])=>{let n=document.getElementById(k);if(!n){n=document.createElement('input');n.id=k;document.getElementById('header').appendChild(n);}n.value=v;if(k==='txtCRAFT_ID')n.setAttribute('data-craftid','12');});
btnInsertFlight_Onclick();btnInsertFlight_Onclick();
ok(row.getAttribute('data-new-finished-id')==='990005'&&clears===1&&searches===1,'alternate insert also uses scalar response and no repeat');
reset('plus-copy');row=f7();row.id='505';row.setAttribute('data-isInsert','false');
const screenshotValues={txtFLIGHTNBR:'8416',txtFLIGHTDATE:'14-11-2026',txtETD:'142315',txtETA:'140125+',txtATD:'142340',txtATA:'150145'};
Object.entries(screenshotValues).forEach(([k,v])=>row.querySelector('[id^="'+k+'"]').value=v);
rowId=row.id;window.onkeydown({which:118,keyCode:118});const copied=row.nextElementSibling;
ok(copied.querySelector('[id^="txtETA"]').value==='140125+','real F7 clone preserves screenshot ETA before preflight');
icon(copied);icon(copied);
ok(copied.getAttribute('data-new-finished-id')==='990006'&&searches===1,'ETA DDHHMM+ accepted once over real HTTP');
ok(row.querySelector('[id^="txtETA"]').value==='140125+'&&!row.hasAttribute('data-new-finished-id'),'source record remains unchanged');
reset('too-long');row=f7();row.querySelector('[id^="txtETA"]').value='12345678901';icon(row);
ok(searches===0&&notices.some(x=>x.includes('ETA: Tối đa 10 ký tự.')),'11-character time blocked before real HTTP, not silently truncated');
ok(errors.length===0,'no runtime errors');
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors.concat(String(e.stack||e))})});}
})();</script>`;
for(const m of html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi))new vm.Script(m[1]);
const server=http.createServer((req,res)=>{
 if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript; charset=utf-8');return res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));}
 if(req.url.startsWith('/fixture/')||req.url.startsWith('/old-api/')){
  let data='';req.on('data',c=>data+=c);req.on('end',()=>{
   try{
    assert.equal(req.url,endpoint,'must never call ExcuteTable or old Insert');assert.equal(req.method,'PUT');
    assert.match(req.headers['content-type'],/^application\/json/);
    const payload=JSON.parse(data);assert.equal(Object.keys(payload).length,21);assert(Object.values(payload).every(x=>typeof x==='string'));
    const name=req.headers['x-qa-case'];
    if(name==='plus-copy'){
     assert.equal(payload.P_FLIGHTNBR,'8416');assert.equal(payload.P_FLIGHTDATE,'2026-11-14');
     assert.equal(payload.P_ETD,'142315');assert.equal(payload.P_ETA,'140125+');assert.equal(payload.P_ATD,'142340');assert.equal(payload.P_ATA,'150145');
    }else{assert.equal(payload.P_ETD,'0010');assert.equal(payload.P_FLIGHTDATE,'2026-11-23');}
    requests.push({name,payload});
    let value=name==='unknown'?'-1':name==='rollback'?'-3':name==='old-cursor'?[{STATUS:'SAVED',FLIGHT_ID:'999',ISACCEPTED:1}]:String(++nextId);
    res.setHeader('Content-Type','application/json; charset=utf-8');res.end(JSON.stringify({Code:'00',ListValue:value}));
   }catch(e){res.statusCode=500;res.end('Fixture assertion failed');fail(e);}
  });return;
 }
 if(req.url==='/results'){let data='';req.on('data',c=>data+=c);req.on('end',()=>{result=JSON.parse(data);res.end('OK');finish();});return;}
 res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const child=cp.spawn('C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'500,1200':'1400,1200'),'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:'ignore'});
 let timer;child.once('error',fail);child.once('exit',c=>{if(!result)fail(Error('Browser exited without results: '+c));});
 try{
  await Promise.race([done,new Promise((_,j)=>timer=setTimeout(()=>j(Error('HTTP fixture timed out')),35000))]);
  assert.deepEqual(result.errors,[]);
  assert.deepEqual(requests.reduce((a,r)=>(a[r.name]=(a[r.name]||0)+1,a),{}),{one:1,two:2,unknown:1,'old-cursor':1,rollback:1,fixed:1,alternate:1,'plus-copy':1});
  assert.equal(nextId-990000,6,'six fixture inserts total including DDHHMM+ copy, no duplicate request');
  console.log('PASS:',result.checks,'browser checks; 9 real HTTP PUTs, 6 fixture records incl. F7 ETA=140125+, no production API/Oracle DML.');
 }finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
