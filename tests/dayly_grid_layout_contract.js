'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const assert = require('assert/strict');
const root = path.join(__dirname, '..');
const expected = [
    ['actions', 56], ['stt', 32], ['letter', 42], ['perm', 170], ['registration', 85],
    ['callsign', 85], ['from', 68], ['to', 68], ['etd', 54], ['eobt', 54],
    ['eta', 54], ['atd', 54], ['ata', 54], ['route', 100], ['route-fpl', 80],
    ['craft-t', 35], ['craft-p', 35], ['purpose', 68], ['remark', 80], ['via', 0]
];
function read(target) {
    const source = fs.readFileSync(target || path.join(root, 'prjApplication/Day_Flights/DaylyFlight.aspx'), 'utf8').replace(/\r\n/g, '\n');
    const block = source.match(/        \/\* BEGIN unified dayly grid layout \*\/\n[\s\S]*?        \/\* END unified dayly grid layout \*\/\n\n/);
    assert.ok(block, 'One unified sizing block is required');
    const widths = new Map([...block[0].matchAll(/--dayly-w-([a-z-]+):\s*(\d+)px;/g)].map(m => [m[1], +m[2]]));
    const table = source.match(/<table id="grdSource"[\s\S]*?<\/table>/)[0];
    const group = table.match(/<colgroup id="dayly-grid-columns">([\s\S]*?)<\/colgroup>/);
    assert.ok(group, 'Explicit column group required');
    const columns = [...group[1].matchAll(/<col\b[^>]*class="dayly-col-([a-z-]+)"[^>]*--dayly-col-width: var\(--dayly-w-([a-z-]+)\)/g)];
    const head = table.slice(table.indexOf('<thead>'), table.indexOf('</thead>')).replace(/<%--[\s\S]*?--%>/g, '').replace(/<!--[\s\S]*?-->/g, '');
    const rows = [...head.matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/g)];
    const labels = [...rows.at(-1)[1].matchAll(/<th\b[^>]*>([\s\S]*?)<\/th>/g)].map(m => m[1].replace(/<[^>]+>/g, '').trim());
    const filters = [...rows[0][1].matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/g)];
    return { source, css: block[0], widths, columns, table, labels, filters };
}
function run(focus, target) {
    const data = read(target), { source, css, widths, columns, table, labels, filters } = data;
    let checks = 0;
    const check = (value, message) => { assert.ok(value, message); checks++; };
    check(source.split('/* BEGIN unified dayly grid layout */').length === 2, 'Single sizing authority');
    check(widths.size === 20 && columns.length === 20 && labels.length === 20, 'All 20 columns explicitly represented');
    expected.forEach(([name, value], i) => {
        check(widths.get(name) === value, 'Current width retained: ' + name);
        check(columns[i][1] === name && columns[i][2] === name, 'Class/variable mapping: ' + name);
    });
    const sum = css.match(/--dayly-columns-width:\s*calc\(([^;]+)\);/)[1];
    const names = [...sum.matchAll(/var\(--dayly-w-([a-z-]+)\)/g)].map(m => m[1]);
    check(names.join(',') === expected.map(c => c[0]).join(','), 'Each column counted exactly once');
    check([...widths.values()].reduce((n, w) => n + w, 0) === 1274, 'Visible column total is 1274px');
    for (const property of ['width', 'min-width', 'max-width']) check(css.includes(property + ': calc(var(--dayly-columns-width) + 2px) !important;'), 'Table ' + property + ' equals sum plus border');
    check(css.includes('box-sizing: border-box;') && css.includes('border-spacing: 0 !important;')
        && css.includes('border-width: 1px;') && css.includes('border-style: solid;'), 'Two-pixel border accounting explicit');
    check(!/<col\b[^>]*span=/.test(table), 'No partial/spanning column definitions');
    check(!/\bstyle="width:/.test(table), 'Header/filter inline width hints removed');
    const styles = [...source.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi)].map(m => m[1]).join('\n').replace(/\/\*[\s\S]*?\*\//g, '');
    for (const rule of styles.matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
        const selectors = rule[1].split(',').map(s => s.trim());
        if (!selectors.some(s => s.includes('#grdSource'))) continue;
        const sizing = [...rule[2].matchAll(/(?:^|[;\n])\s*(width|min-width|max-width):\s*([^;\n}]+)/g)];
        for (const declaration of sizing) {
            if (selectors.some(s => /#grdSource$/.test(s))) check(declaration[2].includes('--dayly-columns-width'), 'No competing table sizing');
            if (declaration[2].includes('%')) check(selectors.every(s => /input|select|#ddlLetter_Type/.test(s)), 'Percentage sizing limited to controls, not table columns');
        }
    }
    check(!/BEGIN compact dayly|BEGIN wider dayly|BEGIN balanced dayly|\/\* Riêng/.test(source), 'Old per-column sizing overrides removed');
    check(source.includes('overflow: auto !important;') && source.includes('columnWidths.push(referenceRow.cells[i].getBoundingClientRect().width)'), 'Scroll container and measured sticky offsets retained');
    check(/#grdSource tr td:last-child\s*\{\s*display: none;/.test(source) && widths.get('via') === 0, 'Hidden VIA stays hidden and consumes no width');
    if (focus === 'actions' || focus === 'all') {
        check(css.includes('var(--dayly-w-actions) + var(--dayly-w-stt) + var(--dayly-w-letter)'), 'Merged header sums first three widths');
        check(widths.get('actions') >= 3 * 14 + 2 * 2 + 2 * 2 + 2, 'Three compact icons fit action cell');
        for (const id of ['btnInput', 'btnSave', 'btnClearInput', 'ddlLetter_Type']) check(table.includes('id="' + id + '"'), 'Existing control retained: ' + id);
        for (const value of ['FPL', 'DEP', 'DLA', 'CHG', 'CNL', 'ARR']) check(table.includes('value="' + value + '"'), 'Filter retained: ' + value);
    }
    if (focus === 'time' || focus === 'all') {
        for (const [i, label, id] of [[9, 'ETD', 'txtETD'], [10, 'EOBT', 'txtPtd'], [11, 'ETA', 'txtETA'], [12, 'ATD', 'txtAtd'], [13, 'ATA', 'txtATA']]) {
            check(labels[i - 1] === label && filters[i - 3][1].includes('id="' + id + '"'), 'Time/filter mapping: ' + label);
            check(filters[i - 3][1].includes('maxlength="6"'), 'Six-digit contract: ' + label);
        }
        check(54 - (2 * 1 + 2) - (2 * 1 + 2) >= 6 * 7.3, 'Room for six digits without reducing 13px font');
        check(!/font-size:/.test(css.slice(css.indexOf('td:nth-child(n+9)')).split('}')[0]), 'Time font not reduced');
    }
    if (focus === 'route' || focus === 'all') {
        for (const [i, label, id] of [[14, 'ROUTE', 'txtROUTE'], [15, 'ROUTE_FPL', 'txtROUTE_TP'], [16, 'CRAFT_T', 'ddlCRAFT_T'], [17, 'CRAFT_P', 'ddlCRAFT_TP'], [19, 'REMARK', 'txtREMARK']]) check(labels[i - 1] === label && filters[i - 3][1].includes('id="' + id + '"'), 'Route/craft/remark mapping: ' + label);
    }
    const hashArg = process.argv.find(arg => arg.startsWith('--scripts-sha='));
    if (hashArg) {
        const scripts = [...source.matchAll(/<script\b[^>]*>[\s\S]*?<\/script>/gi)].map(m => m[0]).join('\n');
        check(crypto.createHash('sha256').update(scripts).digest('hex') === hashArg.slice('--scripts-sha='.length), 'All business scripts preserved');
    }
    console.log('PASS: ' + checks + ' unified DaylyFlight ' + focus + ' layout checks; table sum 1274px + 2px border.');
    return data;
}
module.exports = { read, run, expected };
