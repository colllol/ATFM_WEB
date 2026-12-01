'use strict';
// Actual functions/jQuery, synthetic AJAX only. Never sends mutation requests to Oracle.
const fs=require('fs'),path=require('path'),http=require('http'),os=require('os'),cp=require('child_process'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/FinishFlights/ListFinishedFlights.aspx'),'utf8');
function slice(a,b){return source.slice(source.indexOf(a),source.indexOf(b,source.indexOf(a)));}
let code=slice('// BEGIN finished review actions:','// END finished review actions.')
 +slice('        function LoadDataGrid(reviewRefresh)','        function LoadDataGrid_Finished_QNDI')
 +slice('        function LoadDataGrid_Finished_NotComplate(reviewRefresh)','        function GetObjectSearch()')
 +slice('        function btnSearch_OnClick()','        function btnClearValue_OnClick()');
code=code.replace(/<%=[\s\S]*?%>/g,'7');
const mobile=process.argv.includes('--mobile'),profile=path.join(os.tmpdir(),'atfm-finished-review-'+Date.now()),screenshot=profile+'.png';
let result,finish;const done=new Promise(r=>finish=r);
const html=String.raw`<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>body{font:14px Arial;margin:18px}#wrap{overflow:auto}table{border-collapse:collapse}td,th{border:1px solid #ddd;padding:5px}input{width:95px}button{margin:5px;padding:8px}.success{background:#dcf5da}#qaMessage{white-space:pre-wrap;margin:12px 0}</style></head><body>
<h2>Finished — UPDATE / Accepted</h2><div id="abcxyz"><div id="abcxyzd"><button type="button" id="btnUpdateList" onclick="btnUpdateList_Onclick()">UPDATE</button><button id="btnAccepted" onclick="btnAcceptVisible_Onclick('finished')">ACCEPTED</button><button id="btnAcceptedCancel" onclick="btnAcceptVisible_Onclick('cancel')">ACCEPT CANCEL</button><button id="btnAcceptedNew" onclick="btnAcceptSelected_Onclick()">ACCEPTED NEW</button><button id="btnSearch" onclick="btnSearch_OnClick()">SEARCH</button></div><input id="filter" value="LD"/><select id="ddlPageSize"><option>100</option></select><select id="ddlTime"></select><select id="ddlSelect"></select><select id="ddlType"></select><select id="ddlFir"></select></div>
<label><input type="radio" name="type" id="chkKhb" checked>Hoàn thành</label><label><input type="radio" name="type" id="chkKhbDelete">Cancel</label><div id="qaMessage"></div><div id="totalsfinished"></div>
<div id="wrap"><table id="tblSource" data-pageIndex="1"><tbody></tbody></table><div id="divPaging">Page 1</div></div><table id="other"><tbody></tbody></table>
<script src="/jquery.js"></script><script>
var finishedAcceptedBusy=false,finishedUpdateBusy=false,finishedReviewReadCount=0,finishedReviewRefreshing=false,finishedReviewOperation=null,finishedReviewSequence=0;
var urlApi='/fixture/',isSearch=false,pageSize=100,ddlPageSize=document.getElementById('ddlPageSize');
window.qaErrors=[];window.qaRequests=[];window.qaAlerts=[];window.qaLogs=[];window.qaAcceptBatches=[];window.qaUpdates=[];window.qaSelected=[];window.qaMode='ok';window.qaDelay=30;window.qaLoadedData=[];
window.alert=s=>{qaAlerts.push(s);document.getElementById('qaMessage').textContent=s};window.confirm=()=>true;
window.preloadImg=window.unLoadingData=window.reloadCheckValid=function(){};$.fn.paging=$.fn.ValidateTip=$.fn.multiDate=function(){return this};
function GetFinishedStatusSearchRequest(){return {P_ISACCEPTED:0};}function GetCanceledStatusSearchRequest(){return {P_ISACCEPTED:0};}
function Render2Table(data){return data.ListValue.map(r=>'<tr id="'+r.FLIGHT_ID+'" data-isUpdate="false"><td>'+r.FLIGHT_ID+'</td><td>'+r.FLIGHTNBR+'</td></tr>').join('');}var RenderTableKhDelete=Render2Table;
$.ajax=function(o){
 const d=$.Deferred(),p=typeof o.data==='string'?JSON.parse(o.data):o.data,req={url:o.url,payload:JSON.parse(JSON.stringify(p)),method:o.method};qaRequests.push(req);
 if(o.beforeSend)o.beforeSend();
 setTimeout(()=>{let response;
  if(o.url.includes('FinishedFlights/Update')){
   qaUpdates.push(req);
   if(qaMode==='update-http'){d.reject({status:0},'timeout');if(o.complete)o.complete();return;}
   response=qaMode==='update-partial'&&p.FLIGHT_ID==='2'?{Code:'-99',Message:'fixture invalid row'}:qaMode==='update-malformed'?{Code:'junk'}:{Code:'1'};
  }else if(o.url.includes('AcceptSelectedByRowid')){
   qaSelected.push(req);
   if(qaMode==='selected-http'){d.reject({status:0},'timeout');if(o.complete)o.complete();return;}
   response={Code:'00',ListValue:qaMode==='selected-stale'?'0':qaMode==='selected-lock'?'-4':qaMode==='selected-malformed'?'1bad':'1'};
  }else if(o.url.includes('ACCEPT_')){
   qaAcceptBatches.push(req);
   if(qaMode==='accept-http'){d.reject({status:0},'timeout');if(o.complete)o.complete();return;}
   response=qaMode==='accept-partial'&&qaAcceptBatches.length===2?{Code:'00',ListValue:'-1'}:qaMode==='accept-malformed'?{Code:'00',ListValue:'1bad'}:{Code:'00',ListValue:String(p.P_FLIGHT_IDS.split(',').length)};
  }else if(o.url.includes('ActionHistory')){qaLogs.push(req);response=qaMode==='log-fail'?{Code:'-99',Message:'fixture log failed'}:{Code:'12345'};
  }else if(o.url.includes('GET_FINISHED_FLIGHTS')||o.url.includes('GET_CANCELED_FLIGHTS')){
   if(qaMode==='refresh-http'){d.reject({status:500},'error');if(o.complete)o.complete();return;}
   response={Code:'00',ListValue:qaLoadedData};
  }else throw Error('Unexpected API '+o.url);
  d.resolve(response);if(o.complete)o.complete();
 },qaDelay);
 return d;
};
addEventListener('error',e=>qaErrors.push(e.message));addEventListener('unhandledrejection',e=>qaErrors.push(String(e.reason)));
</script><script>${code}</script><script>
(async()=>{let checks=0,n=0;const el=id=>document.getElementById(id),sleep=ms=>new Promise(r=>setTimeout(r,ms));
function ok(v,s){if(!v)throw Error(s);checks++;}
async function wait(fn){for(let i=0;i<1200;i++){if(fn())return;await sleep(10);}throw Error('wait timeout');}
function reset(){if(finishedReviewLocked())throw Error('reset while busy');el('tblSource').tBodies[0].innerHTML='';el('other').tBodies[0].innerHTML='';qaRequests.length=qaLogs.length=qaAlerts.length=qaAcceptBatches.length=qaUpdates.length=qaSelected.length=0;qaMode='ok';qaLoadedData=[];n=0;el('chkKhb').checked=true;syncFinishedReviewButtons();}
const base={OPER_ID:'HVN',FLIGHTNBR:'HVN1641',REGISTRATION:'',REALCRAFT:'',PERMCRAFT:'',PURPOSE:'',PERMTYPE:'LD',FROM_AIRP:'VVNB',TO_AIRP:'VVCA',FLIGHTDATE:'19-11-2026',ATD:'',ATA:'200557',VIA:'R1',FPLVIA:'R1',REMARK:'same',ETD:'',ETA:''};
function row(id,changes={},target='tblSource',checked=false){const tr=document.createElement('tr');tr.id=String(id);tr.setAttribute('data-isUpdate',Object.keys(changes).length?'true':'false');tr.setAttribute('data-accept-rowid',('AAAAAAAAAAAAAAAAAA'+String(n++)).slice(-18));tr.setAttribute('data-accept-version','A'.repeat(64));const box=document.createElement('input');box.type='checkbox';box.checked=checked;let td=document.createElement('td');tr.appendChild(td);td=document.createElement('td');td.appendChild(box);tr.appendChild(td);
 for(const [key,old]of Object.entries(base)){let i=document.createElement('input');i.id='txt'+key+(n++);i.value=key in changes?changes[key]:old;i.setAttribute('data-control','_updateAll');i.setAttribute('data-oldValue',old);if(key==='PERMCRAFT')i.setAttribute('data-craftid','7');if(key==='FLIGHTNBR')i.setAttribute('data-minlenght','2');if(key==='ETD')i.setAttribute('data-minlenght','4');if(key==='PURPOSE')i.setAttribute('data-minlenght','1');td=document.createElement('td');td.appendChild(i);tr.appendChild(td);}
 el(target).tBodies[0].appendChild(tr);return tr;
}
const dirty=r=>r.getAttribute('data-isUpdate')==='true';
const idle=()=>!finishedReviewLocked()&&finishedReviewReadCount===0;
try{
 reset();let r=row(1,{FLIGHTDATE:'20/11/2026'});row(9,{REMARK:'other'},'other');btnUpdateList_Onclick();btnUpdateList_Onclick();
 ok(finishedUpdateBusy&&!finishedAcceptedBusy&&el('btnUpdateList').disabled&&el('btnAccepted').disabled,'UPDATE separate lock, duplicate invocation blocked');
 btnSearch_Full();LoadDataGrid();btnAcceptVisible_Onclick('finished');ok(qaRequests.length===1,'no Search/Accepted/load during UPDATE');
 await wait(idle);ok(qaUpdates.length===1&&qaUpdates[0].payload.FLIGHTDATE==='2026/11/20','one scoped update, normalized date');
 ok(!dirty(r)&&r.querySelector('[id^="txtFLIGHTDATE"]').getAttribute('data-oldValue')==='20-11-2026','success clears flag and baseline');
 ok(getFinishedReviewChangedInputs(r).length===0,'blur cannot recreate dirty flag');
 ok(qaLogs.length===1&&qaLogs[0].payload.ActionsCode==='UPDATE FINISHED FLIGHTS UI'&&qaLogs[0].payload.Notes.includes('FLIGHTDATE: [19-11-2026] -> [20-11-2026]'),'UPDATE audit includes old/new');
 ok(!el('filter').disabled&&!el('btnAccepted').disabled,'controls restored after data+audit');
 btnAcceptVisible_Onclick('finished');btnAcceptVisible_Onclick('finished');ok(finishedAcceptedBusy,'Accepted now allowed after successful UPDATE');
 btnSearch_Full();ok(el('btnAccepted').disabled,'Search cannot reopen Accepted');await wait(idle);
 ok(qaAcceptBatches.length===1&&qaAcceptBatches[0].payload.P_FLIGHT_IDS==='1','Accepted not resent');
 ok(qaLogs.at(-1).payload.ActionsCode==='ACCEPT FINISHED FLIGHTS UI'&&qaLogs.at(-1).payload.Notes.includes('CONFIRMED_ROWS=1'),'Accepted result audit');
 reset();r=row(1,{REMARK:'one'});let r2=row(2,{REMARK:'two'});qaMode='update-partial';btnUpdateList_Onclick();await wait(idle);
 ok(!dirty(r)&&dirty(r2)&&getFinishedReviewChangedInputs(r2).length===1,'partial failure keeps only failed row dirty');
 let before=qaRequests.length;btnAcceptVisible_Onclick('finished');ok(qaRequests.length===before&&qaAlerts.at(-1).includes('UPDATE'),'failed dirty row still blocks Accepted');
 ok(qaLogs[0].payload.Notes.includes('RESULT=PARTIAL')&&qaLogs[0].payload.Notes.includes('ERRORS=ID=2'),'partial UPDATE audit');
 reset();r=row(1,{REMARK:'new'});qaMode='update-http';btnUpdateList_Onclick();await wait(idle);
 ok(dirty(r)&&qaUpdates.length===1&&qaLogs[0].payload.Notes.includes('UNKNOWN_IDS=1'),'unknown update does not clear/retry');
 ok(qaAlerts.at(-1).includes('kiểm tra/tải lại'),'unknown warning requires checking before retry');
 reset();r=row(1,{REMARK:'new'});qaMode='log-fail';btnUpdateList_Onclick();await wait(idle);
 ok(!dirty(r)&&qaUpdates.length===1&&qaLogs.length===1&&qaAlerts.at(-1).includes('T_ACTIONHISTORY'),'log failure separate from saved data, no retry');
 reset();row(1,{REMARK:'<img src=x onerror=alert(1)>&'});btnUpdateList_Onclick();await wait(idle);
 ok(qaLogs[0].payload.Notes.includes('&lt;img')&&!qaLogs[0].payload.Notes.includes('<img'),'audit free text escaped for legacy history HTML grid');
 reset();r=row(1,{FLIGHTDATE:'31/11/2026'});btnUpdateList_Onclick();ok(qaRequests.length===0&&dirty(r),'invalid changed date preflight before any write/log');
 reset();r=row(1);r.setAttribute('data-isUpdate','true');btnAcceptVisible_Onclick('finished');await wait(idle);ok(qaAcceptBatches.length===1,'stale dirty flag with no actual edits does not block');
 reset();row('_1').setAttribute('data-isInsert','true');row(1);btnAcceptVisible_Onclick('finished');ok(qaRequests.length===0&&qaAlerts.at(-1).includes('dòng mới'),'unsaved F7 row protected from refresh loss');
 reset();row(1);row(2,{},'tblSource',true);btnAcceptVisible_Onclick('finished');await wait(idle);ok(qaAcceptBatches[0].payload.P_FLIGHT_IDS==='1,2','Accepted all displayed IDs, not checkboxes');
 reset();row(1);qaDelay=60;LoadDataGrid();btnAcceptVisible_Onclick('finished');ok(finishedReviewReadCount===1&&el('btnAccepted').disabled,'read in flight blocks accept of stale page');await wait(idle);ok(qaAcceptBatches.length===0,'no mutation until reads complete');qaDelay=30;
 reset();el('chkKhbDelete').checked=true;row(7);btnAcceptVisible_Onclick('cancel');await wait(idle);
 ok(qaAcceptBatches[0].url.includes('packageName=CANCELED_STATUS_PKG')&&qaLogs[0].payload.ActionsCode==='ACCEPT CANCELED FLIGHTS UI','Cancel correct store and audit');
 reset();for(let i=0;i<430;i++)row(10000000+i);qaDelay=15;btnAcceptVisible_Onclick('finished');
 ok(el('btnSearch').disabled&&el('chkKhbDelete').disabled&&el('btnUpdateList').disabled&&el('divPaging').style.pointerEvents==='none','Accepted locks filters/radio/UPDATE/paging');
 btnSearch_Full();btnAcceptVisible_Onclick('finished');await wait(()=>qaAcceptBatches.length>=1);ok(finishedAcceptedBusy&&el('btnAccepted').disabled,'lock retained between batches');await wait(idle);
 ok(qaAcceptBatches.length===2&&qaAcceptBatches.every(x=>x.payload.P_FLIGHT_IDS.length<=3500)&&el('divPaging').style.pointerEvents==='','all batches once within 3500 chars, paging restored');
 ok(qaAlerts.at(-1).includes('430 dòng')&&qaLogs.length>=2&&qaLogs.every(x=>new TextEncoder().encode(x.payload.Notes).length<4000),'430 total and lossless split audit fits NOTES bytes');
 reset();for(let i=0;i<430;i++)row(10000000+i);qaMode='accept-partial';btnAcceptVisible_Onclick('finished');await wait(idle);
 ok(qaAcceptBatches.length===2&&qaAlerts.at(-1).includes('389 dòng'),'batch2 error retains confirmed first batch count');
 ok(qaLogs[0].payload.Notes.includes('RESULT=PARTIAL'),'batch partial result logged');
 reset();row(1);qaMode='accept-http';btnAcceptVisible_Onclick('finished');await wait(idle);
 ok(qaAcceptBatches.length===1&&qaAlerts.at(-1).includes('Chưa xác định')&&qaLogs[0].payload.Notes.includes('UNKNOWN_IDS=1'),'Accepted timeout warned/logged, no retry');
 reset();row(1);qaMode='accept-malformed';btnAcceptVisible_Onclick('finished');await wait(idle);
 ok(qaAlerts.at(-1).includes('Chưa xác định')&&!qaAlerts.at(-1).includes('Accepted 1 dòng'),'malformed 1bad not counted as1');
 reset();row(1);qaMode='refresh-http';btnAcceptVisible_Onclick('finished');await wait(idle);
 ok(qaAlerts.at(-1).includes('Tải lại danh sách lỗi')&&!el('btnAccepted').disabled,'refresh failure releases lock and warns');
 reset();row(1);btnAcceptSelected_Onclick();ok(qaRequests.length===0&&qaAlerts.at(-1).includes('tick'),'no selected rows means no writes/logs');
 reset();row(1);r=row(2,{},'tblSource',true);row(3,{},'other',true);const chosen=r.getAttribute('data-accept-rowid');btnAcceptSelected_Onclick();btnAcceptSelected_Onclick();btnAcceptVisible_Onclick('finished');btnSearch_Full();
 ok(el('btnAcceptedNew').disabled&&el('btnAccepted').disabled&&qaRequests.length===1,'new and old Accepted share lock, no repeat/search');await wait(idle);
 ok(qaSelected.length===1&&qaSelected[0].payload.P_FLIGHT_ID==='2'&&qaSelected[0].payload.P_ROW_ID===chosen&&qaAcceptBatches.length===0&&qaUpdates.length===0,'only checked main-table row, no legacy bulk or content update');
 ok(qaLogs.at(-1).payload.ActionsCode==='ACCEPT_SELECTED FINISHED FLIGHTS UI'&&qaLogs.at(-1).payload.Notes.includes('CHECKED_ONLY'),'selection scope audited');
 reset();row(77);r=row(77,{},'tblSource',true);const second=r.getAttribute('data-accept-rowid');btnAcceptSelected_Onclick();await wait(idle);ok(qaSelected.length===1&&qaSelected[0].payload.P_ROW_ID===second,'duplicate FLIGHT_ID only selected physical sibling sent');
 reset();row(77,{},'tblSource',true);row(77,{},'tblSource',true);btnAcceptSelected_Onclick();await wait(idle);ok(qaSelected.length===2&&qaSelected[0].payload.P_ROW_ID!==qaSelected[1].payload.P_ROW_ID,'both checked duplicate IDs handled independently');
 reset();row(1,{REMARK:'unsaved'});row(2,{},'tblSource',true);btnAcceptSelected_Onclick();ok(qaRequests.length===0&&qaAlerts.at(-1).includes('chưa lưu'),'unselected unsaved data protected from refresh');
 reset();row(1,{},'tblSource',true);row('_1').setAttribute('data-isInsert','true');btnAcceptSelected_Onclick();ok(qaRequests.length===0,'unsaved F7 blocks selected accept');
 reset();row(1,{},'tblSource',true);r=row(2,{},'tblSource',true);r.removeAttribute('data-accept-version');btnAcceptSelected_Onclick();ok(qaRequests.length===0&&qaAlerts.at(-1).includes('snapshot'),'all selection preflighted, no partial start/missing token fallback');
 reset();r=row(1,{},'tblSource',true);row(2,{},'tblSource',true).setAttribute('data-accept-rowid',r.getAttribute('data-accept-rowid'));btnAcceptSelected_Onclick();ok(qaRequests.length===0,'duplicate physical row token rejected before writes');
 reset();row(1,{},'tblSource',true);el('chkKhbDelete').checked=true;btnAcceptSelected_Onclick();ok(qaRequests.length===0,'Cancel mode not approved by new Finished button');
 reset();row(1,{},'tblSource',true);const confirmFn=window.confirm;window.confirm=()=>false;btnAcceptSelected_Onclick();window.confirm=confirmFn;ok(qaRequests.length===0,'cancel confirmation no writes');
 for(const mode of ['selected-stale','selected-lock']){reset();row(1,{},'tblSource',true);qaMode=mode;btnAcceptSelected_Onclick();await wait(idle);ok(qaSelected.length===1&&qaAlerts.at(-1).includes('Accepted 0 dòng')&&!el('btnAcceptedNew').disabled,'stale/locked not counted, lock released');}
 for(const mode of ['selected-http','selected-malformed']){reset();row(1,{},'tblSource',true);row(2,{},'tblSource',true);qaMode=mode;btnAcceptSelected_Onclick();await wait(idle);ok(qaSelected.length===1&&qaAlerts.at(-1).includes('Chưa xác định')&&qaAlerts.at(-1).includes('Chưa gửi 1'),'unknown result no retries or subsequent rows');}
 reset();row(1,{REMARK:'final successful edit'});qaDelay=30;btnUpdateList_Onclick();await wait(idle);
 ok(document.documentElement.scrollWidth<=innerWidth+2,'wide grid scroll contained');ok(qaErrors.length===0,'no JS runtime errors '+qaErrors.join(';'));
 await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(String(e.stack||e))})});}
})();</script></body></html>`;
const server=http.createServer((req,res)=>{if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript');res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));return;}if(req.url==='/results'){let s='';req.on('data',c=>s+=c);req.on('end',()=>{result=JSON.parse(s);res.end('OK');finish();});return;}if(req.url.startsWith('/fixture/'))throw Error('Unexpected real AJAX');res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const exe=process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe';
 const child=cp.spawn(exe,['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'500,1400':'1400,1400'),'--virtual-time-budget=20000','--screenshot='+screenshot,'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:['ignore','ignore','pipe']});
 let diagnostic='';child.stderr.on('data',d=>diagnostic=(diagnostic+d).slice(-1500));let timer=setTimeout(()=>{result={errors:['timeout '+diagnostic]};finish();},50000);
 child.once('error',e=>{result={errors:[String(e)]};finish();});child.once('exit',c=>{if(!result){result={errors:['browser exited '+c+' '+diagnostic]};finish();}});
 try{await done;clearTimeout(timer);assert.deepEqual(result.errors,[]);await new Promise(r=>{if(child.exitCode!==null)return r();child.once('exit',r);setTimeout(r,6000);});console.log(JSON.stringify({mode:mobile?'mobile':'desktop',...result,screenshot}));}finally{child.kill();server.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
