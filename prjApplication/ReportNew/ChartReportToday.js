(function (root) {
    'use strict';
    function escapeHtml(value) {
        return String(value == null ? '' : value).replace(/[&<>"']/g, function (ch) {
            return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch];
        });
    }
    function count(value) {
        if ((typeof value !== 'number' && typeof value !== 'string') || String(value).trim() === '') throw new Error('Thiếu số liệu thống kê.');
        var n = Number(value);
        if (!isFinite(n) || n < 0 || Math.floor(n) !== n) throw new Error('Số liệu thống kê không hợp lệ.');
        return n;
    }
    function parseSummary(data) {
        if (!data || (String(data.Code) !== '00' && String(data.Code) !== '0') ||
            !Array.isArray(data.ListValue) || data.ListValue.length !== 1 || !data.ListValue[0])
            throw new Error('Không tải được thống kê ngày hiện tại.');
        var row = data.ListValue[0];
        if (!/^\d{4}-\d{2}-\d{2}$/.test(row.REPORT_DAY || '')) throw new Error('Thiếu ngày thống kê.');
        if (row.PERMTYPE !== 'LD' && row.PERMTYPE !== 'O/F') throw new Error('Thiếu loại phép thống kê LD/O/F.');
        var result = { day: row.REPORT_DAY, permType: row.PERMTYPE, total: count(row.TOTAL_FLIGHTS),
            completed: count(row.COMPLETED_FLIGHTS), incomplete: count(row.INCOMPLETE_FLIGHTS), cancelled: count(row.CANCELLED_FLIGHTS) };
        if (result.completed + result.incomplete + result.cancelled !== result.total)
            throw new Error('Tổng Hoàn thành, Chưa hoàn thành và Hủy không khớp Tổng chuyến bay.');
        return result;
    }
    function parseAirports(data) {
        if (!data || (String(data.Code) !== '00' && String(data.Code) !== '0') || !Array.isArray(data.ListValue))
            throw new Error('Không tải được lượt cất/hạ cánh thực tế.');
        var seen = {};
        return data.ListValue.map(function (row) {
            if (!row || !/^VV[A-Z0-9]{2}$/.test(row.CODE || '') || seen[row.CODE])
                throw new Error('Dữ liệu sân bay không hợp lệ.');
            seen[row.CODE] = true;
            var item = { code: row.CODE, departures: count(row.DEPARTURES), arrivals: count(row.ARRIVALS), total: count(row.TOTAL) };
            if (item.departures + item.arrivals !== item.total || item.total === 0)
                throw new Error('Tổng lượt cất/hạ cánh không hợp lệ.');
            return item;
        });
    }
    function statusDonut(summary, error) {
        var items = summary ? [
            { key: 'completed', label: 'Đã hoàn thành', value: summary.completed, color: '#20b486' },
            { key: 'incomplete', label: 'Chưa hoàn thành', value: summary.incomplete, color: '#f5a623' },
            { key: 'cancelled', label: 'Hủy', value: summary.cancelled, color: '#ef5b5b' }
        ] : [];
        var total = summary ? summary.total : 0;
        var circumference = 2 * Math.PI * 90, offset = 0;
        var segments = items.map(function (item) {
            var percentage = total ? item.value * 100 / total : 0;
            var length = total ? item.value / total * circumference : 0;
            var segment = length ? '<circle data-state="' + item.key + '" data-count="' + item.value +
                '" data-percent="' + percentage.toFixed(1) + '" cx="120" cy="120" r="90" fill="none" stroke="' + item.color +
                '" stroke-width="28" stroke-dasharray="' + length + ' ' + (circumference - length) +
                '" stroke-dashoffset="' + (-offset) + '" transform="rotate(-90 120 120)"><title>' + escapeHtml(item.label) +
                ': ' + item.value.toLocaleString('vi-VN') + ' (' + percentage.toFixed(1) + '%)</title></circle>' : '';
            offset += length;
            return segment;
        }).join('');
        var label = summary ? 'Tổng chuyến: ' + total + '. ' + items.map(function (item) { return item.label + ': ' + item.value; }).join('. ')
            : error ? 'Chưa lấy được dữ liệu thống kê' : 'Đang tải dữ liệu thống kê';
        return '<svg viewBox="0 0 240 240" role="img" aria-label="' + escapeHtml(label) + '">' +
            '<circle cx="120" cy="120" r="90" fill="none" stroke="#edf3f8" stroke-width="28"></circle>' + segments +
            '<text x="120" y="116" text-anchor="middle" fill="#173c5d" font-size="26" font-weight="700">' +
            (summary ? total.toLocaleString('vi-VN') : '--') + '</text>' +
            '<text x="120" y="137" text-anchor="middle" fill="#718397" font-size="9">' +
            (summary ? 'TỔNG CHUYẾN' : error ? 'CHƯA CÓ DỮ LIỆU' : 'ĐANG TẢI DỮ LIỆU') + '</text></svg>';
    }
    function create(app, from, to) {
        var summary = null, error = '', version = 0, pending = null;
        // Keep the internal date values for the unchanged lower reports, but remove
        // both visible date-picker fields from this page (including localized wrappers).
        [from, to].forEach(function (input) {
            var field = input.closest('.rn-field');
            if (field) { field.hidden = true; field.style.display = 'none'; }
            input.type = 'hidden';
        });
        var airportInput = app.querySelector('#rnAirport');
        var airportField = airportInput.closest('.rn-field');
        var permTypeField = app.ownerDocument.createElement('div');
        permTypeField.className = 'rn-field';
        permTypeField.innerHTML = '<label for="rnChartReportPermType">Loại phép</label>' +
            '<select id="rnChartReportPermType" title="Áp dụng cho thống kê và biểu đồ trạng thái"><option value="LD">LD</option><option value="O/F">O/F</option></select>';
        airportField.parentNode.insertBefore(permTypeField, airportField.nextSibling);
        var permTypeInput = permTypeField.querySelector('select');
        permTypeInput.value = 'LD';
        var chartHost = app.ownerDocument.createElement('div');
        chartHost.id = 'rnCurrentStatusChart';
        chartHost.className = 'rn-current-status-chart';
        var kpis = app.querySelector('.rn-kpis');
        kpis.parentNode.insertBefore(chartHost, kpis.nextSibling);
        function render() {
            var dayLabel = summary ? 'Ngày ' + summary.day.slice(8, 10) + '/' + summary.day.slice(5, 7) + '/' + summary.day.slice(0, 4) + ' • ' + summary.permType : '';
            var items = [
                ['Tổng số chuyến bay hôm nay', summary && summary.total, '#2387c8', dayLabel],
                ['Chuyến bay đã hoàn thành', summary && summary.completed, '#20b486', 'Đủ ATD/ATA theo đường bay; không gồm CNL'],
                ['Chuyến bay chưa hoàn thành', summary && summary.incomplete, '#f5a623', 'Các chuyến còn lại, không gồm CNL'],
                ['Chuyến bay hủy', summary && summary.cancelled, '#ef5b5b', 'LETTER_TYPE = CNL']
            ];
            var html = '<div class="rn-kpis" aria-live="polite">' + items.map(function (item) {
                var ready = summary !== null;
                var value = ready ? Number(item[1] || 0).toLocaleString('vi-VN') : '--';
                var note = ready ? item[3] : error ? 'Chưa lấy được dữ liệu' : 'Đang tải dữ liệu';
                return '<div class="rn-kpi" style="--accent:' + item[2] + '"><span>' + escapeHtml(item[0]) +
                    '</span><strong>' + value + '</strong><small>' + escapeHtml(note) + '</small></div>';
            }).join('') + (error ? '<div role="alert" style="grid-column:1/-1;color:#b42318">' + escapeHtml(error) + '</div>' : '') + '</div>';
            var holder = app.querySelector('.rn-kpis');
            if (holder) holder.outerHTML = html;
            chartHost.innerHTML = statusDonut(summary, error);
        }
        function load(airport) {
            var requestVersion = ++version;
            if (pending && pending.abort) pending.abort();
            summary = null; error = '';
            render();
            var $ = root.jQuery;
            var base = root.reportApiBase;
            if (!$ || !$.ajax || !base) {
                error = 'Không tải được thống kê: thiếu cấu hình hoặc thư viện kết nối API.';
                render(); return;
            }
            var permType = permTypeInput.value;
            if (permType !== 'LD' && permType !== 'O/F') {
                error = 'Loại phép chỉ được chọn LD hoặc O/F.';
                render(); return;
            }
            var _urlPath = '';
            _urlPath = 'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ChartReport';
            pending = $.ajax({
                method: 'PUT', url: base.replace(/\/?$/, '/') + _urlPath,
                contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 30000,
                data: JSON.stringify({ P_AIRPORT: String(airport || 'ALL').trim().toUpperCase() || 'ALL', P_PERMTYPE: permType })
            }).done(function (data) {
                if (requestVersion !== version) return;
                try {
                    var parsed = parseSummary(data);
                    if (parsed.permType !== permType) throw new Error('API trả dữ liệu không đúng loại phép đã chọn.');
                    summary = parsed;
                }
                catch (err) { error = err.message; }
                render();
            }).fail(function () {
                if (requestVersion !== version) return;
                error = 'Không tải được thống kê ngày hiện tại. Vui lòng thử lại.';
                render();
            });
        }
        function loadAirports(airport) {
            var $ = root.jQuery, deferred = $.Deferred();
            var base = root.reportApiBase;
            if (!base) {
                deferred.reject(new Error('Thiếu cấu hình kết nối API sân bay.'));
                return deferred.promise();
            }
            var _urlPath = '';
            _urlPath = 'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ChartReportAirports';
            $.ajax({
                method: 'PUT', url: base.replace(/\/?$/, '/') + _urlPath,
                contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 30000,
                data: JSON.stringify({ P_AIRPORT: String(airport || 'ALL').trim().toUpperCase() || 'ALL' })
            }).done(function (data) {
                try { deferred.resolve({ airports: parseAirports(data) }); }
                catch (err) { deferred.reject(err); }
            }).fail(function () { deferred.reject(new Error('Không tải được lượt cất/hạ cánh thực tế. Vui lòng thử lại.')); });
            return deferred.promise();
        }
        render();
        // Dashboard still loads overview data for the charts below; it no longer
        // contributes any secondary cards to the four-card current-day summary.
        return { load: load, loadAirports: loadAirports, setOverview: function () {} };
    }
    root.ChartReportToday = { create: create, parseSummary: parseSummary, parseAirports: parseAirports };
})(window);
