<%@ Page Title="Nhập danh sách chuyến bay hủy" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true" CodeBehind="ImportFlightCancel.aspx.cs" Inherits="prjApplication.Tool.ImportFlightCancel" %>
<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <section id="flightCancelImport" class="fci" data-user="<%= System.Web.HttpUtility.HtmlAttributeEncode(_user == null ? "" : _user.UserName) %>">
        <h2>Nhập danh sách chuyến bay hủy</h2>
        <p>Dán từ Excel, kiểm tra toàn bộ rồi mới lưu. Dòng trùng được bỏ qua, không ghi đè dữ liệu đã có.</p>
        <div class="fci-card" id="fciInputs">
            <label for="txtOper">OPER (hãng khai thác)</label>
            <input id="txtOper" type="text" maxlength="20" list="fciOperators" autocomplete="off" placeholder="Ví dụ HVN, VJC..." />
            <datalist id="fciOperators"></datalist><small id="fciLookupNote"></small>
            <label for="txtViaText">Dữ liệu chuyến bay hủy (các cột phân cách bằng TAB)</label>
            <textarea id="txtViaText" rows="10" spellcheck="false" placeholder="STT&#9;FLIGHTDATE&#9;CALLSIGN&#9;FROM_AIRP&#9;TO_AIRP&#9;ETD&#9;REMARK"></textarea>
            <p class="fci-help">Mẫu 7 cột: <b>STT → FLIGHTDATE → CALLSIGN → FROM_AIRP → TO_AIRP → ETD → Ghi chú</b>; tự để trống ETD_PERM.
                Vẫn nhận mẫu 8 cột: <b>STT → FLIGHTDATE → CALLSIGN → FROM_AIRP → TO_AIRP → ETD → ETD_PERM → REMARK</b>.
                Giữ TAB cho ô trống. Có thể dán dòng tiêu đề cột tiếng Việt hoặc tiếng Anh; không lấy phần tên báo cáo/ngày đối chiếu/hãng phía trên.
                Ngày chấp nhận <b>11/07/2026, 11/7/2026, 11-Jul-26, 11-JUL-26</b>.
                Giờ chấp nhận 0800, 800 hoặc 08:00; chuẩn hóa thành 0800.
                Hỗ trợ IATA 3 ký tự hoặc ICAO 4 ký tự; IATA sẽ được đối chiếu với danh mục trước khi lưu.
                Tối đa 1.000 dòng/lần.</p>
            <div class="fci-actions">
                <button type="button" id="btnPreview" class="btn btn-primary">1. Kiểm tra dữ liệu</button>
                <button type="button" id="btnImport" class="btn btn-success" disabled>2. Import</button>
            </div>
        </div>
        <asp:Label runat="server" ID="lblListNotFromTo" Visible="false"></asp:Label>
        <div id="fciMessage" role="status" aria-live="polite"></div>
        <div class="fci-card">
            <h3>Kết quả từng dòng</h3><div id="fciSummary"></div>
            <div class="fci-scroll"><table class="fci-table">
                <thead><tr><th>Dòng</th><th>Ngày bay</th><th>Callsign</th><th>From</th><th>To</th><th>ETD</th><th>ETD_PERM</th><th>Remark</th><th>Kết quả</th><th>Chi tiết</th></tr></thead>
                <tbody id="fciPreviewRows"></tbody>
            </table></div>
        </div>
        <div class="fci-card">
            <h3>Danh sách chuyến bay hủy trong database</h3>
            <div class="fci-actions" id="fciListControls">
                <label for="fciListDate">Ngày bay</label><input type="date" id="fciListDate" />
                <button type="button" id="btnReloadCancel" class="btn btn-info">Tải danh sách hủy</button>
            </div>
            <div id="fciBatchDates" class="fci-actions"></div><p id="fciListMessage" role="status"></p>
            <div class="fci-scroll"><table class="fci-table">
                <thead><tr><th>STT</th><th>ID</th><th>Ngày bay</th><th>OPER</th><th>Callsign</th><th>From</th><th>To</th><th>ETD</th><th>ETD_PERM</th><th>Remark</th></tr></thead>
                <tbody id="fciCancelRows"></tbody>
            </table></div>
            <div id="fciListPager" class="fci-actions"></div>
        </div>
    </section>
    <script src="<%= ResolveUrl("~/Tool/ImportFlightCancel.js?v=20261122-2") %>"></script>
</asp:Content>
