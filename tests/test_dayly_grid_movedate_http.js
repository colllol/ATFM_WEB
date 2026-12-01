'use strict';
// Real generated-style row links, capture events, MutationObserver, jQuery and local HTTP only.
const fs=require('fs'),path=require('path'),http=require('http'),os=require('os'),cp=require('child_process'),vm=require('vm'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),page=fs.readFileSync(path.join(root,'prjApplication/Day_Flights/DaylyFlight.aspx'),'utf8');
function part(a,b){const i=page.indexOf(a);assert(i>=0,a);return page.slice(i,page.indexOf(b,i));}
const controls=part('        var daylyMoveFlightBusy =','        function btnUpdate()').replace(/<%=[\s\S]*?%>/g,'QA_USER');
const grid=part('        // Adapt links emitted by the existing DLL;','    </script>');
assert(grid.includes('moveDateByID'));assert(!grid.includes('data-flight-id'));assert(!grid.includes('txt_FID'));
let result,finish,fail;const done=new Promise((r,j)=>{finish=r;fail=j;}),writes=[];
const mobile=process.argv.includes('--mobile');
const html=String.raw`<!doctype html><meta charset="utf-8"><title>Grid Move Date row ID fixture</title>
<input id="txt_FID" value="999"><input id="letter-filter" value="CNL"><button id="btnMoveFinishFlight"></button><button id="btnFinishFlight"></button><button id="btnUpdateInfoChange"></button>
<div id="popFlightInfoInsert"></div><div id="table-container"><table id="grdSource"><tbody></tbody></table></div>
<table id="other"><tbody><tr><td><a onclick="moveDate('999');"><i class="glyphicon glyphicon-arrow-right"></i></a></td></tr></tbody></table>
<script src="/jquery.js"></script><script>
var urlApi='/fixture/',alerts=[],searches=0,hidden=0,clears=0,oldCalls=0,deletes=[],errors=[],accept=true;
window.alert=s=>alerts.push(s);window.confirm=()=>accept;
function moveDate(id){oldCalls++;}function btnDeleteBy_Onclick(id){deletes.push(id);}
function btnSearch_Onclick(){if($('#letter-filter').val()!=='CNL')throw Error('filter changed');searches++;}
function btnClearInput(){clears++;daylyMoveFlightContext++;}
$.fn.modal=function(){hidden++;return this;};
addEventListener('error',e=>errors.push(e.message));
function row(key,id,deleteId){return '<tr data-key="'+key+'" data-CallSign="HVN'+(id||'7203')+'" data-flight-id="999"'+(id===null?'':' data-id="'+id+'"')+'><td><a class="edit" onclick="void(0)"><i class="glyphicon glyphicon-check"></i></a><a class="delete" onclick="btnDeleteBy_Onclick(\''+deleteId+'\');"><i class="fa fa-trash-o"></i></a><a class="move" onclick="moveDate(\'999\');"><i class="glyphicon glyphicon-arrow-right"></i></a></td></tr>';}
$('#grdSource tbody').html(row('first','12001','12001')+row('mismatch','12002','999')+row('fallback',null,'12003')+row('invalid','','12004'));
${controls}
${grid}
$(function(){(async function(){let checks=0;function ok(v,m){if(!v)throw Error(m);checks++;}async function until(fn){for(let i=0;i<200;i++){if(fn())return;await new Promise(r=>setTimeout(r,10));}throw Error('wait timed out');}
function link(key){return document.querySelector('tr[data-key="'+key+'"] a.move');}
function click(key){link(key).querySelector('i').click();}
async function sent(key){click(key);await until(()=>!daylyMoveFlightBusy);}
try{
ok(link('first').getAttribute('onclick')==="return moveDateByID('12001');",'rewrites inline call to primary ID');
ok(!!link('first').querySelector('.glyphicon-arrow-right')&&!link('first').querySelector('.glyphicon-calendar'),'Move icon remains a right arrow');
ok(link('first').title==='Move Date (HVN12001)','tooltip shows CallSign rather than physical ID');
ok(link('first').getAttribute('data-original-title')===link('first').title,'Bootstrap tooltip uses the same CallSign');
link('fallback').closest('tr').removeAttribute('data-CallSign');daylyPrepareMoveDateLink(link('fallback'));
ok(link('fallback').title==='Move Date','missing CallSign does not fall back to displaying ID');
link('fallback').querySelector('i').className='glyphicon glyphicon-calendar';daylyPrepareMoveDateLink(link('fallback'));
ok(!!link('fallback').querySelector('.glyphicon-arrow-right')&&!link('fallback').querySelector('.glyphicon-calendar'),'previous calendar is restored to arrow on rebind');
ok(document.querySelector('tr[data-key="first"] a.delete').getAttribute('onclick').includes("'12001'"),'Delete is not rewritten');
$('#btnMoveFinishFlight').attr('data-source-row-id','88888');
click('first');click('first');fnFinishFlight();
ok(daylyMoveFlightBusy,'shared lock blocks double click and Finish');await until(()=>!daylyMoveFlightBusy);
ok(searches===1&&hidden===0&&clears===0,'grid success refreshes filters without closing/clearing unrelated popup');
ok($('#btnMoveFinishFlight').attr('data-source-row-id')==='88888','grid does not spoof popup ID');
click('first');ok(!daylyMoveFlightBusy,'same completed row not sent twice');
await sent('mismatch');ok(daylyMovedDateRowIds['12002'],'physical ID wins over legacy delete/flight ID');
await sent('fallback');ok(daylyMovedDateRowIds['12003'],'older markup can use exact Delete argument');
click('invalid');ok(!daylyMoveFlightBusy,'present invalid primary ID never falls back to another ID');
$('#grdSource tbody').append(row('ambiguous',null,'12005'));
link('ambiguous').parentNode.insertAdjacentHTML('beforeend','<a onclick="btnDeleteBy_Onclick(\'12006\');"></a>');
click('ambiguous');ok(!daylyMoveFlightBusy,'ambiguous Delete IDs rejected');
$('#grdSource tbody').append(row('missing',null,'x'));
click('missing');ok(!daylyMoveFlightBusy,'missing primary ID never uses old Move argument');
$('#grdSource tbody').append(row('race','12007','12007'));
click('race');ok(daylyMoveFlightBusy,'capture intercepts immediate click before observer rewrites new row');await until(()=>!daylyMoveFlightBusy);
$('#grdSource tbody').append(row('scroll','12008','12008'));
await until(()=>link('scroll').getAttribute('data-dayly-move-by-id')==='1');
ok(link('scroll').getAttribute('onclick').includes("'12008'"),'infinite-scroll observer rewrites appended row');await sent('scroll');
ok(link('scroll').title==='Move Date (HVN12008)'&&!!link('scroll').querySelector('.glyphicon-arrow-right'),'appended rows retain arrow and CallSign tooltip');
$('#grdSource tbody').html(row('refresh','12009','12009'));
await until(()=>link('refresh').getAttribute('data-dayly-move-by-id')==='1');await sent('refresh');
ok(daylyMovedDateRowIds['12009'],'search/auto refresh tbody replacement supported');
$('#grdSource').replaceWith('<table id="grdSource"><tbody>'+row('table','12010','12010')+'</tbody></table>');
await until(()=>link('table').getAttribute('data-dayly-move-by-id')==='1');await sent('table');
ok(daylyMovedDateRowIds['12010'],'whole table replacement supported');
document.querySelector('tr[data-key="table"] a.delete i').click();
ok(deletes.length===1&&deletes[0]==='12010','Delete event remains functional');
accept=false;$('#grdSource tbody').append(row('cancel','12012','12012'));click('cancel');ok(!daylyMoveFlightBusy,'cancelled confirmation makes no write');accept=true;
$('#grdSource tbody').append(row('unknown','12011','12011'));await sent('unknown');click('unknown');
ok(daylyMoveDateUnknownRowIds['12011']&&!daylyMoveFlightBusy,'lost response blocks retry from grid');
$('#btnMoveFinishFlight').attr('data-source-row-id','12011');fnMoveFinisFlight();
ok(!daylyMoveFlightBusy,'grid/popup share unknown-result protection');
$('#grdSource tbody').append(row('late','12013','12013'));click('late');daylyMoveFlightContext++;await until(()=>!daylyMoveFlightBusy);
ok(searches===7&&hidden===0,'late grid response does not reset newer popup/context');
ok(oldCalls===0,'old inline Move API never runs inside grid');
document.querySelector('#other i').click();ok(oldCalls===1,'links outside main grid remain untouched');
moveDateByID('999x');ok(!daylyMoveFlightBusy,'new direct handler validates ID');
ok(errors.length===0,'no runtime errors '+errors.join(';'));
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors.concat(String(e.stack||e))})});}})();});
</script>`;
for(const m of html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi))new vm.Script(m[1]);
const server=http.createServer((req,res)=>{
 if(process.env.TEST_DEBUG)console.log(req.method,req.url);
 if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript');return res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));}
 if(req.url.startsWith('/fixture/')){let body='';req.on('data',c=>body+=c);req.on('end',()=>{try{
  assert.equal(req.method,'PUT');assert.equal(req.url,'/fixture/api/ApiExtension/ExcutePostReturnInt?packageName=PKG_DaylyFlight_New&storeName=MOVEDATE_GOINGON_ByID');
  const p=JSON.parse(body);assert.deepEqual(Object.keys(p).sort(),['P_ID','P_USER']);assert.equal(p.P_USER,'QA_USER');assert(/^120\d\d$/.test(p.P_ID));writes.push(p.P_ID);
  setTimeout(()=>{if(p.P_ID==='12011'){res.statusCode=500;res.end('fixture failure');}else{res.setHeader('Content-Type','application/json');res.end(JSON.stringify({Code:'00',ListValue:p.P_ID==='12003'?'2':'1'}));}},50);
 }catch(e){res.statusCode=500;res.end('FAIL');fail(e);}});return;}
 if(req.url==='/results'){let b='';req.on('data',c=>b+=c);req.on('end',()=>{result=JSON.parse(b);res.end('OK');finish();});return;}
 res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const child=cp.spawn(process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+path.join(os.tmpdir(),'dayly-grid-movedate-'+Date.now()),'--window-size='+(mobile?'500,1200':'1400,1200'),'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:['ignore','ignore','pipe']});
 let timer,stderr='';child.stderr.on('data',c=>{stderr+=c;if(process.env.TEST_DEBUG)process.stderr.write(c);});child.once('exit',c=>{if(!result)fail(Error('browser exited '+c+'; '+stderr));});
 child.once('error',fail);try{await Promise.race([done,new Promise((_,j)=>timer=setTimeout(()=>j(Error('browser timeout; '+stderr)),35000))]);assert.deepEqual(result.errors,[]);assert.deepEqual(writes,['12001','12002','12003','12007','12008','12009','12010','12011','12013']);console.log('PASS:',result.checks,'grid event/observer/ID browser checks;',writes.length,'scalar local HTTP PUTs, no old API calls or production DML.');}finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
