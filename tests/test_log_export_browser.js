'use strict';
// Chrome + real page/jQuery; localhost synthetic API only. No actual Oracle requests.
const fs=require('fs'),path=require('path'),os=require('os'),http=require('http'),cp=require('child_process'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),mobile=process.argv.includes('--mobile');
const source=fs.readFileSync(path.join(root,'prjApplication/Common/Log_Export.aspx'),'utf8');
const script=source.match(/<script>([\s\S]*?)<\/script>/)[1];
new (require('vm').Script)(script);
let markup=source.replace(/<%@[^]*?%>/g,'').replace(/<%--[^]*?--%>/g,'').replace(/<%=.*?%>/g,'/fixture/').replace(/<\/?asp:Content\b[^>]*>/g,'');
const requests=[],profile=path.join(os.tmpdir(),'atfm-log-export-'+Date.now()),screenshot=profile+'.png';
let result,finish;
const done=new Promise(r=>finish=r);
const records=Array.from({length:123},(_,i)=>({NAME:'LOG_'+String(i).padStart(3,'0'),SQLCODE:i%2?'0':'-20001',ERR:'record '+i+' needle'}));
records[0].NAME='<img src=x onerror="window.xss=true">';records[0].ERR='=HYPERLINK("bad")\n<script>bad<\/script>';
function response(p){
    const name=p.P_NAME;
    let data=records.filter(r=>[['NAME',p.P_NAME],['SQLCODE',p.P_SQLCODE],['ERR',p.P_CONTENT]].every(([key,term])=>!term||r[key].toUpperCase().includes(term.toUpperCase())));
    if(['FAST','SLOW'].includes(name))data=[{NAME:name,SQLCODE:'0',ERR:name}];
    if(['GROW','EXPORTFAIL'].includes(name))data=records;
    if(name==='CAP')data=Array.from({length:20001},()=>({NAME:'CAP',SQLCODE:'0',ERR:'cap'}));
    const total=data.length,page=p.P_MODE==='EXPORT'?1:Math.min(p.P_PAGE_INDEX,Math.max(1,Math.ceil(total/p.P_PAGE_SIZE)));
    const limited=p.P_MODE==='EXPORT'&&(total>20000||name==='GROW');
    const common={TOTAL_COUNT:name==='GROW'&&p.P_MODE==='EXPORT'?20001:total,PAGE_INDEX:page,PAGE_SIZE:p.P_PAGE_SIZE,RESULT_STATUS:limited?'LIMIT':'OK'};
    const start=p.P_MODE==='EXPORT'?0:(page-1)*p.P_PAGE_SIZE;
    const rows=limited?[]:p.P_MODE==='EXPORT'?data:data.slice(start,start+p.P_PAGE_SIZE);
    return {Code:'00',ListValue:rows.length?rows.map((r,i)=>({...common,...r,ROW_KIND:'DATA',LOG_ROWID:'ROW'+(start+i),RNUM:start+i+1})):[{...common,ROW_KIND:'META'}]};
}
const qa=String.raw`
addEventListener('DOMContentLoaded',async()=>{let checks=0;
const el=id=>document.getElementById(id),sleep=ms=>new Promise(r=>setTimeout(r,ms));
const ok=(v,s)=>{if(!v)throw Error(s);checks++;};
async function wait(fn){for(let i=0;i<500;i++){if(fn())return;await sleep(10);}throw Error('wait timeout: '+el('logStatus').textContent);}
const rows=()=>el('logRows').querySelectorAll('tr');
const loaded=()=>el('logTable').getAttribute('aria-busy')==='false';
async function search(name='',code='',content=''){el('logName').value=name;el('logSqlCode').value=code;el('logContent').value=content;el('logSearch').click();await wait(loaded);}
try{
 await wait(()=>loaded()&&!el('logExport').disabled);
 ok(rows().length===50&&el('logSummary').textContent.includes('123'),'initial server page 50/123');
 ok(!window.xss&&!document.querySelector('#logRows img,#logRows script'),'log text escaped, no XSS');
 ok(!document.querySelector('#logExportApp [id*=Delete],#logExportApp [id*=delete]'),'no Delete button');
 el('logNext').click();await wait(loaded);ok(rows()[0].cells[0].textContent==='51','page2 numbering 51');
 el('logPageSize').value='25';el('logPageSize').dispatchEvent(new Event('change'));await wait(loaded);
 ok(rows().length===25&&rows()[0].cells[0].textContent==='1','page size resets to page1');
 el('logPageNumber').value='5';el('logGo').click();await wait(loaded);ok(rows().length===23&&rows()[0].cells[0].textContent==='101','go to last page');
 el('logPageNumber').value='6';el('logGo').click();ok(el('logStatus').textContent.includes('1 đến 5'),'invalid page rejected');
 el('logName').value='LOG_0';el('logSqlCode').value='-20001';el('logContent').value='needle';
 const enter=new KeyboardEvent('keydown',{keyCode:13,bubbles:true,cancelable:true});el('logContent').dispatchEvent(enter);await wait(loaded);
 ok(enter.defaultPrevented&&!window.submitted&&rows().length===25&&el('logSummary').textContent.includes('49'),'AND contains, Enter no postback');
 el('logNext').click();await wait(loaded);ok(rows().length===24,'filter retained on pagination');
 el('logClear').click();await wait(loaded);ok(el('logName').value===''&&el('logContent').value===''&&el('logSummary').textContent.includes('123'),'clear only resets filters');
 el('logName').value='not yet submitted';el('logExport').click();el('logExport').click();
 ok(el('logSearch').disabled&&el('logPageSize').disabled,'export locks controls');
 await wait(()=>!el('logSearch').disabled);await wait(()=>window.downloads.length===1);
 ok(/\.xls$/.test(downloads[0])&&!/zip/i.test(downloads[0]),'one Excel file, not zip');
 const excel=await blobs[0].text(),dom=new DOMParser().parseFromString(excel,'text/html');
 ok(dom.querySelectorAll('tbody tr').length===123,'export all applied results, not25/page or draft filter');
 ok(!dom.querySelector('img,script')&&dom.querySelector('tbody tr').cells[3].textContent.startsWith("'=HYPERLINK"),'Excel escaped and formula guarded');
 ok(dom.querySelectorAll('tbody tr')[1].cells[2].getAttribute('style').includes('mso-number-format'),'Excel codes as text');
 await search('NOT FOUND');ok(el('logExport').disabled&&el('logSummary').textContent.includes('0–0 / 0'),'empty cursor metadata');
 await search('FAIL');ok(el('logStatus').classList.contains('log-error')&&el('logExport').disabled,'API error clears stale rows');
 await search('HTTP');ok(el('logStatus').textContent.includes('HTTP 500'),'HTTP error visible');
 el('logName').value='SLOW';el('logSearch').click();await sleep(30);el('logName').value='FAST';el('logSearch').click();await wait(loaded);await sleep(350);
 ok(rows().length===1&&rows()[0].cells[1].textContent==='FAST','older/aborted response cannot overwrite latest');
 await search('CAP');el('logExport').click();ok(el('logStatus').textContent.includes('20.000')&&downloads.length===1,'cap warns and creates no partial file');
 await search('GROW');el('logExport').click();await wait(()=>!el('logSearch').disabled);
 ok(downloads.length===1&&el('logStatus').textContent.includes('vượt giới hạn'),'data grew after LIST: server export limit rejects without partial file');
 await search('EXPORTFAIL');el('logExport').click();await wait(()=>!el('logSearch').disabled);
 ok(downloads.length===1&&el('logStatus').textContent.includes('fixture failure')&&!el('logExport').disabled,'Export error releases lock, no file');
 await search('');
 const api=window.LogExportPage;
 const meta={TOTAL_COUNT:0,PAGE_INDEX:1,PAGE_SIZE:25,ROW_KIND:'META',RESULT_STATUS:'OK'};
 ok(api.parseResponse({Code:'00',ListValue:JSON.stringify([meta])},'LIST',25).total===0,'JSON string ListValue supported');
 let rejected=0;for(const bad of [{Code:'-99'}, {Code:'00',ListValue:[]}, {Code:'00',ListValue:[{...meta,TOTAL_COUNT:3}]}, {Code:'00',ListValue:[{...meta,PAGE_SIZE:50}]}]){try{api.parseResponse(bad,'LIST',25);}catch(e){rejected++;}}
 ok(rejected===4,'malformed metadata fails closed');
 const lower={};Object.keys(meta).forEach(k=>lower[k.toLowerCase()]=meta[k]);
 ok(api.parseResponse({Code:0,ListValue:[lower]},'LIST',25).total===0,'lowercase column aliases supported');
 ok(document.documentElement.scrollWidth<=innerWidth+2,'responsive horizontal scrolling stays inside table');
 ok(qaErrors.length===0,'no JS errors: '+qaErrors.join(';'));
 await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors,downloads})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:qaErrors.concat(e.stack)})});}
});`;
const html='<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'+
 '<style>body{margin:18px;font:13px Arial;background:#fbfdff}*{box-sizing:border-box}</style><script>window.qaErrors=[];window.downloads=[];window.blobs=[];addEventListener("error",e=>qaErrors.push(e.message));addEventListener("unhandledrejection",e=>qaErrors.push(String(e.reason)));URL.createObjectURL=b=>{blobs.push(b);return "blob:fixture"};URL.revokeObjectURL=()=>{};HTMLAnchorElement.prototype.click=function(){downloads.push(this.download)};</script><script src="/jquery.js"></script></head><body><form onsubmit="event.preventDefault();window.submitted=true">'+markup+'</form><script>'+qa+'</script></body></html>';
const server=http.createServer((req,res)=>{
 if(req.url==='/jquery.js'){res.setHeader('Content-Type','application/javascript');res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/js/jquery-2.1.4.min.js')));return;}
 if(req.url==='/'){res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);return;}
 if(req.url==='/results'){let s='';req.on('data',c=>s+=c);req.on('end',()=>{result=JSON.parse(s);res.end('OK');finish();});return;}
 if(req.url.startsWith('/fixture/api/ApiExtension/ExcuteTable?')){
  let s='';req.on('data',c=>s+=c);req.on('end',()=>{
   const p=JSON.parse(s);requests.push({method:req.method,url:req.url,p});
   assert.equal(req.method,'PUT');assert.equal(Object.keys(p).length,6);assert.ok(Object.values(p).every(v=>v!==null));
   const target=new URL(req.url,'http://127.0.0.1');
   assert.equal(target.searchParams.get('packageName'),'PKG_LOG');assert.equal(target.searchParams.get('storeName'),'sp_getAllExport_New');
   res.setHeader('Content-Type','application/json');
   if(p.P_NAME==='HTTP'){res.statusCode=500;res.end('{}');return;}
   const data=p.P_NAME==='FAIL'||(p.P_NAME==='EXPORTFAIL'&&p.P_MODE==='EXPORT')?{Code:'-99',Message:'fixture failure'}:response(p);
   setTimeout(()=>res.end(JSON.stringify(data)),p.P_NAME==='SLOW'?250:p.P_MODE==='EXPORT'?150:15);
  });return;
 }
 res.statusCode=404;res.end('not found');
});
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const exe=process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe';
 const browser=cp.spawn(exe,['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size='+(mobile?'500,1200':'1400,1200'),'--virtual-time-budget=12000','--screenshot='+screenshot,'http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:['ignore','ignore','pipe']});
 let diagnostic='';browser.stderr.on('data',d=>diagnostic=(diagnostic+d).slice(-2200));
 browser.on('error',e=>{result={errors:[e.message]};finish();});
 browser.on('exit',code=>{if(!result){result={errors:['browser exited '+code+'; '+diagnostic],requests};finish();}});
 const timer=setTimeout(()=>{result={errors:['browser timed out; '+diagnostic],requests};finish();},45000);
 try{await done;clearTimeout(timer);assert.deepEqual(result.errors,[]);assert.equal(requests.filter(x=>x.p.P_MODE==='EXPORT').length,3);assert.ok(requests.every(x=>!x.url.includes('Delete')));
  await new Promise(r=>{if(browser.exitCode!==null)return r();browser.once('exit',r);setTimeout(r,6000);});
  console.log(JSON.stringify({mode:mobile?'mobile':'desktop',...result,requests:requests.length,screenshot}));}
 finally{browser.kill();server.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
