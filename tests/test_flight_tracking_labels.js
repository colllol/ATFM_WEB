'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const crypto = require('crypto');
const assert = require('assert/strict');
const root = path.join(__dirname, '..');
const read = p => fs.readFileSync(path.join(root, p), 'utf8').replace(/\r\n/g, '\n');
const hash = s => crypto.createHash('sha256').update(s).digest('hex');
const script = read('prjApplication/SLOTS/FlightTrackingMap.js');
const css = read('prjApplication/SLOTS/FlightTrackingMap.css');
const page = read('prjApplication/SLOTS/FlightTrackingMap.aspx');
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
const helper = script.match(/^    function positionCallsign\(node, flight\) \{[\s\S]*?^    \}/m)[0];
const markerScale = script.match(/^    function markerScale\(\) \{[\s\S]*?^    \}/m)[0];
const position = script.match(/^    function positionMarker\(node, flight\) \{[\s\S]*?^    \}/m)[0];
check(position.includes('positionCallsign(node, flight);'), 'Marker updates and applyView use new label positioning');
const ctx = { mapView: { width: 1100 }, defaultView: { width: 1100 } };
vm.createContext(ctx);
vm.runInContext(markerScale + '\n' + helper, ctx);
for (const ratio of [0.02, 0.05, 0.1, 0.25, 0.5, 0.72, 1, 1.38, 2, 4, 10]) {
    for (const heading of [0, 45, 90, 180, 270, 359.9]) {
        ctx.mapView.width = 1100 * ratio;
        const attrs = {}, label = { setAttribute(k, v) { attrs[k] = v; } };
        ctx.positionCallsign({ querySelector() { return label; } }, { heading });
        const parts = /^rotate\(([-\d.]+)\) scale\(([\d.]+)\)$/.exec(attrs.transform);
        check(parts, 'Valid SVG label transform');
        check(Math.abs(Number(parts[1]) + heading) < 0.001, 'Label counter-rotates to stay horizontal');
        const iconScale = Number(ctx.markerScale().toFixed(3));
        const displayScale = iconScale * Number(parts[2]) / ratio;
        check(Math.abs(displayScale - 1) < 0.002, 'Label stays same size across zoom levels');
        const baseline = -Number(attrs.y) * displayScale;
        const iconHeight = 16 * iconScale / ratio;
        check(baseline > iconHeight + 3, 'Label stays above plane, even at deep zoom');
    }
}
ctx.positionCallsign({ querySelector() { return null; } }, { heading: 0 });
check(true, 'No label is safe for older marker markup');
const compact = css.match(/\/\* Compact callsigns:[\s\S]*?\n\}/)[0];
check(compact.includes('.track-map-page .track-plane .plane-callsign'), 'CSS affects only aircraft callsigns');
check(/font-size:\s*9px/.test(compact), 'Compact 9px font');
check(/font-weight:\s*600/.test(compact), 'Reduced weight');
check(/stroke-width:\s*1\.5px/.test(compact), 'Thin white halo');
for (const extension of ['css', 'js']) check(page.includes('FlightTrackingMap.' + extension + '?v=20261119-1'), 'Cache version updated: ' + extension);
check(hash(read('prjApplication/SLOTS/FlightTrackingMap.aspx.cs')) === '2cf1a88b30bea317ea846301340803fffbeef01ca9b3c369b146d0003cd1644c', 'C# unchanged');

// Optional snapshot guards against changing the deployed files supplied by user.
// Not required in clean checkouts, where their independent edits may be absent.
if (process.argv.includes('--check-user-snapshot')) {
    const oldTransform = "        callsign.setAttribute('transform', 'rotate(' + (-heading).toFixed(1) + ') scale(' + (1 / scale).toFixed(3) + ')');";
    const restoredScript = script.replace('\n' + helper, '').replace('        positionCallsign(node, flight);', oldTransform);
    check(hash(restoredScript) === '7001ca32602dded3a61c82e21a7149b05572879e3b61ff4948c053b8de9f7f25', 'Existing data, plane, popup and user zoom code unchanged');
    check(hash(css.replace('\n' + compact + '\n', '')) === 'f8299bfce10d83f24b33302b77140f74619b6c23c9ee6e39918c1390c4dd1e60', 'Only compact label CSS appended; existing CSS preserved');
    check(hash(page.replace(/FlightTrackingMap\.(css|js)\?v=20261119-1/g, 'FlightTrackingMap.$1?v=20260922-1')) === 'c3fd6e0e4f719f45d2c90e5e28803f0438dd904b19fc8151947d3bf046636705', 'Only CSS/JS cache versions changed in ASPX');
}
console.log('PASS: ' + checks + ' callsign style/zoom/preservation checks; no API calls.');
