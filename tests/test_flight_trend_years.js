'use strict';
const assert = require('assert/strict');
const api = require('../prjApplication/ReportNew/FlightTrendAnalysisFinished.js');
let checks = 0;
function check(fn) { fn(); checks++; }
function add(s, n) { return new Date(Date.parse(s + 'T00:00:00Z') + n * 86400000).toISOString().slice(0, 10); }
function fixture(overrides = {}, counts = {}) {
    const q = api.validate(Object.assign({from:'2026-11-19',to:'2026-11-21',period:'DAY',compare:'YEARS',years:[2025,2024,2023],airport:'ALL',oper:'ALL',permType:'LD'},overrides), '2026-11-22');
    const periods = api.periodList(q), base = periods[1];
    const meta = {FROM_DATE:q.from,TO_DATE:q.to,COMPARE_FROM:base.from,COMPARE_TO:base.to,UTC_TODAY:'2026-11-22',PERIOD:q.period,COMPARE:q.compare,YEARS:q.compare==='YEARS'?q.years.join(','):'',AIRPORT:q.airport,OPER:q.oper,PERMTYPE:q.permType};
    const rows = Object.entries(meta).map(([k,v])=>({ROW_KIND:'META',ITEM_KEY:k,ITEM_VALUE:v}));
    periods.forEach((p,index)=>{
        rows.push({ROW_KIND:'PERIOD',PERIOD_SIDE:p.side,ITEM_KEY:p.from.slice(0,4),ITEM_VALUE:p.from+'|'+p.to});
        let total=0;
        for(let i=0,s=p.from;s<=p.to;s=add(p.from,++i)){
            const n=counts[p.side]?counts[p.side][i]||0:10-index*2+i;
            total+=n;rows.push({ROW_KIND:'DAY',PERIOD_SIDE:p.side,ITEM_KEY:s,FLIGHT_COUNT:n,HAS_DATA:n?1:0});
        }
        if(total)rows.push({ROW_KIND:'OPERATOR',PERIOD_SIDE:p.side,ITEM_KEY:'HVN',FLIGHT_COUNT:total});
    });
    rows.push({ROW_KIND:'AIRPORT_OPTION',ITEM_KEY:'VVNB'},{ROW_KIND:'OPER_OPTION',ITEM_KEY:'HVN'});
    return {q,response:{Code:'00',ListValue:rows}};
}
function build(q, counts){const f=fixture(q,counts);return api.build(api.parse(f.response,f.q));}
check(()=>assert.deepEqual(api.years('2019,2025,2024','2026-01-01'),[2025,2024,2019]));
check(()=>assert.deepEqual(api.comparison('2026-11-19','2026-11-21','YEARS',[2019]),{from:'2019-11-19',to:'2019-11-21'}));
check(()=>assert.deepEqual(api.comparison('2024-02-29','2024-02-29','YEARS',[2023]),{from:'2023-02-28',to:'2023-02-28'}));
check(()=>assert.equal(api.periodList(fixture({from:'2025-12-01',to:'2026-01-05',years:[2023]}).q)[1].to,'2024-01-05'));
for(const value of ['',[],[2025,2025],[2026],[2027],[1899],[2025,2024,2023,2022,2021,2020],'2025, 2024','2025,2024 OR 1=1',[2025.5]]) check(()=>assert.throws(()=>api.years(value,'2026-01-01')));
check(()=>assert.throws(()=>fixture({from:'2025-01-01',to:'2026-01-02',period:'MONTH',years:[2024]}),/366/));
const f=fixture(),m=api.build(api.parse(f.response,f.q));
check(()=>assert.deepEqual(m.periods.map(p=>p.side),['CURRENT','Y2025','Y2024','Y2023']));
check(()=>assert.deepEqual(m.periods.map(p=>p.id),['CURRENT','COMPARE','Y2024','Y2023']));
check(()=>assert.deepEqual(m.periods.map(p=>p.total),[33,27,21,15]));
check(()=>assert.equal(m.baseline.year,2025));
check(()=>assert.equal(m.rows[0].Y2024.total,6));
check(()=>assert.equal(m.rows[2].Y2023.total,6));
check(()=>assert.equal(m.rows[0].difference,2));
check(()=>assert.equal(m.operators[0].delta,6));
check(()=>assert.equal(m.periods[2].average,7));
check(()=>assert.deepEqual(m.totals,{CURRENT:33,COMPARE:27}));
check(()=>assert.equal(api.payload(f.q).P_YEARS,'2025,2024,2023'));
check(()=>assert.equal(api.payload(f.q,{side:'Y2024',from:'2024-11-20',to:'2024-11-20',page:0}).P_DETAIL_SIDE,'Y2024'));
const leap=build({from:'2025-02-28',to:'2025-03-01',years:[2024,2023,2019]});
check(()=>assert.deepEqual(leap.rows.map(b=>b.label),['28/02','29/02','01/03']));
check(()=>assert.equal(leap.rows[1].CURRENT.total,null));
check(()=>assert.equal(leap.rows[1].COMPARE.total,9));
check(()=>assert.equal(leap.rows[1].Y2023.total,null));
check(()=>assert.equal(leap.rows[2].Y2023.total,7));
check(()=>assert.equal(leap.periods[1].coverage.days,3));
const extraLeap=build({from:'2026-02-28',to:'2026-03-01',years:[2025,2024,2023]});
check(()=>assert.equal(extraLeap.rows[1].Y2024.total,7));
check(()=>assert.equal(extraLeap.rows[1].COMPARE.total,null));
check(()=>assert.equal(extraLeap.rows[2].Y2024.total,8));
check(()=>assert.equal(extraLeap.moving.length,extraLeap.rows.length));
const empty=build({}, {Y2024:[0,0,0]});
check(()=>assert.equal(empty.periods[2].average,null));
check(()=>assert.equal(empty.rows[0].Y2024.total,null));
check(()=>assert.equal(empty.periods[2].coverage.present,0));
const weekly=build({from:'2026-11-01',to:'2026-11-15',period:'WEEK'});
check(()=>assert.equal(weekly.rows.length,3));
check(()=>assert.deepEqual(weekly.rows.map(b=>b.Y2023.days),[7,7,1]));
const monthly=build({from:'2026-10-23',to:'2026-11-21',period:'MONTH'});
check(()=>assert.equal(monthly.rows[0].Y2023.days,9));
check(()=>assert.equal(monthly.rows[1].Y2024.days,21));
check(()=>assert.equal(monthly.periods[2].total,monthly.rows.reduce((n,b)=>n+b.Y2024.total,0)));
for(const type of ['line','bar','area'])check(()=>{const svg=api.plot(m,type,true);assert(!/NaN|undefined|Infinity/.test(svg));assert(svg.includes('#16b89a'));assert(svg.includes('#8b70d8'));});
check(()=>assert.equal((api.plot(m,'line').match(/<polyline/g)||[]).length,4));
check(()=>assert.equal((api.plot(m,'line',false,{Y2024:true}).match(/<polyline/g)||[]).length,3));
check(()=>assert(!api.plot(m,'bar',false,{Y2024:true}).includes('fill="#16b89a"')));
check(()=>assert(!/NaN|Infinity/.test(api.plot(m,'bar',true,Object.fromEntries(m.periods.map(p=>[p.id,true]))))));
for(const edit of [
    r=>r.ListValue.find(x=>x.ITEM_KEY==='YEARS').ITEM_VALUE='2025,2023,2024',
    r=>r.ListValue.find(x=>x.ITEM_KEY==='COMPARE_FROM').ITEM_VALUE='2024-11-19',
    r=>r.ListValue.find(x=>x.ROW_KIND==='PERIOD'&&x.PERIOD_SIDE==='Y2024').ITEM_VALUE='2024-11-18|2024-11-21',
    r=>r.ListValue=r.ListValue.filter(x=>!(x.ROW_KIND==='PERIOD'&&x.PERIOD_SIDE==='Y2023')),
    r=>r.ListValue.push(Object.assign({},r.ListValue.find(x=>x.ROW_KIND==='PERIOD'))),
    r=>r.ListValue.push({ROW_KIND:'DAY',PERIOD_SIDE:'Y2019',ITEM_KEY:'2019-11-19',FLIGHT_COUNT:10,HAS_DATA:1}),
    r=>r.ListValue.find(x=>x.ROW_KIND==='DAY'&&x.PERIOD_SIDE==='Y2023').FLIGHT_COUNT=999,
    r=>r.ListValue=r.ListValue.filter(x=>!(x.ROW_KIND==='DAY'&&x.PERIOD_SIDE==='Y2024'&&x.ITEM_KEY==='2024-11-20')),
    r=>r.ListValue.find(x=>x.ROW_KIND==='DAY'&&x.PERIOD_SIDE==='Y2024').HAS_DATA=0
])check(()=>{const response=JSON.parse(JSON.stringify(f.response));edit(response);assert.throws(()=>api.parse(response,f.q));});
check(()=>assert.throws(()=>api.parse(f.response,Object.assign({},f.q,{years:[2025,2023]}))));
check(()=>assert.throws(()=>api.parse({Code:'-99',Message:'test backend failure',ListValue:[]},f.q),/test backend failure/));
check(()=>assert.equal(build({compare:'YEAR',years:undefined}).periods.length,2));
check(()=>assert.equal(build({compare:'PREVIOUS',years:undefined}).baseline.label,'Kỳ liền trước'));
console.log('PASS:',checks,'multi-year calendar/baseline/series/gaps/validation/payload checks.');
