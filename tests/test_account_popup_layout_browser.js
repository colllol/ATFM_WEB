'use strict';
// Real Master CSS and popup handlers, synthetic users/links, localhost assets only.
const fs=require('fs'),path=require('path'),cp=require('child_process'),http=require('http');
const os=require('os'),assert=require('assert/strict'),vm=require('vm');
const root=path.resolve(__dirname,'..'),master='prjApplication/Masters/ATFM_New.Master';
const source=fs.readFileSync(path.join(root,master),'utf8').replace(/\r\n/g,'\n');
const before=cp.execFileSync('git',['show','3ac9c73:'+master],{cwd:root,encoding:'utf8'}).replace(/\r\n/g,'\n');
const begin=source.indexOf('        /* BEGIN compact account popup:'),end=source.indexOf('        /* END compact account popup. */',begin)+'        /* END compact account popup. */'.length;
assert(begin>0&&end>begin);
const oldStart=before.indexOf('        #navbar.atfm-header .atfm-user-panel {');
const oldEnd=before.indexOf('\n\n        @media (max-width: 767px)',oldStart);
assert.equal(source.slice(0,begin)+before.slice(oldStart,oldEnd)+source.slice(end),before,'Only the account CSS block changed; all markup, JS, server controls and handlers are unchanged');
const css=s=>Array.from(s.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi),m=>m[1]).join('\n');
function handler(name){const a=source.indexOf('                function '+name+'('),b=source.indexOf('\n                }',a)+18;assert(a>0&&b>a);return source.slice(a,b);}
const scripts=handler('closeHeaderPopups')+'\n'+handler('initializeHeaderPopups');new vm.Script(scripts);
const copy=fs.readFileSync(path.join(root,'Deploy_Patches/20261127_AccountPopup_Compact_CSS_Copy.txt'),'utf8').replace(/\r\n/g,'\n');
assert(copy.endsWith(source.slice(begin,end)+'\n'),'TXT block is the exact tested CSS');
function fixture(isBefore){return `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="stylesheet" href="/bootstrap.css"><link rel="stylesheet" href="/ace.css"><link rel="stylesheet" href="/fa.css"><style>${css(isBefore?before:source)} body{margin:0}#navbar{position:relative}#outside{padding:14px;margin-top:350px}</style>
<div id="navbar" class="navbar atfm-header"><div class="navbar-container"><div class="navbar-buttons"><ul class="nav ace-nav">
<li class="atfm-notification atfm-header-action" id="atfmNotification"><button class="atfm-notification-button atfm-popup-toggle" aria-expanded="false"><i class="fa fa-bell"></i></button><div class="atfm-header-popup atfm-notification-panel"><div class="atfm-popup-header">THÔNG BÁO</div><div class="atfm-empty-notification">Chưa có thông báo</div></div></li>
<li class="user-min atfm-header-action is-open" id="atfmUserMenu"><a href="#" class="atfm-user-button atfm-popup-toggle" aria-expanded="true"><img class="nav-user-photo" src="/avatar.png" alt="Tài khoản"><span class="user-info"><small>Xin chào,</small>Quản trị hệ thống</span><i class="ace-icon fa fa-caret-down"></i></a>
<div class="atfm-header-popup atfm-user-panel"><div class="atfm-user-summary"><span class="atfm-user-name" id="atfmUserNamePopup"></span><span class="atfm-user-role">USER</span></div><ul class="atfm-user-links"><li><a id="pass" href="#change-pass"><i class="ace-icon fa fa-cog"></i>Change pass</a></li><li><a id="profile" href="#profile"><i class="ace-icon fa fa-user"></i>Profile</a></li><li class="atfm-logout"><a id="logout" href="#logout" onclick="window.logoutClicks++;return false;">Exits</a></li></ul></div></li></ul></div></div></div><div id="outside">Outside popup</div>
<script>var logoutClicks=0,notificationLoads=0;function loadNotifications(){notificationLoads++;}var currentUnreadCount=0;${scripts}\ninitializeHeaderPopups();</script>`;}
const profile=path.join(os.tmpdir(),'atfm-account-popup-'+Date.now()),screenshot=profile+'.png';
let result,finish;const done=new Promise(resolve=>{finish=resolve;});
const html=String.raw`<!doctype html><meta charset="utf-8"><style>body{font:14px Arial;background:#eef3f8;margin:16px}iframe{border:1px solid #d5dfe9;background:white}h2{font-size:16px}</style><h2>Popup tài khoản: trước / sau</h2><div id="previews"></div><script>
(async()=>{let checks=0,measurements=[];const ok=(v,m)=>{if(!v)throw Error(m);checks++;};
async function frame(before,width){const f=document.createElement('iframe');f.width=width;f.height=470;document.getElementById('previews').appendChild(f);await new Promise(r=>{f.onload=r;f.src='/fixture?before='+before;});await f.contentDocument.fonts.ready;return f;}
function measure(f){const d=f.contentDocument,w=f.contentWindow,p=d.querySelector('.atfm-user-panel'),links=Array.from(d.querySelectorAll('.atfm-user-links a'));return {width:p.getBoundingClientRect().width,height:p.getBoundingClientRect().height,left:p.getBoundingClientRect().left,right:p.getBoundingClientRect().right,line:w.getComputedStyle(p).lineHeight,rows:links.map(a=>a.getBoundingClientRect().height),texts:links.map(a=>a.textContent.trim()),iconXs:Array.from(d.querySelectorAll('.atfm-user-links i')).map(i=>i.getBoundingClientRect().left)};}
try{for(const size of [540,375,280]){const old=await frame(1,size),fresh=await frame(0,size),a=measure(old),b=measure(fresh),d=fresh.contentDocument,w=fresh.contentWindow;measurements.push({viewport:size,before:a,after:b});
ok(b.width<=220.1&&b.width<=size-24,'220px compact popup fits viewport '+size);
ok(b.height<a.height*.75&&b.height<205,'popup height is compact '+size);
ok(b.left>=-1&&b.right<=size+1,'popup contained horizontally '+size);
ok(b.line==='20px'&&b.rows.every(h=>h>=36&&h<=38),'45px header line height does not leak into menu '+size);
ok(b.texts.join('|')==='Change pass|Profile|Exits'&&d.getElementById('atfmUserNamePopup').textContent==='Quản trị hệ thống','labels and account name retained '+size);
ok(Math.abs(b.iconXs[0]-b.iconXs[1])<.1,'menu icons aligned '+size);
ok(w.getComputedStyle(d.getElementById('logout'),':before').content.includes('\uf08b'),'logout has FontAwesome icon '+size);
const pass=d.getElementById('pass');pass.focus();ok(w.getComputedStyle(pass).backgroundColor==='rgb(237, 246, 255)','visible keyboard focus '+size);pass.blur();
d.getElementById('logout').click();ok(w.logoutClicks===1,'logout handler runs once '+size);
const action=d.getElementById('atfmUserMenu'),toggle=action.querySelector('.atfm-popup-toggle');action.classList.add('is-open');toggle.setAttribute('aria-expanded','true');toggle.click();ok(!action.classList.contains('is-open')&&toggle.getAttribute('aria-expanded')==='false','account toggle closes '+size);toggle.click();ok(action.classList.contains('is-open')&&toggle.getAttribute('aria-expanded')==='true','account toggle opens '+size);
d.dispatchEvent(new w.KeyboardEvent('keydown',{key:'Escape',bubbles:true}));ok(!action.classList.contains('is-open'),'Escape closes popup '+size);toggle.click();d.getElementById('outside').click();ok(!action.classList.contains('is-open'),'outside click closes popup '+size);
const notification=d.getElementById('atfmNotification');notification.querySelector('button').click();ok(notification.classList.contains('is-open')&&!action.classList.contains('is-open'),'notification still opens independently '+size);
old.contentDocument.getElementById('atfmNotification').classList.add('is-open');const n1=old.contentDocument.querySelector('.atfm-notification-panel').getBoundingClientRect(),n2=d.querySelector('.atfm-notification-panel').getBoundingClientRect();ok(Math.abs(n1.width-n2.width)<.1&&Math.abs(n1.height-n2.height)<.1,'notification dimensions unchanged '+size);
toggle.click();const name=d.getElementById('atfmUserNamePopup');name.textContent='Tài khoản quản trị hệ thống điều hành bay có tên dài để kiểm tra';ok(name.scrollWidth<=name.clientWidth+1&&measure(fresh).right<=size+1,'long name wraps without horizontal overflow '+size);name.textContent='Quản trị hệ thống';
if(size!==540){old.remove();fresh.remove();}}
await fetch('/results',{method:'POST',body:JSON.stringify({checks,measurements})});
}catch(e){await fetch('/results',{method:'POST',body:JSON.stringify({checks,measurements,error:String(e.stack||e)})});}})();</script>`;
const server=http.createServer((req,res)=>{
const assets={'/bootstrap.css':'prjApplication/Style/assets/css/bootstrap.min.css','/ace.css':'prjApplication/Style/assets/css/ace.min.css','/fa.css':'prjApplication/Style/assets/font-awesome/4.5.0/css/font-awesome.min.css','/avatar.png':'prjApplication/Style/assets/images/avatars/Login-Manager.png'};
if(assets[req.url]){res.setHeader('Content-Type',req.url.endsWith('.png')?'image/png':'text/css');res.end(fs.readFileSync(path.join(root,assets[req.url])));return;}
if(req.url.startsWith('/fonts/')){const name=path.basename(req.url.split('?')[0]);res.end(fs.readFileSync(path.join(root,'prjApplication/Style/assets/font-awesome/4.5.0/fonts',name)));return;}
if(req.url.startsWith('/fixture?')){res.setHeader('Content-Type','text/html; charset=utf-8');res.end(fixture(new URL(req.url,'http://localhost').searchParams.get('before')==='1'));return;}
if(req.url==='/results'){let text='';req.on('data',c=>{text+=c;});req.on('end',()=>{result=JSON.parse(text);res.end('OK');finish();});return;}
if(req.url!=='/'&&req.url!=='/favicon.ico'){res.statusCode=404;res.end('Local fixture only');return;}
res.setHeader('Content-Type','text/html; charset=utf-8');res.end(html);
});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const child=cp.spawn(process.env.BROWSER_EXECUTABLE||'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+profile,'--window-size=1180,650','--virtual-time-budget=15000','--screenshot='+screenshot,'http://127.0.0.1:'+server.address().port+'/'],{windowsHide:true,stdio:['ignore','ignore','pipe']});let diagnostic='';child.stderr.on('data',d=>{diagnostic=(diagnostic+d).slice(-1200);});const timer=setTimeout(()=>{result={error:'timeout '+diagnostic};finish();},45000);child.once('error',e=>{result={error:String(e)};finish();});child.once('exit',c=>{if(!result){result={error:'browser exited '+c+' '+diagnostic};finish();}});
try{await done;clearTimeout(timer);assert.ok(!result.error,JSON.stringify(result));await new Promise(r=>{if(child.exitCode!==null)return r();child.once('exit',r);setTimeout(r,6000);});console.log(JSON.stringify({...result,screenshot}));}finally{child.kill();server.close();}})().catch(e=>{console.error(e);process.exitCode=1;});
