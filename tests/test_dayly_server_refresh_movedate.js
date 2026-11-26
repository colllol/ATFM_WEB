'use strict';
const fs=require('fs'),path=require('path'),crypto=require('crypto'),vm=require('vm'),assert=require('assert/strict');
const file=path.join(__dirname,'../prjApplication/Day_Flights/DaylyFlight.aspx');
const source=fs.readFileSync(file,'utf8').replace(/\r\n/g,'\n');let checks=0;
function check(v,m){assert(v,m);checks++;}
const button='                        <button id="btnMoveFinishFlight" type="button" onclick="fnMoveFinisFlight();" class="btn btn-sm btn-primary">\n                            <i class="ace-icon fa fa-arrow-right"></i>\n                            Move Date\n                        </button>\n';
const vars='        var daylyMovedDateRowIds = {};\n        var daylyMoveDateUnknownRowIds = {};\n';
const clear="            $('#btnMoveFinishFlight').removeAttr('data-source-row-id');\n";
const attach="                    $('#btnMoveFinishFlight').attr('data-source-row-id', sourceRowId);\n";
for(const [text,name] of [[button,'button'],[vars,'maps'],[clear,'clear PK'],[attach,'attach PK']])check(source.split(text).length===2,'exactly one '+name+' addition');
const begin=source.indexOf('        function fnMoveFinisFlight()'),end=source.indexOf('        function fnFinishFlight()',begin);
check(begin>0&&end>begin,'new handler placed before unmodified Finish');
const functions=source.slice(begin,end);
check((functions.match(/function fnMoveFinisFlight\(/g)||[]).length===1,'main handler defined once');
check((functions.match(/function fnMoveFinishFlight\(/g)||[]).length===1,'old handler alias defined once');
check(functions.includes('PKG_DaylyFlight_New&storeName=MOVEDATE_GOINGON_ByID'),'new package endpoint retained');
check(!functions.includes('packageName=A_TEST_SEARCH'),'no old package fallback for new action');
let scriptCount=0;const active=source.replace(/<%--[\s\S]*?--%>/g,'');
for(const m of active.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
 if(/\bsrc\s*=/.test(m[1]))continue;new vm.Script(m[2].replace(/<%[\s\S]*?%>/g,'null'));scriptCount++;
}
check(scriptCount>0,'all active inline scripts parse');
const arg=process.argv.find(x=>x.startsWith('--server-baseline='));
if(arg){
 const baseline=fs.readFileSync(arg.slice('--server-baseline='.length),'utf8').replace(/\r\n/g,'\n');
 const restored=source.replace(button,'').replace(vars,'').replace(functions,'').replace(clear,'').replace(attach,'')
  .replace(/    <!-- BEGIN DAYLY MOVE DATE BY ROW ID -->\n[\s\S]*?    <!-- END DAYLY MOVE DATE BY ROW ID -->\n/,'')
  .replace(/\n        \/\* BEGIN dayly route\/remark widths \*\/\n[\s\S]*?        \/\* END dayly route\/remark widths \*\/\n/,'');
 const hash=s=>crypto.createHash('sha256').update(s,'utf8').digest('hex');
 check(hash(restored)===hash(baseline),'removing the registered Move Date and route/remark CSS additions reproduces the server file exactly');
 console.log('PASS: server baseline preserved exactly outside registered UI additions. Normalized SHA256='+hash(baseline));
}
console.log('PASS:',checks,'server refresh/handler/PK retention checks;',scriptCount,'inline scripts parsed. No API/DB writes.');
