'use strict';
// One-time source migration/staging helper; not a runtime dependency.
const fs = require('fs');
const path = require('path');
const columns = [
    ['actions', 56], ['stt', 32], ['letter', 42], ['perm', 170], ['registration', 85],
    ['callsign', 85], ['from', 68], ['to', 68], ['etd', 54], ['eobt', 54],
    ['eta', 54], ['atd', 54], ['ata', 54], ['route', 100], ['route-fpl', 80],
    ['craft-t', 35], ['craft-p', 35], ['purpose', 68], ['remark', 80], ['via', 0]
];
const config = columns.map(([name, width]) => '            --dayly-w-' + name + ': ' + width + 'px;').join('\n');
const sum = columns.map(([name]) => 'var(--dayly-w-' + name + ')').join(' + ');
const canonicalCss = `        /* BEGIN unified dayly grid layout */
        /* Change only these 20 values. The table width is their sum, not 100%. */
        #table-container #grdSource {
${config}
            /* VIA is already hidden; do not reserve space for that column. */
            --dayly-columns-width: calc(${sum});
            width: calc(var(--dayly-columns-width) + 2px) !important;
            min-width: calc(var(--dayly-columns-width) + 2px) !important;
            max-width: calc(var(--dayly-columns-width) + 2px) !important;
            box-sizing: border-box;
            table-layout: fixed;
            border-collapse: separate !important;
            border-spacing: 0 !important;
            border-width: 1px;
            border-style: solid;
        }

        #table-container #grdSource col { width: var(--dayly-col-width) !important; }

        #table-container #grdSource thead tr > *,
        #table-container #grdSource tbody > tr > td {
            box-sizing: border-box;
            width: auto !important;
            min-width: 0 !important;
            max-width: none !important;
            padding-left: 2px !important;
            padding-right: 2px !important;
        }

        #table-container #grdSource thead tr.Spec > td[colspan="3"] {
            width: calc(var(--dayly-w-actions) + var(--dayly-w-stt) + var(--dayly-w-letter)) !important;
            min-width: calc(var(--dayly-w-actions) + var(--dayly-w-stt) + var(--dayly-w-letter)) !important;
            max-width: calc(var(--dayly-w-actions) + var(--dayly-w-stt) + var(--dayly-w-letter)) !important;
            padding-left: 6px !important;
            padding-right: 6px !important;
        }

        #table-container #grdSource thead tr.Spec input[type="text"],
        #table-container #grdSource tbody input[type="text"] {
            box-sizing: border-box;
            width: 100% !important;
            /* This also constrains old inline width:55px!important inputs. */
            min-width: 100% !important;
            max-width: 100% !important;
            padding-left: 1px !important;
            padding-right: 1px !important;
        }

        #table-container #grdSource thead tr.Spec > td:nth-child(n+7):nth-child(-n+11),
        #table-container #grdSource thead tr:last-child > th:nth-child(n+9):nth-child(-n+13),
        #table-container #grdSource tbody > tr > td:nth-child(n+9):nth-child(-n+13) {
            padding-left: 1px !important;
            padding-right: 1px !important;
        }

        #table-container #grdSource tbody > tr > td:nth-child(n+9):nth-child(-n+13) input {
            font-variant-numeric: tabular-nums;
        }

        #table-container #grdSource thead tr:last-child > th:nth-child(2),
        #table-container #grdSource tbody > tr > td:nth-child(2) {
            padding-left: 0 !important;
            padding-right: 0 !important;
            text-align: center;
        }

        #table-container #grdSource thead tr:last-child > th:nth-child(3),
        #table-container #grdSource tbody > tr > td:nth-child(3),
        #table-container #grdSource thead tr.Spec > td:nth-child(n+14):nth-child(-n+15),
        #table-container #grdSource thead tr:last-child > th:nth-child(n+16):nth-child(-n+17),
        #table-container #grdSource tbody > tr > td:nth-child(n+16):nth-child(-n+17) {
            padding-left: 1px !important;
            padding-right: 1px !important;
        }

        #table-container #grdSource thead tr:last-child > th:nth-child(n+16):nth-child(-n+17) {
            white-space: normal;
            overflow-wrap: anywhere;
            line-height: 1;
        }

        #table-container #grdSource tbody > tr > td:nth-child(n+16):nth-child(-n+17) {
            padding-left: 0 !important;
            padding-right: 0 !important;
        }

        #table-container #grdSource tbody > tr > td:nth-child(n+16):nth-child(-n+17) input {
            padding-left: 0 !important;
            padding-right: 0 !important;
        }

        #table-container #grdSource #ddlLetter_Type {
            box-sizing: border-box;
            width: calc(var(--dayly-w-letter) - 4px) !important;
            min-width: 0 !important;
            max-width: 100% !important;
            padding-left: 1px !important;
            padding-right: 0 !important;
            font-size: 11px !important;
        }

        #table-container #grdSource tbody > tr > td:first-child {
            white-space: nowrap;
            text-overflow: clip;
        }
        #table-container #grdSource tbody > tr > td:first-child .action-buttons {
            display: inline-flex;
            align-items: center;
            flex-wrap: nowrap;
            gap: 2px;
            width: auto !important;
            max-width: none !important;
            white-space: nowrap;
        }
        #table-container #grdSource tbody > tr > td:first-child .action-buttons > a {
            display: inline-flex;
            flex: 0 0 14px;
            width: 14px !important;
            margin: 0 !important;
            align-items: center;
            justify-content: center;
        }
        #table-container #grdSource tbody > tr > td:first-child .action-buttons i {
            font-size: 13px !important;
            line-height: 1;
        }
        /* END unified dayly grid layout */

`;
const colgroup = '                <colgroup id="dayly-grid-columns">\n'
    + columns.map(([name]) => '                    <col class="dayly-col-' + name + '" style="--dayly-col-width: var(--dayly-w-' + name + ');" />').join('\n')
    + '\n                </colgroup>\n';

function refactor(input) {
    let source = input.replace(/\r\n/g, '\n');
    if (source.includes('/* BEGIN unified dayly grid layout */')) return source;
    function replace(before, after) {
        if (!before || source.split(before).length !== 2) throw Error('Ambiguous source fragment');
        source = source.replace(before, () => after);
    }
    function removeSizing(selector, properties) {
        const start = source.indexOf(selector);
        if (start < 0) throw Error('Missing selector: ' + selector);
        const end = source.indexOf('}', source.indexOf('{', start)) + 1;
        const old = source.slice(start, end);
        const re = new RegExp('^[ \\t]*(?:' + properties + '):[^;\\n}]+;?[ \\t]*\\n?', 'gm');
        replace(old, old.replace(re, ''));
    }
    const candidates = ['/* Keep row actions visible; column sizes also drive sticky offsets. */', '        /* BEGIN compact dayly number/status columns */']
        .map(s => source.indexOf(s)).filter(i => i >= 0);
    const start = Math.min(...candidates), end = source.indexOf('        tr {', start);
    if (!Number.isFinite(start) || end < start) throw Error('Missing old width overrides');
    replace(source.slice(start, end), canonicalCss);
    removeSizing('#grdSource thead tr.Spec > td.dayly-action-cell {', 'width|min-width|max-width');
    removeSizing('#grdSource thead tr:last-child > th:nth-child(2),', 'width|min-width|max-width');
    removeSizing('#grdSource thead tr:last-child > th:nth-child(3),', 'width|min-width|max-width');
    removeSizing('#grdSource {', 'width|min-width|max-width|table-layout');
    const percentages = source.match(/        #grdSource tr > \* \{ min-width: 0 !important; \}\n[\s\S]*?\/\*\s*#grdSource tr > \*:nth-child\(20\)[^\n]*\n/);
    if (percentages) replace(percentages[0], '');
    const filter = source.match(/        #ddlLetter_Type \{[^}]*\}\n/);
    if (filter) replace(filter[0], '');
    const mobile = source.match(/^[ \t]*#grdSource \{\n\s*width: 1450px !important;\n\s*min-width: 1450px !important;\n[ \t]*\}\n/m);
    if (mobile) replace(mobile[0], '');
    const group = source.match(/                <colgroup>[\s\S]*?(?=                <thead>)/);
    if (!group) throw Error('Missing original column groups');
    replace(group[0], colgroup);
    const table = source.match(/<table id="grdSource"[\s\S]*?<\/table>/)[0];
    const cleanTable = table.replace(/ style="width:\s*\d+px;?"/g, '');
    replace(table, cleanTable);
    const scripts = s => [...s.matchAll(/<script\b[^>]*>[\s\S]*?<\/script>/gi)].map(m => m[0]).join('\n');
    if (scripts(source) !== scripts(input.replace(/\r\n/g, '\n'))) throw Error('Business JavaScript must remain unchanged');
    return source;
}

module.exports = { columns, canonicalCss, colgroup, refactor };
if (require.main === module) {
    const file = path.join(__dirname, '../prjApplication/Day_Flights/DaylyFlight.aspx');
    const original = fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');
    const updated = refactor(original);
    // Generate minimal hunks from stdin; apply_patch writes the source file.
    const cp = require('child_process');
    let diff;
    try { diff = cp.execFileSync('git', ['diff', '--no-index', '--', file, '-'],
        { input: updated, encoding: 'utf8', stdio: ['pipe', 'pipe', 'pipe'] }); }
    catch (error) { if (error.status !== 1) throw error; diff = String(error.stdout); }
    if (!diff) process.stdout.write('*** Begin Patch\n*** End Patch\n');
    else process.stdout.write('*** Begin Patch\n*** Update File: ' + file + '\n'
        + diff.slice(diff.indexOf('@@')).replace(/^@@.*$/gm, '@@') + '*** End Patch\n');
}
