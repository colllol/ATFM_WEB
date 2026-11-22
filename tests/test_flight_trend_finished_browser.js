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
    const c = api.comparison(p.P_FROM_DATE, p.P_TO_DATE, p.P_COMPARE);
    const meta = { FROM_DATE:p.P_FROM_DATE, TO_DATE:p.P_TO_DATE, COMPARE_FROM:c.from, COMPARE_TO:c.to,
        UTC_TODAY:'2026-11-22', PERIOD:p.P_PERIOD, COMPARE:p.P_COMPARE, AIRPORT:p.P_AIRPORT, OPER:p.P_OPER, PERMTYPE:p.P_PERMTYPE };
    const rows = Object.entries(meta).map(([k,v]) => ({ROW_KIND:'META',ITEM_KEY:k,ITEM_VALUE:v}));
    for(const [side,from,to] of [['CURRENT',p.P_FROM_DATE,p.P_TO_DATE],['COMPARE',c.from,c.to]]) {
        let total=0;
        for(let i=0,s=from;s<=to;s=day(from,++i)) {
            const n= Math.round((side==='CURRENT'?1420:1300)+Math.sin(i*0.9)*180+i*3);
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
window.reportApiBase='/api/';window.jQuery={ajax:function(o){const done=[],fail=[],abort=new AbortController();const result={done(fn){done.push(fn);return result;},fail(fn){fail.push(fn);return result;},abort(){abort.abort();}};fetch(o.url,{method:o.method,headers:{'Content-Type':o.contentType},body:o.data,signal:abort.signal}).then(r=>r.json()).then(r=>done.forEach(fn=>fn(r))).catch(e=>fail.forEach(fn=>fn({},e.name==='AbortError'?'abort':'error')));return result;}};
</script></head><body><section class="rn-app" data-report-view="trend-finished"></section>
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
ok(qaErrors.length===0,'no runtime errors: '+qaErrors.join(';'));ok(document.documentElement.scrollWidth<=window.innerWidth+2,'no page horizontal overflow');
document.documentElement.setAttribute('data-qa','PASS '+checks);
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(String(e))})});}
});
</script></body></html>`;
const server=http.createServer((req,res)=>{
    if(req.url.startsWith('/api/')) {
        let data='';req.on('data',c=>data+=c);req.on('end',()=>{
            try{assert.equal(req.method,'PUT');assert.match(req.headers['content-type'],/application\/json/);const p=JSON.parse(data);requests.push(p);assert(Object.values(p).every(v=>v!==null));res.setHeader('Content-Type','application/json');res.end(JSON.stringify(p.P_MODE==='DETAIL'?details(p):summary(p)));}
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
    const child=cp.spawn(edge,['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'430,1800':'1600,1800'),'--virtual-time-budget=12000','--screenshot='+screenshot,'http://127.0.0.1:'+port],{windowsHide:true,stdio:['ignore','ignore','pipe']});
    let diagnostic=''; child.stderr.on('data',data=>{diagnostic=(diagnostic+data).slice(-2000);});
    let timer;const timed=new Promise((_,reject)=>{timer=setTimeout(()=>reject(new Error('Headless browser timed out')),45000);});
    try{
        const exited=new Promise((_,reject)=>{child.once('error',reject);child.once('exit',code=>{if(!report)reject(new Error('Browser exited '+code+' before test results. '+diagnostic));});});
        await Promise.race([completed,timed,exited]);
        assert.deepEqual(errors,[]);assert.deepEqual(report.errors,[]);assert(requests.some(p=>p.P_MODE==='DETAIL'));assert(requests.length>=4);
        console.log('PASS:',report.checks,'real-browser UI checks;',requests.length,'local fixture API requests.');
        await new Promise(resolve=>{if(child.exitCode!==null)resolve();else{child.on('exit',resolve);setTimeout(resolve,10000);}});
        console.log('Screenshot:',screenshot);
    }finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
