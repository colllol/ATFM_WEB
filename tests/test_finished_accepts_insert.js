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
const saved={Code:'00',ListValue:'123'};
eq(read(saved),{ok:true,id:'123'});
eq(read({Code:0,ListValue:123}),{ok:true,id:'123'});
eq(read({Code:'00',ListValue:'9007199254740993'}),{ok:true,id:'9007199254740993'});
for(const r of [null,{Code:'-99'},{Code:'-1',ListValue:'123'},{Code:'00',ListValue:[]},{Code:'00',ListValue:[123]},
    {Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:'123',ISACCEPTED:0}]},
    {Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:'123',ISACCEPTED:true}]},
    {Code:'00',ListValue:[{STATUS:'SAVED',FLIGHT_ID:null,ISACCEPTED:1}]},
    ...[null,undefined,true,{},'',0,'0',-1,'-1','-99','123.0','1e3','-123',Number.MAX_SAFE_INTEGER+1].map(v=>({Code:'00',ListValue:v}))])eq(read(r).unknown,true);
eq(read({Code:'00',ListValue:'-2'}).unknown,false);
eq(read({Code:'00',ListValue:-3}).unknown,false);
const insert=source.slice(source.indexOf('// BEGIN approved insert:'),source.indexOf('function getAdvancedUpdateSelectedRows()',a));
eq(insert.includes('api/FinishedFlights/Insert'),false);eq(insert.includes('checkValidCustomMinlenght'),false);
eq(insert.includes('storeName=InsertFinishedFlightAccepted'),true);
eq(insert.includes('api/ApiExtension/ExcutePostReturnInt?'),true);
eq(insert.includes('api/ApiExtension/ExcuteTable?'),false);
eq(insert.includes('packageName=FINISHED_ACCEPT_PKG&storeName=InsertFinishedFlightAccepted'),true);
eq(insert.includes('packageName=A_TEST_SEARCH'),false);
const normal=fs.readFileSync('prjApplication/FinishFlights/ListFinishedFlights.aspx','utf8');eq(normal.includes('api/FinishedFlights/Insert'),true);eq(normal.includes('storeName=InsertFinishedFlightAccepted'),false);
// DB/procedure allow 10 chars; existing DDHHMM+ values must survive F7 preflight unchanged.
const timeInputs=source.split(/\r?\n/).filter(line=>/id='txt(?:ETD|ETA|ATD|ATA)"/.test(line));
eq(timeInputs.length,12); // Two persisted-row render branches and the F7 draft template.
for(const line of timeInputs)eq(/maxlength='10'/.test(line),true);
for(const name of ['ETD','ETA','ATD','ATA']){
    for(const value of ['0010','140125','140125+'])eq(payload({...base,[name]:value})['P_'+name],value);
    eq(payload({...base,[name]:'1234567890'})['P_'+name],'1234567890'); // Length boundary only, not new time parsing.
    bad(()=>payload({...base,[name]:'12345678901'}));
}
console.log('PASS:',checks,'approved insert payload, response and page isolation assertions. No real API requests.');
