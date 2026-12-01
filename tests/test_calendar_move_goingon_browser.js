'use strict';
// Real renderers, DOM and jQuery. Mutations go to an in-memory fake transport only.
const fs=require('fs'),path=require('path'),http=require('http'),cp=require('child_process'),os=require('os'),assert=require('assert/strict'),vm=require('vm');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/CalendarFlight/CanlendarFlights.aspx'),'utf8');
function top(name){const match=source.match(new RegExp('^([ \\t]*)function '+name+'\\(','m'));assert(match,name);const a=match.index,b=source.indexOf('\n'+match[1]+'}',a)+match[1].length+2;assert(a>0&&b>a,name);return source.slice(a,b);}
const begin=source.indexOf('          // BEGIN Calendar Move GoingOn:'),end=source.indexOf('          // END Calendar Move GoingOn.',begin);
assert(begin>0&&end>begin);
const code=source.slice(begin,end)+top('Render2Table')+top('returnEmpty');new vm.Script(code);
assert.equal((top('Render2Table').match(/renderCalendarGoingOnButton\(b.FLIGHT_ID\)/g)||[]).length,2);
assert(!top('Render2TableDel').includes('renderCalendarGoingOnButton'),'No move icon on deleted historical version');
const css=source.match(/    \/\* BEGIN Calendar Move GoingOn button \*\/[\s\S]*?    \/\* END Calendar Move GoingOn button \*\//)[0];
const mobile=process.argv.includes('--mobile'),profile=path.join(os.tmpdir(),'atfm-calendar-goingon-'+Date.now());
let result,finish;const done=new Promise(resolve=>{finish=resolve;});
const html=String.raw`<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>body{font:14px Arial;margin:16px}.table-wrap{max-width:100%;overflow:auto}table{border-collapse:collapse}td{border:1px solid #ddd;padding:3px}input{width:70px}.action-buttons{white-space:nowrap}.fa-arrow-right:before{content:'→'}.fa-trash-o:before{content:'▣'}${css}</style>
<h3>Calendar → GoingOn</h3><input id="txtFLIGHTDATE" value="27-11-2026"><input id="txtFLIGHTNBR" value="VJC782"><input type="checkbox" id="chkKhbDelete"><form id="form"><div class="table-wrap"><table id="tblSource" data-pageindex="2" data-pagesize="100"><tbody></tbody></table></div></form><pre id="message"></pre>
<script src="/jquery.js"></script><script>
var urlApi='/fake-api/',requests=[],alerts=[],errors=[],mode='ok',accept=true,deletes=0,submits=0,goingOn=[];
window.confirm=()=>accept;window.alert=m=>{alerts.push(m);document.getElementById('message').textContent=m;};
document.getElementById('form').addEventListener('submit',e=>{submits++;e.preventDefault();});
function btnDeleteRemark_Onclick(){deletes++;}function checkIsUpdate(){}function binAutocomplete(){}
Date.prototype.format=function(){return '27-11-2026';};
addEventListener('error',e=>errors.push(e.message));addEventListener('unhandledrejection',e=>errors.push(String(e.reason)));
$.ajax=function(o){const d=$.Deferred(),p=JSON.parse(o.data);requests.push({url:o.url,method:o.method,contentType:o.contentType,payload:p});
setTimeout(()=>{let value='1';if(mode==='http'){d.reject({status:0},'timeout');return;}
if(mode==='existing')value='2';if(mode==='missing')value='0';if(mode==='invalid')value='-2';if(mode==='rollback')value='-3';if(mode==='busy')value='-4';if(mode==='ambiguous')value='-5';if(mode==='bad')value='1bad';if(mode==='null')value=null;
if(mode==='ok'||mode==='lost')goingOn.push(p.P_FLIGHT_ID);if(mode==='lost'){d.reject({status:0},'timeout');return;}
d.resolve({Code:mode==='api99'?'-99':'00',ListValue:value});},20);return d;};
${code}
function record(id,wait){return {FLIGHT_ID:id,WAITDEL:wait||0,RNUM:1,FLIGHTNBR:'VJC782',REGISTRATION:'VN123',FROM_AIRP:'VVTS',TO_AIRP:'VVNB',ETD:'2300',ETA:'0100',FLIGHTDATE:'2026-11-27T00:00:00',PERMTYPE:'LD',FLIGHT_TYPE:'NO',OPER_ID:'VJC',CRAFT_ID:1,CRAFT_NAME:'A321',REALCRAFT:'A321',PURPOSE:'PAX',VALIDHOURS:24,PERMNBR:'LD TEST/2026',VIA:'W1',REMARK:'KEEP',LASTUSER:'olduser'};}
function draw(list){$('#tblSource tbody').html(Render2Table({ListValue:list||[record(17488079,0),record(17488080,1)]}));}
function reset(){if(calendarMoveGoingOnBusy)throw Error('reset busy');calendarGoingOnDone=Object.create(null);calendarGoingOnUnknown=Object.create(null);calendarMoveGoingOnBusy=false;requests=[];alerts=[];goingOn=[];mode='ok';accept=true;draw();}
</script><script>
(async()=>{let checks=0;const ok=(v,m)=>{if(!v)throw Error(m);checks++;};async function idle(){for(let i=0;i<500;i++){if(!calendarMoveGoingOnBusy)return;await new Promise(r=>setTimeout(r,5));}throw Error('idle timeout');}
const buttons=()=>Array.from(document.querySelectorAll('.calendar-goingon-button'));
try{
reset();ok(buttons().length===2,'both normal and WAITDEL rows have move icon');
ok(buttons().every(b=>b.type==='button'&&b.querySelector('.fa-arrow-right')),'arrow button cannot submit the form');
ok(buttons().every(b=>b.previousElementSibling.id.startsWith('btnDeleteRemark')),'arrow is adjacent to existing trash icon');
ok(document.querySelectorAll('#tblSource tbody tr')[0].cells.length===21,'action container closed without adding/removing columns');
document.querySelector('#tblSource tbody .fa-trash-o').click();ok(deletes===1&&requests.length===0,'trash handler unchanged');
buttons()[0].click();moveGoingOn(17488079);moveGoingOn(17488080);
ok(calendarMoveGoingOnBusy&&requests.length===1&&buttons().every(b=>b.disabled),'one pending write, all move buttons locked');
draw();ok(buttons().every(b=>b.disabled),'rerender during request keeps lock');await idle();
ok(goingOn.join(',')==='17488079'&&alerts.at(-1).includes('Đã đẩy'),'one acknowledged insertion');
ok(buttons()[0].disabled&&!buttons()[1].disabled,'success locks only completed flight after request');
moveGoingOn('17488079');ok(requests.length===1,'completed flight is not resent');
ok(requests[0].url==='/fake-api/api/ApiExtension/ExcutePostReturnInt?packageName=PKG_CanlendarFlights&storeName=moveGoingOn','single-execution scalar endpoint');
ok(requests[0].method==='PUT'&&requests[0].contentType.includes('application/json')&&Object.keys(requests[0].payload).join(',')==='P_FLIGHT_ID'&&requests[0].payload.P_FLIGHT_ID==='17488079','only selected FLIGHT_ID, as JSON string, no nulls/hardcoded date');
ok($('#txtFLIGHTDATE').val()==='27-11-2026'&&$('#txtFLIGHTNBR').val()==='VJC782'&&$('#tblSource').attr('data-pageindex')==='2'&&document.querySelectorAll('#tblSource tbody tr').length===2,'source/filter/paging kept, no reload or row removal');
ok(submits===0,'no form submit or server postback');

reset();mode='existing';moveGoingOn('17488079');await idle();ok(calendarGoingOnDone['17488079']&&goingOn.length===0&&alerts.at(-1).includes('không ghi đè'),'already exists treated as idempotent result, not new insertion');
for(const kind of ['missing','invalid','rollback','busy','ambiguous']){reset();mode=kind;moveGoingOn(17488079);await idle();ok(!calendarGoingOnDone['17488079']&&!calendarGoingOnUnknown['17488079']&&!buttons()[0].disabled&&goingOn.length===0,kind+' is a known non-insertion, not falsely successful');}
reset();mode='ambiguous';moveGoingOn(17488079);await idle();ok(alerts.at(-1).includes('nhiều dòng cùng FLIGHT_ID'),'ambiguity explained to user');
reset();mode='busy';moveGoingOn(17488079);await idle();mode='ok';moveGoingOn(17488079);await idle();ok(requests.length===2&&goingOn.length===1,'explicit retry allowed after known busy rollback');
for(const kind of ['http','lost','api99','bad','null']){reset();mode=kind;moveGoingOn(17488079);await idle();ok(calendarGoingOnUnknown['17488079']&&buttons()[0].disabled&&!buttons()[1].disabled,kind+' freezes uncertain flight, releases global lock');moveGoingOn(17488079);draw();ok(requests.length===1&&buttons()[0].disabled,kind+' no automatic/manual repeat until page reload and verification');if(kind==='lost')ok(goingOn.length===1,'lost response after possible commit remains unknown, not retried');}

reset();accept=false;moveGoingOn(17488079);ok(requests.length===0&&!calendarMoveGoingOnBusy,'cancel confirmation sends nothing');
reset();$('#tblSource tbody tr').first().attr('data-isUpdate','true');moveGoingOn(17488079);ok(requests.length===0&&alerts.at(-1).includes('UPDATE'),'dirty flag blocks copying unsaved changes');
reset();$('#tblSource tbody input[id^=txtFLIGHTNBR]').first().val('EDITED');moveGoingOn(17488079);ok(requests.length===0,'unblurred unsaved input also blocked');
reset();for(const bad of [null,'',0,-1,1.5,'1;DROP','<script>',9007199254740992,'1'.repeat(39)])moveGoingOn(bad);ok(requests.length===0,'invalid/unsafe IDs never reach API');
ok(renderCalendarGoingOnButton("1');alert(1)//")===''&&renderCalendarGoingOnButton(0)==='','button renderer rejects malformed ID');
draw([record(17488079,0),record(17488079,1)]);mode='ambiguous';moveGoingOn(17488079);await idle();ok(requests.length===1&&goingOn.length===0,'duplicate source DOM IDs do not trigger multiple writes');
reset();moveGoingOn('17488080');await idle();ok(requests[0].payload.P_FLIGHT_ID==='17488080','WAITDEL row uses its own FLIGHT_ID');
ok(document.documentElement.scrollWidth<=innerWidth+2,'wide table scroll is contained');ok(errors.length===0,'no runtime errors');
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors.concat(String(e.stack||e))})});}})();</script>`;
const server=http.createServer((req,res)=>{if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript');res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));return;}if(req.url==='/results'){let b='';req.on('data',c=>{b+=c;});req.on('end',()=>{result=JSON.parse(b);res.end('OK');finish();});return;}if(req.url.startsWith('/fake-api/'))throw Error('Unexpected real API call');res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const child=cp.spawn(process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'480,900':'1450,900'),'--virtual-time-budget=15000','--screenshot='+profile+'.png','http://127.0.0.1:'+server.address().port+'/'],{windowsHide:true,stdio:['ignore','ignore','pipe']});let diagnostic='';child.stderr.on('data',d=>{diagnostic=(diagnostic+d).slice(-1000);});const timer=setTimeout(()=>{result={errors:['timeout '+diagnostic]};finish();},45000);child.once('error',e=>{result={errors:[String(e)]};finish();});child.once('exit',c=>{if(!result){result={errors:['browser exited '+c+' '+diagnostic]};finish();}});try{await done;clearTimeout(timer);assert.deepEqual(result.errors,[]);await new Promise(r=>{if(child.exitCode!==null)return r();child.once('exit',r);setTimeout(r,6000);});console.log(JSON.stringify({mode:mobile?'mobile':'desktop',...result}));}finally{child.kill();server.close();}})().catch(e=>{console.error(e);process.exitCode=1;});
