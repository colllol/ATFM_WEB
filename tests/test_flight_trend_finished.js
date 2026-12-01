'use strict';
const assert = require('assert/strict');
const fs = require('fs');
const path = require('path');
const api = require('../prjApplication/ReportNew/FlightTrendAnalysisFinished.js');
let checks = 0;
function check(fn) { fn(); checks++; }
function add(s, i) { return new Date(Date.parse(s + 'T00:00:00Z') + i * 86400000).toISOString().slice(0, 10); }
function fixture(overrides = {}, counts = {}) {
    const q = Object.assign({ from: '2026-11-19', to: '2026-11-21', period: 'DAY', compare: 'YEAR', airport: 'ALL', oper: 'ALL', permType: 'LD' }, overrides);
    const c = api.comparison(q.from, q.to, q.compare);
    const meta = { FROM_DATE: q.from, TO_DATE: q.to, COMPARE_FROM: c.from, COMPARE_TO: c.to, UTC_TODAY: '2026-11-22', PERIOD: q.period, COMPARE: q.compare, AIRPORT: q.airport, OPER: q.oper, PERMTYPE: q.permType };
    const rows = Object.entries(meta).map(([k, v]) => ({ ROW_KIND: 'META', ITEM_KEY: k, ITEM_VALUE: v }));
    for (const [side, from, to] of [['CURRENT', q.from, q.to], ['COMPARE', c.from, c.to]]) {
        let total = 0;
        for (let i = 0, s = from; s <= to; s = add(from, ++i)) {
            const n = counts[side] ? counts[side][i] || 0 : i + (side === 'CURRENT' ? 10 : 5);
            total += n;
            rows.push({ ROW_KIND: 'DAY', PERIOD_SIDE: side, ITEM_KEY: s, FLIGHT_COUNT: n, HAS_DATA: n ? 1 : 0 });
        }
        if (total) rows.push({ ROW_KIND: 'OPERATOR', PERIOD_SIDE: side, ITEM_KEY: 'HVN', FLIGHT_COUNT: total });
    }
    rows.push({ ROW_KIND: 'AIRPORT_OPTION', ITEM_KEY: 'VVNB' }, { ROW_KIND: 'OPER_OPTION', ITEM_KEY: 'HVN' });
    return { q, response: { Code: '00', ListValue: rows } };
}
function model(q, counts) { const f = fixture(q, counts); return api.build(api.parse(f.response, f.q)); }
check(() => assert.deepEqual(api.preset('30', new Date('2026-11-22T00:00:00Z')), { from: '2026-10-23', to: '2026-11-21' }));
check(() => assert.deepEqual(api.preset('7', new Date('2026-11-22T00:00:00Z')), { from: '2026-11-15', to: '2026-11-21' }));
check(() => assert.equal(api.preset('month', new Date('2026-11-01T00:00:00Z')).from, '2026-10-01'));
check(() => assert.equal(api.preset('year', new Date('2026-01-01T00:00:00Z')).from, '2025-01-01'));
check(() => assert.deepEqual(api.comparison('2024-02-28', '2024-03-01', 'YEAR'), { from: '2023-02-28', to: '2023-03-01' }));
check(() => assert.deepEqual(api.comparison('2025-02-28', '2025-03-01', 'YEAR'), { from: '2024-02-28', to: '2024-03-01' }));
check(() => assert.deepEqual(api.comparison('2026-03-01', '2026-03-07', 'PREVIOUS'), { from: '2026-02-22', to: '2026-02-28' }));
check(() => assert.equal(api.percent(5, 0), null));
check(() => assert.equal(api.percent(0, 0), null));
check(() => assert.equal(api.percent(20, 10), 100));
check(() => assert.equal(api.percent(0, 10), -100));
const f = fixture(), good = api.parse(f.response, f.q), m = api.build(good);
check(() => assert.deepEqual(m.totals, { CURRENT: 33, COMPARE: 18 }));
check(() => assert.equal(m.average, 11));
check(() => assert.deepEqual(m.rows.map(r => r.label), ['19/11', '20/11', '21/11']));
check(() => assert.deepEqual(m.rows.map(r => r.difference), [5, 5, 5]));
check(() => assert.equal(m.operators[0].delta, 15));
check(() => assert.equal(m.maxima[0].key, '2026-11-21'));
check(() => assert.equal(m.minima[0].key, '2026-11-19'));
check(() => assert.equal(m.weekdays.reduce((s, d) => s + d.total, 0), 33));
check(() => assert.equal(m.weekdays[3].average, 10));
check(() => assert.deepEqual(m.moving, [null, null, null]));
const gaps = model({}, { CURRENT: [10, 0, 20], COMPARE: [0, 0, 0] });
check(() => assert.equal(gaps.rows[1].CURRENT.total, null));
check(() => assert.equal(gaps.average, 15));
check(() => assert.deepEqual(gaps.coverage.COMPARE, { present: 0, days: 3 }));
check(() => assert.equal(gaps.rows[0].difference, null));
check(() => assert.equal(gaps.minima[0].CURRENT.total, 10));
check(() => assert.equal(model({}, { CURRENT: [0, 0, 0], COMPARE: [0, 0, 0] }).maxima.length, 0));
const leap = model({ from: '2025-02-28', to: '2025-03-01' });
check(() => assert.deepEqual(leap.rows.map(r => r.label), ['28/02', '29/02', '01/03']));
check(() => assert.equal(leap.rows[1].CURRENT.total, null));
check(() => assert.equal(leap.rows[1].COMPARE.total, 6));
check(() => assert.equal(leap.rows[2].COMPARE.total, 7));
check(() => assert.equal(leap.totals.COMPARE, 18));
const leap2 = model({ from: '2024-02-28', to: '2024-03-01' });
check(() => assert.equal(leap2.rows[1].COMPARE.total, null));
check(() => assert.equal(leap2.rows[2].COMPARE.total, 6));
const months = model({ from: '2026-10-23', to: '2026-11-21', period: 'MONTH' });
check(() => assert.equal(months.rows.length, 2));
check(() => assert.equal(months.rows[0].CURRENT.days, 9));
check(() => assert.equal(months.rows[1].CURRENT.days, 21));
const week = model({ from: '2026-11-01', to: '2026-11-15', period: 'WEEK' });
check(() => assert.deepEqual(week.rows.map(r => r.CURRENT.days), [7, 7, 1]));
check(() => assert.equal(week.rows[1].CURRENT.from, '2026-11-08'));
const rolling = model({ from: '2026-11-01', to: '2026-11-10' }, { CURRENT: [1,2,3,4,5,6,7,8,9,10], COMPARE: [1,2,3,4,5,6,7,8,9,10] });
check(() => assert.equal(rolling.moving[6], 4));
check(() => assert.equal(rolling.moving[9], 7));
const rollGap = model({ from: '2026-11-01', to: '2026-11-10' }, { CURRENT: [0,2,3,4,5,6,7,8,9,10] });
check(() => assert.equal(rollGap.moving[6], null));
check(() => assert.equal(rollGap.moving[7], 5));
for (const bad of [{ from: '2026-02-30' }, { to: '2026-11-22' }, { from: '2027-01-01' }, { period: 'BAD' }, { compare: 'BAD' }, { airport: "X' OR 1=1" }, { oper: '<script>' }, { permType: 'NO' }, { from: '2020-01-01' }])
    check(() => assert.throws(() => api.validate(Object.assign({}, f.q, bad), '2026-11-22')));
for (const edit of [
    r => { r.Code = '-99'; }, r => { r.ListValue = null; }, r => { r.ListValue.pop(); r.ListValue.push(r.ListValue[0]); },
    r => { r.ListValue.find(x => x.ROW_KIND === 'DAY').FLIGHT_COUNT = -1; },
    r => { r.ListValue.find(x => x.ROW_KIND === 'DAY').HAS_DATA = 0; },
    r => { r.ListValue.find(x => x.ROW_KIND === 'DAY').ITEM_KEY = '2026-02-30'; },
    r => { r.ListValue = r.ListValue.filter(x => x.ROW_KIND !== 'OPERATOR'); },
    r => { r.ListValue.find(x => x.ITEM_KEY === 'COMPARE_FROM').ITEM_VALUE = '2025-11-18'; },
    r => { r.ListValue.find(x => x.ITEM_KEY === 'AIRPORT').ITEM_VALUE = 'VVTS'; },
    r => { r.ListValue.find(x => x.ROW_KIND === 'DAY').FLIGHT_COUNT = null; },
    r => { r.ListValue.find(x => x.ROW_KIND === 'DAY').FLIGHT_COUNT = 0.1; },
    r => { r.ListValue = r.ListValue.filter(x => !(x.ROW_KIND === 'DAY' && x.ITEM_KEY === '2026-11-19')); }
]) check(() => { const response = JSON.parse(JSON.stringify(f.response)); edit(response); assert.throws(() => api.parse(response, f.q)); });
check(() => assert.deepEqual(api.payload(f.q), { P_MODE: 'SUMMARY', P_FROM_DATE: '2026-11-19', P_TO_DATE: '2026-11-21', P_PERIOD: 'DAY', P_COMPARE: 'YEAR', P_YEARS: '', P_AIRPORT: 'ALL', P_OPER: 'ALL', P_PERMTYPE: 'LD', P_DETAIL_SIDE: 'CURRENT', P_DETAIL_FROM: '', P_DETAIL_TO: '', P_PAGE_INDEX: 0, P_PAGE_SIZE: 100 }));
check(() => assert.equal(api.payload(f.q, { side: 'COMPARE', from: '2025-11-19', to: '2025-11-20', page: 2 }).P_PAGE_INDEX, 2));
for (const type of ['line', 'bar', 'area']) check(() => {
    const svg = api.plot(gaps, type, true); assert.match(svg, /<svg/); assert.equal((svg.match(/data-point=/g) || []).length, 3); assert.doesNotMatch(svg, /NaN|Infinity|undefined/);
});
check(() => assert.equal((api.plot(gaps, 'line').match(/<polyline/g) || []).length, 2)); // no bridge across missing middle day
const states = [], requests = [];
function fakeAjax() { const handlers = {}, req = { done: fn => { handlers.done = fn; return req; }, fail: fn => { handlers.fail = fn; return req; }, abort: () => {}, resolve: r => handlers.done(r), failNow: s => handlers.fail({}, s) }; requests.push(req); return req; }
const l = api.loader(fakeAjax, s => states.push(s));
l.run({}, r => r); l.run({}, r => r);
check(() => { requests[0].resolve('old'); assert.equal(states.length, 2); });
check(() => { requests[1].resolve('new'); assert.equal(states.at(-1).value, 'new'); });
l.run({}, () => { throw new Error('bad cursor'); });
check(() => { requests[2].resolve({}); assert.equal(states.at(-1).error, 'bad cursor'); });
l.run({}, r => r); l.cancel();
check(() => { requests[3].resolve('closed'); assert.equal(states.at(-1).loading, true); });
l.run({}, r => r);
check(() => { requests[4].failNow('timeout'); assert.match(states.at(-1).error, /thời gian/); });
check(() => { const fail = api.loader(() => { throw new Error('missing transport'); }, s => states.push(s)); fail.run({}, r => r); assert.equal(states.at(-1).error, 'missing transport'); });
const aspx = fs.readFileSync(path.join(__dirname, '../prjApplication/ReportNew/FlightTrendAnalysis.aspx'), 'utf8');
check(() => assert.match(aspx, /FlightTrendAnalysisFinished\.js\?v=20261122-2/));
check(() => assert.doesNotMatch(aspx, /src=.*(?:ReportNew\.js|FlightTrendAnalysis\.js)/));
check(() => assert.match(aspx, /Inherits="prjApplication\.ReportNew\.FlightTrendAnalysis"/));
console.log('PASS:', checks, 'finished-flight trend JavaScript/API/calendar/stale-response checks.');
