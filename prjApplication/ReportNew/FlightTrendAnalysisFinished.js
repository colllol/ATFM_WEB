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
    function yearBefore(s, offset) {
        var d = date(s), y = d.getUTCFullYear() + (offset == null ? -1 : offset), m = d.getUTCMonth(), day = d.getUTCDate();
        var last = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
        return iso(new Date(Date.UTC(y, m, Math.min(day, last))));
    }
    function years(value, from) {
        var items = Array.isArray(value) ? value.slice() : String(value || '').split(',');
        if (!items.length || items.length > 5 || items.some(function (v) { return !/^\d{4}$/.test(String(v)); })) throw new Error('Chọn từ 1 đến 5 năm đối chiếu.');
        items = items.map(Number).sort(function (a, b) { return b - a; });
        var current = date(from).getUTCFullYear();
        if (items.some(function (v, i) { return v < 1900 || v >= current || items.indexOf(v) !== i; })) throw new Error('Năm đối chiếu phải từ 1900, trước năm bắt đầu và không trùng nhau.');
        return items;
    }
    function comparison(from, to, mode, selected) {
        var offset = mode === 'YEARS' ? years(selected, from)[0] - date(from).getUTCFullYear() : -1;
        return mode === 'PREVIOUS' ? { from: plus(from, -span(from, to)), to: plus(from, -1) } : { from: yearBefore(from, offset), to: yearBefore(to, offset) };
    }
    function periodList(q) {
        var baseYear = date(q.from).getUTCFullYear(), palette = [BLUE, GRAY, '#16b89a', '#8b70d8', '#e7a234', '#d66b91'];
        var list = [{ id: 'CURRENT', side: 'CURRENT', year: baseYear, from: q.from, to: q.to, label: String(baseYear) + ' · Hiện tại', color: BLUE }];
        if (q.compare === 'YEARS') years(q.years, q.from).forEach(function (y, i) {
            list.push({ id: i ? 'Y' + y : 'COMPARE', side: 'Y' + y, year: y,
                from: yearBefore(q.from, y - baseYear), to: yearBefore(q.to, y - baseYear), label: String(y), color: palette[i + 1] });
        });
        else {
            var c = comparison(q.from, q.to, q.compare);
            list.push({ id: 'COMPARE', side: 'COMPARE', year: date(c.from).getUTCFullYear(), from: c.from, to: c.to,
                label: q.compare === 'PREVIOUS' ? 'Kỳ liền trước' : c.from.slice(0, 4), color: GRAY });
        }
        list.forEach(function (p) { if (p.from.slice(0, 4) !== p.to.slice(0, 4)) p.label += ' (' + p.from.slice(0, 4) + '–' + p.to.slice(0, 4) + ')'; });
        return list;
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
        if (['YEAR', 'YEARS', 'PREVIOUS'].indexOf(q.compare) < 0 || ['ALL', 'LD', 'O/F'].indexOf(q.permType) < 0 ||
            !/^(ALL|[A-Z]{4})$/.test(q.airport) || !/^[A-Z0-9/-]{1,20}$/.test(q.oper)) throw new Error('Bộ lọc không hợp lệ.');
        if (q.compare === 'YEARS') {
            if (n > 366) throw new Error('So sánh nhiều năm chỉ chọn khoảng tối đa 366 ngày để hạn chế tải.');
            q.years = years(q.years, q.from);
        }
        return q;
    }
    function payload(q, detail) {
        return { P_MODE: detail ? 'DETAIL' : 'SUMMARY', P_FROM_DATE: q.from, P_TO_DATE: q.to,
            P_PERIOD: q.period, P_COMPARE: q.compare, P_YEARS: q.compare === 'YEARS' ? years(q.years, q.from).join(',') : '', P_AIRPORT: q.airport, P_OPER: q.oper, P_PERMTYPE: q.permType,
            P_DETAIL_SIDE: detail ? detail.side : 'CURRENT', P_DETAIL_FROM: detail ? detail.from : '',
            P_DETAIL_TO: detail ? detail.to : '', P_PAGE_INDEX: detail ? detail.page : 0, P_PAGE_SIZE: 100 };
    }
    function parseSingle(response, expected) {
        if (!response || ['00', '0'].indexOf(String(response.Code)) < 0) throw new Error(response && response.Message || 'Không lấy được số liệu tổng hợp.');
        if (!Array.isArray(response.ListValue)) throw new Error('API không trả bảng tổng hợp. Kiểm tra cursor FlightTrendSummaryYears.');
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
        var m = result.meta, c = comparison(m.FROM_DATE, m.TO_DATE, m.COMPARE, m.YEARS);
        date(m.UTC_TODAY);
        var q = validate({ from: m.FROM_DATE, to: m.TO_DATE, period: m.PERIOD, compare: m.COMPARE,
            airport: m.AIRPORT, oper: m.OPER, permType: m.PERMTYPE, years: m.COMPARE === 'YEARS' ? m.YEARS : undefined }, m.UTC_TODAY);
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
    function parse(response, expected) {
        if (!response || ['00', '0'].indexOf(String(response.Code)) < 0) return parseSingle(response, expected);
        if (!response || !Array.isArray(response.ListValue)) return parseSingle(response, expected);
        var rows = response.ListValue, meta = {}, definitions = {};
        rows.forEach(function (r) { if (r && r.ROW_KIND === 'META') meta[r.ITEM_KEY] = r.ITEM_VALUE || ''; });
        var q = { from: meta.FROM_DATE, to: meta.TO_DATE, period: meta.PERIOD, compare: meta.COMPARE,
            years: meta.YEARS, airport: meta.AIRPORT, oper: meta.OPER, permType: meta.PERMTYPE };
        validate(q, meta.UTC_TODAY);
        var periods = periodList(q), allowed = periods.map(function (p) { return p.side; });
        rows.forEach(function (r) {
            if (r && r.ROW_KIND === 'PERIOD') {
                if (definitions[r.PERIOD_SIDE]) throw new Error('Kỳ thống kê trả về bị trùng.');
                definitions[r.PERIOD_SIDE] = r;
            }
            if (r && ['DAY', 'OPERATOR'].indexOf(r.ROW_KIND) >= 0 && allowed.indexOf(r.PERIOD_SIDE) < 0) throw new Error('API trả năm ngoài danh sách đã chọn.');
        });
        if (q.compare === 'YEARS' || Object.keys(definitions).length) {
            if (Object.keys(definitions).length !== periods.length) throw new Error('API thiếu định nghĩa kỳ đối chiếu.');
            periods.forEach(function (p) {
                var r = definitions[p.side];
                if (!r || r.ITEM_KEY !== p.from.slice(0, 4) || r.ITEM_VALUE !== p.from + '|' + p.to) throw new Error('Ngày/năm đối chiếu không đúng.');
            });
        }
        if (q.compare !== 'YEARS') return parseSingle({ Code: response.Code, Message: response.Message, ListValue: rows.filter(function (r) { return r.ROW_KIND !== 'PERIOD'; }) }, expected);
        if (meta.YEARS !== q.years.join(',') || meta.COMPARE_FROM !== periods[1].from || meta.COMPARE_TO !== periods[1].to) throw new Error('Mốc KPI hoặc danh sách năm trả về không đúng.');
        // Reuse the same strict single-comparison checks in memory; no extra API call.
        function normalized(p, isBase) {
            var normalizedRows = rows.filter(function (r) {
                return r.ROW_KIND !== 'PERIOD' && (['DAY', 'OPERATOR'].indexOf(r.ROW_KIND) < 0 || r.PERIOD_SIDE === 'CURRENT' || r.PERIOD_SIDE === p.side);
            }).map(function (r) {
                var copy = Object.assign({}, r);
                if (copy.PERIOD_SIDE === p.side) copy.PERIOD_SIDE = 'COMPARE';
                if (copy.ROW_KIND === 'META') {
                    if (copy.ITEM_KEY === 'COMPARE_FROM') copy.ITEM_VALUE = p.from;
                    if (copy.ITEM_KEY === 'COMPARE_TO') copy.ITEM_VALUE = p.to;
                    if (copy.ITEM_KEY === 'YEARS' && !isBase) copy.ITEM_VALUE = String(p.year);
                }
                return copy;
            });
            return parseSingle({ Code: response.Code, Message: response.Message, ListValue: normalizedRows }, isBase ? expected : null);
        }
        var result = normalized(periods[1], true);
        result.extra = periods.slice(2).map(function (p) { return { period: p, data: normalized(p, false) }; });
        return result;
    }
    function buildSingle(data) {
        var q = data.query, buckets = {}, totals = {}, coverage = {}, weekdays = [], daySeries = {};
        for (var w = 0; w < 7; w++) weekdays.push({ total: 0, days: 0, calendar: 0, label: w === 6 ? 'CN' : 'T' + (w + 2) });
        ['CURRENT', 'COMPARE'].forEach(function (side) {
            totals[side] = 0; coverage[side] = { present: 0, days: data.days[side].length };
            var start = side === 'CURRENT' ? q.from : data.meta.COMPARE_FROM;
            data.days[side].forEach(function (d, i) {
                var shift = q.compare === 'YEARS' ? Number(q.from.slice(0, 4)) - Number(data.meta.COMPARE_FROM.slice(0, 4)) : 1;
                var aligned = side === 'CURRENT' ? d.day : q.compare === 'PREVIOUS' ? plus(q.from, i) : (Number(d.day.slice(0, 4)) + shift) + d.day.slice(4);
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
            b.label = q.period === 'DAY' ? short(b.key) + (q.from.slice(0, 4) !== q.to.slice(0, 4) ? '/' + b.key.slice(2, 4) : '') : q.period === 'MONTH' ? b.key.slice(5, 7) + '/' + b.key.slice(0, 4) :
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
    function build(data) {
        var model = buildSingle(data), periods = periodList(data.query), byKey = {}, movingByKey = {};
        model.rows.forEach(function (b, i) { byKey[b.key] = b; movingByKey[b.key] = model.moving[i]; });
        function empty() { return { from: '', to: '', days: 0, present: 0, total: null }; }
        (data.extra || []).forEach(function (e) {
            var other = buildSingle(e.data), p = periods.find(function (v) { return v.side === e.period.side; });
            p.total = other.totals.COMPARE; p.coverage = other.coverage.COMPARE;
            other.rows.forEach(function (b) {
                if (!byKey[b.key]) byKey[b.key] = { key: b.key, order: b.order, label: b.label, CURRENT: b.CURRENT, COMPARE: empty(), difference: null };
                byKey[b.key][p.id] = b.COMPARE;
            });
        });
        periods[0].total = model.totals.CURRENT; periods[0].coverage = model.coverage.CURRENT;
        periods[1].total = model.totals.COMPARE; periods[1].coverage = model.coverage.COMPARE;
        periods.forEach(function (p) { p.average = p.coverage.present ? p.total / p.coverage.present : null; });
        model.rows = Object.keys(byKey).map(function (k) { return byKey[k]; }).sort(function (a, b) { return a.order < b.order ? -1 : a.order > b.order ? 1 : 0; });
        model.rows.forEach(function (b) { periods.forEach(function (p) { if (!b[p.id]) b[p.id] = empty(); }); });
        model.moving = model.rows.map(function (b) { return movingByKey[b.key] == null ? null : movingByKey[b.key]; });
        model.periods = periods; model.baseline = periods[1];
        return model;
    }
    function plot(model, type, moving, hidden) {
        var rows = model.rows, visible = model.periods.filter(function (p) { return !(hidden && hidden[p.id]); });
        var width = Math.max(980, Math.min(14000, rows.length * Math.max(22, visible.length * 9))), height = 320;
        var left = 65, right = 24, top = 26, bottom = 44, pw = width - left - right, ph = height - top - bottom;
        var values = [];
        rows.forEach(function (b) { visible.forEach(function (p) { if (b[p.id].total !== null) values.push(b[p.id].total); }); });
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
        function series(vals, color, dash, current) {
            var runs = [], run = [];
            vals.forEach(function (v, i) { if (v == null) { if (run.length) runs.push(run); run = []; } else run.push([x(i), y(v)]); });
            if (run.length) runs.push(run);
            runs.forEach(function (points) {
                var coords = points.map(function (p) { return p.join(','); }).join(' ');
                if (type === 'area' && !dash) parts.push('<polygon points="' + points[0][0] + ',' + (top + ph) + ' ' + coords + ' ' + points[points.length - 1][0] + ',' + (top + ph) + '" fill="' + color + '" opacity=".08"/>');
                parts.push('<polyline points="' + coords + '" fill="none" stroke="' + color + '" stroke-width="' + (current ? 3.2 : 2.1) + '"' + (dash ? ' stroke-dasharray="6 4"' : '') + '/>');
                if (!dash) points.forEach(function (p) { parts.push('<circle cx="' + p[0] + '" cy="' + p[1] + '" r="3" fill="' + color + '"/>'); });
            });
        }
        if (type !== 'bar') {
            visible.slice().reverse().forEach(function (p) { series(rows.map(function (b) { return b[p.id].total; }), p.color, false, p.id === 'CURRENT'); });
        }
        if (moving && model.query.period === 'DAY' && !(hidden && hidden.CURRENT)) series(model.moving, '#11734f', true);
        rows.forEach(function (b, i) {
            if (type === 'bar') visible.forEach(function (p, j) {
                var v = b[p.id].total, bw = Math.min(16, step * .85 / Math.max(1, visible.length));
                if (v !== null) parts.push('<rect x="' + (x(i) - bw * visible.length / 2 + bw * j) + '" y="' + y(v) + '" width="' + Math.max(1, bw - 1) + '" height="' + (ph * v / max) + '" fill="' + p.color + '" rx="2"/>');
            });
            var labelStep = Math.max(1, Math.ceil(rows.length / 15));
            if (i === rows.length - 1 || (i % labelStep === 0 && rows.length - 1 - i >= labelStep)) parts.push('<text x="' + x(i) + '" y="' + (height - 16) + '" text-anchor="middle">' + esc(b.label) + '</text>');
            parts.push('<g class="ft-point" tabindex="0" role="button" data-point="' + i + '" aria-label="' + esc(b.label) + '"><title>' + esc(b.label + ' · ' + visible.map(function (p) { return p.label + ': ' + (b[p.id].total === null ? 'Chưa có bản ghi' : num(b[p.id].total)); }).join(' · ')) + '</title><rect class="ft-hit" x="' + (left + i * step) + '" y="' + top + '" width="' + step + '" height="' + ph + '" fill="transparent"/></g>');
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
                    onState({ error: status === 'timeout' ? 'Truy vấn quá thời gian chờ. Vui lòng thử lại.' : 'Không gọi được API FlightTrendSummaryYears. Kiểm tra kết nối và package.' });
                });
            } catch (e) { onState({ error: e.message }); }
        }, cancel: function () { generation++; if (pending && pending.abort) pending.abort(); } };
    }
    function requestOptions(q, detail) {
        if (!root.reportApiBase) throw new Error('Chưa cấu hình địa chỉ API trên MasterPage.');
        var _urlPath = 'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=FlightTrendSummaryYears';
        return { method: 'PUT', url: root.reportApiBase.replace(/\/?$/, '/') + _urlPath,
            contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 60000, data: JSON.stringify(payload(q, detail)) };
    }
    function styles(doc) {
        if (doc.getElementById('ftFinishedStyles')) return;
        var s = doc.createElement('style'); s.id = 'ftFinishedStyles';
        s.textContent = '.ft-report{font-family:Roboto,Arial,sans-serif;color:#173c5d}.ft-report *{box-sizing:border-box}.ft-head{margin:8px 0 18px}.ft-head p{color:#718397;margin:5px 0}.ft-head h1{font-size:28px;color:#173c5d;margin:0}.ft-card{padding:18px;border:1px solid #d9e7f2;border-radius:14px;background:#fff;box-shadow:0 4px 14px #173c5d0a;margin-bottom:16px}.ft-filters{display:flex;gap:14px;flex-wrap:wrap;align-items:flex-end}.ft-field{display:flex;flex-direction:column;gap:6px;flex:1;min-width:150px;font-size:12px}.ft-field label{font-weight:600;color:#31546f}.ft-report input:not([type=checkbox]),.ft-report select{height:38px;border:1px solid #cbdfea;border-radius:7px;padding:7px 10px;color:#294c68;background:#fff;width:100%}.ft-presets{display:flex;gap:7px;flex-wrap:wrap;margin-top:12px}.ft-report button{border:1px solid #cbdfea;border-radius:6px;background:#f6fbff;color:#294c68;padding:8px 13px;cursor:pointer}.ft-report button:hover{background:#e8f4fc}.ft-report button:disabled{opacity:.5;cursor:default}.ft-report .ft-primary{background:#2387c8;color:#fff;border-color:#2387c8;white-space:nowrap;height:38px}.ft-report .ft-excel{background:#178b50;color:#fff;border:0}.ft-note{font-size:12px;color:#718397;line-height:1.6;margin:10px 0 0}.ft-warning{color:#9c6714;background:#fff7e8;padding:8px 12px;border-radius:6px}.ft-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:14px}.ft-kpi{padding:18px;border:1px solid #d9e7f2;border-left:4px solid #2387c8;border-radius:12px;background:#fff;margin-bottom:16px}.ft-kpi span{font-size:11px;color:#5a7184;font-weight:700;display:block}.ft-kpi strong{font-size:30px;display:block;margin:8px 0;color:#173c5d}.ft-kpi small{color:#718397;font-size:12px}.ft-title{display:flex;justify-content:space-between;gap:14px;align-items:center;flex-wrap:wrap;margin-bottom:10px}.ft-report h2{font-size:18px;margin:0;color:#244b6b}.ft-chart-controls{display:flex;align-items:center;gap:15px;font-size:12px}.ft-chart-controls select{width:160px}.ft-chart-controls label{font-weight:400;margin:0}.ft-chart-scroll{overflow-x:auto}.ft-chart-scroll svg{display:block;width:100%;height:auto;max-height:380px;font-family:Roboto,Arial,sans-serif}.ft-chart-scroll svg text{fill:#60778b;font-size:11px}.ft-point:hover .ft-hit,.ft-point:focus .ft-hit{fill:#2387c81a}.ft-point:focus{outline:2px solid #2387c8}.ft-legend{display:flex;gap:20px;flex-wrap:wrap;font-size:12px;color:#60778b;margin-bottom:8px}.ft-dot{display:inline-block;width:10px;height:10px;border-radius:50%;margin-right:6px}.ft-extrema{display:flex;gap:12px;flex-wrap:wrap;margin:10px 0;font-size:12px}.ft-extrema span{padding:6px 10px;border-radius:6px;background:#ecfaf5;color:#168265}.ft-extrema span+span{background:#fff6e8;color:#ac6d0a}.ft-split{display:grid;grid-template-columns:1fr 1fr;gap:16px}.ft-op-row{display:grid;grid-template-columns:65px 1fr 80px;gap:12px;align-items:center;margin:13px 0;font-size:12px}.ft-op-track{background:#f1f6fa;border-radius:4px;height:18px}.ft-op-bar{height:18px;border-radius:4px;min-width:2px}.ft-week{display:flex;gap:13px;align-items:flex-end;height:165px;margin:22px 0 8px}.ft-week-col{flex:1;text-align:center;font-size:11px;min-width:0}.ft-week-col b{display:block;white-space:nowrap;margin-bottom:6px}.ft-week-col i{display:block;min-height:1px;border-radius:4px 4px 0 0}.ft-week-col span{display:block;margin-top:6px}.ft-table-wrap{overflow:auto}.ft-table{width:100%;border-collapse:collapse;white-space:nowrap}.ft-table th{background:#eaf3f9;padding:11px 12px;text-align:left;color:#42627b;font-size:12px}.ft-table td{padding:10px 12px;border-top:1px solid #e8eef3;font-size:12px}.ft-table tbody tr:hover{background:#f6fbff}.ft-table button{padding:3px 8px;background:transparent;border:0;color:#2387c8}.ft-positive{color:#159879}.ft-negative{color:#d64f60}.ft-empty{padding:42px 15px;text-align:center;color:#60778b}.ft-pager{display:flex;gap:10px;align-items:center;justify-content:flex-end;margin-top:14px;font-size:12px}.ft-modal{position:fixed;inset:0;z-index:10050;background:#173c5d66;display:flex;align-items:center;justify-content:center;padding:25px}.ft-modal .ft-dialog{width:1200px;max-width:100%;max-height:90vh;overflow:auto;background:#fff;border-radius:12px;padding:20px}.ft-modal[hidden]{display:none}.ft-modal .ft-table{min-width:1050px}.ft-detail-status{min-height:24px;font-size:12px;color:#31546f}.ft-report :focus-visible{outline:2px solid #2387c8;outline-offset:2px}@media(max-width:900px){.ft-kpis{grid-template-columns:1fr 1fr}.ft-split{grid-template-columns:1fr}}@media(max-width:550px){.ft-kpis{grid-template-columns:1fr}.ft-field{min-width:100%}.ft-head h1{font-size:23px}.ft-modal{padding:8px}.ft-week{gap:6px}.ft-week-col b{font-size:10px}}';
        s.textContent += '.ft-table-wrap{max-height:520px}.ft-table th{position:sticky;top:0;z-index:1}.ft-chart-controls{flex-wrap:wrap;min-width:0}.ft-chart-controls label{white-space:nowrap}';
        s.textContent += '.ft-years{display:flex;align-items:center;gap:12px;flex-wrap:wrap;margin:14px 0}.ft-years[hidden]{display:none}.ft-year-chips{display:flex;gap:6px;flex-wrap:wrap}.ft-report .ft-chip{background:#e7f2ff;color:#1c6098;padding:5px 9px}.ft-year-picker{position:relative;font-size:12px}.ft-year-picker summary{cursor:pointer;padding:7px 10px;border:1px solid #cbdfea;border-radius:6px;list-style:none}.ft-year-menu{position:absolute;top:38px;left:0;width:290px;max-height:320px;overflow:auto;z-index:30;padding:13px;border:1px solid #cbdfea;border-radius:8px;background:white;box-shadow:0 6px 20px #173c5d26}.ft-year-options{display:grid;grid-template-columns:repeat(3,1fr);gap:9px;margin-bottom:12px}.ft-year-options label{font-size:12px;font-weight:400;cursor:pointer}.ft-year-add{display:flex;gap:8px}.ft-year-add input{min-width:0}.ft-report .ft-legend-button{background:transparent;border:0;padding:3px;font-size:12px}.ft-legend-button[aria-pressed=false]{opacity:.4;text-decoration:line-through}.ft-year-row-current{background:#edf6ff}.ft-chart-area{position:relative}.ft-hover{position:absolute;z-index:15;background:#173c5d;color:white;border-radius:8px;padding:10px 13px;font-size:12px;line-height:1.8;pointer-events:none;box-shadow:0 4px 12px #173c5d33;max-width:280px}.ft-hover[hidden]{display:none}.ft-year-count{font-size:12px;color:#60778b}.ft-year-note{font-size:12px;color:#718397;width:100%}.ft-report .ft-refresh{height:38px;white-space:nowrap}@media(max-width:550px){.ft-year-menu{left:auto;right:0;max-width:280px}.ft-years{align-items:flex-start}.ft-year-chips{width:100%}}';
        doc.head.appendChild(s);
    }
    function option(v, text) { return '<option value="' + esc(v) + '">' + esc(text || v) + '</option>'; }
    function start() {
        var app = root.document.querySelector('.rn-app[data-report-view="trend-finished"]');
        if (app) mount(app);
    }
    function mount(app) {
        var doc = app.ownerDocument; styles(doc); app.classList.add('ft-report');
        var initial = preset('30'), model = null, applied = null, tablePage = 0, chartType = 'line', moving = false, busy = false, selectedYears = [], hiddenYears = {};
        var cache = new Map(); // Page-local, at most 3 responses / 5 minutes. Not a shared server cache.
        var today = iso(new Date()), summaryLoader, detailLoader, popup = null, detail = null, restoreFocus = null;
        var query = new URLSearchParams(root.location.search);
        if (query.get('fromDate')) initial.from = query.get('fromDate');
        if (query.get('toDate')) initial.to = query.get('toDate');
        app.innerHTML = '<header class="ft-head"><h1>Xu hướng sản lượng khai thác</h1><p>Phân tích các chuyến bay đã hoàn thành</p></header>' +
            '<div class="ft-card" id="ftFilterCard"><div class="ft-filters">' +
            '<div class="ft-field"><label for="ftFrom">Từ ngày</label><input type="date" id="ftFrom" max="' + plus(today, -1) + '" value="' + esc(initial.from) + '"></div>' +
            '<div class="ft-field"><label for="ftTo">Đến ngày</label><input type="date" id="ftTo" max="' + plus(today, -1) + '" value="' + esc(initial.to) + '"></div>' +
            '<div class="ft-field"><label for="ftPeriod">Nhóm theo</label><select id="ftPeriod">' + option('DAY', 'Ngày') + option('WEEK', 'Tuần (7 ngày)') + option('MONTH', 'Tháng') + '</select></div>' +
            '<div class="ft-field"><label for="ftCompare">So sánh</label><select id="ftCompare">' + option('YEAR', 'Cùng kỳ năm trước') + option('YEARS', 'Cùng kỳ nhiều năm') + option('PREVIOUS', 'Kỳ liền trước') + '</select></div></div>' +
            '<div class="ft-years" id="ftYears" hidden><b>Năm đối chiếu</b><div class="ft-year-chips" id="ftYearChips"></div><details class="ft-year-picker" id="ftYearPicker"><summary>+ Chọn năm</summary><div class="ft-year-menu"><div class="ft-year-options" id="ftYearOptions"></div><div class="ft-year-add"><input type="number" min="1900" id="ftExtraYear" aria-label="Năm đối chiếu khác"><button type="button" id="ftAddYear">Thêm</button></div></div></details><span class="ft-year-count" id="ftYearCount"></span><span class="ft-year-note" id="ftYearNote"></span></div>' +
            '<div class="ft-presets"><button type="button" data-preset="7">7 ngày</button><button type="button" data-preset="30">30 ngày</button><button type="button" data-preset="month">Tháng hiện tại</button><button type="button" data-preset="year">Năm hiện tại</button></div>' +
            '<div class="ft-filters" style="margin-top:12px"><div class="ft-field"><label for="ftAirport">Sân bay</label><select id="ftAirport">' + option('ALL', 'Tất cả sân bay') + '</select></div>' +
            '<div class="ft-field"><label for="ftOper">Hãng bay</label><select id="ftOper">' + option('ALL', 'Tất cả hãng bay') + '</select></div>' +
            '<div class="ft-field"><label for="ftPerm">Loại phép</label><select id="ftPerm">' + option('LD') + option('O/F') + option('ALL', 'Tất cả') + '</select></div>' +
            '<button type="button" class="ft-primary" id="ftApply">Áp dụng</button><button type="button" class="ft-refresh" id="ftRefresh">Tải mới</button></div><div class="ft-note" id="ftFilterNote" role="status"></div></div>' +
            '<div id="ftOutput" aria-live="polite"></div>';
        function el(s) { return app.querySelector(s); }
        ['airport', 'oper'].forEach(function (k) {
            var value = (query.get(k) || 'ALL').toUpperCase(), select = el(k === 'airport' ? '#ftAirport' : '#ftOper');
            if (value !== 'ALL') { select.innerHTML += option(value); select.value = value; }
        });
        var urlPerm = query.get('permType'); if (['LD', 'O/F', 'ALL'].indexOf(urlPerm) >= 0) el('#ftPerm').value = urlPerm;
        if (['YEAR', 'YEARS', 'PREVIOUS'].indexOf(query.get('compare')) >= 0) el('#ftCompare').value = query.get('compare');
        if (query.get('years')) { try { selectedYears = years(query.get('years'), initial.from); } catch (ignore) {} }
        if (!selectedYears.length) selectedYears = [(Number(initial.from.slice(0, 4)) || new Date().getUTCFullYear()) - 1];
        function dirty() { el('#ftFilterNote').textContent = 'Bộ lọc đã thay đổi. Bấm Áp dụng để tải lại số liệu.'; }
        function renderYears() {
            var y = Number(el('#ftFrom').value.slice(0, 4)) || new Date().getUTCFullYear();
            selectedYears.sort(function (a, b) { return b - a; });
            el('#ftYears').hidden = el('#ftCompare').value !== 'YEARS';
            el('#ftYearChips').innerHTML = selectedYears.map(function (v) { return '<button type="button" class="ft-chip" data-remove-year="' + v + '" aria-label="Bỏ năm ' + v + '">✓ ' + v + ' ×</button>'; }).join('');
            el('#ftYearCount').textContent = 'Đã chọn ' + selectedYears.length + '/5 năm';
            el('#ftYearNote').textContent = 'KPI chênh lệch: so với ' + (selectedYears[0] || '—') + '. Khoảng chọn tối đa 366 ngày; chọn khoảng ngắn để giảm tải.';
            var options = selectedYears.slice(); for (var i = 1; i <= Math.min(15, y - 1900); i++) if (options.indexOf(y - i) < 0) options.push(y - i);
            el('#ftYearOptions').innerHTML = options.sort(function (a, b) { return b - a; }).map(function (v) { return '<label><input type="checkbox" data-year="' + v + '"' + (selectedYears.indexOf(v) >= 0 ? ' checked' : '') + '> ' + v + '</label>'; }).join('');
            el('#ftExtraYear').max = y - 1; el('#ftExtraYear').value = '';
            Array.prototype.forEach.call(el('#ftYearOptions').querySelectorAll('[data-year]'), function (input) { input.onchange = function () { editYear(Number(this.getAttribute('data-year')), this.checked); }; });
            Array.prototype.forEach.call(el('#ftYearChips').querySelectorAll('[data-remove-year]'), function (button) { button.onclick = function () { editYear(Number(this.getAttribute('data-remove-year')), false); }; });
        }
        function editYear(y, add) {
            if (busy) return;
            var next = selectedYears.filter(function (v) { return v !== y; }); if (add) next.push(y);
            try { if (add) years(next, el('#ftFrom').value); }
            catch (e) { el('#ftFilterNote').textContent = e.message; renderYears(); return; }
            selectedYears = next; renderYears(); dirty();
        }
        el('#ftAddYear').onclick = function () { editYear(Number(el('#ftExtraYear').value), true); };
        renderYears();
        function filters() { return validate({ from: el('#ftFrom').value, to: el('#ftTo').value, period: el('#ftPeriod').value,
            compare: el('#ftCompare').value, years: selectedYears.slice(), airport: el('#ftAirport').value, oper: el('#ftOper').value, permType: el('#ftPerm').value }, today); }
        function setBusy(value) {
            busy = value;
            Array.prototype.forEach.call(el('#ftFilterCard').querySelectorAll('input,select,button'), function (node) { node.disabled = value; });
        }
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
            setBusy(!!state.loading);
            if (state.loading) { el('#ftOutput').innerHTML = '<div class="ft-card ft-empty" role="status">Đang tải số liệu tổng hợp…</div>'; return; }
            if (state.error) {
                el('#ftOutput').innerHTML = '<div class="ft-card ft-empty" role="alert">' + esc(state.error) + '<br><button type="button" id="ftRetry">Thử lại</button></div>';
                el('#ftRetry').onclick = load; return;
            }
            model = state.value; today = model.meta.UTC_TODAY; tablePage = 0; hiddenYears = {};
            render();
        });
        function load(force) {
            if (busy) return;
            var q;
            try { q = filters(); } catch (e) { el('#ftFilterNote').textContent = e.message; return; }
            closePopup(); applied = q; el('#ftYearPicker').open = false;
            el('#ftFilterNote').textContent = 'Đang truy vấn: ' + vn(q.from) + ' – ' + vn(q.to) + ' · ' + q.permType;
            var options;
            try { options = requestOptions(q); } catch (e) { el('#ftOutput').innerHTML = '<div class="ft-card ft-empty" role="alert">' + esc(e.message) + '</div>'; return; }
            var key = today + '|' + options.url + '|' + options.data, cached = cache.get(key), now = Date.now();
            if (force === true) { cache.delete(key); cached = null; }
            if (cached && now - cached.at >= 0 && now - cached.at < 300000) {
                var parsedCached = parse(cached.response, q);
                syncOptions(el('#ftAirport'), parsedCached.airports, 'Tất cả sân bay'); syncOptions(el('#ftOper'), parsedCached.operatorOptions, 'Tất cả hãng bay');
                model = build(parsedCached); model.fromCache = true; model.fetchedAt = cached.at;
                tablePage = 0; hiddenYears = {}; render(); return;
            }
            summaryLoader.run(options, function (response) {
                var parsed = parse(response, q);
                syncOptions(el('#ftAirport'), parsed.airports, 'Tất cả sân bay'); syncOptions(el('#ftOper'), parsed.operatorOptions, 'Tất cả hãng bay');
                var result = build(parsed); result.fetchedAt = Date.now();
                cache.delete(key); cache.set(key, { at: result.fetchedAt, response: response });
                while (cache.size > 3) cache.delete(cache.keys().next().value);
                return result;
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
            var comparable = m.coverage.CURRENT.present > 0 && m.coverage.COMPARE.present > 0;
            el('#ftFilterNote').textContent = 'Đang hiển thị: ' + summaryText() + (m.query.compare === 'YEARS' ? ' · Năm: ' + m.query.years.join(', ') : '') +
                ' · ' + (m.fromCache ? 'Dùng bộ nhớ tạm 5 phút' : 'Đã tải') + ' lúc ' + new Date(m.fetchedAt).toLocaleTimeString('vi-VN') + '. Bấm Tải mới để truy vấn lại.';
            var html = '<div class="ft-kpis">' + kpi('TỔNG KỲ HIỆN TẠI ' + m.periods[0].year, m.coverage.CURRENT.present ? num(m.totals.CURRENT) : 'Chưa có bản ghi', 'Chuyến bay đã lưu hoàn thành', BLUE) +
                kpi(m.query.compare === 'PREVIOUS' ? 'KỲ LIỀN TRƯỚC' : 'CÙNG KỲ ' + m.baseline.year, m.coverage.COMPARE.present ? num(m.totals.COMPARE) : 'Chưa có bản ghi', subtitle, GRAY) +
                kpi('CHÊNH LỆCH VỚI ' + (m.query.compare === 'PREVIOUS' ? 'KỲ LIỀN TRƯỚC' : m.baseline.year), comparable ? signed(delta) : '—', comparable ? percentText(m.totals.CURRENT, m.totals.COMPARE) : 'Không đủ bản ghi để so sánh', delta < 0 ? RED : GREEN) +
                kpi('BÌNH QUÂN MỖI NGÀY', m.average === null ? '—' : num(m.average, 1), 'Theo ' + m.coverage.CURRENT.present + ' ngày có bản ghi / ' + m.coverage.CURRENT.days + ' ngày chọn', BLUE) + '</div>';
            var missing = m.periods.filter(function (p) { return p.coverage.present < p.coverage.days; });
            if (missing.length) html += '<p class="ft-note ft-warning">Ngày chưa có bản ghi: ' + esc(missing.map(function (p) { return p.label + ': ' + (p.coverage.days - p.coverage.present); }).join('; ')) + '. Biểu đồ để khoảng trống; chưa thể khẳng định không có chuyến hoặc đã đồng bộ đủ. Tổng/chênh lệch chỉ phản ánh dữ liệu đang có.</p>';
            html += '<article class="ft-card"><div class="ft-title"><h2>' + (m.query.compare === 'YEARS' ? 'So sánh sản lượng cùng kỳ nhiều năm' : 'Sản lượng theo ' + ({ DAY: 'ngày', WEEK: 'tuần', MONTH: 'tháng' })[m.query.period]) + '</h2><div class="ft-chart-controls"><label><input type="checkbox" id="ftMoving"' + (moving && m.query.period === 'DAY' ? ' checked' : '') + (m.query.period !== 'DAY' ? ' disabled' : '') + '> Trung bình 7 ngày</label><select id="ftChartType" aria-label="Kiểu biểu đồ">' + option('line', 'Biểu đồ đường') + option('bar', 'Biểu đồ cột') + option('area', 'Biểu đồ miền') + '</select></div></div>' +
                '<div class="ft-legend">' + m.periods.map(function (p) { return '<button type="button" class="ft-legend-button" aria-pressed="' + (!hiddenYears[p.id]) + '" data-toggle-year="' + p.id + '"><i class="ft-dot" style="background:' + p.color + '"></i>' + esc(p.label) + '</button>'; }).join('') + '<span>Bấm năm để ẩn/hiện</span></div><div class="ft-extrema">' + extrema(m.maxima, 'Cao nhất') + extrema(m.minima, 'Thấp nhất') + '</div><div class="ft-chart-area"><div class="ft-chart-scroll" id="ftChart"></div><div class="ft-hover" id="ftHover" role="tooltip" hidden></div></div><div class="ft-detail-status" id="ftPointInfo" role="status">Di chuột hoặc Tab vào từng mốc; bấm để xem danh sách chuyến bay.</div>' +
                '<p class="ft-note">' + (m.query.period === 'WEEK' ? 'Mỗi tuần là 7 ngày liên tiếp kể từ đầu mỗi kỳ. ' : '') + (m.query.compare !== 'PREVIOUS' ? 'Cùng kỳ căn theo ngày/tháng, giữ riêng 29/02. ' : 'Kỳ liền trước có cùng số ngày, căn theo thứ tự ngày. ') + 'Khoảng trống không nối thành số 0. Cao/thấp điểm tính trên kỳ hiện tại; mốc chưa đủ ngày có dấu *.</p></article>';
            html += '<article class="ft-card"><div class="ft-title"><h2>Tổng hợp theo ' + (m.query.compare === 'PREVIOUS' ? 'kỳ' : 'năm') + '</h2><button type="button" id="ftYearExport" class="ft-excel">Export Excel</button></div><p class="ft-note">Chênh lệch = kỳ hiện tại trừ kỳ/năm đối chiếu. KPI lấy mốc ' + esc(m.baseline.label) + '.</p><div class="ft-table-wrap"><table class="ft-table"><thead><tr><th>Năm / Kỳ</th><th>Khoảng thống kê</th><th>Tổng chuyến</th><th>Bình quân/ngày</th><th>Hiện tại − đối chiếu</th><th>Tăng/giảm của kỳ hiện tại</th><th>Ngày có bản ghi</th></tr></thead><tbody>' + m.periods.map(function (p, i) {
                var enough = i && m.coverage.CURRENT.present && p.coverage.present, d = m.totals.CURRENT - p.total;
                return '<tr' + (!i ? ' class="ft-year-row-current"' : '') + '><td><i class="ft-dot" style="background:' + p.color + '"></i>' + esc(p.label) + (p.id === 'COMPARE' ? ' · Mốc KPI' : '') + '</td><td>' + vn(p.from) + ' – ' + vn(p.to) + '</td><td>' + (p.coverage.present ? num(p.total) : 'Chưa có bản ghi') + '</td><td>' + (p.average === null ? '—' : num(p.average, 1)) + '</td><td class="' + (d < 0 ? 'ft-negative' : 'ft-positive') + '">' + (enough ? signed(d) : '—') + '</td><td>' + (enough ? percentText(m.totals.CURRENT, p.total) : i ? 'Không đủ cơ sở so sánh' : '—') + '</td><td>' + p.coverage.present + '/' + p.coverage.days + '</td></tr>';
            }).join('') + '</tbody></table></div><p class="ft-note">Bình quân chia cho số ngày có bản ghi, không tự coi ngày thiếu dữ liệu là 0.</p></article>';
            var top = m.operators.slice(0, 5), maxDelta = Math.max.apply(null, top.map(function (o) { return Math.abs(o.delta); }).concat([1]));
            html += '<div class="ft-split"><article class="ft-card"><h2>Hãng bay tăng / giảm mạnh nhất</h2><p class="ft-note">Xếp theo chênh lệch tuyệt đối so với ' + esc(m.baseline.label) + '</p>' +
                (top.length && comparable ? top.map(function (o) { return '<div class="ft-op-row"><b>' + esc(o.code) + '</b><div class="ft-op-track" style="position:relative;background:linear-gradient(to right,#f1f6fa 49.5%,#b7cad9 49.5%,#b7cad9 50.5%,#f1f6fa 50.5%)"><div class="ft-op-bar" style="position:absolute;min-width:0;' + (o.delta < 0 ? 'right' : 'left') + ':50%;width:' + (Math.abs(o.delta) / maxDelta * 50) + '%;background:' + (o.delta < 0 ? RED : GREEN) + '"></div></div><strong class="' + (o.delta < 0 ? 'ft-negative' : 'ft-positive') + '" title="Hiện tại ' + o.current + '; so sánh ' + o.previous + '">' + signed(o.delta) + '</strong></div>'; }).join('') : '<div class="ft-empty">Không đủ bản ghi để so sánh</div>') +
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
            el('#ftYearExport').onclick = exportYears;
            Array.prototype.forEach.call(el('#ftOutput').querySelectorAll('[data-toggle-year]'), function (button) { button.onclick = function () {
                var id = this.getAttribute('data-toggle-year'); hiddenYears[id] = !hiddenYears[id]; this.setAttribute('aria-pressed', String(!hiddenYears[id])); renderChart();
            }; });
            renderChart(); renderTable();
        }
        function renderChart() {
            var visible = model.periods.filter(function (p) { return !hiddenYears[p.id]; });
            el('#ftChart').innerHTML = visible.length ? plot(model, chartType, moving, hiddenYears) : '<p class="ft-empty">Bấm chú giải để hiện ít nhất một năm.</p>';
            el('#ftHover').hidden = true;
            Array.prototype.forEach.call(el('#ftChart').querySelectorAll('[data-point]'), function (node) {
                var i = Number(node.getAttribute('data-point')), b = model.rows[i];
                function info(event) {
                    el('#ftPointInfo').textContent = b.label + ' · ' + visible.map(function (p) { return p.label + ': ' + value(b[p.id].total) + ' (' + bounds(b[p.id]) + ')'; }).join(' · ');
                    var tooltip = el('#ftHover'), area = el('#ftChart').parentNode.getBoundingClientRect(), mark = node.getBoundingClientRect();
                    tooltip.innerHTML = '<b>' + esc(b.label) + '</b><br>' + visible.map(function (p) { return '<i class="ft-dot" style="background:' + p.color + '"></i>' + esc(p.label) + ': ' + esc(cell(b[p.id])) + '<br>'; }).join('');
                    var x = event && typeof event.clientX === 'number' ? event.clientX : mark.left + mark.width / 2;
                    var y = event && typeof event.clientY === 'number' ? event.clientY : mark.top;
                    tooltip.style.left = Math.max(0, Math.min(area.width - 270, x - area.left + 12)) + 'px';
                    tooltip.style.top = Math.max(0, y - area.top - 35) + 'px'; tooltip.hidden = false;
                }
                node.onmouseenter = node.onfocus = info;
                node.onmouseleave = node.onblur = function () { el('#ftHover').hidden = true; };
                node.onclick = function () { var p = visible.find(function (s) { return b[s.id].from; }); if (p) openDetail(i, p.id, node); };
                node.onkeydown = function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); node.onclick(); } };
            });
        }
        function cell(b) { return b.total === null ? 'Chưa có bản ghi' : num(b.total) + (b.present < b.days ? ' *' : ''); }
        function renderTable() {
            var start = tablePage * 31, rows = model.rows.slice(start, start + 31);
            el('#ftTable').innerHTML = '<div class="ft-table-wrap"><table class="ft-table"><thead><tr><th>Mốc thời gian</th>' + model.periods.map(function (p) { return '<th><i class="ft-dot" style="background:' + p.color + '"></i>' + esc(p.label) + '</th>'; }).join('') + '<th>± Chuyến với ' + esc(model.baseline.label) + '</th><th>± %</th><th>Chi tiết</th></tr></thead><tbody>' + rows.map(function (b, i) {
                var missing = b.difference === null;
                return '<tr><td>' + esc(b.label) + '</td>' + model.periods.map(function (p) { return '<td>' + cell(b[p.id]) + '<div class="ft-note">' + esc(bounds(b[p.id])) + '</div></td>'; }).join('') + '<td class="' + (b.difference < 0 ? 'ft-negative' : 'ft-positive') + '">' + (missing ? '—' : signed(b.difference)) + '</td><td>' + (missing ? 'Không đủ bản ghi' : percentText(b.CURRENT.total, b.COMPARE.total)) + '</td><td>' +
                    model.periods.map(function (p) { return '<button type="button" data-detail="' + (start + i) + '" data-side="' + p.id + '"' + (!b[p.id].from ? ' disabled' : '') + '>' + esc(p.label) + '</button>'; }).join('') + '</td></tr>';
            }).join('') + '</tbody></table></div><div class="ft-pager"><span>' + (start + 1) + '–' + Math.min(start + 31, model.rows.length) + ' / ' + model.rows.length + ' mốc</span><button type="button" id="ftPrev"' + (!tablePage ? ' disabled' : '') + '>Trước</button><button type="button" id="ftNext"' + (start + 31 >= model.rows.length ? ' disabled' : '') + '>Sau</button></div>';
            el('#ftPrev').onclick = function () { tablePage--; renderTable(); };
            el('#ftNext').onclick = function () { tablePage++; renderTable(); };
            Array.prototype.forEach.call(el('#ftTable').querySelectorAll('[data-detail]'), function (b) { b.onclick = function () { openDetail(Number(this.getAttribute('data-detail')), this.getAttribute('data-side'), this); }; });
        }
        function exportTable() {
            if (!model || !root.ReportControls || !root.ReportControls.exportExcel) return;
            if (model.query.compare === 'YEARS') {
                var multiColumns = [{ key: 'label', label: 'Mốc thời gian' }];
                model.periods.forEach(function (p) { multiColumns.push({ key: p.id, label: p.label }, { key: p.id + '_dates', label: 'Ngày ' + p.label }); });
                root.ReportControls.exportExcel({ fileName: 'XuHuongNhieuNam_' + model.query.from + '_' + model.query.to,
                    watermark: 'Xu hướng sản lượng khai thác · ' + summaryText() + ' · Năm ' + model.query.years.join(', '),
                    columns: multiColumns, rows: model.rows.map(function (b) { var r = { label: b.label }; model.periods.forEach(function (p) { r[p.id] = cell(b[p.id]); r[p.id + '_dates'] = bounds(b[p.id]); }); return r; }) });
                return;
            }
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
        function exportYears() {
            if (!model || !root.ReportControls || !root.ReportControls.exportExcel) return;
            root.ReportControls.exportExcel({ fileName: 'TongHopTheoNam_' + model.query.from + '_' + model.query.to,
                watermark: 'Tổng hợp theo năm · ' + summaryText() + ' · Chênh lệch = hiện tại trừ năm đối chiếu',
                columns: [{ key: 'year', label: 'Năm / Kỳ' }, { key: 'dates', label: 'Khoảng thống kê' }, { key: 'total', label: 'Tổng chuyến' },
                    { key: 'average', label: 'Bình quân/ngày có bản ghi' }, { key: 'delta', label: 'Hiện tại - đối chiếu' }, { key: 'percent', label: 'Tăng/giảm của kỳ hiện tại' }, { key: 'coverage', label: 'Ngày có bản ghi' }],
                rows: model.periods.map(function (p, i) {
                    var enough = i && model.coverage.CURRENT.present && p.coverage.present;
                    return { year: p.label, dates: vn(p.from) + ' – ' + vn(p.to), total: p.coverage.present ? num(p.total) : 'Chưa có bản ghi', average: p.average === null ? '—' : num(p.average, 1),
                        delta: enough ? signed(model.totals.CURRENT - p.total) : '—', percent: enough ? percentText(model.totals.CURRENT, p.total) : i ? 'Không đủ cơ sở so sánh' : '—', coverage: p.coverage.present + '/' + p.coverage.days };
                }) });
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
            var b = model.rows[index][side], selected = model.periods.find(function (p) { return p.id === side; });
            detail = { side: selected.side, from: b.from, to: b.to, page: 0 };
            popup = doc.createElement('div'); popup.className = 'ft-modal ft-report';
            popup.innerHTML = '<section class="ft-dialog" role="dialog" aria-modal="true" aria-labelledby="ftDetailTitle"><div class="ft-title"><h2 id="ftDetailTitle">Danh sách chuyến bay · ' + esc(selected.label) + ' · ' + esc(bounds(b)) + '</h2><button type="button" id="ftClose" aria-label="Đóng">×</button></div><div id="ftDetailBody" aria-live="polite"></div></section>';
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
        el('#ftApply').onclick = function () { load(false); };
        el('#ftRefresh').onclick = function () { load(true); };
        Array.prototype.forEach.call(app.querySelectorAll('input,select'), function (input) { input.addEventListener('change', function () { el('#ftFilterNote').textContent = 'Bộ lọc đã thay đổi. Bấm Áp dụng để tải lại số liệu.'; }); });
        Array.prototype.forEach.call(app.querySelectorAll('[data-preset]'), function (button) { button.onclick = function () {
            if (busy) return;
            var kind = this.getAttribute('data-preset'), range = preset(kind); el('#ftFrom').value = range.from; el('#ftTo').value = range.to;
            el('#ftPeriod').value = kind === 'year' ? 'MONTH' : 'DAY'; load();
        }; });
        el('#ftCompare').addEventListener('change', function () { if (!selectedYears.length) selectedYears = [Number(el('#ftFrom').value.slice(0, 4)) - 1]; renderYears(); });
        el('#ftFrom').addEventListener('change', renderYears);
        el('#ftFilterCard').addEventListener('keydown', function (e) {
            if (e.key !== 'Enter' || e.target.tagName !== 'INPUT' || e.target.type === 'checkbox') return;
            e.preventDefault();
            if (e.target.id === 'ftExtraYear') editYear(Number(e.target.value), true);
            else load(false);
        });
        load();
        return { reload: function () { load(true); }, destroy: function () { summaryLoader.cancel(); closePopup(); } };
    }
    return { start: start, mount: mount, parse: parse, build: build, plot: plot, payload: payload,
        comparison: comparison, periodList: periodList, years: years, preset: preset, validate: validate, percent: percent, loader: loader, requestOptions: requestOptions };
}));
