'use strict';
const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),source=fs.readFileSync(path.join(root,'prjApplication/FinishFlights/ListFinishedFlights.aspx'),'utf8');
const start=source.indexOf('// BEGIN finished review actions:'),end=source.indexOf('// END finished review actions.',start);
assert.ok(start>0&&end>start);
const context={console,Date,Number,Array,Object,String,isFinite};vm.createContext(context);
vm.runInContext(source.slice(start,end).replace(/<%=[\s\S]*?%>/g,'QA'),context);
let checks=0;
function eq(a,b){assert.deepEqual(JSON.parse(JSON.stringify(a)),JSON.parse(JSON.stringify(b)));checks++;}
const parse=context.parseFinishedReviewUpdateDate;
eq(parse('1/2/2026'),{display:'01-02-2026',api:'2026/02/01'});
eq(parse('29-02-2024').api,'2024/02/29');
for(const bad of ['31/11/2026','29/02/2026','x','2026-11-20','01-01-0000'])eq(parse(bad),null);
for(const v of [0,1,500,'0','23',['2']])eq(context.finishedReviewReturnNumber({Code:'00',ListValue:v}),Number(Array.isArray(v)?v[0]:v));
for(const bad of [null,'',undefined,'2bad',-1,'-1',1.5,{},[1,2]])eq(context.finishedReviewReturnNumber({Code:'00',ListValue:bad}),null);
eq(context.finishedReviewReturnNumber({Code:'-99',ListValue:'1'}),null);
const ids=Array.from({length:1000},(_,i)=>String(10000000+i)),batches=context.splitFinishedFlightIds(ids);
eq(batches.flat(),ids);assert.ok(batches.every(b=>b.join(',').length<=3500));checks++;
const notes=('CALLSIGN HVN — cập nhật 😀\n').repeat(2000),parts=context.splitFinishedReviewLogNotes(notes);
eq(parts.join(''),notes);assert.ok(parts.every(p=>Buffer.byteLength(p,'utf8')<=3000&&!/[\uD800-\uDBFF]$/.test(p)));checks++;
assert.match(source,/<button[^>]*id="btnUpdateList"[^>]*>/);checks++; // Existing user layout may hide UPDATE.
assert.match(source,/<button[^>]*id="btnAcceptedNew"[^>]*onclick="btnAcceptSelected_Onclick\(\)"/);checks++;
assert.equal((source.match(/finishedSelectedRowAttributes\(b\)/g)||[]).length,2);checks++;
for(const [id,label,handler] of [['btnAcceptedNew','ACCEPTED','btnAcceptSelected_Onclick()'],['btnAccepted','ACCEPTED ALL',"btnAcceptVisible_Onclick('finished')"],['btnAcceptedCancel','ACCEPTED ALL',"btnAcceptVisible_Onclick('cancel')"]]){
 const tag=source.match(new RegExp('<button\\b[^>]*id="'+id+'"[^>]*>[\\s\\S]*?<\\/button>'))[0];
 assert.equal(tag.replace(/<[^>]*>/g,'').trim(),label);checks++;
 assert.ok(tag.includes('onclick="'+handler+'"'));checks++;
}
assert.match(source,/#btnDeleteByChecked,[\s\S]*?display: none !important;/);checks++;
assert.ok(!source.slice(start,end).includes('async: false'));checks++;
assert.ok(source.includes("api/ActionHistory/CreateActionHistory"));checks++;
assert.ok(source.includes("if (finishedReviewLocked()) { syncFinishedReviewButtons(); return false; }"));checks++;
let scripts=0;for(const m of source.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)){if(m[1].trim()){new vm.Script(m[1].replace(/<%[\s\S]*?%>/g,'QA'));scripts++;}}
assert.equal(scripts,9);checks++; // Includes the history-viewer script added after the original action tests.
console.log('PASS:',checks,'finished review parsing/SQL-number/log UTF8/batch/static checks; no API calls.');
