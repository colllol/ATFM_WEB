'use strict';
// Real browser, localhost fixture API only. Never sends a production write.
const http=require('http'),fs=require('fs'),path=require('path'),os=require('os'),cp=require('child_process'),assert=require('assert/strict');
const api=require('../prjApplication/Tool/ImportFlightCancel.js');
const root=path.resolve(__dirname,'..'),requests=[],errors=[],database=[];
const mobile=process.argv.includes('--mobile');
const profile=path.join(os.tmpdir(),'atfm-cancel-qa-'+Date.now());
const screenshot=path.join(os.tmpdir(),'atfm-cancel-qa-'+Date.now()+'.png');
let report,finish,importCounter=0,failSecond=false;
const complete=new Promise(r=>finish=r);
let section=fs.readFileSync(path.join(root,'prjApplication/Tool/ImportFlightCancel.aspx'),'utf8');
section=section.slice(section.indexOf('<section'),section.indexOf('</section>')+10).replace(/<%=[\s\S]*?%>/g,'QA_USER').replace(/<asp:Label[\s\S]*?<\/asp:Label>/g,'');
const html=String.raw`<!doctype html><html lang="vi"><head><meta charset="utf-8"><title>Cancelled flights local test</title>
<style>body{margin:18px;background:#f6f9fc}.btn{border:0;border-radius:4px;padding:9px 13px;background:#328cd2;color:white}.btn-success{background:#13a57c}</style>
<script>window.reportApiBase='/mock/';window.qaCalls=[];window.qaErrors=[];
window.addEventListener('error',e=>qaErrors.push(e.message));window.addEventListener('unhandledrejection',e=>qaErrors.push(String(e.reason)));
window.jQuery={ajax(o){qaCalls.push(JSON.parse(o.data));let ds=[],fs=[];const a={done(f){ds.push(f);return a;},fail(f){fs.push(f);return a;}};fetch(o.url,{method:o.method,headers:{'Content-Type':o.contentType},body:o.data}).then(r=>r.json()).then(r=>ds.forEach(f=>f(r))).catch(()=>fs.forEach(f=>f({},'error')));return a;}};
</script></head><body><form onsubmit="event.preventDefault();window.qaSubmitted=true">${section}</form>
<script src="/ImportFlightCancel.js"></script><script>
window.addEventListener('DOMContentLoaded',async()=>{
let checks=0;const el=id=>document.getElementById(id);
function ok(x,s){if(!x)throw new Error(s);checks++;}
function wait(fn){return new Promise((resolve,reject)=>{let i=0;function poll(){if(fn())return resolve();if(i++>220)return reject(new Error('Wait timeout'));setTimeout(poll,20);}poll();});}
function input(id,value){el(id).value=value;el(id).dispatchEvent(new Event('input',{bubbles:true}));}
function line(i,day='11/7/2026',to='SGN',time='800',remark=''){return [i,day,'HVN'+i,'HAN',to,time,'',remark].join('\t');}
function line7(i,day='11/7/2026',to='SGN',time='800',remark=''){return [i,day,'HVN'+i,'HAN',to,time,remark].join('\t');}
function checkDone(){return !el('btnPreview').disabled;}
try{
await wait(()=>el('fciOperators').children.length);
ok(el('btnImport').disabled,'save initially locked');
input('txtOper','hvn');input('txtViaText',line7(1)+'\n'+line7(2,undefined,''));
el('btnPreview').click();await wait(checkDone);
ok(qaCalls.filter(x=>x.P_MODE==='IMPORT'||x.P_MODE==='VALIDATE').length===0,'all client rows checked before API or save');
ok(el('fciPreviewRows').textContent.includes('TO_AIRP'),'empty TAB field reported');
const dates=['11/07/2026','11/7/2026','11-Jul-26','11-JUL-26'];
input('txtViaText','STT\tNgày bay\tSố hiệu chuyến bay\tSân bay đi\tSân bay đến\tGiờ cất cánh\tGhi chú\n'+dates.map((d,i)=>line7(i+1,d,undefined,undefined,i===0?'<img src=x onerror=alert(1)>':'')).join('\n')+'\n'+line7(4,'11-JUL-26'));
el('btnPreview').click();await wait(()=>checkDone()&&!el('btnImport').disabled);
await wait(()=>el('fciListMessage').textContent.includes('Tổng'));
ok(qaCalls.every(x=>x.P_MODE!=='IMPORT'),'preflight does not write');
ok(el('fciPreviewRows').rows.length===5,'all pasted rows previewed');
ok(el('fciPreviewRows').textContent.includes('VVNB')&&el('fciPreviewRows').textContent.includes('VVTS'),'IATA normalized from server');
ok(el('fciPreviewRows').textContent.includes('0800'),'zero padded time');
ok(!el('fciPreviewRows').querySelector('img'),'untrusted remark escaped');
ok(el('fciPreviewRows').querySelectorAll('[data-status=DUPLICATE]').length===1,'input duplicate skipped');
el('btnImport').click();el('btnImport').onclick();
ok(el('btnImport').disabled&&el('txtViaText').disabled,'save busy guard');
await wait(checkDone);await wait(()=>el('fciCancelRows').rows.length===4);
ok(el('fciPreviewRows').querySelectorAll('[data-status=SAVED]').length===4,'four confirmed saved');
ok(qaCalls.filter(x=>x.P_MODE==='IMPORT').length===1,'double click cannot duplicate send');
const imported=JSON.parse(qaCalls.find(x=>x.P_MODE==='IMPORT').P_ROWS_JSON);
ok(imported.every(r=>r.ETD_PERM===''),'seven-column API leaves ETD_PERM empty');
ok(imported[0].REMARK==='<img src=x onerror=alert(1)>','seventh column preserved as REMARK through save API');
ok(qaCalls.at(-1).P_MODE==='LIST'&&qaCalls.at(-1).P_OPER==='HVN'&&qaCalls.at(-1).P_DATE==='2026-07-11','reload exact cancellation date and OPER');
ok(el('fciPrev').disabled&&el('fciNext').disabled,'pagination state correct');
el('btnPreview').click();await wait(checkDone);
ok(el('btnImport').disabled&&el('fciPreviewRows').querySelectorAll('[data-status=DUPLICATE]').length===5,'DB duplicates all skipped');
await wait(()=>el('fciPrev'));
ok(el('fciPrev').disabled,'busy cycle preserves disabled pager');
input('txtViaText',line(8));el('btnPreview').click();await wait(()=>checkDone()&&!el('btnImport').disabled);
input('txtViaText',line(9));ok(el('btnImport').disabled,'edit invalidates prepared data');
const enter=new KeyboardEvent('keydown',{key:'Enter',bubbles:true,cancelable:true});el('txtOper').dispatchEvent(enter);ok(enter.defaultPrevented&&!window.qaSubmitted,'Enter does not post WebForms');
// Server-side validation rejects an unknown code without enabling import.
input('txtViaText',line(10,undefined,'ZZZZ'));el('btnPreview').click();await wait(checkDone);
ok(el('btnImport').disabled&&el('fciPreviewRows').textContent.includes('M_AERO'),'master validation failures displayed per row');
// Committed second chunk loses its response. Never retry or mark it saved.
await fetch('/configure-failure',{method:'POST'});
input('txtViaText',Array.from({length:26},(_,i)=>line(100+i,'12/7/2026')).join('\n'));
el('btnPreview').click();await wait(()=>checkDone()&&!el('btnImport').disabled);
const before=qaCalls.filter(x=>x.P_MODE==='IMPORT').length;
el('btnImport').click();await wait(checkDone);await wait(()=>el('fciListMessage').textContent.includes('Tổng'));
ok(qaCalls.filter(x=>x.P_MODE==='IMPORT').length===before+2,'stop on unknown response, no automatic retry');
ok(el('fciPreviewRows').querySelectorAll('[data-status=SAVED]').length>0,'earlier committed group kept');
ok(el('fciPreviewRows').querySelectorAll('[data-status=UNKNOWN]').length>0,'lost response marked unknown');
ok(el('fciPreviewRows').querySelectorAll('[data-status=NOT_SAVED]').length>0,'later groups not sent');
ok(el('btnImport').disabled,'cannot resubmit without fresh preflight');
ok(qaErrors.length===0,'no runtime errors '+qaErrors.join(';'));
ok(document.documentElement.scrollWidth<=innerWidth+2,'table scrolls internally, not page');
// Fresh preflight after lost response finds actual DB rows and enables only remaining rows.
el('btnPreview').click();await wait(()=>checkDone()&&!el('btnImport').disabled);
ok(el('fciPreviewRows').querySelectorAll('[data-status=DUPLICATE]').length===20,'manual recheck detects committed-but-unknown rows');
el('btnImport').click();await wait(checkDone);await wait(()=>el('fciCancelRows').rows.length===26);
ok(el('fciPreviewRows').querySelectorAll('[data-status=SAVED]').length===6,'manual retry saves only remaining rows');
// A stale LIST response must not overwrite a newly edited OPER.
input('txtOper','HVN');el('fciListDate').value='2026-07-11';el('btnReloadCancel').click();input('txtOper','VJC');
await new Promise(r=>setTimeout(r,180));ok(el('fciCancelRows').rows.length===0,'stale list discarded on filter edit');
input('txtOper','HVN');el('fciListDate').value='2026-07-12';el('btnReloadCancel').click();await wait(()=>el('fciCancelRows').rows.length===26);
document.documentElement.setAttribute('data-qa','PASS '+checks);
await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(String(e.stack||e))})});}
});</script></body></html>`;
function normalized(r,status,id,message){return {...r,ROW_NO:r.ROW_NO,STATUS:status,MESSAGE:message||'',ID:id||null,FLIGHTDATE_ISO:r.FLIGHTDATE,FLIGHTDATE:api.parseDate(r.FLIGHTDATE,true).canonical,FROM_AIRP:r.FROM_AIRP==='HAN'?'VVNB':r.FROM_AIRP,TO_AIRP:r.TO_AIRP==='SGN'?'VVTS':r.TO_AIRP};}
function key(r){return [r.FLIGHTDATE_ISO||r.FLIGHTDATE,r.CALLSIGN,r.FROM_AIRP,r.TO_AIRP].join('|');}
const server=http.createServer((req,res)=>{
    if(req.url==='/ImportFlightCancel.js'){res.setHeader('Content-Type','application/javascript; charset=utf-8');res.end(fs.readFileSync(path.join(root,'prjApplication/Tool/ImportFlightCancel.js')));return;}
    if(req.url==='/configure-failure'){failSecond=true;importCounter=0;res.end('OK');return;}
    if(req.url==='/results'){let s='';req.on('data',c=>s+=c);req.on('end',()=>{report=JSON.parse(s);res.end('OK');finish();});return;}
    if(req.url.startsWith('/mock/')){
        let s='';req.on('data',c=>s+=c);req.on('end',()=>{
            try{
                assert.equal(req.method,'PUT');assert(req.url.endsWith('storeName=ImportFlightCancelSafe'));assert.match(req.headers['content-type'],/application\/json/);
                const p=JSON.parse(s);requests.push(p);assert(Object.values(p).every(v=>v!==null));
                const rows=JSON.parse(p.P_ROWS_JSON);assert(rows.length<=10&&Buffer.byteLength(p.P_ROWS_JSON)<=3500);
                let list=[];
                if(p.P_MODE==='LOOKUPS')list=[{OPER_ID:'HVN'},{OPER_ID:'VJC'}];
                else if(p.P_MODE==='LIST')list=database.filter(r=>r.FLIGHTDATE_ISO===p.P_DATE&&r.OPER_ID===p.P_OPER).map((r,i,all)=>({...r,ROW_NO:i+1,STATUS:'EXISTING',TOTAL_ROWS:all.length}));
                else{
                    if(p.P_MODE==='IMPORT')importCounter++;
                    const seen=new Set();
                    list=rows.map(r=>{const n=normalized(r,'READY');if(n.TO_AIRP==='ZZZZ')return {...n,STATUS:'INVALID',MESSAGE:'TO_AIRP not in M_AERO'};
                        const k=key(n),existing=database.find(d=>key(d)===k),dup=!!existing||seen.has(k);seen.add(k);
                        if(dup)return {...n,STATUS:'DUPLICATE',ID:existing&&existing.ID,MESSAGE:'Da ton tai'};
                        if(p.P_MODE==='IMPORT'){n.STATUS='SAVED';n.ID=database.length+1;database.push(n);}return n;});
                }
                if(p.P_MODE==='IMPORT'&&failSecond&&importCounter===2){failSecond=false;res.end('INVALID RESPONSE AFTER SIMULATED COMMIT');return;}
                res.setHeader('Content-Type','application/json; charset=utf-8');setTimeout(()=>res.end(JSON.stringify({Code:'00',ListValue:list})),p.P_MODE==='LIST'?100:10);
            }catch(e){errors.push(String(e));res.statusCode=500;res.end('{}');}
        });return;
    }
    res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{
    await new Promise(r=>server.listen(0,'127.0.0.1',r));
    const child=cp.spawn('C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',[
        '--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,
        '--window-size='+(mobile?'500,2000':'1400,2000'),'--virtual-time-budget=14000','--screenshot='+screenshot,'http://127.0.0.1:'+server.address().port
    ],{windowsHide:true,stdio:['ignore','ignore','pipe']});
    let diagnostic='';child.stderr.on('data',d=>diagnostic=(diagnostic+d).slice(-2000));
    let timer;const timeout=new Promise((_,reject)=>{timer=setTimeout(()=>reject(new Error('Browser timeout '+diagnostic)),45000);});
    const exited=new Promise((_,reject)=>{child.once('error',reject);child.once('exit',code=>{if(!report)reject(new Error('Browser exited '+code+' without result. '+diagnostic));});});
    try{await Promise.race([complete,timeout,exited]);assert.deepEqual(errors,[]);assert.deepEqual(report.errors,[]);assert.equal(database.length,30);
        console.log('PASS:',report.checks,'real-browser checks;',requests.length,'local fixture requests.');
        await new Promise(r=>{if(child.exitCode!==null)return r();child.on('exit',r);setTimeout(r,6000);});console.log('Screenshot:',screenshot);
    }finally{clearTimeout(timer);child.kill();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
