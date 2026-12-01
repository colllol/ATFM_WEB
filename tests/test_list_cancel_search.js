'use strict';
const assert=require('assert/strict'),api=require('../prjApplication/CancelFlight/ListCancel.js');
let checks=0;
function eq(a,b){assert.deepEqual(a,b);checks++;}
function bad(fn){assert.throws(fn);checks++;}
for(const s of ['2/11/2026','02/11/2026','02-11-2026','02-Nov-26','02-NOV-2026'])eq(api.date(s),{iso:'2026-11-02',display:'02/11/2026'});
eq(api.date('29/2/2024').iso,'2024-02-29');
for(const s of ['29/2/2026','31/11/2026','','2026-11-02','01/01/2050'])bad(()=>api.date(s));
eq(api.query({day:'2/11/2026',oper:' h v n ',callsign:' h v n-7203 '}),{day:'02/11/2026',iso:'2026-11-02',oper:'HVN',callsign:'HVN7203'});
eq(api.query({day:'02/11/2026',oper:'',callsign:'7203'}).callsign,'7203');
for(const s of ['%','_',"' OR 1=1",'<img>', 'a'.repeat(21)])bad(()=>api.query({day:'2/11/2026',callsign:s}));
const rows=[{ID:1,OPER_ID:'HVN',FLIGHTDATE:'02-Nov-26',CALLSIGN:'HVN7203',FROM_AIRP:'VVNB',TO_AIRP:'VVTS',ETD:'0010'},
    {ID:2,OPER_ID:'HVN',FLIGHTDATE:'02-Nov-26',CALLSIGN:'HVN7210',FROM_AIRP:'VVNB',TO_AIRP:'VVTS',ETD:'0800'},
    {ID:'3',OPER_ID:'HVN',FLIGHTDATE:'02-Nov-26',CALLSIGN:' hvn-7203 ',FROM_AIRP:'VVNB',TO_AIRP:'VVTS',ETD:'0015'}];
eq(api.filter(rows,'7203').map(r=>r.ID),[1,'3']);eq(api.filter(rows,'HVN7203').length,2);eq(api.filter(rows,'hvn').length,3);
eq(api.filter(rows,'').length,3);eq(api.filter(rows,'999').length,0);
const q=api.query({day:'02/11/2026',oper:'HVN',callsign:'7203'});
const data=api.read({Code:'00',ListValue:rows},q);eq(data[0].ID,'1');eq(data[0].ETD,'0010');eq(data.length,3);
eq(api.read({Code:'00',ListValue:[]},q),[]);
bad(()=>api.read({Code:'-99',Message:'error'},q));bad(()=>api.read({Code:'00',ListValue:null},q));
bad(()=>api.read({Code:'00',ListValue:[{...rows[0],FLIGHTDATE:'03-Nov-26'}]},q));
bad(()=>api.read({Code:'00',ListValue:[{...rows[0],OPER_ID:'VJC'}]},q));
for(const v of [0,-1,null,undefined,'1e3','1.0','<1>',Number.MAX_SAFE_INTEGER+1])eq(api.id(v),'');
eq(api.id('9007199254740993'),'9007199254740993');
eq(api.read({Code:'00',ListValue:[{...rows[0],ID:null}]},q)[0].ID,'');
eq(api.filter(Array.from({length:250},(_,i)=>({...rows[0],CALLSIGN:i===249?'HVN7203':'HVN'+i})),'7203').length,1);
console.log('PASS:',checks,'ListCancel date, filter, partial CALLSIGN and API-contract assertions.');
