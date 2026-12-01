'use strict';
// Exact page CSS/colgroups/header, synthetic rows and local HTTP; no flight APIs.
const fs=require('fs'),path=require('path'),http=require('http'),cp=require('child_process'),os=require('os'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/Day_Flights/DaylyFlight.aspx'),'utf8');
const block=source.match(/        \/\* BEGIN dayly route\/remark widths \*\/[\s\S]*?        \/\* END dayly route\/remark widths \*\/\r?\n/);
assert(block,'Dedicated route/remark CSS block exists');
const css=s=>[...s.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi)].map(m=>m[1]).join('\n');
const table=source.match(/<table id="grdSource"[\s\S]*?<\/table>/)[0].replace(/<%--[\s\S]*?--%>/g,'').replace(/<!--[\s\S]*?-->/g,'');
const head=table.slice(0,table.indexOf('<tbody>'));
const values=['','1','FPL','LD TEST/2026','VN-QA','HVN7203','VVNB','VVTS','261035','261035','261225','261040','261230','ALL/ATS/ROUTE/IN/AIP/Q2','W1/L644/L642','A321','B78X','PAX','GHI CHU DAI DE KIEM TRA DO RONG REMARK','HIDDEN'];
const row=()=>'<tr>'+values.map((v,i)=>'<td>'+(i===0?'<span>edit del move</span>':'<input type="text" value="'+v+'"'+(i>=8&&i<=12?' style="width:55px!important"':'')+'>')+'</td>').join('')+'</tr>';
function fixture(before,width){return '<!doctype html><meta charset="utf-8"><link rel="stylesheet" href="/bootstrap.css"><style>'+css(before?source.replace(block[0],''):source)+'\nbody{margin:0;padding:0;font-family:Arial}#frame{width:'+width+'px}#table-container{margin:0!important;min-height:120px!important;max-height:220px!important}</style><div id="frame"><div class="dayly-table-shell"><div id="table-container" class="row"><div class="table-responsive">'+head+'<tbody>'+row()+'</tbody></table></div></div></div></div>';}
let finish,fail,result;const done=new Promise((r,j)=>{finish=r;fail=j;});
const driver=String.raw`<!doctype html><meta charset="utf-8"><body><script>
(async()=>{let checks=0,measurements=[];function ok(v,m){if(!v)throw Error(m);checks++;}
async function frame(before,width){const f=document.createElement('iframe');f.width=2000;f.height=400;document.body.appendChild(f);await new Promise(r=>{f.onload=r;f.src='/fixture?before='+before+'&width='+width;});return f;}
function measure(f){const d=f.contentDocument,t=d.getElementById('grdSource'),h=t.tHead.rows[t.tHead.rows.length-1],b=t.tBodies[0].rows[0],filter=t.tHead.rows[0];const width=e=>e.getBoundingClientRect().width;return {route:width(b.cells[13]),remark:width(b.cells[18]),times:[8,9,10,11,12].map(i=>width(b.cells[i])),headRoute:width(h.cells[13]),headRemark:width(h.cells[18]),filterRoute:width(filter.cells[11]),filterRemark:width(filter.cells[16]),table:width(t),routeLabel:h.cells[13].textContent.trim(),remarkLabel:h.cells[18].textContent.trim(),routeInput:width(b.cells[13].firstElementChild),remarkInput:width(b.cells[18].firstElementChild),routeMax:f.contentWindow.getComputedStyle(b.cells[13]).maxWidth,remarkMax:f.contentWindow.getComputedStyle(b.cells[18]).maxWidth,font:f.contentWindow.getComputedStyle(b.cells[18]).fontSize,via:f.contentWindow.getComputedStyle(b.cells[19]).display};}
try{for(const size of [640,1024,1800]){const before=await frame(1,size),after=await frame(0,size),a=measure(before),b=measure(after);measurements.push({size,before:a,after:b});
ok(b.route<a.route,'ROUTE narrows at '+size);ok(b.remark>a.remark,'REMARK widens at '+size);
ok(b.routeMax==='80px'&&b.remarkMax==='180px','80/180 CSS configuration wins cascade at '+size);
ok(b.routeLabel==='ROUTE'&&b.remarkLabel==='REMARK','correct target columns at '+size);
ok(Math.abs(b.route-b.headRoute)<1&&Math.abs(b.remark-b.headRemark)<1,'header and data align at '+size);
ok(Math.abs(b.route-b.filterRoute)<1&&Math.abs(b.remark-b.filterRemark)<1,'filters align at '+size);
ok(b.routeInput<=b.route&&b.remarkInput<=b.remark,'inputs contained at '+size);
ok(b.times.every(n=>n>=54),'time columns still have room for six digits at '+size);
ok(Math.abs(a.table-b.table)<1,'table does not get wider at '+size);
ok(b.font===a.font&&b.via===a.via,'font and hidden VIA unchanged at '+size);
before.remove();after.remove();}
await fetch('/results',{method:'POST',body:JSON.stringify({checks,measurements})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,measurements,error:String(e.stack||e)})});}})();</script></body>`;
const server=http.createServer((req,res)=>{
 if(req.url==='/bootstrap.css'){res.setHeader('Content-Type','text/css');return res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/css/bootstrap.min.css')));}
 if(req.url.startsWith('/fixture?')){const u=new URL(req.url,'http://localhost');res.setHeader('Content-Type','text/html; charset=utf-8');return res.end(fixture(u.searchParams.get('before')==='1',Number(u.searchParams.get('width'))));}
 if(req.url==='/results'){let b='';req.on('data',c=>b+=c);req.on('end',()=>{result=JSON.parse(b);res.end('OK');finish();});return;}
 res.setHeader('Content-Type','text/html; charset=utf-8');res.end(driver);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const child=cp.spawn(process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+path.join(os.tmpdir(),'dayly-route-remark-'+Date.now()),'--window-size=2100,1200','http://127.0.0.1:'+server.address().port],{windowsHide:true,stdio:'ignore'});let timer;child.once('error',fail);
try{await Promise.race([done,new Promise((_,j)=>timer=setTimeout(()=>j(Error('browser timeout')),35000))]);if(result.error)console.log(JSON.stringify(result.measurements,null,2));assert(!result.error,result.error);console.log('PASS:',result.checks,'computed-style/layout checks at 640/1024/1800px; ROUTE narrower, REMARK wider under existing table distribution; no business API calls.');console.log(JSON.stringify(result.measurements.map(m=>({viewport:m.size,route:[m.before.route,m.after.route],remark:[m.before.remark,m.after.remark]}))));}finally{clearTimeout(timer);child.kill();server.close();}})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
