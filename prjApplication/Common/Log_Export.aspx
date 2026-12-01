<%@ Page Title="Nhật ký Export" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="false"
    EnableViewState="false" CodeBehind="Log_Export.aspx.cs" Inherits="prjApplication.Common.Log_Export" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <%-- AutoEventWireup=false: do not run the legacy Page_Load/LoadData. PageBaseCallBack.OnLoad still checks menu access. --%>
    <style>
        #logExportApp { color:#24415b; font-size:13px; padding:12px 4px 24px; }
        #logExportApp .log-heading { display:flex; justify-content:space-between; align-items:center; gap:14px; flex-wrap:wrap; margin-bottom:16px; }
        #logExportApp h2 { margin:0 0 5px; color:#164d78; font-size:23px; font-weight:600; }
        #logExportApp .log-caption { margin:0; color:#718399; line-height:1.5; }
        #logExportApp .log-source { display:inline-block; border:1px solid #dce7f0; border-radius:14px; padding:4px 12px; background:#f5f9fc; color:#517089; font-size:12px; }
        #logExportApp .log-card { border:1px solid #dce7f0; border-radius:10px; background:#fff; box-shadow:0 3px 12px rgba(35,75,108,.05); }
        #logExportApp .log-filters { display:grid; grid-template-columns:minmax(160px,1fr) 130px minmax(240px,2fr) 115px; gap:12px; padding:16px; }
        #logExportApp label { display:block; font-weight:600; font-size:12px; margin-bottom:6px; color:#4d647c; }
        #logExportApp input, #logExportApp select { border:1px solid #cadbea; border-radius:5px; color:#24415b; background:#fff; height:36px; width:100%; box-sizing:border-box; padding:6px 9px; font-size:13px; text-transform:none; }
        #logExportApp input:focus, #logExportApp select:focus { border-color:#3184c4; outline:2px solid rgba(49,132,196,.12); }
        #logExportApp .log-actions { display:flex; flex-wrap:wrap; align-items:center; gap:8px; padding:0 16px 16px; }
        #logExportApp button { border:1px solid #c9dbe9; border-radius:5px; padding:7px 12px; font-size:13px; line-height:20px; color:#355a77; background:#fff; cursor:pointer; }
        #logExportApp button:hover:not(:disabled) { background:#eff6fb; }
        #logExportApp button.log-primary { background:#247cb8; border-color:#247cb8; color:white; }
        #logExportApp button.log-excel { background:#258664; border-color:#258664; color:white; margin-left:auto; }
        #logExportApp button:disabled { opacity:.5; cursor:not-allowed; }
        #logExportApp .log-hint { font-size:12px; color:#7b8da0; flex:1 1 300px; }
        #logExportApp .log-status { margin:12px 0; border-radius:5px; padding:10px 13px; background:#f3f8fc; color:#536f89; white-space:pre-wrap; overflow-wrap:anywhere; }
        #logExportApp .log-status.log-error { color:#a73535; background:#fff1f0; border:1px solid #f3d2cd; }
        #logExportApp .log-status[hidden] { display:none; }
        #logExportApp .log-table-scroll { width:100%; overflow:auto; max-height:65vh; border-radius:10px 10px 0 0; }
        #logExportApp table { width:100%; border-collapse:separate; border-spacing:0; table-layout:fixed; margin:0; }
        #logExportApp th { text-align:left; position:sticky; top:0; z-index:1; background:#edf5fb; color:#355d7e; font-size:12px; border-bottom:1px solid #d4e3f0; padding:12px; }
        #logExportApp td { vertical-align:top; padding:11px 12px; border-bottom:1px solid #eaf0f5; overflow-wrap:anywhere; }
        #logExportApp tbody tr:hover { background:#f7fbfe; }
        #logExportApp .log-no { width:65px; text-align:center; color:#8193a5; }
        #logExportApp .log-name { width:245px; font-weight:600; }
        #logExportApp .log-sqlcode { width:125px; }
        #logExportApp .log-content { white-space:pre-wrap; line-height:1.55; font-family:Consolas,"Courier New",monospace; }
        #logExportApp .log-code { display:inline-block; white-space:pre-wrap; border-radius:4px; padding:2px 7px; color:#49647c; background:#edf2f6; }
        #logExportApp .log-code-ok { color:#247957; background:#eaf7ef; }
        #logExportApp .log-code-error { color:#b23f3f; background:#fff0ee; }
        #logExportApp .log-empty { text-align:center; color:#8495a5; padding:34px 12px; font-weight:normal; }
        #logExportApp .log-footer { display:flex; justify-content:space-between; gap:12px; align-items:center; flex-wrap:wrap; padding:13px 16px; }
        #logExportApp .log-summary { color:#637b91; }
        #logExportApp .log-pager { display:flex; align-items:center; gap:5px; flex-wrap:wrap; }
        #logExportApp .log-pager button { padding:4px 9px; min-width:33px; }
        #logExportApp #logPageNumber { width:65px; height:30px; text-align:center; padding:3px; }
        #logExportApp .log-order-note { margin:10px 2px 0; color:#8595a5; font-size:11px; }
        @media(max-width:900px) {
            #logExportApp .log-filters { grid-template-columns:1fr 1fr; }
            #logExportApp .log-name { width:180px; }
            #logExportApp .log-sqlcode { width:100px; }
            #logExportApp table { min-width:720px; }
        }
        @media(max-width:520px) {
            #logExportApp .log-filters { grid-template-columns:1fr; padding:12px; }
            #logExportApp .log-actions { padding:0 12px 12px; }
            #logExportApp button.log-excel { margin-left:0; }
            #logExportApp .log-hint { flex-basis:100%; order:2; }
            #logExportApp .log-footer { padding:12px; }
        }
    </style>

    <section id="logExportApp" aria-label="Nhật ký Export"
        data-api-base="<%= System.Web.HttpUtility.HtmlAttributeEncode(System.Configuration.ConfigurationManager.AppSettings["ApplicationPath.API"] ?? string.Empty) %>">
        <div class="log-heading">
            <div><h2>Nhật ký Export</h2><p class="log-caption">Tra cứu nội dung xử lý và kết quả thực hiện của hệ thống.</p></div>
            <span class="log-source">Nguồn: T_LOG</span>
        </div>
        <div class="log-card">
            <div class="log-filters">
                <div><label for="logName">Tên log</label><input id="logName" type="text" maxlength="100" placeholder="Ví dụ: CANCELED FLIGHTS NEW" /></div>
                <div><label for="logSqlCode">SQLCODE</label><input id="logSqlCode" type="text" maxlength="50" placeholder="Chứa mã..." /></div>
                <div><label for="logContent">Nội dung</label><input id="logContent" type="text" maxlength="500" placeholder="Tìm trong ERR, ví dụ EXCLUDED_REMOVED=1" /></div>
                <div><label for="logPageSize">Số dòng / trang</label><select id="logPageSize"><option value="25">25 dòng</option><option value="50" selected="selected">50 dòng</option><option value="100">100 dòng</option><option value="200">200 dòng</option></select></div>
            </div>
            <div class="log-actions">
                <button id="logSearch" type="button" class="log-primary"><i class="fa fa-search" aria-hidden="true"></i> Tìm kiếm</button>
                <button id="logClear" type="button">Xóa bộ lọc</button>
                <button id="logReload" type="button"><i class="fa fa-refresh" aria-hidden="true"></i> Tải lại</button>
                <span class="log-hint">Nhấn Tìm kiếm để áp dụng bộ lọc. Export lấy toàn bộ kết quả đã lọc, tối đa 20.000 dòng.</span>
                <button id="logExport" type="button" class="log-excel" disabled="disabled"><i class="fa fa-file-excel-o" aria-hidden="true"></i> Export Excel</button>
            </div>
        </div>
        <div id="logStatus" class="log-status" role="status" aria-live="polite" hidden="hidden"></div>
        <div class="log-card">
            <div class="log-table-scroll" id="logTableScroll">
                <table id="logTable" aria-label="Danh sách nhật ký">
                    <thead><tr><th class="log-no">STT</th><th class="log-name">NAME</th><th class="log-sqlcode">SQLCODE</th><th>NỘI DUNG (ERR)</th></tr></thead>
                    <tbody id="logRows"><tr><td colspan="4" class="log-empty">Đang tải dữ liệu...</td></tr></tbody>
                </table>
            </div>
            <div class="log-footer">
                <span id="logSummary" class="log-summary">Đang tải...</span>
                <div class="log-pager" aria-label="Phân trang">
                    <button id="logFirst" type="button" title="Trang đầu" aria-label="Trang đầu">«</button>
                    <button id="logPrev" type="button" title="Trang trước" aria-label="Trang trước">‹</button>
                    <label for="logPageNumber" style="margin:0">Trang</label><input id="logPageNumber" type="number" value="1" min="1" max="1" aria-label="Số trang" />
                    <span id="logPageTotal">/ 1</span><button id="logGo" type="button">Đến</button>
                    <button id="logNext" type="button" title="Trang sau" aria-label="Trang sau">›</button>
                    <button id="logLast" type="button" title="Trang cuối" aria-label="Trang cuối">»</button>
                </div>
            </div>
        </div>
        <p class="log-order-note">Thứ tự: NAME, SQLCODE và khóa bản ghi. T_LOG chưa có cột thời gian riêng nên không mặc định coi đây là thứ tự mới nhất.</p>
    </section>

    <script>
        (function (window, document, $) {
            'use strict';
            var root = document.getElementById('logExportApp');
            if (!root || !$) return;
            var exportMax = 20000, sequence = 0, pending = null;
            var state = { filters: { name: '', code: '', content: '' }, page: 1, size: 50, total: 0, rows: [], loaded: false, loading: false, exporting: false };
            var apiBase = $.trim(root.getAttribute('data-api-base') || window.reportApiBase || '');
            var apiPath = 'api/ApiExtension/ExcuteTable?packageName=PKG_LOG&storeName=sp_getAllExport_New';
            function value(row, key) {
                if (row && row[key] != null) return row[key];
                var lower = key.toLowerCase();
                if (row && row[lower] != null) return row[lower];
                return '';
            }
            function text(v) { return v == null ? '' : String(v); }
            function integer(v) {
                var raw = text(v);
                if (!/^\d+$/.test(raw)) throw new Error('Metadata phân trang không hợp lệ.');
                var n = Number(raw);
                if (!isFinite(n) || n > 9007199254740991) throw new Error('Số liệu vượt giới hạn xử lý.');
                return n;
            }
            function format(n) { return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, '.'); }
            function parseResponse(data, mode, size) {
                if (!data || !/^(00|0)$/.test(String(data.Code))) throw new Error(data && data.Message ? data.Message : 'API không trả về kết quả thành công.');
                var all = data.ListValue;
                if (typeof all === 'string') all = JSON.parse(all);
                if (!Array.isArray(all) || !all.length) throw new Error('Thiếu metadata từ PKG_LOG.sp_getAllExport_New.');
                var first = all[0], total = integer(value(first, 'TOTAL_COUNT')), page = integer(value(first, 'PAGE_INDEX'));
                var receivedSize = integer(value(first, 'PAGE_SIZE')), status = text(value(first, 'RESULT_STATUS'));
                if (!page || receivedSize !== size || ['OK', 'LIMIT'].indexOf(status) < 0) throw new Error('Sai metadata phản hồi.');
                var pages = Math.max(1, Math.ceil(total / size));
                if ((mode === 'LIST' && (status !== 'OK' || page > pages)) || (mode === 'EXPORT' && page !== 1)) throw new Error('Sai trang dữ liệu.');
                var rows = [], seen = Object.create(null);
                all.forEach(function (row) {
                    if (integer(value(row, 'TOTAL_COUNT')) !== total || integer(value(row, 'PAGE_INDEX')) !== page
                        || integer(value(row, 'PAGE_SIZE')) !== size || text(value(row, 'RESULT_STATUS')) !== status) throw new Error('Metadata không đồng nhất.');
                    var kind = text(value(row, 'ROW_KIND'));
                    if (kind === 'META') {
                        if (all.length !== 1 || (total && status !== 'LIMIT')) throw new Error('Dữ liệu bị thiếu.');
                        return;
                    }
                    if (kind !== 'DATA' || status !== 'OK') throw new Error('Sai cấu trúc dữ liệu.');
                    var id = text(value(row, 'LOG_ROWID')), number = integer(value(row, 'RNUM'));
                    if (!id || seen[id]) throw new Error('Bản ghi bị trùng hoặc thiếu khóa.');
                    seen[id] = true;
                    var start = mode === 'EXPORT' ? 1 : (page - 1) * size + 1;
                    if (number !== start + rows.length) throw new Error('Thứ tự bản ghi không hợp lệ.');
                    rows.push({ number: number, name: text(value(row, 'NAME')), code: text(value(row, 'SQLCODE')), content: text(value(row, 'ERR')) });
                });
                var expected = status === 'LIMIT' ? 0 : mode === 'EXPORT' ? total : Math.min(size, Math.max(0, total - (page - 1) * size));
                if (rows.length !== expected || (mode === 'EXPORT' && status === 'OK' && total > exportMax)) throw new Error('Số dòng không khớp metadata.');
                return { rows: rows, total: total, page: page, pages: pages, status: status };
            }
            function setStatus(message, error) {
                $('#logStatus').text(message || '').toggleClass('log-error', !!error).prop('hidden', !message);
            }
            function empty(message) {
                var $cell = $('<td/>').attr('colspan', '4').addClass('log-empty').text(message);
                $('#logRows').empty().append($('<tr/>').append($cell));
            }
            function controls() {
                var locked = state.loading || state.exporting || !state.loaded, pages = Math.max(1, Math.ceil(state.total / state.size));
                $('#logName,#logSqlCode,#logContent,#logSearch,#logClear,#logReload,#logPageSize').prop('disabled', state.exporting);
                $('#logExport').prop('disabled', locked || state.total === 0);
                $('#logFirst,#logPrev').prop('disabled', locked || state.page <= 1);
                $('#logNext,#logLast').prop('disabled', locked || state.page >= pages);
                $('#logPageNumber,#logGo').prop('disabled', locked || state.total === 0);
                $('#logPageNumber').attr('max', String(pages)).val(state.page);
                $('#logPageTotal').text('/ ' + format(pages));
                $('#logTable').attr('aria-busy', state.loading ? 'true' : 'false');
            }
            function render(result) {
                $('#logRows').empty();
                if (!result.rows.length) empty('Không có dữ liệu phù hợp với bộ lọc.');
                result.rows.forEach(function (row) {
                    var $tr = $('<tr/>');
                    $tr.append($('<td/>').addClass('log-no').text(format(row.number)));
                    $tr.append($('<td/>').addClass('log-name').text(row.name));
                    var $code = $('<span/>').addClass('log-code').text(row.code);
                    if (row.code === '0') $code.addClass('log-code-ok');
                    else if (/^-\d/.test(row.code)) $code.addClass('log-code-error');
                    $tr.append($('<td/>').addClass('log-sqlcode').append($code));
                    $tr.append($('<td/>').addClass('log-content').text(row.content));
                    $('#logRows').append($tr);
                });
                var begin = result.total ? (result.page - 1) * state.size + 1 : 0;
                $('#logSummary').text('Hiển thị ' + format(begin) + '–' + format(begin + result.rows.length - (result.total ? 1 : 0)) + ' / ' + format(result.total) + ' bản ghi');
                $('#logTableScroll').scrollTop(0);
            }
            function request(mode, page, filters, size) {
                if (!apiBase) throw new Error('Chưa cấu hình ApplicationPath.API.');
                return $.ajax({
                    method: 'PUT', url: apiBase.replace(/\/?$/, '/') + apiPath,
                    contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 30000,
                    data: JSON.stringify({ P_MODE: mode, P_NAME: filters.name, P_SQLCODE: filters.code, P_CONTENT: filters.content, P_PAGE_INDEX: page, P_PAGE_SIZE: size })
                });
            }
            function loadPage(page) {
                if (state.exporting) return false;
                var token = ++sequence;
                if (pending) pending.abort();
                state.loading = true; state.loaded = false; state.rows = []; state.total = 0; state.page = page;
                empty('Đang tải dữ liệu...'); $('#logSummary').text('Đang tải...');
                setStatus('Đang tải nhật ký...'); controls();
                var xhr;
                try { xhr = request('LIST', page, state.filters, state.size); pending = xhr; }
                catch (error) { pending = null; state.loading = false; setStatus(error.message, true); empty('Không thể tải dữ liệu.'); $('#logSummary').text('Chưa tải được dữ liệu.'); controls(); return false; }
                xhr.done(function (data) {
                    if (token !== sequence) return;
                    try {
                        var result = parseResponse(data, 'LIST', state.size);
                        state.rows = result.rows; state.page = result.page; state.total = result.total; state.loaded = true;
                        render(result); setStatus('');
                    } catch (error) { empty('Không thể tải dữ liệu.'); $('#logSummary').text('Chưa tải được dữ liệu.'); setStatus(error.message + ' Kiểm tra procedure PKG_LOG.sp_getAllExport_New.', true); }
                }).fail(function (failure, status) {
                    if (token !== sequence || status === 'abort') return;
                    empty('Không thể tải dữ liệu.'); $('#logSummary').text('Chưa tải được dữ liệu.');
                    setStatus(status === 'timeout' ? 'Truy vấn quá thời gian. Hãy thu hẹp bộ lọc và thử lại.' : 'Không kết nối được API nhật ký. HTTP ' + failure.status + '.', true);
                }).always(function () {
                    if (token !== sequence) return;
                    pending = null; state.loading = false; controls();
                });
                return false;
            }
            function search() {
                if (state.exporting) return false;
                state.filters = { name: $.trim($('#logName').val()), code: $.trim($('#logSqlCode').val()), content: $.trim($('#logContent').val()) };
                return loadPage(1);
            }
            function htmlEncode(v) { return text(v).replace(/[&<>"']/g, function (ch) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch]; }); }
            function excelCell(v) {
                var cleaned = text(v).replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F]/g, '');
                if (/^\s*[=+\-@]/.test(cleaned)) cleaned = "'" + cleaned;
                return '<td style="mso-number-format:\'\\@\';white-space:pre-wrap;">' + htmlEncode(cleaned).replace(/\r\n|\r|\n/g, '<br/>') + '</td>';
            }
            function buildExcel(rows) {
                var html = '<html><head><meta charset="utf-8"/></head><body><table border="1"><thead><tr><th>STT</th><th>NAME</th><th>SQLCODE</th><th>ERR</th></tr></thead><tbody>';
                rows.forEach(function (row) { html += '<tr>' + excelCell(row.number) + excelCell(row.name) + excelCell(row.code) + excelCell(row.content) + '</tr>'; });
                return html + '</tbody></table></body></html>';
            }
            function saveExcel(rows) {
                var blob = new Blob(['\ufeff', buildExcel(rows)], { type: 'application/vnd.ms-excel;charset=utf-8' });
                var url = window.URL.createObjectURL(blob), link = document.createElement('a');
                var stamp = new Date().toISOString().replace(/[-:]/g, '').slice(0, 15).replace('T', '_');
                link.href = url; link.download = 'LOG_Export_' + stamp + '.xls'; link.style.display = 'none';
                document.body.appendChild(link); link.click(); document.body.removeChild(link);
                window.setTimeout(function () { window.URL.revokeObjectURL(url); }, 2000);
            }
            function exportExcel() {
                if (state.exporting || state.loading || !state.loaded || !state.total) return false;
                if (state.total > exportMax) { setStatus('Có ' + format(state.total) + ' dòng. Hãy thu hẹp bộ lọc để xuất tối đa ' + format(exportMax) + ' dòng; chưa tạo file.', true); return false; }
                state.exporting = true; controls(); setStatus('Đang xuất toàn bộ kết quả theo bộ lọc đã áp dụng...');
                var filters = { name: state.filters.name, code: state.filters.code, content: state.filters.content }, size = state.size, xhr;
                try { xhr = request('EXPORT', 1, filters, size); }
                catch (error) { state.exporting = false; setStatus(error.message, true); controls(); return false; }
                xhr.done(function (data) {
                    try {
                        var result = parseResponse(data, 'EXPORT', size);
                        if (result.status === 'LIMIT') throw new Error('Kết quả hiện có ' + format(result.total) + ' dòng, vượt giới hạn ' + format(exportMax) + '. Hãy lọc thêm; chưa tạo file.');
                        if (!result.total) { setStatus('Không còn dữ liệu theo bộ lọc này; chưa tạo file.'); return; }
                        saveExcel(result.rows); setStatus('Đã tạo một file Excel gồm ' + format(result.total) + ' bản ghi.');
                    } catch (error) { setStatus('Export Excel: ' + error.message, true); }
                }).fail(function (failure, status) {
                    setStatus(status === 'timeout' ? 'Export quá thời gian; chưa tạo file. Hãy lọc thêm và thử lại.' : 'Không xuất được Excel. HTTP ' + failure.status + '.', true);
                }).always(function () { state.exporting = false; controls(); });
                return false;
            }
            $(function () {
                $('#logSearch').on('click', search);
                $('#logClear').on('click', function () { if (state.exporting) return; $('#logName,#logSqlCode,#logContent').val(''); search(); });
                $('#logReload').on('click', function () { loadPage(state.page); });
                $('#logPageSize').on('change', function () { state.size = Number(this.value); loadPage(1); });
                $('#logFirst').on('click', function () { loadPage(1); });
                $('#logPrev').on('click', function () { loadPage(Math.max(1, state.page - 1)); });
                $('#logNext').on('click', function () { loadPage(state.page + 1); });
                $('#logLast').on('click', function () { loadPage(Math.max(1, Math.ceil(state.total / state.size))); });
                $('#logGo').on('click', function () {
                    var page = Number($('#logPageNumber').val()), pages = Math.max(1, Math.ceil(state.total / state.size));
                    if (!isFinite(page) || page < 1 || Math.floor(page) !== page || page > pages) { setStatus('Số trang phải từ 1 đến ' + format(pages) + '.', true); return; }
                    loadPage(page);
                });
                $('#logName,#logSqlCode,#logContent').on('keydown', function (event) { if (event.keyCode === 13) { event.preventDefault(); search(); } });
                $('#logPageNumber').on('keydown', function (event) { if (event.keyCode === 13) { event.preventDefault(); $('#logGo').click(); } });
                $('#logExport').on('click', exportExcel);
                loadPage(1);
            });
            window.LogExportPage = { parseResponse: parseResponse, buildExcel: buildExcel, loadPage: loadPage, search: search, exportExcel: exportExcel };
        })(window, document, window.jQuery);
    </script>
</asp:Content>
