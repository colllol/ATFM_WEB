<%@ Page Title="" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true" CodeBehind="ListFinishedFlightsMilitary.aspx.cs" Inherits="prjApplication.FinishFlights.ListFinishedFlightsMilitary" %>

<%@ Import Namespace="prjBusinessLogic" %>
<%@ Import Namespace="prjInfo" %>
<%@ Register Assembly="CustomControl" Namespace="CustomControl" TagPrefix="cc1" %>
<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <link href="../Style/assets/css/bootstrap.min.css" rel="stylesheet" />
    <style>
        #tblSource input, select {
            color: black;
        }
        /* An cac cot chi dung cho du lieu noi bo tren danh sach chuyen bay. */
        #tblSource th:nth-child(11), #tblSource td:nth-child(11),
        #tblSource th:nth-child(12), #tblSource td:nth-child(12),
        #tblSource th:nth-child(14), #tblSource td:nth-child(14),
        #tblSource th:nth-child(17), #tblSource td:nth-child(17),
        #tblSource th:nth-child(19), #tblSource td:nth-child(19) {
            display: none;
        }
        /* Khoa cot gon, de Remark nhan phan rong con lai; giu du 21 vi tri cot. */
        #tblSource th, #tblSource td { min-width: 0; }
        #tblSource th:nth-child(1), #tblSource td:nth-child(1) { width: 36px; }
        #tblSource th:nth-child(2), #tblSource td:nth-child(2) { width: 24px; }
        #tblSource th:nth-child(3), #tblSource td:nth-child(3) { width: 60px; }
        #tblSource th:nth-child(4), #tblSource td:nth-child(4) { width: 98px; }
        #tblSource th:nth-child(5), #tblSource td:nth-child(5) { width: 100px; }
        #tblSource th:nth-child(6), #tblSource td:nth-child(6),
        #tblSource th:nth-child(7), #tblSource td:nth-child(7) { width: 80px; }
        #tblSource th:nth-child(8), #tblSource td:nth-child(8) { width: 56px; }
        #tblSource th:nth-child(9), #tblSource td:nth-child(9),
        #tblSource th:nth-child(13), #tblSource td:nth-child(13),
        #tblSource th:nth-child(15), #tblSource td:nth-child(15),
        #tblSource th:nth-child(16), #tblSource td:nth-child(16) { width: 64px; }
        #tblSource th:nth-child(10), #tblSource td:nth-child(10) { width: 72px; }
        #tblSource th:nth-child(18), #tblSource td:nth-child(18) { width: auto; min-width: 180px; }
        #tblSource th:nth-child(20), #tblSource td:nth-child(20) { width: 80px; }
        #tblSource th:nth-child(21), #tblSource td:nth-child(21) { width: 50px; }
        #tblSource td:nth-child(7) { white-space: pre-wrap; }
        .military-app-grid { max-width: 100%; overflow-x: auto; }
        #militaryExcelStatus { font-size: 12px; }
        .table-container
        {
            max-height: 500px;
            overflow: auto;
            position: relative;
        }
        #tblSource {
            border-collapse: separate;
            border-spacing: 0;
            table-layout: fixed;
            width: 100%;
            min-width: 1180px;
        }
        /* Hàng 1 */
        #tblSource thead tr:first-child th {
            position: sticky;
            top: 0;
            z-index: 20;
            height: 38px;
            background: #f5f5f5;
        }
        /* Hàng 2 */
        #tblSource thead tr:nth-child(2) th {
            position: sticky;
            top: 38px; /* bằng chiều cao hàng 1 */
            z-index: 19;
            height: 35px;
            font-size: 12px;
            background: #337fb5;
            color: white;
        }
        .table > thead > tr {
            background-color: rgb(65, 142, 214);
            background-image: none;
            color: black;
        }

        .cssTrung {
            color: seagreen !important;
        }

        #tblSource > tbody > tr > td, .table > tbody > tr > th, .table > tfoot > tr > td, .table > tfoot > tr > th, .table > thead > tr > td, .table > thead > tr > th {
            padding: unset;
        }

        #tblSource tr > td, tr > th {
            padding: unset;
            vertical-align: middle;
            text-align: center;
        }

        .sInput {
            /*border-width: 0px !important;*/
            border: 0px;
            width: 100%;
        }
        /* Du lieu khong vien; rieng o tim kiem thead co vien de de nhan biet. */
        #tblSource tbody input[type="text"],
        #tblSource tbody textarea {
            border: 0 !important;
            border-radius: 0 !important;
            box-shadow: none !important;
            box-sizing: border-box;
            min-width: 0;
            max-width: 100%;
            padding: 3px 4px;
        }
        #tblSource thead input[type="text"] {
            box-sizing: border-box;
            width: calc(100% - 8px) !important;
            min-width: 0 !important;
            max-width: 100%;
            height: 28px;
            margin: 2px 4px;
            padding: 3px 4px;
            border: 1px solid #9bbbd5 !important;
            border-radius: 4px !important;
            background: #fff;
            box-shadow: none !important;
        }
        #tblSource thead input[type="text"]:focus {
            border-color: #337ab7 !important;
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

        .military-date-filter {
            display: inline-flex;
            align-items: center;
            flex: 0 0 auto;
            gap: 4px;
            margin: 0;
            vertical-align: middle;
        }

        .military-date-filter > label {
            margin: 0;
            color: #315a77;
            font-size: 12px;
            font-weight: 700;
        }

        .military-date-picker {
            width: 130px !important;
            height: 36px;
            padding: 6px 9px;
            border: 1px solid #8eb9d6 !important;
            border-radius: 7px;
            background: #fff;
            color: #173b59;
            font-size: 13px;
            outline: 0;
            transition: border-color .18s ease, box-shadow .18s ease;
        }

        .military-date-picker:focus {
            border-color: #2388c6 !important;
            box-shadow: 0 0 0 3px rgba(35, 136, 198, .14);
        }

        .military-accepted-filter {
            flex: 0 0 135px;
            width: 135px;
            height: 34px;
            margin: 0;
            border: 1px solid #8eb9d6;
            border-radius: 6px;
            background: #fff;
            color: #173b59;
        }

        .military-date-value { display: none !important; }

        #abcxyz {
            display: flex;
            align-items: center;
            flex-wrap: wrap;
            gap: 5px;
            text-align: left !important;
            white-space: nowrap;
        }

        #abcxyz > input,
        #abcxyz > select,
        #abcxyz > button,
        #abcxyz > .btn,
        #abcxyz > label {
            flex: 0 0 auto;
            margin: 0;
        }

        #abcxyz > input.wid_50px {
            width: 46px !important;
        }

        #abcxyz > button,
        #abcxyz > .btn {
            width: auto !important;
            min-width: 88px;
            padding-left: 10px;
            padding-right: 10px;
        }

        #abcxyz > .military-toolbar-actions {
            display: flex;
            flex: 0 0 100%;
            flex-wrap: wrap;
            align-items: center;
            gap: 5px;
            padding-top: 5px;
        }

        #abcxyz > .military-toolbar-actions > button {
            flex: 0 0 auto;
            width: auto !important;
            min-width: 88px;
            margin: 0;
            padding-left: 10px;
            padding-right: 10px;
        }

        #abcxyz > .radio-inline {
            padding-left: 5px;
        }

        #abcxyz #totalsfinished {
            white-space: nowrap;
            padding: 0 8px;
            font-weight: 600;
        }

        #abcxyz #ddlPageSize {
            width: 58px !important;
        }

        caption {
            text-align: left;
            padding-bottom: 0px;
            padding-top: 0px;
        }

        #popMilitaryEdit .form-control {
            color: #333;
        }
        #popMilitaryEdit .form-group { margin-bottom: 12px; }
        #popMilitaryEdit .military-edit-hidden { display: none; }
        #popMilitaryEdit .control-label { color: #315a77; font-size: 12px; }
        #popMilitaryEdit textarea.form-control { min-height: 150px; resize: vertical; }
        #popMilitaryEdit { z-index: 2001; }
        .modal-backdrop.military-edit-backdrop { z-index: 2000; }
        #popMilitaryEdit .modal-header { position: relative; min-height: 52px; }
        #popMilitaryEdit .modal-header-actions { position: absolute; top: 9px; right: 34px; }
        #popMilitaryEdit .modal-header-actions .btn { margin-left: 5px; }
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
    <div id="abcxyz" class="well well-sm" style="text-align: center;">
        <span class="military-date-filter">
            <label for="txtFromDatePicker">FROM</label>
            <input id="txtFromDatePicker" type="text" class="military-date-picker" aria-label="Ngày bắt đầu" placeholder="dd/MM/yyyy" maxlength="10" autocomplete="off" />
            <input id="txtFromDate" data-minlenght="1" data-control="checkAccess" type="text" class="military-date-value" />
        </span>
        <input id="txtFromTime" data-minlenght="1" data-control="checkAccess" type="text"
            placeholder="select time" class="wid_50px" maxlength='4' data-number='true' value="0000" />
        <span class="military-date-filter">
            <label for="txtToDatePicker">TO</label>
            <input id="txtToDatePicker" type="text" class="military-date-picker" aria-label="Ngày kết thúc" placeholder="dd/MM/yyyy" maxlength="10" autocomplete="off" />
            <input id="txtToDate" data-minlenght="1" data-control="checkAccess" type="text" class="military-date-value" />
        </span>

        <input id="txtToTime" data-minlenght="1" data-control="checkAccess" type="text"
            placeholder="select time" class="wid_50px" maxlength='4' data-number='true' value="2359" />

        <b>HOUR :</b>
        <select id="ddlTime" class="disabled" style="width: 70px;" onchange="ddlTime_Change();">
            <option value="0">-All-</option>
            <option value="1">ETD</option>
            <option value="2">ETA</option>
            <option value="3">ATD</option>
            <option value="4">ATA</option>
        </select>

        <select id="ddlPageSize" class="disabled" style="width: 65px;">
            <option value="100">100</option>
            <option value="500">500</option>
            <option value="1000">1000</option>
            <option value="2000">2000</option>
            <option value="4000">4000</option>
            <option value="6000">6000</option>
            <option value="8000">8000</option>
        </select>

        <div class="military-toolbar-actions">
            <button type="button" id="btnSearch" class="btn btn-sm btn-primary" style="width: 100px" onclick="btnSearch_OnClick()">
                Search</button>
            <button type="button" id="btnAccepted" class="btn btn-sm btn-success" style="display: none; width: 100px"
                onclick="btnAccepted_OnClick()">
                Accepted</button>
            <button type="button" id="btnExportQsMessage" class="btn btn-sm btn-primary"
                onclick="btnExportQsMessage_OnClick()">
                Export Message</button>
            <button type="button" id="btnExportMilitaryExcel" class="btn btn-sm btn-success"
                onclick="MilitaryAppExcel.exportExcel()" title="Xuất tất cả kết quả đã lưu theo bộ lọc hiện tại">
                <i class="ace-icon fa fa-file-excel-o"></i> Export Excel</button>
            <button type="button" id="btnSendMess" class="btn btn-sm btn-primary"
                onclick="window.location.href='../MessManagement/MessManagementQS.aspx'">
                Send Mess</button>
            <span id="totalsfinished" role="status" aria-live="polite">Tổng số : <b>0</b></span>
            <button type="button" id="btnNews" class="btn btn-sm btn-primary" style="display: none; width: 100px" onclick="AddNews()">
                Add New</button>
            <button type="button" id="btnUpdateAll" class="btn btn-sm btn-primary" style="display: none; width: 100px" onclick="btnInsertList_Onclick()" aria-hidden="true">
                Update All</button>
            <span id="militaryExcelStatus" role="status" aria-live="polite"></span>
        </div>

        <!--

        <b>OPER :</b>
        <select id="ddlSelect" class="disabled" style="width: 90px;">
            <option value="0">-All-</option>
            <option value="1">QN</option>
            <option value="2">QT</option>
        </select>

        <br />
        <br />

        <b>FLIGHT :</b>
        <select id="ddlType" class="disabled" style="width: 90px;">
            <option value="0">-All-</option>
            <option value="1">QN</option>
            <option value="2">QT</option>
        </select>
        <b>FIR :</b>
        <select id="ddlFir" class="disabled" style="width: 65px;">
            <option value="0">-ALL-</option>
            <option value="1">HN</option>
            <option value="2">HCM</option>
        </select>
        <b>AIR PORT :</b>
        <input id="txtFromAir" data-control="checkAccess" type="text"
            placeholder="AIR PORT" class="wid_100px" />
        
        <b>P_SIZE :</b>-->
        <asp:Literal ID="lit" runat="server"></asp:Literal>
    </div>
    <div id="abcxyzd" class="well well-sm" style="text-align: left; display: none">
        <button type="button" id="btnUpdateList" class="btn btn-sm btn-primary" style="width: 90px" onclick="btnUpdateList_Onclick()">
            Update</button>
        <button type="button" id="btnDeleteByChecked" class="btn btn-sm btn-primary" style="width: 90px" onclick="btnDeleteByChecked_Onclick()">
            Delete</button>
        <!--<button type="button" id="btnMove55" class="btn btn-sm btn-primary" style="width: 90px" onclick="myFunction()">
            Sort</button>-->
        <button type="button" id="btnClearSearch" class="btn btn-sm btn-primary" style="width: 90px" onclick="btnClearValue_OnClick()">
            Clear Search</button>

        <button type="button" id="btnExport" class="btn btn-sm btn-primary" style="width: 135px" onclick="LoadDataGrid_Export()">
            Export Excel</button>

        <button type="button" id="btnExport80" class="btn btn-sm btn-primary" style="width: 135px" onclick="LoadDataGrid_ExportCancel()">
            Export Excel Cancel</button>
        <button type="button" id="btnExport801" class="btn btn-sm btn-primary" style="width: 135px" onclick="ExportBravo()">
            Export Bravo</button>
    </div>

    <label class="radio-inline" style="display: none;">
        <input id="chkKhb" checked onchange="chkKhb_CheckedChanged();" type="radio" style="display: none;" name="optradio" />HOÀN THÀNH</label>
    <!--<label class="radio-inline">
                <input id="chkQndi" onchange="chkQndi_CheckedChanged();" type="radio" name="optradio" />QUỐC NỘI ĐI</label>
             <label class="radio-inline">
                <input id="chkQtve" onchange="chkQtve_CheckedChanged();" type="radio" name="optradio" />QUỐC TẾ VỀ</label>
             <label class="radio-inline">
                <input id="chkChot" onchange="chkChot_CheckedChanged();" type="radio" name="optradio" />CHỐT SỐ LIỆU</label>-->
    <label class="radio-inline" style="display: none;">
        <input id="chkKhbDelete" onchange="chkKhbDelete_CheckedChanged();" type="radio" name="optradio" />CANCEL
    </label>

    <div id="exportid" runat="server" class="military-app-grid">

        <table id="tblSource" class="table table-bordered">
            <caption>
            </caption>
            <thead>
                <tr style="background-color: unset" isinsertflight="true" id="n0">

                    <th>
                        <div class="action-buttons">
                        </div>
                    </th>
                    <th></th>
                    <th>
                        <input id="txtOper" class="wid_75px" type="text" /></th>
                    <th>
                        <input id="txtFLIGHTDATE" class="wid_85px" type="text" /></th>
                    <th>
                        <input id="txtCALLSIGN" class="wid_75px" type="text" /></th>
                    <th>
                        <input id="txtFROM_AIRP" class="wid_60px" type="text" />
                    </th>
                    <th>
                        <input id="txtTO_AIRP" class="wid_60px" type="text" />
                    </th>
                    <th>
                        <input id="txtVia" class="wid_60px" type="text" />
                    </th>
                    <th>
                        <input id="txtETD" class="wid_60px" type="text" /></th>
                    <th>
                        <input id="txtRegis" class="wid_75px" type="text" /></th>
                    <th>
                        <input id="txtRCraf" class="wid_75px" type="text" /></th>
                    <th>
                        <input id="txtFCraf" class="wid_75px" type="text" /></th>
                    <th>
                        <input id="txtPurpose" class="wid_75px" type="text" /></th>
                    <th>
                        <input id="txtP_TYPE" class="wid_70px" type="text" /></th>
                    <th>
                        <input id="txtATD" class="wid_60px" type="text" /></th>
                    <th>
                        <input id="txtATA" class="wid_60px" type="text" /></th>
                    <th>
                        <input id="txtFPLVia" class="wid_60px" type="text" />
                    </th>
                    <th>
                        <input id="txtREMARK" class="wid_80px" type="text" /></th>
                    <th>
                        <input id="txtETA" class="wid_60px" type="text" /></th>
                    <th></th>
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
                    <th data-sort="1" onclick="sortOnclick(this);">FLIGHTDATE</th>
                    <th data-sort="1" onclick="sortOnclick(this);">CALLSIGN</th>
                    <th data-sort="1" onclick="sortOnclick(this);">FROM</th>
                    <th data-sort="1" onclick="sortOnclick(this);">TO</th>
                    <th data-sort="1" onclick="sortOnclick(this);">VIA</th>
                    <th data-sort="1" onclick="sortOnclick(this);">ETD</th>
                    <th data-sort="1" onclick="sortOnclick(this);">REGIS</th>
                    <th data-sort="1" onclick="sortOnclick(this);">R_CRAFT</th>
                    <th data-sort="1" onclick="sortOnclick(this);">F_CRAFT</th>
                    <th data-sort="1" onclick="sortOnclick(this);">PURPOSE</th>
                    <th data-sort="1" onclick="sortOnclick(this);">P_TYPE</th>
                    <th data-sort="1" onclick="sortOnclick(this);">ATD</th>
                    <th data-sort="1" onclick="sortOnclick(this);">ATA</th>
                    <th data-sort="1" onclick="sortOnclick(this);">FPL_VIA</th>
                    <th data-sort="1" onclick="sortOnclick(this);">REMARK</th>
                    <th data-sort="1" onclick="sortOnclick(this);">ETA</th>
                    <th data-sort="1" onclick="sortOnclick(this);">LASTUSER</th>

                    <th></th>
                </tr>
            </thead>
            <tbody></tbody>
        </table>

    </div>
    <div id="popMilitaryEdit" class="modal fade" role="dialog" tabindex="-1" aria-labelledby="militaryEditTitle">
        <div class="modal-dialog modal-lg" role="document">
            <div class="modal-content">
                <div class="modal-header">
                    <button type="button" class="close" data-dismiss="modal" aria-label="Đóng"><span aria-hidden="true">&times;</span></button>
                    <h4 id="militaryEditTitle" class="modal-title">Edit Flight</h4>
                    <div class="modal-header-actions">
                        <button type="button" id="btnSaveMilitaryEdit" class="btn btn-primary btn-sm" onclick="saveMilitaryEdit()"><i class="glyphicon glyphicon-floppy-disk"></i> Save and Close</button>
                        <button type="button" class="btn btn-default btn-sm" data-dismiss="modal">Cancel</button>
                    </div>
                </div>
                <div class="modal-body">
                    <div class="row">
                        <div class="col-sm-4 form-group"><label class="control-label" for="editOper">OPER</label><input id="editOper" class="form-control" type="text" /></div>
                        <div class="col-sm-3 form-group"><label class="control-label" for="editFlightDate">FLIGHTDATE</label><input id="editFlightDate" class="form-control" type="text" maxlength="10" placeholder="dd-MM-yyyy" /></div>
                        <div class="col-sm-5 form-group"><label class="control-label" for="editCallsign">CALLSIGN</label><input id="editCallsign" class="form-control" type="text" maxlength="1000" /></div>
                        <div class="col-sm-6 form-group"><label class="control-label" for="editFrom">FROM <span class="text-danger">*</span></label><textarea id="editFrom" class="form-control" maxlength="1000" rows="7" required="required"></textarea></div>
                        <div class="col-sm-6 form-group"><label class="control-label" for="editTo">TO</label><textarea id="editTo" class="form-control" maxlength="1000" rows="7"></textarea></div>
                        <div class="col-sm-6 form-group"><label class="control-label" for="editVia">Flight Level</label><input id="editVia" class="form-control" type="text" /></div>
                        <div class="col-sm-6 form-group"><label class="control-label" for="editEtd">ETD</label><input id="editEtd" class="form-control" type="text" maxlength="6" /></div>
                        <div class="col-sm-4 form-group military-edit-hidden"><input id="editRegis" class="form-control" type="text" /></div>
                        <div class="col-sm-4 form-group military-edit-hidden"><input id="editRCraft" class="form-control" type="text" /></div>
                        <div class="col-sm-4 form-group military-edit-hidden"><input id="editFCraft" class="form-control" type="text" /></div>
                        <div class="col-sm-4 form-group military-edit-hidden"><input id="editPurpose" class="form-control" type="text" /></div>
                        <div class="col-sm-4 form-group military-edit-hidden"><input id="editPType" class="form-control" type="text" /></div>
                        <div class="col-sm-4 form-group military-edit-hidden"><input id="editAtd" class="form-control" type="text" /></div>
                        <div class="col-sm-4 form-group military-edit-hidden"><input id="editAta" class="form-control" type="text" /></div>
                        <div class="col-sm-4 form-group military-edit-hidden"><input id="editFplVia" class="form-control" type="text" /></div>
                        <div class="col-sm-12 form-group"><label class="control-label" for="editRemark">REMARK</label><input id="editRemark" class="form-control" type="text" /></div>
                    </div>
                </div>
            </div>
        </div>
    </div>
    <br />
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
	        
            $.each(data.ListValue, function (a, b) {
                var deleteAction = "<a href=\"#\" class=\"military-delete-action\" data-toggle=\"tooltip\" title=\"Xóa chuyến bay\" onclick=\"btnDeleteOnclick(" + b.FLIGHT_ID + "); return false;\"><i id=\"btnDeleteRemark" + b.FLIGHT_ID + "\" class=\"ace-icon fa fa-trash-o bigger-130\"></i></a>";
                var editAction = "<a href=\"#\" data-toggle=\"tooltip\" title=\"Sửa chuyến bay\" onclick=\"editMilitaryAppFlight(this); return false;\"><i class=\"ace-icon fa fa-pencil bigger-130\"></i></a>";
                 
                kq += "<tr id='" + b.FLIGHT_ID + "' data-isUpdate='false' onmouseover='rowId=" + b.FLIGHT_ID + ";' onmouseout='rowId=0;'>"

                        + "<td id='b_" + b.RNUM + "'>" + stt + "</td>"
                       
                        + "<td><input type=\"checkbox\" id='chk_" + b.CALLSIGN + "' /></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtOper" + a + "' data-oldValue='" + returnEmpty(b.OPER) + "' value='" + returnEmpty(b.OPER) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' data-minlenght='1' maxlength=\"10\" class='sInput' id='txtFLIGHTDATE" + a + "' data-oldValue='" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "' value='" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "' onblur='checkIsUpdate(this)' /></td>"
                        + "<td><input type='text' data-control='_updateAll' data-minlenght='2' maxlength='1000' class='sInput' id='txtCALLSIGN" + a + "' data-oldValue='" + returnEmpty(b.CALLSIGN) + "' value='" + returnEmpty(b.CALLSIGN) + "' onblur='checkIsUpdate(this)' /></td>"
                        + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInput' id='txtFROM_AIRP" + a + "' data-oldValue='" + returnEmpty(b.FROM_AIRP) + "' value='" + returnEmpty(b.FROM_AIRP) + "' onblur='checkIsUpdate(this)' /></td>"
                        + "<td><textarea data-control='_updateAll' class='sInput' id='txtTO_AIRP" + a + "' maxlength='1000' data-oldValue='" + returnEmpty(b.TO_AIRP) + "' onblur='checkIsUpdate(this)'>" + returnEmpty(b.TO_AIRP) + "</textarea></td>"
                        + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtVIA" + a + "' data-oldValue='" + returnEmpty(b.VIA) + "' value='" + returnEmpty(b.VIA) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtETD" + a + "' data-oldValue='" + returnEmpty(b.ETD) + "' value='" + returnEmpty(b.ETD) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtRegis" + a + "' data-oldValue='" + returnEmpty(b.REGIS) + "' value='" + returnEmpty(b.REGIS) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtRCRAFT" + a + "' data-oldValue='" + returnEmpty(b.RCRAFT) + "' value='" + returnEmpty(b.RCRAFT) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtFCRAFT" + a + "' data-oldValue='" + returnEmpty(b.FCRAFT) + "' value='" + returnEmpty(b.FCRAFT) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtPurpose" + a + "' data-oldValue='" + returnEmpty(b.PURPOSE) + "' value='" + returnEmpty(b.PURPOSE) + "' onblur='checkIsUpdate(this)'/></td>"

                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtP_TYPE" + a + "' data-oldValue='" + returnEmpty(b.P_TYPE) + "' value='" + returnEmpty(b.P_TYPE) + "' onblur='checkIsUpdate(this)'/></td>"

                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtATD" + a + "' data-oldValue='" + returnEmpty(b.ATD) + "'  value='" + returnEmpty(b.ATD) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtATA" + a + "' data-oldValue='" + returnEmpty(b.ATA) + "'  value='" + returnEmpty(b.ATA) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtFPLVIA" + a + "' data-oldValue='" + returnEmpty(b.FPLVIA) + "' value='" + returnEmpty(b.FPLVIA) + "' onblur='checkIsUpdate(this)'/></td>"

                        + "<td><input type='text' data-control='_updateAll' class='sInput' id='txtREMARK" + a + "'  data-oldValue='" + returnEmpty(b.REMARK) + "' value='" + returnEmpty(b.REMARK) + "' onblur='checkIsUpdate(this)' data-toggle='tooltip' data-placement='top' title ='" + returnEmpty(b.REMARK) + "'/></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtETA" + a + "' data-oldValue='" + returnEmpty(b.ETA) + "'  value='" + returnEmpty(b.ETA) + "' onblur='checkIsUpdate(this)'/></td>"
                        + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' id='txtLastUser" + a + "' data-oldValue='" + returnEmpty(b.USERCREATE) + "'  value='" + returnEmpty(b.USERCREATE) + "' onblur='checkIsUpdate(this)'/></td>"

                        + "<td style=\"white-space: nowrap;\">"
                        + "<div class=\"action-buttons\">"
                        + editAction
                        + deleteAction
                        + "</div>"
                        + "</td>"
                        + "</tr>";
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
                kq += "<tr>"
                   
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
        function LoadDataGrid() {

            var _urlPath = "";
           // _urlPath: urlApi + "api/ApiExtension/ExcuteReturnInt?packageName=A_TEST_SEARCH&storeName=sp_ListFinishedFlight";
            //if ((parseInt(ddlOPer_ID.value) == 0) && (parseInt(ddlTypeFlight.value) == 0))
            //    _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_KHUNGTIME";
            //else if ((parseInt(ddlOPer_ID.value) == 1) && (parseInt(ddlTypeFlight.value) == 0))
            //    _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_HANG_QNOI";
            //else if ((parseInt(ddlOPer_ID.value) == 2) && (parseInt(ddlTypeFlight.value) == 0))
            //    _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_HANG_QTE";
            //else if ((parseInt(ddlOPer_ID.value) == 0) && (parseInt(ddlTypeFlight.value) == 1)) {
            //    _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_BAY_QNOI";
            //}
            //else if ((parseInt(ddlOPer_ID.value) == 0) && (parseInt(ddlTypeFlight.value) == 2))
            //    _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_BAY_QTE";
            //else if ((parseInt(ddlOPer_ID.value) == 1) && (parseInt(ddlTypeFlight.value) == 1))
            //    _urlPath = "api/FinishedFlights/GET_FIN_FLIGHTS_HQN_BAY_QNOI";
            //else if ((parseInt(ddlOPer_ID.value) == 1) && (parseInt(ddlTypeFlight.value) == 2))
            //    _urlPath = "api/FinishedFlights/GET_FIN_FLIGHTS_HQN_BAY_QTE";
            //else if ((parseInt(ddlOPer_ID.value) == 2) && (parseInt(ddlTypeFlight.value) == 1))
            //    _urlPath = "api/FinishedFlights/GET_FIN_FLIGHTS_HQT_BAY_QNOI";
            //else if ((parseInt(ddlOPer_ID.value) == 2) && (parseInt(ddlTypeFlight.value) == 2))
            //    _urlPath = "api/FinishedFlights/GET_FIN_FLIGHTS_HQT_BAY_QTE";

            var FROMDATE = $('#txtFromDate').val().replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1');
            var TODATE = $('#txtToDate').val().replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1');
            var FROM_AIRP = $('#txtFROM_AIRP').val();
            var TO_AIRP = $('#txtTO_AIRP').val();

            var requestData = GetObjectSearch();
            console.log('[GET_FINISHED_FLIGHTS_MINITARY] Request:', requestData);

            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=GET_FINISHED_FLIGHTS_MINITARY",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                data: JSON.stringify(requestData),
                //data: JSON.stringify({ P_FROMDATE: FROMDATE, P_TODATE: TODATE, P_FROM_AIRP: FROM_AIRP, P_TO_AIRP: TO_AIRP }),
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
                    /*
                    $('#tblSource input[data-control="_updateAll"]').each(function (a, b) {
                        if ($(b).prop('id').indexOf('txtPERMDATE') == -1 && $(b).prop('id').indexOf('txtFLIGHTDATE') == -1)
                            $(b).ValidateTip();
                        else $(b).multiDate();
                    });
                    $("#tblSource td").click(function () {
                        $('#tblSource tbody tr').removeClass('select');
                        $('#tblSource tbody tr').eq(parseInt($(this).parent().index())).addClass('select');
                    });*/

                },
            }).done(function (data) {
                console.log('[GET_FINISHED_FLIGHTS_MINITARY] Response:', data);

                if (!data || data.ListValue == null || data.ListValue.length == 0) {
                    $('#tblSource tbody tr').remove();
                    $('#tblSource').attr('data-total', 0);
                    $("#totalsfinished").html("Tổng số : <b>0</b>");
                    return;
                }
             
                $('#tblSource tbody tr').remove();
                $('#tblSource').attr('data-total', data.ListValue[0]['SUMRECORD']);
                var strAppend = Render2Table(data);
                $('#tblSource tbody').append(strAppend);
                $("#totalsfinished").html("Tổng số : <b>" + data.ListValue[0]['SUMRECORD'] + "</b>");
            }).fail(function (xhr, textStatus, errorThrown) {
                console.error(
                    '[GET_FINISHED_FLIGHTS_MINITARY] Request failed:',
                    {
                        status: xhr.status,
                        textStatus: textStatus,
                        error: errorThrown,
                        response: xhr.responseJSON || xhr.responseText
                    }
                );

                $('#tblSource tbody tr').remove();
                $('#tblSource').attr('data-total', 0);
                $("#totalsfinished").html("Tổng số : <b>0</b>");
                alert('Không tải được dữ liệu chuyến bay quân sự. Vui lòng xem Console để biết chi tiết.');
            });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
        }

        function LoadDataGrid_Finished_QNDI() {

           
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
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/FinishedFlights/GET_FINISHED_F_NOTCOMPLATE",
		//url: urlApi + "api/ApiExtension/ExcuteTable?packageName=FINISH_FLIGHTS_PKG&storeName=GET_FINISHED_F_NOTCOMPLATE",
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
                if (data.ListValue == null) {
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




        function GetObjectSearch(preservePaging) {
            var _obj = {};
            var currentPageIndex;

            if (isSearch && !preservePaging) {
                $('#tblSource').attr('data-pageIndex', 1);
            }

            currentPageIndex = parseInt($('#tblSource').attr('data-pageIndex'), 10);
            if (isNaN(currentPageIndex) || currentPageIndex < 1) {
                currentPageIndex = 1;
                if (!preservePaging) $('#tblSource').attr('data-pageIndex', currentPageIndex);
            }

            _obj['P_PAGESIZE'] = parseInt(ddlPageSize.value, 10);
            _obj['P_PAGEINDEX'] = currentPageIndex - 1;
            _obj['P_CALLSIGN'] = $.trim($('#txtCALLSIGN').val());
            _obj['P_REGIS'] = $.trim($('#txtRegis').val());
            _obj['P_FROM_AIRP'] = $('#txtFROM_AIRP').val();
            _obj['P_TO_AIRP'] = $('#txtTO_AIRP').val();
            _obj['P_PURPOSE'] = $.trim($('#txtPurpose').val());

            _obj['P_OPER'] = $.trim($('#txtOper').val());


            _obj['P_FCRAFT'] = $('#txtFCraf').val();
            _obj['P_RCRAFT'] = $('#txtRCraf').val();

            _obj['P_P_TYPE'] = $('#txtP_TYPE').val();

            _obj['P_VIA'] = $.trim($('#txtVia').val());
            _obj['P_FPLVIA'] = $.trim($('#txtFPLVia').val());
            _obj['P_REMARK'] = $('#txtREMARK').val();
            _obj['P_ETA'] = $('#txtETA').val();
            _obj['P_ETD'] = $('#txtETD').val();
            _obj['P_ATA'] = $('#txtATA').val();
            _obj['P_ATD'] = $('#txtATD').val();
            _obj['P_ISACCEPTED'] = 1;

            _obj['P_STARTDATE'] = $('#txtFromDate').val();
            _obj['P_FINISHDATE'] = $('#txtToDate').val();
            _obj['P_KHUNGGIO1'] = $('#txtFromTime').val();
            _obj['P_KHUNGGIO2'] = $('#txtToTime').val();

            _obj['P_CAT_HA'] = parseInt(ddlTime_ID.value, 10) || 0;


            if (!preservePaging) isSearch = false;
            return _obj;
        }

        function btnAccepted_OnClick() {
            if (!syncMilitarySearchDates(true)) return;
            var startDateIso = $('#txtFromDatePicker').val();
            var finishDateIso = $('#txtToDatePicker').val();
            startDateIso = militaryDateToIso(startDateIso);
            finishDateIso = militaryDateToIso(finishDateIso);

            var startDate = militaryDateToDisplay(startDateIso);
            var finishDate = militaryDateToDisplay(finishDateIso);
            var message = 'Accepted toàn bộ chuyến bay quân sự từ '
                + startDate + ' đến ' + finishDate + '?';

            if (!confirm(message)) {
                return;
            }

            $('#btnAccepted').prop('disabled', true);

            $.ajax({
                method: 'PUT',
                url: urlApi
                    + 'api/ApiExtension/ExcuteReturnInt'
                    + '?packageName=A_TEST_SEARCH'
                    + '&storeName=ACCEPT_FIN_FLIGHTS_MILITARY',
                contentType: 'application/json; charset=utf-8',
                dataType: 'json',
                data: JSON.stringify({
                    P_STARTDATE: startDate,
                    P_FINISHDATE: finishDate,
                    P_USER: '<%= _user.UserName.ToString()%>'
                })
            }).done(function (data) {
                var updatedRows = data && data.Code === '00'
                    ? parseInt(data.ListValue, 10)
                    : -1;

                if (isNaN(updatedRows) || updatedRows < 0) {
                    console.error('[ACCEPT_FIN_FLIGHTS_MILITARY] Response:', data);
                    alert('Accepted không thành công. Vui lòng xem Console để biết chi tiết.');
                    return;
                }

                alert('Accepted thành công ' + updatedRows + ' chuyến bay.');
                btnSearch_OnClick();
            }).fail(function (xhr, textStatus, errorThrown) {
                console.error(
                    '[ACCEPT_FIN_FLIGHTS_MILITARY] Request failed:',
                    {
                        status: xhr.status,
                        textStatus: textStatus,
                        error: errorThrown,
                        responseText: xhr.responseText
                    }
                );
                alert('Không thể thực hiện Accepted. Vui lòng xem Console để biết chi tiết.');
            }).always(function () {
                $('#btnAccepted').prop('disabled', false);
            });
        }

        function updateQsExportButtonState() {
            $('#btnExportQsMessage').prop('disabled', false);
        }

        function getQsExportErrorText(response) {
            var message = response && (
                response.Message || response.message || response.ExceptionMessage
                || response.exceptionMessage || response.ErrorMessage || response.error
            );
            if (!message && response && response.ListValue != null
                && String(response.ListValue) !== '-1') {
                message = response.ListValue;
            }
            return message ? ' Chi tiết: ' + String(message).substring(0, 500) : '';
        }

        function btnExportQsMessage_OnClick() {
            var selectedFlightIds = $('#tblSource tbody input[type="checkbox"]:checked')
                .map(function () {
                    return $(this).closest('tr').attr('id');
                })
                .get()
                .filter(function (id) {
                    return /^\d+$/.test(id || '');
                });

            if (selectedFlightIds.length === 0) {
                alert('Vui lòng chọn ít nhất một chuyến bay để Export Message.');
                return;
            }

            if (!syncMilitarySearchDates(true)) return;
            var startDateIso = militaryDateToIso($('#txtFromDatePicker').val());
            var finishDateIso = militaryDateToIso($('#txtToDatePicker').val());

            var startDate = militaryDateToDisplay(startDateIso);
            var finishDate = militaryDateToDisplay(finishDateIso);

            if (!confirm(
                'Export ' + selectedFlightIds.length + ' chuyến bay đã chọn từ '
                + startDate + ' đến ' + finishDate
                + ' thành QS MESSAGE?'
            )) {
                return;
            }

            $('#btnExportQsMessage').prop('disabled', true);

            $.ajax({
                method: 'PUT',
                url: urlApi
                    + 'api/ApiExtension/ExcuteReturnInt'
                    + '?packageName=QS_MESSAGE_PKG'
                    + '&storeName=EXPORT_QS_PLAN_MESSAGE',
                contentType: 'application/json; charset=utf-8',
                dataType: 'json',
                data: JSON.stringify({
                    P_STARTDATE: startDate,
                    P_FINISHDATE: finishDate,
                    P_FLIGHTIDS: selectedFlightIds.join(','),
                    P_USER: '<%= _user.UserName.ToString()%>'
                })
            }).done(function (data) {
                var responseCode = data == null || data.Code == null ? '' : String(data.Code);
                var isSuccess = responseCode === '00' || responseCode === '0';
                var exportedFlights = isSuccess
                    ? parseInt(data.ListValue, 10)
                    : -1;

                if (isNaN(exportedFlights) || exportedFlights < 0) {
                    console.error('[EXPORT_QS_PLAN_MESSAGE] Response:', data);
                    alert('Export QS MESSAGE không thành công.' + getQsExportErrorText(data));
                    return;
                }

                alert(
                    'Đã Export ' + exportedFlights
                    + ' chuyến bay thành QS MESSAGE.'
                );
            }).fail(function (xhr, textStatus, errorThrown) {
                console.error(
                    '[EXPORT_QS_PLAN_MESSAGE] Request failed:',
                    {
                        status: xhr.status,
                        textStatus: textStatus,
                        error: errorThrown,
                        responseText: xhr.responseText
                    }
                );
                var responseError = xhr.responseJSON || {};
                var detail = getQsExportErrorText(responseError);
                if (!detail && xhr.responseText) {
                    detail = ' Chi tiết: ' + String(xhr.responseText).substring(0, 500);
                }
                alert('Không thể Export QS MESSAGE.' + detail);
            }).always(function () {
                updateQsExportButtonState();
            });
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
        function UpdateFlightAll(){
           const local_date = new Date().toLocaleString();
           var $lis = $('tr[data-isUpdate="true"]');
            if ($lis.length == 0) { alert('No Update.'); return; };
            var d = checkValidCustomMinlenght('_updateAll');
            if (!d) return;
            var c = 0;
            $.each($lis, function (a, b) {
                var _obj = {};
                _obj['P_FLIGHT_ID'] = '0';
                _obj['P_FLIGHTDATE'] = $($(b).find('[id^="txtFLIGHTDATE"]')[0]).val().replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1');
                _obj['P_OPER'] = $($(b).find('[id^="txtOper"]')[0]).val();
                _obj['P_CALLSIGN'] = $($(b).find('[id^="txtCALLSIGN"]')[0]).val();
                _obj['P_REGIS'] = $($(b).find('[id^="txtRegis"]')[0]).val();
                _obj['P_RCRAFT'] = $($(b).find('[id^="txtRcraf"]')[0]).val();
                _obj['P_FCRAFT'] = $($(b).find('[id^="txtFcraf"]')[0]).val();
                _obj['P_PURPOSE'] = $($(b).find('[id^="txtPurpose"]')[0]).val();
                _obj['P_PTYPE'] = $($(b).find('[id^="txtP_TYPE"]')[0]).val();
                _obj['P_FROM_AIRP'] = $($(b).find('[id^="txtFROM_AIRP"]')[0]).val();
                _obj['P_TO_AIRP'] = $($(b).find('[id^="txtTO_AIRP"]')[0]).val();
                _obj['P_ATD'] = $($(b).find('[id^="txtATD"]')[0]).val();
                _obj['P_ATA'] = $($(b).find('[id^="txtATA"]')[0]).val();
                _obj['P_VIA'] = $($(b).find('[id^="txtVia"]')[0]).val();
                _obj['P_FPLVIA'] = $($(b).find('[id^="txtFPLVia"]')[0]).val();
                _obj['P_ETD'] = $($(b).find('[id^="txtETD"]')[0]).val();
                _obj['P_ETA'] = $($(b).find('[id^="txtETA"]')[0]).val();
                
                _obj['P_USERCREATE'] = '<%= _user.UserName.ToString()%>';
                _obj['P_DATECREATE'] = local_date;
                _obj['P_REMARK'] = $($(b).find('[id^="txtREMARK"]')[0]).val();
             
                var $request = $.ajax({
                    async: false,
                    method: "Put",
                    //url: urlApi + "api/FinishedFlights/Delete/" + id,
                    url: urlApi + "api/ApiExtension/ExcuteReturnInt?packageName=A_TEST_SEARCH&storeName=sp_UpdateFinishedFlight",
                    data: JSON.stringify(_obj)
                }).always(function (data) {
                    if (data.Code != -1) c++;
                });
            });
            alert('Update sussess: ' + c + '/' + $lis.length);
            btnSearch_OnClick();
        }

        function btnInsertList_Onclick() {
            const local_date = new Date().toLocaleString();
            var $lis = $('tr[data-isInsert="true"]');
            if ($lis.length == 0) { alert('No Insert.'); return; };
            var d = checkValidCustomMinlenght('_updateAll');
            if (!d) return;
            var c = 0;
            $.each($lis, function (a, b) {
                var _obj = {};
                _obj['P_FLIGHT_ID'] = '0';
                _obj['P_FLIGHTDATE'] = $($(b).find('[id^="txtFLIGHTDATE"]')[0]).val().replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1');
                _obj['P_OPER'] = $($(b).find('[id^="txtOper"]')[0]).val();
                _obj['P_CALLSIGN'] = $($(b).find('[id^="txtCALLSIGN"]')[0]).val();
                _obj['P_REGIS'] = $($(b).find('[id^="txtRegis"]')[0]).val();
                _obj['P_RCRAFT'] = $($(b).find('[id^="txtRcraf"]')[0]).val();
                _obj['P_FCRAFT'] = $($(b).find('[id^="txtFcraf"]')[0]).val();
                _obj['P_PURPOSE'] = $($(b).find('[id^="txtPurpose"]')[0]).val();
                _obj['P_PTYPE'] = $($(b).find('[id^="txtP_TYPE"]')[0]).val();
                _obj['P_FROM_AIRP'] = $($(b).find('[id^="txtFROM_AIRP"]')[0]).val();
                _obj['P_TO_AIRP'] = $($(b).find('[id^="txtTO_AIRP"]')[0]).val();
                _obj['P_ATD'] = $($(b).find('[id^="txtATD"]')[0]).val();
                _obj['P_ATA'] = $($(b).find('[id^="txtATA"]')[0]).val();
                _obj['P_VIA'] = $($(b).find('[id^="txtVia"]')[0]).val();
                _obj['P_FPLVIA'] = $($(b).find('[id^="txtFPLVia"]')[0]).val();
                _obj['P_ETD'] = $($(b).find('[id^="txtETD"]')[0]).val();
                _obj['P_ETA'] = $($(b).find('[id^="txtETA"]')[0]).val();
                
                _obj['P_USERCREATE'] = '<%= _user.UserName.ToString()%>';
                _obj['P_DATECREATE'] = local_date;
                _obj['P_REMARK'] = $($(b).find('[id^="txtREMARK"]')[0]).val();
                console.log(_obj);
                console.log(_obj);
                var $request = $.ajax({
                    async: false,
                    method: "Put",
                    //url: urlApi + "api/FinishedFlights/Delete/" + id,
                    url: urlApi + "api/ApiExtension/ExcuteReturnInt?packageName=A_TEST_SEARCH&storeName=sp_InsertFinishedFligh",
                    data: JSON.stringify(_obj)
                }).always(function (data) {
                    if (data.Code != -1) c++;
                });
            });
            alert('Insert sussess: ' + c + '/' + $lis.length);
            btnSearch_OnClick();
        }

            function btnUpdateList_Onclick() {
                var $lis = $('tr[data-isUpdate="true"]');
                if ($lis.length == 0) { alert('No update.'); return; };
                var d = checkValidCustomMinlenght('_updateAll');
                if (!d) return;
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

        
            function btnSendOnclick(id) {
                var result = confirm("Do you want send?");
                if (result) {
                    var $request = $.ajax({
                        async: false,
                        method: "Put",
                        //url: urlApi + "api/FinishedFlights/Delete/" + id,
                        url: urlApi + "api/ApiExtension/ExcuteReturnInt?packageName=A_TEST_SEARCH&storeName=sp_SendFinishedFlight",
                        data: JSON.stringify({ P_FLIGHT_ID: id, P_USER: '<%= _user.UserName.ToString()%>' }),
                    }).always(function (data) {
                        if (data.Code != -1) {
                            $('#' + id).remove();
                            alert('Send sussess!');
                            btnSearch_OnClick();
                        } else alert('Send error!');
                    });
                }
            }
            function btnDeleteOnclick(id) {
                var result = confirm("Do you want delete?");
                if (result) {
                    var $request = $.ajax({
                        async: false,
                        method: "Put",
                        //url: urlApi + "api/FinishedFlights/Delete/" + id,
                        url: urlApi + "api/ApiExtension/ExcuteReturnInt?packageName=A_TEST_SEARCH&storeName=sp_DeleteFinishedFlight",
                        data: JSON.stringify({ P_FLIGHT_ID: id, P_USER: '<%= _user.UserName.ToString()%>' }),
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
                pageSize = parseInt(ddlPageSize.value);
                $("#totalsfinished").html("Tổng số : <b>0</b>");
                $('#tblSource').attr('data-pageIndex', 1);
                isSearch = true;
                btnSearch_Full();
            }
            function chkKhbDelete_CheckedChanged() {
                pageSize = parseInt(ddlPageSize.value);
                $("#totalsfinished").html("Tổng số : <b>0</b>");
                $('#tblSource').attr('data-pageIndex', 1);
                isSearch = true;
                btnSearch_Full();
            }
            function chkQndi_CheckedChanged() {
                pageSize = parseInt(ddlPageSize.value);
                $("#totalsfinished").html("Tổng số : <b>0</b>");
                $('#tblSource').attr('data-pageIndex', 1);
                isSearch = true;
                btnSearch_Full();
            }
            function chkQtve_CheckedChanged() {
                pageSize = parseInt(ddlPageSize.value);
                $("#totalsfinished").html("Tổng số : <b>0</b>");
                $('#tblSource').attr('data-pageIndex', 1);
                isSearch = true;
                btnSearch_Full();
            }
            function chkChot_CheckedChanged() {
                pageSize = parseInt(ddlPageSize.value);
                $("#totalsfinished").html("Tổng số : <b>0</b>");
                $('#tblSource').attr('data-pageIndex', 1);
                isSearch = true;
                btnSearch_Full();
            }
            function btnSearch_OnClick() {
                btnSearch_Full();
            }
            function btnExportexcel_OnClick() {
                var FROMDATE = $('#txtFromDate').val().replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1');
                var TODATE = $('#txtToDate').val().replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1');

                var $request = $.ajax({
                    method: "PUT",
                    url: urlApi + "api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=sp_ListFinishedFlight",
                    data: JSON.stringify({ P_FROMDATE: FROMDATE, P_TODATE: TODATE }),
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

                    var strAppend = RenderTableKhExportExcel(data);

                    var strHtml = "<table id='tblSourceExport' class='table table-bordered'>";
                    strHtml += "<thead style='color: red'>"
                            + "<tr>"
                            + "<th>No</th>"
                            + "<th>OPER</th>"
                            + "<th>FLIGHTDATE</th>"
                            + "<th>CALLSIGN</th>"
                            + "<th>REGIS</th>"
                            + "<th>R_CRAFT</th>"
                            + "<th>F_CRAFT</th>"
                            + "<th>PURPOSE</th>"
                            + "<th>P_TYPE</th>"
                            + "<th>FROM</th>"
                            + "<th>TO</th>"
                       
                            + "<th>ATD</th>"
                            + "<th>ATA</th>"
                            + "<th>VIA</th>"
                            + "<th>FPL_VIA</th>"
                            + "<th>REMARK</th>"
                       
                            + "<th>ETD</th>"
                            + "<th>ETA</th>"
                            + "</tr>"
                            + "</thead>"
                            + strAppend
                            + "<tbody>"
                            + "</tbody>"
                            + "</table>";


                    generate_excel(strHtml);


                });
                $request.onreadystatechange = null;
                $request.abort = null;
                $request = null;



           
            }
        

            function btnSearch_Full() {
                /*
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
                */
                if (!syncMilitarySearchDates(true)) return;
                btnSearch();
            }
            function btnSearch() {
                pageSize = parseInt(ddlPageSize.value);
                $("#totalsfinished").html("Tổng số : <b>0</b>");
                isSearch = true;
                LoadDataGrid();

            }

            function btnClearValue_OnClick() {
                $('#txtCALLSIGN').val('');
                $('#txtRegis').val('');
                $('#txtFROM_AIRP').val('');
                $('#txtTO_AIRP').val('');
                $('#txtETD').val('');
                $('#txtETA').val('');
                $('#txtDATE_OLD').val('');
                $('#txtFLIGHTDATE').val('');
                $('#txtATD').val('');
                $('#txtATA').val('');
                $('#txtPERMTYPE').val('');
                $('#txtOper').val('');
                $('#txtRCraf').val('');
                $('#txtFCraf').val('');
                $('#txtPurpose').val('');
                $('#txtP_TYPE').val('');
                $('#txtLASTUSER').val('');
                $('#txtVia').val('');
                $('#txtREMARK').val('');
                $('#txtFPLVia').val('');
                ddlTime_ID.selectedIndex = 0;
                updateQsExportButtonState();
                if (ddlOPer_ID) ddlOPer_ID.selectedIndex = 0;
                if (ddlTypeFlight) ddlTypeFlight.selectedIndex = 0;
                ddlPageSize.selectedIndex = 0;
                document.getElementById("txtFromTime").disabled = 'true';
                document.getElementById("txtToTime").disabled = 'true';
                document.getElementById("txtFromTime").value = '0000';
                document.getElementById("txtToTime").value = '2359';
                var txtFromAir = document.getElementById("txtFromAir");
                if (txtFromAir) txtFromAir.value = '';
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
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' maxlength='8' class='sInput' style='background-color:darkkhaki;' id='txtOper" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='1' maxlength=\"10\" data-CheckDate='true' class='sInput' style='background-color:darkkhaki;' id='txtFLIGHTDATE" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' maxlength='8' class='sInput' style='background-color:darkkhaki;' id='txtCALLSIGN" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtRegis" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtRcraf" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtFcraf" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtPurpose" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtP_TYPE" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"

                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInput' style='background-color:darkkhaki;' id='txtFROM_AIRP" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtTO_AIRP" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtATD" + c + "' value=''   onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtATA" + c + "' value=''   onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtVia" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtFPLVia" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                     + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtREMARK" + c + "'  value='' onblur='checkIsUpdate(this)'/></td>"

                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtETD" + c + "' value=''  onblur='checkIsUpdate(this)'/></td>"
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

        var today = dateFormat(new Date(), 'dd-mm-yyyy');
        $('#txtFromDate').val(today);
        $('#txtFromDate').multiDate();
        $('#txtToDate').val(today);
        $('#txtToDate').multiDate();

        LoadDataGrid();

        function parseMilitarySlashDate(value) {
            var parts = String(value || '').match(/^(\d{2})\/(\d{2})\/(\d{4})$/);
            if (!parts) return null;

            var day = parseInt(parts[1], 10);
            var month = parseInt(parts[2], 10);
            var year = parseInt(parts[3], 10);
            var date = new Date(year, month - 1, day);
            if (date.getFullYear() !== year || date.getMonth() !== month - 1 || date.getDate() !== day) {
                return null;
            }

            return {
                iso: parts[3] + '-' + parts[2] + '-' + parts[1],
                internal: parts[1] + '-' + parts[2] + '-' + parts[3],
                display: parts[1] + '/' + parts[2] + '/' + parts[3]
            };
        }
        function militaryDateToIso(value) {
            var parsed = parseMilitarySlashDate(value);
            return parsed ? parsed.iso : '';
        }
        function militaryDateToDisplay(value) {
            var parts = String(value || '').match(/^(\d{4})-(\d{2})-(\d{2})$/);
            return parts ? parts[3] + '-' + parts[2] + '-' + parts[1] : '';
        }
        function militaryDateToSlash(value) {
            var parts = String(value || '').match(/^(\d{2})-(\d{2})-(\d{4})$/);
            return parts ? parts[1] + '/' + parts[2] + '/' + parts[3] : '';
        }
        function syncMilitaryDateInput(input, hiddenId) {
            var $input = $(input);
            var parsed = parseMilitarySlashDate($.trim($input.val()));
            if (!parsed) {
                $(hiddenId).val('');
                $input.css('border-color', 'red');
                return false;
            }

            $input.val(parsed.display).css('border-color', '');
            $(hiddenId).val(parsed.internal);
            return true;
        }
        function syncMilitarySearchDates(showError) {
            var validFrom = syncMilitaryDateInput('#txtFromDatePicker', '#txtFromDate');
            var validTo = syncMilitaryDateInput('#txtToDatePicker', '#txtToDate');
            if (!validFrom || !validTo) {
                if (showError) alert('Nhập ngày theo định dạng dd/MM/yyyy, ví dụ 08/10/2026.');
                return false;
            }

            if (militaryDateToIso($('#txtFromDatePicker').val()) > militaryDateToIso($('#txtToDatePicker').val())) {
                if (showError) alert('Ngày FROM không được lớn hơn ngày TO.');
                return false;
            }
            return true;
        }
        function militaryAddDays(value, days) {
            var parts = String(value || '').match(/^(\d{2})[-/](\d{2})[-/](\d{4})$/);
            if (!parts) return value || '';

            var date = new Date(
                parseInt(parts[3], 10),
                parseInt(parts[2], 10) - 1,
                parseInt(parts[1], 10)
            );
            date.setDate(date.getDate() + days);

            var day = ('0' + date.getDate()).slice(-2);
            var month = ('0' + (date.getMonth() + 1)).slice(-2);
            return day + '-' + month + '-' + date.getFullYear();
        }
        $('#txtFromDatePicker').val(militaryDateToSlash($('#txtFromDate').val()));
        $('#txtToDatePicker').val(militaryDateToSlash($('#txtToDate').val()));
        $('#txtFromDatePicker, #txtToDatePicker').on('input change blur', function () {
            var isFrom = this.id === 'txtFromDatePicker';
            syncMilitaryDateInput(this, isFrom ? '#txtFromDate' : '#txtToDate');
        });
        $('#txtDATE_OLD').multiDate();
        $('#txtFLIGHTDATE').multiDate();
        $('#btnMove').attr('disabled', 'disabled');
    </script>
    <script>
        var militaryAppEditFields = {
            txtOper: '#editOper', txtFLIGHTDATE: '#editFlightDate', txtCALLSIGN: '#editCallsign',
            txtRegis: '#editRegis', txtRcraf: '#editRCraft', txtFcraf: '#editFCraft',
            txtPurpose: '#editPurpose', txtP_TYPE: '#editPType', txtFROM_AIRP: '#editFrom',
            txtTO_AIRP: '#editTo', txtATD: '#editAtd', txtATA: '#editAta', txtVia: '#editVia',
            txtFPLVia: '#editFplVia', txtREMARK: '#editRemark', txtETD: '#editEtd'
        };

        function militaryAppRowControl($row, inputPrefix) {
            var $control = $row.find('[id^="' + inputPrefix + '"]');
            if ($control.length) return $control;

            var aliases = { txtRcraf: 'txtRCRAFT', txtFcraf: 'txtFCRAFT', txtFPLVia: 'txtFPLVIA', txtVia: 'txtVIA' };
            return aliases[inputPrefix]
                ? $row.find('[id^="' + aliases[inputPrefix] + '"]')
                : $control;
        }

        function editMilitaryAppFlight(element) {
            var $row = $(element).closest('tr');
            var $modal = $('#popMilitaryEdit');
            if (!$modal.parent().is('body')) $modal.appendTo(document.body);

            $modal.find('input, textarea').val('');
            $.each(militaryAppEditFields, function (inputPrefix, modalField) {
                $(modalField).val(militaryAppRowControl($row, inputPrefix).val());
            });
            $modal.data('editRow', $row);
            $modal.off('shown.bs.modal.militaryEdit hidden.bs.modal.militaryEdit')
                .on('shown.bs.modal.militaryEdit', function () {
                    $('.modal-backdrop').last().addClass('military-edit-backdrop');
                })
                .on('hidden.bs.modal.militaryEdit', function () {
                    $('.modal-backdrop.military-edit-backdrop').removeClass('military-edit-backdrop');
                    $modal.removeData('editRow');
                });
            $modal.modal({ backdrop: true, keyboard: true, show: true });
        }

        function saveMilitaryEdit() {
            var $modal = $('#popMilitaryEdit');
            var $row = $modal.data('editRow');
            if (!$row || !$row.length) {
                alert('Không xác định được chuyến bay cần cập nhật.');
                return;
            }

            var flightDate = $.trim($('#editFlightDate').val());
            if (!/^\d{2}-\d{2}-\d{4}$/.test(flightDate)) {
                alert('FLIGHTDATE phải theo định dạng dd-MM-yyyy.');
                $('#editFlightDate').focus();
                return;
            }

            var requiredFields = [
                { selector: '#editCallsign', name: 'CALLSIGN' },
                { selector: '#editFrom', name: 'FROM' },
                { selector: '#editEtd', name: 'ETD' }
            ];
            for (var i = 0; i < requiredFields.length; i++) {
                if (!$.trim($(requiredFields[i].selector).val())) {
                    alert(requiredFields[i].name + ' không được để trống.');
                    $(requiredFields[i].selector).focus();
                    return;
                }
            }

            var payload = {
                P_FLIGHT_ID: $row.attr('id'),
                P_FLIGHTDATE: flightDate.replace(/^(\d{2})\-(\d{2})\-(\d{4})$/, '$3/$2/$1'),
                P_OPER: $.trim($('#editOper').val()),
                P_CALLSIGN: $.trim($('#editCallsign').val()),
                P_REGIS: $.trim($('#editRegis').val()),
                P_RCRAFT: $.trim($('#editRCraft').val()),
                P_FCRAFT: $.trim($('#editFCraft').val()),
                P_PURPOSE: $.trim($('#editPurpose').val()),
                P_PTYPE: $.trim($('#editPType').val()),
                P_FROM_AIRP: $.trim($('#editFrom').val()),
                P_TO_AIRP: $.trim($('#editTo').val()),
                P_ATD: $.trim($('#editAtd').val()),
                P_ATA: $.trim($('#editAta').val()),
                P_VIA: $.trim($('#editVia').val()),
                P_FPLVIA: $.trim($('#editFplVia').val()),
                P_ETD: $.trim($('#editEtd').val()),
                P_ETA: militaryAppRowControl($row, 'txtETA').val() || '',
                P_USERCREATE: '<%= _user.UserName.ToString()%>',
                P_DATECREATE: new Date().toLocaleString(),
                P_REMARK: $.trim($('#editRemark').val())
            };
            var $saveButton = $('#btnSaveMilitaryEdit').prop('disabled', true);

            $.ajax({
                method: 'PUT',
                url: urlApi + 'api/ApiExtension/ExcuteReturnInt?packageName=A_TEST_SEARCH&storeName=sp_UpdateFinishedFlight',
                contentType: 'application/json; charset=utf-8',
                dataType: 'json',
                data: JSON.stringify(payload)
            }).done(function (result) {
                var returnValue = result && result.ListValue;
                var succeeded = result && String(result.Code) === '00' && String(returnValue) !== '-1';
                if (!succeeded) {
                    var errorMessage = result && (result.Message || result.ErrorMessage || result.ExceptionMessage);
                    if (!errorMessage && returnValue !== undefined && returnValue !== null) {
                        errorMessage = 'Mã kết quả: ' + returnValue;
                    }
                    alert('Không thể cập nhật chuyến bay. ' + (errorMessage || 'Vui lòng kiểm tra dữ liệu và thử lại.'));
                    return;
                }

                $modal.modal('hide');
                alert('Đã cập nhật chuyến bay.');
                btnSearch_OnClick();
            }).fail(function (xhr) {
                var message = xhr.responseJSON && (xhr.responseJSON.Message || xhr.responseJSON.ExceptionMessage);
                alert('Không thể cập nhật chuyến bay. ' + (message || xhr.statusText || 'Lỗi kết nối máy chủ.'));
            }).always(function () {
                $saveButton.prop('disabled', false);
            });
        }
    </script>
    <script>
        function AddNews() {
            var c = $('#tblSource tr').length;
            var newFlightDate = militaryDateToDisplay(militaryDateToIso($('#txtFromDatePicker').val()));
            if (!newFlightDate) { alert('Vui lòng chọn ngày FROM.'); return; }
            var _tr = "<tr id='_" + c + "' data-isInsert='true' onmouseover=\"rowId=$(this).prop('id');\" onmouseout='rowId=0;' style='background-color:darkkhaki;'>"


                    + "<td id='b_" + c + "'>" + (c - 1) + "</td>"
                    + "<td><input type=\"checkbox\" id='chk_" + c + "' /></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' maxlength='8' class='sInput' style='background-color:darkkhaki;' id='txtOper" + c + "' value='QSU' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='1' maxlength=\"10\" data-CheckDate='true' class='sInput' style='background-color:darkkhaki;' id='txtFLIGHTDATE" + c + "' value='" + newFlightDate + "' onblur='checkInputDate1(this);checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' maxlength='8' class='sInput' style='background-color:darkkhaki;' id='txtCALLSIGN" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtRegis" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtRcraf" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtFcraf" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtPurpose" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtP_TYPE" + c + "' value='LD' onblur='checkIsUpdate(this)' /></td>"

                    + "<td><input type='text' data-control='_updateAll' data-minlenght='2' class='sInput' style='background-color:darkkhaki;' id='txtFROM_AIRP" + c + "' value='' onblur='checkIsUpdate(this)' /></td>"
                    + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtTO_AIRP" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtATD" + c + "' value=''   onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtATA" + c + "' value=''   onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtVia" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtFPLVia" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"
                     + "<td><input type='text' data-control='_updateAll' class='sInput' style='background-color:darkkhaki;' id='txtREMARK" + c + "'  value='' onblur='checkIsUpdate(this)'/></td>"

                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtETD" + c + "' value=''  onblur='checkIsUpdate(this)'/></td>"
                    + "<td><input type='text' data-control='_updateAll' maxlength='6' class='sInput' style='background-color:darkkhaki;' id='txtETA" + c + "' value='' onblur='checkIsUpdate(this)'/></td>"



                    + "<td style=\"white-space: nowrap;background-color:darkkhaki;\">"
                    + "<div class=\"action-buttons\">"
                    + "<a data-toggle=\"tooltip\" title=\"Delete\">"
                    + "<i id=\"btnDelete_" + c + "\" class=\"ace-icon fa fa-trash-o bigger-130\" onclick=\"var ax = confirm('Do you want delete?'); if(ax){$('#_" + c + "').remove();}\"></i></a>"
                    + "<a data-toggle=\"tooltip\" onclick=\"btnInsertList_Onclick();\" title=\"Insert\"><i class=\"glyphicon glyphicon glyphicon-plus\"></i></a>"
                    + "</div>"
                    + "</td>"
                    + "</tr>"

            
                $('#tblSource tbody').append(_tr);
                $('#tblSource input[data-control="_updateAll"]').each(function(a, b) {
                    $(b).mouseover(function() {
                        onmouseoverInput(b.id)
                    });
                    $(b).mouseout(function() {
                        onmouseoutInput(b.id)
                    });
                    $(b).ValidateTip();
                })
                $('#_' + c + ' input')[0].focus();
                return;
          
            
        }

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

            var textToSave = _html;
            var textToSaveAsBlob = new Blob([textToSave], { type: "text/plain" });
            var textToSaveAsURL = window.URL.createObjectURL(textToSaveAsBlob);
            var fileNameToSaveAs = 'exported_finished_flight_' + postfix + '.xls';
            var downloadLink = document.createElement("a");
            downloadLink.download = fileNameToSaveAs;
            downloadLink.innerHTML = "Download File";
            downloadLink.href = textToSaveAsURL;
            downloadLink.onclick = destroyClickedElement;
            downloadLink.style.display = "none";
            document.body.appendChild(downloadLink);
            downloadLink.click();           

        }
        function destroyClickedElement(event) {
            document.body.removeChild(event.target);
        }
        
        function RenderTableKhExportExcel(data) {
            var kq = '';
            var idx = parseInt($('#tblSource').attr('data-pageindex'));
            var pz = parseInt(ddlPageSize.value);
            var stt = parseInt(((idx - 1) * pz) + 1);
            if (data.ListValue == null) return '';
            $.each(data.ListValue, function (a, b) {
                kq += "<tr>"
                    + "<td>" + stt + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.OPER) + "</td>"
                    + "<td style=\'text-align: left;\'>" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.CALLSIGN) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.REGIS) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.RCRAFT) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FCRAFT) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.PURPOSE) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.P_TYPE) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FROM_AIRP) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.TO_AIRP) + "</td>"
                    
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ATD) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ATA) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.VIA) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.FPLVIA) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.REMARK) + "</td>"
                    
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ETD) + "</td>"
                    + "<td style=\'text-align: left;\'>" + returnEmpty(b.ETA) + "</td>"

                    + "</tr>";
                stt++;
            });
            return kq;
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
                    + "<td style=\'text-align: left;\'>" + new Date(b.FLIGHTDATE).format('dd-mm-yyyy') + "</td>"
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
            var _urlPath = "";
            _urlPath= "api/FinishedFlights/GET_FINISHED_F_NOTCOMPLATE"
			
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + _urlPath,
                data: GetObjectSearchExport(),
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


                generate_excel(strHtml);


            });
            $request.onreadystatechange = null;
            $request.abort = null;
            $request = null;
        }
		
        function LoadDataGrid_Export() {
            var _urlPath = "";
            if ((parseInt(ddlOPer_ID.value) == 0) && (parseInt(ddlTypeFlight.value) == 0))
                _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_KHUNGTIME";
            else if ((parseInt(ddlOPer_ID.value) == 1) && (parseInt(ddlTypeFlight.value) == 0))
                _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_HANG_QNOI";
            else if ((parseInt(ddlOPer_ID.value) == 2) && (parseInt(ddlTypeFlight.value) == 0))
                _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_HANG_QTE";
            else if ((parseInt(ddlOPer_ID.value) == 0) && (parseInt(ddlTypeFlight.value) == 1))
                _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_BAY_QNOI";
            else if ((parseInt(ddlOPer_ID.value) == 0) && (parseInt(ddlTypeFlight.value) == 2))
                _urlPath = "api/FinishedFlights/GET_FINISHED_FLIGHTS_BAY_QTE";
            else if ((parseInt(ddlOPer_ID.value) == 1) && (parseInt(ddlTypeFlight.value) == 1))
                _urlPath = "api/FinishedFlights/GET_FIN_FLIGHTS_HQN_BAY_QNOI";
            else if ((parseInt(ddlOPer_ID.value) == 1) && (parseInt(ddlTypeFlight.value) == 2))
                _urlPath = "api/FinishedFlights/GET_FIN_FLIGHTS_HQN_BAY_QTE";
            else if ((parseInt(ddlOPer_ID.value) == 2) && (parseInt(ddlTypeFlight.value) == 1))
                _urlPath = "api/FinishedFlights/GET_FIN_FLIGHTS_HQT_BAY_QNOI";
            else if ((parseInt(ddlOPer_ID.value) == 2) && (parseInt(ddlTypeFlight.value) == 2))
                _urlPath = "api/FinishedFlights/GET_FIN_FLIGHTS_HQT_BAY_QTE";

            var $request = $.ajax({
                method: "PUT",                
                url: urlApi + _urlPath,
                data: GetObjectSearchExport(),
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


                generate_excel(strHtml);
                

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


    <!-- BEGIN military app Excel: read-only, current military API, no DLL change -->
    <script>
        var MilitaryAppExcel = (function ($) {
            'use strict';
            var busy = false;
            var maxRows = 20000;
            var columns = [
                ['OPER', 'OPER'], ['FLIGHTDATE', 'FLIGHTDATE'], ['CALLSIGN', 'CALLSIGN'],
                ['FROM', 'FROM_AIRP'], ['TO', 'TO_AIRP'], ['VIA', 'VIA'], ['ETD', 'ETD'],
                ['REGIS', 'REGIS'], ['PURPOSE', 'PURPOSE'], ['ATD', 'ATD'], ['ATA', 'ATA'],
                ['REMARK', 'REMARK'], ['LASTUSER', 'USERCREATE']
            ];

            function status(text, error) {
                $('#militaryExcelStatus').text(text).toggleClass('text-danger', !!error)
                    .toggleClass('text-success', !error);
            }
            function hasUnsavedRows() {
                var dirty = false;
                // Khong tinh hang bo loc thead (cung mang isinsertflight="true").
                $('#tblSource tbody > tr').each(function () {
                    if ($(this).attr('isinsertflight') === 'true' || $(this).attr('data-isUpdate') === 'true') dirty = true;
                    $(this).find('[data-oldValue]').each(function () {
                        var oldValue = String($(this).attr('data-oldValue')).replace(/\r\n?/g, '\n');
                        var value = String($(this).val() == null ? '' : $(this).val()).replace(/\r\n?/g, '\n');
                        if (oldValue !== value) dirty = true;
                    });
                });
                return dirty;
            }
            function parseRows(data) {
                if (!data || data.Code == null || !/^(0|00)$/.test(String(data.Code).trim())) {
                    throw new Error(data && data.Message ? data.Message : 'API không trả kết quả thành công.');
                }
                var rows = data.ListValue;
                if (typeof rows === 'string') rows = JSON.parse(rows);
                if (rows == null) rows = [];
                if (!Array.isArray(rows)) throw new Error('Dữ liệu API không phải danh sách chuyến bay.');
                if (!rows.length) return rows;
                var rawTotal = rows[0] && rows[0].SUMRECORD;
                var total = Number(rawTotal);
                if (rawTotal == null || !/^\d+$/.test(String(rawTotal)) || !isFinite(total) || total < 1) {
                    throw new Error('API thiếu tổng số bản ghi SUMRECORD; chưa xuất file.');
                }
                if (total > maxRows) throw new Error('Có hơn 20.000 chuyến. Vui lòng thu hẹp khoảng ngày/bộ lọc rồi xuất lại.');
                if (rows.length !== total) throw new Error('API trả ' + rows.length + '/' + total + ' chuyến; chưa xuất file để tránh thiếu dữ liệu.');
                for (var i = 0; i < rows.length; i++) {
                    if (!rows[i] || typeof rows[i] !== 'object' || Number(rows[i].SUMRECORD) !== total) {
                        throw new Error('Tổng số bản ghi API không nhất quán; vui lòng thử lại.');
                    }
                }
                return rows;
            }
            function escapeHtml(value) {
                return String(value == null ? '' : value).replace(/&/g, '&amp;').replace(/</g, '&lt;')
                    .replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;');
            }
            function excelText(value) {
                var text = String(value == null ? '' : value).replace(/[\r\n\t]+/g, ' ');
                // Du lieu chi la text, khong cho Excel hieu noi dung dien van la cong thuc.
                if (/^[\s\x00-\x1f]*[=+@-]/.test(text)) text = "'" + text;
                return escapeHtml(text);
            }
            function flightDate(value) {
                if (value == null || value === '') return '';
                var text = String(value);
                var iso = text.match(/^(\d{4})-(\d{2})-(\d{2})(?:T|\s|$)/);
                if (iso) return iso[3] + '-' + iso[2] + '-' + iso[1];
                if (/^\d{2}[-/]\d{2}[-/]\d{4}$/.test(text)) return text.replace(/\//g, '-');
                throw new Error('Định dạng FLIGHTDATE không hợp lệ: ' + text);
            }
            function buildHtml(rows) {
                var html = '<!DOCTYPE html><html><head><meta charset="utf-8"></head><body><table border="1"><thead><tr><th>No</th>';
                columns.forEach(function (column) { html += '<th>' + column[0] + '</th>'; });
                html += '</tr></thead><tbody>';
                rows.forEach(function (row, index) {
                    html += '<tr><td>' + (index + 1) + '</td>';
                    columns.forEach(function (column) {
                        var value = column[1] === 'FLIGHTDATE' ? flightDate(row.FLIGHTDATE) : row[column[1]];
                        html += '<td style="mso-number-format:\'\\@\';white-space:nowrap">' + excelText(value) + '</td>';
                    });
                    html += '</tr>';
                });
                return html + '</tbody></table></body></html>';
            }
            function download(rows, filters) {
                var blob = new Blob(['\uFEFF', buildHtml(rows)], { type: 'application/vnd.ms-excel;charset=utf-8' });
                var url = window.URL.createObjectURL(blob);
                var link = document.createElement('a');
                link.href = url;
                link.download = 'Finished_Military_Accepted_' + filters.P_STARTDATE + '_' + filters.P_FINISHDATE + '_' + Date.now() + '.xls';
                link.style.display = 'none';
                document.body.appendChild(link);
                try { link.click(); }
                finally {
                    link.parentNode.removeChild(link);
                    window.setTimeout(function () { window.URL.revokeObjectURL(url); }, 1000);
                }
            }
            function exportExcel() {
                if (busy) return;
                status('', false);
                if (!syncMilitarySearchDates(true)) return;
                if (hasUnsavedRows()) {
                    status('Có dữ liệu chưa lưu trên bảng. Hãy lưu hoặc tải lại trước khi xuất Excel.', true);
                    return;
                }
                // Snapshot bo loc; khong doi pageIndex/pageSize/isSearch cua luoi.
                var filters = GetObjectSearch(true);
                filters.P_PAGEINDEX = 0;
                filters.P_PAGESIZE = maxRows;
                busy = true;
                var $button = $('#btnExportMilitaryExcel').prop('disabled', true).attr('aria-busy', 'true');
                status('Đang xuất theo bộ lọc lúc bấm Export Excel...', false);
                // Mot request/cursor, tranh lap hoac sot khi du lieu doi giua nhieu trang.
                $.ajax({
                    method: 'PUT',
                    url: urlApi + 'api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=GET_FINISHED_FLIGHTS_MINITARY',
                    contentType: 'application/json; charset=utf-8', dataType: 'json',
                    data: JSON.stringify(filters), timeout: 120000
                }).done(function (data) {
                    try {
                        var rows = parseRows(data);
                        if (!rows.length) { status('Không có dữ liệu theo bộ lọc để xuất.', false); return; }
                        download(rows, filters);
                        status('Đã xuất ' + rows.length + ' chuyến vào một file Excel.', false);
                    } catch (error) {
                        status('Export Excel: ' + error.message, true);
                    }
                }).fail(function (xhr, state) {
                    status('Export Excel: ' + (state === 'timeout' ? 'API quá thời gian chờ.' : 'Không tải được dữ liệu (HTTP ' + xhr.status + ').'), true);
                }).always(function () {
                    busy = false;
                    $button.prop('disabled', false).attr('aria-busy', 'false');
                });
            }
            return { exportExcel: exportExcel };
        })(jQuery);
    </script>
    <!-- END military app Excel -->
</asp:Content>
