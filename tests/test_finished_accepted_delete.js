'use strict';
const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),s=fs.readFileSync(path.join(root,'prjApplication/FinishFlights/ListFinishedFlightAccepts.aspx'),'utf8');
const a=s.indexOf('// BEGIN accepted row delete:'),b=s.indexOf('// END accepted row delete.',a),code=s.slice(a,b).replace(/<%=[\s\S]*?%>/g,'7');
const c={};vm.createContext(c);vm.runInContext(code,c);let checks=0;
function check(ok){assert.ok(ok);checks++;}
for(const value of [1,'1',[1]])check(c.readFinishedAcceptedDeleteResult({Code:'00',ListValue:value}).ok===true);
for(const value of [0,'-2',-3,-4]){const r=c.readFinishedAcceptedDeleteResult({Code:'00',ListValue:value});check(!r.ok&&!r.unknown);}
for(const value of [null,undefined,'1bad','1.0',{},[1,1],'-1',2])check(c.readFinishedAcceptedDeleteResult({Code:'00',ListValue:value}).unknown);
check(c.readFinishedAcceptedDeleteResult({Code:'-99',ListValue:'1'}).unknown);
let scripts=0;for(const m of s.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)){if(m[1].trim()){new vm.Script(m[1].replace(/<%[\s\S]*?%>/g,'7'));scripts++;}}check(scripts===9);
check(!s.includes('api/FinishedFlights/Delete/'));
check(s.split('+ renderFinishedAcceptedDeleteButton(b)').length===3);
check(code.includes('$(plan.row).remove()')&&!code.includes("$('#' + id).remove()"));
check(code.includes('ExcutePostReturnInt?packageName=FINISHED_ACCEPT_PKG&storeName=DeleteFinishedAcceptedByRowid'));
check(code.includes('async: true')&&!code.includes('async: false'));
console.log('PASS:',checks,'accepted physical-row delete JS checks; no network.');
