<%@ Page Title="Live Fire Message" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master"
    AutoEventWireup="true" CodeBehind="LiveFireMessage.aspx.cs"
    Inherits="prjApplication.MessManagement.LiveFireMessage" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">
    <link rel="stylesheet" href="<%= ResolveUrl("~/MessManagement/LiveFireMessage.css?v=20261024-1") %>" />

    <section class="lf-app">
        <div class="lf-toolbar">
            <label>TỪ NGÀY
                <input id="lfFromDate" type="text" inputmode="numeric" maxlength="10"
                    placeholder="dd/MM/yyyy" autocomplete="off" />
            </label>
            <label>ĐẾN NGÀY
                <input id="lfToDate" type="text" inputmode="numeric" maxlength="10"
                    placeholder="dd/MM/yyyy" autocomplete="off" />
            </label>
            <label>TRẠNG THÁI
                <select id="lfStatus">
                    <option value="-2">NHÁP VÀ TỪ CHỐI</option>
                    <option value="0">NHÁP</option>
                    <option value="3">TỪ CHỐI</option>
                    <option value="4">&#272;Ã£ EXPORT</option>
                </select>
            </label>
            <label class="lf-keyword">TỪ KHÓA
                <input id="lfKeyword" type="text" maxlength="200"
                    placeholder="Mã, tiêu đề, địa điểm, người nhập" />
            </label>
            <label>SỐ DÒNG
                <select id="lfPageSize">
                    <option value="20">20</option>
                    <option value="50" selected="selected">50</option>
                    <option value="100">100</option>
                </select>
            </label>
            <button id="lfSearch" type="button" class="lf-btn lf-primary">TÌM KIẾM</button>
            <button id="lfNew" type="button" class="lf-btn lf-success">THÊM MỚI</button>
        </div>

        <div class="lf-summary">
            <span id="lfTotal">TỔNG SỐ: 0</span>
            <span class="lf-status-help">Màn hình nhập liệu: Nháp và điện văn bị từ chối</span>
        </div>

        <div class="lf-grid-wrap">
            <table id="lfGrid" class="lf-grid" data-page="1" data-total="0">
                <thead>
                    <tr>
                        <th>NO</th>
                        <th>NGÀY ĐIỆN VĂN</th>
                        <th>MÃ</th>
                        <th>TIÊU ĐỀ</th>
                        <th>ĐỊA ĐIỂM BẮN</th>
                        <th>TRẠNG THÁI</th>
                        <th>NGƯỜI NHẬP</th>
                        <th>NGƯỜI DUYỆT</th>
                        <th>THAO TÁC</th>
                    </tr>
                </thead>
                <tbody>
                    <tr><td colspan="9" class="lf-empty">Nhấn Tìm kiếm để tải dữ liệu.</td></tr>
                </tbody>
            </table>
        </div>
        <div class="lf-pager">
            <button id="lfPrev" type="button">&lt;</button>
            <strong id="lfPageLabel">Trang 1/1</strong>
            <button id="lfNext" type="button">&gt;</button>
        </div>
    </section>

    <div id="lfEditor" class="lf-modal" aria-hidden="true">
        <div class="lf-modal-dialog" role="dialog" aria-modal="true" aria-labelledby="lfEditorTitle">
            <header>
                <h2 id="lfEditorTitle">Điện văn bắn đạn thật</h2>
                <button id="lfClose" type="button" class="lf-close" aria-label="Đóng">×</button>
            </header>

            <div class="lf-editor-body">
                <input id="lfId" type="hidden" value="0" />
                <input id="lfVersion" type="hidden" value="0" />
                <input id="lfCurrentStatus" type="hidden" value="0" />

                <fieldset>
                    <legend>Thông tin điện văn</legend>
                    <div class="lf-fields lf-simple-fields">
                        <label>Ngày điện văn (*)<input id="lfMessageDate" type="text" inputmode="numeric" maxlength="10" placeholder="dd/MM/yyyy" autocomplete="off" /></label>
                        <label>Tiêu đề (*)<textarea id="lfSubject" class="lf-message-content" rows="15" maxlength="4000" placeholder="Nhập toàn bộ nội dung điện văn"></textarea></label>
                    </div>
                    <div id="lfRejectInfo" class="lf-reject-info"></div>
                </fieldset>
            </div>

            <footer>
                <button id="lfSave" type="button" class="lf-btn lf-primary">LƯU NHÁP</button>
                <button id="lfSubmit" type="button" class="lf-btn lf-success">GỬI DUYỆT</button>
                <button id="lfCancel" type="button" class="lf-btn lf-light">ĐÓNG</button>
            </footer>
        </div>
    </div>

    <script>
        window.liveFireConfig = {
            apiUrl: '<%= System.Configuration.ConfigurationManager.AppSettings["ApplicationPath.API"] %>',
            userName: '<%= System.Web.HttpUtility.JavaScriptStringEncode(_user == null ? "" : _user.UserName) %>',
            canAdd: <%= (_Role != null && _Role.R_Add).ToString().ToLowerInvariant() %>,
            canEdit: <%= (_Role != null && _Role.R_Edit).ToString().ToLowerInvariant() %>,
            canPublish: <%= (_Role != null && _Role.R_Pub).ToString().ToLowerInvariant() %>
        };
    </script>
    <script src="<%= ResolveUrl("~/MessManagement/LiveFireMessage.js?v=20261024-1") %>"></script>
</asp:Content>
