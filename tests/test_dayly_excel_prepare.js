'use strict';
const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict'),crypto=require('crypto');
const page=fs.readFileSync(path.join(__dirname,'../prjApplication/Day_Flights/DaylyFlight.aspx'),'utf8').replace(/\r\n/g,'\n');
function part(a,b){const i=page.indexOf(a);assert(i>=0,a);return page.slice(i,page.indexOf(b,i));}
const original="        function btnExport_Onclick() {\n            console.log(getValueSearchDaylyFlight());\n            GetArgWithPostBack(JSON.stringify(getValueSearchDaylyFlight()) + phanCachArg\n                + 'btnExport_Onclick', 'btnExport_Onclick');\n        }\n\n\n";
const code=part('        var daylyExcelExportPreparing =','        function btnExportSumOF_Onclick()');
const helpers=part('        function getFinishedExportResultCode(response)','        function LoadDataGrid_Finished()');
let checks=0;function ok(v,m){assert(v,m);checks++;}
const before=process.argv.find(x=>x.startsWith('--before-sha='));if(before)ok(crypto.createHash('sha256').update(page.replace(code,original).replace(/^\uFEFF/,'')).digest('hex')===before.slice(13),'all other source content including current user edits preserved');
let scripts=0;for(const m of page.replace(/<%--[\s\S]*?--%>/g,'').matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){if(/\bsrc\s*=/.test(m[1]))continue;new vm.Script(m[2].replace(/<%[\s\S]*?%>/g,'null'));scripts++;}ok(scripts>0,'all active inline scripts parse');
function setup(){const s={requests:[],callbacks:[],timers:[],alerts:[],shows:0,hides:0,filtersRead:0,accept:true,date:'26/11/2026',filter:{FLIGHTDATE:'26/11/2026',FLIGHTNBR:'HVN7203',LETTER_TYPE:'CNL',STT:'2',RowStart:1,RowFinish:100},throwCallback:false};
const $=()=>({text:()=>s.date});$.trim=v=>String(v).trim();$.isArray=Array.isArray;
$.ajax=opts=>{const f={done:[],fail:[],always:[]},r={};for(const k of Object.keys(f))r[k]=fn=>(f[k].push(fn),r);r.resolve=v=>{f.done.forEach(fn=>fn(v));f.always.forEach(fn=>fn());};r.reject=v=>{f.fail.forEach(fn=>fn(v));f.always.forEach(fn=>fn());};s.requests.push({opts,r});return r;};
const c=vm.createContext({$,urlApi:'/atfm-api/',phanCachArg:'|#|',window:{setTimeout:(fn,ms)=>s.timers.push({fn,ms})},alert:v=>s.alerts.push(v),confirm:()=>s.accept,console:{error(){}},getValueSearchDaylyFlight(){s.filtersRead++;return s.filter;},showFinishedExportLoading(){s.shows++;},hideFinishedExportLoading(){s.hides++;},GetArgWithPostBack(arg,context){if(s.throwCallback)throw Error('fixture callback error');s.callbacks.push({arg,context});}});
vm.runInContext((code+helpers).replace(/<%=[\s\S]*?%>/g,'QA_USER'),c);
return {s,c,start(){c.btnExport_Onclick();if(s.timers.length)s.timers.shift().fn();return s.requests.at(-1);}};}
let t=setup();t.c.btnExport_Onclick();t.c.btnExport_Onclick();ok(t.s.timers.length===1&&t.s.shows===1&&!t.s.requests.length&&!t.s.callbacks.length,'double click blocked, one render tick before async request');
t.s.date='27/11/2026';t.s.filter.FLIGHTNBR='CHANGED';t.s.filter.STT='3';t.s.timers.shift().fn();let request=t.s.requests[0];
ok(request.opts.url==='/atfm-api/api/ApiExtension/ExcuteReturnInt?packageName=MAKE_FINISHED&storeName=make_finished_flights_news4day','same endpoint as LoadDataGrid_Finished');
ok(request.opts.method==='PUT'&&request.opts.contentType==='application/json; charset=utf-8'&&request.opts.dataType==='json'&&request.opts.async!==false,'asynchronous JSON PUT');
ok(JSON.stringify(JSON.parse(request.opts.data))===JSON.stringify({P_STRING:'QA_USER',P_DATE:'26-11-2026'}),'selected day normalized, actual user supplied, request date snapshot retained');
ok(!t.s.callbacks.length,'no Excel callback before procedure completes');request.r.resolve({Code:'00',ListValue:'1'});
ok(t.s.callbacks.length===1&&t.s.callbacks[0].context==='btnExport_Onclick','success invokes existing export callback exactly once');
const p=JSON.parse(t.s.callbacks[0].arg.split('|#|')[0]);ok(p.FLIGHTNBR==='HVN7203'&&p.LETTER_TYPE==='CNL'&&p.STT==='2'&&p.RowStart===1&&p.RowFinish===100&&p.FLIGHTDATE==='26/11/2026','original filter/day/pagination captured once and preserved');
ok(t.s.filtersRead===1&&!t.c.daylyExcelExportPreparing&&t.s.hides===1,'one filter read and loading/lock cleanup');
for(const v of [1,'1',[1],['1']]){t=setup();t.start().r.resolve({Code:'00',ListValue:v});ok(t.s.callbacks.length===1,'existing result helper accepts '+JSON.stringify(v));}
for(const data of [{Code:'00',ListValue:-1},{Code:'00',ListValue:0},{Code:'00',ListValue:null},{Code:'00',ListValue:2},{Code:'-99',ListValue:1},null,{ListValue:1},{Code:'00',ListValue:'bad'},{Code:'00',ListValue:'1bad'},{Code:'00',ListValue:[1,2]}]){t=setup();t.start().r.resolve(data);ok(!t.s.callbacks.length&&t.s.alerts.length===1&&!t.c.daylyExcelExportPreparing&&t.s.hides===1,'non-success never exports and always unlocks '+JSON.stringify(data));}
t=setup();t.start().r.reject({status:500,responseJSON:{Message:'Oracle fixture error'}});ok(!t.s.callbacks.length&&t.s.alerts[0].includes('Oracle fixture error')&&t.s.hides===1&&!t.c.daylyExcelExportPreparing,'HTTP failure reports detail and stops export, no automatic retry');
t=setup();t.start().r.reject({status:0});ok(!t.s.callbacks.length&&t.s.alerts[0].includes('Kiểm tra trạng thái'),'lost response warns about existing database side effects');
t=setup();t.s.accept=false;t.c.btnExport_Onclick();ok(!t.s.requests.length&&!t.s.timers.length&&!t.s.shows,'cancelled confirmation does not prepare or export');
for(const date of ['','26-11-2026','ALL']){t=setup();t.s.date=date;t.c.btnExport_Onclick();ok(!t.s.requests.length&&!t.s.shows&&t.s.alerts.length===1,'invalid/missing selected day rejected '+date);}
t=setup();t.s.throwCallback=true;t.start().r.resolve({Code:'00',ListValue:1});ok(!t.c.daylyExcelExportPreparing&&t.s.hides===1&&t.s.alerts[0].includes('Đã xử lý'),'callback exception does not leave preparation locked or rerun mutation');
console.log('PASS:',checks,'Excel preparation/sequencing/filter/error/duplicate-click checks, no live APIs or Oracle DML.');
