'use strict';
// Real ASPX CSS/colgroup/header/scroll handlers with synthetic rows only; no API or Oracle.
const fs = require('fs'), path = require('path'), os = require('os'), http = require('http');
const cp = require('child_process'), assert = require('assert/strict'), vm = require('vm');
const root = path.resolve(__dirname, '..'), mobile = process.argv.includes('--mobile'), compact = process.argv.includes('--compact');
const source = fs.readFileSync(path.join(root, 'prjApplication/Permission/SearchExtension.aspx'), 'utf8');
const styles = Array.from(source.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi), m => m[1]).join('\n');
const start = source.indexOf('  <div class="search-extension-table-shell">'), end = source.indexOf('  <script src=', start);
const markup = source.slice(start, end);
const a = source.indexOf('           function initializeSearchExtensionScrollControls()');
const scroll = source.slice(a, source.indexOf('           $(document).ready(function ()', a));
new vm.Script(scroll);
const percent = [...markup.matchAll(/<col style="width: ([\d.]+)%"/g)].map(m => Number(m[1]));
assert.equal(percent.length, 18); assert.equal(Math.round(percent.reduce((x, y) => x + y, 0) * 100), 10000);
assert.equal(percent[17], 14.8);
const profile = path.join(os.tmpdir(), 'atfm-search-layout-' + Date.now());
let result, finish; const done = new Promise(r => { finish = r; });
const html = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="stylesheet" href="/bootstrap.css"><style>${styles}
body{margin:0;font:12px Arial;background:#fff}*{box-sizing:border-box}aside{position:fixed;left:0;top:0;bottom:0;width:64px;background:#eaf3fa}main{margin-left:64px;padding:16px}h3{font-size:22px;color:#337ab7}p{color:#657c8c}</style></head><body><aside></aside><main><h3>Flights Permission » Search Permission</h3><p>Compact columns · Full Remark content</p>${markup}</main>
<script>
var errors=[];addEventListener('error',e=>errors.push(e.message));addEventListener('unhandledrejection',e=>errors.push(String(e.reason)));
${scroll}
(async()=>{let checks=0;const ok=(v,s)=>{if(!v)throw Error(s);checks++;};const sleep=ms=>new Promise(r=>setTimeout(r,ms));
try{
 const table=document.getElementById('tblSource'),wrapper=document.getElementById('searchExtensionTableScroll');
 const values=['1000','LD 17724/W/BQF/2025','26-12-2025','1234567','24','01-01-2026->31-12-2026','VNC919','VVNB','VVTS','OPEN','OPEN','LD','SC','VNC','TRN','P208','ALL/ATS/ROUTE/IN/AIP/R474/W1','THEO DOI KHB HANG - Nội dung Remark dài cần đọc đầy đủ, không bị mất cột hoặc cắt chữ.'];
 function addRow(fields){const row=table.tBodies[0].insertRow();fields.forEach((v,i)=>{const td=row.insertCell();if([1,3,4,5].includes(i))td.style.whiteSpace='nowrap';if(i===1){const link=document.createElement('a');link.href='#';link.className='js-view-permission';link.textContent=v;td.appendChild(link);}else td.textContent=v;});return row;}
 addRow(values);addRow(values.map((v,i)=>i===17?'REMARK_WITHOUT_SPACES_'.repeat(15):i===16?'W1/R474/Q1/W15\\nR471':i===9?'0630':i===10?'0900':v));
 initializeSearchExtensionScrollControls();
 const labels=table.tHead.rows[0].cells,row=table.tBodies[0].rows[0];
 ok(labels.length===18&&row.cells.length===18,'same18 columns and row order');
 ok(table.querySelectorAll('colgroup col').length===18&&getComputedStyle(table).tableLayout==='fixed','fixed responsive colgroup');
 ok(getComputedStyle(table).fontSize==='12px','original font size retained');
 const expected=['Callsign','From','To','Etd','Eta','Type','Flight type','Oper','Purpose','Craft'];
 expected.forEach((label,i)=>ok(labels[i+6].textContent===label,'unchanged header '+label));
 const tableWidth=table.getBoundingClientRect().width;
 for(const [i,max] of [[6,110],[7,85],[8,85],[9,80],[10,80],[11,80],[15,100]]){
  if(innerWidth>=1100)ok(labels[i].getBoundingClientRect().width<max,'compact width '+labels[i].textContent);
 }
 ok(Math.abs(labels[17].getBoundingClientRect().width/tableWidth-.148)<.003,'Remark takes14.8 percent');
 ok(labels[17].getBoundingClientRect().width>labels[6].getBoundingClientRect().width*2.3,'Remark significantly wider than code columns');
 ok([3,6,7,8,9,10,11,12,13,14,15].every(i=>{const range=document.createRange();range.selectNodeContents(row.cells[i]);return range.getClientRects().length===1;}),'short codes, OPEN and seven-day pattern stay on one line');
 ok(getComputedStyle(row.cells[17]).whiteSpace==='pre-wrap'&&getComputedStyle(row.cells[17]).overflowWrap==='anywhere','Remark wraps, including unbroken text');
 ok(row.cells[17].textContent===values[17],'full Remark text retained');
 ok(row.cells[5].getAttribute('style').includes('nowrap')&&getComputedStyle(row.cells[5]).whiteSpace==='normal','old inline nowrap no longer expands date columns');
 ok(Array.from(table.tBodies[0].rows).every(r=>Array.from(r.cells).every(c=>c.scrollWidth<=c.clientWidth+2)),'no text spills into neighboring columns');
 let opened=0;row.querySelector('a').addEventListener('click',e=>{e.preventDefault();opened++;});row.querySelector('a').click();ok(opened===1,'permission link remains clickable');
 const left=document.getElementById('searchExtensionScrollLeft'),right=document.getElementById('searchExtensionScrollRight');
 if(innerWidth>=1100){
  ok(tableWidth<=wrapper.clientWidth+1&&wrapper.scrollWidth<=wrapper.clientWidth+1,'all18 columns fit desktop content width');
  ok(left.disabled&&right.disabled&&getComputedStyle(left).visibility==='hidden'&&getComputedStyle(right).visibility==='hidden','unneeded arrows do not cover Remark');
 }else{
  ok(wrapper.scrollWidth>wrapper.clientWidth&&getComputedStyle(wrapper).overflowX==='auto','small screens scroll inside wrapper');
  ok(!right.disabled&&getComputedStyle(right).visibility==='visible','right arrow available for small screens');
  right.click();await sleep(700);ok(wrapper.scrollLeft>0,'existing horizontal navigation still works');
  wrapper.scrollLeft=wrapper.scrollWidth;wrapper.dispatchEvent(new Event('scroll'));await sleep(100);
  ok(right.disabled&&!left.disabled&&getComputedStyle(left).visibility==='visible','arrows reflect scroll boundaries');
 }
 ok(document.documentElement.scrollWidth<=innerWidth+2,'page itself has no horizontal overflow');
 ok(errors.length===0,'no JavaScript errors');
 await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors,tableWidth,available:wrapper.clientWidth,remarkWidth:labels[17].getBoundingClientRect().width,screenshot:'${profile.replace(/\\/g, '\\\\')}.png'})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,errors:errors.concat(e.stack)})});}})();
</script></body></html>`;
for (const m of html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)) new vm.Script(m[1]);
const server = http.createServer((req, res) => {
    if (req.url === '/bootstrap.css') { res.setHeader('Content-Type', 'text/css'); res.end(fs.readFileSync(path.join(root, 'prjApplication/Style/assets/css/bootstrap.min.css'))); return; }
    if (req.url === '/results') { let body = ''; req.on('data', c => { body += c; }); req.on('end', () => { result = JSON.parse(body); res.end('OK'); finish(); }); return; }
    res.setHeader('Content-Type', 'text/html; charset=utf-8'); res.end(html);
});
(async () => {
    await new Promise(r => server.listen(0, '127.0.0.1', r));
    const child = cp.spawn(process.env.BROWSER_EXECUTABLE || 'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',
        ['--headless=new', '--disable-gpu', '--no-first-run', '--disable-background-networking', '--disable-extensions', '--user-data-dir=' + profile,
            '--window-size=' + (mobile ? '500,1000' : compact ? '1200,1000' : '1600,1000'), '--virtual-time-budget=12000', '--screenshot=' + profile + '.png', 'http://127.0.0.1:' + server.address().port + '/'],
        { windowsHide: true, stdio: ['ignore', 'ignore', 'pipe'] });
    let diagnostic = ''; child.stderr.on('data', d => { diagnostic = (diagnostic + d).slice(-1500); });
    const timer = setTimeout(() => { result = { errors: ['timeout ' + diagnostic] }; finish(); }, 45000);
    child.once('error', e => { result = { errors: [String(e)] }; finish(); });
    child.once('exit', c => { if (!result) { result = { errors: ['browser exited ' + c + ' ' + diagnostic] }; finish(); } });
    try {
        await done; clearTimeout(timer); assert.deepEqual(result.errors, []);
        await new Promise(r => { if (child.exitCode !== null) return r(); child.once('exit', r); setTimeout(r, 5000); });
        console.log(JSON.stringify({ mode: mobile ? 'mobile' : compact ? 'compact desktop' : 'desktop', ...result }));
    } finally { child.kill(); server.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
