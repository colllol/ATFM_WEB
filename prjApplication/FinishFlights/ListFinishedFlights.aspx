<%@ Page Title="" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true" CodeBehind="ListFinishedFlights.aspx.cs" Inherits="prjApplication.FinishFlights.ListFinishedFlights" %>

<%@ OutputCache Duration="1" Location="None" NoStore="true" VaryByParam="none" %>
<%@ Import Namespace="prjBusinessLogic" %>
<%@ Import Namespace="prjInfo" %>
<%@ Register Assembly="CustomControl" Namespace="CustomControl" TagPrefix="cc1" %>
<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <style>
        #tblSource input, select {
            color: black;
        }

        .table > thead > tr {
            background-color: #337ab7;
            background-image: none;
            color: #fff;
        }

        .cssTrung {
            color: seagreen !important;
        }

        #tblSource > tbody > tr > td, .table > tbody > tr > th, .table > tfoot > tr > td, .table > tfoot > tr > th, .table > thead > tr > td, .table > thead > tr > th {
            padding: unset;
        }

        #tblSource tr > td, #tblSource tr > th {
            padding: unset;
            vertical-align: middle;
            text-align: center;
        }

        .sInput {
            /*border-width: 0px !important;*/
            border: 0px;
            width: 100%;
        }
	.sInputCompare {
            border-width: 0px !important;
           
            width: 100%;    
		background-color: red!important;
    		color: #fff!important;
        }
        input[type=text] {
            border: 0px;
        }

        .success {
            background-color: blue;
        }

        .rowCreate {
            background-color: mediumvioletred;
        }

        input, select, label, textarea {
            text-transform: uppercase;
        }

        caption {
            text-align: left;
            padding-bottom: 0px;
            padding-top: 0px;
        }

        /* Giu toan bo bang trong chieu rong man hinh, khong lam tran trang. */
        #abcxyz, #abcxyzd {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            gap: 6px 8px;
            max-width: 100%;
        }

        .finished-filter-card {
            margin-bottom: 14px;
            padding: 0 !important;
            overflow: hidden;
            border: 1px solid #c8ddeb;
            border-radius: 12px;
            background: #fff;
            box-shadow: 0 7px 20px rgba(24, 78, 117, .10);
        }

        .finished-filter-title {
            display: flex;
            align-items: center;
            gap: 9px;
            width: 100%;
            padding: 11px 15px;
            border-bottom: 1px solid #d7e5ef;
            background: linear-gradient(100deg, #e7f4fd 0%, #f8fcff 58%, #eef7fc 100%);
            color: #155f94;
            font-size: 15px;
            font-weight: 700;
            text-align: left;
        }

        .finished-filter-title i { font-size: 17px; }
        .finished-filter-body {
            display: grid;
            grid-template-columns: repeat(18, minmax(0, 1fr));
            gap: 11px 12px;
            width: 100%;
            padding: 14px 15px 12px;
        }

        .finished-filter-field { grid-column: span 2; min-width: 0; text-align: left; }
        .finished-filter-field.finished-date { grid-column: span 3; }
        .finished-filter-field.finished-airport { grid-column: span 2; }
        .finished-filter-field.finished-page-size { grid-column: span 1; }
        .finished-time-field select {
            border-color: #7db9d8;
            background: linear-gradient(180deg, #f5fcff 0%, #e1f3fc 100%);
            color: #145b86;
            font-weight: 700;
        }
        .finished-time-field select:hover { background: #d9effb; }
        .finished-filter-label {
            display: block;
            margin: 0 0 5px;
            color: #315a77;
            font-size: 11px;
            font-weight: 700;
            letter-spacing: .25px;
        }

        .finished-date-group { display: grid; grid-template-columns: minmax(105px, 1fr) 62px; gap: 6px; }
        .finished-date-picker { min-width: 0; }
        .finished-date-value { display: none !important; }
        .finished-filter-card input[type="text"],
        .finished-filter-card input[type="date"],
        .finished-filter-card select {
            width: 100% !important;
            height: 36px;
            padding: 6px 9px;
            border: 1px solid #9dc3dc;
            border-radius: 7px;
            background: #fff;
            color: #173b59;
            outline: none;
            transition: border-color .18s ease, box-shadow .18s ease;
        }

        .finished-filter-card input[type="text"]:focus,
        .finished-filter-card input[type="date"]:focus,
        .finished-filter-card select:focus {
            border-color: #2388c6;
            box-shadow: 0 0 0 3px rgba(35, 136, 198, .14);
        }

        .finished-filter-actions {
            display: flex;
            align-items: center;
            flex-wrap: wrap;
            gap: 8px;
            width: 100%;
            padding: 11px 15px 13px;
            border-top: 1px solid #e0ebf2;
            background: #f8fbfd;
            text-align: left;
        }

        .finished-filter-actions .btn { width: auto !important; min-width: 100px; height: 36px; border-radius: 7px; font-weight: 600; }
        .finished-filter-actions .btn i { margin-right: 5px; }
        .finished-search-button { margin-left: auto; min-width: 108px !important; }

        #abcxyz br { display: none; }
        #main-container > .atfm-workspace > .main-content,
        #main-container .page-content,
        #main-container .col-xs-12,
        #exportid { min-width: 0; width: 100%; max-width: 100%; }
        #exportid { overflow: hidden; }
        #tblSource {
            width: 100% !important;
            max-width: 100%;
            min-width: 0 !important;
            table-layout: fixed;
            border-collapse: collapse !important;
            border-spacing: 0 !important;
            font-size: 12px !important;
        }

        #tblSource th, #tblSource td {
            min-width: 0 !important;
            padding: 0 !important;
            border: 1px solid #c4d5e1 !important;
            border-radius: 0 !important;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        /* Freeze nguyên khối thead để tất cả cột, kể cả cột cuối, luôn cố định. */
        #tblSource > thead {
            position: sticky !important;
            top: 0;
            z-index: 40;
            background: #fff;
            box-shadow: 0 2px 0 rgba(31, 105, 154, .18);
        }

        /* #tblSource > thead > tr:first-child > th {
            position: static !important;
            height: 30px;
            background: #f7fbff !important;
            background-clip: padding-box !important;
            border-radius: 0 !important;
        }

        /* Ô input lọc trên hàng header đầu phải thấp hơn hàng thân để 2 hàng tiêu đề sát nhau. */
        /* #tblSource > thead > tr:first-child > th input[type="text"] {
            height: 28px;
        }

        #tblSource > thead > tr:nth-child(2) > th {
            position: static !important;
            height: 28px;
            background: #337ab7 !important;
            background-clip: padding-box !important;
            border-radius: 0 !important;
        } */ 

                /* Hàng tiêu đề thứ nhất */
        #tblSource > thead > tr:first-child > th {
            position: sticky !important;
            top: 0;
            height: 38px;

            z-index: 40;

            background: #f5f5f5 !important;
            background-clip: padding-box !important;
            border-radius: 0 !important;
        }

        /* Hàng tiêu đề thứ hai */
        #tblSource > thead > tr:nth-child(2) > th {
            position: sticky !important;

            /* Bằng chiều cao của hàng tiêu đề thứ nhất */
            top: 38px;

            height: 35px;
            z-index: 39;

            background: #337fb5 !important;
            background-clip: padding-box !important;
            color: white;
            border-radius: 0 !important;
        }

        /* Tạo đường bóng dưới toàn bộ phần tiêu đề */
        #tblSource > thead > tr:nth-child(2) > th {
            box-shadow: 0 2px 0 rgba(31, 105, 154, 0.18);
        }

        #tblSource input[type="text"] {
            display: block;
            width: 100% !important;
            min-width: 0 !important;
            height: 34px;
            margin: 0 !important;
            padding: 4px 3px;
            border: 0 !important;
            border-radius: 0 !important;
            box-shadow: none !important;
            box-sizing: border-box;
            font-size: inherit;
            line-height: 1.25;
            text-overflow: ellipsis;
            text-align: center;
        }

        #tblSource input.sInputCompare {
            border-radius: 0 !important;
            box-shadow: none !important;
        }

        #tblSource thead th {
            font-size: 12px !important;
            font-weight: 700;
        }

        #tblSource tbody td { height: 34px; }

        #tblSource th:nth-child(1), #tblSource td:nth-child(1) { width: 2.5%; }
        #tblSource th:nth-child(2), #tblSource td:nth-child(2) { width: 2.5%; }
        #tblSource th:nth-child(3), #tblSource td:nth-child(3),
        #tblSource th:nth-child(6), #tblSource td:nth-child(6),
        #tblSource th:nth-child(7), #tblSource td:nth-child(7),
        #tblSource th:nth-child(9), #tblSource td:nth-child(9),
        #tblSource th:nth-child(10), #tblSource td:nth-child(10),
        #tblSource th:nth-child(11), #tblSource td:nth-child(11),
        #tblSource th:nth-child(13), #tblSource td:nth-child(13),
        #tblSource th:nth-child(14), #tblSource td:nth-child(14),
        #tblSource th:nth-child(19), #tblSource td:nth-child(19),
        #tblSource th:nth-child(20), #tblSource td:nth-child(20) { width: 4%; }
        #tblSource th:nth-child(12), #tblSource td:nth-child(12) { width: 6%; }
        #tblSource th:nth-child(15), #tblSource td:nth-child(15),
        #tblSource th:nth-child(16), #tblSource td:nth-child(16),
        #tblSource th:nth-child(17), #tblSource td:nth-child(17) { width: 6.5%; }
        #tblSource th:nth-child(21), #tblSource td:nth-child(21) { width: 3%; }

        .export-popup-backdrop {
            position: fixed;
            inset: 0;
            z-index: 2000;
            display: none;
            align-items: center;
            justify-content: center;
            padding: 18px;
            background: rgba(12, 30, 50, .56);
        }

        .export-popup-backdrop.is-open { display: flex; }
        .export-popup {
            width: min(680px, 100%);
            max-height: calc(100vh - 36px);
            overflow: hidden;
            border-radius: 10px;
            background: #fff;
            box-shadow: 0 18px 50px rgba(0, 0, 0, .28);
        }
        .export-popup-header, .export-popup-footer { padding: 14px 18px; border-bottom: 1px solid #e4e9ef; }
        .export-popup-header { display: flex; align-items: center; justify-content: space-between; }
        .export-popup-header h4 { margin: 0; font-weight: 700; }
        .export-popup-close { border: 0; background: transparent; color: #667; font-size: 24px; line-height: 1; }
        .export-popup-body { max-height: calc(100vh - 170px); overflow-y: auto; padding: 16px 18px; }
        .export-report-title { display: block; margin-bottom: 14px; font-weight: 700; text-transform: none; }
        .export-report-title input { width: 100%; margin-top: 6px; padding: 8px 10px; border: 1px solid #ccd5df; border-radius: 4px; font-weight: 400; }
        .export-select-all { display: block; margin-bottom: 13px; padding-bottom: 12px; border-bottom: 1px solid #e7ebf0; font-weight: 700; }
        .export-field-grid { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 10px 16px; }
        .export-field-grid label, .export-select-all { cursor: pointer; text-transform: none; }
        .export-field-grid input, .export-select-all input { margin: 0 7px 0 0; vertical-align: middle; }
        .export-popup-footer { display: flex; justify-content: flex-end; gap: 8px; border-top: 1px solid #e4e9ef; border-bottom: 0; }

        @media (max-width: 767px) {
            .export-field-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }
            #tblSource { font-size: 12px !important; }
            #tblSource input[type="text"] { padding-left: 0; padding-right: 0; }
            .finished-filter-body { grid-template-columns: repeat(2, minmax(0, 1fr)); }
            .finished-filter-field, .finished-filter-field.finished-date,
            .finished-filter-field.finished-airport, .finished-filter-field.finished-page-size { grid-column: span 1; }
            .finished-filter-actions .btn { flex: 1 1 145px; }
            .finished-search-button { margin-left: 0; }
        }

        @media (min-width: 768px) and (max-width: 1199px) {
            .finished-filter-body { grid-template-columns: repeat(12, minmax(0, 1fr)); }
            .finished-filter-field { grid-column: span 3; }
            .finished-filter-field.finished-date { grid-column: span 4; }
            .finished-filter-field.finished-airport { grid-column: span 3; }
            .finished-filter-field.finished-page-size { grid-column: span 2; }
        }
    </style>
    <style>
        .preloader {
            display: inline-block;
            padding: 0px;
            border-radius: 100%;
            border: 2px solid;
            border-top-color: rgba(0,0,0, 0.65);
            border-bottom-color: rgba(0,0,0, 0.15);
            border-left-color: rgba(0,0,0, 0.65);
            border-right-color: rgba(0,0,0, 0.15);
            -webkit-animation: preloader 0.8s linear infinite;
            animation: preloader 0.8s linear infinite;
        }

        @keyframes preloader {
            from {
                transform: rotate(0deg);
            }

            to {
                transform: rotate(360deg);
            }
        }

        @-webkit-keyframes preloader {
            from {
                -webkit-transform: rotate(0deg);
            }

            to {
                -webkit-transform: rotate(360deg);
            }
        }
    </style>
    <style>
        #tblSource tbody tr.select,
        #tblSource tbody tr.select > td {
            background-color: #cfe9d6 !important;
            border-color: #75b488 !important;
        }

        #tblSource tbody tr.select input[type="text"]:not(.sInputCompare):not([style*="background-color"]) {
            background-color: #cfe9d6 !important;
            border-radius: 0 !important;
            box-shadow: none !important;
        }

        /* Ô mang màu nghiệp vụ phải giữ nguyên khi chọn hàng. */
        #tblSource tbody tr.select input.sInputCompare {
            background-color: red !important;
            color: #fff !important;
            border-radius: 0 !important;
        }

        #tblSource tbody tr.select.rowCreate input,
        #tblSource tbody tr.select.success input,
        #tblSource tbody tr.select input[style*="background-color"] {
            border-radius: 0 !important;
        }
    </style>
    <div id="abcxyz" class="finished-filter-card">
        <div class="finished-filter-title"><i class="fa fa-filter"></i> BỘ LỌC VÀ THAO TÁC CHUYẾN BAY</div>
        <div class="finished-filter-body">
        <div class="finished-filter-field finished-date">
            <label class="finished-filter-label" for="txtFromDate">TỪ NGÀY / GIỜ</label>
            <div class="finished-date-group">
                <input id="txtFromDatePicker" type="date" class="finished-date-picker" aria-label="Ngày bắt đầu" />
                <input id="txtFromDate" data-minlenght="1" data-control="checkAccess" type="text"
                    class="finished-date-value" />
                <input id="txtFromTime" data-minlenght="1" data-control="checkAccess" type="text"
                    placeholder="HHMM" class="wid_50px" maxlength='4' data-number='true' value="0000" />
            </div>
        </div>
        <div class="finished-filter-field finished-date">
            <label class="finished-filter-label" for="txtToDate">ĐẾN NGÀY / GIỜ</label>
            <div class="finished-date-group">
                <input id="txtToDatePicker" type="date" class="finished-date-picker" aria-label="Ngày kết thúc" />
                <input id="txtToDate" data-minlenght="1" data-control="checkAccess" type="text"
                    class="finished-date-value" />
                <input id="txtToTime" data-minlenght="1" data-control="checkAccess" type="text"
                    placeholder="HHMM" class="wid_50px" maxlength='4' data-number='true' value="2359" />
            </div>
        </div>
        <div class="finished-filter-field finished-time-field">
        <label class="finished-filter-label" for="ddlTime">LOẠI GIỜ</label>
        <select id="ddlTime" class="disabled" onchange="ddlTime_Change();">
            <option value="0">-All-</option>
            <option value="1">ETD</option>
            <option value="2">ETA</option>
            <option value="3">ATD</option>
            <option value="4">ATA</option>
        </select>
        </div>
        <div class="finished-filter-field">
        <label class="finished-filter-label" for="ddlSelect">HÃNG KHAI THÁC</label>
        <select id="ddlSelect" class="disabled">
            <option value="0">-All-</option>
            <option value="1">QN</option>
            <option value="2">QT</option>
        </select>
        </div>
        <div class="finished-filter-field">
        <label class="finished-filter-label" for="ddlType">LOẠI CHUYẾN BAY</label>
        <select id="ddlType" class="disabled">
            <option value="0">-All-</option>
            <option value="1">QN</option>
            <option value="2">QT</option>
        </select>
        </div>
        <div class="finished-filter-field">
        <label class="finished-filter-label" for="ddlFir">FIR</label>
        <select id="ddlFir" class="disabled">
            <option value="0">-ALL-</option>
            <option value="1">HN</option>
            <option value="2">HCM</option>
        </select>
        </div>
        <div class="finished-filter-field finished-airport">
        <label class="finished-filter-label" for="txtFromAir">SÂN BAY</label>
        <input id="txtFromAir" data-control="checkAccess" type="text"
            placeholder="MÃ SÂN BAY" class="wid_100px" />
        </div>
        <div class="finished-filter-field finished-page-size">
        <label class="finished-filter-label" for="ddlPageSize">SỐ DÒNG</label>
        <select id="ddlPageSize" class="disabled">
            <option value="100">100</option>
            <option value="500">500</option>
            <option value="1000">1000</option>
            <option value="2000">2000</option>            
            <option value="4000">4000</option>
            <option value="6000">6000</option>
            <option value="8000">8000</option>
        </select>
        </div>
        </div>
        <div id="abcxyzd" class="finished-filter-actions">
        <button type="button" id="btnUpdateList" class="btn btn-sm btn-primary" onclick="btnUpdateList_Onclick()"><i class="fa fa-refresh"></i>UPDATE</button>
        <button type="button" id="btnDeleteByChecked" class="btn btn-sm btn-danger" onclick="btnDeleteByChecked_Onclick()"><i class="fa fa-trash"></i>DELETE</button>
        <button type="button" id="btnClearSearch" class="btn btn-sm btn-default" onclick="btnClearValue_OnClick()"><i class="fa fa-eraser"></i>CLEAR SREACH</button>
        <button type="button" id="btnAccepted" class="btn btn-sm btn-success" onclick="btnAcceptVisible_Onclick('finished')"><i class="fa fa-check"></i>ACCEPTED ALL</button>
        <button type="button" id="btnAcceptedCancel" class="btn btn-sm btn-success" onclick="btnAcceptVisible_Onclick('cancel')" style="display:none;"><i class="fa fa-check"></i>ACCEPTED ALL</button>
        <button type="button" id="btnAcceptedNew" class="btn btn-sm btn-success" onclick="btnAcceptSelected_Onclick()" title="Chỉ duyệt các chuyến bay đã tick chọn"><i class="fa fa-check-square-o"></i>ACCEPTED</button>
        <button type="button" id="btnExport" class="btn btn-sm btn-primary" onclick="openExportPopup('finished')" hidden aria-hidden="true" style="display:none !important;"><i class="fa fa-file-excel-o"></i>EXPORT EXCEL</button>
        <button type="button" id="btnExport80" class="btn btn-sm btn-primary" onclick="openExportPopup('cancel')" hidden aria-hidden="true" style="display:none !important;"><i class="fa fa-file-excel-o"></i>EXPORT EXCEL CANCEL</button>
        <button type="button" id="btnExport801" class="btn btn-sm btn-primary" onclick="ExportBravo()" hidden aria-hidden="true" style="display:none !important;"><i class="fa fa-download"></i>EXPORT BRAVO</button>
        <button type="button" id="btnSearch" class="btn btn-sm btn-primary finished-search-button" onclick="btnSearch_OnClick()"><i class="fa fa-search"></i>SREACH</button>
        <asp:Literal ID="lit" runat="server"></asp:Literal>
        </div>
    </div>

    <div id="exportPopupBackdrop" class="export-popup-backdrop" role="dialog" aria-modal="true" aria-labelledby="exportPopupTitle">
        <div class="export-popup">
            <div class="export-popup-header">
                <h4 id="exportPopupTitle"><i class="fa fa-file-excel-o"></i> CHỌN TRƯỜNG XUẤT EXCEL</h4>
                <button type="button" class="export-popup-close" onclick="closeExportPopup()" aria-label="Đóng">&times;</button>
            </div>
            <div class="export-popup-body">
                <label class="export-report-title" for="txtExportReportTitle">TIÊU ĐỀ BÁO CÁO
                    <input type="text" id="txtExportReportTitle" maxlength="200" placeholder="Nhập tiêu đề hiển thị trong file Excel" />
                </label>
                <label class="export-select-all"><input type="checkbox" id="chkExportAll" checked onchange="toggleAllExportFields(this.checked)" /> CHỌN TẤT CẢ</label>
                <div id="exportFieldGrid" class="export-field-grid"></div>
            </div>
            <div class="export-popup-footer">
                <button type="button" class="btn btn-default" onclick="closeExportPopup()">HUỶ</button>
                <button type="button" class="btn btn-primary" data-no-loading="true" onclick="executeSelectedExport()"><i class="fa fa-download"></i> EXPORT EXCEL</button>
            </div>
        </div>
    </div>

    <label class="radio-inline">
                <input id="chkKhb" checked onchange="chkKhb_CheckedChanged();" type="radio" name="optradio" />HOÀN THÀNH</label>
            <!--<label class="radio-inline">
                <input id="chkQndi" onchange="chkQndi_CheckedChanged();" type="radio" name="optradio" />QUỐC NỘI ĐI</label>
             <label class="radio-inline">
                <input id="chkQtve" onchange="chkQtve_CheckedChanged();" type="radio" name="optradio" />QUỐC TẾ VỀ</label>
             <label class="radio-inline">
                <input id="chkChot" onchange="chkChot_CheckedChanged();" type="radio" name="optradio" />CHỐT SỐ LIỆU</label>-->
            <label class="radio-inline">
                <input id="chkKhbDelete" onchange="chkKhbDelete_CheckedChanged();" type="radio" name="optradio" />CANCEL
            </label>
            <label class="radio-inline">
                <span id="totalsfinished">TỔNG SỐ : <b>0</b></span></label>
     <div id="exportid" runat="server">

    <table id="tblSource" class="table table-bordered">
        <caption>
            
        </caption>
        <thead>
            <tr style="background-color: unset" isinsertflight="true">
                
                <th>
                    <div class="action-buttons">
                    </div>
                </th>
                <th></th>
                <th>
                    <input id="txtOPER_ID" data-autocomplete="OPER" class="wid_50px" type="text" /></th>
                <th>
                    <input id="txtFLIGHTNBR" class="wid_75px" type="text" /></th>
                <th>
                    <input id="txtREGISTRATION" class="wid_70px" type="text" /></th>
                <th>
                    <input id="txtCRAFT_TYPE" data-autocomplete="CRAFT" class="wid_60px" type="text" />
                </th>
                <th>
                    <input id="txtCRAFT_ID" data-autocomplete="CRAFT" class="wid_50px" type="text" />
                </th>
                
                <th>
                    <input id="txtPURPOSE" data-autocomplete="PURPOSE" class="wid_60px" type="text" />
                </th>
                <th>
                    <input id="txtPERMTYPE" data-autocomplete="PERMTYPE" value="LD" class="wid_80px" type="text" />
                </th>
                <th>
                    <input id="txtFROM_AIRP"  class="wid_60px" type="text" />
                </th>
                <th>
                    <input id="txtTO_AIRP"  class="wid_60px" type="text" />
                </th>
                <th>
                    <input id="txtFLIGHTDATE" class="wid_85px" type="text" /></th>
                <th>
                    <input id="txtATD" class="wid_60px" type="text" /></th>
                <th>
                    <input id="txtATA" class="wid_60px" type="text" /></th>
                <th>
                    <input id="txtVIA" class="wid_60px" type="text" /></th>
                <th>
                    <input id="txtFPLVIA" class="wid_80px" type="text" /></th>
                <th>
                    <input id="txtREMARK" class="wid_80px" type="text" /></th>
               <th>
                    <input id="txtLASTUSER" class="wid_80px" type="text"  /></th>
                <th>
                    <input id="txtETD" class="wid_60px" type="text" /></th>
                <th>
                    <input id="txtETA" class="wid_60px" type="text" /></th>
                
                <th>
                    <div class="action-buttons">
                    </div>
                </th>
            </tr>

            <tr style="color: white">
                
                <th>No</th>

                <th>
                    <input type="checkbox" id="chkAll" onchange="chkAll_Onchange()" /></th>
                <th data-sort="1" onclick="sortOnclick(this);">OPER</th>
                <th data-sort="1" onclick="sortOnclick(this);">CALLSIGN</th>
                <th data-sort="1" onclick="sortOnclick(this);">REGIS</th>
                <th data-sort="1" onclick="sortOnclick(this);">R_CRAFT</th>
                <th data-sort="1" onclick="sortOnclick(this);">F_CRAFT</th>
               
                <th data-sort="1" onclick="sortOnclick(this);">PURPOSE</th>
                <th data-sort="1" onclick="sortOnclick(this);">P_TYPE</th>
                <th data-sort="1" onclick="sortOnclick(this);">FROM</th>
                <th data-sort="1" onclick="sortOnclick(this);">TO</th>
                <th data-sort="1" onclick="sortOnclick(this);">FLIGHTDATE</th>    
                <th data-sort="1" onclick="sortOnclick(this);">ATD</th>
                <th data-sort="1" onclick="sortOnclick(this);">ATA</th>                         
               
                <th data-sort="1" onclick="sortOnclick(this);">VIA</th>
                <th data-sort="1" onclick="sortOnclick(this);">FPL_VIA</th>
                <th data-sort="1" onclick="sortOnclick(this);">REMARK</th>
                <th data-sort="1" onclick="sortOnclick(this);">LAST USER</th>                              
                <th data-sort="1" onclick="sortOnclick(this);">ETD</th>
                <th data-sort="1" onclick="sortOnclick(this);">ETA</th>                
                <th></th>
            </tr>
        </thead>
        <tbody></tbody>
    </table>

    </div>
    <br />
    <!-- BEGIN finished flight history -->
    <style>
        #tblSource th:last-child, #tblSource td:last-child { width: 64px; min-width: 64px !important; }
        #tblSource .finished-flight-actions { display: inline-flex; align-items: center; gap: 8px; white-space: nowrap; }
        /* BEGIN finished review Delete visibility: History stays visible. */
        #btnDeleteByChecked,
        #tblSource [id^="btnDeleteRemark"],
        #tblSource [id^="btnDelete_"],
        #tblSource a[title="Delete"] { display: none !important; }
        /* END finished review Delete visibility. */
        .finished-flight-history-button { border: 0; padding: 2px; background: transparent; color: #337ab7; font-size: 14px; line-height: 1; cursor: pointer; }
        .finished-flight-history-button:focus { outline: 2px solid #337ab7; outline-offset: 2px; }
        #finishedFlightHistoryBackdrop { z-index: 2200; }
        .finished-flight-history-popup { width: min(1120px, 100%); }
        .finished-flight-history-popup .export-popup-body { max-height: calc(100vh - 180px); overflow: auto; }
        .finished-flight-history-table { width: 100%; min-width: 850px; margin: 10px 0 0; font-size: 12px; }
        .finished-flight-history-table th, .finished-flight-history-table td { padding: 8px 10px !important; vertical-align: top !important; text-transform: none; }
        .finished-flight-history-table th { white-space: nowrap; }
        .finished-flight-history-table .finished-flight-history-detail { min-width: 340px; white-space: pre-wrap; overflow-wrap: anywhere; text-align: left; }
    </style>
    <div id="finishedFlightHistoryBackdrop" class="export-popup-backdrop" role="dialog"
        aria-modal="true" aria-hidden="true" aria-labelledby="finishedFlightHistoryTitle"
        onclick="if (event.target === this) closeFinishedFlightHistory();">
        <div class="export-popup finished-flight-history-popup">
            <div class="export-popup-header">
                <h4 id="finishedFlightHistoryTitle">Lịch sử thay đổi chuyến bay</h4>
                <button id="finishedFlightHistoryClose" type="button" class="export-popup-close"
                    onclick="closeFinishedFlightHistory()" aria-label="Đóng">&times;</button>
            </div>
            <div class="export-popup-body">
                <div id="finishedFlightHistoryMessage" role="status" aria-live="polite"></div>
                <table class="table table-bordered finished-flight-history-table">
                    <thead><tr><th>STT</th><th>Thao tác</th><th>Callsign</th><th>Ngày bay</th>
                        <th>Người thực hiện</th><th>Thời gian</th><th>Nội dung thay đổi</th></tr></thead>
                    <tbody id="finishedFlightHistoryBody"></tbody>
                </table>
            </div>
            <div class="export-popup-footer">
                <button type="button" class="btn btn-primary btn-sm" onclick="closeFinishedFlightHistory()">Đóng</button>
            </div>
        </div>
    </div>
    <script>
        var finishedFlightHistoryRequest = null;
        var finishedFlightHistoryVersion = 0;
        var finishedFlightHistoryOpener = null;
        function finishedFlightHistoryEncode(value) {
            return String(value == null ? '' : value).replace(/[&<>"']/g, function (character) {
                return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[character];
            });
        }
        function renderFinishedFlightHistoryButton(flightId) {
            var id = String(flightId == null ? '' : flightId);
            if (!/^[1-9][0-9]*$/.test(id)) return '';
            return '<button type="button" class="finished-flight-history-button" data-flight-id="' + id
                + '" title="Xem lịch sử thay đổi" aria-label="Xem lịch sử thay đổi"'
                + ' onclick="return showFinishedFlightHistory(this)">'
                + '<i class="fa fa-history" aria-hidden="true"></i></button>';
        }
        function closeFinishedFlightHistory() {
            finishedFlightHistoryVersion++;
            if (finishedFlightHistoryRequest && finishedFlightHistoryRequest.abort) finishedFlightHistoryRequest.abort();
            finishedFlightHistoryRequest = null;
            $('#finishedFlightHistoryBackdrop').removeClass('is-open').attr('aria-hidden', 'true');
            $(document).off('keydown.finishedFlightHistory');
            if (finishedFlightHistoryOpener && document.documentElement.contains(finishedFlightHistoryOpener)) {
                finishedFlightHistoryOpener.focus();
            }
            finishedFlightHistoryOpener = null;
        }
        function showFinishedFlightHistory(button) {
            var flightId = String($(button).attr('data-flight-id') || '');
            if (!/^[1-9][0-9]*$/.test(flightId)) return false;
            var version = ++finishedFlightHistoryVersion;
            if (finishedFlightHistoryRequest && finishedFlightHistoryRequest.abort) finishedFlightHistoryRequest.abort();
            finishedFlightHistoryOpener = button;
            var callsign = $(button).closest('tr').find('[id^="txtFLIGHTNBR"]').first().val() || '';
            $('#finishedFlightHistoryTitle').text('Lịch sử thay đổi chuyến bay ' + callsign + ' (FLIGHT_ID: ' + flightId + ')');
            $('#finishedFlightHistoryBody').empty();
            $('#finishedFlightHistoryMessage').removeClass('text-danger').text('Đang tải lịch sử...');
            $('#finishedFlightHistoryBackdrop').addClass('is-open').attr('aria-hidden', 'false');
            document.getElementById('finishedFlightHistoryClose').focus();
            $(document).off('keydown.finishedFlightHistory').on('keydown.finishedFlightHistory', function (event) {
                if (event.key === 'Escape' || event.keyCode === 27) closeFinishedFlightHistory();
            });
            var _urlPath = "";
            _urlPath = "api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=ListHistoryFinishedFlight";
            finishedFlightHistoryRequest = $.ajax({
                method: 'PUT',
                url: urlApi.replace(/\/?$/, '/') + _urlPath,
                contentType: 'application/json; charset=utf-8',
                dataType: 'json',
                data: JSON.stringify({ P_FLIGHT_ID: flightId })
            }).done(function (data) {
                if (version !== finishedFlightHistoryVersion) return;
                var rows = data && data.ListValue;
                if (!data || data.Code !== '00') {
                    $('#finishedFlightHistoryMessage').addClass('text-danger')
                        .text(data && data.Message || 'Không tải được lịch sử thay đổi.');
                    return;
                }
                if (typeof rows === 'string') {
                    try { rows = JSON.parse(rows); } catch (error) { rows = false; }
                }
                if (rows == null) rows = [];
                if (!$.isArray(rows)) {
                    $('#finishedFlightHistoryMessage').addClass('text-danger').text('Dữ liệu lịch sử API trả về không hợp lệ.');
                    return;
                }
                var html = '';
                var wrongFlight = false;
                $.each(rows, function (index, row) {
                    if (!row || (String(row.FLIGHT_ID) !== flightId && String(row.OLD_FLIGHT_ID) !== flightId)) {
                        wrongFlight = true;
                        return;
                    }
                    html += '<tr><td>' + (index + 1) + '</td><td>'
                        + finishedFlightHistoryEncode(row.ACTION_TYPE === 'UPDATE' ? 'Cập nhật' : row.ACTION_TYPE)
                        + '</td><td>' + finishedFlightHistoryEncode(row.CALLSIGN)
                        + '</td><td>' + finishedFlightHistoryEncode(row.FLIGHTDATE)
                        + '</td><td>' + finishedFlightHistoryEncode(row.ACTION_USER)
                        + '</td><td>' + finishedFlightHistoryEncode(row.ACTION_DATE)
                        + '</td><td class="finished-flight-history-detail">'
                        + finishedFlightHistoryEncode(row.CHANGE_DETAIL) + '</td></tr>';
                });
                if (wrongFlight) {
                    $('#finishedFlightHistoryMessage').addClass('text-danger').text('API trả lịch sử không đúng chuyến bay.');
                    return;
                }
                $('#finishedFlightHistoryBody').html(html);
                $('#finishedFlightHistoryMessage').text(rows.length
                    ? 'Có ' + rows.length + ' lần thay đổi (mới nhất trước).'
                    : 'Chưa có lịch sử thay đổi. Lịch sử được ghi từ khi triển khai trigger.');
            }).fail(function (xhr, status) {
                if (version !== finishedFlightHistoryVersion || status === 'abort') return;
                $('#finishedFlightHistoryMessage').addClass('text-danger').text('Không tải được lịch sử thay đổi. Vui lòng kiểm tra API.');
            }).always(function () {
                if (version === finishedFlightHistoryVersion) finishedFlightHistoryRequest = null;
            });
            return false;
        }
    </script>
    <!-- END finished flight history -->
    <asp:HiddenField ID="hfGridHtml" runat="server" />
    <iframe id="txtArea1" style="display: none"></iframe>
    <script src="../Scripts/CustomDynamic.js"></script>
    <script src="../Scripts/CustomPaging.js"></script>
    <script src="../Scripts/CustumStaticdata.js"></script>
    <script src="../Scripts/tableHeadFixer.js"></script>

    <script>
        var isTarget = true;
        var qEdit = '<%= _Role.R_Edit %>';
        var qDel = '<%= _Role.R_Del %>';
        var ddlTime_ID = document.getElementById('ddlTime');
        var ddlOPer_ID = document.getElementById('ddlSelect');
        var ddlTypeFlight = document.getElementById('ddlType');       
        var ddlPageSize = document.getElementById('ddlPageSize');
        var ddlFr = document.getElementById('ddlFir');
        document.getElementById("txtFromTime").disabled = 'true';
        document.getElementById("txtToTime").disabled = 'true';
        var isSearch = false;
        var rowId = 0;
        var pageSize = parseInt(ddlPageSize.value);
        var finishedAcceptedBusy = false, finishedUpdateBusy = false, finishedReviewReadCount = 0;
        var finishedReviewRefreshing = false, finishedReviewOperation = null, finishedReviewSequence = 0;
        $('#tblSource').paging({ pageSize: pageSize });
        function Render2Table(data) {

            var kq = '';
            $('#tblSource').paging({ pageSize: pageSize });
            var idx = parseInt($('#tblSource').attr('data-pageindex'));
            //var pz = parseInt($('#tblSource').attr('data-pagesize'));
            var pz = parseInt(ddlPageSize.value);

            var khb_delete = $('#chkKhbDelete').prop('checked');
            var stt = parseInt(((idx - 1) * pz) + 1);
            if (data.ListValue == null) return '';
	    var _compare='';	
            $.each(data.ListValue, function (a, b) {
                   
		    if (_compare==b.FLIGHTNBR + b.FROM_AIRP + b.TO_AIRP)
		 	{
			
			kq += "<tr id='" + b.FLIGHT_ID + "' data-isUpdate='false'" + finishedSelectedRowAttributes(b) + " onmouseover='rowId=" + b.FLIGHT_ID + ";' onmouseout='rowId=0;'>"
                   
                    + "<td id='b_" + b.RNUM + "'>" + stt + "</td>"
                    + "<td><input type=\"checkbox\" id='chk_" + b.FLIGHT_ID + "' /></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtOPER_ID" + a + "' data-oldValue='" + returnEmpty(b.OPER_ID) + "' value='" + returnEmpty(b.OPER_ID) + "' onfocusin='binAutocomplete(this,\"OPER\")' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' maxlength='8' class='sInputCompare' id='txtFLIGHTNBR" + a + "' data-oldValue='" + returnEmpty(b.FLIGHTNBR) + "' value='" + returnEmpty(b.FLIGHTNBR) + "' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtREGISTRATION" + a + "' data-oldValue='" + returnEmpty(b.REGISTRATION) + "' value='" + returnEmpty(b.REGISTRATION) + "' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtREALCRAFT" + a + "' data-oldValue='" + returnEmpty(b.REAL_CRAFT_TYPE) + "' value='" + returnEmpty(b.REAL_CRAFT_TYPE) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtPERMCRAFT" + a + "' data-craftid='" + returnEmpty(b.CRAFT_ID) + "' data-oldValue='" + returnEmpty(b.CRAFT_TYPE) + "' value='" + returnEmpty(b.CRAFT_TYPE) + "' onfocusin='binAutocomplete(this,\"CRAFT\")' onblur='checkIsUpdate(this)'/></td>"
                    
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='1' class='sInput' id='txtPURPOSE" + a + "' data-oldValue='" + returnEmpty(b.PURPOSE) + "' onfocusin='binAutocomplete(this,\"PURPOSE\")' value='" + returnEmpty(b.PURPOSE) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtPERMTYPE" + a + "' data-oldValue='" + returnEmpty(b.PERMTYPE) + "' value='" + returnEmpty(b.PERMTYPE) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInputCompare' id='txtFROM_AIRP" + a + "' data-oldValue='" + returnEmpty(b.FROM_AIRP) + "' onfocusin='binAutocomplete(this,\"AERO\")' value='" + returnEmpty(b.FROM_AIRP) + "' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInputCompare' id='txtTO_AIRP" + a + "' data-oldValue='" + returnEmpty(b.TO_AIRP) + "' onfocusin='binAutocomplete(this,\"AERO\")' value='" + returnEmpty(b.TO_AIRP) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='1' maxlength=\"10\" class='sInput' id='txtFLIGHTDATE" + a + "' data-oldValue='" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "' value='" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtATD" + a + "' data-oldValue='" + returnEmpty(b.ATD) + "'  value='" + returnEmpty(b.ATD) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtATA" + a + "' data-oldValue='" + returnEmpty(b.ATA) + "'  value='" + returnEmpty(b.ATA) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtVIA" + a + "' data-oldValue='" + returnEmpty(b.VIA).replace(/\n/gi, '') + "' value='" + returnEmpty(b.VIA) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.VIA) + "'/></td>"                    
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtFPLVIA" + a + "' data-oldValue='" + returnEmpty(b.FPL_VIA).replace(/\n/gi, '') + "' value='" + returnEmpty(b.FPL_VIA) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.FPL_VIA) + "'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtREMARK" + a + "'  data-oldValue='" + returnEmpty(b.REMARK) + "' value='" + returnEmpty(b.REMARK) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.REMARK) + "'/></td>"
                    + "<td><input type='text' class='sInput' id='txtUSER" + a + "' value='" + returnEmpty(b.LASTUSER) + "'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='4' maxlength='6' class='sInput' id='txtETD" + a + "' data-oldValue='" + returnEmpty(b.ETD) + "'  value='" + returnEmpty(b.ETD) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtETA" + a + "' data-oldValue='" + returnEmpty(b.ETA) + "'  value='" + returnEmpty(b.ETA) + "' onblur='checkIsUpdate(this)'/></td>"
                    //+ "<td><input type='text' data-control='_updateAll' data-minlenght='1' class='sInput' id='txtPERMNBR" + a + "' data-oldValue='" + b.PERMNBR + "' value='" + b.PERMNBR + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td style=\"white-space: nowrap;\">"
                    + "<div class=\"action-buttons finished-flight-actions\">"
                    + "<i id=\"btnDeleteRemark" + b.FLIGHT_ID + "\" class=\"ace-icon fa fa-trash-o bigger-130\" onclick=\"btnDeleteOnclick(" + b.FLIGHT_ID + ");\"></i>"
                        + renderFinishedFlightHistoryButton(b.FLIGHT_ID)
                        + "</div>"
                    + "</td>"
                    + "</tr>"
			}	
		else
		{
			kq += "<tr id='" + b.FLIGHT_ID + "' data-isUpdate='false'" + finishedSelectedRowAttributes(b) + " onmouseover='rowId=" + b.FLIGHT_ID + ";' onmouseout='rowId=0;'>"
                   
                    + "<td id='b_" + b.RNUM + "'>" + stt + "</td>"
                    + "<td><input type=\"checkbox\" id='chk_" + b.FLIGHT_ID + "' /></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtOPER_ID" + a + "' data-oldValue='" + returnEmpty(b.OPER_ID) + "' value='" + returnEmpty(b.OPER_ID) + "' onfocusin='binAutocomplete(this,\"OPER\")' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' maxlength='8' class='sInput' id='txtFLIGHTNBR" + a + "' data-oldValue='" + returnEmpty(b.FLIGHTNBR) + "' value='" + returnEmpty(b.FLIGHTNBR) + "' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtREGISTRATION" + a + "' data-oldValue='" + returnEmpty(b.REGISTRATION) + "' value='" + returnEmpty(b.REGISTRATION) + "' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtREALCRAFT" + a + "' data-oldValue='" + returnEmpty(b.REAL_CRAFT_TYPE) + "' value='" + returnEmpty(b.REAL_CRAFT_TYPE) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtPERMCRAFT" + a + "' data-craftid='" + returnEmpty(b.CRAFT_ID) + "' data-oldValue='" + returnEmpty(b.CRAFT_TYPE) + "' value='" + returnEmpty(b.CRAFT_TYPE) + "' onfocusin='binAutocomplete(this,\"CRAFT\")' onblur='checkIsUpdate(this)'/></td>"
                    
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='1' class='sInput' id='txtPURPOSE" + a + "' data-oldValue='" + returnEmpty(b.PURPOSE) + "' onfocusin='binAutocomplete(this,\"PURPOSE\")' value='" + returnEmpty(b.PURPOSE) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtPERMTYPE" + a + "' data-oldValue='" + returnEmpty(b.PERMTYPE) + "' value='" + returnEmpty(b.PERMTYPE) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInput' id='txtFROM_AIRP" + a + "' data-oldValue='" + returnEmpty(b.FROM_AIRP) + "' onfocusin='binAutocomplete(this,\"AERO\")' value='" + returnEmpty(b.FROM_AIRP) + "' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInput' id='txtTO_AIRP" + a + "' data-oldValue='" + returnEmpty(b.TO_AIRP) + "' onfocusin='binAutocomplete(this,\"AERO\")' value='" + returnEmpty(b.TO_AIRP) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='1' maxlength=\"10\" class='sInput' id='txtFLIGHTDATE" + a + "' data-oldValue='" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "' value='" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtATD" + a + "' data-oldValue='" + returnEmpty(b.ATD) + "'  value='" + returnEmpty(b.ATD) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtATA" + a + "' data-oldValue='" + returnEmpty(b.ATA) + "'  value='" + returnEmpty(b.ATA) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtVIA" + a + "' data-oldValue='" + returnEmpty(b.VIA).replace(/\n/gi, '') + "' value='" + returnEmpty(b.VIA) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.VIA) + "'/></td>"                    
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtFPLVIA" + a + "' data-oldValue='" + returnEmpty(b.FPL_VIA).replace(/\n/gi, '') + "' value='" + returnEmpty(b.FPL_VIA) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.FPL_VIA) + "'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtREMARK" + a + "'  data-oldValue='" + returnEmpty(b.REMARK) + "' value='" + returnEmpty(b.REMARK) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.REMARK) + "'/></td>"
                    + "<td><input type='text' class='sInput' id='txtUSER" + a + "' value='" + returnEmpty(b.LASTUSER) + "'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='4' maxlength='6' class='sInput' id='txtETD" + a + "' data-oldValue='" + returnEmpty(b.ETD) + "'  value='" + returnEmpty(b.ETD) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtETA" + a + "' data-oldValue='" + returnEmpty(b.ETA) + "'  value='" + returnEmpty(b.ETA) + "' onblur='checkIsUpdate(this)'/></td>"
                    //+ "<td><input type='text' data-control='_updateAll' data-minlenght='1' class='sInput' id='txtPERMNBR" + a + "' data-oldValue='" + b.PERMNBR + "' value='" + b.PERMNBR + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td style=\"white-space: nowrap;\">"
                    + "<div class=\"action-buttons finished-flight-actions\">"
                    + "<i id=\"btnDeleteRemark" + b.FLIGHT_ID + "\" class=\"ace-icon fa fa-trash-o bigger-130\" onclick=\"btnDeleteOnclick(" + b.FLIGHT_ID + ");\"></i>"
                        + renderFinishedFlightHistoryButton(b.FLIGHT_ID)
                        + "</div>"
                    + "</td>"
                    + "</tr>"
			}	
 
		    _compare = b.FLIGHTNBR + b.FROM_AIRP + b.TO_AIRP;
		    
		    
                stt++;
            });
            return kq;
        }

        function RenderTable(data) {
            var kq = '';
            var idx = parseInt($('#tblSource').attr('data-pageindex'));
            var pz = parseInt(ddlPageSize.value);            
            var stt = parseInt(((idx - 1) * pz) + 1);
            if (data.ListValue == null) return '';
            $.each(data.ListValue, function (a, b) {
                kq += "<tr>"
                    + "<td>" + stt + "</td>"
                    + "<td></td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.OPER_ID) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FLIGHTNBR) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.REGISTRATION) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.REAL_CRAFT_TYPE) + "</td>"                   
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.CRAFT_TYPE) + "</td>"
                   
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.PURPOSE) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.PERMTYPE) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.FROM_AIRP) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.TO_AIRP) + "</td>"
                    + "<td style=\'text-align: center;\'>" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.ATD) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.ATA) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.VIA) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FPL_VIA) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.REMARK) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.LASTUSER) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.ETD) + "</td>"
                    + "<td style=\'text-align: center;\'>" + returnEmpty(b.ETA) + "</td>"                    
                   
                    + "<td></td>"
                    + "</tr>";
                stt++;
            });
            return kq;
        }

        function RenderTableKhDelete(data) {
            var kq = '';
            var idx = parseInt($('#tblSource').attr('data-pageindex'));
            var pz = parseInt(ddlPageSize.value);
            var khb_delete = $('#chkKhbDelete').prop('checked');
            var stt = parseInt(((idx - 1) * pz) + 1);
            if (data.ListValue == null) return '';
            $.each(data.ListValue, function (a, b) {
                kq += "<tr id='" + b.FLIGHT_ID + "' data-isUpdate='false'>"
                   
                    + "<td>" + stt + "</td>"
                    + "<td></td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.OPER_ID) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FLIGHTNBR) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.REGISTRATION) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.REAL_CRAFT_TYPE) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.CRAFT_ID) + "</td>"
                    
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.PURPOSE) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.PERMTYPE) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FROM_AIRP) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.TO_AIRP) + "</td>"
                    + "<td style=\'text-align: left;\'>" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ATD) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ATA) + "</td>"                    
                    + "<td style=\'text-align: left;\'><input type='text' data-control='_updateAll' data-minlenght='1' class='sInput' id='txtVIA" + a + "'  value='" + returnEmpty(b.VIA) + "' /></td>"
                    + "<td></td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.REMARK) + "</td>"                 
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.LASTUSER) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ETD) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ETA) + "</td>"

                   
                    + "<td></td>"
                    + "</tr>";
                stt++;
            });
            return kq;
        }



        function returnTd_Remark(val, el, a) {
            if (val != "") {
                var ax = "<div class='ABC'>";
                ax += "<input type='text' data-control='_updateAll' class='sInput' id='txtREMARK" + a + "' data-oldValue='"
                    + returnEmpty(val) + "' value='" + returnEmpty(val) + "' onblur='checkIsUpdate(this)'/>"
                    + "<span class='ABCD glyphicon glyphicon-remove' onclick=\"$('#" + el + "').val(''); $('#" + el + "').focus();\" data-toggle='tooltip' title='Delete remark' data-original-title='Delete remark' ></span>"
                    + "</div>";
                return ax;
            }
            return "<input type='text' data-control='_updateAll' class='sInput' id='txtREMARK" + a + "' data-oldValue='" + returnEmpty(val) + "' value='" + returnEmpty(val) + "' onblur='checkIsUpdate(this)'/>";
        }

        

        function LoadDataGrid_Finished() {
           
           var url = urlApi + "api/ApiExtension/ExcuteReturnInt?packageName=MAKE_FINISHED&storeName=make_finished_flights_news";
            $.ajax({
                async: false,
                method: "PUT",
                url: url,
                data: JSON.stringify({ P_STRING: 'TEST' }),
            }).always(function (data) {
                if (data.ListValue == null || data.ListValue == -1) {
                    alert('Update error!');
                } else alert('Update success!');
            })
        }
        function btnDeleteRemark_Onclick(el) {
            var isDel = false;
            var $ele = $(el);
            var $remark = $(el).closest('tr').find('[id^=txtREMARK]');
            var isDel = $ele.hasClass('fa-trash-o');
            if (isDel) {
                $remark.val('');
            }
            if ($remark.attr('data-oldvalue') != '') {

            }
        }
        function returnEmpty(val) {
            return val == null ? "" : val;
        }
        function LoadDataGrid(reviewRefresh) {
            if (finishedReviewLocked() && !(reviewRefresh === true && finishedReviewRefreshing)) {
                $('#tblSource').attr({ 'data-pageIndex': finishedReviewOperation.page, 'data-total': finishedReviewOperation.total }); return false;
            }
            var $request = $.ajax({
                method: "PUT",
                timeout: 30000,
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=FINISHED_STATUS_PKG&storeName=GET_FINISHED_FLIGHTS",
                contentType: "application/json; charset=utf-8",
                data: JSON.stringify(GetFinishedStatusSearchRequest(false)),
                beforeSend: function () {
                    $('#tblSource tbody tr').remove();
                    $('#tblSource').attr('data-total', 0);
                    preloadImg('tblSource', 'loaddingData', '25px', '25px');
                },
                complete: function () {
                    unLoadingData('loaddingData');
                    reloadCheckValid();
                    $('#tblSource').paging({
                        onClickButton: 'LoadDataGrid',
                        pageSize: pageSize,
                    });
                    $('#tblSource input[data-control="_updateAll"]').each(function (a, b) {
                        if ($(b).prop('id').indexOf('txtPERMDATE') == -1 && $(b).prop('id').indexOf('txtFLIGHTDATE') == -1)
                            $(b).ValidateTip();
                        else $(b).multiDate();
                    });
                    $("#tblSource td").click(function () {
                        $('#tblSource tbody tr').removeClass('select');
                        $('#tblSource tbody tr').eq(parseInt($(this).parent().index())).addClass('select');
                    });
                },
            }).always(function (data) {
                if (!data || !data.ListValue || data.ListValue.length === 0) {
                    $('#tblSource tbody tr').remove();
                    $('#tblSource').attr('data-total', 0);
                    $("#totalsfinished").html("Tổng số : <b>0</b>");
                    unLoadingData('loaddingData');
                    return;
                }
                $('#tblSource tbody tr').remove();
                $('#tblSource').attr('data-total', data.ListValue[0]['SUMRECORD']);
                var strAppend = Render2Table(data);
                $('#tblSource tbody').append(strAppend);
                $("#totalsfinished").html("Tổng số : <b>" + data.ListValue[0]['SUMRECORD'] + "</b>");
            });
            var reviewRequest = $request;
            finishedReviewReadCount++; syncFinishedReviewButtons();
            reviewRequest.always(function () { finishedReviewReadCount = Math.max(0, finishedReviewReadCount - 1); syncFinishedReviewButtons(); });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
            return reviewRequest;
        }

        function LoadDataGrid_Finished_QNDI() {
            if (finishedReviewLocked()) return false;

           
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/FinishedFlights/GET_FINISHED_FLIGHTS_BAY_QNOI_MOVE",
                data: GetObjectSearch(),
                beforeSend: function () {
                    $('#tblSource tbody tr').remove();
                    $('#tblSource').attr('data-total', 0);
                    preloadImg('tblSource', 'loaddingData', '25px', '25px');
                },
                complete: function () {
                    unLoadingData('loaddingData');
                    reloadCheckValid();
                    $('#tblSource').paging({
                        onClickButton: 'LoadDataGrid_Finished_QNDI',
                        pageSize: pageSize,
                    });
                    $('#tblSource input[data-control="_updateAll"]').each(function (a, b) {
                        if ($(b).prop('id').indexOf('txtPERMDATE') == -1 && $(b).prop('id').indexOf('txtFLIGHTDATE') == -1)
                            $(b).ValidateTip();
                        else $(b).multiDate();
                    });
                    $("#tblSource td").click(function () {
                        $('#tblSource tbody tr').removeClass('select');
                        $('#tblSource tbody tr').eq(parseInt($(this).parent().index())).addClass('select');
                    });
                },
            }).always(function (data) {
                if (data.ListValue == null) {
                    unLoadingData('loaddingData');
                    return;
                }
                $('#tblSource tbody tr').remove();
                $('#tblSource').attr('data-total', data.ListValue[0]['SUMRECORD']);
                var strAppend = RenderTable(data);
                $('#tblSource tbody').append(strAppend);
                $("#totalsfinished").html("Tổng số : <b>" + data.ListValue[0]['SUMRECORD'] + "</b>");
            });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
        }

        function LoadDataGrid_Finished_QTVE() {
            if (finishedReviewLocked()) return false;
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/FinishedFlights/GET_FINISHED_FLIGHTS_QTVE_MOVE",
                data: GetObjectSearch(),
                beforeSend: function () {
                    $('#tblSource tbody tr').remove();
                    $('#tblSource').attr('data-total', 0);
                    preloadImg('tblSource', 'loaddingData', '25px', '25px');
                },
                complete: function () {
                    unLoadingData('loaddingData');
                    reloadCheckValid();
                    $('#tblSource').paging({
                        onClickButton: 'LoadDataGrid_Finished_QTVE',
                        pageSize: pageSize,
                    });
                    $('#tblSource input[data-control="_updateAll"]').each(function (a, b) {
                        if ($(b).prop('id').indexOf('txtPERMDATE') == -1 && $(b).prop('id').indexOf('txtFLIGHTDATE') == -1)
                            $(b).ValidateTip();
                        else $(b).multiDate();
                    });
                    $("#tblSource td").click(function () {
                        $('#tblSource tbody tr').removeClass('select');
                        $('#tblSource tbody tr').eq(parseInt($(this).parent().index())).addClass('select');
                    });
                },
            }).always(function (data) {
                if (data.ListValue == null) {
                    unLoadingData('loaddingData');
                    return;
                }
                $('#tblSource tbody tr').remove();
                $('#tblSource').attr('data-total', data.ListValue[0]['SUMRECORD']);
                var strAppend = RenderTable(data);
                $('#tblSource tbody').append(strAppend);
                $("#totalsfinished").html("Tổng số : <b>" + data.ListValue[0]['SUMRECORD'] + "</b>");
            });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
        }

        function LoadDataGrid_Finished_CHOT_SL() {
            if (finishedReviewLocked()) return false;
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/FinishedFlights/GET_FINISHED_FLIGHTS_CHOTSL_MOVE",
                data: GetObjectSearch(),
                beforeSend: function () {
                    $('#tblSource tbody tr').remove();
                    $('#tblSource').attr('data-total', 0);
                    preloadImg('tblSource', 'loaddingData', '25px', '25px');
                },
                complete: function () {
                    unLoadingData('loaddingData');
                    reloadCheckValid();
                    $('#tblSource').paging({
                        onClickButton: 'LoadDataGrid_Finished_CHOT_SL',
                        pageSize: pageSize,
                    });
                    $('#tblSource input[data-control="_updateAll"]').each(function (a, b) {
                        if ($(b).prop('id').indexOf('txtPERMDATE') == -1 && $(b).prop('id').indexOf('txtFLIGHTDATE') == -1)
                            $(b).ValidateTip();
                        else $(b).multiDate();
                    });
                    $("#tblSource td").click(function () {
                        $('#tblSource tbody tr').removeClass('select');
                        $('#tblSource tbody tr').eq(parseInt($(this).parent().index())).addClass('select');
                    });
                },
            }).always(function (data) {
                if (data.ListValue == null) {
                    unLoadingData('loaddingData');
                    return;
                }
                $('#tblSource tbody tr').remove();
                $('#tblSource').attr('data-total', data.ListValue[0]['SUMRECORD']);
                var strAppend = RenderTable(data);
                $('#tblSource tbody').append(strAppend);
                $("#totalsfinished").html("Tổng số : <b>" + data.ListValue[0]['SUMRECORD'] + "</b>");
            });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
        }


        function LoadDataGrid_Finished_NotComplate(reviewRefresh) {
            if (finishedReviewLocked() && !(reviewRefresh === true && finishedReviewRefreshing)) {
                $('#tblSource').attr({ 'data-pageIndex': finishedReviewOperation.page, 'data-total': finishedReviewOperation.total }); return false;
            }
            var $request = $.ajax({
                method: "PUT",
                timeout: 30000,
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=CANCELED_STATUS_PKG&storeName=GET_CANCELED_FLIGHTS",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                data: JSON.stringify(GetCanceledStatusSearchRequest(false)),
                beforeSend: function () {
                    $('#tblSource tbody tr').remove();
                    $('#tblSource').attr('data-total', 0);
                    preloadImg('tblSource', 'loaddingData', '25px', '25px');
                },
                complete: function () {
                    unLoadingData('loaddingData');
                    reloadCheckValid();
                    $('#tblSource').paging({
                        onClickButton: 'LoadDataGrid_Finished_NotComplate',
                        pageSize: pageSize,
                    });
                    $('#tblSource input[data-control="_updateAll"]').each(function (a, b) {
                        if ($(b).prop('id').indexOf('txtPERMDATE') == -1 && $(b).prop('id').indexOf('txtFLIGHTDATE') == -1)
                            $(b).ValidateTip();
                        else $(b).multiDate();
                    });
                    $("#tblSource td").click(function () {
                        $('#tblSource tbody tr').removeClass('select');
                        $('#tblSource tbody tr').eq(parseInt($(this).parent().index())).addClass('select');
                    });
                },
            }).always(function (data) {
                if (!data || !data.ListValue || data.ListValue.length === 0) {
                    $('#tblSource tbody tr').remove();
                    $('#tblSource').attr('data-total', 0);
                    $("#totalsfinished").html("Tổng số : <b>0</b>");
                    unLoadingData('loaddingData');
                    return;
                }
                $('#tblSource tbody tr').remove();
                $('#tblSource').attr('data-total', data.ListValue[0]['SUMRECORD']);
                var strAppend = RenderTableKhDelete(data);
                $('#tblSource tbody').append(strAppend);
                $("#totalsfinished").html("Tổng số : <b>" + data.ListValue[0]['SUMRECORD'] + "</b>");
            });
            var reviewRequest = $request;
            finishedReviewReadCount++; syncFinishedReviewButtons();
            reviewRequest.always(function () { finishedReviewReadCount = Math.max(0, finishedReviewReadCount - 1); syncFinishedReviewButtons(); });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
            return reviewRequest;
        }




        function GetObjectSearch() {
            var _obj = {};
            if (isSearch) {
                $('#tblSource').attr('data-pageIndex', 1);
            }
            _obj['PAGESIZE'] = parseInt(ddlPageSize.value);//$('#tblSource').attr('data-pageSize');
            _obj['PAGEINDEX'] = parseInt($('#tblSource').attr('data-pageIndex') - 1);
            _obj['FLIGHTDATE'] = "";
            _obj['PERMNBR'] = '';
            _obj['REGISTRATION'] = $('#txtREGISTRATION').val();
            _obj['FROM_AIRP'] = $('#txtFROM_AIRP').val();
            _obj['TO_AIRP'] = $('#txtTO_AIRP').val();
            _obj['PURPOSE'] = $('#txtPURPOSE').val();
            _obj['VALIDHOURS'] ='';
            _obj['OPER_ID'] = $('#txtOPER_ID').val();
            _obj['PERMTYPE'] = $('#txtPERMTYPE').val();
            _obj['FLIGHT_TYPE'] = '';
            _obj['CRAFT_TYPE'] = $('#txtCRAFT_TYPE').attr('data-craftid');
            _obj['CRAFT_ID'] = $('#txtCRAFT_ID').attr('data-craftid');
            _obj['REAL_CRAFT_TYPE'] = $('#txtREALCRAFT').val();
            _obj['FLIGHTNBR'] = $('#txtFLIGHTNBR').val();
            _obj['PERMTYPE'] = $('#txtPERMTYPE').val();
            _obj['VIA'] = $('#txtVIA').val();
            _obj['FPL_VIA'] = $('#txtFPLVIA').val();
            _obj['REMARK'] = $('#txtREMARK').val();
            _obj['ETA'] = $('#txtETA').val();
            _obj['ETD'] = $('#txtETD').val();
            _obj['ATA'] = $('#txtATA').val();
            _obj['ATD'] = $('#txtATD').val();
            _obj['StartDate'] = $('#txtFromDate').val();
            _obj['FinishDate'] = $('#txtToDate').val();
            _obj['KHUNGGIO1'] = $('#txtFromTime').val();
            _obj['KHUNGGIO2'] = $('#txtToTime').val();
            _obj['WHECONDITION'] = $('#txtFLIGHTDATE').val();
            _obj['CAT_HA'] = parseInt(ddlTime_ID.value);
            _obj['TypeOper'] = parseInt(ddlOPer_ID.value);
            _obj['TypeFlight'] = parseInt(ddlTypeFlight.value);            
            _obj['FIR'] = ddlFr.value;
            _obj['SANBAYDI'] = $('#txtFromAir').val();
            _obj['SANBAYDEN'] = $('#txtFromAir').val();
            isSearch = false;
            return _obj;
        }

        function GetFinishedStatusSearchRequest(isExport) {
            if (!isExport && isSearch) {
                $('#tblSource').attr('data-pageIndex', 1);
            }

            var pageIndex = isExport
                ? 0
                : Math.max(parseInt($('#tblSource').attr('data-pageIndex'), 10) - 1, 0);
            var craftId = parseInt($('#txtCRAFT_ID').attr('data-craftid'), 10);

            var request = {
                PERMNBR: $('#txtPERMNBR').val() || '',
                REGISTRATION: $('#txtREGISTRATION').val() || '',
                FROM_AIRP: $('#txtFROM_AIRP').val() || '',
                TO_AIRP: $('#txtTO_AIRP').val() || '',
                PURPOSE: $('#txtPURPOSE').val() || '',
                VALIDHOURS: 0,
                OPER_ID: $('#txtOPER_ID').val() || '',
                PERMTYPE: $('#txtPERMTYPE').val() || '',
                FLIGHT_TYPE: '',
                CRAFT_TYPE: $('#txtCRAFT_TYPE').attr('data-craftid') || '',
                CRAFT_ID: isNaN(craftId) ? 0 : craftId,
                REAL_CRAFT_TYPE: $('#txtREALCRAFT').val() || '',
                FLIGHTNBR: $('#txtFLIGHTNBR').val() || '',
                VIA: $('#txtVIA').val() || '',
                FPL_VIA: $('#txtFPLVIA').val() || '',
                REMARK: $('#txtREMARK').val() || '',
                ETA: $('#txtETA').val() || '',
                ETD: $('#txtETD').val() || '',
                ATA: $('#txtATA').val() || '',
                ATD: $('#txtATD').val() || '',
                STARTDATE: $('#txtFromDate').val(),
                FINISHDATE: $('#txtToDate').val(),
                KHUNGGIO1: $('#txtFromTime').val() || '0000',
                KHUNGGIO2: $('#txtToTime').val() || '2359',
                WHECONDITION: $('#txtFLIGHTDATE').val() || '',
                CAT_HA: parseInt(ddlTime_ID.value, 10) || 0,
                TYPEOPER: parseInt(ddlOPer_ID.value, 10) || 0,
                TYPEFLIGHT: parseInt(ddlTypeFlight.value, 10) || 0,
                FIR: ddlFr.value || '0',
                SANBAYDI: $('#txtFromAir').val() || '',
                SANBAYDEN: $('#txtFromAir').val() || '',
                P_ISACCEPTED: 0,
                PAGESIZE: isExport ? 100000 : (parseInt(ddlPageSize.value, 10) || 100),
                PAGEINDEX: pageIndex
            };

            isSearch = false;
            return request;
        }

        function GetCanceledStatusSearchRequest(isExport) {
            if (!isExport && isSearch) {
                $('#tblSource').attr('data-pageIndex', 1);
            }

            var pageIndex = isExport
                ? 0
                : Math.max(parseInt($('#tblSource').attr('data-pageIndex'), 10) - 1, 0);
            var craftId = parseInt($('#txtCRAFT_ID').attr('data-craftid'), 10);

            var request = {
                P_PERMNBR: $('#txtPERMNBR').val() || '',
                P_OPER_ID: $('#txtOPER_ID').val() || '',
                P_PERMTYPE: $('#txtPERMTYPE').val() || '',
                P_FLIGHT_TYPE: '',
                P_PURPOSE: $('#txtPURPOSE').val() || '',
                P_CRAFT_ID: isNaN(craftId) ? 0 : craftId,
                P_CRAFT_TYPE: $('#txtCRAFT_TYPE').attr('data-craftid') || '',
                P_VALIDHOURS: 0,
                P_FLIGHTNBR: $('#txtFLIGHTNBR').val() || '',
                P_REGISTRATION: $('#txtREGISTRATION').val() || '',
                P_FROM_AIRP: $('#txtFROM_AIRP').val() || '',
                P_TO_AIRP: $('#txtTO_AIRP').val() || '',
                P_ETD: $('#txtETD').val() || '',
                P_ETA: $('#txtETA').val() || '',
                P_ATD: $('#txtATD').val() || '',
                P_ATA: $('#txtATA').val() || '',
                P_VIA: $('#txtVIA').val() || '',
                P_FPL_VIA: $('#txtFPLVIA').val() || '',
                P_REMARK: $('#txtREMARK').val() || '',
                P_KHUNGGIO1: $('#txtFromTime').val() || '0000',
                P_KHUNGGIO2: $('#txtToTime').val() || '2359',
                P_PAGESIZE: isExport ? 100000 : (parseInt(ddlPageSize.value, 10) || 100),
                P_PAGEINDEX: pageIndex,
                P_STARTDATE: $('#txtFromDate').val(),
                P_FINISHDATE: $('#txtToDate').val(),
                P_WHECONDITION: $('#txtFLIGHTDATE').val() || '',
                P_CAT_HA: parseInt(ddlTime_ID.value, 10) || 0,
                P_ISACCEPTED: 0
            };

            isSearch = false;
            return request;
        }
        function reloadCheckValid() {
            $(document).ready(function () {
                $('[data-number="true"]').keypress(validateNumber);
                $('[data-minlenght]').keyup(validateEmty1);
                $('[data-minlenght]').each(function () {
                    var el = $(this)[0];
                    var val = el.getAttribute('data-minlenght');
                    if (el.value.length < val) {
                        el.style.border = "red solid 1px";
                    }
                    else {
                        el.style.border = "0px";
                    }
                });
            });
            try {
                $('[data-CheckDate="true"]').each(function () {
                    $(this).on('blur', function () {
                        checkInputDate1($(this));
                    });
                });
            } catch (e) {

            }
        }
        function validateEmty1(event) {
            var el = $(this)[0];
            var val = el.getAttribute('data-minlenght');
            if (el.value.length < val) {
                el.style.border = "red solid 1px";
            } else { try { el.style.border = "0px"; } catch (er) { } }
        }
        function checkInputDate1(ele) {
            var $ele = $(ele);
            var v = $(ele).val();
            if (v.length < 8) {
                $ele.css('border', '1px solid red');
                $ele.val('');
                return;
            }
            if (v.length == 8)
                v = $ele.val().replace(/^(\d{2})(\d{2})(\d{4})$/, '$1/$2/$3');
            if (v.length > 10 || v.length == 9) {
                $ele.css('border', '1px solid red');
                $ele.val('');
                return;
            }
            if (v.length == 10) {
                v = v.replace(/-/g, '/');
                var d = v.replace(/^(\d{2})\/(\d{2})\/(\d{4})$/, '$1');
                var m = v.replace(/^(\d{2})\/(\d{2})\/(\d{4})$/, '$2');
                var y = v.replace(/^(\d{2})\/(\d{2})\/(\d{4})$/, '$3');
                var chk = new Date(y + '/' + m + '/' + d);
                if (chk == 'Invalid Date') {
                    $ele.css('border', '1px solid red');
                    $ele.val('');
                }
                else {
                    $ele.css('border', '');
                    $ele.val(chk.format('dd-mm-yyyy'));
                }
            }
        }

        function onmouseoverInput(id) {
            inputId = id;
        }
        function onmouseoutInput(id) {
            inputId = '';
        }
        function checkIsUpdate(id) {
            if ($(id).attr('data-isInsert') != undefined) return;
            $inputs = $(id).closest('tr').find('[data-oldValue]');
            var ci = 0;
            $.each($inputs, function (a, b) {
                switch ($(b).attr('type')) {
                    case 'text':
                        if ($(b).attr('data-oldValue').toUpperCase() != $(b).val().toUpperCase()) { ci++; };
                        break;
                    case 'checkbox':
                        if ($(b).attr('data-oldValue') != ($(b).prop('checked') ? '1' : '0')) ci++;
                        break;
                }
            })
            if (ci > 0) { $(id).closest('tr').attr('data-isUpdate', 'true'); $(id).closest('tr').addClass('success'); }
            else { $(id).closest('tr').attr('data-isUpdate', 'false'); $(id).closest('tr').removeClass('success'); }
        }
        function binAutocomplete(id, v) {
            var $id = $(id).prop('id');
            var axx = $($id).attr('data-AutoComplete');
            switch (v) {
                case "OPER":
                    $($id).autocomplete({
                        source: [listOper],
                    }).on('blur', function (e, datum) {
                        CheckListOper($(id));
                    });
                    break;
                case "CRAFT":
                    $(id).autocomplete({
                        titleKey: 'name',
                        valueKey: 'name',
                        source: [{
                            data: listCraft,
                        }],
                    }).on('selected.xdsoft', function (e, data) {
                        $($id).val(data.name);
                    }).on('blur', function (e, datum) {
                        CheckCraft($(id));
                    });
                    break;
                case "AERO":
                    $(id).autocomplete({
                        titleKey: 'AE_REM',
                        valueKey: 'AE_REM',
                        source: [{ data: listAero, }],
                    }).on('blur', function (e, datum) {
                        CheckListAero($(id));
                    });
                    break;
                case "PURPOSE":
                    $(id).autocomplete({
                        source: [listPurpose],
                    }).on('blur', function (e, datum) {
                        CheckPurpose($(id));
                    });
                    break;

            }
            $(id).focus();
        }
    </script>

    <script>
        function btnInsertFlight_Onclick() {
            var $lis = $('tr[isInsertFlight="true"]');
            if ($lis.length == 0) { alert('No Insert.'); return; };
            var c = 0;
            $.each($lis, function (a, b) {
                var _obj = {};
                _obj['FLIGHT_ID'] = '0';
                _obj['FLIGHTDATE'] = $('#txtFLIGHTDATE').val() == '' ? new Date().format('yyyy-mm-dd') : $('#txtFLIGHTDATE').val().replace(/\//gi, '-').replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1');
                _obj['FLIGHTNBR'] = $('#txtFLIGHTNBR').val();
                _obj['REGISTRATION'] = $('#txtREGISTRATION').val();
                _obj['FROM_AIRP'] = $('#txtFROM_AIRP').val();
                _obj['TO_AIRP'] = $('#txtTO_AIRP').val();
                _obj['PURPOSE'] = $('#txtPURPOSE').val();
                _obj['VALIDHOURS'] = '';
                _obj['OPER_ID'] = $('#txtOPER_ID').val();
                _obj['PERMTYPE'] = $('#txtPERMTYPE').val();
                _obj['FLIGHT_TYPE'] = '';
                _obj['CRAFT_TYPE'] = $('#txtCRAFT_TYPE').attr('data-craftid');
                _obj['CRAFT_ID'] = $('#txtCRAFT_ID').attr('data-craftid');
                _obj['REAL_CRAFT_TYPE'] = $('#txtREALCRAFT').val();
                _obj['FLIGHTNBR'] = $('#txtFLIGHTNBR').val();
                _obj['PERMTYPE'] = $('#txtPERMTYPE').val();
                _obj['VIA'] = $('#txtVIA').val();
                _obj['FPL_VIA'] = $('#txtFPLVIA').val();
                _obj['REMARK'] = $('#txtREMARK').val();
                _obj['ETA'] = $('#txtETA').val();
                _obj['ETD'] = $('#txtETD').val();
                _obj['ATA'] = $('#txtATA').val();
                _obj['ATD'] = $('#txtATD').val();
                _obj['LASTUSER'] = '<%= _user.UserName.ToString()%>';

                var $request = $.ajax({
                    async: false,
                    method: "PUT",
                    url: urlApi + "api/FinishedFlights/Insert",
                    data: _obj,
                }).always(function (data) {
                    if (data.Code != -1) c++;
                });
            });
            if (c > 0) {
                alert('Insert sussess: ' + c + '/' + $lis.length);
                btnClearValue_OnClick();
                btnSearch_OnClick();
            }


        }

        function btnInsertList_Onclick() {
            if (finishedReviewLocked() || finishedReviewReadCount > 0) return false;
            var $lis = $('tr[data-isInsert="true"]');
            if ($lis.length == 0) { alert('No Insert.'); return; };
            var d = checkValidCustomMinlenght('_updateAll');
            if (!d) return;
            var c = 0;
            $.each($lis, function (a, b) {
                var _obj = {};
                _obj['FLIGHT_ID'] = '0';               
                _obj['FLIGHTDATE'] = $($(b).find('[id^="txtFLIGHTDATE"]')[0]).val().replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1');
                _obj['FLIGHTNBR'] = $($(b).find('[id^="txtFLIGHTNBR"]')[0]).val();
                _obj['PERMTYPE'] = $($(b).find('[id^="txtPERMTYPE"]')[0]).val();
                _obj['PURPOSE'] = $($(b).find('[id^="txtPURPOSE"]')[0]).val();
                _obj['TO_AIRP'] = $($(b).find('[id^="txtTO_AIRP"]')[0]).val();
                _obj['LASTUSER'] = '<%= _user.UserName.ToString()%>';
                _obj['REGISTRATION'] = $($(b).find('[id^="txtREGISTRATION"]')[0]).val();
                _obj['REMARK'] = $($(b).find('[id^="txtREMARK"]')[0]).val();
                _obj['VALIDHOURS'] = '';
                _obj['FLIGHT_TYPE'] = '';
                _obj['CRAFT_ID'] = $($(b).find('[id^="txtPERMCRAFT"]')[0]).attr('data-craftid');
                _obj['REAL_CRAFT_TYPE'] = $($(b).find('[id^="txtREALCRAFT"]')[0]).val();
                _obj['ATA'] = $($(b).find('[id^="txtATA"]')[0]).val();
                _obj['VIA'] = $($(b).find('[id^="txtVIA"]')[0]).val();
                _obj['FPL_VIA'] = $($(b).find('[id^="txtFPLVIA"]')[0]).val();
                _obj['OPER_ID'] = $($(b).find('[id^="txtOPER_ID"]')[0]).val();
                _obj['ATD'] = $($(b).find('[id^="txtATD"]')[0]).val();
                _obj['ETA'] = $($(b).find('[id^="txtETA"]')[0]).val();
                _obj['ETD'] = $($(b).find('[id^="txtETD"]')[0]).val();
                _obj['PERMNBR'] = '';
                _obj['FROM_AIRP'] = $($(b).find('[id^="txtFROM_AIRP"]')[0]).val();

                var $request = $.ajax({
                    async: false,
                    method: "PUT",
                    url: urlApi + "api/FinishedFlights/Insert",
                    data: _obj,
                }).always(function (data) {
                    if (data.Code != -1) c++;
                });
            });
            alert('Insert sussess: ' + c + '/' + $lis.length);
            btnSearch_OnClick();
        }

        // BEGIN finished review actions: independent locks, confirmed saves and action history.
        function finishedReviewLocked() { return finishedAcceptedBusy || finishedUpdateBusy; }
        function syncFinishedReviewButtons() {
            var busy = finishedReviewLocked() || finishedReviewReadCount > 0;
            $('#btnAccepted,#btnAcceptedCancel,#btnAcceptedNew').prop('disabled', busy);
            $('#btnUpdateList').prop('disabled', busy || !$('#chkKhb').prop('checked'));
        }
        function startFinishedReviewOperation(kind, listType, ids) {
            var op = { kind: kind, listType: listType, ids: ids.slice(), saved: [], errors: [], unknown: [], unsent: [],
                affected: 0, logLines: [], locks: [], page: $('#tblSource').attr('data-pageIndex') || '1', total: $('#tblSource').attr('data-total') || '0',
                tag: 'FIN-' + Date.now() + '-' + (++finishedReviewSequence) };
            finishedReviewOperation = op;
            if (kind === 'UPDATE') finishedUpdateBusy = true; else finishedAcceptedBusy = true;
            $('#abcxyz :input,#tblSource :input,#chkKhb,#chkKhbDelete,#chkQndi,#chkQtve,#chkChot').each(function () {
                op.locks.push({ element: this, disabled: this.disabled }); this.disabled = true;
            });
            op.pager = document.getElementById('divPaging');
            if (op.pager) {
                op.pagerPointer = op.pager.style.pointerEvents; op.pagerAria = op.pager.getAttribute('aria-disabled');
                op.pager.style.pointerEvents = 'none'; op.pager.setAttribute('aria-disabled', 'true');
            }
            $('#tblSource').attr('aria-busy', 'true');
            syncFinishedReviewButtons();
            return op;
        }
        function endFinishedReviewOperation(op) {
            if (finishedReviewOperation !== op) return;
            op.locks.forEach(function (item) { item.element.disabled = item.disabled; });
            if (op.pager) {
                op.pager.style.pointerEvents = op.pagerPointer;
                if (op.pagerAria === null) op.pager.removeAttribute('aria-disabled'); else op.pager.setAttribute('aria-disabled', op.pagerAria);
            }
            finishedAcceptedBusy = false; finishedUpdateBusy = false; finishedReviewRefreshing = false;
            finishedReviewOperation = null;
            $('#tblSource').attr('aria-busy', 'false');
            syncFinishedReviewButtons();
        }
        function finishedReviewReturnNumber(data) {
            if (!data || !/^(00|0)$/.test(String(data.Code))) return null;
            var result = data.ListValue;
            if (Array.isArray(result)) result = result.length === 1 ? result[0] : null;
            if (!/^\d+$/.test(String(result))) return null;
            var number = Number(result);
            return isFinite(number) && number <= 9007199254740991 ? number : null;
        }
        function splitFinishedReviewLogNotes(notes) {
            var parts = [], part = '', bytes = 0;
            Array.from(notes).forEach(function (ch) {
                var cp = ch.codePointAt(0), size = cp < 128 ? 1 : cp < 2048 ? 2 : cp < 65536 ? 3 : 4;
                if (bytes + size > 3000) { parts.push(part); part = ''; bytes = 0; }
                part += ch; bytes += size;
            });
            if (part) parts.push(part);
            return parts;
        }
        function writeFinishedReviewAction(op, callback) {
            var status = op.unknown.length ? 'UNKNOWN' : op.errors.length || op.unsent.length ? 'PARTIAL' : 'SUCCESS';
            var notes = 'OP=' + op.tag + '; PAGE=ListFinishedFlights.aspx; RESULT=' + status
                + '; REQUESTED=' + op.ids.length + (op.kind === 'UPDATE' ? '; API_SUCCESS_ITEMS=' : '; CONFIRMED_ROWS=') + op.affected
                + '\nREQUESTED_IDS=' + op.ids.join(',') + '\nCONFIRMED_IDS=' + op.saved.join(',')
                + '\nERRORS=' + op.errors.join(' | ') + '\nUNKNOWN_IDS=' + op.unknown.join(',')
                + '\nNOT_SENT_IDS=' + op.unsent.join(',') + '\n' + op.logLines.join('\n');
            // The legacy history grid renders NOTES as HTML; keep new free-text audit entries inert.
            var safeNotes = notes.replace(/[&<]/g, function (ch) { return ch === '&' ? '&amp;' : '&lt;'; });
            var parts = splitFinishedReviewLogNotes(safeNotes), index = 0;
            var menu = /[?&]Menu_ID=(\d+)(?:&|$)/i.exec(window.location.search);
            function next() {
                if (index >= parts.length) { callback(''); return; }
                var payload = {
                    UserID: Number('<%= _user.UserID %>') || 0,
                    FullName: '<%= System.Web.HttpUtility.JavaScriptStringEncode(_user.UserName.ToString()) %>',
                    HostIP: '<%= System.Web.HttpUtility.JavaScriptStringEncode(Request.UserHostAddress ?? string.Empty) %>',
                    DateModify: new Date().toISOString(),
                    ActionsCode: op.kind + (op.listType === 'cancel' ? ' CANCELED' : ' FINISHED') + ' FLIGHTS UI',
                    News_ID: op.ids.length === 1 ? Number(op.ids[0]) : 0,
                    Notes: 'OP=' + op.tag + '; PART=' + (index + 1) + '/' + parts.length + '\n' + parts[index],
                    Menu_ID: menu ? Number(menu[1]) : 0
                };
                try {
                    $.ajax({ method: 'POST', url: urlApi + 'api/ActionHistory/CreateActionHistory',
                        contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 15000,
                        data: JSON.stringify(payload)
                    }).done(function (data) {
                        if (!data || !/^[1-9]\d*$/.test(String(data.Code))) {
                            callback('Không xác nhận được log T_ACTIONHISTORY (phần ' + (index + 1) + '/' + parts.length + ').'); return;
                        }
                        index++; next();
                    }).fail(function () { callback('Không ghi/xác nhận được log T_ACTIONHISTORY; không tự gửi lại.'); });
                } catch (error) { callback('Không gửi được log T_ACTIONHISTORY: ' + error.message); }
            }
            next();
        }
        function completeFinishedReview(op) {
            if (finishedReviewOperation !== op) return;
            writeFinishedReviewAction(op, function (logWarning) {
                var message = op.kind === 'UPDATE'
                    ? 'Đã lưu ' + op.saved.length + '/' + op.ids.length + ' chuyến bay.'
                    : 'Đã Accepted ' + op.affected + ' dòng (' + (op.listType === 'cancel' ? 'Cancel' : 'Hoàn thành') + ').';
                if (op.errors.length) message += '\nLỗi: ' + op.errors.slice(0, 8).join('\n');
                if (op.unknown.length) message += '\nChưa xác định kết quả ID: ' + op.unknown.join(',') + '. Hãy kiểm tra/tải lại trước khi thử lại; không tự gửi lại.';
                if (op.unsent.length) message += '\nChưa gửi ' + op.unsent.length + ' chuyến bay còn lại.';
                if (logWarning) message += '\n' + logWarning + ' Dữ liệu đã xác nhận lưu/Accepted không bị hoàn tác.';
                if (op.kind === 'UPDATE') { endFinishedReviewOperation(op); alert(message); return; }
                finishedReviewRefreshing = true;
                $('#tblSource').attr('data-pageIndex', 1); isSearch = true;
                var xhr;
                try { xhr = op.listType === 'cancel' ? LoadDataGrid_Finished_NotComplate(true) : LoadDataGrid(true); }
                catch (error) { message += '\nKhông tải lại được danh sách: ' + error.message; }
                if (!xhr || typeof xhr.always !== 'function') {
                    endFinishedReviewOperation(op); alert(message + '\nCần tải lại danh sách.'); return;
                }
                xhr.done(function (data) {
                    if (!data || !/^(00|0)$/.test(String(data.Code)) || !Array.isArray(data.ListValue))
                        message += '\nChưa tải lại được danh sách; bấm Search để kiểm tra.';
                }).fail(function () { message += '\nTải lại danh sách lỗi; bấm Search để kiểm tra.'; })
                    .always(function () { endFinishedReviewOperation(op); alert(message); });
            });
        }

        function parseFinishedReviewUpdateDate(value) {
            var match = /^(\d{1,2})[-/](\d{1,2})[-/](\d{4})$/.exec(String(value == null ? '' : value).trim());
            if (!match) return null;
            var day = Number(match[1]), month = Number(match[2]), year = Number(match[3]);
            var parsed = new Date(0);
            parsed.setUTCFullYear(year, month - 1, day);
            if (year < 1 || parsed.getUTCFullYear() !== year || parsed.getUTCMonth() !== month - 1 || parsed.getUTCDate() !== day) return null;
            var pad = function (n) { return ('0' + n).slice(-2); };
            return { display: pad(day) + '-' + pad(month) + '-' + match[3], api: match[3] + '/' + pad(month) + '/' + pad(day) };
        }

        function getFinishedReviewChangedInputs(row) {
            return Array.prototype.filter.call(row.querySelectorAll('[data-control="_updateAll"][data-oldValue]'), function (input) {
                var oldValue = String(input.getAttribute('data-oldValue') || '');
                var value = String(input.value == null ? '' : input.value);
                if (/^txtFLIGHTDATE\d*$/.test(input.id)) {
                    var oldDate = parseFinishedReviewUpdateDate(oldValue), newDate = parseFinishedReviewUpdateDate(value);
                    if (oldDate && newDate) return oldDate.api !== newDate.api;
                }
                return oldValue.toUpperCase() !== value.toUpperCase();
            });
        }

        function getFinishedReviewUpdateInputError(input) {
            var value = String(input.value == null ? '' : input.value);
            if (/^txtFLIGHTDATE\d*$/.test(input.id) && !parseFinishedReviewUpdateDate(value))
                return 'Ngày không hợp lệ; nhập dd-mm-yyyy hoặc dd/mm/yyyy, ví dụ 20-11-2026.';
            var min = Number(input.getAttribute('data-minlenght'));
            if (min > 0 && value.trim().length < min) return 'Cần ít nhất ' + min + ' ký tự, không được để trống.';
            var max = Number(input.getAttribute('maxlength'));
            if (max > 0 && value.length > max) return 'Tối đa ' + max + ' ký tự.';
            if (input.getAttribute('data-number') === 'true' && /[^0-9+]/.test(value)) return 'Chỉ nhập chữ số và dấu +.';
            return '';
        }

        function validateFinishedReviewUpdateRows(rows) {
            var errors = [], changedRows = [], dates = [];
            var names = {
                txtFLIGHTNBR: 'CALLSIGN', txtREGISTRATION: 'REGIS', txtREALCRAFT: 'R_CRAFT', txtPERMCRAFT: 'F_CRAFT',
                txtOPER_ID: 'OPER', txtPERMTYPE: 'P_TYPE', txtFROM_AIRP: 'FROM', txtTO_AIRP: 'TO', txtFPLVIA: 'FPL_VIA'
            };
            Array.prototype.forEach.call(rows, function (row) {
                var inputs = getFinishedReviewChangedInputs(row);
                if (!inputs.length) return;
                changedRows.push(row);
                var callInput = row.querySelector('[id^="txtFLIGHTNBR"]');
                var callSign = callInput ? String(callInput.value || callInput.getAttribute('data-oldValue') || '(trống)').trim() : '(trống)';
                if (!/^[1-9]\d*$/.test(row.id || '')) {
                    errors.push({ input: inputs[0], message: 'CALLSIGN ' + callSign + ': ID chuyến bay không hợp lệ; tải lại danh sách.' });
                    return;
                }
                inputs.forEach(function (input) {
                    var error = getFinishedReviewUpdateInputError(input);
                    var prefix = input.id.replace(/\d+$/, ''), field = names[prefix] || prefix.replace(/^txt/, '');
                    input.style.border = error ? '1px solid red' : '';
                    if (error) errors.push({ input: input, message: 'CALLSIGN ' + callSign + ' (ID=' + row.id + ') — ' + field + ': ' + error });
                    else if (/^txtFLIGHTDATE\d*$/.test(input.id)) dates.push(input);
                });
            });
            // Preflight all changed rows before sending the first request.
            if (!errors.length) dates.forEach(function (input) { input.value = parseFinishedReviewUpdateDate(input.value).display; });
            return { rows: changedRows, errors: errors };
        }

        function getFinishedReviewUpdatePlan(row) {
            var $row = $(row), field = function (name) { return String($row.find('[id^="txt' + name + '"]').first().val() || ''); };
            var date = parseFinishedReviewUpdateDate(field('FLIGHTDATE'));
            if (!date) throw new Error('ID=' + row.id + ': ngày bay không hợp lệ.');
            var payload = { FLIGHT_ID: row.id, FLIGHTDATE: date.api, FLIGHTNBR: field('FLIGHTNBR'),
                PERMTYPE: field('PERMTYPE'), PURPOSE: field('PURPOSE'), TO_AIRP: field('TO_AIRP'),
                LASTUSER: '<%= System.Web.HttpUtility.JavaScriptStringEncode(_user.UserName.ToString()) %>',
                REGISTRATION: field('REGISTRATION'), REMARK: field('REMARK'), VALIDHOURS: '', FLIGHT_TYPE: '',
                CRAFT_ID: $row.find('[id^="txtPERMCRAFT"]').first().attr('data-craftid') || '',
                REAL_CRAFT_TYPE: field('REALCRAFT'), ATA: field('ATA'), VIA: field('VIA'), FPL_VIA: field('FPLVIA'),
                OPER_ID: field('OPER_ID'), ATD: field('ATD'), ETA: field('ETA'), ETD: field('ETD'), PERMNBR: '', FROM_AIRP: field('FROM_AIRP') };
            var inputs = Array.prototype.map.call(row.querySelectorAll('[data-control="_updateAll"][data-oldValue]'), function (input) {
                return { element: input, value: input.value };
            });
            var changes = getFinishedReviewChangedInputs(row).map(function (input) {
                return input.id.replace(/\d+$/, '').replace(/^txt/, '') + ': ['
                    + input.getAttribute('data-oldValue') + '] -> [' + input.value + ']';
            });
            return { row: row, id: row.id, payload: payload, inputs: inputs, changes: changes };
        }
        function markFinishedReviewSaved(plan) {
            plan.inputs.forEach(function (item) { item.element.setAttribute('data-oldValue', item.value); });
            var dirty = getFinishedReviewChangedInputs(plan.row).length > 0;
            $(plan.row).attr('data-isUpdate', dirty ? 'true' : 'false').toggleClass('success', dirty).removeAttr('data-review-update-error');
            $(plan.row).find('[id^="txtUSER"]').val(plan.payload.LASTUSER);
        }
        function saveFinishedReviewUpdates(plans, index, op) {
            if (finishedReviewOperation !== op) return;
            if (index >= plans.length) { completeFinishedReview(op); return; }
            var plan = plans[index];
            function unknown(reason) {
                op.unknown.push(plan.id); op.unsent = plans.slice(index + 1).map(function (p) { return p.id; });
                op.logLines.push('ID=' + plan.id + '; UNKNOWN=' + reason);
                completeFinishedReview(op);
            }
            try {
                $.ajax({ method: 'PUT', url: urlApi + 'api/FinishedFlights/Update',
                    data: plan.payload, dataType: 'json', timeout: 30000
                }).done(function (data) {
                    // Existing Update API returns the procedure result in Code (oUpdate returns 1).
                    if (data && /^(00|[1-9]\d*)$/.test(String(data.Code))
                        && !(data.Value != null && /^-\d/.test(String(data.Value)))) {
                        op.saved.push(plan.id); op.affected++; markFinishedReviewSaved(plan);
                        op.logLines.push('ID=' + plan.id + '; SAVED; ' + plan.changes.join('; '));
                    } else if (data && /^-\d+$/.test(String(data.Code))) {
                        var reason = 'ID=' + plan.id + ': ' + (data.Message || 'API Code=' + data.Code);
                        op.errors.push(reason); $(plan.row).attr('data-review-update-error', reason);
                        op.logLines.push(reason);
                    } else { unknown('Phản hồi API không hợp lệ'); return; }
                    saveFinishedReviewUpdates(plans, index + 1, op);
                }).fail(function (xhr, status) { unknown(status === 'timeout' ? 'timeout' : 'HTTP ' + xhr.status); });
            } catch (error) { unknown(error.message); }
        }
        function btnUpdateList_Onclick() {
            if (finishedReviewLocked() || finishedReviewReadCount > 0) return false;
            if (!$('#chkKhb').prop('checked')) { alert('UPDATE chỉ áp dụng cho danh sách Hoàn thành.'); return false; }
            var flagged = $('#tblSource tbody tr[data-isUpdate="true"]').toArray();
            var validation = validateFinishedReviewUpdateRows(flagged);
            if (validation.errors.length) {
                validation.errors[0].input.focus();
                alert('Chưa cập nhật dữ liệu:\n' + validation.errors.slice(0, 10).map(function (e) { return e.message; }).join('\n'));
                return false;
            }
            flagged.forEach(function (row) {
                if (!getFinishedReviewChangedInputs(row).length) $(row).attr('data-isUpdate', 'false').removeClass('success');
            });
            if (!validation.rows.length) { alert('Không có thay đổi cần lưu.'); return false; }
            var plans, seen = Object.create(null);
            try {
                plans = validation.rows.map(function (row) {
                    if (seen[row.id]) throw new Error('Trùng FLIGHT_ID=' + row.id + ' trong danh sách; cần kiểm tra trước khi cập nhật.');
                    seen[row.id] = true; return getFinishedReviewUpdatePlan(row);
                });
            } catch (error) { alert(error.message); return false; }
            var op = startFinishedReviewOperation('UPDATE', 'finished', plans.map(function (p) { return p.id; }));
            saveFinishedReviewUpdates(plans, 0, op);
            return false;
        }
        function getVisibleFinishedFlightIds() {
            var ids = [], seen = Object.create(null);
            $('#tblSource tbody tr[id]').each(function () {
                var id = String(this.id || '');
                if (/^[1-9]\d*$/.test(id) && !seen[id]) { seen[id] = true; ids.push(id); }
            });
            return ids;
        }
        function splitFinishedFlightIds(ids) {
            var batches = [], current = [], length = 0;
            ids.forEach(function (id) {
                var added = id.length + (current.length ? 1 : 0);
                if (current.length && length + added > 3500) { batches.push(current); current = []; length = 0; added = id.length; }
                current.push(id); length += added;
            });
            if (current.length) batches.push(current);
            return batches;
        }
        function acceptFinishedFlightBatch(batches, index, op) {
            if (finishedReviewOperation !== op) return;
            if (index >= batches.length) { completeFinishedReview(op); return; }
            var batch = batches[index], cancel = op.listType === 'cancel';
            var packageName = cancel ? 'CANCELED_STATUS_PKG' : 'FINISHED_STATUS_PKG';
            var storeName = cancel ? 'ACCEPT_CANCELED_FLIGHTS' : 'ACCEPT_FINISHED_FLIGHTS';
            function stop(reason, uncertain) {
                if (uncertain) op.unknown = op.unknown.concat(batch);
                else op.errors.push(reason);
                op.unsent = [].concat.apply([], batches.slice(index + 1));
                op.logLines.push('BATCH=' + (index + 1) + '; ' + reason);
                completeFinishedReview(op);
            }
            try {
                $.ajax({ method: 'PUT', url: urlApi + 'api/ApiExtension/ExcuteReturnInt?packageName=' + packageName + '&storeName=' + storeName,
                    contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 30000,
                    data: JSON.stringify({ P_FLIGHT_IDS: batch.join(','),
                        P_USER: '<%= System.Web.HttpUtility.JavaScriptStringEncode(_user.UserName.ToString()) %>' })
                }).done(function (data) {
                    var affected = finishedReviewReturnNumber(data);
                    if (affected === null) {
                        stop('Accepted thất bại hoặc phản hồi không hợp lệ: ' + (data && data.Message || 'không có kết quả'), !(data && /^-\d+$/.test(String(data.ListValue))));
                        return;
                    }
                    op.affected += affected;
                    // IDs are submitted, not necessarily all changed: ISACCEPTED=0 is checked by the store.
                    if (affected === batch.length) op.saved = op.saved.concat(batch);
                    op.logLines.push('BATCH=' + (index + 1) + '; IDS=' + batch.join(',') + '; CONFIRMED_ROWS=' + affected);
                    acceptFinishedFlightBatch(batches, index + 1, op);
                }).fail(function (xhr, status) { stop(status === 'timeout' ? 'Accepted timeout' : 'Accepted HTTP ' + xhr.status, true); });
            } catch (error) { stop(error.message, true); }
        }
        function btnAcceptVisible_Onclick(listType) {
            if (finishedReviewLocked() || finishedReviewReadCount > 0) return false;
            if (listType !== 'finished' && listType !== 'cancel') return false;
            var isCancel = listType === 'cancel';
            if (!(isCancel ? $('#chkKhbDelete').prop('checked') : $('#chkKhb').prop('checked'))) {
                alert('Accepted chỉ áp dụng cho đúng danh sách Hoàn thành/Cancel đang xem.'); return false;
            }
            var dirty = $('#tblSource tbody tr[data-isUpdate="true"]').toArray().filter(function (row) {
                if (getFinishedReviewChangedInputs(row).length) return true;
                $(row).attr('data-isUpdate', 'false').removeClass('success'); return false;
            });
            if (dirty.length) { alert('Vui lòng bấm UPDATE lưu các dòng đã sửa trước khi Accepted.'); return false; }
            if ($('#tblSource tbody tr[data-isInsert="true"]').length) { alert('Còn dòng mới chưa lưu; hãy lưu hoặc bỏ dòng trước khi Accepted.'); return false; }
            var ids = getVisibleFinishedFlightIds();
            if (!ids.length) { alert('Không có chuyến bay đang hiển thị để Accepted.'); return false; }
            if (!confirm('Accepted ' + ids.length + (isCancel ? ' chuyến bay hủy' : ' chuyến bay') + ' trên trang đang hiển thị (không theo checkbox)?')) return false;
            var op = startFinishedReviewOperation('ACCEPT', listType, ids);
            acceptFinishedFlightBatch(splitFinishedFlightIds(ids), 0, op);
            return false;
        }
        // BEGIN checked-only Accepted New (physical row identity; no FLIGHT_ID fallback).
        function finishedSelectedRowAttributes(row) {
            var rid = String(row.DELETE_ROW_ID || ''), version = String(row.DELETE_ROW_VERSION || '');
            return ' data-accept-rowid="' + (/^[A-Za-z0-9+/]{18}$/.test(rid) ? rid : '') + '"'
                + ' data-accept-version="' + (/^[A-Fa-f0-9]{64}$/.test(version) ? version.toUpperCase() : '') + '"';
        }
        function acceptFinishedSelectedRows(plans, index, op) {
            if (finishedReviewOperation !== op) return;
            if (index >= plans.length) { completeFinishedReview(op); return; }
            var plan = plans[index];
            function unknown(reason) {
                op.unknown.push(plan.id);
                op.unsent = plans.slice(index + 1).map(function (p) { return p.id; });
                op.logLines.push('ROW_ID=' + plan.rid + '; UNKNOWN; ' + reason);
                completeFinishedReview(op);
            }
            try {
                $.ajax({ method: 'PUT',
                    url: urlApi + 'api/ApiExtension/ExcuteReturnInt?packageName=FINISHED_SELECTION_PKG&storeName=AcceptSelectedByRowid',
                    contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 30000,
                    data: JSON.stringify({ P_ROW_ID: plan.rid, P_ROW_VERSION: plan.version, P_FLIGHT_ID: plan.id,
                        P_USER: '<%= System.Web.HttpUtility.JavaScriptStringEncode(_user.UserName.ToString()) %>',
                        P_USER_ID: String(Number('<%= _user.UserID %>') || 0),
                        P_HOSTIP: '<%= System.Web.HttpUtility.JavaScriptStringEncode(Request.UserHostAddress ?? string.Empty) %>',
                        P_MENU_ID: String((/[?&]Menu_ID=(\d+)(?:&|$)/i.exec(window.location.search) || [0, 0])[1]) })
                }).done(function (data) {
                    var value = finishedReviewReturnNumber(data);
                    if (value === 1) {
                        op.affected++; op.saved.push(plan.id);
                        op.logLines.push('ROW_ID=' + plan.rid + '; ID=' + plan.id + '; ACCEPTED=1');
                    } else if (value === 0 || (data && /^(00|0)$/.test(String(data.Code)) && /^-[234]$/.test(String(data.ListValue)))) {
                        var reason = value === 0 ? 'Dòng đã thay đổi/đã duyệt/không còn tồn tại.'
                            : String(data.ListValue) === '-4' ? 'Dòng đang bị khóa.'
                            : 'Không duyệt được dòng; Oracle đã hoàn tác thao tác này (code ' + data.ListValue + ').';
                        op.errors.push('ROW_ID=' + plan.rid + '; ' + reason);
                        op.logLines.push('ROW_ID=' + plan.rid + '; NOT_ACCEPTED; ' + reason);
                    } else { unknown('API không xác nhận kết quả; không tự gửi lại.'); return; }
                    acceptFinishedSelectedRows(plans, index + 1, op);
                }).fail(function (xhr, state) { unknown(state === 'timeout' ? 'timeout' : 'HTTP ' + xhr.status); });
            } catch (error) { unknown(error.message); }
        }
        function btnAcceptSelected_Onclick() {
            if (finishedReviewLocked() || finishedReviewReadCount > 0) return false;
            if (!$('#chkKhb').prop('checked')) { alert('Accepted New chỉ áp dụng danh sách Hoàn thành.'); return false; }
            var rows = $('#tblSource tbody > tr').toArray();
            var selected = rows.filter(function (row) { return $(row).children('td').eq(1).find('input[type="checkbox"]:checked').length > 0; });
            if (!selected.length) { alert('Vui lòng tick chọn chuyến bay cần Accepted New.'); return false; }
            // Do not lose unrelated unsaved edits when the shared completion flow reloads the table.
            if (rows.some(function (row) { return $(row).attr('data-isInsert') === 'true' || getFinishedReviewChangedInputs(row).length > 0; })) {
                alert('Có dữ liệu chưa lưu. Hãy lưu hoặc tải lại danh sách trước khi Accepted New.'); return false;
            }
            var plans = [], seen = Object.create(null);
            for (var i = 0; i < selected.length; i++) {
                var row = selected[i], rid = row.getAttribute('data-accept-rowid') || '', version = row.getAttribute('data-accept-version') || '';
                if (!/^[1-9]\d*$/.test(row.id) || !/^[A-Za-z0-9+/]{18}$/.test(rid) || !/^[A-Fa-f0-9]{64}$/.test(version) || seen[rid]) {
                    alert('Thiếu hoặc trùng định danh/snapshot của dòng được chọn. Cần triển khai SQL Accepted New và tải lại danh sách; không duyệt theo FLIGHT_ID để tránh nhầm dòng.'); return false;
                }
                seen[rid] = true;
                plans.push({ id: row.id, rid: rid, version: version.toUpperCase() });
            }
            if (!confirm('Accepted New: chỉ duyệt ' + plans.length + ' chuyến bay đã tick chọn trên trang này?')) return false;
            var op = startFinishedReviewOperation('ACCEPT_SELECTED', 'finished', plans.map(function (p) { return p.id; }));
            op.logLines.push('SCOPE=CHECKED_ONLY; ROW_IDS=' + plans.map(function (p) { return p.rid; }).join(','));
            acceptFinishedSelectedRows(plans, 0, op);
            return false;
        }
        // END checked-only Accepted New.
        // END finished review actions.

        function btnMakeFinished_Onclick() {
            if (finishedReviewLocked()) return false;
            var result = confirm("Do you want move data to finished fly?");
            if (result) {
                var $request = $.ajax({
                    async: false,
                    method: "Put",
                    url: urlApi + "api/FinishedFlights/Make_Finished",
                }).always(function (data) {
                    if (data.Code != -1) {                        
                        alert('Sussess!');
                        btnSearch_OnClick();
                    } else alert('Error!');
                });
            }
        }


        function btnDeleteOnclick(id) {
            if (finishedReviewLocked()) return false;
            var result = confirm("Do you want delete?");
            if (result) {
                var $request = $.ajax({
                    async: false,
                    method: "DELETE",
                    url: urlApi + "api/FinishedFlights/Delete/" + id,
                }).always(function (data) {
                    if (data.Code != -1) {
                        $('#' + id).remove();
                        alert('Delete sussess!');
                        btnSearch_OnClick();
                    } else alert('Delete error!');
                });
            }
        }



        function UpdateMoveDateQNDi() {
            var result = confirm("Do you want move date?");
            if (result) {
                var $request = $.ajax({
                    async: false,
                    method: "PUT",
                    url: urlApi + "api/FinishedFlights/UpdateMoveQNDI",
                    data: GetObjectSearch(),
                }).always(function (data) {
                    if (data.Code != -1) {
                        btnSearch_OnClick();
                    } else alert('Move date error!');
                });
            }
        }
        function UpdateMoveDateQTVE() {
            var result = confirm("Do you want move date?");
            if (result) {
                var $request = $.ajax({
                    async: false,
                    method: "PUT",
                    url: urlApi + "api/FinishedFlights/UpdateMoveQTVE",
                    data: GetObjectSearch(),
                }).always(function (data) {
                    if (data.Code != -1) {                        
                        btnSearch_OnClick();
                    } else alert('Move date error!');
                });
            }
        }
	function ExportBravo()
        {
           
            var result = confirm("Do you want move data to Bravo?");
            if (result) {
                var $request = $.ajax({
                    async: false,
                    method: "PUT",
                    url:  urlApi + "api/ApiExtension/ExcuteReturnInt?packageName=MAKE_FINISHED&storeName=sp_CoppyBravo",
                    data: JSON.stringify({ P_DATE: $('#txtFromDate').val(), P_EDATE: $('#txtToDate').val() }),
                }).always(function (data) {
                    if (data.ListValue == null || data.ListValue == -1) {
                        alert('Move error!');
                    } else alert('Move success!');
                })
            }
        
        }
        function UpdateMoveDateCHOT() {
            var result = confirm("Do you want move date?");
            if (result) {
                var $request = $.ajax({
                    async: false,
                    method: "PUT",
                    url: urlApi + "api/FinishedFlights/UpdateMoveCHOTSL",
                    data: GetObjectSearch(),
                }).always(function (data) {
                    if (data.Code != -1) {                        
                        btnSearch_OnClick();
                    } else alert('Move date error!');
                });
            }
        }

        function chkKhb_CheckedChanged() {
            if (finishedReviewLocked()) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function chkKhbDelete_CheckedChanged() {
            if (finishedReviewLocked()) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function chkQndi_CheckedChanged() {
            if (finishedReviewLocked()) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function chkQtve_CheckedChanged() {
            if (finishedReviewLocked()) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function chkChot_CheckedChanged() {
            if (finishedReviewLocked()) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function btnSearch_OnClick() {
            btnSearch_Full();
        }

        function btnSearch_Full() {
            if (finishedReviewLocked()) { syncFinishedReviewButtons(); return false; }
            var khb = $('#chkKhb').prop('checked');
            var khb_delete = $('#chkKhbDelete').prop('checked');
            var khb_qndi = $('#chkQndi').prop('checked');
            var khb_qtve = $('#chkQtve').prop('checked');
            var khb_chot = $('#chkChot').prop('checked');

            $('#btnAccepted').toggle(khb).prop('disabled', finishedReviewReadCount > 0);
            $('#btnAcceptedCancel').toggle(khb_delete).prop('disabled', finishedReviewReadCount > 0);
            $('#btnAcceptedNew').toggle(khb).prop('disabled', finishedReviewReadCount > 0);

            if (khb) {$('#btnExport80').attr('disabled', 'disabled'); $('#btnInsertList').removeAttr('disabled'); $('#btnUpdateList').removeAttr('disabled'); $('#btnDeleteByChecked').removeAttr('disabled'); $('#btnExport').removeAttr('disabled'); $('#btnMove').attr('disabled', 'disabled'); $('#ddlTime').removeAttr('disabled'); $('#ddlSelect').removeAttr('disabled'); $('#ddlType').removeAttr('disabled'); $('#ddlFir').removeAttr('disabled'); btnSearch(); }
            if (khb_delete) { $('#btnExport80').removeAttr('disabled', 'disabled');$('#btnUpdateList').attr('disabled', 'disabled'); $('#btnDeleteByChecked').attr('disabled', 'disabled'); $('#btnInsertList').attr('disabled', 'disabled'); $('#ddlSelect').attr('disabled', 'disabled'); $('#ddlType').attr('disabled', 'disabled'); $('#ddlTime').attr('disabled', 'disabled'); $('#btnExport').attr('disabled', 'disabled'); $('#btnMove').removeAttr('disabled'); LoadDataGrid_Finished_NotComplate(); }
            if (khb_qndi) { $('#btnExport80').attr('disabled', 'disabled');$('#btnUpdateList').attr('disabled', 'disabled'); $('#btnDeleteByChecked').attr('disabled', 'disabled'); $('#btnInsertList').attr('disabled', 'disabled'); $('#ddlSelect').attr('disabled', 'disabled'); $('#ddlType').attr('disabled', 'disabled'); $('#ddlTime').attr('disabled', 'disabled'); $('#btnExport').attr('disabled', 'disabled'); $('#btnMove').removeAttr('disabled'); LoadDataGrid_Finished_QNDI(); }
            if (khb_qtve) { $('#btnExport80').attr('disabled', 'disabled');$('#btnUpdateList').attr('disabled', 'disabled'); $('#btnDeleteByChecked').attr('disabled', 'disabled'); $('#btnInsertList').attr('disabled', 'disabled'); $('#ddlSelect').attr('disabled', 'disabled'); $('#ddlType').attr('disabled', 'disabled'); $('#ddlTime').attr('disabled', 'disabled'); $('#btnExport').attr('disabled', 'disabled'); $('#btnMove').removeAttr('disabled'); LoadDataGrid_Finished_QTVE(); }
            if (khb_chot) { $('#btnExport80').attr('disabled', 'disabled');$('#btnUpdateList').attr('disabled', 'disabled'); $('#btnDeleteByChecked').attr('disabled', 'disabled'); $('#btnInsertList').attr('disabled', 'disabled'); $('#ddlSelect').attr('disabled', 'disabled'); $('#ddlType').attr('disabled', 'disabled'); $('#ddlTime').attr('disabled', 'disabled'); $('#btnExport').attr('disabled', 'disabled'); $('#btnMove').removeAttr('disabled'); LoadDataGrid_Finished_CHOT_SL(); }
        }
        function btnSearch() {
            if (finishedReviewLocked()) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            isSearch = true;
            LoadDataGrid();

        }

        function btnClearValue_OnClick() {
            if (finishedReviewLocked()) return false;
            $('#txtFLIGHTNBR').val('');
            $('#txtREGISTRATION').val('');
            $('#txtFROM_AIRP').val('');
            $('#txtTO_AIRP').val('');
            $('#txtETD').val('');
            $('#txtETA').val('');
            $('#txtDATE_OLD').val('');
            $('#txtFLIGHTDATE').val('');
            $('#txtATD').val('');
            $('#txtATA').val('');
            $('#txtPERMTYPE').val('');
            $('#txtOPER_ID').val('');
            $('#txtCRAFT_ID').val('');
            $('#txtCRAFT_TYPE').val('');
            $('#txtPURPOSE').val('');
            $('#txtLASTUSER').val('');
            $('#txtVIA').val('');
            $('#txtREMARK').val('');
            $('#txtFPL_VIA').val('');
            ddlTime_ID.selectedIndex = 0;
            ddlOPer_ID.selectedIndex = 0;
            ddlTypeFlight.selectedIndex = 0;
            ddlPageSize.selectedIndex = 0;
            document.getElementById("txtFromTime").disabled = 'true';
            document.getElementById("txtToTime").disabled = 'true';
            document.getElementById("txtFromTime").value = '0000';
            document.getElementById("txtToTime").value = '2359';
            document.getElementById("txtFromAir").value = '';
        }
        function ddlTime_Change() {
            if (document.getElementById("ddlTime").value != "0") {
                document.getElementById("txtFromTime").disabled = '';
                document.getElementById("txtToTime").disabled = '';
            } else {
                document.getElementById("txtFromTime").disabled = 'true';
                document.getElementById("txtToTime").disabled = 'true';
                document.getElementById("txtFromTime").value = '0000';
                document.getElementById("txtToTime").value = '2359';
            }
        }

        function btnMove_OnClick() {            
            var khb_qndi = $('#chkQndi').prop('checked');
            var khb_qtve = $('#chkQtve').prop('checked');
            var khb_chot = $('#chkChot').prop('checked');
                       
            if (khb_qndi) { UpdateMoveDateQNDi(); }
            if (khb_qtve) { UpdateMoveDateQTVE(); }
            if (khb_chot) { UpdateMoveDateCHOT(); }
        }

        function btnMove_OnClick() {

        }

       
    </script>


    <script>
        (function ($) {
            var $cssStyle = $('<style id="checktipCssstyle">'
                        + '.ABC{ position: relative; display: inline-block;}'
                        + '.ABCD {position: absolute; top: 0px; right: 3px; color: red; font-size: 12px; z-index: 1; white-space: nowrap; height: 10px; width: 10px; tabindex="-1" }'
                        + '</style>');
            if ($('#checktipCssstyle')[0] == undefined)
                $('body').append($cssStyle);
            function preIns(that) {
                var createTip = function (ele) {

                    var $ele = $(ele),
                        _hasDiv = $ele.parent().hasClass('ABC'),
                        _hasSpan = $ele.next().hasClass('ABCD'),
                        isNumber = false, isDate = false, isMinlength = false, isMaxlength = false;
                    var $div = _hasDiv ? $ele.parent() : $('<div class="ABC">');
                    var $span = _hasSpan ? $ele.next() : $('<span class="ABCD glyphicon glyphicon-remove">');
                    if ($ele.attr('data-contenttip') != undefined) {
                        $span.attr('data-toggle', 'tooltip');
                        $span.attr('title', $ele.attr('data-contenttip'));
                        $span.tooltip();
                    } else $span.attr('title', '');
                    if (!_hasDiv) { $ele.wrap($div); $ele.focus(); }
                    if (!_hasSpan) { $ele.after($span); $ele.focus(); }
                }
                var removeTip = function (ele) {
                    if ($(ele).next().hasClass('ABCD')) {
                        $(ele).next().remove();
                        $(ele).focus();
                    }

                }
                $(that).keyup(function (e) {
                    var $ele = $(that);
                    $ele.attr('data-contenttip', 'format dd,dd....,ddmmyy');
                    if (e.keyCode == 13) {
                        var _new = [],
                            c = 0,
                            v = $ele.val().toUpperCase();
                        v = v.replace(/JAN/gi, '01');
                        v = v.replace(/FEB/gi, '02');
                        v = v.replace(/MAR/gi, '03');
                        v = v.replace(/APR/gi, '04');
                        v = v.replace(/MAY/gi, '05');
                        v = v.replace(/JUN/gi, '06');
                        v = v.replace(/JUL/gi, '07');
                        v = v.replace(/AUG/gi, '08');
                        v = v.replace(/SEP/gi, '09');
                        v = v.replace(/OCT/gi, '10');
                        v = v.replace(/NOV/gi, '11');
                        v = v.replace(/DEC/gi, '12');
                        $ele.val(v);
                        var ds = $ele.val().trim().split(',');
                        $(ds).each(function (a, b) {
                            if (b.length == 8) {
                                b = b.replace(/^(\d{2})(\d{2})(\d{4})$/, '$1-$2-$3');
                                if (!isValidDate(b)) {
                                    c = 1;
                                } else
                                    _new.push(b);
                            }
                            else if (b.length == 6) {
                                b = b.replace(/^(\d{2})(\d{2})(\d{2})$/, '$1-$2-20$3');
                                if (!isValidDate(b)) {
                                    c = 1;
                                } else
                                    _new.push(b);
                            }
                            else if (b.length == 2) {
                                var chuan = ds[ds.findIndex(item => item.length == 6 && ds.findIndex(x=>x == item) > a)];
                                var mmyy = chuan.substring(2, 6);
                                b = (b + mmyy).replace(/^(\d{2})(\d{2})(\d{2})$/, '$1-$2-20$3');
                                if (!isValidDate(b)) {
                                    c = 1;
                                } else
                                    _new.push(b);
                            }
                            else if (b.length == 10) {
                                if (!isValidDate(b)) {
                                    c = 1;
                                }
                                else _new.push(b);
                            }
                            else {
                                c = 1;
                            }
                        });
                        if (c == 0) {
                            $ele.val('');
                            $(_new).each(function () {
                                $ele.val($ele.val() + this + ',');
                            })
                            $ele.val($ele.val().substring(0, $ele.val().length - 1));
                            $(this).attr('data-contenttip', '');
                            $ele.css({ 'color': '' })
                            removeTip($ele);
                        } else {
                            $ele.attr('data-contenttip', 'format dd,dd....,ddmmyy');
                            $ele.css({ 'color': 'red' });
                            createTip($ele);

                        }
                    }
                })
                $(that).bind('blur', function () {
                    var $ele = $(that);
                    var _new = [],
                            c = 0,
                            v = $ele.val().toUpperCase();
                    v = v.replace(/JAN/gi, '01');
                    v = v.replace(/FEB/gi, '02');
                    v = v.replace(/MAR/gi, '03');
                    v = v.replace(/APR/gi, '04');
                    v = v.replace(/MAY/gi, '05');
                    v = v.replace(/JUN/gi, '06');
                    v = v.replace(/JUL/gi, '07');
                    v = v.replace(/AUG/gi, '08');
                    v = v.replace(/SEP/gi, '09');
                    v = v.replace(/OCT/gi, '10');
                    v = v.replace(/NOV/gi, '11');
                    v = v.replace(/DEC/gi, '12');
                    $ele.val(v);
                    var ds = $ele.val().trim().split(',');
                    $(ds).each(function (a, b) {
                        if (b.length == 8) {
                            b = b.replace(/^(\d{2})(\d{2})(\d{4})$/, '$1-$2-$3');
                            if (!isValidDate(b)) {
                                c = 1;
                            } else
                                _new.push(b);
                        }
                        else if (b.length == 6) {
                            b = b.replace(/^(\d{2})(\d{2})(\d{2})$/, '$1-$2-20$3');
                            if (!isValidDate(b)) {
                                c = 1;
                            } else
                                _new.push(b);
                        }
                        else if (b.length == 2) {
                            var chuan = ds[ds.findIndex(item => item.length == 6 && ds.findIndex(x=>x == item) > a)];
                            var mmyy = chuan.substring(2, 6);
                            b = (b + mmyy).replace(/^(\d{2})(\d{2})(\d{2})$/, '$1-$2-20$3');
                            if (!isValidDate(b)) {
                                c = 1;
                            } else
                                _new.push(b);
                        }
                        else if (b.length == 10) {
                            if (!isValidDate(b)) {
                                c = 1;
                            }
                            else _new.push(b);
                        }
                        else {
                            c = 1;
                        }
                    });
                    if (c == 0) {
                        $ele.val('');
                        $(_new).each(function () {
                            $ele.val($ele.val() + this + ',');
                        })
                        $ele.val($ele.val().substring(0, $ele.val().length - 1));
                        $(this).attr('data-contenttip', '');
                        $ele.css({ 'color': '' })
                        removeTip($ele);
                    } else {
                        $ele.attr('data-contenttip', 'format dd,dd....,ddmmyy');
                        $ele.css({ 'color': 'red' });
                        //$ele.focus();
                    }
                })
            }
            $.fn.multiDate = function () {
                if ($('#checktipCssstyle')[0] == undefined)
                    $('body').append($cssStyle);
                $(this).attr('data-contenttip', 'format dd,dd....,ddmmyy');
                preIns(this);
            };
        }(jQuery));

    </script>
    <script>
        window.onkeydown = function (e) {
            var charCode = (e.which) ? e.which : e.keyCode;
            if (finishedReviewLocked() && (charCode === 118 || charCode === 46)) { e.preventDefault(); return false; }
            var c = $('#tblSource tr').length;
            if (rowId == 0 && charCode == 46) {
                return;
            }

            // len 38 xuong 40
            if (charCode == 38 && isTarget) {
                try {
                    var e = $(document.activeElement);
                    $('#tblSource tbody tr').removeClass('select');
                    $(e).closest('tr').prev().addClass('select');
                    $($($(e).closest('tr').prev()).find('td')[$(e).closest('td').index()]).find('input')[0].focus();
                } catch (x) { }
            }
            if (charCode == 40 && isTarget) {
                try {
                    var e = $(document.activeElement);
                    $('#tblSource tbody tr').removeClass('select');
                    $(e).closest('tr').next().addClass('select');
                    $($($(e).closest('tr').next()).find('td')[$(e).closest('td').index()]).find('input')[0].focus();
                } catch (x) { }
            }
            if (charCode == 118) {

                _tr = "<tr id='_" + c + "' data-isInsert='true' onmouseover=\"rowId=$(this).prop('id');\" onmouseout='rowId=0;' style='background-color:darkkhaki;'>"

                    
                    + "<td id='b_" + c + "'>" + (c - 1) + "</td>"
                    + "<td><input type=\"checkbox\" id='chk_" + c + "' /></td>"

                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtOPER_ID" + c + "' value='' onfocusin='binAutocomplete(this,\"OPER\")' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' maxlength='8' class='sInput' style='background-color:darkkhaki;' id='txtFLIGHTNBR" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtREGISTRATION" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtREALCRAFT" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtPERMCRAFT" + c + "' data-craftid='0' value='' onfocusin='binAutocomplete(this,\"CRAFT\")' onblur='checkIsUpdate(this)'/></td>"
                    
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='1' class='sInput' style='background-color:darkkhaki;' id='txtPURPOSE" + c + "' onfocusin='binAutocomplete(this,\"PURPOSE\")' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtPERMTYPE" + c + "'  value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInput' style='background-color:darkkhaki;' id='txtFROM_AIRP" + c + "' value='' onfocusin='binAutocomplete(this,\"AERO\")' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInput' style='background-color:darkkhaki;' id='txtTO_AIRP" + c + "' value='' onfocusin='binAutocomplete(this,\"AERO\")' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='1' maxlength=\"10\" data-CheckDate='true' class='sInput' style='background-color:darkkhaki;' id='txtFLIGHTDATE" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtATD" + c + "' value=''   onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtATA" + c + "' value=''   onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtVIA" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtFPLVIA" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtREMARK" + c + "'  value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtLASTUSER" + c + "'  value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='4' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtETD" + c + "' value=''  onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtETA" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    
                    + "<td style=\"white-space: nowrap;background-color:darkkhaki;\">"
                    + "<div class=\"action-buttons\">"
                    + "<a data-toggle=\"tooltip\" title=\"Delete\">"
                    + "<i id=\"btnDelete_" + c + "\" class=\"ace-icon fa fa-trash-o bigger-130\" onclick=\"var ax = confirm('Do you want delete?'); if(ax){$('#_" + c + "').remove();}\"></i></a>"
                    + "<a data-toggle=\"tooltip\" onclick=\"btnInsertList_Onclick();\" title=\"Insert\"><i class=\"glyphicon glyphicon glyphicon-plus\"></i></a>"
                    + "</div>"
                    + "</td>"
                    + "</tr>"


                if ($('#tblSource tbody tr').length == 0) {
                    $('#tblSource tbody').append(_tr);
                    $('#tblSource input[data-control="_updateAll"]').each(function (a, b) {
                        $(b).mouseover(function () {
                            onmouseoverInput(b.id)
                        });
                        $(b).mouseout(function () {
                            onmouseoutInput(b.id)
                        });
                        $(b).ValidateTip();
                    })
                    $('#_' + c + ' input')[0].focus();
                    return;
                }
                if (rowId == 0) {
                    alert('Please select row!');
                    return;
                }
                var $trCurrent = $('#' + rowId),
                    $tr = $(_tr);
                $tr.removeClass('success')
                $tr.addClass('rowCreate');
                $tr.removeAttr('data-isupdate');
                $tr.prop('id', '_' + c);
                $tr.attr('onmouseover', 'rowId=$(this).prop(\'id\')');
                $('#' + rowId + ' input[type!=hidden][tabindex!=-1]').each(function (v, n) {
                    $($tr).find('[id^=' + $(n).prop('id').replace(/[0-9]\abc/gi, '') + ']').val($(n).val());
                });
                $.each($tr.find('input[data-oldValue]'), function () {
                    $(this).removeAttr('data-oldValue');
                });


                $tr.attr('data-isInsert', 'true');
                $($tr.find('td')[0]).text('');
                var $input1 = $($trCurrent).find('input[tabindex!=-1][type!=hidden]');
                var $input2 = $($tr).find('input[tabindex!=-1][type!=hidden]');
                for (var i = 0; i < $input2.length; i++) {
                    
                        $($input2[i]).val($($input1[i]).val());
                        $($input2[i]).prop('checked', $($input1[i]).prop('checked'));
                        $($input2[i]).attr('data-craftid', $($input1[i]).attr('data-craftid'));
                    
                }

                $trCurrent.after($tr);
                $($($tr).find('input[type!=hidden][tabindex!=-1]')).each(function () {
                    $(this).prop('id', $(this).prop('id').replace(/[0-9]\abc/gi, '') + $('#tblSource tr').length + 'abc');
                    $(this).removeAttr('onblur')
                })

                $($tr).find('input')[0].focus();
                $('#tblSource input[data-control="_updateAll"]').each(function (a, b) {
                    $(b).mouseover(function () {
                        onmouseoverInput(b.id)
                    });
                    $(b).mouseout(function () {
                        onmouseoutInput(b.id)
                    });
                    $(b).ValidateTip();
                })
            }

            //reloadAutoComplete();
        }

    </script>
    <script>
        $('#txtFromDate').val(dateFormat(new Date().setDate(new Date().getDate() - 1), 'dd-mm-yyyy'));
        $('#txtFromDate').multiDate();
        $('#txtToDate').val(dateFormat(new Date().setDate(new Date().getDate() - 1), 'dd-mm-yyyy'));
        $('#txtToDate').multiDate();
        (function () {
            function toIso(value) {
                var parts = (value || '').split('-');
                return parts.length === 3 ? parts[2] + '-' + parts[1] + '-' + parts[0] : '';
            }
            function toDisplay(value) {
                var parts = (value || '').split('-');
                return parts.length === 3 ? parts[2] + '-' + parts[1] + '-' + parts[0] : '';
            }
            $('#txtFromDatePicker').val(toIso($('#txtFromDate').val()));
            $('#txtToDatePicker').val(toIso($('#txtToDate').val()));
            $('#txtFromDatePicker').on('change', function () { $('#txtFromDate').val(toDisplay(this.value)); });
            $('#txtToDatePicker').on('change', function () { $('#txtToDate').val(toDisplay(this.value)); });
        }());
        $('#txtDATE_OLD').multiDate();
        $('#txtFLIGHTDATE').multiDate();
        $('#btnMove').attr('disabled', 'disabled');
        LoadDataGrid();
    </script>
    <script>
        function sortOnclick(ele) {

            var s = parseInt($(ele).attr('data-sort'));
            s *= -1;
            $(ele).attr('data-sort', s);
            var span = s == '1' ? '<p class="glyphicon glyphicon-triangle-bottom"></p>'
    : '<p class="glyphicon glyphicon-triangle-top"></p>';
            $('#tblSource TR').eq(1).find('p').remove();
            $(ele).append(span);

            var n = $(ele).prevAll().length;
            sortTable(s, n);
            myOrder();
        }
        function sortTable(f, n) {
            var rows = $('#tblSource tbody  tr').get();
            rows.sort(function (a, b) {
                var A = getVal(a);
                var B = getVal(b);
                if (A < B) {
                    return -1 * f;
                }
                if (A > B) {
                    return 1 * f;
                }
                return 0;
            });
            function getVal(elm) {
                var v = $(elm).children('td').eq(n).find('input').val().toUpperCase();
                if ($.isNumeric(v)) {
                    v = parseInt(v, 10);
                }
                return v;
            }

            $.each(rows, function (index, row) {
                $('#tblSource').children('tbody').append(row);
            });
        }
    </script>
    <script>
        function chkAll_Onchange() {
            $('#tblSource tbody td input[type="checkbox"]').prop('checked', $('#chkAll').prop('checked'));
        }
        function btnDeleteByChecked_Onclick() {
            if (finishedReviewLocked()) return false;
            $('#tblSource tbody td input[type="checkbox"]:checked').each(function (a, b) {
                var idDelete = $(b).prop('id').split('_')[1];
                var $request = $.ajax({
                    async: false,
                    method: "DELETE",
                    url: urlApi + "api/FinishedFlights/Delete/" + idDelete,
                }).always(function (data) {
                    if (data.Code != -1) {
                    }
                });
            })
            btnSearch_OnClick();
        }
       

    </script>
    <script type="text/javascript">
        var exportMode = 'finished';
        var exportReportTitle = '';
        var exportFields = [
            'No', 'OPER', 'CALLSIGN', 'REGIS', 'R_CRAFT', 'F_CRAFT', 'PURPOSE',
            'P_TYPE', 'FROM', 'TO', 'FLIGHTDATE', 'ATD', 'ATA', 'VIA', 'FPL_VIA',
            'REMARK', 'LASTUSER', 'ETD', 'ETA'
        ];

        function initializeExportFields() {
            var grid = document.getElementById('exportFieldGrid');
            if (!grid || grid.children.length) return;
            var html = '';
            for (var i = 0; i < exportFields.length; i++) {
                html += '<label><input type="checkbox" class="export-field-checkbox" data-column-index="' + i + '" checked onchange="syncExportAllCheckbox()" />' + exportFields[i] + '</label>';
            }
            grid.innerHTML = html;
        }

        function openExportPopup(mode) {
            exportMode = mode || 'finished';
            initializeExportFields();
            document.getElementById('exportPopupBackdrop').classList.add('is-open');
        }

        function closeExportPopup() {
            document.getElementById('exportPopupBackdrop').classList.remove('is-open');
        }

        function toggleAllExportFields(checked) {
            var fields = document.querySelectorAll('.export-field-checkbox');
            for (var i = 0; i < fields.length; i++) fields[i].checked = checked;
        }

        function syncExportAllCheckbox() {
            var fields = document.querySelectorAll('.export-field-checkbox');
            var selected = document.querySelectorAll('.export-field-checkbox:checked');
            document.getElementById('chkExportAll').checked = fields.length === selected.length;
        }

        function executeSelectedExport() {
            if (!document.querySelector('.export-field-checkbox:checked')) {
                alert('Vui lòng chọn ít nhất một trường để xuất Excel.');
                return;
            }
            exportReportTitle = document.getElementById('txtExportReportTitle').value.replace(/^\s+|\s+$/g, '');
            closeExportPopup();
            // Nút popup tự quản lý loading để listener toàn cục không can thiệp sự kiện export.
            if (window.ATFMLoading) window.ATFMLoading.show('Đang chuẩn bị file Excel...');
            if (exportMode === 'cancel') LoadDataGrid_ExportCancel();
            else LoadDataGrid_Export();
        }

        function filterExportColumns(html) {
            var selected = {};
            var fields = document.querySelectorAll('.export-field-checkbox:checked');
            for (var i = 0; i < fields.length; i++) selected[parseInt(fields[i].getAttribute('data-column-index'), 10)] = true;

            var container = document.createElement('div');
            container.innerHTML = html;
            var rows = container.querySelectorAll('tr');
            for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
                var cells = rows[rowIndex].children;
                for (var cellIndex = cells.length - 1; cellIndex >= 0; cellIndex--) {
                    if (!selected[cellIndex]) rows[rowIndex].removeChild(cells[cellIndex]);
                }
            }
            if (exportReportTitle) {
                var table = container.querySelector('table');
                var header = table ? table.querySelector('thead') : null;
                if (header) {
                    var titleRow = document.createElement('tr');
                    var titleCell = document.createElement('th');
                    titleCell.colSpan = fields.length;
                    titleCell.style.cssText = 'text-align:center;font-size:16pt;font-weight:bold;padding:10px;';
                    titleCell.appendChild(document.createTextNode(exportReportTitle));
                    titleRow.appendChild(titleCell);
                    header.insertBefore(titleRow, header.firstChild);
                }
            }
            return container.innerHTML;
        }

        function GetObjectSearchExport() {
            var _obj = {};
            if (isSearch) {
                $('#tblSource').attr('data-pageIndex', 1);
            }
            _obj['PAGESIZE'] = parseInt(100000);//$('#tblSource').attr('data-pageSize');
            _obj['PAGEINDEX'] = parseInt($('#tblSource').attr('data-pageIndex') - 1);
            _obj['FLIGHTDATE'] = "";
            _obj['PERMNBR'] = $('#txtPERMNBR').val();
            _obj['REGISTRATION'] = $('#txtREGISTRATION').val();
            _obj['FROM_AIRP'] = $('#txtFROM_AIRP').val();
            _obj['TO_AIRP'] = $('#txtTO_AIRP').val();
            _obj['PURPOSE'] = $('#txtPURPOSE').val();
            _obj['VALIDHOURS'] = '';
            _obj['OPER_ID'] = $('#txtOPER_ID').val();
            _obj['PERMTYPE'] = $('#txtPERMTYPE').val();
            _obj['FLIGHT_TYPE'] = '';
            _obj['CRAFT_TYPE'] = $('#txtCRAFT_TYPE').attr('data-craftid');
            _obj['CRAFT_ID'] = $('#txtCRAFT_ID').attr('data-craftid');
            _obj['REAL_CRAFT_TYPE'] = $('#txtREALCRAFT').val();
            _obj['FLIGHTNBR'] = $('#txtFLIGHTNBR').val();
            _obj['PERMTYPE'] = $('#txtPERMTYPE').val();
            _obj['VIA'] = $('#txtVIA').val();
            _obj['FPL_VIA'] = $('#txtFPLVIA').val();
            _obj['REMARK'] = $('#txtREMARK').val();
            _obj['ETA'] = $('#txtETA').val();
            _obj['ETD'] = $('#txtETD').val();
            _obj['ATA'] = $('#txtATA').val();
            _obj['ATD'] = $('#txtATD').val();
            _obj['StartDate'] = $('#txtFromDate').val();
            _obj['FinishDate'] = $('#txtToDate').val();
            _obj['KHUNGGIO1'] = $('#txtFromTime').val();
            _obj['KHUNGGIO2'] = $('#txtToTime').val();
            _obj['WHECONDITION'] = $('#txtFLIGHTDATE').val();
            _obj['CAT_HA'] = parseInt(ddlTime_ID.value);
            _obj['TypeOper'] = parseInt(ddlOPer_ID.value);
            _obj['TypeFlight'] = parseInt(ddlTypeFlight.value);
            _obj['FIR'] = ddlFr.value;
            _obj['SANBAYDI'] = $('#txtFromAir').val();
            _obj['SANBAYDEN'] = $('#txtFromAir').val();
            isSearch = false;
            return _obj;
        }
        function generate_excel(html) {           
            
            //OK
            exportExel(html);
            
        }
                
        function exportExel(_html) {                  
            
            var dt = new Date();
            var day = dt.getDate();
            var month = dt.getMonth() + 1;
            var year = dt.getFullYear();
            var hour = dt.getHours();
            var mins = dt.getMinutes();
            var postfix = day + "." + month + "." + year + "_" + hour + "." + mins;

            var textToSave = '\ufeff' + _html;
            var textToSaveAsBlob = new Blob([textToSave], { type: "application/vnd.ms-excel;charset=utf-8" });
            var textToSaveAsURL = window.URL.createObjectURL(textToSaveAsBlob);
            var fileNameToSaveAs = 'exported_finished_flight_' + postfix + '.xls';
            var downloadLink = document.createElement("a");
            downloadLink.download = fileNameToSaveAs;
            downloadLink.innerHTML = "Download File";
            downloadLink.href = textToSaveAsURL;
            downloadLink.onclick = destroyClickedElement;
            downloadLink.style.display = "none";
            document.body.appendChild(downloadLink);
            // Đã tạo xong file và sắp mở hộp thoại lưu của trình duyệt, không giữ loading nữa.
            if (window.ATFMLoading) window.ATFMLoading.forceHide();
            downloadLink.click();           

        }
        function destroyClickedElement(event) {
            document.body.removeChild(event.target);
        }
        function RenderTableKhExport(data) {
            var kq = '';
            var idx = parseInt($('#tblSource').attr('data-pageindex'));
            var pz = parseInt(ddlPageSize.value);
            var stt = parseInt(((idx - 1) * pz) + 1);
            if (data.ListValue == null) return '';
            $.each(data.ListValue, function (a, b) {
                kq += "<tr>"
                    + "<td>" + stt + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.OPER_ID) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FLIGHTNBR) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.REGISTRATION) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.REAL_CRAFT_TYPE) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.CRAFT_TYPE) + "</td>"                    
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.PURPOSE) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.PERMTYPE) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FROM_AIRP) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.TO_AIRP) + "</td>"
                    // Ép Excel coi ngày là text để không tự đổi ngày theo thiết lập vùng của máy.
                    + "<td style=\'text-align: left; mso-number-format:\"\\@\";\'>" + new Date(b.FLIGHTDATE).format('dd/mm/yyyy') + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ATD) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ATA) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.VIA) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FPL_VIA) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.REMARK) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.LASTUSER) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ETD) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ETA) + "</td>"
                   
                    + "</tr>";
                stt++;
            });
            return kq;
        }
		
		 function LoadDataGrid_ExportCancel() {
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=CANCELED_STATUS_PKG&storeName=GET_CANCELED_FLIGHTS",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                data: JSON.stringify(GetCanceledStatusSearchRequest(true)),
                beforeSend: function () {
                },
                complete: function () {
                    unLoadingData('loaddingData');
                },
            }).always(function (data) {
                if (data.ListValue == null) {
                    unLoadingData('loaddingData');
                    return;
                }

                var strAppend = RenderTableKhExport(data);

                var strHtml = "<table id='tblSourceExport' class='table table-bordered'>";
                strHtml += "<thead style='color: red'>"
                        + "<tr>"
                        + "<th>No</th>"
                        + "<th>OPER</th>"
                        + "<th>CALLSIGN</th>"
                        + "<th>REGIS</th>"
                        + "<th>R_CRAFT</th>"
                        + "<th>F_CRAFT</th>"
                        + "<th>PURPOSE</th>"
                        + "<th>P_TYPE</th>"
                        + "<th>FROM</th>"
                        + "<th>TO</th>"
                        + "<th>FLIGHTDATE</th>"
                        + "<th>ATD</th>"
                        + "<th>ATA</th>"
                        + "<th>VIA</th>"
                        + "<th>FPL_VIA</th>"
                        + "<th>REMARK</th>"
                        + "<th>LASTUSER</th>"
                        + "<th>ETD</th>"
                        + "<th>ETA</th>"
                        + "</tr>"
                        + "</thead>"
                        + strAppend
                        + "<tbody>"
                        + "</tbody>"
                        + "</table>";


                generate_excel(filterExportColumns(strHtml));


            });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
        }
		
        function LoadDataGrid_Export() {
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=FINISHED_STATUS_PKG&storeName=GET_FINISHED_FLIGHTS",
                contentType: "application/json; charset=utf-8",
                data: JSON.stringify(GetFinishedStatusSearchRequest(true)),
                beforeSend: function () {
                },
                complete: function () {
                    unLoadingData('loaddingData');
                },
            }).always(function (data) {
                if (data.ListValue == null) {
                    unLoadingData('loaddingData');
                    return;
                }

                var strAppend = RenderTableKhExport(data);

                var strHtml = "<table id='tblSourceExport' class='table table-bordered'>";
                strHtml += "<thead style='color: red'>"
                        + "<tr>"
                        + "<th>No</th>"
                        + "<th>OPER</th>"                        
                        + "<th>CALLSIGN</th>"
                        + "<th>REGIS</th>"                       
                        + "<th>R_CRAFT</th>"
                        + "<th>F_CRAFT</th>"
                        + "<th>PURPOSE</th>"
                        + "<th>P_TYPE</th>"
                        + "<th>FROM</th>"
                        + "<th>TO</th>"
                        + "<th>FLIGHTDATE</th>"                        
                        + "<th>ATD</th>"
                        + "<th>ATA</th>"                       
                        + "<th>VIA</th>"
                        + "<th>FPL_VIA</th>"
                        + "<th>REMARK</th>"
                        + "<th>LASTUSER</th>"
                        + "<th>ETD</th>"
                        + "<th>ETA</th>"
                        + "</tr>"
                        + "</thead>"
                        + strAppend
                        + "<tbody>"
                        + "</tbody>"
                        + "</table>";


                generate_excel(filterExportColumns(strHtml));
                

            });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
        }

        function myOrder() {
            
            var x = document.getElementById("tblSource").rows.length;            
            var idx = parseInt($('#tblSource').attr('data-pageindex'));
            var pz = parseInt(ddlPageSize.value);
            var stt = parseInt(((idx - 1) * pz) + 1);
            var i;
            for (i = 2; i < x; i++)
            {
                var x2 = document.getElementById("tblSource").rows[i].cells;
                x2[0].innerHTML = stt;
                stt++;
            }            
        }

        

    </script>


</asp:Content>
