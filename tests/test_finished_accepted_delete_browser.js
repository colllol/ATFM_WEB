'use strict';
// Real renderer/DOM/jQuery + in-memory backend. No flight or audit DML is sent to an actual API.
const fs=require('fs'),path=require('path'),http=require('http'),os=require('os'),cp=require('child_process'),vm=require('vm'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx'),'utf8');
function top(name){const a=source.indexOf('        function '+name+'('),b=source.indexOf('\n        }',a);assert.ok(a>0&&b>a,name);return source.slice(a,b+10);}
const code=(source.slice(source.indexOf('// BEGIN accepted row delete:'),source.indexOf('// END accepted row delete.'))
 +top('Render2Table')+top('btnDeleteByChecked_Onclick')+top('parseFinishedAcceptedUpdateDate')+top('getFinishedAcceptedChangedInputs')
 +top('btnSearch_OnClick')+top('btnSearch_Full')+top('btnSearch')).replace(/<%=[\s\S]*?%>/g,'7');
new vm.Script(code);
const mobile=process.argv.includes('--mobile'),profile=path.join(os.tmpdir(),'atfm-delete-rowid-'+Date.now()),screenshot=profile+'.png';
let result,finish;const done=new Promise(r=>finish=r);
const html=String.raw`<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>body{font:14px Arial;margin:18px}#wrap{overflow:auto}td{border:1px solid #ddd}input{width:75px}button{padding:5px}#message{white-space:pre-wrap;margin:12px 0}.finished-accepted-delete-button{color:#d33}</style></head><body>
<h2>Xóa đúng ROWID — FLIGHT_ID trùng</h2><div id="abcxyz"><button id="btnDeleteByChecked" onclick="btnDeleteByChecked_Onclick()">DELETE</button><button id="btnSearch" onclick="btnSearch_OnClick()">SEARCH</button><input id="filter" value="HVN10"><select id="ddlPageSize"><option>100</option></select><input id="txtFromDate" value="20/11/2026"></div>
<input id="chkKhb" name="list" type="radio" checked>Hoàn thành<input id="chkKhbDelete" name="list" type="radio">Cancel<input id="chkQndi" type="radio"><input id="chkQtve" type="radio"><input id="chkChot" type="radio"><div id="message"></div><div id="totalsfinished"></div><div id="wrap"><table id="tblSource" data-pageIndex="1" data-total="2"><tbody></tbody></table><div id="divPaging">Page 1</div></div>
<script src="/jquery.js"></script><script>
var urlApi='/not-real/',reportApiBase='/fixture/',finishedSearchSequence=0,finishedAcceptedInsertBusy=false,isSearch=false,pageSize=100,rowId=0,ddlPageSize=document.getElementById('ddlPageSize');
var requests=[],audits=[],alerts=[],qaErrors=[],mode='ok',model=[],refreshes=0,delay=30,sendCount=0;window.confirm=()=>true;window.alert=m=>{alerts.push(m);document.getElementById('message').textContent=m};
addEventListener('error',e=>qaErrors.push(e.message));addEventListener('unhandledrejection',e=>qaErrors.push(String(e.reason)));
$.fn.paging=function(){return this};Date.prototype.format=function(){return '20-11-2026'};function returnEmpty(v){return v==null?'':v;}
function finishedFlightHistoryEncode(v){return String(v==null?'':v).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));}
function renderFinishedFlightHistoryButton(id){return '<button type="button" class="history" data-flight-id="'+id+'">History</button>';}
function LoadDataGrid(){if(finishedAcceptedDeleteBusy)return false;refreshes++;draw();}var LoadDataGrid_Finished_NotComplate=LoadDataGrid,LoadDataGrid_Finished_QNDI=LoadDataGrid,LoadDataGrid_Finished_QTVE=LoadDataGrid,LoadDataGrid_Finished_CHOT_SL=LoadDataGrid;
$.ajax=function(o){const d=$.Deferred(),p=JSON.parse(o.data);requests.push({url:o.url,method:o.method,payload:p});sendCount++;
setTimeout(()=>{const r=model.find(r=>r.DELETE_ROW_ID===p.P_ROW_ID);let response;
 if(!o.url.includes('ExcutePostReturnInt?packageName=FINISHED_ACCEPT_PKG&storeName=DeleteFinishedAcceptedByRowid'))throw Error('wrong endpoint '+o.url);
 if(mode==='http'){d.reject({status:500},'error');return;}
 if(mode==='api99'){d.resolve({Code:'-99'});return;}
 if(mode==='bad'){d.resolve({Code:'00',ListValue:'1bad'});return;}
 if(mode==='rollback'){d.resolve({Code:'00',ListValue:'-3'});return;}
 if(mode==='busy'){d.resolve({Code:'00',ListValue:'-4'});return;}
 if(mode==='stale'||(mode==='partial'&&sendCount===2)){d.resolve({Code:'00',ListValue:'0'});return;}
 if(r&&String(r.FLIGHT_ID)===p.P_FLIGHT_ID&&r.DELETE_ROW_VERSION===p.P_ROW_VERSION&&r.ISACCEPTED===1){model=model.filter(x=>x!==r);audits.push({rowid:r.DELETE_ROW_ID,flightId:r.FLIGHT_ID});response={Code:'00',ListValue:'1'};}else response={Code:'00',ListValue:'0'};
 if(mode==='lost-commit'){d.reject({status:0},'timeout');return;}d.resolve(response);
},delay);return d;};
</script><script>${code}</script><script>
(async()=>{let checks=0;const el=id=>document.getElementById(id),sleep=ms=>new Promise(r=>setTimeout(r,ms));const ok=(v,s)=>{if(!v)throw Error(s);checks++;};
async function wait(fn){for(let i=0;i<600;i++){if(fn())return;await sleep(10);}throw Error('wait timeout');}
const rid1='A'.repeat(17)+'B',rid2='A'.repeat(17)+'C',rid3='A'.repeat(16)+'+/';
const record=(rid,version)=>({DELETE_ROW_ID:rid,DELETE_ROW_VERSION:version.repeat(64),FLIGHT_ID:30594415,RNUM:1,SUMRECORD:2,ISACCEPTED:1,FLIGHTDATE:'2026-11-20T00:00:00',FLIGHTNBR:'HVN10',OPER_ID:'HVN',PERMTYPE:'LD',PURPOSE:'PAX',FROM_AIRP:'LFPG',TO_AIRP:'VVTS',ETD:'201035',ETA:'211114',REGISTRATION:'VN123',CRAFT_ID:7,CRAFT_TYPE:'A350',REAL_CRAFT_TYPE:'A350',ATD:'',ATA:'',VIA:'R1',FPL_VIA:'R1',REMARK:'same',LASTUSER:'admin'});
function draw(){el('tblSource').setAttribute('data-total',String(model.length));el('tblSource').tBodies[0].innerHTML=Render2Table({Code:'00',ListValue:model.map((x,i)=>({...x,RNUM:i+1,SUMRECORD:model.length}))});}window.draw=draw;
function reset(){if(finishedAcceptedDeleteBusy)throw Error('reset busy');mode='ok';model=[record(rid1,'1'),record(rid2,'2')];requests=[];audits=[];alerts=[];refreshes=0;sendCount=0;el('chkKhb').checked=true;el('tblSource').setAttribute('data-total','2');draw();}
const buttons=()=>Array.from(el('tblSource').querySelectorAll('.finished-accepted-delete-button'));
const idle=()=>!finishedAcceptedDeleteBusy;
try{
 reset();let rows=Array.from(el('tblSource').tBodies[0].rows),second=buttons()[1];ok(rows[0].id===rows[1].id,'fixture has duplicate DOM FLIGHT_ID');
 deleteFinishedAcceptedRow(second);deleteFinishedAcceptedRow(second);btnSearch_OnClick();
 ok(finishedAcceptedDeleteBusy&&requests.length===1&&el('btnSearch').disabled&&el('divPaging').style.pointerEvents==='none','lock prevents repeat/Search/paging');
 await wait(idle);ok(model.length===1&&model[0].DELETE_ROW_ID===rid1&&audits.length===1&&audits[0].rowid===rid2,'second physical duplicate only deleted and audited');
 ok(requests[0].payload.P_ROW_ID===rid2&&requests[0].payload.P_ROW_VERSION==='2'.repeat(64)&&requests[0].payload.P_MENU_ID==='905','exact snapshot and action metadata');
 ok(rows[0].parentNode===null&&rows[1].parentNode===null&&el('tblSource').tBodies[0].rows.length===1,'refresh has remaining sibling');
 ok(refreshes===1&&!el('btnSearch').disabled&&el('divPaging').style.pointerEvents==='','reload once and unlock after acknowledged delete');
 reset();el('tblSource').tBodies[0].rows[1].querySelector('input[type=checkbox]').checked=true;btnDeleteByChecked_Onclick();await wait(idle);
 ok(requests.length===1&&requests[0].payload.P_ROW_ID===rid2&&model[0].DELETE_ROW_ID===rid1,'bulk checkbox uses closest actual row, not duplicate checkbox ID');
 reset();mode='stale';rows=Array.from(el('tblSource').tBodies[0].rows);deleteFinishedAcceptedRow(buttons()[1]);await wait(idle);
 ok(model.length===2&&audits.length===0&&rows[1].parentNode!==null&&refreshes===0,'stale snapshot does not remove UI/model or audit');
 ok(alerts.at(-1).includes('đã thay đổi')&&alerts.at(-1).includes('0/1'),'stale not reported as success');
 reset();mode='rollback';deleteFinishedAcceptedRow(buttons()[0]);await wait(idle);ok(model.length===2&&audits.length===0&&alerts.at(-1).includes('rollback'),'audit/DB failure no committed delete');
 reset();mode='busy';deleteFinishedAcceptedRow(buttons()[0]);await wait(idle);ok(alerts.at(-1).includes('phiên khác')&&!el('btnSearch').disabled,'NOWAIT busy warns/unlocks');
 for(const kind of ['http','api99','bad','lost-commit']){
  reset();mode=kind;let button=buttons()[0],row=button.closest('tr');deleteFinishedAcceptedRow(button);await wait(idle);
  ok(row.parentNode!==null&&row.getAttribute('data-accepted-delete-unknown')==='true'&&button.disabled,kind+' unknown row retained/frozen');
  deleteFinishedAcceptedRow(button);ok(requests.length===1&&refreshes===0,kind+' never auto/retried without fresh Search');
  if(kind==='lost-commit')ok(model.length===1&&audits.length===1,'lost response after commit correctly unknown, not resent');
 }
 reset();model.push(record(rid3,'3'));draw();Array.from(el('tblSource').querySelectorAll('input[type=checkbox]')).forEach(x=>x.checked=true);mode='partial';btnDeleteByChecked_Onclick();await wait(idle);
 ok(requests.length===2&&audits.length===1&&model.length===2&&alerts.at(-1).includes('1/3')&&alerts.at(-1).includes('Chưa gửi 1'),'bulk partial stops, count honest, third not sent');
 ok(el('tblSource').getAttribute('data-total')==='2'&&el('totalsfinished').textContent.includes('2'),'confirmed delete reduces visible total even on partial failure');
 reset();let row=buttons()[0].closest('tr');row.querySelector('[id^=txtREMARK]').value='unsaved';deleteFinishedAcceptedRow(buttons()[0]);ok(requests.length===0&&alerts.at(-1).includes('lưu rồi'),'unsaved edits refused before request');
 reset();let copy={...model[0]};delete copy.DELETE_ROW_ID;delete copy.DELETE_ROW_VERSION;el('tblSource').tBodies[0].innerHTML=Render2Table({ListValue:[copy]});
 ok(buttons()[0].disabled,'missing list patch renders delete disabled');deleteFinishedAcceptedRow(buttons()[0]);ok(requests.length===0&&alerts.at(-1).includes('Thiếu ROWID'),'no fallback to FLIGHT_ID');
 reset();btnDeleteOnclick(30594415);ok(requests.length===0&&alerts.at(-1).includes('Không xóa bằng FLIGHT_ID'),'legacy numeric call fails closed');
 reset();window.confirm=()=>false;deleteFinishedAcceptedRow(buttons()[0]);ok(requests.length===0&&!finishedAcceptedDeleteBusy,'cancel confirmation sends nothing');window.confirm=()=>true;
 reset();el('chkKhbDelete').checked=true;deleteFinishedAcceptedRow(buttons()[0]);ok(requests.length===0,'Cancel list protected');
 reset();finishedAcceptedInsertBusy=true;deleteFinishedAcceptedRow(buttons()[0]);ok(requests.length===0,'insert in progress blocks delete');finishedAcceptedInsertBusy=false;
 reset();model=[record(rid3,'3')];draw();deleteFinishedAcceptedRow(buttons()[0]);await wait(idle);ok(requests[0].payload.P_ROW_ID===rid3,'plus/slash ROWID preserved in JSON');
 ok(requests.every(r=>r.method==='PUT'&&Object.values(r.payload).every(v=>typeof v==='string')),'all input values strings, no JSON null');
 reset();ok(document.documentElement.scrollWidth<=innerWidth+2,'wide table scroll contained');ok(qaErrors.length===0,'no runtime errors '+qaErrors.join(';'));
 await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(String(e.stack||e))})});}
})();</script></body></html>`;
const server=http.createServer((req,res)=>{if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript');res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));return;}if(req.url==='/results'){let s='';req.on('data',c=>s+=c);req.on('end',()=>{result=JSON.parse(s);res.end('OK');finish();});return;}if(req.url.startsWith('/fixture/')||req.url.startsWith('/not-real/'))throw Error('Unexpected real API request');res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const exe=process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe';
 const child=cp.spawn(exe,['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'500,1400':'1400,1400'),'--virtual-time-budget=15000','--screenshot='+screenshot,'http://127.0.0.1:'+server.address().port+'/?Menu_ID=905'],{windowsHide:true,stdio:['ignore','ignore','pipe']});
 let diagnostic='';child.stderr.on('data',d=>diagnostic=(diagnostic+d).slice(-1500));const timer=setTimeout(()=>{result={errors:['timeout '+diagnostic]};finish();},45000);
 child.once('error',e=>{result={errors:[String(e)]};finish();});child.once('exit',c=>{if(!result){result={errors:['browser exited '+c+' '+diagnostic]};finish();}});
 try{await done;clearTimeout(timer);assert.deepEqual(result.errors,[]);await new Promise(r=>{if(child.exitCode!==null)return r();child.once('exit',r);setTimeout(r,6000);});console.log(JSON.stringify({mode:mobile?'mobile':'desktop',...result,screenshot}));}finally{child.kill();server.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
