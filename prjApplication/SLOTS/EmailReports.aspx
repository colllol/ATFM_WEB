<%@ Page Title="Báo cáo Email" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true" CodeBehind="EmailReports.aspx.cs" Inherits="prjApplication.SLOTS.EmailReports" %>
<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">
    <link rel="stylesheet" href="<%= ResolveUrl("~/SLOTS/EmailReports.css?v=20261029-1") %>" />
    <section id="emailReportsPage" class="email-reports-page"
        data-email-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/GetEmails") %>"
        data-incoming-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/GetIncoming") %>"
        data-email-summary-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/GetEmailSummary") %>"
        data-incoming-summary-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/GetIncomingSummary") %>"
        data-email-detail-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/GetEmailDetail") %>"
        data-incoming-detail-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/GetIncomingDetail") %>"
        data-job-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/GetTargetPermId") %>"
        data-jobs-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/GetTargetPermIds") %>"
        data-send-report-endpoint="<%= ResolveUrl("~/SLOTS/EmailReports.aspx/SendReport") %>">
        <header class="email-hero">
            <div><span class="email-eyebrow"><i class="fa fa-envelope"></i> VATM · EMAIL REPORTS</span><h1>Báo cáo Email</h1><p>Tra cứu, lọc và xem chi tiết email từ hệ thống báo cáo.</p></div>
            <div class="email-live"><i class="email-live-dot"></i><div><small>Trạng thái kết nối</small><strong id="emailConnectionState">Chưa tải</strong></div></div>
        </header>
        <nav class="email-source-tabs" aria-label="Nguồn báo cáo">
            <button type="button" class="is-active" data-report-source="email" aria-pressed="true"><i class="fa fa-envelope"></i> Email</button>
            <button type="button" data-report-source="incoming" aria-pressed="false"><i class="fa fa-inbox"></i> Incoming</button>
        </nav>
        <div id="emailError" class="email-error" hidden></div>
        <section class="email-card email-filter-card">
            <div class="email-filter-heading"><div><h2>Bộ lọc email</h2><p>Nhập từ khóa hoặc chọn trạng thái để thu hẹp danh sách.</p></div><span id="emailLastUpdated" class="email-muted">--</span></div>
            <div class="email-filters">
                <label>Tìm kiếm<input id="emailSearch" type="search" placeholder="Tiêu đề, người gửi, nội dung..." /></label>
                <label>Trạng thái<select id="emailStatus"><option value="">Tất cả trạng thái</option><option>DISCOVERED</option><option>DOWNLOADED</option><option>PROCESSING</option><option>SAVED</option><option>FAILED</option><option>QUARANTINED</option><option>SKIPPED</option><option>NO_ATTACHMENT</option><option>BLOCKED</option></select></label>
                <label>Loại file<select id="emailFileType"><option value="word" selected>Word</option><option value="excel">Excel</option><option value="pdf">PDF</option><option value="image">Image</option><option value="none">No attachment</option></select></label>
                <label>Từ ngày<input id="emailFrom" type="date" /></label>
                <label>Đến ngày<input id="emailTo" type="date" /></label>
                <button id="emailApply" type="button"><i class="fa fa-search"></i> Tìm kiếm</button>
                <button id="emailRefresh" type="button" class="email-secondary-button"><i class="fa fa-refresh"></i></button>
            </div>
        </section>
        <section class="email-kpis">
            <article><small>Tổng số file</small><strong id="emailTotal">0</strong></article>
            <article title="Số bản ghi sau lọc đã xác nhận có dữ liệu trong database"><small>Số file đọc thành công</small><strong id="emailSent">0</strong></article>
            <article title="Số bản ghi sau lọc đã xác nhận chưa có dữ liệu DB hoặc lỗi xử lý; không gồm đang chờ hay lỗi kết nối"><small>Số file lỗi</small><strong id="emailFailed">0</strong></article>
            <article><small>Trang hiện tại</small><strong id="emailPageLabel">1</strong></article>
        </section>
        <p id="emailStatsInfo" class="email-muted email-stats-info" role="status" aria-live="polite">Thống kê trên toàn bộ kết quả sau lọc.</p>
        <section class="email-card email-table-card">
            <div class="email-table-heading"><div><h2 id="emailTableTitle">Danh sách email</h2><p id="emailTableInfo">Chưa có dữ liệu</p></div><label class="email-page-size">Số dòng<select id="emailPageSize"><option>25</option><option selected>50</option><option>100</option></select></label></div>
            <div class="email-report-tools">
                <label>Định dạng<select id="emailReportFormat"><option value="excel">Excel (.xls)</option><option value="word">Word (.doc)</option></select></label>
                <label class="email-report-sender">Email người gửi<input id="emailReportSender" type="email" placeholder="Lọc theo email người gửi" /></label>
                <label class="email-report-recipient">Gmail người nhận<input id="emailReportRecipient" type="email" placeholder="nguoinhan@gmail.com" /></label>
                <button id="emailReportDownload" type="button" class="email-secondary-button"><i class="fa fa-download"></i> Tải báo cáo</button>
                <button id="emailReportSend" type="button"><i class="fa fa-paper-plane"></i> Gửi qua Gmail</button>
                <span id="emailReportMessage" class="email-report-message"></span>
            </div>
            <div class="email-table-wrap"><table class="email-table"><thead><tr><th>STT</th><th>Thời gian</th><th>Tiêu đề</th><th>Người gửi</th><th>Thông báo lỗi</th><th>Trạng thái</th><th>Số phép bay</th><th>Xem</th></tr></thead><tbody id="emailRows"></tbody></table></div>
            <div class="email-pagination"><button id="emailPrev" type="button">‹ Trước</button><span id="emailPageInfo">Trang 1/1</span><button id="emailNext" type="button">Sau ›</button></div>
        </section>
        <div id="emailDetailBackdrop" class="email-detail-backdrop" hidden>
            <article class="email-detail">
                <header><h2 id="emailDetailSubject">Chi tiết email</h2><button id="emailDetailClose" type="button">&times;</button></header>
                <div id="emailDetailMeta" class="email-detail-meta"></div>
                <pre id="emailDetailBody" class="email-detail-body"></pre>
                <footer class="email-detail-actions">
                    <span id="emailPermissionMessage" class="email-permission-message"></span>
                    <a id="emailDownloadLink" class="email-permission-link is-disabled" target="_blank" rel="noopener noreferrer" aria-disabled="true">
                        <i class="fa fa-download"></i> Download File
                    </a>
                    <a id="emailPermissionLink" class="email-permission-link is-disabled" target="_blank" rel="noopener noreferrer" aria-disabled="true">
                        <i class="fa fa-external-link"></i> Xem số phép bay
                    </a>
                </footer>
            </article>
        </div>
    </section>
    <script src="<%= ResolveUrl("~/SLOTS/EmailReports.js?v=20261029-1") %>"></script>
</asp:Content>
