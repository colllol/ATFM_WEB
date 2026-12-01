<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="BDC_SL_Bay_Hang_QN.aspx.cs" Inherits="prjApplication.RpDHB.BDC_SL_Bay_Hang_QN" %>

<%@ Import Namespace="prjBusinessLogic" %>
<%@ Import Namespace="prjInfo" %>
<%@ Register Assembly="CustomControl" Namespace="CustomControl" TagPrefix="cc1" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
    <title>BẢNG ĐỐI CHIẾU SỐ LIỆU CÁC HÃNG HÀNG KHÔNG TRONG NƯỚC CẤT HẠ CÁNH TẠI CÁC SÂN BAY KHU VỰC</title>
    <link href="../Style/assets/css/bootstrap.min.css" rel="stylesheet" />
    <link href="../Style/StyleRpDHB.css" rel="stylesheet" />

     <link href="../Scripts/DateTimeJQ/jquery.datetimepicker.css" rel="stylesheet" />
    <script src="../Scripts/DateTimeJQ/jquery-1.8.3.js"></script>
    <script src="../Scripts/DateTimeJQ/jquery.datetimepicker.js"></script>
    <style>
        #tblSource input, select {
            color: black;
        }

        .table > thead > tr {
            background-color: blue;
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
     </head>
<body>
    <form id="form2" runat="server">
    <div id="abcxyz" class="well well-sm" style="text-align: center;">
         <b>FROM DATE :</b>
        <input id="txtFromDate" class="datepicker" style="width:100px;" autocomplete="off" runat="server"
            onkeypress='return check_num(this,14,event)' type="text"
            placeholder="select date" />
        <b>TO DATE :</b>
        <input id="txtToDate" class="datepicker" style="width:100px;" autocomplete="off" runat="server"
            onkeypress='return check_num(this,14,event)' type="text"
            placeholder="select date" />

        <select id="ddlMien" class="disabled" runat="server" style="width: 160px;">
            <option value="1">MB - Miền Bắc</option>
            <option value="2">MT - Miền Trung</option>
            <option value="3">MN - Miền Nam</option>
            <option value="4">All - Tất cả ba miền</option>
        </select>
        <asp:CheckBoxList ID="cblHang" runat="server" RepeatDirection="Horizontal" RepeatLayout="Flow" CssClass="domestic-carriers" />
        <asp:Button ID="btnSearch" runat="server" class="btn btn-sm btn-primary" Style="width: 100px" Text="Search" OnClick="btnSearch_Click" />
        <asp:Button ID="btnExport" class="btn btn-sm btn-primary" runat="server" Style="width: 135px" Text="Export Excel" OnClick="btnExport_Click" />
        <asp:Button ID="btnExportWord" class="btn btn-sm btn-primary" runat="server" Style="width: 135px" Text="Export Word" OnClick="btnExportWord_Click" />
        <button id="btnPrint" type="button" class="btn btn-sm btn-primary" style="width:100px;" onclick="btnPrint_OnClick()">PRINT</button>
    </div>

    <div id="exportid" runat="server">

        <asp:Literal ID="ltrHeader" runat="server"></asp:Literal>
        <div id="contentid" runat="server">
            <asp:Literal ID="ltrContent" runat="server"></asp:Literal>
        </div>
        <asp:Literal ID="ltrFooter" runat="server"></asp:Literal>

    </div>
   
    <script language="javascript" type="text/javascript">

       $('#<%= txtFromDate.ClientID %>').datetimepicker({
            timepicker: false,
            formatTime: '',
            format: 'd-m-Y',
            formatDate: 'd-m-Y'
        });
        $('#<%= txtToDate.ClientID %>').datetimepicker({
            timepicker: false,
            formatTime: '',
            format: 'd-m-Y',
            formatDate: 'd-m-Y'
        });
        function btnPrint_OnClick() {
            var content = document.getElementById('exportid').innerHTML;
            var newline = String.fromCharCode(13, 10);
            Popup(content);
        }
        function Popup(data) {
            var mywindow = window.open('', 'print page', 'height=800,width=600');
            mywindow.document.write('<html><head><title>print page</title>');
            mywindow.document.write('<link rel="stylesheet" href="../Style/assets/css/bootstrap.min.css" type="text/css" /><link rel="stylesheet" href="../Style/StyleRpDHB.css" type="text/css" />');
           
            mywindow.document.write('</head><body >');
            mywindow.document.write(data);
            mywindow.document.write('</body></html>');
            mywindow.print();
            mywindow.close();
            return true;
        }
    </script>
</form>
</body>

</html>
