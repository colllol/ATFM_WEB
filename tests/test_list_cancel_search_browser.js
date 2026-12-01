'use strict';
// Local fixtures only: never issues a real delete or calls a production API.
const http=require('http'),fs=require('fs'),path=require('path'),os=require('os'),cp=require('child_process'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),requests=[],serverErrors=[],mobile=process.argv.includes('--mobile');
const profile=path.join(os.tmpdir(),'atfm-list-cancel-'+Date.now()),screenshot=profile+'.png';
let result,finish,loseDelete=false,data=[];
function reset(){data=Array.from({length:250},(_,i)=>({ID:i+1,OPER_ID:'HVN',CALLSIGN:i===249?'HVN7203':'HVN'+(1000+i),FROM_AIRP:'VVNB',TO_AIRP:'VVTS',ETD:'0010'}));
    data.push({ID:500,OPER_ID:'VJC',CALLSIGN:'VJC7203',FROM_AIRP:'VVNB',TO_AIRP:'VVTS',ETD:'0015'},
        {ID:null,OPER_ID:'HVN',CALLSIGN:'<img src=x onerror=alert(1)>',FROM_AIRP:'<svg onload=alert(1)>',TO_AIRP:'VVTS',ETD:'0800'});}
reset();const done=new Promise(r=>finish=r);
const html=String.raw`<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px Arial;margin:18px}.btn{border:1px solid #bcd4e8;border-radius:4px;padding:6px;cursor:pointer}.btn-danger{color:#c33}input{padding:8px;margin:6px;max-width:200px}</style>
<script>window.reportApiBase='/fixture/';window.qaErrors=[];window.qaCalls=[];window.confirm=()=>true;
addEventListener('error',e=>qaErrors.push(e.message));addEventListener('unhandledrejection',e=>qaErrors.push(String(e.reason)));
window.jQuery={ajax(o){qaCalls.push({url:o.url,payload:JSON.parse(o.data),method:o.method});const ds=[],fs=[],as=[];let aborted=false;
const a={done(f){ds.push(f);return a;},fail(f){fs.push(f);return a;},always(f){as.push(f);return a;},abort(){aborted=true;}};
fetch(o.url,{method:o.method,headers:{'Content-Type':o.contentType},body:o.data}).then(r=>r.json()).then(r=>ds.forEach(f=>f(r))).catch(()=>fs.forEach(f=>f({},aborted?'abort':'error'))).finally(()=>as.forEach(f=>f()));return a;}};
</script></head><body><form onsubmit="event.preventDefault();window.submitted=true">
<div id="cancelListApp" data-oper="oper" data-date="day" data-search="search"><h2>FLIGHT LIST</h2>
<input id="oper" value="HVN" placeholder="Search OPER"><input id="day" value="02/11/2026" placeholder="Search date"><input id="txtCancelCallsign" placeholder="Search CALLSIGN">
<a id="search" href="#" class="btn" onclick="return window.cancelListSearch ? window.cancelListSearch() : false;">Search</a>
<div id="cancelListMessage">Chọn bộ lọc rồi Search</div><div id="cancelListResults"></div><div id="cancelListPager"></div><div id="cancelListLegacy">Legacy grid</div></div></form>
<script src="/ListCancel.js"></script><script>
addEventListener('DOMContentLoaded',async()=>{let checks=0;const el=id=>document.getElementById(id);
function ok(v,s){if(!v)throw new Error(s);checks++;}
function wait(fn){return new Promise((r,j)=>{let i=0;function poll(){if(fn())return r();if(i++>240)return j(new Error('Wait timeout'));setTimeout(poll,20);}poll();});}
function input(id,value){el(id).value=value;el(id).dispatchEvent(new Event('input',{bubbles:true}));}
function loaded(){return el('search').getAttribute('aria-disabled')!=='true'&&!el('cancelListMessage').textContent.includes('Đang tải');}
function rows(){return el('cancelListResults').querySelectorAll('tbody tr');}
try{
ok(qaCalls.length===0,'no automatic query on open');ok(getComputedStyle(el('cancelListLegacy')).display==='none','legacy grid hidden');
input('txtCancelCallsign','7203');el('search').click();el('search').click();await wait(loaded);
ok(qaCalls.length===1,'duplicate Search sent once despite inline and listener');
ok(qaCalls[0].payload.P_CALLSIGN==='HVN'&&Object.keys(qaCalls[0].payload).length===2,'old parameter remains OPER, no unsupported API parameter');
ok(rows().length===1&&rows()[0].textContent.includes('HVN7203'),'substring searches full dataset beyond first page');
ok(rows()[0].cells[0].textContent==='1'&&rows()[0].textContent.includes('0010'),'STT reset and leading zeros kept');
input('txtCancelCallsign','hvn7203');const enter=new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true});el('txtCancelCallsign').dispatchEvent(enter);await wait(loaded);
ok(enter.defaultPrevented&&!window.submitted&&rows().length===1,'Enter searches without WebForms postback');
input('txtCancelCallsign','');el('search').click();await wait(loaded);
ok(rows().length===100&&el('cancelListMessage').textContent.includes('251/251'),'all source rows loaded, client pages of 100');
const beforePages=qaCalls.length;el('cancelNext').click();el('cancelNext').click();
ok(rows().length===51&&rows()[0].cells[0].textContent==='201'&&qaCalls.length===beforePages,'STT and pagination are local');
ok(!el('cancelListResults').querySelector('img,svg'),'untrusted cell values escaped');
ok(rows()[50].cells[7].querySelector('button')===null,'invalid ID cannot be deleted');
input('txtCancelCallsign','NOTFOUND');el('search').click();await wait(loaded);ok(rows().length===0&&!el('cancelListMessage').classList.contains('error'),'valid empty result');
input('txtCancelCallsign','7203');input('oper','');el('search').click();await wait(loaded);
ok(rows().length===2&&qaCalls.at(-1).payload.P_CALLSIGN==='','blank OPER returns all operators');
input('day','31/11/2026');const invalidBefore=qaCalls.length;el('search').click();ok(qaCalls.length===invalidBefore&&el('cancelListMessage').classList.contains('error'),'invalid date blocked before request');
input('day','2/11/2026');input('oper','FAIL');el('search').click();await wait(loaded);ok(el('cancelListMessage').textContent.includes('fixture error')&&el('cancelListMessage').classList.contains('error'),'API error is not fake empty success');
input('oper','BADDATE');el('search').click();await wait(loaded);ok(el('cancelListMessage').classList.contains('error')&&rows().length===0,'wrong query response rejected');
input('oper','HVN');input('day','03/11/2026');el('search').click();input('day','02/11/2026');el('search').click();await wait(loaded);
await new Promise(r=>setTimeout(r,350));ok(rows().length===1&&rows()[0].textContent.includes('02-Nov-26'),'stale response ignored even if abort does not stop network');
window.confirm=()=>false;el('cancelListResults').querySelector('[data-delete]').click();ok(!qaCalls.some(x=>x.method==='POST'),'cancel confirmation does not delete');
window.confirm=()=>true;let b=el('cancelListResults').querySelector('[data-delete]'),cb=b.onclick;b.click();cb.call(b);
ok(el('oper').disabled&&el('day').disabled&&el('txtCancelCallsign').disabled,'filters locked while deleting');
await wait(loaded);await wait(()=>rows().length===0);
ok(qaCalls.filter(x=>x.method==='POST').length===1,'one delete only');
ok(qaCalls.find(x=>x.method==='POST').payload.P_ID==='250','delete exact ID via existing API');
ok(qaCalls.at(-1).payload.P_CALLSIGN==='HVN'&&qaCalls.at(-1).payload.P_DATE==='02/11/2026'&&el('txtCancelCallsign').value==='7203','reload same day OPER and CALLSIGN after delete');
await fetch('/reset-lost',{method:'POST'});el('search').click();await wait(loaded);b=el('cancelListResults').querySelector('[data-delete]');b.click();await wait(loaded);await wait(()=>rows().length===0);
ok(qaCalls.filter(x=>x.method==='POST').length===2,'lost response never auto-retries delete');
ok(el('cancelListMessage').textContent.includes('chưa xác định')&&el('cancelListMessage').classList.contains('error'),'unknown delete result remains a visible warning after reload');
ok(!el('oper').disabled&&!el('day').disabled,'filters unlocked after failure');
await fetch('/reset',{method:'POST'});input('txtCancelCallsign','');el('search').click();await wait(loaded);
ok(qaErrors.length===0,'no runtime errors '+qaErrors.join(';'));ok(document.documentElement.scrollWidth<=innerWidth+2,'horizontal scroll contained in table');
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(String(e.stack||e))})});}
});</script></body></html>`;
const server=http.createServer((req,res)=>{
    if(req.url==='/ListCancel.js'){res.setHeader('Content-Type','application/javascript; charset=utf-8');res.end(fs.readFileSync(path.join(root,'prjApplication/CancelFlight/ListCancel.js')));return;}
    if(req.url==='/results'){let s='';req.on('data',c=>s+=c);req.on('end',()=>{result=JSON.parse(s);res.end('OK');finish();});return;}
    if(req.url==='/reset'||req.url==='/reset-lost'){reset();loseDelete=req.url==='/reset-lost';res.end('OK');return;}
    if(req.url.startsWith('/fixture/')){let s='';req.on('data',c=>s+=c);req.on('end',()=>{try{
        assert.match(req.headers['content-type'],/application\/json/);const p=JSON.parse(s);requests.push({url:req.url,method:req.method,payload:p});assert(Object.values(p).every(v=>v!==null));
        if(req.url.includes('storeName=DELETE_FLIGHTCANCEL')){assert.equal(req.method,'POST');assert.equal(p.P_ID,'250');data=data.filter(r=>String(r.ID)!==p.P_ID);setTimeout(()=>{res.setHeader('Content-Type','application/json');res.end(loseDelete?'BAD RESPONSE':JSON.stringify({Code:'00',ListValue:'1'}));loseDelete=false;},90);return;}
        assert.equal(req.method,'PUT');assert(req.url.includes('storeName=SP_VIEWFLIGHTCANCEL'));assert.deepEqual(Object.keys(p).sort(),['P_CALLSIGN','P_DATE']);
        let response={Code:'00',ListValue:data.filter(r=>r.OPER_ID.includes(p.P_CALLSIGN)).map(r=>({...r,FLIGHTDATE:p.P_DATE.startsWith('03/')?'03-Nov-26':'02-Nov-26'}))};
        if(p.P_CALLSIGN==='FAIL')response={Code:'-99',Message:'fixture error'};
        if(p.P_CALLSIGN==='BADDATE')response={Code:'00',ListValue:[{...data[0],FLIGHTDATE:'03-Nov-26'}]};
        res.setHeader('Content-Type','application/json');setTimeout(()=>res.end(JSON.stringify(response)),p.P_DATE.startsWith('03/')?250:20);
    }catch(e){serverErrors.push(String(e));res.statusCode=500;res.end('{}');}});return;}
    res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));
    const child=cp.spawn('C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'500,1700':'1400,1700'),'--virtual-time-budget=12000','--screenshot='+screenshot,'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:['ignore','ignore','pipe']});
    let diagnostic='';child.stderr.on('data',d=>diagnostic=(diagnostic+d).slice(-1500));let timer;
    const timeout=new Promise((_,j)=>{timer=setTimeout(()=>j(new Error('Browser timeout '+diagnostic)),45000);});
    const exited=new Promise((_,j)=>{child.once('error',j);child.once('exit',c=>{if(!result)j(new Error('Browser exited '+c+' without result. '+diagnostic));});});
    try{await Promise.race([done,timeout,exited]);assert.deepEqual(serverErrors,[]);assert.deepEqual(result.errors,[]);console.log('PASS:',result.checks,'browser checks;',requests.length,'local fixture requests.');
        await new Promise(r=>{if(child.exitCode!==null)return r();child.on('exit',r);setTimeout(r,6000);});console.log('Screenshot:',screenshot);
    }finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
