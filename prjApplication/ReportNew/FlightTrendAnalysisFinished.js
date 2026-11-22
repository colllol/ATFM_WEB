(function (root, factory) {
    'use strict';
    var api = factory(root);
    if (typeof module === 'object' && module.exports) module.exports = api;
    else {
        root.FlightTrendFinished = api;
        if (root.document.readyState === 'loading') root.document.addEventListener('DOMContentLoaded', api.start);
        else api.start();
    }
}(typeof window !== 'undefined' ? window : globalThis, function (root) {
    'use strict';
    var DAY = 86400000, BLUE = '#2387c8', GRAY = '#9aaaba', GREEN = '#14a889', RED = '#e55c66';
    var airportNames = { VVNB: 'Nội Bài', VVTS: 'Tân Sơn Nhất', VVDN: 'Đà Nẵng', VVCR: 'Cam Ranh', VVPQ: 'Phú Quốc',
        VVCI: 'Cát Bi', VVDL: 'Liên Khương', VVPC: 'Phù Cát', VVVH: 'Vinh', VVCT: 'Cần Thơ', VVCA: 'Chu Lai',
        VVDB: 'Điện Biên', VVBM: 'Buôn Ma Thuột', VVTH: 'Tuy Hòa', VVPK: 'Pleiku', VVTX: 'Thọ Xuân',
        VVDH: 'Đồng Hới', VVRG: 'Rạch Giá', VVCM: 'Cà Mau', VVCS: 'Côn Đảo', VVVD: 'Vân Đồn' };
    function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
    function pad(n) { return String(n).padStart(2, '0'); }
    function iso(d) { return d.getUTCFullYear() + '-' + pad(d.getUTCMonth() + 1) + '-' + pad(d.getUTCDate()); }
    function date(s) {
        if (!/^\d{4}-\d{2}-\d{2}$/.test(s || '')) throw new Error('Ngày phải theo YYYY-MM-DD.');
        var d = new Date(s + 'T00:00:00Z');
        if (!isFinite(d.getTime()) || iso(d) !== s || d.getUTCFullYear() < 1900) throw new Error('Ngày không hợp lệ.');
        return d;
    }
    function plus(s, n) { return iso(new Date(date(s).getTime() + n * DAY)); }
    function span(a, b) { return Math.round((date(b) - date(a)) / DAY) + 1; }
    function vn(s) { return s ? s.slice(8, 10) + '/' + s.slice(5, 7) + '/' + s.slice(0, 4) : '—'; }
    function short(s) { return s.slice(8, 10) + '/' + s.slice(5, 7); }
    function num(n, digits) { return Number(n).toLocaleString('vi-VN', { maximumFractionDigits: digits || 0 }); }
    function signed(n, digits) { return (n > 0 ? '+' : '') + num(n, digits); }
    function integer(v) {
        if (v === null || v === undefined || String(v).trim() === '') throw new Error('Thiếu số liệu tổng hợp.');
        var n = Number(v);
        if (!Number.isSafeInteger(n) || n < 0) throw new Error('Số liệu tổng hợp không hợp lệ.');
        return n;
    }
    function percent(a, b) { return b > 0 ? (a - b) * 100 / b : null; }
    function percentText(a, b) { var p = percent(a, b); return p === null ? 'Không có cơ sở so sánh' : signed(p, 1) + '%'; }
    function yearBefore(s) {
        var d = date(s), y = d.getUTCFullYear() - 1, m = d.getUTCMonth(), day = d.getUTCDate();
        var last = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
        return iso(new Date(Date.UTC(y, m, Math.min(day, last))));
    }
    function comparison(from, to, mode) {
        return mode === 'PREVIOUS' ? { from: plus(from, -span(from, to)), to: plus(from, -1) } : { from: yearBefore(from), to: yearBefore(to) };
    }
    function preset(kind, now) {
        var today = iso(now || new Date()), end = plus(today, -1), start;
        if (kind === 'month') start = today.slice(0, 8) + '01';
        else if (kind === 'year') start = today.slice(0, 4) + '-01-01';
        else start = plus(end, kind === '7' ? -6 : -29);
        if (start > end) start = kind === 'year' ? end.slice(0, 4) + '-01-01' : end.slice(0, 8) + '01';
        return { from: start, to: end };
    }
    function validate(q, today) {
        var n = span(q.from, q.to), limits = { DAY: 366, WEEK: 1098, MONTH: 3660 };
        if (!limits[q.period] || n < 1 || n > limits[q.period]) throw new Error('Khoảng ngày vượt giới hạn: ngày 366, tuần 1098, tháng 3660 ngày.');
        if (q.to >= today || q.from < '1901-01-01') throw new Error('Chỉ chọn từ năm 1901 đến hôm qua (UTC), không so sánh ngày đang diễn ra.');
        if (['YEAR', 'PREVIOUS'].indexOf(q.compare) < 0 || ['ALL', 'LD', 'O/F'].indexOf(q.permType) < 0 ||
            !/^(ALL|[A-Z]{4})$/.test(q.airport) || !/^[A-Z0-9/-]{1,20}$/.test(q.oper)) throw new Error('Bộ lọc không hợp lệ.');
        return q;
    }
    function payload(q, detail) {
        return { P_MODE: detail ? 'DETAIL' : 'SUMMARY', P_FROM_DATE: q.from, P_TO_DATE: q.to,
            P_PERIOD: q.period, P_COMPARE: q.compare, P_AIRPORT: q.airport, P_OPER: q.oper, P_PERMTYPE: q.permType,
            P_DETAIL_SIDE: detail ? detail.side : 'CURRENT', P_DETAIL_FROM: detail ? detail.from : '',
            P_DETAIL_TO: detail ? detail.to : '', P_PAGE_INDEX: detail ? detail.page : 0, P_PAGE_SIZE: 100 };
    }
    function parse(response, expected) {
        if (!response || ['00', '0'].indexOf(String(response.Code)) < 0) throw new Error(response && response.Message || 'Không lấy được số liệu tổng hợp.');
        if (!Array.isArray(response.ListValue)) throw new Error('API không trả bảng tổng hợp. Kiểm tra cursor FlightTrendSummary.');
        var result = { meta: {}, days: { CURRENT: [], COMPARE: [] }, operators: {}, airports: [], operatorOptions: [] }, seen = {};
        response.ListValue.forEach(function (r) {
            if (!r || !r.ROW_KIND || !r.ITEM_KEY) throw new Error('Cấu trúc dữ liệu tổng hợp không đúng.');
            var kind = r.ROW_KIND, key = r.ITEM_KEY, side = r.PERIOD_SIDE, id = kind + '|' + side + '|' + key;
            if (seen[id]) throw new Error('API trả dòng tổng hợp trùng.');
            seen[id] = true;
            if (kind === 'META') result.meta[key] = String(r.ITEM_VALUE || '');
            else if (kind === 'DAY' || kind === 'OPERATOR') {
                if (!result.days[side]) throw new Error('Kỳ dữ liệu không hợp lệ.');
                var n = integer(r.FLIGHT_COUNT);
                if (kind === 'DAY') {
                    date(key); var has = integer(r.HAS_DATA);
                    if (has > 1 || (has === 0 && n !== 0) || (has === 1 && n === 0)) throw new Error('Trạng thái ngày và số chuyến không khớp.');
                    result.days[side].push({ day: key, count: n, has: has === 1 });
                } else {
                    var op = result.operators[key] || { code: key, CURRENT: 0, COMPARE: 0 };
                    op[side] = n; result.operators[key] = op;
                }
            } else if (kind === 'AIRPORT_OPTION') {
                if (!/^[A-Z]{4}$/.test(key)) throw new Error('Mã sân bay trả về không hợp lệ.');
                result.airports.push(key);
            } else if (kind === 'OPER_OPTION') {
                if (!/^[A-Z0-9/-]{1,20}$/.test(key)) throw new Error('Mã hãng trả về không hợp lệ.');
                result.operatorOptions.push(key);
            } else throw new Error('Loại dữ liệu tổng hợp không được hỗ trợ.');
        });
        var m = result.meta, c = comparison(m.FROM_DATE, m.TO_DATE, m.COMPARE);
        date(m.UTC_TODAY);
        var q = validate({ from: m.FROM_DATE, to: m.TO_DATE, period: m.PERIOD, compare: m.COMPARE,
            airport: m.AIRPORT, oper: m.OPER, permType: m.PERMTYPE }, m.UTC_TODAY);
        if (c.from !== m.COMPARE_FROM || c.to !== m.COMPARE_TO) throw new Error('Ngày kỳ so sánh không đúng.');
        if (expected && JSON.stringify(payload(expected)) !== JSON.stringify(payload(q))) throw new Error('API trả dữ liệu khác bộ lọc đã gửi.');
        ['CURRENT', 'COMPARE'].forEach(function (side) {
            var ds = result.days[side].sort(function (a, b) { return a.day.localeCompare(b.day); });
            var first = side === 'CURRENT' ? q.from : c.from, last = side === 'CURRENT' ? q.to : c.to;
            if (ds.length !== span(first, last) || ds.some(function (d, i) { return d.day !== plus(first, i); })) throw new Error('API thiếu lịch ngày của kỳ thống kê.');
            var total = ds.reduce(function (s, d) { return s + d.count; }, 0);
            var opTotal = Object.keys(result.operators).reduce(function (s, k) { return s + result.operators[k][side]; }, 0);
            if (total !== opTotal) throw new Error('Tổng theo ngày và tổng theo hãng không khớp.');
        });
        result.query = q;
        return result;
    }
    function build(data) {
        var q = data.query, buckets = {}, totals = {}, coverage = {}, weekdays = [], daySeries = {};
        for (var w = 0; w < 7; w++) weekdays.push({ total: 0, days: 0, calendar: 0, label: w === 6 ? 'CN' : 'T' + (w + 2) });
        ['CURRENT', 'COMPARE'].forEach(function (side) {
            totals[side] = 0; coverage[side] = { present: 0, days: data.days[side].length };
            var start = side === 'CURRENT' ? q.from : data.meta.COMPARE_FROM;
            data.days[side].forEach(function (d, i) {
                var aligned = side === 'CURRENT' ? d.day : q.compare === 'PREVIOUS' ? plus(q.from, i) : (Number(d.day.slice(0, 4)) + 1) + d.day.slice(4);
                // YEAR giu 29/02 thanh mot moc rieng neu nam hien tai khong co ngay nay.
                var key = q.period === 'DAY' ? aligned : q.period === 'MONTH' ? aligned.slice(0, 7) : 'W' + Math.floor((date(d.day) - date(start)) / DAY / 7);
                var order = q.period === 'WEEK' ? Number(key.slice(1)) : key;
                var b = buckets[key] || { key: key, order: order, CURRENT: [], COMPARE: [] };
                b[side].push(d); buckets[key] = b;
                totals[side] += d.count;
                if (d.has) coverage[side].present++;
                if (side === 'CURRENT') {
                    var wd = (date(d.day).getUTCDay() + 6) % 7;
                    weekdays[wd].calendar++; weekdays[wd].total += d.count;
                    if (d.has) weekdays[wd].days++;
                    daySeries[d.day] = d.has ? d.count : null;
                }
            });
        });
        var rows = Object.keys(buckets).map(function (k) { return buckets[k]; }).sort(function (a, b) { return a.order < b.order ? -1 : a.order > b.order ? 1 : 0; });
        rows.forEach(function (b) {
            ['CURRENT', 'COMPARE'].forEach(function (s) {
                var days = b[s], present = days.filter(function (d) { return d.has; }).length;
                b[s] = { from: days.length ? days[0].day : '', to: days.length ? days[days.length - 1].day : '', days: days.length,
                    present: present, total: present ? days.reduce(function (n, d) { return n + d.count; }, 0) : null };
            });
            b.label = q.period === 'DAY' ? short(b.key) : q.period === 'MONTH' ? b.key.slice(5, 7) + '/' + b.key.slice(0, 4) :
                'Tuần ' + (Number(b.key.slice(1)) + 1);
            b.difference = b.CURRENT.total !== null && b.COMPARE.total !== null ? b.CURRENT.total - b.COMPARE.total : null;
        });
        var ops = Object.keys(data.operators).map(function (k) {
            var o = data.operators[k]; return { code: o.code, current: o.CURRENT, previous: o.COMPARE, delta: o.CURRENT - o.COMPARE };
        }).sort(function (a, b) { return Math.abs(b.delta) - Math.abs(a.delta) || a.code.localeCompare(b.code); });
        weekdays.forEach(function (d) { d.average = d.days ? d.total / d.days : null; });
        var eligible = rows.filter(function (b) { return b.CURRENT.total !== null; }), max = null, min = null;
        if (eligible.length) { max = Math.max.apply(null, eligible.map(function (b) { return b.CURRENT.total; })); min = Math.min.apply(null, eligible.map(function (b) { return b.CURRENT.total; })); }
        return { query: q, meta: data.meta, totals: totals, coverage: coverage, rows: rows, operators: ops, weekdays: weekdays,
            average: coverage.CURRENT.present ? totals.CURRENT / coverage.CURRENT.present : null,
            maxima: eligible.filter(function (b) { return b.CURRENT.total === max; }), minima: eligible.filter(function (b) { return b.CURRENT.total === min; }),
            moving: rows.map(function (b) {
                if (q.period !== 'DAY' || !b.CURRENT.from) return null;
                var sum = 0;
                for (var i = 0; i < 7; i++) { var v = daySeries[plus(b.CURRENT.from, -i)]; if (v == null) return null; sum += v; }
                return sum / 7;
            }) };
    }
    function plot(model, type, moving) {
        var rows = model.rows, width = Math.max(980, Math.min(8000, rows.length * 22)), height = 320;
        var left = 65, right = 24, top = 26, bottom = 44, pw = width - left - right, ph = height - top - bottom;
        var values = [];
        rows.forEach(function (b) { if (b.CURRENT.total !== null) values.push(b.CURRENT.total); if (b.COMPARE.total !== null) values.push(b.COMPARE.total); });
        var highest = Math.max.apply(null, values.concat([1])), magnitude = Math.pow(10, Math.floor(Math.log10(highest)));
        var max = Math.max(4, Math.ceil(highest * 1.12 / (4 * Math.max(1, magnitude / 4))) * 4 * Math.max(1, magnitude / 4)), step = pw / Math.max(1, rows.length);
        function x(i) { return left + (i + 0.5) * step; }
        function y(v) { return top + ph * (1 - v / max); }
        var parts = ['<svg viewBox="0 0 ' + width + ' ' + height + '" style="min-width:' + width + 'px" role="group" aria-label="Sản lượng chuyến bay theo thời gian">'];
        for (var tick = 0; tick <= 4; tick++) {
            var gy = top + ph * tick / 4;
            parts.push('<line x1="' + left + '" y1="' + gy + '" x2="' + (width - right) + '" y2="' + gy + '" stroke="#e5edf4"/><text x="' + (left - 10) + '" y="' + (gy + 4) + '" text-anchor="end">' + num(max * (4 - tick) / 4) + '</text>');
        }
        parts.push('<text x="6" y="15">Chuyến</text>');
        function series(vals, color, dash) {
            var runs = [], run = [];
            vals.forEach(function (v, i) { if (v == null) { if (run.length) runs.push(run); run = []; } else run.push([x(i), y(v)]); });
            if (run.length) runs.push(run);
            runs.forEach(function (points) {
                var coords = points.map(function (p) { return p.join(','); }).join(' ');
                if (type === 'area' && !dash) parts.push('<polygon points="' + points[0][0] + ',' + (top + ph) + ' ' + coords + ' ' + points[points.length - 1][0] + ',' + (top + ph) + '" fill="' + color + '" opacity=".08"/>');
                parts.push('<polyline points="' + coords + '" fill="none" stroke="' + color + '" stroke-width="2.3"' + (dash ? ' stroke-dasharray="6 4"' : '') + '/>');
                if (!dash) points.forEach(function (p) { parts.push('<circle cx="' + p[0] + '" cy="' + p[1] + '" r="3" fill="' + color + '"/>'); });
            });
        }
        if (type !== 'bar') {
            series(rows.map(function (b) { return b.COMPARE.total; }), GRAY);
            series(rows.map(function (b) { return b.CURRENT.total; }), BLUE);
        }
        if (moving && model.query.period === 'DAY') series(model.moving, GREEN, true);
        rows.forEach(function (b, i) {
            if (type === 'bar') ['COMPARE', 'CURRENT'].forEach(function (s, j) {
                var v = b[s].total, bw = Math.min(16, step * 0.32);
                if (v !== null) parts.push('<rect x="' + (x(i) + (j ? 2 : -bw - 2)) + '" y="' + y(v) + '" width="' + bw + '" height="' + (ph * v / max) + '" fill="' + (j ? BLUE : GRAY) + '" rx="2"/>');
            });
            var labelStep = Math.max(1, Math.ceil(rows.length / 15));
            if (i === rows.length - 1 || (i % labelStep === 0 && rows.length - 1 - i >= labelStep)) parts.push('<text x="' + x(i) + '" y="' + (height - 16) + '" text-anchor="middle">' + esc(b.label) + '</text>');
            parts.push('<g class="ft-point" tabindex="0" role="button" data-point="' + i + '" aria-label="' + esc(b.label) + '"><title>' + esc(b.label + ' · Kỳ hiện tại: ' + (b.CURRENT.total === null ? 'Chưa có bản ghi' : num(b.CURRENT.total)) + ' · Kỳ so sánh: ' + (b.COMPARE.total === null ? 'Chưa có bản ghi' : num(b.COMPARE.total))) + '</title><rect class="ft-hit" x="' + (left + i * step) + '" y="' + top + '" width="' + step + '" height="' + ph + '" fill="transparent"/></g>');
        });
        parts.push('</svg>'); return parts.join('');
    }
    // Latest request wins, including an aborted request whose callbacks arrive late.
    function loader(ajax, onState) {
        var generation = 0, pending = null;
        return { run: function (options, transform) {
            var token = ++generation;
            if (pending && pending.abort) pending.abort();
            onState({ loading: true });
            try {
                pending = ajax(options).done(function (r) {
                    if (token !== generation) return;
                    try { onState({ value: transform(r) }); } catch (e) { onState({ error: e.message }); }
                }).fail(function (_, status) {
                    if (token !== generation || status === 'abort') return;
                    onState({ error: status === 'timeout' ? 'Truy vấn quá thời gian chờ. Vui lòng thử lại.' : 'Không gọi được API FlightTrendSummary. Kiểm tra kết nối và package.' });
                });
            } catch (e) { onState({ error: e.message }); }
        }, cancel: function () { generation++; if (pending && pending.abort) pending.abort(); } };
    }
    function requestOptions(q, detail) {
        if (!root.reportApiBase) throw new Error('Chưa cấu hình địa chỉ API trên MasterPage.');
        var _urlPath = 'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=FlightTrendSummary';
        return { method: 'PUT', url: root.reportApiBase.replace(/\/?$/, '/') + _urlPath,
            contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 60000, data: JSON.stringify(payload(q, detail)) };
    }
    function styles(doc) {
        if (doc.getElementById('ftFinishedStyles')) return;
        var s = doc.createElement('style'); s.id = 'ftFinishedStyles';
        s.textContent = '.ft-report{font-family:Roboto,Arial,sans-serif;color:#173c5d}.ft-report *{box-sizing:border-box}.ft-head{margin:8px 0 18px}.ft-head p{color:#718397;margin:5px 0}.ft-head h1{font-size:28px;color:#173c5d;margin:0}.ft-card{padding:18px;border:1px solid #d9e7f2;border-radius:14px;background:#fff;box-shadow:0 4px 14px #173c5d0a;margin-bottom:16px}.ft-filters{display:flex;gap:14px;flex-wrap:wrap;align-items:flex-end}.ft-field{display:flex;flex-direction:column;gap:6px;flex:1;min-width:150px;font-size:12px}.ft-field label{font-weight:600;color:#31546f}.ft-report input:not([type=checkbox]),.ft-report select{height:38px;border:1px solid #cbdfea;border-radius:7px;padding:7px 10px;color:#294c68;background:#fff;width:100%}.ft-presets{display:flex;gap:7px;flex-wrap:wrap;margin-top:12px}.ft-report button{border:1px solid #cbdfea;border-radius:6px;background:#f6fbff;color:#294c68;padding:8px 13px;cursor:pointer}.ft-report button:hover{background:#e8f4fc}.ft-report button:disabled{opacity:.5;cursor:default}.ft-report .ft-primary{background:#2387c8;color:#fff;border-color:#2387c8;white-space:nowrap;height:38px}.ft-report .ft-excel{background:#178b50;color:#fff;border:0}.ft-note{font-size:12px;color:#718397;line-height:1.6;margin:10px 0 0}.ft-warning{color:#9c6714;background:#fff7e8;padding:8px 12px;border-radius:6px}.ft-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:14px}.ft-kpi{padding:18px;border:1px solid #d9e7f2;border-left:4px solid #2387c8;border-radius:12px;background:#fff;margin-bottom:16px}.ft-kpi span{font-size:11px;color:#5a7184;font-weight:700;display:block}.ft-kpi strong{font-size:30px;display:block;margin:8px 0;color:#173c5d}.ft-kpi small{color:#718397;font-size:12px}.ft-title{display:flex;justify-content:space-between;gap:14px;align-items:center;flex-wrap:wrap;margin-bottom:10px}.ft-report h2{font-size:18px;margin:0;color:#244b6b}.ft-chart-controls{display:flex;align-items:center;gap:15px;font-size:12px}.ft-chart-controls select{width:160px}.ft-chart-controls label{font-weight:400;margin:0}.ft-chart-scroll{overflow-x:auto}.ft-chart-scroll svg{display:block;width:100%;height:auto;max-height:380px;font-family:Roboto,Arial,sans-serif}.ft-chart-scroll svg text{fill:#60778b;font-size:11px}.ft-point:hover .ft-hit,.ft-point:focus .ft-hit{fill:#2387c81a}.ft-point:focus{outline:2px solid #2387c8}.ft-legend{display:flex;gap:20px;flex-wrap:wrap;font-size:12px;color:#60778b;margin-bottom:8px}.ft-dot{display:inline-block;width:10px;height:10px;border-radius:50%;margin-right:6px}.ft-extrema{display:flex;gap:12px;flex-wrap:wrap;margin:10px 0;font-size:12px}.ft-extrema span{padding:6px 10px;border-radius:6px;background:#ecfaf5;color:#168265}.ft-extrema span+span{background:#fff6e8;color:#ac6d0a}.ft-split{display:grid;grid-template-columns:1fr 1fr;gap:16px}.ft-op-row{display:grid;grid-template-columns:65px 1fr 80px;gap:12px;align-items:center;margin:13px 0;font-size:12px}.ft-op-track{background:#f1f6fa;border-radius:4px;height:18px}.ft-op-bar{height:18px;border-radius:4px;min-width:2px}.ft-week{display:flex;gap:13px;align-items:flex-end;height:165px;margin:22px 0 8px}.ft-week-col{flex:1;text-align:center;font-size:11px;min-width:0}.ft-week-col b{display:block;white-space:nowrap;margin-bottom:6px}.ft-week-col i{display:block;min-height:1px;border-radius:4px 4px 0 0}.ft-week-col span{display:block;margin-top:6px}.ft-table-wrap{overflow:auto}.ft-table{width:100%;border-collapse:collapse;white-space:nowrap}.ft-table th{background:#eaf3f9;padding:11px 12px;text-align:left;color:#42627b;font-size:12px}.ft-table td{padding:10px 12px;border-top:1px solid #e8eef3;font-size:12px}.ft-table tbody tr:hover{background:#f6fbff}.ft-table button{padding:3px 8px;background:transparent;border:0;color:#2387c8}.ft-positive{color:#159879}.ft-negative{color:#d64f60}.ft-empty{padding:42px 15px;text-align:center;color:#60778b}.ft-pager{display:flex;gap:10px;align-items:center;justify-content:flex-end;margin-top:14px;font-size:12px}.ft-modal{position:fixed;inset:0;z-index:10050;background:#173c5d66;display:flex;align-items:center;justify-content:center;padding:25px}.ft-modal .ft-dialog{width:1200px;max-width:100%;max-height:90vh;overflow:auto;background:#fff;border-radius:12px;padding:20px}.ft-modal[hidden]{display:none}.ft-modal .ft-table{min-width:1050px}.ft-detail-status{min-height:24px;font-size:12px;color:#31546f}.ft-report :focus-visible{outline:2px solid #2387c8;outline-offset:2px}@media(max-width:900px){.ft-kpis{grid-template-columns:1fr 1fr}.ft-split{grid-template-columns:1fr}}@media(max-width:550px){.ft-kpis{grid-template-columns:1fr}.ft-field{min-width:100%}.ft-head h1{font-size:23px}.ft-modal{padding:8px}.ft-week{gap:6px}.ft-week-col b{font-size:10px}}';
        s.textContent += '.ft-table-wrap{max-height:520px}.ft-table th{position:sticky;top:0;z-index:1}.ft-chart-controls{flex-wrap:wrap;min-width:0}.ft-chart-controls label{white-space:nowrap}';
        doc.head.appendChild(s);
    }
    function option(v, text) { return '<option value="' + esc(v) + '">' + esc(text || v) + '</option>'; }
    function start() {
        var app = root.document.querySelector('.rn-app[data-report-view="trend-finished"]');
        if (app) mount(app);
    }
    function mount(app) {
        var doc = app.ownerDocument; styles(doc); app.classList.add('ft-report');
        var initial = preset('30'), model = null, applied = null, tablePage = 0, chartType = 'line', moving = false;
        var today = iso(new Date()), summaryLoader, detailLoader, popup = null, detail = null, restoreFocus = null;
        var query = new URLSearchParams(root.location.search);
        if (query.get('fromDate')) initial.from = query.get('fromDate');
        if (query.get('toDate')) initial.to = query.get('toDate');
        app.innerHTML = '<header class="ft-head"><h1>Xu hướng sản lượng khai thác</h1><p>Phân tích các chuyến bay đã hoàn thành</p></header>' +
            '<div class="ft-card"><div class="ft-filters">' +
            '<div class="ft-field"><label for="ftFrom">Từ ngày</label><input type="date" id="ftFrom" max="' + plus(today, -1) + '" value="' + esc(initial.from) + '"></div>' +
            '<div class="ft-field"><label for="ftTo">Đến ngày</label><input type="date" id="ftTo" max="' + plus(today, -1) + '" value="' + esc(initial.to) + '"></div>' +
            '<div class="ft-field"><label for="ftPeriod">Nhóm theo</label><select id="ftPeriod">' + option('DAY', 'Ngày') + option('WEEK', 'Tuần (7 ngày)') + option('MONTH', 'Tháng') + '</select></div>' +
            '<div class="ft-field"><label for="ftCompare">So sánh</label><select id="ftCompare">' + option('YEAR', 'Cùng kỳ năm trước') + option('PREVIOUS', 'Kỳ liền trước') + '</select></div></div>' +
            '<div class="ft-presets"><button type="button" data-preset="7">7 ngày</button><button type="button" data-preset="30">30 ngày</button><button type="button" data-preset="month">Tháng hiện tại</button><button type="button" data-preset="year">Năm hiện tại</button></div>' +
            '<div class="ft-filters" style="margin-top:12px"><div class="ft-field"><label for="ftAirport">Sân bay</label><select id="ftAirport">' + option('ALL', 'Tất cả sân bay') + '</select></div>' +
            '<div class="ft-field"><label for="ftOper">Hãng bay</label><select id="ftOper">' + option('ALL', 'Tất cả hãng bay') + '</select></div>' +
            '<div class="ft-field"><label for="ftPerm">Loại phép</label><select id="ftPerm">' + option('LD') + option('O/F') + option('ALL', 'Tất cả') + '</select></div>' +
            '<button type="button" class="ft-primary" id="ftApply">Áp dụng</button></div><div class="ft-note" id="ftFilterNote" role="status"></div></div>' +
            '<div id="ftOutput" aria-live="polite"></div>';
        function el(s) { return app.querySelector(s); }
        ['airport', 'oper'].forEach(function (k) {
            var value = (query.get(k) || 'ALL').toUpperCase(), select = el(k === 'airport' ? '#ftAirport' : '#ftOper');
            if (value !== 'ALL') { select.innerHTML += option(value); select.value = value; }
        });
        var urlPerm = query.get('permType'); if (['LD', 'O/F', 'ALL'].indexOf(urlPerm) >= 0) el('#ftPerm').value = urlPerm;
        function filters() { return validate({ from: el('#ftFrom').value, to: el('#ftTo').value, period: el('#ftPeriod').value,
            compare: el('#ftCompare').value, airport: el('#ftAirport').value, oper: el('#ftOper').value, permType: el('#ftPerm').value }, today); }
        function connection(options) {
            if (!root.jQuery || !root.jQuery.ajax) throw new Error('Thiếu thư viện kết nối API.');
            return root.jQuery.ajax(options);
        }
        function syncOptions(select, values, text) {
            var current = select.value, all = {};
            values.concat(current === 'ALL' ? [] : [current]).forEach(function (v) { all[v] = true; });
            select.innerHTML = option('ALL', text) + Object.keys(all).sort().map(function (v) { return option(v, select.id === 'ftAirport' && airportNames[v] ? v + ' - ' + airportNames[v] : v); }).join('');
            select.value = current;
        }
        summaryLoader = loader(connection, function (state) {
            model = null;
            el('#ftApply').disabled = !!state.loading;
            if (state.loading) { el('#ftOutput').innerHTML = '<div class="ft-card ft-empty" role="status">Đang tải số liệu tổng hợp…</div>'; return; }
            if (state.error) {
                el('#ftOutput').innerHTML = '<div class="ft-card ft-empty" role="alert">' + esc(state.error) + '<br><button type="button" id="ftRetry">Thử lại</button></div>';
                el('#ftRetry').onclick = load; return;
            }
            model = state.value; today = model.meta.UTC_TODAY; tablePage = 0;
            render();
        });
        function load() {
            var q;
            try { q = filters(); } catch (e) { el('#ftFilterNote').textContent = e.message; return; }
            closePopup(); applied = q;
            el('#ftFilterNote').textContent = 'Đang truy vấn: ' + vn(q.from) + ' – ' + vn(q.to) + ' · ' + q.permType;
            var options;
            try { options = requestOptions(q); } catch (e) { el('#ftOutput').innerHTML = '<div class="ft-card ft-empty" role="alert">' + esc(e.message) + '</div>'; return; }
            summaryLoader.run(options, function (response) {
                var parsed = parse(response, q);
                syncOptions(el('#ftAirport'), parsed.airports, 'Tất cả sân bay'); syncOptions(el('#ftOper'), parsed.operatorOptions, 'Tất cả hãng bay');
                return build(parsed);
            });
        }
        function summaryText() { return vn(model.query.from) + ' – ' + vn(model.query.to) + ' · ' + model.query.permType + ' · ' + model.query.airport + ' · ' + model.query.oper; }
        function value(v) { return v === null ? 'Chưa có bản ghi' : num(v); }
        function bounds(b) { return b.from ? vn(b.from) + (b.from !== b.to ? ' – ' + vn(b.to) : '') : 'Không có ngày đối chiếu'; }
        function kpi(label, val, note, color) { return '<div class="ft-kpi" style="border-left-color:' + color + '"><span>' + label + '</span><strong>' + esc(val) + '</strong><small>' + esc(note) + '</small></div>'; }
        function extrema(items, label) {
            if (!items.length) return '<span>' + label + ': Chưa có bản ghi</span>';
            return '<span>' + label + ': ' + esc(items.slice(0, 3).map(function (b) { return b.label + (b.CURRENT.present < b.CURRENT.days ? ' *' : ''); }).join(', ')) + (items.length > 3 ? ' và ' + (items.length - 3) + ' mốc khác' : '') + ' · ' + num(items[0].CURRENT.total) + ' chuyến</span>';
        }
        function render() {
            var m = model, delta = m.totals.CURRENT - m.totals.COMPARE;
            var subtitle = 'So với ' + vn(m.meta.COMPARE_FROM) + ' – ' + vn(m.meta.COMPARE_TO);
            el('#ftFilterNote').textContent = 'Đang hiển thị: ' + summaryText();
            var html = '<div class="ft-kpis">' + kpi('TỔNG KỲ HIỆN TẠI', num(m.totals.CURRENT), 'Chuyến bay đã lưu hoàn thành', BLUE) +
                kpi('TỔNG KỲ SO SÁNH', num(m.totals.COMPARE), subtitle, GRAY) +
                kpi('CHÊNH LỆCH', signed(delta), percentText(m.totals.CURRENT, m.totals.COMPARE), delta < 0 ? RED : GREEN) +
                kpi('BÌNH QUÂN MỖI NGÀY', m.average === null ? '—' : num(m.average, 1), 'Theo ' + m.coverage.CURRENT.present + ' ngày có bản ghi / ' + m.coverage.CURRENT.days + ' ngày chọn', BLUE) + '</div>';
            var missingC = m.coverage.CURRENT.days - m.coverage.CURRENT.present, missingP = m.coverage.COMPARE.days - m.coverage.COMPARE.present;
            if (missingC || missingP) html += '<p class="ft-note ft-warning">Ngày chưa có bản ghi: hiện tại ' + missingC + ', so sánh ' + missingP + '. Biểu đồ để khoảng trống; chưa thể khẳng định không có chuyến hoặc dữ liệu đã đồng bộ đầy đủ. Tổng/chênh lệch chỉ phản ánh dữ liệu đang có.</p>';
            html += '<article class="ft-card"><div class="ft-title"><h2>Sản lượng theo ' + ({ DAY: 'ngày', WEEK: 'tuần', MONTH: 'tháng' })[m.query.period] + '</h2><div class="ft-chart-controls"><label><input type="checkbox" id="ftMoving"' + (moving && m.query.period === 'DAY' ? ' checked' : '') + (m.query.period !== 'DAY' ? ' disabled' : '') + '> Trung bình 7 ngày</label><select id="ftChartType" aria-label="Kiểu biểu đồ">' + option('line', 'Biểu đồ đường') + option('bar', 'Biểu đồ cột') + option('area', 'Biểu đồ miền') + '</select></div></div>' +
                '<div class="ft-legend"><span><i class="ft-dot" style="background:' + BLUE + '"></i>Kỳ hiện tại</span><span><i class="ft-dot" style="background:' + GRAY + '"></i>' + esc(m.query.compare === 'YEAR' ? 'Cùng kỳ năm trước' : 'Kỳ liền trước') + '</span></div><div class="ft-extrema">' + extrema(m.maxima, 'Cao nhất') + extrema(m.minima, 'Thấp nhất') + '</div><div class="ft-chart-scroll" id="ftChart"></div><div class="ft-detail-status" id="ftPointInfo" role="status">Di chuột hoặc Tab vào từng mốc; bấm để xem danh sách chuyến bay.</div>' +
                '<p class="ft-note">' + (m.query.period === 'WEEK' ? 'Mỗi tuần là 7 ngày liên tiếp kể từ đầu mỗi kỳ. ' : '') + (m.query.compare === 'YEAR' ? 'Cùng kỳ năm trước căn theo ngày/tháng, giữ riêng 29/02. ' : 'Kỳ liền trước có cùng số ngày, căn theo thứ tự ngày. ') + 'Khoảng trống không được nối thành số 0. Cao/thấp điểm tính trên các mốc có bản ghi; mốc chưa đủ ngày có dấu *.</p></article>';
            var top = m.operators.slice(0, 5), maxDelta = Math.max.apply(null, top.map(function (o) { return Math.abs(o.delta); }).concat([1]));
            html += '<div class="ft-split"><article class="ft-card"><h2>Hãng bay tăng / giảm mạnh nhất</h2><p class="ft-note">Xếp theo chênh lệch tuyệt đối so với kỳ so sánh</p>' +
                (top.length ? top.map(function (o) { return '<div class="ft-op-row"><b>' + esc(o.code) + '</b><div class="ft-op-track" style="position:relative;background:linear-gradient(to right,#f1f6fa 49.5%,#b7cad9 49.5%,#b7cad9 50.5%,#f1f6fa 50.5%)"><div class="ft-op-bar" style="position:absolute;min-width:0;' + (o.delta < 0 ? 'right' : 'left') + ':50%;width:' + (Math.abs(o.delta) / maxDelta * 50) + '%;background:' + (o.delta < 0 ? RED : GREEN) + '"></div></div><strong class="' + (o.delta < 0 ? 'ft-negative' : 'ft-positive') + '" title="Hiện tại ' + o.current + '; so sánh ' + o.previous + '">' + signed(o.delta) + '</strong></div>'; }).join('') : '<div class="ft-empty">Chưa có bản ghi</div>') +
                '<p class="ft-note">Các hãng còn lại: ' + signed(m.operators.slice(5).reduce(function (s, o) { return s + o.delta; }, 0)) + ' chuyến. Hãng thiếu mã nằm trong (UNKNOWN).</p></article>' +
                '<article class="ft-card"><h2>Nhịp khai thác trong tuần</h2><p class="ft-note">Bình quân chuyến / ngày có bản ghi · kỳ hiện tại</p><div class="ft-week">';
            var weekMax = Math.max.apply(null, m.weekdays.map(function (w) { return w.average || 0; }).concat([1]));
            html += m.weekdays.map(function (w) { return '<div class="ft-week-col" title="' + esc(w.label + ': ' + w.days + '/' + w.calendar + ' ngày có bản ghi; ' + w.total + ' chuyến') + '"><b>' + (w.average === null ? '—' : num(w.average, 1)) + '</b><i style="height:' + (w.average === null ? 1 : 115 * w.average / weekMax) + 'px;background:' + (w.average === weekMax ? GREEN : BLUE) + '"></i><span>' + w.label + '</span></div>'; }).join('') + '</div></article></div>';
            html += '<article class="ft-card"><div class="ft-title"><h2>Chi tiết theo ' + ({ DAY: 'ngày', WEEK: 'tuần', MONTH: 'tháng' })[m.query.period] + '</h2><button type="button" id="ftExport" class="ft-excel">Export Excel</button></div><div id="ftTable"></div><p class="ft-note">* Mốc còn ngày chưa có bản ghi. Tổng đếm mỗi bản ghi lưu trữ một lần; chuyến Delay đã nằm trong tổng, không cộng thêm. Không tự xác nhận dữ liệu đã chốt.</p></article>';
            el('#ftOutput').innerHTML = html;
            el('#ftChartType').value = chartType;
            el('#ftChartType').onchange = function () { chartType = this.value; renderChart(); };
            el('#ftMoving').onchange = function () { moving = this.checked; renderChart(); };
            el('#ftExport').onclick = exportTable;
            renderChart(); renderTable();
        }
        function renderChart() {
            el('#ftChart').innerHTML = plot(model, chartType, moving);
            Array.prototype.forEach.call(el('#ftChart').querySelectorAll('[data-point]'), function (node) {
                var i = Number(node.getAttribute('data-point')), b = model.rows[i];
                function info() { el('#ftPointInfo').textContent = b.label + ' · Hiện tại: ' + value(b.CURRENT.total) + ' (' + bounds(b.CURRENT) + ') · So sánh: ' + value(b.COMPARE.total) + ' (' + bounds(b.COMPARE) + ')'; }
                node.onmouseenter = node.onfocus = info;
                node.onclick = function () { if (b.CURRENT.from) openDetail(i, 'CURRENT', node); else if (b.COMPARE.from) openDetail(i, 'COMPARE', node); };
                node.onkeydown = function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); node.onclick(); } };
            });
        }
        function cell(b) { return b.total === null ? 'Chưa có bản ghi' : num(b.total) + (b.present < b.days ? ' *' : ''); }
        function renderTable() {
            var start = tablePage * 31, rows = model.rows.slice(start, start + 31);
            el('#ftTable').innerHTML = '<div class="ft-table-wrap"><table class="ft-table"><thead><tr><th>Mốc thời gian</th><th>Kỳ hiện tại</th><th>Kỳ so sánh</th><th>± Chuyến</th><th>± %</th><th>Chi tiết</th></tr></thead><tbody>' + rows.map(function (b, i) {
                var missing = b.difference === null;
                return '<tr><td>' + esc(b.label) + '<div class="ft-note">' + esc(bounds(b.CURRENT)) + '</div></td><td>' + cell(b.CURRENT) + '</td><td>' + cell(b.COMPARE) + '<div class="ft-note">' + esc(bounds(b.COMPARE)) + '</div></td><td class="' + (b.difference < 0 ? 'ft-negative' : 'ft-positive') + '">' + (missing ? '—' : signed(b.difference)) + '</td><td>' + (missing ? 'Không đủ bản ghi' : percentText(b.CURRENT.total, b.COMPARE.total)) + '</td><td>' +
                    ['CURRENT', 'COMPARE'].map(function (s) { return '<button type="button" data-detail="' + (start + i) + '" data-side="' + s + '"' + (!b[s].from ? ' disabled' : '') + '>' + (s === 'CURRENT' ? 'Hiện tại' : 'So sánh') + '</button>'; }).join('') + '</td></tr>';
            }).join('') + '</tbody></table></div><div class="ft-pager"><span>' + (start + 1) + '–' + Math.min(start + 31, model.rows.length) + ' / ' + model.rows.length + ' mốc</span><button type="button" id="ftPrev"' + (!tablePage ? ' disabled' : '') + '>Trước</button><button type="button" id="ftNext"' + (start + 31 >= model.rows.length ? ' disabled' : '') + '>Sau</button></div>';
            el('#ftPrev').onclick = function () { tablePage--; renderTable(); };
            el('#ftNext').onclick = function () { tablePage++; renderTable(); };
            Array.prototype.forEach.call(el('#ftTable').querySelectorAll('[data-detail]'), function (b) { b.onclick = function () { openDetail(Number(this.getAttribute('data-detail')), this.getAttribute('data-side'), this); }; });
        }
        function exportTable() {
            if (!model || !root.ReportControls || !root.ReportControls.exportExcel) return;
            var columns = [{ key: 'label', label: 'Mốc thời gian' }, { key: 'currentDates', label: 'Ngày kỳ hiện tại' },
                { key: 'compareDates', label: 'Ngày kỳ so sánh' }, { key: 'current', label: 'Kỳ hiện tại' },
                { key: 'previous', label: 'Kỳ so sánh' }, { key: 'delta', label: 'Chênh lệch' }, { key: 'percent', label: 'Tỷ lệ' },
                { key: 'coverage', label: 'Ngày có bản ghi (hiện tại / so sánh)' }];
            root.ReportControls.exportExcel({ fileName: 'XuHuongSanLuong_' + model.query.from + '_' + model.query.to,
                watermark: 'Xu hướng sản lượng khai thác · ' + summaryText() + ' · ' + vn(model.meta.COMPARE_FROM) + ' – ' + vn(model.meta.COMPARE_TO),
                columns: columns, rows: model.rows.map(function (b) { return { label: b.label, currentDates: bounds(b.CURRENT), compareDates: bounds(b.COMPARE),
                    current: cell(b.CURRENT), previous: cell(b.COMPARE), delta: b.difference === null ? '—' : signed(b.difference),
                    percent: b.difference === null ? 'Không đủ bản ghi' : percentText(b.CURRENT.total, b.COMPARE.total),
                    coverage: b.CURRENT.present + '/' + b.CURRENT.days + ' ; ' + b.COMPARE.present + '/' + b.COMPARE.days }; }) });
        }
        function closePopup() {
            if (detailLoader) detailLoader.cancel();
            if (popup) { doc.removeEventListener('keydown', trap); popup.remove(); popup = null; if (restoreFocus && restoreFocus.isConnected) restoreFocus.focus(); }
        }
        function trap(e) {
            if (!popup) return;
            if (e.key === 'Escape') { closePopup(); return; }
            if (e.key !== 'Tab') return;
            var nodes = popup.querySelectorAll('button:not(:disabled),[tabindex="0"]'), first = nodes[0], last = nodes[nodes.length - 1];
            if (e.shiftKey && doc.activeElement === first) { e.preventDefault(); last.focus(); }
            else if (!e.shiftKey && doc.activeElement === last) { e.preventDefault(); first.focus(); }
        }
        function openDetail(index, side, trigger) {
            closePopup(); restoreFocus = trigger;
            var b = model.rows[index][side]; detail = { side: side, from: b.from, to: b.to, page: 0 };
            popup = doc.createElement('div'); popup.className = 'ft-modal ft-report';
            popup.innerHTML = '<section class="ft-dialog" role="dialog" aria-modal="true" aria-labelledby="ftDetailTitle"><div class="ft-title"><h2 id="ftDetailTitle">Danh sách chuyến bay · ' + esc(side === 'CURRENT' ? 'Kỳ hiện tại' : 'Kỳ so sánh') + ' · ' + esc(bounds(b)) + '</h2><button type="button" id="ftClose" aria-label="Đóng">×</button></div><div id="ftDetailBody" aria-live="polite"></div></section>';
            doc.body.appendChild(popup); popup.querySelector('#ftClose').onclick = closePopup;
            popup.onclick = function (e) { if (e.target === popup) closePopup(); };
            doc.addEventListener('keydown', trap); popup.querySelector('#ftClose').focus();
            detailLoader = loader(connection, function (state) {
                if (!popup) return;
                var target = popup.querySelector('#ftDetailBody');
                if (state.loading) { target.innerHTML = '<p class="ft-empty">Đang tải chuyến bay…</p>'; return; }
                if (state.error) { target.innerHTML = '<p role="alert">' + esc(state.error) + '</p><button type="button" id="ftDetailRetry">Thử lại</button>'; target.querySelector('button').onclick = loadDetail; return; }
                var result = state.value, offset = detail.page * 100;
                var fields = [['FLIGHT_ID','Flight ID'],['FLIGHTDATE','Ngày bay'],['FLIGHTNBR','Callsign'],['OPER_ID','Hãng'],['REGISTRATION','Regis'],['FROM_AIRP','From'],['TO_AIRP','To'],['ETD','ETD'],['ETA','ETA'],['ATD','ATD'],['ATA','ATA']];
                target.innerHTML = '<div class="ft-table-wrap"><table class="ft-table"><thead><tr><th>STT</th>' + fields.map(function (f) { return '<th>' + f[1] + '</th>'; }).join('') + '</tr></thead><tbody>' + result.rows.map(function (r, i) { return '<tr><td>' + (offset + i + 1) + '</td>' + fields.map(function (f) { return '<td>' + esc(f[0] === 'FLIGHTDATE' ? vn(r[f[0]]) : r[f[0]]) + '</td>'; }).join('') + '</tr>'; }).join('') + '</tbody></table></div>' +
                    (!result.rows.length ? '<p class="ft-empty">Không có bản ghi trong khoảng ngày/bộ lọc này.</p>' : '') + '<div class="ft-pager"><span>Tổng ' + num(result.total) + ' bản ghi</span><button type="button" id="ftDetailPrev"' + (!detail.page ? ' disabled' : '') + '>Trước</button><button type="button" id="ftDetailNext"' + (offset + result.rows.length >= result.total ? ' disabled' : '') + '>Sau</button></div>';
                target.querySelector('#ftDetailPrev').onclick = function () { detail.page--; loadDetail(); };
                target.querySelector('#ftDetailNext').onclick = function () { detail.page++; loadDetail(); };
            });
            loadDetail();
        }
        function loadDetail() {
            detailLoader.run(requestOptions(applied, detail), function (r) {
                if (!r || ['00', '0'].indexOf(String(r.Code)) < 0 || !Array.isArray(r.ListValue)) throw new Error(r && r.Message || 'Không tải được danh sách chuyến bay.');
                var rows = r.ListValue, total = rows.length ? integer(rows[0].TOTAL_ROWS) : 0;
                if (rows.length > 100 || (rows.length && total < detail.page * 100 + rows.length)) throw new Error('Phân trang không hợp lệ.');
                rows.forEach(function (row) { date(row.FLIGHTDATE); if (row.FLIGHTDATE < detail.from || row.FLIGHTDATE > detail.to || integer(row.TOTAL_ROWS) !== total) throw new Error('Dữ liệu chi tiết không khớp khoảng ngày.'); });
                return { rows: rows, total: total };
            });
        }
        el('#ftApply').onclick = load;
        Array.prototype.forEach.call(app.querySelectorAll('input,select'), function (input) { input.addEventListener('change', function () { el('#ftFilterNote').textContent = 'Bộ lọc đã thay đổi. Bấm Áp dụng để tải lại số liệu.'; }); });
        Array.prototype.forEach.call(app.querySelectorAll('[data-preset]'), function (button) { button.onclick = function () {
            var kind = this.getAttribute('data-preset'), range = preset(kind); el('#ftFrom').value = range.from; el('#ftTo').value = range.to;
            el('#ftPeriod').value = kind === 'year' ? 'MONTH' : 'DAY'; load();
        }; });
        load();
        return { reload: load, destroy: function () { summaryLoader.cancel(); closePopup(); } };
    }
    return { start: start, mount: mount, parse: parse, build: build, plot: plot, payload: payload,
        comparison: comparison, preset: preset, validate: validate, percent: percent, loader: loader, requestOptions: requestOptions };
}));
