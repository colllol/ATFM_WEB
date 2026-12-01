(function (window, document, $) {
    'use strict';
    var searchRequest = null, latestRequest = null, detailRequest = null;
    var searchVersion = 0, detailVersion = 0, timer = null;
    var autoRefreshEnabled = true, searchIsAutomatic = false, latestVersion = 0, monitorError = '';
    var activeSearch = null, selectedKey = '', lastToday = '', followToday = true;
    var intervalMs = 10000, staleMinutes = 3;

    function pad(value) { return ('0' + value).slice(-2); }
    function today(now) { return now.getFullYear() + '-' + pad(now.getMonth() + 1) + '-' + pad(now.getDate()); }
    function displayDate(iso) { return iso.slice(8, 10) + '-' + iso.slice(5, 7) + '-' + iso.slice(0, 4); }
    function parseDate(value) {
        var match = /^(\d{2})-(\d{2})-(\d{4})$/.exec(String(value || '').trim());
        if (!match) return null;
        var date = new Date(+match[3], +match[2] - 1, +match[1]);
        if (date.getFullYear() !== +match[3] || date.getMonth() !== +match[2] - 1 || date.getDate() !== +match[1]) return null;
        return match[3] + '-' + match[2] + '-' + match[1];
    }
    function text(selector) { return String($(selector).val() || '').trim().toUpperCase(); }
    function readSearch() {
        var from = parseDate($('#txtFromDateSearch').val()), to = parseDate($('#txtToDateSearch').val());
        if (!from || !to) throw new Error('Vui lòng nhập ngày hợp lệ theo định dạng dd-mm-yyyy.');
        if (from > to) throw new Error('Ngày From không được lớn hơn ngày To.');
        var callsign = text('#txt_popCAllSIGN'), fromAirp = text('#txt_popFROM'), toAirp = text('#txt_popTO');
        if (callsign && !/^[A-Z0-9]{1,30}$/.test(callsign)) throw new Error('CALLSIGN chỉ nhận chữ và số, tối đa 30 ký tự.');
        if ((fromAirp && !/^[A-Z]{4}$/.test(fromAirp)) || (toAirp && !/^[A-Z]{4}$/.test(toAirp)))
            throw new Error('Mã sân bay FROM/TO phải gồm 4 chữ cái.');
        var type = text('#ddlSelectPop');
        if (type === '--') type = '';
        if (type && !/^(FPL|DEP|DLA|CHG|CNL|ARR)$/.test(type)) throw new Error('Loại điện văn không hợp lệ.');
        return { P_FROMDATE: from, P_TODATE: to, P_CALLSIGN: callsign,
            P_FROM_AIRP: fromAirp, P_TO_AIRP: toAirp, P_LETTER_TYPE: type, P_START: 1, P_END: 100 };
    }
    function request(store, data) {
        var base = window.reportApiBase || window.urlApi;
        if (!base) throw new Error('Thiếu cấu hình kết nối API.');
        return $.ajax({ method: 'PUT',
            url: base.replace(/\/?$/, '/') + 'api/ApiExtension/ExcuteTable?packageName=INBOX_NEW_PKG&storeName=' + store,
            contentType: 'application/json; charset=utf-8', dataType: 'json',
            data: JSON.stringify(data), timeout: 30000, global: false });
    }
    function rowsFrom(data) {
        if (!data || String(data.Code) !== '00') throw new Error(data && data.Message || 'Không thể tải dữ liệu.');
        var rows = data.ListValue;
        if (typeof rows === 'string') {
            try { rows = JSON.parse(rows); } catch (error) { throw new Error('Danh sách API trả về không hợp lệ.'); }
        }
        if (rows == null) return [];
        if (!Array.isArray(rows)) throw new Error('Danh sách API trả về không hợp lệ.');
        return rows;
    }
    function failure(xhr, status) {
        if (status === 'timeout') return 'Quá thời gian chờ phản hồi API.';
        if (status === 'parsererror') return 'API trả về dữ liệu không phải JSON hợp lệ.';
        return xhr && xhr.responseJSON && xhr.responseJSON.Message || 'Không thể kết nối API' + (xhr && xhr.status ? ' (HTTP ' + xhr.status + ')' : '') + '.';
    }
    function showStatus(message, error) { $('#inboxLoadStatus').text(message).css('color', error ? '#c9302c' : '#666'); }
    function clearDetail() { $('#txtAddress, #txtTimeReceive, #txtOrigin, #txtContent, #txtDesciption').val(''); }
    function cancelDetail() {
        detailVersion++;
        if (detailRequest) detailRequest.abort();
        detailRequest = null;
    }
    function rowKey(row) { return row.SOURCE_STORE + ':' + String(row.ID); }
    function validId(id) { return /^[0-9]+$/.test(String(id)) && !/^0+$/.test(String(id)); }
    function renderRows(rows) {
        var list = $('#lblNbr'), scroll = list.parent().scrollTop(), found = false;
        list.empty();
        rows.forEach(function (row) {
            if (!row || !validId(row.ID) || !/^(LIVE|ARCHIVE)$/.test(row.SOURCE_STORE)) return;
            var key = rowKey(row), item = $('<div>').addClass('inbox-item').text(row.NBR == null ? '' : String(row.NBR));
            if (key === selectedKey) { item.addClass('select'); found = true; }
            item.on('click', function () {
                $('#lblNbr div').removeClass('select');
                item.addClass('select'); selectedKey = key;
                loadDetail(row.ID, row.SOURCE_STORE);
            });
            list.append(item);
        });
        list.parent().scrollTop(scroll);
        if (selectedKey && !found) { selectedKey = ''; cancelDetail(); clearDetail(); }
        var total = rows.length && rows[0] ? Number(rows[0].TOTAL_RECORDS) : 0;
        showStatus('Đã tải ' + rows.length + '/' + (isFinite(total) && total >= rows.length ? total : rows.length) + ' điện văn (mới nhất trước).', false);
    }
    function loadSearch(automatic) {
        if (automatic && searchRequest) return;
        var version = ++searchVersion;
        if (searchRequest) searchRequest.abort();
        searchRequest = null;
        searchIsAutomatic = !!automatic;
        $('#btnSeacrch').prop('disabled', true);
        try {
            searchRequest = request('SearchInbox', activeSearch)
                .done(function (data) {
                    if (version !== searchVersion) return;
                    try { renderRows(rowsFrom(data)); } catch (error) { showStatus(error.message, true); }
                }).fail(function (xhr, status) {
                    if (version === searchVersion && status !== 'abort') showStatus(failure(xhr, status), true);
                }).always(function () {
                    if (version === searchVersion) { searchRequest = null; searchIsAutomatic = false; $('#btnSeacrch').prop('disabled', false); }
                });
        } catch (error) { $('#btnSeacrch').prop('disabled', false); showStatus(error.message, true); }
    }
    function search() {
        try { activeSearch = readSearch(); } catch (error) { showStatus(error.message, true); return; }
        followToday = false;
        loadSearch(false);
    }

    // Inbox freshness warning: only LatestInbox may update this state.
    function parseInboxCidTimestamp(value, now) {
        var match = /^\S+[ \t]+(\d{2})(\d{2})(\d{2})$/.exec(String(value == null ? '' : value).trim());
        if (!match || !now || isNaN(now.getTime())) return null;
        var day = +match[1], hour = +match[2], minute = +match[3];
        if (day < 1 || day > 31 || hour > 23 || minute > 59) return null;
        var closest = null, distance = Infinity;
        for (var offset = -1; offset <= 1; offset++) {
            var month = new Date(now.getFullYear(), now.getMonth() + offset, 1);
            var candidate = new Date(month.getFullYear(), month.getMonth(), day, hour, minute);
            if (candidate.getMonth() !== month.getMonth() || candidate.getDate() !== day) continue;
            var delta = Math.abs(now.getTime() - candidate.getTime());
            if (delta < distance) { closest = candidate; distance = delta; }
        }
        return closest;
    }
    function getInboxFreshnessState(value, now) {
        now = now || new Date();
        var stamp = parseInboxCidTimestamp(value, now);
        if (!stamp) return null;
        var age = Math.floor((now.getTime() - stamp.getTime()) / 60000);
        if (age < 0) return null;
        return { stale: age >= staleMinutes, ageMinutes: age, timeText: pad(stamp.getHours()) + ':' + pad(stamp.getMinutes()) };
    }
    function updateInboxDataWarning(rows, now) {
        var state = rows && rows.length && rows[0] ? getInboxFreshnessState(rows[0].NBR, now) : null;
        var visible = !!(state && state.stale);
        $('#inboxDataWarning').prop('hidden', !visible).attr('title', visible
            ? 'Điện văn mới nhất lúc ' + state.timeText + ', chậm ' + state.ageMinutes + ' phút so với giờ máy.' : '');
    }
    function renderAutoRefreshStatus() {
        var message = autoRefreshEnabled ? 'Tự động tải lại: ' + (intervalMs / 1000) + ' giây' : 'Tự động tải lại: Đã tắt';
        if (autoRefreshEnabled && monitorError) message += ' | Chưa kiểm tra được dữ liệu mới nhất';
        $('#inboxAutoRefreshStatus').text(message)
            .attr('title', autoRefreshEnabled ? monitorError : 'Bật lại để tự tải danh sách và kiểm tra dữ liệu mới nhất.')
            .css('color', autoRefreshEnabled && monitorError ? '#a66b00' : '#666');
    }
    function refreshLatest() {
        if (latestRequest) return;
        var version = ++latestVersion;
        function unknown(message) {
            if (version !== latestVersion) return;
            updateInboxDataWarning(null);
            monitorError = message; renderAutoRefreshStatus();
        }
        try {
            latestRequest = request('LatestInbox', {}).done(function (data) {
                if (version !== latestVersion) return;
                try {
                    updateInboxDataWarning(rowsFrom(data));
                    monitorError = ''; renderAutoRefreshStatus();
                } catch (error) { unknown(error.message); }
            }).fail(function (xhr, status) { if (status !== 'abort') unknown(failure(xhr, status)); })
                .always(function () { if (version === latestVersion) latestRequest = null; });
        } catch (error) { unknown(error.message); }
    }
    function refresh() {
        if (!autoRefreshEnabled || document.hidden) return;
        var current = today(new Date());
        if (followToday && current !== lastToday
            && parseDate($('#txtFromDateSearch').val()) === lastToday && parseDate($('#txtToDateSearch').val()) === lastToday) {
            $('#txtFromDateSearch, #txtToDateSearch').val(displayDate(current));
            activeSearch.P_FROMDATE = current; activeSearch.P_TODATE = current;
        }
        lastToday = current;
        if (activeSearch) loadSearch(true);
        refreshLatest();
    }
    function setAutoRefresh(enabled) {
        autoRefreshEnabled = !!enabled;
        $('#chkInboxAutoRefresh').prop('checked', autoRefreshEnabled);
        if (timer !== null) window.clearInterval(timer);
        timer = null;
        if (!autoRefreshEnabled) {
            // Stop only automatic requests; keep manual Search and selected detail intact.
            if (searchRequest && searchIsAutomatic) {
                searchVersion++; searchRequest.abort(); searchRequest = null; searchIsAutomatic = false;
                $('#btnSeacrch').prop('disabled', false);
            }
            latestVersion++;
            if (latestRequest) latestRequest.abort();
            latestRequest = null; monitorError = '';
            updateInboxDataWarning(null);
        }
        renderAutoRefreshStatus();
        if (autoRefreshEnabled) {
            refresh();
            timer = window.setInterval(refresh, intervalMs);
        }
    }
    function getAddress(content) {
        var lines = String(content || '').replace(/\r\n?/g, '\n').split('\n'), addresses = [], reading = false;
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim(), first = /^(SS|DD|FF|GG|KK)\s+(.+)$/.exec(line);
            if (!reading) { if (!first) continue; reading = true; line = first[2]; }
            else if (/^\d{6}\s/.test(line) || /^\(/.test(line) || line === 'NNNN') break;
            line.split(/\s+/).forEach(function (address) { if (/^[A-Z]{8}$/.test(address)) addresses.push(address); });
        }
        return addresses.join(' ');
    }
    function formatReceived(value) {
        if (value == null || value === '') return '';
        var match = /^\/Date\((-?\d+)(?:[+-]\d+)?\)\/$/.exec(String(value || ''));
        var date = new Date(match ? +match[1] : value);
        return isNaN(date.getTime()) ? String(value || '') : pad(date.getDate()) + '-' + pad(date.getMonth() + 1) + '-' + date.getFullYear()
            + ' ' + pad(date.getHours()) + ':' + pad(date.getMinutes());
    }
    function loadDetail(id, source) {
        if (!validId(id) || !/^(LIVE|ARCHIVE)$/.test(source)) return;
        cancelDetail(); clearDetail();
        var version = detailVersion;
        try {
            detailRequest = request('GetInboxDetail', { P_ID: String(id), P_SOURCE: source }).done(function (data) {
                if (version !== detailVersion) return;
                try {
                    var rows = rowsFrom(data), row = rows[0];
                    if (!row) { showStatus('Điện văn không còn trong nguồn đã chọn. Vui lòng tải lại danh sách.', true); return; }
                    $('#txtAddress').val(getAddress(row.CONTENT));
                    $('#txtTimeReceive').val(formatReceived(row.LETTERNBR_PK));
                    $('#txtOrigin').val(row.FROM_PL || ''); $('#txtContent').val(row.CONTENT || '');
                    $('#txtDesciption').val(String(id));
                } catch (error) { showStatus(error.message, true); }
            }).fail(function (xhr, status) { if (version === detailVersion && status !== 'abort') showStatus(failure(xhr, status), true); })
                .always(function () { if (version === detailVersion) detailRequest = null; });
        } catch (error) { showStatus(error.message, true); }
    }
    function stop() {
        if (timer !== null) window.clearInterval(timer);
        timer = null; autoRefreshEnabled = false; latestVersion++; searchVersion++; cancelDetail();
        if (searchRequest) searchRequest.abort();
        if (latestRequest) latestRequest.abort();
        searchRequest = null; latestRequest = null;
    }
    function init() {
        lastToday = today(new Date());
        $('#txtFromDateSearch, #txtToDateSearch').val(displayDate(lastToday));
        if ($.fn.multiDate) $('#txtFromDateSearch, #txtToDateSearch').multiDate();
        $('#txtFromDateSearch, #txtToDateSearch, #txt_popCAllSIGN, #txt_popFROM, #txt_popTO').on('keydown.inboxNew', function (event) {
            if (event.keyCode === 13) { event.preventDefault(); search(); }
        });
        activeSearch = readSearch(); followToday = true;
        $('#chkInboxAutoRefresh').on('change.inboxNew', function () {
            setAutoRefresh($('#chkInboxAutoRefresh').prop('checked'));
        });
        setAutoRefresh(true);
        $(document).on('visibilitychange.inboxNew', function () { if (!document.hidden) refresh(); });
        $(window).on('beforeunload.inboxNew', stop);
    }
    window.btnSeacrch_OnClick = search;
    window.lblNbr_OnRowClick = function (type, id) { loadDetail(id, 'LIVE'); };
    window.lblNbr_OnRowClickLogFile = function (type, id) { loadDetail(id, 'ARCHIVE'); };
    $(document).ready(init);
})(window, document, jQuery);
