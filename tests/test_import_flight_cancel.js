'use strict';
const assert=require('assert/strict');
const api=require('../prjApplication/Tool/ImportFlightCancel.js');
let checks=0;
function eq(a,b){assert.deepEqual(a,b);checks++;}
function bad(fn){assert.throws(fn);checks++;}
function line(date='11/7/2026',call=' h v n-123 ',from='v v n b',to='VVTS',etd='800',perm='',remark=''){
    return ['1',date,call,from,to,etd,perm,remark].join('\t');
}
for(const s of ['11/07/2026','11/7/2026','11-Jul-26','11-JUL-26'])eq(api.parseDate(s),{iso:'2026-07-11',canonical:'11-Jul-26'});
eq(api.parseDate('29/2/2024').canonical,'29-Feb-24');
eq(api.parseDate('1-Jan-50').iso,'1950-01-01');
eq(api.parseDate('31-Dec-49').iso,'2049-12-31');
eq(api.parseDate('2026-07-11',true).iso,'2026-07-11');
for(const s of ['29/2/2026','31/4/2026','11-XYZ-26','0/1/2026','11/7/2050','2026-07-11',''])bad(()=>api.parseDate(s));
for(const s of ['0800','800','8:00','08:00','08:00:00',"'0800"])eq(api.parseTime(s),'0800');
eq(api.parseTime('',true),'');eq(api.parseTime('0000'),'0000');eq(api.parseTime('2359'),'2359');
for(const s of ['','2400','1260','12345','8:1','08:00:01','-0800'])bad(()=>api.parseTime(s));
const header='STT\tFLIGHTDATE\tCALLSIGN\tFROM_AIRP\tTO_AIRP\tETD\tETD_PERM\tREMARK';
const header7='STT\tFLIGHTDATE\tCALLSIGN\tFROM_AIRP\tTO_AIRP\tETD\tREMARK';
const headerVi='STT\tNgày bay\tSố hiệu chuyến bay\tSân bay đi\tSân bay đến\tGiờ cất cánh\tGhi chú';
function seven(cells){return cells.join('\t');}
const sampleRemark='Co ca PHEP va SLOT (2) nhung khong co KHB Hang';
const samples=[['1','02-Nov-26','HVN1641','VVNB','VVCA','0010',sampleRemark],['2','02-Nov-26','HVN1820','VVPQ','VVTS','0015',sampleRemark],
    ['3','02-Nov-26','HVN158','VVDN','VVNB','0100',sampleRemark],['4','02-Nov-26','HVN1620','VVPC','VVNB','0110',sampleRemark]];
for(const prefix of ['',header7+'\n',headerVi+'\n']){
    const result=api.parseInput(prefix+samples.map(seven).join('\n'),'HVN');
    eq(result.errors,[]);eq(result.rows.map(r=>r.status),['READY','READY','READY','READY']);
    eq(result.rows.map(r=>r.data.ETD_PERM),['','','','']);eq(result.rows.map(r=>r.data.REMARK),Array(4).fill(sampleRemark));
    eq(result.rows.map(r=>r.data.ETD),['0010','0015','0100','0110']);eq(result.rows[0].data.FLIGHTDATE,'2026-11-02');
}
for(const note of ['', '0900', '0', 'Giữ nguyên nội dung']){
    const result=api.parseInput(seven(samples[0].slice(0,6).concat([note])),'HVN');
    eq([result.rows[0].status,result.rows[0].data.ETD_PERM,result.rows[0].data.REMARK],['READY','',note]);
}
const emptyAirport=api.parseInput(seven(['1','02-Nov-26','HVN1641','','VVCA','0010',sampleRemark]),'HVN').rows[0];
eq([emptyAirport.status,emptyAirport.data.FROM_AIRP,emptyAirport.data.TO_AIRP,emptyAirport.data.ETD,emptyAirport.data.REMARK],['INVALID','','VVCA','0010',sampleRemark]);
const quoted7=api.parseInput(seven(samples[0].slice(0,6).concat(['"a\tb\nc ""d"""'])),'HVN').rows[0];
eq([quoted7.status,quoted7.data.ETD_PERM,quoted7.data.REMARK],['READY','','a\tb\nc "d"']);
eq(api.parseInput(seven(samples[0].slice(0,6).concat(['é'.repeat(251)])),'HVN').rows[0].status,'INVALID');
const explicitTime=api.parseInput(header+'\n'+seven(samples[0].slice(0,6).concat(['0900'])),'HVN').rows[0];
eq([explicitTime.status,explicitTime.data.ETD_PERM,explicitTime.data.REMARK],['READY','0900','']);
const explicit7Time=api.parseInput(header.split('\t').slice(0,7).join('\t')+'\n'+seven(samples[0].slice(0,6).concat(['0900'])),'HVN').rows[0];
eq([explicit7Time.status,explicit7Time.data.ETD_PERM,explicit7Time.data.REMARK],['READY','0900','']);
const mixed=api.parseInput(seven(samples[0])+'\n'+seven(samples[0].slice(0,6).concat(['',sampleRemark])),'HVN');
eq(mixed.rows.map(r=>r.status),['READY','DUPLICATE']);
eq(api.parseInput(seven(samples[0].slice(0,6)),'HVN').rows[0].status,'READY');
let p=api.parseInput(header+'\r\n'+line('11/7/2026',undefined,undefined,undefined,'800','','giữ nguyên chữ thường'),'h v n');
eq(p.errors,[]);eq(p.rows[0].line,2);eq(p.rows[0].status,'READY');
eq(p.rows[0].data,{ROW_NO:2,FLIGHTDATE:'2026-07-11',CALLSIGN:'HVN123',FROM_AIRP:'VVNB',TO_AIRP:'VVTS',ETD:'0800',ETD_PERM:'',REMARK:'giữ nguyên chữ thường',OPER_ID:'HVN'});
p=api.parseInput(line('11/7/2026','HVN123','VVNB','','0800','0900','end'),'HVN');
eq(p.rows[0].status,'INVALID');eq(p.rows[0].data.TO_AIRP,'');eq(p.rows[0].data.ETD,'0800');eq(p.rows[0].data.ETD_PERM,'0900');eq(p.rows[0].data.REMARK,'end');
const quoted=line('11/7/2026','HVN123','VVNB','VVTS','0800','','"a\tb\r\nc ""d"""');
p=api.parseInput(quoted+'\r\n'+line('12/7/2026'),'HVN');
eq(p.rows[0].data.REMARK,'a\tb\nc "d"');eq(p.rows[1].line,3);eq(p.rows.every(r=>r.status==='READY'),true);
eq(api.parseInput(line()+'\textra','HVN').rows[0].status,'INVALID');
eq(api.parseInput(header.replace('ETD_PERM','REMARK').replace(/REMARK$/,'ETD_PERM')+'\n'+line(),'HVN').errors.length,1);
eq(api.parseInput(header,'HVN').errors.length,1);
eq(api.parseInput('x'.repeat(1000001),'HVN').rows.length,0);
eq(api.parseInput(line().slice(2),'HVN').rows[0].status,'INVALID');
eq(api.parseInput(line().replace(/^1/,''),'HVN').rows[0].status,'READY');
eq(api.parseInput(line(),'').rows[0].status,'INVALID');
eq(api.parseInput(line('11/7/2026','HVN123','VVNB','VVTS','0800','','é'.repeat(251)),'HVN').rows[0].status,'INVALID');
p=api.parseInput(line()+'\n'+line('11-JUL-26'),'HVN');eq(p.rows.map(r=>r.status),['READY','DUPLICATE']);
p=api.parseInput(line()+'\n'+line('11/7/2026',undefined,undefined,undefined,'0900'),'HVN');eq(p.rows.map(r=>r.status),['READY','INVALID']);
p=api.parseInput(line('11/7/2026','HVN123','HAN','SGN')+'\n'+line('11/7/2026','HVN123','VVNB','VVTS'),'HVN');
p.rows[0].data.FROM_AIRP='VVNB';p.rows[0].data.TO_AIRP='VVTS';api.deduplicate(p.rows);eq(p.rows[1].status,'DUPLICATE');
const many=api.parseInput(Array.from({length:32},(_,i)=>line('11/7/2026','HVN'+i,'VVNB','VVTS','0800','','é'.repeat(200))).join('\n'),'HVN').rows;
const groups=api.chunkRows(many);eq(groups.flat().length,32);eq(groups.every(g=>g.length<=10&&api.bytes(JSON.stringify(g.map(r=>r.data)))<=3500),true);
const r=api.parseInput(line(),'HVN').rows[0];
const result={ROW_NO:1,STATUS:'READY',ID:null,FLIGHTDATE:'11-Jul-26',FLIGHTDATE_ISO:'2026-07-11',...r.data,FROM_AIRP:'VVNB',TO_AIRP:'VVTS'};result.FLIGHTDATE='11-Jul-26';
eq(api.readResults({Code:'00',ListValue:[result]},[r],'VALIDATE').length,1);
bad(()=>api.readResults({Code:'-99'},[r],'VALIDATE'));
bad(()=>api.readResults({Code:'00',ListValue:[]},[r],'IMPORT'));
bad(()=>api.readResults({Code:'00',ListValue:[{...result,STATUS:'SAVED',ID:null}]},[r],'IMPORT'));
bad(()=>api.readResults({Code:'00',ListValue:[{...result,FLIGHTDATE_ISO:'2026-07-12'}]},[r],'VALIDATE'));
bad(()=>api.readResults({Code:'00',ListValue:[{ROW_NO:0,STATUS:'ERROR',MESSAGE:'bad'}]},[r],'VALIDATE'));
api.mergeResults([r],[{...result,STATUS:'SAVED',ID:123}]);eq([r.status,r.id,r.dateLabel],['SAVED',123,'11-Jul-26']);
console.log('PASS:',checks,'parser, validation, duplicate, chunk and API-contract assertions.');
