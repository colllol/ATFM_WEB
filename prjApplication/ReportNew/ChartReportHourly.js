(function (root) {
    'use strict';
    var BLUE = '#2387c8', GREEN = '#20b486';
    function esc(value) { return String(value == null ? '' : value).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
    function num(value) { return Number(value).toLocaleString('vi-VN'); }
    function pad(value) { return value < 10 ? '0' + value : String(value); }
    function range(hour) { return pad(hour) + ':00–' + pad(hour + 1) + ':00'; }
    function count(value) {
        if ((typeof value !== 'number' && typeof value !== 'string') || String(value).trim() === '') throw new Error('Thiếu số liệu theo giờ.');
        var n = Number(value);
        if (!isFinite(n) || n < 0 || Math.floor(n) !== n) throw new Error('Số liệu theo giờ không hợp lệ.');
        return n;
    }
    function parse(data, expected) {
        if (!data || ['00', '0'].indexOf(String(data.Code)) < 0) throw new Error(data && data.Message || 'Không tải được lượt cất/hạ theo giờ.');
        if (!Array.isArray(data.ListValue) || data.ListValue.length !== 24) throw new Error('API phải trả đủ 24 khung giờ. Kiểm tra procedure ChartReportHourly.');
        var seen = {}, meta = null;
        var rows = data.ListValue.map(function (r) {
            if (!r) throw new Error('Dòng thống kê theo giờ trống.');
            var h = count(r.HOUR_NO), d = count(r.DEPARTURES), a = count(r.ARRIVALS), total = count(r.TOTAL);
            if (h > 23 || seen[h] || d + a !== total) throw new Error('Khung giờ trùng hoặc tổng lượt không khớp.');
            seen[h] = true;
            if (!/^\d{4}-\d{2}-\d{2}$/.test(r.REPORT_DAY || '') || !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$/.test(r.UTC_NOW || '') || !isFinite(Date.parse(r.UTC_NOW))) throw new Error('Thiếu ngày/giờ UTC của báo cáo.');
            if (['ETD_ETA', 'ATD_ATA'].indexOf(r.TIME_BASIS) < 0 || ['LD', 'O/F'].indexOf(r.PERMTYPE) < 0) throw new Error('Chế độ thống kê không hợp lệ.');
            if (expected && (r.TIME_BASIS !== expected.mode || r.PERMTYPE !== expected.permType || r.AIRPORT !== expected.airport)) throw new Error('API trả dữ liệu khác bộ lọc đang chọn.');
            if ((r.TIME_BASIS === 'ETD_ETA' && r.HOUR_STATE !== 'PLAN') || (r.TIME_BASIS === 'ATD_ATA' && ['CLOSED', 'CURRENT', 'FUTURE'].indexOf(r.HOUR_STATE) < 0)) throw new Error('Trạng thái khung giờ không hợp lệ.');
            if (r.HOUR_STATE === 'FUTURE' && total !== 0) throw new Error('Giờ thực tế tương lai không được có lượt bay.');
            var m = { day: r.REPORT_DAY, now: r.UTC_NOW, mode: r.TIME_BASIS, airport: r.AIRPORT, permType: r.PERMTYPE,
                missing: count(r.MISSING_COUNT), invalid: count(r.INVALID_COUNT), conflict: count(r.CONFLICT_COUNT),
                assumed: count(r.ASSUMED_DATE_COUNT), duplicates: count(r.DUPLICATE_ROWS), source: count(r.SOURCE_ROWS) };
            if (meta && JSON.stringify(meta) !== JSON.stringify(m)) throw new Error('Thông tin các khung giờ không đồng nhất.');
            meta = m;
            return { hour: h, departures: d, arrivals: a, total: total, state: r.HOUR_STATE };
        }).sort(function (a, b) { return a.hour - b.hour; });
        return { meta: meta, hours: rows };
    }
    function extrema(data) {
        var eligible = data.hours.filter(function (h) { return h.state === 'PLAN' || h.state === 'CLOSED'; });
        if (!eligible.length || !eligible.some(function (h) { return h.total > 0; })) return { max: [], min: [] };
        var hi = Math.max.apply(null, eligible.map(function (h) { return h.total; }));
        var lo = Math.min.apply(null, eligible.map(function (h) { return h.total; }));
        return { max: eligible.filter(function (h) { return h.total === hi; }), min: eligible.filter(function (h) { return h.total === lo; }) };
    }
    function plot(data, type) {
        var heat = type === 'heatmap', width = 1000, height = heat ? 220 : 340;
        var left = heat ? 110 : 54, right = 18, top = 30, bottom = 44;
        var w = width - left - right, ph = height - top - bottom, step = w / 24;
        var maxValue = Math.max.apply(null, data.hours.map(function (h) { return Math.max(h.departures, h.arrivals); }).concat([1]));
        var maximum = Math.max(4, Math.ceil(maxValue / 4) * 4), ex = extrema(data), parts = [];
        function x(i) { return left + step * (i + 0.5); }
        function y(v) { return top + ph - v / maximum * ph; }
        function band(h) {
            if (ex.max.some(function (v) { return v.hour === h; })) return '#fff1df';
            if (ex.min.some(function (v) { return v.hour === h; })) return '#e7f7f1';
            return 'transparent';
        }
        if (!heat) {
            for (var tick = 0; tick <= 4; tick++) {
                var gy = top + ph * tick / 4;
                parts.push('<line x1="' + left + '" y1="' + gy + '" x2="' + (width - right) + '" y2="' + gy + '" stroke="#e5edf5"/><text x="' + (left - 9) + '" y="' + (gy + 4) + '" text-anchor="end" fill="#60778b" font-size="11">' + num(maximum * (4 - tick) / 4) + '</text>');
            }
            parts.push('<text x="4" y="15" fill="#60778b" font-size="12">Số lượt</text>');
        } else {
            parts.push('<text x="100" y="70" text-anchor="end" fill="#31546f" font-size="12">Cất cánh</text><text x="100" y="132" text-anchor="end" fill="#31546f" font-size="12">Hạ cánh</text>');
        }
        data.hours.forEach(function (h, i) {
            var bx = left + step * i;
            parts.push('<rect x="' + bx + '" y="' + top + '" width="' + step + '" height="' + ph + '" fill="' + band(h.hour) + '"/>');
            if (h.state === 'FUTURE') parts.push('<rect x="' + bx + '" y="' + top + '" width="' + step + '" height="' + ph + '" fill="#f1f4f7"/><text x="' + x(i) + '" y="' + (top + ph / 2) + '" text-anchor="middle" fill="#8495a5" font-size="12">—</text>');
        });
        if (type === 'line' || type === 'area') {
            [{ field: 'departures', color: BLUE }, { field: 'arrivals', color: GREEN }].forEach(function (s) {
                var active = data.hours.filter(function (h) { return h.state !== 'FUTURE'; });
                if (!active.length) return;
                var pts = active.map(function (h) { return x(h.hour) + ',' + y(h[s.field]); }).join(' ');
                if (type === 'area') parts.push('<polygon points="' + x(active[0].hour) + ',' + (top + ph) + ' ' + pts + ' ' + x(active[active.length - 1].hour) + ',' + (top + ph) + '" fill="' + s.color + '" opacity=".13"/>');
                parts.push('<polyline points="' + pts + '" fill="none" stroke="' + s.color + '" stroke-width="2.4"/>');
                active.forEach(function (h) { parts.push('<circle cx="' + x(h.hour) + '" cy="' + y(h[s.field]) + '" r="3" fill="' + s.color + '"/>'); });
            });
        }
        data.hours.forEach(function (h, i) {
            var bx = left + step * i, bw = Math.min(14, step * 0.32);
            if (h.state !== 'FUTURE') {
                if (heat) {
                    [{ value: h.departures, color: BLUE, yy: 42 }, { value: h.arrivals, color: GREEN, yy: 104 }].forEach(function (cell) {
                        parts.push('<rect x="' + (bx + 2) + '" y="' + cell.yy + '" width="' + (step - 4) + '" height="49" rx="4" fill="' + cell.color + '" opacity="' + (0.08 + cell.value / maximum * 0.65) + '"/><text x="' + x(i) + '" y="' + (cell.yy + 29) + '" text-anchor="middle" fill="#173c5d" font-size="11">' + num(cell.value) + '</text>');
                    });
                } else if (type === 'bar') {
                    parts.push('<rect x="' + (x(i) - bw - 1.5) + '" y="' + y(h.departures) + '" width="' + bw + '" height="' + (ph * h.departures / maximum) + '" rx="2" fill="' + BLUE + '"/><rect x="' + (x(i) + 1.5) + '" y="' + y(h.arrivals) + '" width="' + bw + '" height="' + (ph * h.arrivals / maximum) + '" rx="2" fill="' + GREEN + '"/>');
                }
            }
            var label = range(h.hour) + ' UTC; ' + h.departures + ' cất; ' + h.arrivals + ' hạ; tổng ' + h.total + ' lượt';
            if (h.state === 'FUTURE') label = range(h.hour) + ' UTC; Chưa đến giờ';
            if (h.state === 'CURRENT') label += '; giờ đang cập nhật';
            parts.push('<text x="' + x(i) + '" y="' + (top + ph + 20) + '" text-anchor="middle" fill="#60778b" font-size="12">' + pad(h.hour) + '</text>');
            parts.push('<g class="rh-hour" data-hour="' + h.hour + '" role="button" tabindex="0" aria-label="' + esc(label) + '"><title>' + esc(label) + '</title><rect class="rh-hit" x="' + bx + '" y="' + top + '" width="' + step + '" height="' + ph + '" fill="transparent"/></g>');
        });
        parts.push('<text x="' + (left + w / 2) + '" y="' + (height - 4) + '" text-anchor="middle" fill="#60778b" font-size="12">Khung giờ (UTC)</text>');
        return '<svg viewBox="0 0 ' + width + ' ' + height + '" role="group" aria-label="Lượt cất và hạ cánh theo 24 giờ UTC">' + parts.join('') + '</svg>';
    }
    function addStyles(doc) {
        if (doc.getElementById('rnHourlyStyles')) return;
        var s = doc.createElement('style'); s.id = 'rnHourlyStyles';
        s.textContent = '.rn-hourly{position:relative}.rn-hourly .rh-head{display:flex;justify-content:space-between;gap:18px;flex-wrap:wrap}.rn-hourly .rh-controls{display:flex;gap:14px;flex-wrap:wrap}.rn-hourly label{display:flex;flex-direction:column;gap:5px;color:#31546f;font-size:12px}.rn-hourly select{min-width:145px}.rn-hourly .rh-stats{display:grid;grid-template-columns:1fr 1fr;gap:14px;margin:16px 0}.rn-hourly .rh-stat{padding:13px 16px;border:1px solid #d7e7f2;border-left:5px solid #20b486;border-radius:10px;background:#f5fcf9}.rn-hourly .rh-stat:first-child{border-left-color:#f5a623;background:#fffaf3}.rn-hourly .rh-stat strong{display:block;color:#173c5d;font-size:21px;margin:4px 0}.rn-hourly .rh-stat small{color:#60778b;overflow-wrap:anywhere}.rn-hourly .rh-legend{display:flex;flex-wrap:wrap;gap:18px;font-size:12px;color:#31546f;margin:12px 0}.rn-hourly .rh-dot{display:inline-block;width:10px;height:10px;border-radius:3px;margin-right:5px}.rn-hourly .rh-scroll{overflow-x:auto;border:1px solid #e0ecf5;border-radius:10px}.rn-hourly svg{display:block;width:100%;min-width:1000px;height:auto;font-family:Roboto,Arial,sans-serif}.rn-hourly .rh-hour{cursor:crosshair}.rn-hourly .rh-hour:hover .rh-hit,.rn-hourly .rh-hour:focus .rh-hit{fill:rgba(35,135,200,.12)}.rn-hourly .rh-hour:focus{outline:2px solid #2387c8}.rn-hourly .rh-note{font-size:11px;color:#71879b;margin-top:9px}.rn-hourly .rh-warning{font-size:12px;color:#8a5715;margin-top:9px}.rn-hourly .rh-detail{font-size:12px;color:#31546f;min-height:20px;margin-top:9px}.rn-hourly .rh-empty{padding:32px 8px;text-align:center;color:#60778b}.rn-hourly .rh-tooltip{position:absolute;z-index:12;max-width:260px;padding:10px 12px;border-radius:8px;background:#173c5d;color:#fff;font-size:12px;pointer-events:none;box-shadow:0 4px 15px #173c5d33}.rn-hourly .rh-tooltip[hidden]{display:none}@media(max-width:600px){.rn-hourly .rh-stats{grid-template-columns:1fr}.rn-hourly .rh-controls{width:100%}.rn-hourly label{flex:1;min-width:130px}.rn-hourly select{min-width:0;width:100%}.rn-hourly .rh-stat strong{font-size:18px}}';
        doc.head.appendChild(s);
    }
    function create(host, options) {
        addStyles(host.ownerDocument); host.classList.add('rn-hourly');
        var mode = options.mode === 'ATD_ATA' ? 'ATD_ATA' : 'ETD_ETA';
        var type = ['bar', 'line', 'area', 'heatmap'].indexOf(options.type) >= 0 ? options.type : 'bar';
        var airport = String(options.airport || 'ALL').trim().toUpperCase(), permType = options.permType || 'LD';
        var current = null, error = '', loading = false, pending = null, generation = 0, destroyed = false;
        function labels() { return mode === 'ATD_ATA' ? ['ATD', 'ATA'] : ['ETD', 'ETA']; }
        function selected(value, actual) { return value === actual ? ' selected' : ''; }
        function stat(items, high) {
            var ranges = items.map(function (h) { return range(h.hour); }).join(', ');
            var main = items.length > 3 ? num(items.length) + ' khung giờ đồng mức' : ranges;
            return '<div class="rh-stat"><span>' + (high ? 'Giờ cao điểm' : 'Giờ thấp điểm') + '</span><strong>' + (items.length ? esc(main) + ' · ' + num(items[0].total) + ' lượt' : '--') + '</strong><small>' +
                (items.length ? (items.length === 1 ? num(items[0].departures) + ' cất cánh + ' + num(items[0].arrivals) + ' hạ cánh' : esc(ranges)) : current ? 'Chưa có lượt trong các giờ đủ điều kiện so sánh' : 'Chưa có dữ liệu') + '</small></div>';
        }
        function render() {
            if (destroyed) return;
            var names = labels(), ex = current ? extrema(current) : { max: [], min: [] };
            var day = current ? current.meta.day.slice(8) + '/' + current.meta.day.slice(5, 7) + '/' + current.meta.day.slice(0, 4) : 'Ngày hiện tại';
            var content = loading ? '<div class="rh-empty" role="status">Đang tải lượt cất/hạ theo giờ…</div>' : error ? '<div class="rh-empty" role="alert">' + esc(error) + '<br/><button type="button" class="rn-filter-button rh-retry">Thử lại</button></div>' : current ? plot(current, type) : '';
            host.innerHTML = '<div class="rh-head"><div><h2>Lưu lượng cất/hạ cánh theo giờ</h2><p class="rn-card-subtitle">' + esc(day) + ' · UTC · ' + esc(permType) + ' · ' + esc(airport === 'ALL' ? 'Tất cả sân bay Việt Nam' : airport) + '</p></div><div class="rh-controls"><label>Thống kê theo<select class="rn-chart-type-select rh-mode"><option value="ETD_ETA"' + selected(mode, 'ETD_ETA') + '>ETD - ETA</option><option value="ATD_ATA"' + selected(mode, 'ATD_ATA') + '>ATD - ATA</option></select></label><label>Kiểu biểu đồ<select class="rn-chart-type-select rh-type">' + [['bar', 'Biểu đồ cột'], ['line', 'Biểu đồ đường'], ['area', 'Biểu đồ miền'], ['heatmap', 'Bản đồ nhiệt']].map(function (v) { return '<option value="' + v[0] + '"' + selected(type, v[0]) + '>' + v[1] + '</option>'; }).join('') + '</select></label></div></div>' +
                '<div class="rh-stats" aria-live="polite">' + stat(ex.max, true) + stat(ex.min, false) + '</div><div class="rh-legend"><span><i class="rh-dot" style="background:' + BLUE + '"></i>Cất cánh (' + names[0] + ')</span><span><i class="rh-dot" style="background:' + GREEN + '"></i>Hạ cánh (' + names[1] + ')</span></div><div class="rh-scroll">' + content + '</div><div class="rh-detail" role="status">Di chuột, chạm hoặc dùng phím Tab để xem từng khung giờ.</div><div class="rh-tooltip" role="tooltip" hidden></div>' +
                '<p class="rh-note">Cao/thấp điểm tính tổng lượt cất + hạ. ' + (mode === 'ATD_ATA' ? 'Chỉ so sánh các giờ đã kết thúc; giờ hiện tại đang cập nhật, giờ tương lai không tính thấp điểm.' : 'Theo giờ kế hoạch, không phải số chuyến đang bay đồng thời.') + '</p>';
            if (current) {
                var m = current.meta;
                if (m.missing + m.invalid + m.conflict + m.duplicates + m.assumed > 0) {
                    var note = host.ownerDocument.createElement('p'); note.className = 'rh-warning';
                    note.textContent = 'Mốc giờ thiếu: ' + num(m.missing) + ' · Sai/tương lai: ' + num(m.invalid) + ' · Mâu thuẫn: ' + num(m.conflict) + ' · Đã gộp ' + num(m.duplicates) + ' dòng trùng · Ghép HHMM theo ngày bay: ' + num(m.assumed) + ' mốc.';
                    host.appendChild(note);
                }
            }
            host.querySelector('.rh-mode').onchange = function () { mode = this.value; notify(); load(); };
            host.querySelector('.rh-type').onchange = function () { type = this.value; notify(); render(); };
            var retry = host.querySelector('.rh-retry'); if (retry) retry.onclick = load;
            var tooltip = host.querySelector('.rh-tooltip'), detail = host.querySelector('.rh-detail');
            Array.prototype.forEach.call(host.querySelectorAll('[data-hour]'), function (node) {
                function show(event) {
                    var h = current.hours[Number(node.getAttribute('data-hour'))];
                    var text = range(h.hour) + ' UTC · ' + (h.state === 'FUTURE' ? 'Chưa đến giờ' : num(h.departures) + ' cất (' + names[0] + ') + ' + num(h.arrivals) + ' hạ (' + names[1] + ') = ' + num(h.total) + ' lượt' + (h.state === 'CURRENT' ? ' · Đang cập nhật' : ''));
                    detail.textContent = text; tooltip.textContent = text;
                    var box = host.getBoundingClientRect(), mark = node.getBoundingClientRect();
                    var px = event && typeof event.clientX === 'number' ? event.clientX : mark.left + mark.width / 2;
                    var py = event && typeof event.clientY === 'number' ? event.clientY : mark.top;
                    tooltip.style.left = Math.max(5, Math.min(Math.max(5, box.width - 270), px - box.left - 120)) + 'px';
                    tooltip.style.top = Math.max(80, py - box.top - 70) + 'px'; tooltip.hidden = false;
                }
                node.onmouseenter = show; node.onfocus = show; node.onclick = show;
                node.onmouseleave = node.onblur = function () { tooltip.hidden = true; };
                node.onkeydown = function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); show(); } };
            });
        }
        function notify() { if (options.onSelectionChange) options.onSelectionChange({ mode: mode, type: type }); }
        function load() {
            var id = ++generation;
            if (pending && pending.abort) pending.abort();
            current = null; error = ''; loading = true; render();
            var $ = root.jQuery, base = options.apiBase || root.reportApiBase;
            if (!$ || !$.ajax || !base) { loading = false; error = 'Thiếu thư viện hoặc cấu hình kết nối API.'; render(); return; }
            var requestedMode = mode;
            var _urlPath = 'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ChartReportHourly';
            pending = $.ajax({ method: 'PUT', url: base.replace(/\/?$/, '/') + _urlPath,
                contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 45000,
                data: JSON.stringify({ P_AIRPORT: airport, P_PERMTYPE: permType, P_TIME_BASIS: requestedMode, P_REPORT_DAY: '' })
            }).done(function (data) {
                if (destroyed || id !== generation) return;
                try { current = parse(data, { airport: airport, permType: permType, mode: requestedMode }); }
                catch (e) { error = e.message; }
                loading = false; render();
            }).fail(function (xhr, status) {
                if (destroyed || id !== generation || status === 'abort') return;
                loading = false; error = status === 'timeout' ? 'Truy vấn theo giờ quá thời gian chờ. Vui lòng thử lại.' : 'Không tải được lượt cất/hạ theo giờ. Kiểm tra API và procedure ChartReportHourly.'; render();
            });
        }
        load();
        return { reload: load, destroy: function () { destroyed = true; generation++; if (pending && pending.abort) pending.abort(); } };
    }
    root.ChartReportHourly = { create: create, parse: parse, extrema: extrema, plot: plot };
})(window);
