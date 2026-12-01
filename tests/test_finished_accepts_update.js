'use strict';
const fs=require('fs'),vm=require('vm'),assert=require('assert/strict');
const source=fs.readFileSync('prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx','utf8');
const start=source.indexOf('// BEGIN scoped finished accepted Update validation');
const end=source.indexOf('// END scoped finished accepted Update validation',start);
assert(start>=0&&end>start);
const context={};vm.createContext(context);vm.runInContext(source.slice(start,end),context);
let checks=0;
function eq(a,b){assert.deepEqual(JSON.parse(JSON.stringify(a)),b);checks++;}
function field(prefix,value,oldValue,attrs={}){
    const a={'data-control':'_updateAll',...attrs};if(oldValue!==undefined)a['data-oldValue']=oldValue;
    return {id:prefix+'0',value,style:{},getAttribute(n){return Object.hasOwn(a,n)?String(a[n]):null;}};
}
function row(id,inputs){return {id:String(id),querySelectorAll(){return inputs.filter(i=>i.getAttribute('data-control')==='_updateAll'&&i.getAttribute('data-oldValue')!==null);},querySelector(){return inputs.find(i=>i.id.startsWith('txtFLIGHTNBR'))||null;}};}
const parse=context.parseFinishedAcceptedUpdateDate,changed=context.getFinishedAcceptedChangedInputs,error=context.getFinishedAcceptedUpdateInputError,validate=context.validateFinishedAcceptedUpdateRows;
for(const s of ['20-11-2026','20/11/2026',' 20/11/2026 '])eq(parse(s),{display:'20-11-2026',api:'2026/11/20'});
eq(parse('1/2/2026'),{display:'01-02-2026',api:'2026/02/01'});
eq(parse('29-02-2024').display,'29-02-2024');eq(parse('29-02-2000').display,'29-02-2000');
eq(parse('01-01-0001'),{display:'01-01-0001',api:'0001/01/01'});
eq(parse('29-02-0004').display,'29-02-0004');
for(const s of ['','31-11-2026','29-02-2026','29-02-1900','00-11-2026','20-13-2026','2026-11-20','20/11/26','01-01-0000','x'])eq(parse(s),null);
const call=()=>field('txtFLIGHTNBR','HVN1641','HVN1641',{'data-minlenght':2,maxlength:8});
const date=()=>field('txtFLIGHTDATE','20/11/2026','19-11-2026',{'data-minlenght':1,maxlength:10});
const legacy=()=>[field('txtPURPOSE','','',{'data-minlenght':1}),field('txtETD','','',{'data-minlenght':4,maxlength:6})];
let d=date(),r=row(1,[call(),d,...legacy()]),v=validate([r,row(2,[call(),...legacy()])]);
eq(v.errors.length,0);eq(v.rows.length,1);eq(d.value,'20-11-2026');eq(changed(r).length,1);
const oldInvalid=field('txtETD','123','123',{'data-minlenght':4});v=validate([row(1,[call(),date(),oldInvalid])]);eq(v.errors.length,0);eq(oldInvalid.style,{});
const badPurpose=field('txtPURPOSE','','PAX',{'data-minlenght':1});
v=validate([row(1,[call(),date(),badPurpose])]);eq(v.errors.length,1);eq(v.errors[0].message.includes('HVN1641 (ID=1) — PURPOSE'),true);eq(badPurpose.style.border,'1px solid red');
const badDate=field('txtFLIGHTDATE','31/11/2026','19-11-2026');
d=date();v=validate([row(1,[call(),d]),row(2,[call(),badDate])]);eq(v.errors.length,1);eq(v.rows.length,2);eq(d.value,'20/11/2026');
badDate.value='29/02/2024';v=validate([row(2,[call(),badDate])]);eq(v.errors.length,0);eq(badDate.value,'29-02-2024');eq(badDate.style.border,'');
eq(changed(row(1,[field('txtFLIGHTDATE','19/11/2026','19-11-2026')])).length,0);
eq(changed(row(1,[field('txtFLIGHTNBR','hvn1641','HVN1641')])).length,0);
eq(changed(row(1,[field('txtREMARK','new',undefined)])).length,0);
v=validate([row(1,[call(),field('txtREGISTRATION','','VN123')])]);eq(v.errors.length,0);eq(v.rows.length,1);
v=validate([row(0,[call(),date()])]);eq(v.errors.length,1);eq(v.errors[0].message.includes('ID chuyến bay'),true);
eq(error(field('txtPURPOSE','   ','PAX',{'data-minlenght':1})).includes('không được để trống'),true);
eq(error(field('txtETD','123','1234',{'data-minlenght':4})).includes('ít nhất 4'),true);
eq(error(field('txtETD','1234567','1234',{maxlength:6})).includes('Tối đa 6'),true);
eq(error(field('txtATD','20A000','200000',{'data-number':'true'})).includes('chữ số'),true);
eq(error(field('txtATD','200000+','200000',{'data-number':'true'})),'');
for(const prefix of ['txtETD','txtETA','txtATD','txtATA']){
    eq(error(field(prefix,'140125+','140125',{maxlength:10})), '');
    v=validate([row(1,[call(),field(prefix,'140125+','140125',{maxlength:10})])]);eq(v.errors.length,0);
    eq(error(field(prefix,'12345678901','140125',{maxlength:10})).includes('Tối đa 10'),true);
}
for(const [prefix,label] of [['txtFROM_AIRP','FROM'],['txtTO_AIRP','TO'],['txtFLIGHTNBR','CALLSIGN'],['txtOPER_ID','OPER']]){
    v=validate([row(1,[call(),field(prefix,'','AB',{'data-minlenght':2})])]);eq(v.errors[0].message.includes(' — '+label+':'),true);
}
v=validate(Array.from({length:12},(_,i)=>row(i+1,[call(),field('txtPURPOSE','','PAX',{'data-minlenght':1})])));eq(v.errors.length,12);
const update=source.slice(source.indexOf('function btnUpdateList_Onclick()'),source.indexOf('function btnMakeFinished_Onclick()',source.indexOf('function btnUpdateList_Onclick()')));
eq(update.includes('checkValidCustomMinlenght'),false);eq(update.includes('#tblSource tbody tr[data-isUpdate="true"]'),true);
eq(update.includes('api/FinishedFlights/Update'),true);
console.log('PASS:',checks,'finished accepted scoped validation/date/legacy-field assertions. No real API requests.');
