'use strict';
const fs=require('fs'),vm=require('vm'),assert=require('assert/strict');
const source=fs.readFileSync('prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx','utf8');
const a=source.indexOf('// BEGIN approved insert:'),b=source.indexOf('// END approved insert.',a);
const c=source.indexOf('// BEGIN scoped finished accepted Update validation'),d=source.indexOf('// END scoped finished accepted Update validation',c);
const context={};vm.createContext(context);vm.runInContext(source.slice(c,d)+'\n'+source.slice(a,b),context);
let checks=0;
function eq(a,b){assert.deepEqual(JSON.parse(JSON.stringify(a)),b);checks++;}
function bad(fn){assert.throws(fn);checks++;}
const payload=context.getFinishedAcceptedInsertPayload,read=context.readFinishedAcceptedInsertResult;
const base={FLIGHTDATE:'2026/11/23',FLIGHTNBR:'HVN1641',OPER_ID:'HVN',PERMTYPE:'LD',PURPOSE:'PAX',FROM_AIRP:'VVNB',TO_AIRP:'VVCA',ETD:'0010',LASTUSER:'admin'};
let p=payload(base);eq(p.P_FLIGHTDATE,'2026-11-23');eq(p.P_ETD,'0010');eq(p.P_CRAFT_ID,'');eq(p.P_VALIDHOURS,'');
eq(Object.keys(p).length,21);eq(Object.values(p).every(x=>typeof x==='string'),true);eq('P_ISACCEPTED' in p,false);eq('P_FLIGHT_ID' in p,false);
for(const day of ['2026-11-23','23-11-2026','23/11/2026'])eq(payload({...base,FLIGHTDATE:day}).P_FLIGHTDATE,'2026-11-23');
for(const values of [{FLIGHTDATE:'2026-02-30'},{FLIGHTNBR:''},{PURPOSE:''},{ETD:'123'},{CRAFT_ID:'1.2'},{CRAFT_ID:'1e2'},{VALIDHOURS:'100'},{OPER_ID:'ABCD'},{VIA:'x'.repeat(501)},{REMARK:'x'.repeat(1001)},{LASTUSER:'x'.repeat(11)}])bad(()=>payload({...base,...values}));
eq(payload({...base,CRAFT_ID:0}).P_CRAFT_ID,'0');eq(payload({...base,VALIDHOURS:'24'}).P_VALIDHOURS,'24');
eq(payload({...base,VIA:'A\nB',REMARK:'Mixed case kept'}).P_REMARK,'Mixed case kept');
const saved={Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:'123',ISACCEPTED:1}]};
eq(read(saved),{ok:true,id:'123'});
for(const r of [null,{Code:'-99'},{Code:'00',ListValue:[]},{Code:'00',ListValue:'1'},
    {Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:'123',ISACCEPTED:0}]},
    {Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:'123',ISACCEPTED:true}]},
    {Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:null,ISACCEPTED:1}]},
    {Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:Number.MAX_SAFE_INTEGER+1,ISACCEPTED:1}]}])eq(read(r).unknown,true);
eq(read({Code:'00',ListValue:[{STATUS:'INVALID',MESSAGE:'bad date'}]}),{unknown:false,message:'bad date'});
eq(read({Code:'00',ListValue:[{STATUS:'ERROR',MESSAGE:'rolled back'}]}),{unknown:false,message:'rolled back'});
const insert=source.slice(source.indexOf('// BEGIN approved insert:'),source.indexOf('function getAdvancedUpdateSelectedRows()',a));
eq(insert.includes('api/FinishedFlights/Insert'),false);eq(insert.includes('checkValidCustomMinlenght'),false);
eq(insert.includes('storeName=InsertFinishedFlightAccepted'),true);
const normal=fs.readFileSync('prjApplication/FinishFlights/ListFinishedFlights.aspx','utf8');eq(normal.includes('api/FinishedFlights/Insert'),true);eq(normal.includes('storeName=InsertFinishedFlightAccepted'),false);
console.log('PASS:',checks,'approved insert payload, response and page isolation assertions. No real API requests.');
