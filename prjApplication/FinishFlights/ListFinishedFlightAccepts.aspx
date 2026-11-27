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
        .tblSource {
            overflow: auto;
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
            font-size: clamp(8px, .65vw, 11px);
        }

        #tblSource th, #tblSource td {
            min-width: 0 !important;
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        #tblSource input[type="text"] {
            width: 100% !important;
            min-width: 0 !important;
            padding: 2px 1px;
            font-size: inherit;
            text-overflow: ellipsis;
        }

        /* No + checkbox + cột thao tác: rất hẹp. */
        #tblSource th:nth-child(1), #tblSource td:nth-child(1) { width: 2.5%; }
        #tblSource th:nth-child(2), #tblSource td:nth-child(2) { width: 2.5%; }
        #tblSource th:nth-child(21), #tblSource td:nth-child(21) { width: 3%; }
        /* Cột ít ký tự (mã, giờ): thu hẹp. */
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
        /* Cột ngày: vừa đủ hiện dd-mm-yyyy. */
        #tblSource th:nth-child(12), #tblSource td:nth-child(12) { width: 6%; }
        /* Cột nội dung dài. */
        #tblSource th:nth-child(15), #tblSource td:nth-child(15),
        #tblSource th:nth-child(16), #tblSource td:nth-child(16),
        #tblSource th:nth-child(17), #tblSource td:nth-child(17) { width: 6.5%; }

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
        .advanced-update-popup { width: min(520px, 100%); }
        .advanced-update-field { display: block; margin-bottom: 15px; color: #315a77; font-size: 12px; font-weight: 700; text-transform: none; }
        .advanced-update-field select, .advanced-update-field input { display: block; width: 100%; height: 38px; margin-top: 6px; padding: 7px 10px; border: 1px solid #b9d0de; border-radius: 4px; color: #1c3d54; background: #fff; font-weight: 400; text-transform: none; }
        .advanced-update-note { margin: 0; color: #6a7d89; font-size: 12px; line-height: 1.45; text-transform: none; }
        .advanced-search-popup { width: min(760px, 100%); }
        .advanced-search-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px 16px; }
        .advanced-search-field { display: block; margin-bottom: 4px; color: #315a77; font-size: 12px; font-weight: 700; text-transform: none; }
        .advanced-search-field textarea { display: block; width: 100%; min-height: 88px; margin-top: 6px; padding: 9px 10px; resize: vertical; border: 1px solid #b9d0de; border-radius: 4px; color: #1c3d54; background: #fff; font-weight: 400; line-height: 1.45; text-transform: uppercase; }
        @media (max-width: 600px) { .advanced-search-grid { grid-template-columns: 1fr; } }

        .bravo-compare-backdrop { position: fixed; inset: 0; z-index: 2100; display: flex; align-items: center; justify-content: center; padding: 18px; background: rgba(12,30,50,.58); }
        .bravo-compare-backdrop[hidden] { display: none; }
        .bravo-compare-popup { width: min(1180px, 100%); max-height: calc(100vh - 36px); overflow: hidden; border-radius: 10px; background: #fff; box-shadow: 0 18px 50px rgba(0,0,0,.3); }
        .bravo-compare-header { display: flex; align-items: center; justify-content: space-between; padding: 14px 18px; border-bottom: 1px solid #dbe5ec; background: linear-gradient(100deg,#e7f4fd,#f8fcff); color: #155f94; }
        .bravo-compare-header h4 { margin: 0; font-weight: 700; }
        .bravo-compare-close { border: 0; background: transparent; color: #667; font-size: 24px; line-height: 1; }
        .bravo-compare-body { max-height: calc(100vh - 110px); overflow: auto; padding: 18px; }
        .bravo-compare-fields { display: grid; grid-template-columns: minmax(300px,1fr) minmax(330px,1.15fr); gap: 16px; align-items: end; }
        .bravo-compare-fields label, .bravo-compare-fields legend { color: #315a77; font-size: 12px; font-weight: 700; text-transform: none; }
        .bravo-compare-fields select { display: block; width: 100%; height: 38px; margin-top: 6px; padding: 0 10px; border: 1px solid #b9d0de; border-radius: 4px; background: #fff; color: #23465a; text-transform: none; }
        .bravo-compare-fields fieldset { min-height: 65px; margin: 0; padding: 8px 12px 6px; border: 1px solid #d4e2ea; border-radius: 5px; }
        .bravo-compare-fields fieldset label { display: inline-flex; align-items: center; margin: 7px 16px 0 0; font-weight: 500; }
        .bravo-compare-fields fieldset input { margin: 0 5px 0 0; }
        #btnBravoCompareRun { margin-top: 16px; }
        .bravo-compare-message { display: inline-block; margin-left: 12px; color: #587382; font-size: 12px; }
        .bravo-compare-table-wrap { margin-top: 16px; overflow: auto; border: 1px solid #dbe5ec; }
        .bravo-compare-table { margin: 0; min-width: 920px; font-size: 12px; }
        .bravo-compare-table thead th { background: #eaf4f9; color: #315a77; white-space: nowrap; }
        .bravo-compare-table td, .bravo-compare-table th { padding: 8px 10px; vertical-align: middle; }
        @media (max-width: 720px) { .bravo-compare-fields { grid-template-columns: 1fr; } .bravo-compare-body { padding: 12px; } }

        @media (max-width: 767px) {
            .export-field-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }
            #tblSource { font-size: 7px; }
            #tblSource input[type="text"] { padding-left: 0; padding-right: 0; }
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
        #tblSource tbody tr.select input {
            background-color: darkseagreen;
        }

        #tblSource tbody tr.select {
            background-color: darkseagreen;
        }
    </style>
    <style>
        /* Đồng bộ bố cục bộ lọc với ListFinishedFlights.aspx. */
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

        @media (max-width: 767px) {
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
        #tblSource {
            width: 100% !important;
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
        #tblSource > thead {
            position: sticky !important;
            top: 0;
            z-index: 40;
            background: #fffffff1;
            box-shadow: 0 2px 0 rgba(31, 105, 154, .18);
        }
        /* #tblSource > thead > tr:first-child > th {
            position: static !important;
            height: 38px;
            z-index: 30;
            background: #f5f5f5 !important;
            background-clip: padding-box !important;
            border-radius: 0 !important;
        }
        #tblSource > thead > tr:nth-child(2) > th {
            position: static !important;
            height: 35px;
            background: #337fb5 !important;
            z-index: 29;
            color: white;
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
            text-align: center;
        }
        #tblSource tbody td { height: 34px; }
        @media (max-width: 767px) {
            #abcxyz > input, #abcxyz > select { max-width: 100%; }
            #abcxyzd .btn { flex: 1 1 145px; }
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
        <button type="button" id="btnUpdateAdv" class="btn btn-sm btn-primary" onclick="openAdvancedUpdatePopup()"><i class="fa fa-pencil-square-o"></i>UPDATE ADV</button>
        <button type="button" id="btnDeleteByChecked" class="btn btn-sm btn-danger" onclick="btnDeleteByChecked_Onclick()"><i class="fa fa-trash"></i>DELETE</button>
        <button type="button" id="btnClearSearch" class="btn btn-sm btn-default" onclick="btnClearValue_OnClick()"><i class="fa fa-eraser"></i>CLEAR SREACH</button>
        <button type="button" id="btnExport" class="btn btn-sm btn-primary" onclick="openExportPopup('finished')"><i class="fa fa-file-excel-o"></i>EXP EXCEL</button>
        <button type="button" id="btnExport80" class="btn btn-sm btn-primary" onclick="openExportPopup('cancel')"><i class="fa fa-file-excel-o"></i>EXP EXCEL CANCEL</button>
        <button type="button" id="btnExport801" class="btn btn-sm btn-primary" onclick="ExportBravo()"><i class="fa fa-download"></i>EXP BRAVO</button>
        <button type="button" id="btnBravoCompare" class="btn btn-sm btn-primary" onclick="openBravoComparePopup()"><i class="fa fa-balance-scale"></i>Đ/C BRAVO</button>
        <button type="button" id="btnSearchAdv" class="btn btn-sm btn-primary" onclick="openAdvancedSearchPopup()"><i class="fa fa-search-plus"></i>SEARCH ADV</button>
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
                <button type="button" class="btn btn-primary" onclick="executeSelectedExport()"><i class="fa fa-download"></i> EXPORT EXCEL</button>
            </div>
        </div>
    </div>
    <div id="advancedSearchBackdrop" class="export-popup-backdrop" role="dialog" aria-modal="true" aria-labelledby="advancedSearchTitle">
        <div class="export-popup advanced-search-popup">
            <div class="export-popup-header">
                <h4 id="advancedSearchTitle"><i class="fa fa-search-plus"></i> SEARCH ADV</h4>
                <button type="button" class="export-popup-close" onclick="closeAdvancedSearchPopup()" aria-label="Dong">&times;</button>
            </div>
            <div class="export-popup-body">
                <div class="advanced-search-grid">
                    <label class="advanced-search-field" for="txtAdvancedOperList">OPER
                        <textarea id="txtAdvancedOperList" maxlength="3500" placeholder="HVN, VJC, VNA"></textarea>
                    </label>
                    <label class="advanced-search-field" for="txtAdvancedFromList">FROM
                        <textarea id="txtAdvancedFromList" maxlength="3500" placeholder="VVNB, VVTS"></textarea>
                    </label>
                    <label class="advanced-search-field" for="txtAdvancedToList">TO
                        <textarea id="txtAdvancedToList" maxlength="3500" placeholder="VVNB, VVTS"></textarea>
                    </label>
                    <label class="advanced-search-field" for="txtAdvancedViaList">VIA
                        <textarea id="txtAdvancedViaList" maxlength="3500" placeholder="Q1, M771"></textarea>
                    </label>
                    <label class="advanced-search-field" for="txtAdvancedPurposeList">PURPOSE
                        <textarea id="txtAdvancedPurposeList" maxlength="3500" placeholder="PAX, CARGO"></textarea>
                    </label>
                </div>
                <p class="advanced-update-note">Nhập nhiều giá trị, phân cách bằng dấu phẩy, chấm phẩy hoặc xuống dòng. Danh sách thay điều kiện thường ở cùng trường; các điều kiện khác trên màn hình vẫn được áp dụng.</p>
            </div>
            <div class="export-popup-footer">
                <button type="button" class="btn btn-default" onclick="closeAdvancedSearchPopup()">HUY</button>
                <button type="button" class="btn btn-primary" onclick="runAdvancedSearch()"><i class="fa fa-search"></i> TIM KIEM</button>
            </div>
        </div>
    </div>
    <div id="advancedUpdateBackdrop" class="export-popup-backdrop" role="dialog" aria-modal="true" aria-labelledby="advancedUpdateTitle">
        <div class="export-popup advanced-update-popup">
            <div class="export-popup-header">
                <h4 id="advancedUpdateTitle"><i class="fa fa-pencil-square-o"></i> CẬP NHẬT NÂNG CAO</h4>
                <button type="button" class="export-popup-close" onclick="closeAdvancedUpdatePopup()" aria-label="Đóng">&times;</button>
            </div>
            <div class="export-popup-body">
                <label class="advanced-update-field" for="ddlAdvancedUpdateField">THÔNG TIN CẦN CẬP NHẬT
                    <select id="ddlAdvancedUpdateField">
                        <option value="OPER_ID">OPER</option>
                        <option value="FLIGHTNBR">CALLSIGN</option>
                        <option value="REGISTRATION">REGIS</option>
                        <option value="REAL_CRAFT_TYPE">R_CRAFT</option>
                        <option value="CRAFT_ID">F_CRAFT (CRAFT ID)</option>
                        <option value="PURPOSE">PURPOSE</option>
                        <option value="PERMTYPE">P_TYPE</option>
                        <option value="FROM_AIRP">FROM</option>
                        <option value="TO_AIRP">TO</option>
                        <option value="FLIGHTDATE">FLIGHTDATE</option>
                        <option value="ATD">ATD</option>
                        <option value="ATA">ATA</option>
                        <option value="VIA">VIA</option>
                        <option value="FPL_VIA">FPL_VIA</option>
                        <option value="REMARK">REMARK</option>
                        <option value="ETD">ETD</option>
                        <option value="ETA">ETA</option>
                    </select>
                </label>
                <label class="advanced-update-field" for="txtAdvancedUpdateValue">GIÁ TRỊ MỚI
                    <input id="txtAdvancedUpdateValue" type="text" maxlength="1000" autocomplete="off" />
                </label>
                <p class="advanced-update-note">Áp dụng cùng một giá trị cho các chuyến bay đã chọn. F_CRAFT nhập CRAFT ID dạng số.</p>
            </div>
            <div class="export-popup-footer">
                <button type="button" class="btn btn-default" onclick="closeAdvancedUpdatePopup()">HUỶ</button>
                <button type="button" id="btnAdvancedUpdateSave" class="btn btn-primary" onclick="saveAdvancedUpdate()"><i class="fa fa-save"></i> SAVE</button>
            </div>
        </div>
    </div>
    <div id="bravoCompareBackdrop" class="bravo-compare-backdrop" role="dialog" aria-modal="true" aria-labelledby="bravoCompareTitle" hidden>
        <div class="bravo-compare-popup">
            <div class="bravo-compare-header"><h4 id="bravoCompareTitle"><i class="fa fa-balance-scale"></i> ĐỐI CHIẾU BRAVO</h4><button type="button" class="bravo-compare-close" onclick="closeBravoComparePopup()" aria-label="Đóng">&times;</button></div>
            <div class="bravo-compare-body">
                <div class="bravo-compare-fields"><label>Đối chiếu sản lượng<select id="bravoCompareType"><option value="QN_QN">Hãng quốc nội bay quốc nội (VV - VV)</option><option value="QN_QT">Hãng quốc nội bay quốc tế (VV - #VV)</option><option value="QT_QN">Hãng quốc tế bay quốc nội (#VV - VV)</option><option value="QT_QT">Hãng quốc tế bay quốc tế (#VV - #VV)</option></select></label><fieldset><legend>Miền</legend><label><input type="radio" name="bravoRegion" value="MB" checked /> Miền Bắc</label><label><input type="radio" name="bravoRegion" value="MT" /> Miền Trung</label><label><input type="radio" name="bravoRegion" value="MN" /> Miền Nam</label></fieldset></div>
                <button type="button" id="btnBravoCompareRun" class="btn btn-primary" onclick="runBravoComparison()"><i class="fa fa-search"></i> Đối chiếu kết quả</button><div id="bravoCompareMessage" class="bravo-compare-message" role="status"></div>
                <div class="bravo-compare-table-wrap"><table class="table table-bordered bravo-compare-table"><thead><tr><th>STT</th><th>Hãng</th><th>Sân bay cất cánh</th><th>Sân bay hạ cánh</th><th>Ngày bay</th><th>Số hiệu chuyến bay</th><th>Số lượng Oracle</th><th>Số lượng Bravo</th></tr></thead><tbody id="bravoCompareBody"><tr><td colspan="8" class="text-center">Chọn bộ lọc và nhấn đối chiếu kết quả.</td></tr></tbody></table></div>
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
        .finished-flight-history-button { border: 0; padding: 2px; background: transparent; color: #337ab7; font-size: 14px; line-height: 1; cursor: pointer; }
        .finished-flight-history-button:focus { outline: 2px solid #337ab7; outline-offset: 2px; }
        .finished-flight-actions .finished-accepted-delete-button { border:0; background:transparent; color:#d44; padding:0; line-height:1; vertical-align:middle; }
        .finished-flight-actions .finished-accepted-delete-button:disabled { opacity:.35; cursor:not-allowed; }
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
			
			kq += "<tr id='" + b.FLIGHT_ID + "' data-isUpdate='false' onmouseover='rowId=" + b.FLIGHT_ID + ";' onmouseout='rowId=0;'>"
                   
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
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' id='txtATD" + a + "' data-oldValue='" + returnEmpty(b.ATD) + "'  value='" + returnEmpty(b.ATD) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' id='txtATA" + a + "' data-oldValue='" + returnEmpty(b.ATA) + "'  value='" + returnEmpty(b.ATA) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtVIA" + a + "' data-oldValue='" + returnEmpty(b.VIA).replace(/\n/gi, '') + "' value='" + returnEmpty(b.VIA) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.VIA) + "'/></td>"                    
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtFPLVIA" + a + "' data-oldValue='" + returnEmpty(b.FPL_VIA).replace(/\n/gi, '') + "' value='" + returnEmpty(b.FPL_VIA) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.FPL_VIA) + "'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtREMARK" + a + "'  data-oldValue='" + returnEmpty(b.REMARK) + "' value='" + returnEmpty(b.REMARK) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.REMARK) + "'/></td>"
                    + "<td><input type='text' class='sInput' id='txtUSER" + a + "' value='" + returnEmpty(b.LASTUSER) + "'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='4' maxlength='10' class='sInput' id='txtETD" + a + "' data-oldValue='" + returnEmpty(b.ETD) + "'  value='" + returnEmpty(b.ETD) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' id='txtETA" + a + "' data-oldValue='" + returnEmpty(b.ETA) + "'  value='" + returnEmpty(b.ETA) + "' onblur='checkIsUpdate(this)'/></td>"
                    //+ "<td><input type='text' data-control='_updateAll' data-minlenght='1' class='sInput' id='txtPERMNBR" + a + "' data-oldValue='" + b.PERMNBR + "' value='" + b.PERMNBR + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td style=\"white-space: nowrap;\">"
                    + "<div class=\"action-buttons finished-flight-actions\">"
                    + renderFinishedAcceptedDeleteButton(b)
                    + renderFinishedFlightHistoryButton(b.FLIGHT_ID)
                    + "</div>"
                    + "</td>"
                    + "</tr>"
			}	
		else
		{
			kq += "<tr id='" + b.FLIGHT_ID + "' data-isUpdate='false' onmouseover='rowId=" + b.FLIGHT_ID + ";' onmouseout='rowId=0;'>"
                   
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
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' id='txtATD" + a + "' data-oldValue='" + returnEmpty(b.ATD) + "'  value='" + returnEmpty(b.ATD) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' id='txtATA" + a + "' data-oldValue='" + returnEmpty(b.ATA) + "'  value='" + returnEmpty(b.ATA) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtVIA" + a + "' data-oldValue='" + returnEmpty(b.VIA).replace(/\n/gi, '') + "' value='" + returnEmpty(b.VIA) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.VIA) + "'/></td>"                    
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtFPLVIA" + a + "' data-oldValue='" + returnEmpty(b.FPL_VIA).replace(/\n/gi, '') + "' value='" + returnEmpty(b.FPL_VIA) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.FPL_VIA) + "'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtREMARK" + a + "'  data-oldValue='" + returnEmpty(b.REMARK) + "' value='" + returnEmpty(b.REMARK) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.REMARK) + "'/></td>"
                    + "<td><input type='text' class='sInput' id='txtUSER" + a + "' value='" + returnEmpty(b.LASTUSER) + "'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='4' maxlength='10' class='sInput' id='txtETD" + a + "' data-oldValue='" + returnEmpty(b.ETD) + "'  value='" + returnEmpty(b.ETD) + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' id='txtETA" + a + "' data-oldValue='" + returnEmpty(b.ETA) + "'  value='" + returnEmpty(b.ETA) + "' onblur='checkIsUpdate(this)'/></td>"
                    //+ "<td><input type='text' data-control='_updateAll' data-minlenght='1' class='sInput' id='txtPERMNBR" + a + "' data-oldValue='" + b.PERMNBR + "' value='" + b.PERMNBR + "' onblur='checkIsUpdate(this)'/></td>"
                    + "<td style=\"white-space: nowrap;\">"
                    + "<div class=\"action-buttons finished-flight-actions\">"
                    + renderFinishedAcceptedDeleteButton(b)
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
        var finishedSearchSequence = 0;
        // Cac chuoi |A|B| danh dau bo loc OR nhieu gia tri trong mot truong.
        var advancedSearchValues = { oper: '', from: '', to: '', via: '', purpose: '' };

        function CompareGoingOnCount(criteria, finishedCount, sequence) {
            $.ajax({
                method: 'PUT',
                url: urlApi + 'api/ApiExtension/ExcuteTable?packageName=FINISHED_COMPARE_PKG&storeName=COUNT_GOINGON',
                contentType: 'application/json; charset=utf-8',
                data: JSON.stringify(criteria)
            }).done(function (data) {
                if (sequence !== finishedSearchSequence) return;
                var value = data && data.ListValue && data.ListValue.length
                    ? data.ListValue[0].GOINGON_COUNT : null;
                if (value == null || String(value).trim() === '' || !isFinite(Number(value))) {
                    alert('Đã tải kết quả tìm kiếm nhưng không lấy được số lượng đối chiếu GOINGON. Vui lòng kiểm tra FINISHED_COMPARE_PKG.');
                    return;
                }
                var goingOnCount = Number(value);
                var difference = finishedCount - goingOnCount;
                alert('ĐỐI CHIẾU SỐ LƯỢNG (' + criteria.STARTDATE + ' - ' + criteria.FINISHDATE + ')\n' +
                    'Kết quả tìm kiếm đã chấp nhận: ' + finishedCount + ' chuyến\n' +
                    'T_DAY_FLIGHTS_GOINGON (MOVEFINISH=1): ' + goingOnCount + ' chuyến\n' +
                    'Chênh lệch (kết quả - GOINGON): ' + difference + ' chuyến\n' +
                    (difference === 0 ? 'Số lượng khớp.' : 'Số lượng không khớp. Vui lòng kiểm tra dữ liệu.'));
            }).fail(function () {
                if (sequence !== finishedSearchSequence) return;
                alert('Đã tải kết quả tìm kiếm nhưng đối chiếu GOINGON không thành công. Vui lòng kiểm tra API và triển khai FINISHED_COMPARE_PKG.');
            });
        }

        function LoadDataGrid(compareCounts) {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) {
                $('#tblSource').attr({ 'data-pageIndex': finishedAcceptedDeleteOperation.page, 'data-total': finishedAcceptedDeleteOperation.total }); return false;
            }
            var sequence = ++finishedSearchSequence;
            var criteria = GetFinishedAcceptedSearchRequest(false);
            console.log(criteria);
            console.log(urlApi + "api/ApiExtension/ExcuteTable?packageName=FINISHED_STATUS_PKG&storeName=GET_FINISHED_FLIGHTS");
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=FINISHED_STATUS_PKG&storeName=GET_FINISHED_FLIGHTS",
                contentType: "application/json; charset=utf-8",
                data: JSON.stringify(criteria),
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
            }).done(function (data) {
                if (sequence !== finishedSearchSequence) return;
                if (!data || !Array.isArray(data.ListValue)) {
                    alert('Không lấy được kết quả tìm kiếm. Chưa thực hiện đối chiếu số lượng.');
                    return;
                }
                var finishedCount = data.ListValue.length ? Number(data.ListValue[0].SUMRECORD) : 0;
                console.log(finishedCount)
                //if (compareCounts === true && isFinite(finishedCount)) {
                    //CompareGoingOnCount(criteria, finishedCount, sequence);
                //}
                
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
            }).fail(function () {
                if (sequence === finishedSearchSequence)
                    alert('Tìm kiếm không thành công. Chưa thực hiện đối chiếu số lượng.');
            });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
        }

        function LoadDataGrid_Finished_QNDI() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;

           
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
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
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
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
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


        function LoadDataGrid_Finished_NotComplate() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=CANCELED_STATUS_PKG&storeName=GET_CANCELED_FLIGHTS",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                data: JSON.stringify(GetCanceledAcceptedSearchRequest(false)),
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
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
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

        function GetFinishedAcceptedSearchRequest(isExport) {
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
                FROM_AIRP: advancedSearchValues.from || $('#txtFROM_AIRP').val() || '',
                TO_AIRP: advancedSearchValues.to || $('#txtTO_AIRP').val() || '',
                PURPOSE: advancedSearchValues.purpose || $('#txtPURPOSE').val() || '',
                VALIDHOURS: 0,
                OPER_ID: advancedSearchValues.oper || $('#txtOPER_ID').val() || '',
                PERMTYPE: $('#txtPERMTYPE').val() || '',
                FLIGHT_TYPE: '',
                CRAFT_TYPE: $('#txtCRAFT_TYPE').attr('data-craftid') || '',
                CRAFT_ID: isNaN(craftId) ? 0 : craftId,
                REAL_CRAFT_TYPE: $('#txtREALCRAFT').val() || '',
                FLIGHTNBR: $('#txtFLIGHTNBR').val() || '',
                VIA: advancedSearchValues.via || $('#txtVIA').val() || '',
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
                P_ISACCEPTED: 1,
                PAGESIZE: isExport ? 100000 : (parseInt(ddlPageSize.value, 10) || 100),
                PAGEINDEX: pageIndex
            };

            isSearch = false;
            return request;
        }

        function GetCanceledAcceptedSearchRequest(isExport) {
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
                P_ISACCEPTED: 1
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
        // BEGIN approved insert: only this Accepts page; no legacy Insert fallback.
        var finishedAcceptedInsertBusy = false;
        function getFinishedAcceptedInsertPayload(source) {
            var value = function (name) { return String(source[name] == null ? '' : source[name]); };
            var rawDate = value('FLIGHTDATE').trim();
            var iso = /^(\d{4})[-/](\d{2})[-/](\d{2})$/.exec(rawDate);
            var parsed = parseFinishedAcceptedUpdateDate(iso ? iso[3] + '-' + iso[2] + '-' + iso[1] : rawDate);
            if (!parsed) throw new Error('FLIGHTDATE: ngày không hợp lệ.');
            var payload = { P_FLIGHTDATE: parsed.api.replace(/\//g, '-') };
            var limits = { FLIGHTNBR: 20, OPER_ID: 3, PERMTYPE: 3, PURPOSE: 5, REGISTRATION: 20,
                FROM_AIRP: 4, TO_AIRP: 4, ETD: 10, ETA: 10, ATD: 10, ATA: 10,
                VIA: 500, FPL_VIA: 500, REAL_CRAFT_TYPE: 16, REMARK: 1000, FLIGHT_TYPE: 5, PERMNBR: 30, LASTUSER: 10 };
            Object.keys(limits).forEach(function (name) {
                var text = value(name);
                if (text.length > limits[name]) throw new Error(name + ': tối đa ' + limits[name] + ' ký tự.');
                payload['P_' + name] = text;
            });
            [['FLIGHTNBR', 2], ['PURPOSE', 1], ['FROM_AIRP', 2], ['TO_AIRP', 2], ['ETD', 4]].forEach(function (rule) {
                if (value(rule[0]).trim().length < rule[1]) throw new Error(rule[0] + ': cần ít nhất ' + rule[1] + ' ký tự.');
            });
            ['CRAFT_ID', 'VALIDHOURS'].forEach(function (name) {
                var text = value(name).trim();
                if (text && !/^-?[0-9]{1,38}$/.test(text)) throw new Error(name + ': cần số nguyên.');
                if (name === 'VALIDHOURS' && text && Math.abs(Number(text)) > 99) throw new Error('VALIDHOURS: tối đa 2 chữ số.');
                payload['P_' + name] = text;
            });
            return payload;
        }
        function readFinishedAcceptedInsertResult(response) {
            if (!response || ['00', '0'].indexOf(String(response.Code)) < 0)
                return { unknown: true, message: response && response.Message || 'API không trả kết quả thêm mới.' };
            var value = response.ListValue;
            if (typeof value !== 'string' && typeof value !== 'number')
                return { unknown: true, message: 'API chưa trả ID dạng số. Kiểm tra SPEC/BODY mới và cache tham số API.' };
            var id = String(value).trim();
            if (id === '-2') return { unknown: false, message: 'Dữ liệu không hợp lệ theo procedure (-2); chưa thêm chuyến bay.' };
            if (id === '-3') return { unknown: false, message: 'Không thêm được chuyến bay (-3); procedure đã rollback. Kiểm tra ràng buộc dữ liệu/trigger/audit.' };
            if (/^[1-9]\d*$/.test(id) && (typeof value !== 'number' || Number.isSafeInteger(value)))
                return { ok: true, id: id };
            // -1 can also come from a provider/connection failure after COMMIT; never retry blindly.
            return { unknown: true, message: 'Chưa xác nhận được ID chuyến bay đã lưu (kết quả: ' + id + ').' };
        }
        function freezeFinishedAcceptedInsertRow(row) {
            // A saved/unknown draft must not enter Update/Update ADV with its temporary row ID.
            $(row).attr('data-isUpdate', 'false').removeClass('success');
            $(row).find('input').each(function () {
                if (this.type === 'checkbox') { this.checked = false; this.disabled = true; }
                else this.readOnly = true;
            });
        }
        function saveFinishedAcceptedInsertItems(items, clearHeader) {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            if (finishedAcceptedInsertBusy) return false;
            var plans = [], errors = [];
            items.forEach(function (item) {
                if (item.row.getAttribute('data-accepted-insert-unknown') === 'true') {
                    errors.push('Có dòng chưa xác định kết quả. Tải lại/kiểm tra danh sách trước khi gửi lại.'); return;
                }
                try {
                    if (item.row.getAttribute('data-isInsert') === 'true') {
                        var inputs = item.row.querySelectorAll('[data-control="_updateAll"]');
                        for (var i = 0; i < inputs.length; i++) {
                            var error = getFinishedAcceptedUpdateInputError(inputs[i]);
                            if (error) { inputs[i].style.border = '1px solid red'; throw new Error(inputs[i].id.replace(/\d+(?:abc)?$/, '').replace(/^txt/, '') + ': ' + error); }
                        }
                    }
                    plans.push({ item: item, payload: getFinishedAcceptedInsertPayload(item.data) });
                } catch (error) { errors.push('CALLSIGN ' + (item.data.FLIGHTNBR || '(trống)') + ': ' + error.message); }
            });
            if (errors.length) { alert('Chưa thêm dữ liệu.\n' + errors.slice(0, 10).join('\n')); return false; }
            if (!plans.length) { alert('No Insert.'); return false; }
            var base = window.reportApiBase || (typeof urlApi !== 'undefined' ? urlApi : '');
            if (!base) { alert('Thiếu địa chỉ API.'); return false; }
            finishedAcceptedInsertBusy = true;
            var succeeded = 0, notice = '';
            try {
                $.each(plans, function (_, plan) {
                    var outcome = { unknown: true, message: 'Không nhận được phản hồi API.' };
                    try {
                        $.ajax({ async: false, method: 'PUT',
                            url: base.replace(/\/?$/, '/') + 'api/ApiExtension/ExcutePostReturnInt?packageName=FINISHED_ACCEPT_PKG&storeName=InsertFinishedFlightAccepted',
                            contentType: 'application/json; charset=utf-8', dataType: 'json', data: JSON.stringify(plan.payload)
                        }).done(function (response) { outcome = readFinishedAcceptedInsertResult(response); })
                          .fail(function () { outcome = { unknown: true, message: 'Mất phản hồi khi thêm chuyến bay.' }; });
                    } catch (error) { outcome = { unknown: true, message: error.message }; }
                    if (outcome.ok) {
                        succeeded++;
                        $(plan.item.row).attr('data-isInsert', 'false').attr('isInsertFlight', 'false')
                            .attr('data-new-finished-id', outcome.id).attr('title', 'Đã thêm ID=' + outcome.id + ', ISACCEPTED=1');
                        freezeFinishedAcceptedInsertRow(plan.item.row);
                    } else {
                        notice = 'CALLSIGN ' + (plan.item.data.FLIGHTNBR || '(trống)') + ': ' + outcome.message;
                        if (outcome.unknown) {
                            plan.item.row.setAttribute('data-accepted-insert-unknown', 'true');
                            plan.item.row.setAttribute('title', 'Chưa xác định kết quả. Kiểm tra/tải lại danh sách trước khi thao tác tiếp.');
                            freezeFinishedAcceptedInsertRow(plan.item.row);
                            notice += ' Chưa xác định đã commit hay chưa; không tự gửi lại. Kiểm tra danh sách trước khi thử lại.';
                        }
                        return false;
                    }
                });
            } finally { finishedAcceptedInsertBusy = false; }
            alert('Đã thêm ' + succeeded + '/' + plans.length + ' chuyến bay với ISACCEPTED=1.'
                + (notice ? '\n' + notice + '\nCác dòng chưa gửi vẫn được giữ trên bảng.' : ''));
            if (succeeded === plans.length) {
                if (clearHeader) btnClearValue_OnClick();
                btnSearch_OnClick();
            }
            return false;
        }
        // END approved insert.

        function btnInsertFlight_Onclick() {
            if (finishedAcceptedInsertBusy) return false;
            var $lis = $('#tblSource tbody tr[isInsertFlight="true"]');
            if ($lis.length == 0) { alert('No Insert.'); return; };
            var items = [];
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

                items.push({ row: b, data: _obj });
            });
            return saveFinishedAcceptedInsertItems(items, true);


        }

        function btnInsertList_Onclick() {
            if (finishedAcceptedInsertBusy) return false;
            var $lis = $('#tblSource tbody tr[data-isInsert="true"]');
            if ($lis.length == 0) { alert('No Insert.'); return; };
            var items = [];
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

                items.push({ row: b, data: _obj });
            });
            return saveFinishedAcceptedInsertItems(items, false);
        }

        function getAdvancedUpdateSelectedRows() {
            return $('#tblSource input[type="checkbox"][id^="chk_"]:checked').closest('tr');
        }

        function openAdvancedUpdatePopup() {
            var selectedRows = getAdvancedUpdateSelectedRows();
            if (selectedRows.length === 0) {
                alert('Vui lòng chọn ít nhất một chuyến bay bằng ô checkbox trước khi UPDATE ADV.');
                return;
            }
            $('#txtAdvancedUpdateValue').val('');
            $('#advancedUpdateBackdrop').addClass('is-open');
            window.setTimeout(function () { $('#txtAdvancedUpdateValue').focus(); }, 0);
        }

        function closeAdvancedUpdatePopup() {
            $('#advancedUpdateBackdrop').removeClass('is-open');
        }

        function getFinishedFlightUpdateObject(row) {
            var getValue = function (prefix) {
                var input = $(row).find('[id^="' + prefix + '"]').first();
                return input.length ? input.val() : '';
            };
            var flightDate = getValue('txtFLIGHTDATE');
            return {
                FLIGHT_ID: $(row).prop('id'),
                FLIGHTDATE: flightDate.replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1'),
                FLIGHTNBR: getValue('txtFLIGHTNBR'),
                PERMTYPE: getValue('txtPERMTYPE'),
                PURPOSE: getValue('txtPURPOSE'),
                TO_AIRP: getValue('txtTO_AIRP'),
                LASTUSER: '<%= _user.UserName.ToString()%>',
                REGISTRATION: getValue('txtREGISTRATION'),
                REMARK: getValue('txtREMARK'),
                VALIDHOURS: '',
                FLIGHT_TYPE: '',
                CRAFT_ID: $(row).find('[id^="txtPERMCRAFT"]').first().attr('data-craftid') || '0',
                REAL_CRAFT_TYPE: getValue('txtREALCRAFT'),
                ATA: getValue('txtATA'),
                VIA: getValue('txtVIA'),
                FPL_VIA: getValue('txtFPLVIA'),
                OPER_ID: getValue('txtOPER_ID'),
                ATD: getValue('txtATD'),
                ETA: getValue('txtETA'),
                ETD: getValue('txtETD'),
                PERMNBR: '',
                FROM_AIRP: getValue('txtFROM_AIRP')
            };
        }

        function applyAdvancedUpdateValue(row, field, value) {
            var selectors = {
                OPER_ID: 'txtOPER_ID', FLIGHTNBR: 'txtFLIGHTNBR', REGISTRATION: 'txtREGISTRATION',
                REAL_CRAFT_TYPE: 'txtREALCRAFT', PURPOSE: 'txtPURPOSE', PERMTYPE: 'txtPERMTYPE',
                FROM_AIRP: 'txtFROM_AIRP', TO_AIRP: 'txtTO_AIRP', FLIGHTDATE: 'txtFLIGHTDATE',
                ATD: 'txtATD', ATA: 'txtATA', VIA: 'txtVIA', FPL_VIA: 'txtFPLVIA',
                REMARK: 'txtREMARK', ETD: 'txtETD', ETA: 'txtETA'
            };
            if (field === 'CRAFT_ID') {
                $(row).find('[id^="txtPERMCRAFT"]').first()
                    .val(value)
                    .attr('data-craftid', value);
                return;
            }
            $(row).find('[id^="' + selectors[field] + '"]').first().val(value);
        }

        function saveAdvancedUpdate() {
            var selectedRows = getAdvancedUpdateSelectedRows();
            var field = $('#ddlAdvancedUpdateField').val();
            var value = $.trim($('#txtAdvancedUpdateValue').val());
            if (selectedRows.length === 0) {
                closeAdvancedUpdatePopup();
                alert('Vui lòng chọn ít nhất một chuyến bay bằng ô checkbox trước khi SAVE.');
                return;
            }
            if (!value) {
                alert('Vui lòng nhập giá trị mới.');
                $('#txtAdvancedUpdateValue').focus();
                return;
            }
            if (field === 'CRAFT_ID' && !/^\d+$/.test(value)) {
                alert('F_CRAFT yêu cầu CRAFT ID là số.');
                $('#txtAdvancedUpdateValue').focus();
                return;
            }
            if (field === 'FLIGHTDATE' && !/^\d{2}\-\d{2}\-\d{4}$/.test(value)) {
                alert('FLIGHTDATE phải theo định dạng dd-mm-yyyy.');
                $('#txtAdvancedUpdateValue').focus();
                return;
            }
            var fieldName = $('#ddlAdvancedUpdateField option:selected').text();
            if (!confirm('Cập nhật ' + fieldName + ' = "' + value + '" cho ' + selectedRows.length + ' chuyến bay đã chọn?')) return;

            var saveButton = $('#btnAdvancedUpdateSave').prop('disabled', true);
            var succeeded = 0;
            var failed = 0;
            selectedRows.each(function () {
                var row = this;
                applyAdvancedUpdateValue(row, field, value);
                var request = getFinishedFlightUpdateObject(row);
                $.ajax({
                    async: false,
                    method: 'PUT',
                    url: urlApi + 'api/FinishedFlights/Update',
                    data: request
                }).always(function (data) {
                    if (data && data.Code != -1) succeeded++;
                    else failed++;
                });
            });
            saveButton.prop('disabled', false);
            closeAdvancedUpdatePopup();
            alert('UPDATE ADV hoàn tất: ' + succeeded + '/' + selectedRows.length + ' chuyến bay cập nhật thành công.' +
                (failed ? ' Có ' + failed + ' chuyến bay không cập nhật được.' : ''));
            if (succeeded > 0) btnSearch_OnClick();
        }

        // BEGIN scoped finished accepted Update validation (JavaScript only).
        function parseFinishedAcceptedUpdateDate(value) {
            var match = /^(\d{1,2})[-/](\d{1,2})[-/](\d{4})$/.exec(String(value == null ? '' : value).trim());
            if (!match) return null;
            var day = Number(match[1]), month = Number(match[2]), year = Number(match[3]);
            var parsed = new Date(0);
            parsed.setUTCFullYear(year, month - 1, day);
            if (year < 1 || parsed.getUTCFullYear() !== year || parsed.getUTCMonth() !== month - 1 || parsed.getUTCDate() !== day) return null;
            var pad = function (n) { return ('0' + n).slice(-2); };
            return { display: pad(day) + '-' + pad(month) + '-' + match[3], api: match[3] + '/' + pad(month) + '/' + pad(day) };
        }

        function getFinishedAcceptedChangedInputs(row) {
            return Array.prototype.filter.call(row.querySelectorAll('[data-control="_updateAll"][data-oldValue]'), function (input) {
                var oldValue = String(input.getAttribute('data-oldValue') || '');
                var value = String(input.value == null ? '' : input.value);
                if (/^txtFLIGHTDATE\d*$/.test(input.id)) {
                    var oldDate = parseFinishedAcceptedUpdateDate(oldValue), newDate = parseFinishedAcceptedUpdateDate(value);
                    if (oldDate && newDate) return oldDate.api !== newDate.api;
                }
                return oldValue.toUpperCase() !== value.toUpperCase();
            });
        }

        function getFinishedAcceptedUpdateInputError(input) {
            var value = String(input.value == null ? '' : input.value);
            if (/^txtFLIGHTDATE\d*$/.test(input.id) && !parseFinishedAcceptedUpdateDate(value))
                return 'Ngày không hợp lệ; nhập dd-mm-yyyy hoặc dd/mm/yyyy, ví dụ 20-11-2026.';
            var min = Number(input.getAttribute('data-minlenght'));
            if (min > 0 && value.trim().length < min) return 'Cần ít nhất ' + min + ' ký tự, không được để trống.';
            var max = Number(input.getAttribute('maxlength'));
            if (max > 0 && value.length > max) return 'Tối đa ' + max + ' ký tự.';
            if (input.getAttribute('data-number') === 'true' && /[^0-9+]/.test(value)) return 'Chỉ nhập chữ số và dấu +.';
            return '';
        }

        function validateFinishedAcceptedUpdateRows(rows) {
            var errors = [], changedRows = [], dates = [];
            var names = { txtFLIGHTNBR: 'CALLSIGN', txtREGISTRATION: 'REGIS', txtREALCRAFT: 'R_CRAFT', txtPERMCRAFT: 'F_CRAFT',
                txtOPER_ID: 'OPER', txtPERMTYPE: 'P_TYPE', txtFROM_AIRP: 'FROM', txtTO_AIRP: 'TO', txtFPLVIA: 'FPL_VIA' };
            Array.prototype.forEach.call(rows, function (row) {
                var inputs = getFinishedAcceptedChangedInputs(row);
                if (!inputs.length) return;
                changedRows.push(row);
                var callInput = row.querySelector('[id^="txtFLIGHTNBR"]');
                var callSign = callInput ? String(callInput.value || callInput.getAttribute('data-oldValue') || '(trống)').trim() : '(trống)';
                if (!/^[1-9]\d*$/.test(row.id || '')) {
                    errors.push({ input: inputs[0], message: 'CALLSIGN ' + callSign + ': ID chuyến bay không hợp lệ; tải lại danh sách.' });
                    return;
                }
                inputs.forEach(function (input) {
                    var error = getFinishedAcceptedUpdateInputError(input);
                    var prefix = input.id.replace(/\d+$/, ''), field = names[prefix] || prefix.replace(/^txt/, '');
                    input.style.border = error ? '1px solid red' : '';
                    if (error) errors.push({ input: input, message: 'CALLSIGN ' + callSign + ' (ID=' + row.id + ') — ' + field + ': ' + error });
                    else if (/^txtFLIGHTDATE\d*$/.test(input.id)) dates.push(input);
                });
            });
            // Preflight all changed rows before sending the first request.
            if (!errors.length) dates.forEach(function (input) { input.value = parseFinishedAcceptedUpdateDate(input.value).display; });
            return { rows: changedRows, errors: errors };
        }
        // END scoped finished accepted Update validation.

        function btnUpdateList_Onclick() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            var validation = validateFinishedAcceptedUpdateRows($('#tblSource tbody tr[data-isUpdate="true"]').toArray());
            if (validation.errors.length) {
                validation.errors[0].input.focus();
                alert('Chưa cập nhật dữ liệu. Vui lòng kiểm tra:\n' + validation.errors.slice(0, 10).map(function (error) { return error.message; }).join('\n')
                    + (validation.errors.length > 10 ? '\nCòn ' + (validation.errors.length - 10) + ' lỗi khác.' : ''));
                return;
            }
            var $lis = $(validation.rows);
            if ($lis.length == 0) { alert('No update.'); return; };
            var c = 0;
            $.each($lis, function (a, b) {
                var _obj = {};
                _obj['FLIGHT_ID'] = $(b).prop('id');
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
                    url: urlApi + "api/FinishedFlights/Update",
                    data: _obj,
                }).always(function (data) {
                    if (data.Code != -1) c++;
                });
            });
            alert('Update sussess: ' + c + '/' + $lis.length);
            //btnSearch_OnClick();
        }

        function btnMakeFinished_Onclick() {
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


        // BEGIN accepted row delete: physical ROWID + immutable server snapshot.
        var finishedAcceptedDeleteBusy = false;
        var finishedAcceptedDeleteOperation = null;
        function renderFinishedAcceptedDeleteButton(record) {
            var rowid = String(record.DELETE_ROW_ID || ''), version = String(record.DELETE_ROW_VERSION || '');
            var flightId = String(record.FLIGHT_ID == null ? '' : record.FLIGHT_ID);
            var valid = /^[A-Za-z0-9+/]{18}$/.test(rowid) && /^[A-Fa-f0-9]{64}$/.test(version) && /^[1-9]\d{0,37}$/.test(flightId);
            var encode = finishedFlightHistoryEncode;
            return '<button type="button" class="finished-accepted-delete-button"'
                + (valid ? '' : ' disabled="disabled"')
                + ' data-delete-row-id="' + encode(rowid) + '" data-delete-version="' + encode(version)
                + '" data-delete-flight-id="' + encode(flightId) + '" data-delete-callsign="' + encode(record.FLIGHTNBR || '')
                + '" title="' + encode(valid ? 'Delete (' + (record.FLIGHTNBR || flightId) + ')' : 'Thiếu token xóa: cập nhật API danh sách, chọn dưới 100.000 dòng/trang rồi tải lại.')
                + '" aria-label="Xóa đúng bản ghi này" onclick="return deleteFinishedAcceptedRow(this)">'
                + '<i class="ace-icon fa fa-trash-o bigger-130" aria-hidden="true"></i></button>';
        }
        function readFinishedAcceptedDeleteResult(response) {
            if (!response || !/^(00|0)$/.test(String(response.Code))) return { unknown: true, message: 'API không xác nhận kết quả.' };
            var result = response.ListValue;
            if (Array.isArray(result)) result = result.length === 1 ? result[0] : null;
            if (!/^(1|0|-2|-3|-4)$/.test(String(result))) return { unknown: true, message: 'Phản hồi xóa không hợp lệ.' };
            var code = Number(result);
            if (code === 1) return { ok: true };
            return { ok: false, message: code === 0 ? 'Bản ghi không còn khớp, đã thay đổi hoặc không còn ở trạng thái đã duyệt. Bấm Search để tải lại.'
                : code === -2 ? 'Thông tin xóa không hợp lệ; chưa xóa dữ liệu.'
                : code === -4 ? 'Bản ghi đang được phiên khác xử lý; chưa xóa dữ liệu.'
                : 'Không xóa được hoặc không ghi được T_ACTIONHISTORY; giao dịch xóa đã rollback.' };
        }
        function finishedAcceptedDeletePlan(button) {
            var row = $(button).closest('tr')[0], table = document.getElementById('tblSource');
            if (!row || !table || !table.tBodies[0] || !table.tBodies[0].contains(row))
                throw new Error('Dòng không còn trong danh sách; hãy tải lại.');
            if (row.getAttribute('data-accepted-delete-unknown') === 'true')
                throw new Error('Dòng này chưa xác định kết quả xóa. Bấm Search để kiểm tra trước khi thao tác lại.');
            if (row.getAttribute('data-isInsert') === 'true') throw new Error('Dòng mới chưa lưu không có mã bản ghi để xóa.');
            if (row.getAttribute('data-isUpdate') === 'true'
                || (typeof getFinishedAcceptedChangedInputs === 'function' && getFinishedAcceptedChangedInputs(row).length))
                throw new Error('Có dữ liệu sửa chưa được tải lại. Hãy lưu rồi bấm Search để lấy phiên bản mới trước khi xóa.');
            var $button = $(button), rid = String($button.attr('data-delete-row-id') || '');
            var version = String($button.attr('data-delete-version') || ''), fid = String($button.attr('data-delete-flight-id') || '');
            if (!/^[A-Za-z0-9+/]{18}$/.test(rid) || !/^[A-Fa-f0-9]{64}$/.test(version) || !/^[1-9]\d{0,37}$/.test(fid))
                throw new Error('Thiếu ROWID/phiên bản dữ liệu. Cập nhật GET_FINISHED_FLIGHTS và tải lại; không xóa thay bằng FLIGHT_ID.');
            var menu = /[?&]Menu_ID=(\d+)(?:&|$)/i.exec(window.location.search);
            return { row: row, button: button, callsign: String($button.attr('data-delete-callsign') || fid), payload: {
                P_ROW_ID: rid, P_ROW_VERSION: version, P_FLIGHT_ID: fid,
                P_USER: '<%= System.Web.HttpUtility.JavaScriptStringEncode(_user.UserName.ToString()) %>',
                P_USER_ID: '<%= _user.UserID %>',
                P_HOSTIP: '<%= System.Web.HttpUtility.JavaScriptStringEncode(Request.UserHostAddress ?? string.Empty) %>',
                P_MENU_ID: menu ? menu[1] : '0'
            }};
        }
        function finishFinishedAcceptedDelete(op, warning) {
            if (finishedAcceptedDeleteOperation !== op) return;
            op.locks.forEach(function (item) { item.element.disabled = item.disabled; });
            if (op.pager) op.pager.style.pointerEvents = op.pagerPointer;
            op.plans.forEach(function (plan) {
                if (plan.row.getAttribute('data-accepted-delete-unknown') === 'true') {
                    $(plan.row).find(':input').each(function () {
                        if (this.type === 'checkbox' || this.tagName === 'BUTTON') this.disabled = true;
                        else this.readOnly = true;
                    });
                }
            });
            finishedAcceptedDeleteBusy = false; finishedAcceptedDeleteOperation = null;
            $('#tblSource').attr('aria-busy', 'false');
            var message = 'Đã xác nhận xóa ' + op.deleted + '/' + op.plans.length + ' bản ghi (kèm log T_ACTIONHISTORY).';
            if (warning) message += '\n' + warning;
            if (op.index < op.plans.length - 1) message += '\nChưa gửi ' + (op.plans.length - op.index - 1) + ' bản ghi còn lại.';
            alert(message);
            // Refresh only after a completely acknowledged operation. Unknown outcomes require explicit Search.
            if (!warning && op.deleted === op.plans.length) btnSearch_OnClick();
        }
        function sendFinishedAcceptedDelete(op) {
            if (finishedAcceptedDeleteOperation !== op) return;
            if (op.index >= op.plans.length) { finishFinishedAcceptedDelete(op, ''); return; }
            var plan = op.plans[op.index];
            function unknown(message) {
                plan.row.setAttribute('data-accepted-delete-unknown', 'true');
                plan.row.setAttribute('title', 'Chưa xác định kết quả xóa. Bấm Search để kiểm tra; không tự gửi lại.');
                finishFinishedAcceptedDelete(op, message + ' Chưa xác định đã commit hay chưa. Không tự gửi lại; bấm Search để kiểm tra.');
            }
            try {
                $.ajax({ async: true, method: 'PUT',
                    url: op.base + 'api/ApiExtension/ExcutePostReturnInt?packageName=FINISHED_ACCEPT_PKG&storeName=DeleteFinishedAcceptedByRowid',
                    contentType: 'application/json; charset=utf-8', dataType: 'json', timeout: 30000,
                    data: JSON.stringify(plan.payload)
                }).done(function (data) {
                    var result = readFinishedAcceptedDeleteResult(data);
                    if (result.ok) {
                        // Never select by #FLIGHT_ID: several DOM rows may have that same id.
                        $(plan.row).remove(); op.deleted++; op.index++;
                        var total = String($('#tblSource').attr('data-total') || '');
                        if (/^\d+$/.test(total) && Number(total) <= 9007199254740991) {
                            op.total = String(Math.max(0, Number(total) - 1));
                            $('#tblSource').attr('data-total', op.total);
                            $('#totalsfinished').text('Tổng số : ' + op.total);
                        }
                        sendFinishedAcceptedDelete(op);
                    } else if (result.unknown) unknown(result.message);
                    else finishFinishedAcceptedDelete(op, 'CALLSIGN ' + plan.callsign + ': ' + result.message);
                }).fail(function (xhr, status) { unknown(status === 'timeout' ? 'Xóa quá thời gian.' : 'Lỗi kết nối HTTP ' + xhr.status + '.'); });
            } catch (error) { unknown(error.message); }
        }
        function deleteFinishedAcceptedRows(buttons) {
            if (finishedAcceptedDeleteBusy || (typeof finishedAcceptedInsertBusy !== 'undefined' && finishedAcceptedInsertBusy)) return false;
            if (!$('#chkKhb').prop('checked')) { alert('Chỉ xóa bản ghi trong danh sách Hoàn thành đã duyệt.'); return false; }
            var plans = [], seen = Object.create(null), base = window.reportApiBase || (typeof urlApi !== 'undefined' ? urlApi : '');
            if (!base) { alert('Thiếu địa chỉ API.'); return false; }
            try {
                buttons.forEach(function (button) {
                    var plan = finishedAcceptedDeletePlan(button);
                    if (seen[plan.payload.P_ROW_ID]) throw new Error('Trùng ROWID trong danh sách chọn. Hãy tải lại.');
                    seen[plan.payload.P_ROW_ID] = true; plans.push(plan);
                });
            } catch (error) { alert(error.message); return false; }
            if (!plans.length) { alert('Chưa chọn bản ghi để xóa.'); return false; }
            if (!confirm('Xóa vĩnh viễn ' + plans.length + ' bản ghi đã duyệt'
                + (plans.length === 1 ? ' — ' + plans[0].callsign : '') + '? Chỉ xóa đúng ROWID đã chọn và ghi lịch sử thao tác.')) return false;
            var op = { plans: plans, index: 0, deleted: 0, locks: [], base: base.replace(/\/?$/, '/'),
                page: $('#tblSource').attr('data-pageIndex'), total: $('#tblSource').attr('data-total') };
            finishedAcceptedDeleteBusy = true; finishedAcceptedDeleteOperation = op;
            // Invalidate any earlier search/count response before mutating the displayed result.
            finishedSearchSequence++;
            $('#abcxyz :input,#tblSource :input,#chkKhb,#chkKhbDelete,#chkQndi,#chkQtve,#chkChot').each(function () {
                op.locks.push({ element: this, disabled: this.disabled }); this.disabled = true;
            });
            op.pager = document.getElementById('divPaging');
            if (op.pager) { op.pagerPointer = op.pager.style.pointerEvents; op.pager.style.pointerEvents = 'none'; }
            $('#tblSource').attr('aria-busy', 'true');
            sendFinishedAcceptedDelete(op);
            return false;
        }
        function deleteFinishedAcceptedRow(button) { return deleteFinishedAcceptedRows([button]); }
        function btnDeleteOnclick(target) {
            // Fail closed for legacy numeric calls; FLIGHT_ID is not a unique record identity.
            if (target && target.nodeType === 1) return deleteFinishedAcceptedRow(target);
            alert('Hãy dùng icon xóa trên đúng dòng đã tải mới. Không xóa bằng FLIGHT_ID.');
            return false;
        }
        // END accepted row delete.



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

        function openBravoComparePopup() {
            var popup = document.getElementById('bravoCompareBackdrop');
            popup.hidden = false;
            document.getElementById('bravoCompareType').focus();
            document.getElementById('bravoCompareMessage').textContent = '';
        }
        function closeBravoComparePopup() { document.getElementById('bravoCompareBackdrop').hidden = true; }
        function runBravoComparison() {
            var fromDate = $('#txtFromDatePicker').val() || $('#txtFromDate').val();
            var toDate = $('#txtToDatePicker').val() || $('#txtToDate').val();
            var region = $('input[name="bravoRegion"]:checked').val();
            var body = document.getElementById('bravoCompareBody');
            var message = document.getElementById('bravoCompareMessage');
            if (!fromDate || !toDate) { message.textContent = 'Vui lòng chọn khoảng ngày.'; return; }
            body.innerHTML = '<tr><td colspan="8" class="text-center">Đang đối chiếu...</td></tr>';
            message.textContent = '';
            $.ajax({ type: 'POST', url: '<%= ResolveUrl("~/FinishFlights/BravoComparison.ashx") %>', dataType: 'json', headers: { 'X-Requested-With': 'XMLHttpRequest' }, data: { fromDate: fromDate, toDate: toDate, comparisonType: $('#bravoCompareType').val(), region: region } }).done(function (response) {
                var rows = response || [];
                if (!rows.length) { body.innerHTML = '<tr><td colspan="8" class="text-center">Không có dữ liệu đối chiếu.</td></tr>'; message.textContent = '0 dòng'; return; }
                body.innerHTML = rows.map(function (row, index) {
                    var oracleText = $.trim(String(row.oracleCount == null ? '' : row.oracleCount));
                    var bravoText = $.trim(String(row.bravoCount == null ? '' : row.bravoCount));
                    if (bravoText === '') bravoText = '0';
                    var countsDiffer = oracleText !== '' && bravoText !== ''
                        && isFinite(Number(oracleText)) && isFinite(Number(bravoText))
                        && Number(oracleText) !== Number(bravoText);
                    var callsignStyle = countsDiffer ? ' style="color: red !important;"' : '';
                    return '<tr><td>' + (index + 1) + '</td><td>' + escapeBravo(row.airline) + '</td><td>' + escapeBravo(row.fromAirp) + '</td><td>' + escapeBravo(row.toAirp) + '</td><td>' + escapeBravo(row.flightDate) + '</td><td' + callsignStyle + '>' + escapeBravo(row.callsign) + '</td><td class="text-right">' + escapeBravo(oracleText) + '</td><td class="text-right">' + escapeBravo(bravoText) + '</td></tr>';
                }).join('');
                message.textContent = rows.length + ' dòng';
            }).fail(function (xhr) { body.innerHTML = '<tr><td colspan="8" class="text-center text-danger">Không thể tải dữ liệu đối chiếu.</td></tr>'; message.textContent = xhr.responseJSON && (xhr.responseJSON.message || xhr.responseJSON.Message) ? (xhr.responseJSON.message || xhr.responseJSON.Message) : 'Lỗi API (' + xhr.status + ')'; });
        }
        function escapeBravo(value) { return $('<div>').text(value == null ? '' : value).html(); }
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
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function chkKhbDelete_CheckedChanged() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function chkQndi_CheckedChanged() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function chkQtve_CheckedChanged() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function chkChot_CheckedChanged() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            $('#tblSource').attr('data-pageIndex', 1);
            isSearch = true;
            btnSearch_Full();
        }
        function btnSearch_OnClick() {
            advancedSearchValues = { oper: '', from: '', to: '', via: '', purpose: '' };
            btnSearch_Full();
        }

        function normalizeAdvancedSearchList(value, splitWhitespace) {
            var separator = splitWhitespace ? /[\s,;|]+/ : /[,;|\r\n]+/;
            var items = String(value || '').toUpperCase().split(separator);
            var unique = {};
            var result = [];
            for (var i = 0; i < items.length; i++) {
                var item = $.trim(items[i]);
                if (!item || unique[item]) continue;
                unique[item] = true;
                result.push(item);
            }
            return result;
        }

        function openAdvancedSearchPopup() {
            function displayList(value) {
                return value ? value.replace(/^\|+|\|+$/g, '').replace(/\|/g, ', ') : '';
            }
            $('#txtAdvancedOperList').val(displayList(advancedSearchValues.oper));
            $('#txtAdvancedFromList').val(displayList(advancedSearchValues.from));
            $('#txtAdvancedToList').val(displayList(advancedSearchValues.to));
            $('#txtAdvancedViaList').val(displayList(advancedSearchValues.via));
            $('#txtAdvancedPurposeList').val(displayList(advancedSearchValues.purpose));
            $('#advancedSearchBackdrop').addClass('is-open');
            window.setTimeout(function () { $('#txtAdvancedOperList').focus(); }, 0);
        }

        function closeAdvancedSearchPopup() {
            $('#advancedSearchBackdrop').removeClass('is-open');
        }

        function runAdvancedSearch() {
            var lists = {
                oper: normalizeAdvancedSearchList($('#txtAdvancedOperList').val(), true),
                from: normalizeAdvancedSearchList($('#txtAdvancedFromList').val(), true),
                to: normalizeAdvancedSearchList($('#txtAdvancedToList').val(), true),
                via: normalizeAdvancedSearchList($('#txtAdvancedViaList').val(), false),
                purpose: normalizeAdvancedSearchList($('#txtAdvancedPurposeList').val(), false)
            };
            var hasValue = false;
            Object.keys(lists).forEach(function (key) {
                if (lists[key].length) hasValue = true;
                advancedSearchValues[key] = lists[key].length
                    ? '|' + lists[key].join('|') + '|'
                    : '';
            });
            if (!hasValue) {
                alert('Nhap it nhat mot gia tri OPER, FROM, TO, VIA hoac PURPOSE.');
                $('#txtAdvancedOperList').focus();
                return;
            }
            if (lists.oper.length) $('#txtOPER_ID').val('');
            if (lists.from.length) $('#txtFROM_AIRP').val('');
            if (lists.to.length) $('#txtTO_AIRP').val('');
            if (lists.via.length) $('#txtVIA').val('');
            if (lists.purpose.length) $('#txtPURPOSE').val('');
            closeAdvancedSearchPopup();
            btnSearch_Full();
        }

        function btnSearch_Full() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            //++finishedSearchSequence;
            var khb = $('#chkKhb').prop('checked');
            var khb_delete = $('#chkKhbDelete').prop('checked');
            var khb_qndi = $('#chkQndi').prop('checked');
            var khb_qtve = $('#chkQtve').prop('checked');
            var khb_chot = $('#chkChot').prop('checked');

            if (khb) {$('#btnExport80').attr('disabled', 'disabled'); $('#btnInsertList').removeAttr('disabled'); $('#btnUpdateList').removeAttr('disabled'); $('#btnDeleteByChecked').removeAttr('disabled'); $('#btnExport').removeAttr('disabled'); $('#btnMove').attr('disabled', 'disabled'); $('#ddlTime').removeAttr('disabled'); $('#ddlSelect').removeAttr('disabled'); $('#ddlType').removeAttr('disabled'); $('#ddlFir').removeAttr('disabled'); btnSearch(); }
            if (khb_delete) { $('#btnExport80').removeAttr('disabled', 'disabled');$('#btnUpdateList').attr('disabled', 'disabled'); $('#btnDeleteByChecked').attr('disabled', 'disabled'); $('#btnInsertList').attr('disabled', 'disabled'); $('#ddlSelect').attr('disabled', 'disabled'); $('#ddlType').attr('disabled', 'disabled'); $('#ddlTime').attr('disabled', 'disabled'); $('#btnExport').attr('disabled', 'disabled'); $('#btnMove').removeAttr('disabled'); LoadDataGrid_Finished_NotComplate(); }
            if (khb_qndi) { $('#btnExport80').attr('disabled', 'disabled');$('#btnUpdateList').attr('disabled', 'disabled'); $('#btnDeleteByChecked').attr('disabled', 'disabled'); $('#btnInsertList').attr('disabled', 'disabled'); $('#ddlSelect').attr('disabled', 'disabled'); $('#ddlType').attr('disabled', 'disabled'); $('#ddlTime').attr('disabled', 'disabled'); $('#btnExport').attr('disabled', 'disabled'); $('#btnMove').removeAttr('disabled'); LoadDataGrid_Finished_QNDI(); }
            if (khb_qtve) { $('#btnExport80').attr('disabled', 'disabled');$('#btnUpdateList').attr('disabled', 'disabled'); $('#btnDeleteByChecked').attr('disabled', 'disabled'); $('#btnInsertList').attr('disabled', 'disabled'); $('#ddlSelect').attr('disabled', 'disabled'); $('#ddlType').attr('disabled', 'disabled'); $('#ddlTime').attr('disabled', 'disabled'); $('#btnExport').attr('disabled', 'disabled'); $('#btnMove').removeAttr('disabled'); LoadDataGrid_Finished_QTVE(); }
            if (khb_chot) { $('#btnExport80').attr('disabled', 'disabled');$('#btnUpdateList').attr('disabled', 'disabled'); $('#btnDeleteByChecked').attr('disabled', 'disabled'); $('#btnInsertList').attr('disabled', 'disabled'); $('#ddlSelect').attr('disabled', 'disabled'); $('#ddlType').attr('disabled', 'disabled'); $('#ddlTime').attr('disabled', 'disabled'); $('#btnExport').attr('disabled', 'disabled'); $('#btnMove').removeAttr('disabled'); LoadDataGrid_Finished_CHOT_SL(); }
        }
        function btnSearch() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
            pageSize = parseInt(ddlPageSize.value);
            $("#totalsfinished").html("Tổng số : <b>0</b>");
            isSearch = true;
            LoadDataGrid(true);

        }

        function btnClearValue_OnClick() {
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy) return false;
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
            advancedSearchValues = { oper: '', from: '', to: '', via: '', purpose: '' };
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
            if (typeof finishedAcceptedDeleteBusy !== 'undefined' && finishedAcceptedDeleteBusy && (charCode === 118 || charCode === 46)) { e.preventDefault(); return false; }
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
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' style='background-color:darkkhaki;' id='txtATD" + c + "' value=''   onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' style='background-color:darkkhaki;' id='txtATA" + c + "' value=''   onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtVIA" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtFPLVIA" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtREMARK" + c + "'  value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtLASTUSER" + c + "'  value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='4' maxlength='10' class='sInput' style='background-color:darkkhaki;' id='txtETD" + c + "' value=''  onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='10' class='sInput' style='background-color:darkkhaki;' id='txtETA" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    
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
            var buttons = [], invalid = false;
            $('#tblSource tbody input[type="checkbox"]:checked').each(function () {
                var button = $(this).closest('tr').find('.finished-accepted-delete-button')[0];
                if (!button) invalid = true; else buttons.push(button);
            });
            if (invalid) { alert('Có dòng chọn chưa có mã xóa. Tải lại danh sách; chưa gửi lệnh xóa.'); return false; }
            return deleteFinishedAcceptedRows(buttons);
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
        function getExportPostfix() {
            var dt = new Date();
            var day = dt.getDate();
            var month = dt.getMonth() + 1;
            var year = dt.getFullYear();
            var hour = dt.getHours();
            var mins = dt.getMinutes();
            return day + "." + month + "." + year + "_" + hour + "." + mins;
        }

        function downloadExportBlob(blob, fileName) {
            var downloadUrl = window.URL.createObjectURL(blob);
            var downloadLink = document.createElement("a");
            downloadLink.download = fileName;
            downloadLink.href = downloadUrl;
            downloadLink.style.display = "none";
            document.body.appendChild(downloadLink);
            downloadLink.click();
            window.setTimeout(function () {
                window.URL.revokeObjectURL(downloadUrl);
                if (downloadLink.parentNode) downloadLink.parentNode.removeChild(downloadLink);
            }, 1000);
        }

        function generate_excel(html, recordCount) {
            exportExel(html, recordCount);
        }
        function exportExel(_html, recordCount) {
            var postfix = getExportPostfix();

            var textToSave = '\ufeff' + _html;
            var textToSaveAsBlob = new Blob([textToSave], { type: "application/vnd.ms-excel;charset=utf-8" });
            var fileNameToSaveAs = 'exported_finished_flight_' + postfix + '.xls';
            downloadExportBlob(textToSaveAsBlob, fileNameToSaveAs);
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
                data: JSON.stringify(GetCanceledAcceptedSearchRequest(true)),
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


                generate_excel(filterExportColumns(strHtml), data.ListValue.length);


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
                data: JSON.stringify(GetFinishedAcceptedSearchRequest(true)),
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


                generate_excel(filterExportColumns(strHtml), data.ListValue.length);
                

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
