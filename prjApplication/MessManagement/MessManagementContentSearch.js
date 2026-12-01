(function (window, document, $) {
    'use strict';
    var generation = 0, requests = [], busy = false, rendered = false;
    var input, dateInput, typeInput, button;
    var concurrency = 4;

    function normalized(value) {
        var result = String(value == null ? '' : value);
        if (result.normalize) result = result.normalize('NFC');
        return result.toUpperCase();
    }
    function status(message, error) {
        $('#messageContentSearchStatus').text(message).css('color', error ? '#c9302c' : '#666');
        if (button) button.setAttribute('aria-busy', busy ? 'true' : 'false');
    }
    function cancel() {
        generation++; busy = false;
        var pending = requests; requests = [];
        pending.forEach(function (xhr) { xhr.abort(); });
    }
    function clearSelection() {
        window.partNo = ' '; window.messType = ' ';
        $('#txtContent').val('');
    }
    function emptyList(message) {
        var body = $('#tblSource tbody'); body.empty();
        body.append($('<tr>').append($('<td>').attr('colspan', '2').text(message)));
        clearSelection();
    }
    function selectedDate() {
        var match = /^(\d{1,2})[\/-](\d{1,2})[\/-](\d{4})$/.exec(String(dateInput.value || '').trim());
        if (!match) throw new Error('Vui lòng nhập ngày theo định dạng dd/MM/yyyy.');
        var date = new Date(+match[3], +match[2] - 1, +match[1]);
        if (date.getDate() !== +match[1] || date.getMonth() !== +match[2] - 1 || date.getFullYear() !== +match[3])
            throw new Error('Ngày tìm kiếm không hợp lệ.');
        return ('0' + match[1]).slice(-2) + '/' + ('0' + match[2]).slice(-2) + '/' + match[3];
    }
    function currentQuery() {
        var mode = String(typeInput.value);
        if (mode !== '0' && mode !== '1') throw new Error('Loại danh sách điện văn không hợp lệ.');
        var keyword = String(input.value || '').trim();
        if (keyword.length > 200) throw new Error('Nội dung tìm kiếm tối đa 200 ký tự.');
        return { date: selectedDate(), mode: mode, keyword: normalized(keyword) };
    }
    function rowsFrom(data) {
        if (!data || String(data.Code) !== '00') throw new Error(data && data.Message || 'Không thể lấy dữ liệu điện văn.');
        var rows = data.ListValue;
        if (typeof rows === 'string') {
            try { rows = JSON.parse(rows); } catch (error) { throw new Error('Dữ liệu API không hợp lệ.'); }
        }
        if (rows == null) return [];
        if (!Array.isArray(rows)) throw new Error('Danh sách API không hợp lệ.');
        return rows;
    }
    function api(store, data) {
        var base = window.reportApiBase || window.urlApi;
        if (!base) throw new Error('Thiếu cấu hình kết nối API.');
        var xhr = $.ajax({ method: 'PUT',
            url: base.replace(/\/?$/, '/') + 'api/ApiExtension/ExcuteTable?packageName=FLIGHT_DAYFLIGHT&storeName=' + store,
            contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 30000,
            data: JSON.stringify(data), global: false });
        requests.push(xhr);
        return xhr;
    }
    function requestError(xhr, state) {
        if (state === 'timeout') return 'Quá thời gian chờ API tìm kiếm điện văn.';
        if (state === 'parsererror') return 'API trả về dữ liệu không phải JSON hợp lệ.';
        return xhr && xhr.responseJSON && xhr.responseJSON.Message
            || 'Không thể tải điện văn' + (xhr && xhr.status ? ' (HTTP ' + xhr.status + ')' : '') + '.';
    }
    function render(rows, query) {
        var body = $('#tblSource tbody'); body.empty(); clearSelection();
        rows.forEach(function (row) {
            var tr = $('<tr>'), cell = $('<td>').css({ width: '80%', textAlign: 'center' });
            tr.append($('<td>').css({ width: '20%', textAlign: 'center' }).text(row.PART_NO));
            if (query.mode === '0') cell.attr('id', String(row.ID));
            var color = /^(red|#000|#000000|black)$/i.test(String(row.STATUS || '')) ? row.STATUS : '';
            var link = $('<a>').css({ cursor: 'pointer', color: color }).text(row.MESS_TYPE);
            link.on('click', function () {
                try {
                    var now = currentQuery();
                    if (now.date !== query.date || now.mode !== query.mode) throw new Error('Ngày/loại danh sách đã đổi. Vui lòng bấm Select để tải lại.');
                    // The optional element argument also supports versions with row highlighting.
                    if (query.mode === '1') window.ViewContentCL(String(row.ID), row.MESS_TYPE, this);
                    else window.ViewContent(String(row.ID), row.MESS_TYPE, this);
                } catch (error) { status(error.message, true); }
            });
            body.append(tr.append(cell.append(link)));
        });
        if (!rows.length) emptyList('Không có điện văn chứa nội dung tìm kiếm.');
        rendered = true;
        status('Tìm thấy ' + rows.length + ' phần điện văn. Bộ lọc không thay đổi phạm vi Send All.', false);
    }
    function search(query) {
        cancel();
        // Existing view/send callbacks read this form field as DD/MM/YYYY.
        dateInput.value = query.date;
        var token = generation;
        busy = true; emptyList('Đang tìm nội dung điện văn...');
        status('Đang tải danh sách điện văn...', false);
        function fail(message) {
            if (token !== generation) return;
            cancel(); rendered = true;
            emptyList('Không thể hoàn tất tìm kiếm. Vui lòng thử lại.');
            status(message, true);
        }
        try {
            api(query.mode === '1' ? 'View_Message_Cancel' : 'View_Message', { P_DATE: query.date }).done(function (data) {
                if (token !== generation) return;
                var rows;
                try {
                    rows = rowsFrom(data).filter(function (row) {
                        if (!row || !/^[0-9]+$/.test(String(row.ID)) || !String(row.MESS_TYPE || '').trim())
                            throw new Error('Danh sách điện văn thiếu ID hoặc Message Type.');
                        return query.mode === '1' || /^(LANDING FLIGHTS|OVER FLIGHTS|HVN MESSAGE)$/.test(normalized(row.MESS_TYPE).trim());
                    });
                } catch (error) { fail(error.message); return; }
                var next = 0, active = 0, completed = 0, matched = [];
                function pump() {
                    if (token !== generation) return;
                    if (completed === rows.length) {
                        busy = false; requests = [];
                        render(rows.filter(function (row, index) { return matched[index]; }), query);
                        return;
                    }
                    while (active < concurrency && next < rows.length && token === generation) {
                        load(next++);
                    }
                }
                function load(index) {
                    var row = rows[index]; active++;
                    try {
                        api(query.mode === '1' ? 'View_MessageDetail_Cancel' : 'View_MessageDetail',
                            { P_DATE: query.date, P_PARTNO: String(row.ID), P_MESSTYPE: row.MESS_TYPE })
                            .done(function (detail) {
                                if (token !== generation) return;
                                try {
                                    var items = rowsFrom(detail);
                                    if (!items[0] || !Object.prototype.hasOwnProperty.call(items[0], 'CONTENT'))
                                        throw new Error('Không đọc được nội dung một phần điện văn. Vui lòng tìm lại.');
                                    matched[index] = normalized(items[0].CONTENT).indexOf(query.keyword) >= 0;
                                    completed++;
                                    status('Đang kiểm tra nội dung ' + completed + '/' + rows.length + ' phần điện văn...', false);
                                } catch (error) { fail(error.message); }
                            }).fail(function (xhr, state) { if (state !== 'abort') fail(requestError(xhr, state)); })
                            .always(function () { if (token === generation) { active--; pump(); } });
                    } catch (error) { fail(error.message); }
                }
                pump();
            }).fail(function (xhr, state) { if (state !== 'abort') fail(requestError(xhr, state)); });
        } catch (error) { fail(error.message); }
    }
    function restoreBulkContentFilter() {
        try {
            var key = 'MessManagement.bulkReload:' + window.location.pathname + window.location.search;
            var raw = window.sessionStorage.getItem(key);
            if (!raw) return;
            window.sessionStorage.removeItem(key);
            if (raw.length > 4096) return;
            var saved = JSON.parse(raw), age = Date.now() - saved.createdAt;
            if (age < 0 || age > 300000 || !isFinite(age) || saved.date !== selectedDate()
                || saved.mode !== String(typeInput.value) || typeof saved.keyword !== 'string' || saved.keyword.length > 200) return;
            input.value = saved.keyword;
            if (saved.keyword.trim()) search(currentQuery());
        } catch (error) { /* No persistent setting: a missing/invalid restore marker is ignored. */ }
    }
    function init() {
        input = document.getElementById('txtMessageContentSearch');
        if (!input) return;
        dateInput = document.getElementById(input.getAttribute('data-date-id'));
        typeInput = document.getElementById(input.getAttribute('data-type-id'));
        button = document.getElementById(input.getAttribute('data-button-id'));
        if (!dateInput || !typeInput || !button) { status('Thiếu cấu hình ô ngày/loại/nút Select.', true); return; }
        button.addEventListener('click', function (event) {
            // Completion of Send All must post back to refresh server-rendered statuses.
            if (window.messBulkSendReloading) { cancel(); return; }
            // Leave the existing server Select flow untouched when no content filter is used.
            if (!String(input.value || '').trim()) { cancel(); return; }
            event.preventDefault(); event.stopImmediatePropagation();
            try { search(currentQuery()); } catch (error) { cancel(); status(error.message, true); }
        }, true);
        input.addEventListener('keydown', function (event) {
            if (event.keyCode === 13) { event.preventDefault(); event.stopPropagation(); button.click(); }
        });
        input.addEventListener('input', function () {
            if (busy) {
                cancel(); emptyList('Đã dừng tìm kiếm. Bấm Select hoặc Enter để tìm lại.');
                status('Nội dung tìm kiếm đã đổi. Bấm Select hoặc Enter để tìm lại.', false);
            }
        });
        function scopeChanged() {
            if (busy || rendered) { cancel(); emptyList('Ngày/loại danh sách đã đổi. Vui lòng bấm Select.'); status('', false); }
        }
        dateInput.addEventListener('change', scopeChanged);
        typeInput.addEventListener('change', scopeChanged);
        window.addEventListener('beforeunload', cancel);
        restoreBulkContentFilter();
    }
    $(document).ready(init);
})(window, document, jQuery);
