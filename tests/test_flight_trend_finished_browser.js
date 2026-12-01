'use strict';
// Optional real-browser smoke test; localhost fixture API only, never production data.
const http = require('http');
const fs = require('fs');
const path = require('path');
const os = require('os');
const cp = require('child_process');
const assert = require('assert/strict');
const api = require('../prjApplication/ReportNew/FlightTrendAnalysisFinished.js');
const edge = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const profile = path.join(os.tmpdir(), 'atfm-trend-qa-' + Date.now());
const screenshot = path.join(os.tmpdir(), 'atfm-trend-finished-' + Date.now() + '.png');
const mobile = process.argv.includes('--mobile');
const requests = [], errors = [];
let report, finish;
const completed = new Promise(resolve => { finish = resolve; });
function day(s, i) { return new Date(Date.parse(s) + i * 86400000).toISOString().slice(0, 10); }
function summary(p) {
    const q = api.validate({from:p.P_FROM_DATE,to:p.P_TO_DATE,period:p.P_PERIOD,compare:p.P_COMPARE,years:p.P_YEARS,airport:p.P_AIRPORT,oper:p.P_OPER,permType:p.P_PERMTYPE},'2026-11-22');
    const periods = api.periodList(q), c = periods[1];
    const meta = { FROM_DATE:p.P_FROM_DATE, TO_DATE:p.P_TO_DATE, COMPARE_FROM:c.from, COMPARE_TO:c.to,
        UTC_TODAY:'2026-11-22', PERIOD:p.P_PERIOD, COMPARE:p.P_COMPARE, YEARS:p.P_YEARS, AIRPORT:p.P_AIRPORT, OPER:p.P_OPER, PERMTYPE:p.P_PERMTYPE };
    const rows = Object.entries(meta).map(([k,v]) => ({ROW_KIND:'META',ITEM_KEY:k,ITEM_VALUE:v}));
    for(const [index,period] of periods.entries()) {
        const side=period.side,from=period.from,to=period.to;
        rows.push({ROW_KIND:'PERIOD',PERIOD_SIDE:side,ITEM_KEY:from.slice(0,4),ITEM_VALUE:from+'|'+to});
        let total=0;
        for(let i=0,s=from;s<=to;s=day(from,++i)) {
            const n= Math.round(1420-index*120+Math.sin(i*0.9)*180+i*3);
            total+=n; rows.push({ROW_KIND:'DAY',PERIOD_SIDE:side,ITEM_KEY:s,FLIGHT_COUNT:n,HAS_DATA:1});
        }
        rows.push({ROW_KIND:'OPERATOR',PERIOD_SIDE:side,ITEM_KEY:'HVN',FLIGHT_COUNT:total-200}, {ROW_KIND:'OPERATOR',PERIOD_SIDE:side,ITEM_KEY:'VJC',FLIGHT_COUNT:200});
    }
    rows.push({ROW_KIND:'AIRPORT_OPTION',ITEM_KEY:'VVNB'}, {ROW_KIND:'AIRPORT_OPTION',ITEM_KEY:'VVTS'}, {ROW_KIND:'OPER_OPTION',ITEM_KEY:'HVN'}, {ROW_KIND:'OPER_OPTION',ITEM_KEY:'VJC'});
    return {Code:'00',ListValue:rows};
}
function details(p) {
    return {Code:'00',ListValue:[{FLIGHT_ID:1,FLIGHTDATE:p.P_DETAIL_FROM,FLIGHTNBR:'<img src=x onerror=alert(1)>',OPER_ID:'HVN',REGISTRATION:'VN123',FROM_AIRP:'VVNB',TO_AIRP:'VVTS',ETD:'0005',ETA:'0200',ATD:'010005',ATA:'010205',PERMTYPE:p.P_PERMTYPE,TOTAL_ROWS:1}]};
}
const html = `<!doctype html><html lang="vi"><head><meta charset="utf-8"><title>ATFM local browser test</title>
<style>body{margin:20px;background:#f5f9fd}.ft-table-wrap{max-height:450px}</style>
<script>
const RealDate=Date; window.Date=class extends RealDate{constructor(...a){super(...(a.length?a:['2026-11-22T10:00:00Z']));}static now(){return new RealDate('2026-11-22T10:00:00Z').getTime();}};
window.qaErrors=[];window.addEventListener('error',e=>qaErrors.push(e.message));window.addEventListener('unhandledrejection',e=>qaErrors.push(String(e.reason)));
window.reportApiBase='/api/';window.qaCalls=[];window.jQuery={ajax:function(o){qaCalls.push(JSON.parse(o.data));const done=[],fail=[],abort=new AbortController();const result={done(fn){done.push(fn);return result;},fail(fn){fail.push(fn);return result;},abort(){abort.abort();}};fetch(o.url,{method:o.method,headers:{'Content-Type':o.contentType},body:o.data,signal:abort.signal}).then(r=>r.json()).then(r=>done.forEach(fn=>fn(r))).catch(e=>fail.forEach(fn=>fn({},e.name==='AbortError'?'abort':'error')));return result;}};
</script></head><body><form id="qaForm"><section class="rn-app" data-report-view="trend-finished"></section></form>
<script src="/ReportControls.js"></script><script src="/FlightTrendAnalysisFinished.js"></script>
<script>
window.addEventListener('DOMContentLoaded',async()=>{
let checks=0;function ok(v,msg){if(!v)throw new Error(msg);checks++;}
function wait(fn){return new Promise((resolve,reject)=>{let n=0;function poll(){if(fn())resolve();else if(++n>150)reject(new Error('Browser wait timed out'));else setTimeout(poll,30);}poll();});}
try{
await wait(()=>document.querySelectorAll('.ft-kpi').length===4);
ok(document.querySelector('#ftFrom').value==='2026-10-23','default from');ok(document.querySelector('#ftTo').value==='2026-11-21','default to');
ok(!document.querySelector('.rn-app').textContent.includes('Dự báo'),'no fake forecast');ok(document.querySelectorAll('[data-point]').length===30,'30 points');
const chart=document.querySelector('#ftChartType');chart.value='bar';chart.dispatchEvent(new Event('change'));ok(document.querySelectorAll('#ftChart svg rect').length>30,'bar mode');
chart.value='line';chart.dispatchEvent(new Event('change'));document.querySelector('#ftMoving').click();ok(!!document.querySelector('#ftChart [stroke-dasharray]'),'moving average');
document.querySelector('[data-detail]').click();await wait(()=>document.querySelector('.ft-modal .ft-table'));
ok(!document.querySelector('.ft-modal img'),'escape untrusted text');ok(document.querySelector('.ft-modal').textContent.includes('0005'),'keep leading zeros');
document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape'}));ok(!document.querySelector('.ft-modal'),'Esc closes');
document.querySelector('#ftExport').click();ok(!!document.querySelector('.rn-export-popup'),'export popup');ok(document.querySelectorAll('.rn-export-grid input').length===8,'export columns');
const originalUrl=URL.createObjectURL,originalClick=HTMLAnchorElement.prototype.click;
URL.createObjectURL=blob=>{window.qaExportBlob=blob;return 'blob:local-test';};HTMLAnchorElement.prototype.click=function(){window.qaExportName=this.download;};
document.querySelector('.rn-export-submit').click();const xml=await window.qaExportBlob.text();
ok(xml.includes('<Workbook'),'Excel workbook');ok((xml.match(/<Row>/g)||[]).length===32,'all 30 dates exported');ok(window.qaExportName.endsWith('.xls'),'no zip');
URL.createObjectURL=originalUrl;HTMLAnchorElement.prototype.click=originalClick;
document.querySelector('#ftPeriod').value='WEEK';document.querySelector('#ftCompare').value='PREVIOUS';document.querySelector('#ftApply').click();
await wait(()=>document.querySelector('#ftChartType')&&document.querySelectorAll('[data-point]').length===5);
ok(document.querySelector('#ftMoving').disabled,'weekly moving average disabled');
document.querySelector('[data-preset="30"]').click();await wait(()=>document.querySelectorAll('[data-point]').length===30);
ok(document.querySelector('#ftPeriod').value==='DAY','preset mode');
const compare=document.querySelector('#ftCompare');compare.value='YEARS';compare.dispatchEvent(new Event('change'));
ok(!document.querySelector('#ftYears').hidden,'multi-year controls visible');
const beforeYears=qaCalls.length;
for(const y of ['2024','2023']){const c=document.querySelector('[data-year="'+y+'"]');c.checked=true;c.dispatchEvent(new Event('change'));}
ok(qaCalls.length===beforeYears,'editing years does not query');
document.querySelector('#ftApply').click();
ok(qaCalls.length===beforeYears+1,'one request for all selected years');
ok(qaCalls.at(-1).P_YEARS==='2025,2024,2023','canonical year payload');
ok([...document.querySelectorAll('[data-preset]')].every(b=>b.disabled)&&document.querySelector('#ftRefresh').disabled,'query buttons locked');
document.querySelector('[data-preset]').onclick();ok(qaCalls.length===beforeYears+1,'busy guard blocks programmatic preset');
await wait(()=>document.querySelectorAll('[data-toggle-year]').length===4);
ok(document.querySelector('#ftYearExport').closest('article').querySelectorAll('tbody tr').length===4,'year summary four rows');
ok(document.querySelectorAll('#ftChart polyline:not([stroke-dasharray])').length===4,'four year lines');
const toggle=document.querySelector('[data-toggle-year="Y2024"]');toggle.click();ok(document.querySelectorAll('#ftChart polyline:not([stroke-dasharray])').length===3,'hide year locally');toggle.click();
ok(qaCalls.length===beforeYears+1,'legend does not query');
document.querySelector('[data-point]').focus();ok(!document.querySelector('#ftHover').hidden&&document.querySelector('#ftHover').textContent.includes('2023'),'multi-year tooltip');
document.querySelector('[data-detail][data-side="Y2024"]').click();await wait(()=>document.querySelector('.ft-modal .ft-table'));
ok(qaCalls.at(-1).P_DETAIL_SIDE==='Y2024'&&qaCalls.at(-1).P_DETAIL_FROM.startsWith('2024-'),'detail exact older year');document.querySelector('#ftClose').click();
document.querySelector('[data-detail][data-side="COMPARE"]').click();await wait(()=>document.querySelector('.ft-modal .ft-table'));
ok(qaCalls.at(-1).P_DETAIL_SIDE==='Y2025','baseline detail maps to actual year');document.querySelector('#ftClose').click();
const beforeCache=qaCalls.length;document.querySelector('#ftApply').click();ok(qaCalls.length===beforeCache,'reuse cached summary');
ok(document.querySelector('#ftFilterNote').textContent.includes('bộ nhớ tạm'),'cache notice');
document.querySelector('#ftRefresh').click();ok(qaCalls.length===beforeCache+1,'force reload bypasses cache');await wait(()=>document.querySelectorAll('[data-toggle-year]').length===4);
const beforeLimit=qaCalls.length;
for(const y of ['2019','2022','2021']){const c=document.querySelector('[data-year="'+y+'"]');c.checked=true;c.dispatchEvent(new Event('change'));}
ok(document.querySelectorAll('[data-remove-year]').length===5&&document.querySelector('#ftYearCount').textContent.includes('5/5'),'five-year UI limit');
ok(!document.querySelector('[data-year="2021"]').checked,'sixth year rejected');
for(const y of ['2019','2022'])document.querySelector('[data-remove-year="'+y+'"]').click();
ok(qaCalls.length===beforeLimit,'year selector does not auto query');
const fromBox=document.querySelector('#ftFrom'),oldFrom=fromBox.value;fromBox.value='2023-10-23';fromBox.dispatchEvent(new Event('change'));
document.querySelector('[data-remove-year="2025"]').click();ok(!document.querySelector('[data-remove-year="2025"]'),'remove invalid selection after changing base year');
fromBox.value=oldFrom;fromBox.dispatchEvent(new Event('change'));const back=document.querySelector('[data-year="2025"]');back.checked=true;back.dispatchEvent(new Event('change'));
ok(document.querySelectorAll('[data-remove-year]').length===3,'restore years without query');
const older=document.querySelector('#ftExtraYear');older.value='2009';const enter=new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true});older.dispatchEvent(enter);
ok(enter.defaultPrevented&&!!document.querySelector('[data-remove-year="2009"]'),'Enter adds arbitrary old year without form submit');document.querySelector('[data-remove-year="2009"]').click();
const realNow=Date.now;Date.now=()=>realNow()+300001;document.querySelector('#ftApply').click();
ok(qaCalls.length===beforeLimit+1,'expired cache queried again');await wait(()=>document.querySelectorAll('[data-toggle-year]').length===4);Date.now=realNow;
URL.createObjectURL=blob=>{window.qaExportBlob=blob;return 'blob:local-test';};HTMLAnchorElement.prototype.click=function(){window.qaExportName=this.download;};
document.querySelector('#ftYearExport').click();document.querySelector('.rn-export-submit').click();const yearsXml=await window.qaExportBlob.text();
ok((yearsXml.match(/<Row>/g)||[]).length===6&&yearsXml.includes('2023'),'export all year summaries');
document.querySelector('#ftExport').click();ok(document.querySelectorAll('.rn-export-grid input').length===9,'multi-year daily export columns');document.querySelector('.rn-export-submit').click();const daysXml=await window.qaExportBlob.text();
ok((daysXml.match(/<Row>/g)||[]).length===32&&daysXml.includes('2024'),'export all multi-year day rows');
URL.createObjectURL=originalUrl;HTMLAnchorElement.prototype.click=originalClick;
ok(qaErrors.length===0,'no runtime errors: '+qaErrors.join(';'));ok(document.documentElement.scrollWidth<=window.innerWidth+2,'no page horizontal overflow');
document.documentElement.setAttribute('data-qa','PASS '+checks);
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(String(e))})});}
});
</script></body></html>`;
const server=http.createServer((req,res)=>{
    if(req.url.startsWith('/api/')) {
        let data='';req.on('data',c=>data+=c);req.on('end',()=>{
            try{assert.equal(req.method,'PUT');assert(req.url.includes('storeName=FlightTrendSummaryYears'));assert.match(req.headers['content-type'],/application\/json/);const p=JSON.parse(data);requests.push(p);assert(Object.values(p).every(v=>v!==null));res.setHeader('Content-Type','application/json');res.end(JSON.stringify(p.P_MODE==='DETAIL'?details(p):summary(p)));}
            catch(e){errors.push(String(e));res.statusCode=500;res.end('{}');}
        });return;
    }
    if(req.url==='/results'){let data='';req.on('data',c=>data+=c);req.on('end',()=>{report=JSON.parse(data);res.end('OK');finish();});return;}
    if(req.url==='/ReportControls.js'||req.url==='/FlightTrendAnalysisFinished.js'){res.setHeader('Content-Type','application/javascript; charset=utf-8');res.end(fs.readFileSync(path.join(__dirname,'../prjApplication/ReportNew',req.url.slice(1))));return;}
    res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{
    await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
    const port=server.address().port;
    const child=cp.spawn(edge,['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'500,2200':'1600,2200'),'--virtual-time-budget=12000','--screenshot='+screenshot,'http://127.0.0.1:'+port],{windowsHide:true,stdio:['ignore','ignore','pipe']});
    let diagnostic=''; child.stderr.on('data',data=>{diagnostic=(diagnostic+data).slice(-2000);});
    let timer;const timed=new Promise((_,reject)=>{timer=setTimeout(()=>reject(new Error('Headless browser timed out')),45000);});
    try{
        const exited=new Promise((_,reject)=>{child.once('error',reject);child.once('exit',code=>{if(!report)reject(new Error('Browser exited '+code+' before test results. '+diagnostic));});});
        await Promise.race([completed,timed,exited]);
        assert.deepEqual(errors,[]);assert.deepEqual(report.errors,[]);assert(requests.some(p=>p.P_MODE==='DETAIL'));assert(requests.some(p=>p.P_YEARS==='2025,2024,2023'));assert(requests.length>=4);
        console.log('PASS:',report.checks,'real-browser UI checks;',requests.length,'local fixture API requests.');
        await new Promise(resolve=>{if(child.exitCode!==null)resolve();else{child.on('exit',resolve);setTimeout(resolve,10000);}});
        console.log('Screenshot:',screenshot);
    }finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
