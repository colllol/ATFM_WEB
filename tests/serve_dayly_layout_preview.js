'use strict';
// Local-only browser fixture: exact page CSS/header/sticky code, synthetic rows.
// No business APIs, credentials, INSERT/UPDATE, or real flight data are used.
const fs = require('fs');
const path = require('path');
const http = require('http');
const sourcePath = path.join(__dirname, '../prjApplication/Day_Flights/DaylyFlight.aspx');
const baseline = fs.readFileSync(sourcePath, 'utf8');
const escape = v => String(v).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
function preview(source) {
    const styles = [...source.matchAll(/<style\b[^>]*>([\s\S]*?)<\/style>/gi)].map(m => m[1]).join('\n');
    const rawTable = source.match(/<table id="grdSource"[\s\S]*?<\/table>/)[0];
    const cleaned = rawTable.replace(/<%--[\s\S]*?--%>/g, '').replace(/<!--[\s\S]*?-->/g, '');
    const head = cleaned.slice(0, cleaned.indexOf('<tbody>'));
    const sticky = source.match(/^        function applyDaylyStickyFreeze\(\) \{[\s\S]*?^        \}/m)[0];
    const cells = ['actions', '1', 'DEP', 'LD TEST/2026', 'VN-TEST', 'TEST001', 'VVNB', 'VVTS',
        '210835', '210805', '210925', '210901', '210958', 'ALL/ATS/ROUTE/IN/AIP/Q2',
        'W1/L644/L642', 'A321', 'B78X', 'PAX', 'Ghi chu mau', 'W1/L644/L642'];
    const time = new Set([8, 9, 10, 11, 12]);
    const prefixes = { 4: 'txtREGISTRATION', 5: 'txtFLIGHTNBR', 8: 'txtETD', 9: 'txtEOBT', 10: 'txtETA',
        11: 'txtATD', 12: 'txtATA', 13: 'txtVIAGOC', 16: 'txtCRAFT_TYPE', 17: 'txtPURPOSE', 18: 'txtREMARK' };
    const row = index => '<tr style="background:' + (index % 3 === 2 ? '#ffb8b8' : index % 2 ? '#8aecc8' : '#66badc') + '">'
        + cells.map((value, column) => {
            if (column === 0) return '<td><div class="action-buttons" style="width:70px">'
                + '<a title="Sua mau"><i class="glyphicon glyphicon-edit"></i></a>'
                + '<a title="Xoa mau"><i class="glyphicon glyphicon-trash"></i></a>'
                + '<a title="Chuyen mau"><i class="glyphicon glyphicon-arrow-right"></i></a></div></td>';
            if (column === 1) return '<td><label>' + (index + 1) + '</label></td>';
            if (prefixes[column]) return '<td><input readonly type="text" class="sInputDb" id="' + prefixes[column] + index
                + '" style="' + (time.has(column) || column === 16 ? 'width:55px!important;' : '')
                + 'background:transparent" value="' + escape(value) + '" /></td>';
            return '<td><span>' + escape(value) + '</span></td>';
        }).join('') + '</tr>';
    return '<!doctype html><html lang="vi"><head><meta charset="utf-8"><title>DaylyFlight — kiem tra bo cuc</title>'
        + '<link rel="stylesheet" href="/bootstrap.css">'
        + '<style>' + styles + '\nbody{padding:12px;font-family:Arial,sans-serif} '
        + '.preview-controls{padding:8px;background:#f3f7fb;border:1px solid #b7cde0;margin-bottom:10px} '
        + '#previewFrame{width:1024px;max-width:100%;padding:0 4px} '
        + '#previewFrame .dayly-table-shell{margin:0;width:100%;max-width:100%} '
        + '#previewFrame #table-container{min-height:260px!important;max-height:260px!important} '
        + '#previewFrame input{color:#000} #previewFrame .sInputDb{font-weight:bold} '
        + '</style></head><body><div class="preview-controls">Du lieu mau — chi kiem tra bo cuc, khong goi API. '
        + '<label>Khung <select id="previewWidth"><option>640</option><option selected>1024</option><option>1600</option></select> px</label> '
        + '<button id="addRows" type="button">Them 20 dong mau</button> '
        + '<button id="scrollGrid" type="button">Cuon ngang 350px</button> '
        + '<button id="resetGrid" type="button">Ve dau bang</button>'
        + '<button id="route80" type="button">Thu ROUTE 80px</button>'
        + '<button id="routeDefault" type="button">Khoi phuc ROUTE</button>'
        + '<span id="previewStatus"></span></div><div id="previewFrame"><div class="dayly-table-shell">'
        + '<div class="row has-flight-rows" id="table-container"><div class="table-responsive">'
        + head + '<tbody>' + Array.from({ length: 12 }, (_, i) => row(i)).join('')
        + '</tbody></table></div></div></div></div><script>' + sticky
        + '\nvar mockRow=' + row.toString() + ';' // row function has closed-over cells; supplied below.
        + '\nvar cells=' + JSON.stringify(cells) + ', prefixes=' + JSON.stringify(prefixes) + ';'
        + '\nvar time=new Set(' + JSON.stringify([...time]) + '),escape=' + escape.toString() + ';'
        + '\ndocument.getElementById("previewWidth").onchange=function(){document.getElementById("previewFrame").style.maxWidth="none";'
        + 'document.getElementById("previewFrame").style.width=this.value+"px";requestAnimationFrame(applyDaylyStickyFreeze);};'
        + '\ndocument.getElementById("addRows").onclick=function(){var b=document.querySelector("#grdSource tbody"),n=b.rows.length;'
        + 'b.insertAdjacentHTML("beforeend",Array.from({length:20},function(_,i){return mockRow(n+i);}).join(""));applyDaylyStickyFreeze();};'
        + '\ndocument.getElementById("scrollGrid").onclick=function(){document.querySelector("#table-container>.table-responsive").scrollLeft=350;};'
        + '\ndocument.getElementById("resetGrid").onclick=function(){document.querySelector("#table-container>.table-responsive").scrollLeft=0;};'
        + '\nvar initialRouteWidth=getComputedStyle(document.getElementById("grdSource")).getPropertyValue("--dayly-w-route")||"100px";'
        + '\ndocument.getElementById("route80").onclick=function(){document.getElementById("grdSource").style.setProperty("--dayly-w-route","80px");applyDaylyStickyFreeze();};'
        + '\ndocument.getElementById("routeDefault").onclick=function(){document.getElementById("grdSource").style.setProperty("--dayly-w-route",initialRouteWidth);applyDaylyStickyFreeze();};'
        + '\nwindow.onload=function(){applyDaylyStickyFreeze();document.getElementById("previewStatus").textContent=" San sang";};'
        + '</script></body></html>';
}
const server = http.createServer((req, res) => {
    if (req.url === '/favicon.ico') { res.writeHead(204); res.end(); return; }
    if (req.url === '/bootstrap.css') {
        res.writeHead(200, { 'Content-Type': 'text/css' });
        res.end(fs.readFileSync(path.join(__dirname, '../prjApplication/Style/assets/css/bootstrap.min.css'))); return;
    }
    if (/^\/fonts\/glyphicons-halflings-regular\.(?:woff2?|ttf|eot|svg)$/.test(req.url)) {
        const file = path.join(__dirname, '../prjApplication/Style/assets/fonts', path.basename(req.url));
        if (fs.existsSync(file)) { res.writeHead(200); res.end(fs.readFileSync(file)); }
        else { res.writeHead(404); res.end(); } return;
    }
    if (req.url !== '/' && req.url !== '/baseline') { res.writeHead(404); res.end(); return; }
    try { res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' });
        res.end(preview(req.url === '/baseline' ? baseline : fs.readFileSync(sourcePath, 'utf8'))); }
    catch (error) { res.end('<pre>' + escape(error.message) + '</pre>'); }
});
server.listen(0, '127.0.0.1', () => console.log('PREVIEW http://127.0.0.1:' + server.address().port + '/'));
process.on('SIGINT', () => server.close(() => process.exit(0)));
