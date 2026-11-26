'use strict';
const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const page=fs.readFileSync(path.join(__dirname,'../prjApplication/Day_Flights/DaylyFlight.aspx'),'utf8');
function section(a,b){const i=page.indexOf(a);assert(i>=0,a);return page.slice(i,page.indexOf(b,i));}
const controls=section('        var daylyMoveFlightBusy =','        function btnUpdate()');
const clear=section('        function btnClearInput()','    </script>');
const popup=section('        function viewPopupInfoExtensionInsert(ele)','        function btnUpdateStatusLetter(id)');
let checks=0;function check(v,m){assert(v,m);checks++;}
check((page.match(/id="btnMoveFinishFlight"/g)||[]).length===1,'exactly one Move Date button');
check(page.includes('onclick="fnMoveFinisFlight();"'),'button wired to requested function name');
const move=section('        function fnMoveFinisFlight()','        function fnFinishFlight()');
check(/function fnMoveFinishFlight\(\)\s*\{\s*return fnMoveFinisFlight\(\);\s*\}/.test(move),'previous function name remains a compatibility alias');
check(move.includes('ExcutePostReturnInt?packageName=PKG_DaylyFlight_New&storeName=MOVEDATE_GOINGON_ByID'),'standalone package/scalar one-execution endpoint');
check(!move.includes('A_TEST_SEARCH'),'new Move Date does not call old package');
check(!move.includes('txt_FID')&&!move.includes('FLIGHT_ID'),'no fallback to shared FLIGHT_ID');
function deferred(){const f={done:[],fail:[],always:[]},r={};Object.keys(f).forEach(k=>r[k]=fn=>(f[k].push(fn),r));r.resolve=v=>{f.done.forEach(fn=>fn(v));f.always.forEach(fn=>fn(v));};r.reject=code=>{f.fail.forEach(fn=>fn({status:code}));f.always.forEach(fn=>fn());};return r;}
function setup(){
 const nodes=new Map(),state={requests:[],alerts:[],confirms:[],hidden:[],searches:0,accept:true};
 function el(key){if(!nodes.has(key))nodes.set(key,{value:'',attrs:{},style:{},disabled:false});return nodes.get(key);}
 function $(sel){const n=typeof sel==='object'?sel:el(sel);const j={
 val(v){if(!arguments.length)return n.value;n.value=v;return j;},
 attr(k,v){if(arguments.length===1)return n.attrs[k];n.attrs[k]=v;return j;},
 removeAttr(keys){keys.split(/\s+/).forEach(k=>delete n.attrs[k]);return j;},
 prop(k,v){if(arguments.length===1)return n[k];n[k]=v;if(k==='selectedIndex'&&v===0)n.value='--';return j;},
 addClass(){return j;},closest(){return $(n.row||{attrs:{}});},text(){return '26/11/2026';},
 modal(v){state.hidden.push({sel,v});return j;},
 find(){return {filter(fn){return {length:['FPL','DEP','ARR','CNL'].filter(value=>fn.call({value})).length};}};}
 };return j;}
 $.trim=v=>String(v).trim();$.ajax=opts=>{const req=deferred();state.requests.push({opts,req});return req;};
 class D extends Date{format(p){return p==='dd'?'26':'26-11-2026';}}
 const ctx=vm.createContext({$,Date:D,encodeURIComponent,urlApi:'/api-root/',alert:v=>state.alerts.push(v),confirm:v=>(state.confirms.push(v),state.accept),
 console:{error(){}},document:{getElementById:id=>el('#'+id)},lbidBnr:el('#idBnr'),GetArgWithPostBack(){},phanCach:'|',phanCachArg:'#',
 btnSearch_Onclick(){state.searches++;}});
 vm.runInContext((controls+clear+popup).replace(/<%=[\s\S]*?%>/g,'TEST_USER'),ctx);
 function row(id,type='FPL',extra={}){return {ID:id,FLIGHT_ID:17450850,LETTER_TYPE:type,FLIGHTDATE:'2026-11-26',FLIGHTNBR:'FL'+id,ETD:'2350',ETA:'0125',...extra};}
 function open(id){ctx.viewPopupInfoExtensionInsert({attrs:{'data-id':'17450850'},row:{attrs:{'data-id':id,'data-flight-id':'17450850'}}});return state.requests.at(-1);}
 function ready(id='901'){open(id).req.resolve({ListValue:[row('900','CNL'),row(id)]});}
 return {state,ctx,$,row,open,ready};
}
let t=setup();t.open('901');t.ctx.fnMoveFinishFlight();check(t.state.requests.length===1,'no write while popup is loading');
t.state.requests[0].req.resolve({ListValue:[t.row('900','CNL'),t.row('901')]});
check(t.$('#btnMoveFinishFlight').attr('data-source-row-id')==='901','new button holds exact loaded primary ID');
t.$('#txt_popCAllSIGN').val('UNSAVED');t.$('#txt_popPERMDATE').val('01-01-2030');t.ctx.fnMoveFinishFlight();
let sent=t.state.requests.at(-1),p=JSON.parse(sent.opts.data);
check(p.P_ID==='901'&&p.P_USER==='TEST_USER'&&Object.keys(p).length===2,'stored-data action sends ID, not edited date/callsign');
check(sent.opts.method==='PUT'&&sent.opts.contentType.includes('application/json'),'JSON request');
check(t.state.confirms[0].includes('dữ liệu đã lưu'),'confirmation explains unsaved edits are not included');
check(t.$('#btnMoveFinishFlight').prop('disabled')&&!t.$('#btnFinishFlight').prop('disabled'),'only Move Date temporarily disabled');
check(t.$('#btnUpdateInfoChange').prop('disabled'),'Update cannot race Move Date from the same popup');
t.ctx.fnMoveFinishFlight();t.ctx.fnFinishFlight();check(t.state.requests.length===2,'double click and competing Finish blocked');
sent.req.resolve({Code:'00',ListValue:'1'});
check(t.state.searches===1&&t.state.hidden[0].sel==='#popFlightInfoInsert','success closes popup then refreshes existing filtered list');
check(!t.ctx.daylyMoveFlightBusy&&!t.$('#btnMoveFinishFlight').prop('disabled'),'busy lock released');
check(!t.$('#btnMoveFinishFlight').attr('data-source-row-id'),'source ID cleared after success');
t.ready();t.ctx.fnMoveFinishFlight();check(t.state.requests.length===3,'same-page completed ID does not resend after reopening');
for(const v of [1,'1',2,'2']){
 t=setup();t.ready();t.ctx.fnMoveFinishFlight();t.state.requests.at(-1).req.resolve({Code:'00',ListValue:v});
 check(t.state.searches===1&&t.state.alerts.some(x=>x.includes(v==2?'đã tồn tại':'thành công')),'scalar success/existing '+v);
}
for(const v of [-2,'-2',-3,'-3',-4,'-4']){
 t=setup();t.ready();t.ctx.fnMoveFinishFlight();t.state.requests.at(-1).req.resolve({Code:'00',ListValue:v});
 check(!t.state.searches&&!t.state.hidden.length&&!t.ctx.daylyMoveDateUnknownRowIds['901']&&!t.$('#btnUpdateInfoChange').prop('disabled'),'confirmed rejection/rollback/busy keeps draft and unlocks Update '+v);
 t.ctx.fnMoveFinishFlight();check(t.state.requests.length===3,'confirmed no-commit response allows retry '+v);
}
for(const response of [{Code:'00',ListValue:-1},{Code:'00',ListValue:0},{Code:'-99',ListValue:1},{ListValue:1},{Code:'00',ListValue:[1]},{Code:'00',ListValue:null}]){
 t=setup();t.ready();t.ctx.fnMoveFinishFlight();t.state.requests.at(-1).req.resolve(response);t.ctx.fnMoveFinishFlight();
 check(t.state.requests.length===2&&!t.state.searches&&t.ctx.daylyMoveDateUnknownRowIds['901'],'unknown outcome blocks blind retry '+JSON.stringify(response));
}
t=setup();t.ready();t.ctx.fnMoveFinishFlight();t.state.requests.at(-1).req.reject(500);t.ready();t.ctx.fnMoveFinishFlight();
check(t.state.requests.length===3&&!t.ctx.daylyMoveFlightBusy,'HTTP failure stays unknown after reopening same ID');
t=setup();t.ready();t.state.accept=false;t.ctx.fnMoveFinishFlight();check(t.state.requests.length===1&&!t.ctx.daylyMoveFlightBusy,'cancel confirmation sends no write');
t=setup();t.ready();t.ctx.fnMoveFinishFlight();sent=t.state.requests.at(-1);t.ready('902');sent.req.resolve({Code:'00',ListValue:1});
check(!t.state.searches&&!t.state.hidden.length&&t.$('#btnMoveFinishFlight').attr('data-source-row-id')==='902','late completion does not close/clear new popup');
t=setup();let a=t.open('901'),b=t.open('902');a.req.resolve({ListValue:[t.row('901')]});
check(!t.$('#btnMoveFinishFlight').attr('data-source-row-id'),'stale popup load cannot reattach old primary ID');b.req.resolve({ListValue:[t.row('902')]});
check(t.$('#btnMoveFinishFlight').attr('data-source-row-id')==='902','newest popup wins');
for(const result of [[{ID:'900',FLIGHT_ID:17450850}],[t.row('901','FPL',{FLIGHT_ID:999})],[t.row('901'),t.row('901')]]){
 t=setup();t.open('901').req.resolve({ListValue:result});t.ctx.fnMoveFinishFlight();check(t.state.requests.length===1,'mismatched/ambiguous load cannot move');
}
t=setup();t.ready();t.ctx.btnClearInput();t.ctx.fnMoveFinishFlight();check(t.state.requests.length===1,'Add New/clear never reuses previous source ID');
console.log('PASS:',checks,'Move Date selected-ID/response/concurrency/popup checks; no live API calls.');
