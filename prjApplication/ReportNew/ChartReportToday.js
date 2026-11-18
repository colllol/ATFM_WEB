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
        var result = { day: row.REPORT_DAY, total: count(row.TOTAL_FLIGHTS),
            inProgress: count(row.IN_PROGRESS_FLIGHTS), upcoming: count(row.UPCOMING_FLIGHTS), cancelled: count(row.CANCELLED_FLIGHTS) };
        if (result.inProgress + result.upcoming + result.cancelled > result.total)
            throw new Error('Số liệu phân loại vượt tổng chuyến bay.');
        return result;
    }
    function create(app, from, to) {
        var summary = null, overview = null, error = '', version = 0, pending = null;
        // Keep the internal date values for the unchanged lower reports, but remove
        // both visible date-picker fields from this page (including localized wrappers).
        [from, to].forEach(function (input) {
            var field = input.closest('.rn-field');
            if (field) { field.hidden = true; field.style.display = 'none'; }
            input.type = 'hidden';
        });
        function render() {
            var dayLabel = summary ? 'Ngày ' + summary.day.slice(8, 10) + '/' + summary.day.slice(5, 7) + '/' + summary.day.slice(0, 4) : '';
            var items = [
                ['Tổng số chuyến bay hôm nay', summary && summary.total, '#2387c8', dayLabel],
                ['Chuyến bay đang diễn ra', summary && summary.inProgress, '#20b486', 'Có ATD, chưa có ATA; không gồm CNL'],
                ['Chuyến bay chưa diễn ra', summary && summary.upcoming, '#f5a623', 'Chưa có ATD và ATA; không gồm CNL'],
                ['Chuyến bay hủy', summary && summary.cancelled, '#ef5b5b', 'LETTER_TYPE = CNL']
            ];
            // The two secondary cards continue using the existing overview source.
            items.push(['Tổng chuyến trùng nhau', overview ? overview.duplicateMovements : null, '#d36a3a', 'Trùng chặng cất/hạ']);
            items.push(['Sân bay khai thác', overview ? overview.airportCount : null, '#8a6ee8', '']);
            var html = '<div class="rn-kpis" aria-live="polite">' + items.map(function (item, index) {
                var ready = index < 4 ? summary !== null : overview !== null;
                var value = ready ? Number(item[1] || 0).toLocaleString('vi-VN') : '--';
                var note = ready ? item[3] : index < 4 && error ? 'Chưa lấy được dữ liệu' : 'Đang tải dữ liệu';
                return '<div class="rn-kpi" style="--accent:' + item[2] + '"><span>' + escapeHtml(item[0]) +
                    '</span><strong>' + value + '</strong><small>' + escapeHtml(note) + '</small></div>';
            }).join('') + (error ? '<div role="alert" style="grid-column:1/-1;color:#b42318">' + escapeHtml(error) + '</div>' : '') + '</div>';
            var holder = app.querySelector('.rn-kpis');
            if (holder) holder.outerHTML = html;
        }
        function load(airport) {
            var requestVersion = ++version;
            if (pending && pending.abort) pending.abort();
            summary = null; overview = null; error = '';
            render();
            var $ = root.jQuery;
            var base = root.reportApiBase;
            if (!$ || !$.ajax || !base) {
                error = 'Không tải được thống kê: thiếu cấu hình hoặc thư viện kết nối API.';
                render(); return;
            }
            var _urlPath = '';
            _urlPath = 'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ChartReport';
            pending = $.ajax({
                method: 'PUT', url: base.replace(/\/?$/, '/') + _urlPath,
                contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 30000,
                data: JSON.stringify({ P_AIRPORT: String(airport || 'ALL').trim().toUpperCase() || 'ALL' })
            }).done(function (data) {
                if (requestVersion !== version) return;
                try { summary = parseSummary(data); }
                catch (err) { error = err.message; }
                render();
            }).fail(function () {
                if (requestVersion !== version) return;
                error = 'Không tải được thống kê ngày hiện tại. Vui lòng thử lại.';
                render();
            });
        }
        render();
        return { load: load, setOverview: function (value) { overview = value; render(); } };
    }
    root.ChartReportToday = { create: create, parseSummary: parseSummary };
})(window);
