<%@ Page Title="" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true"
    CodeBehind="Inbox.aspx.cs" Inherits="prjApplication.Receive_LogFile.Inbox" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <style>
        .select {
        background-color: cadetblue;
        }
        /* Inbox freshness warning */
        .inbox-data-warning {
            display: inline-block;
            margin-left: 18px;
            color: #ff0000;
            font-family: Consolas, "Courier New", monospace;
            font-size: 20px;
            font-weight: 700;
            letter-spacing: 2px;
            vertical-align: middle;
            white-space: nowrap;
        }
        .inbox-data-warning[hidden] { display: none !important; }
        /* End inbox freshness warning */
    </style>
    <link href="../Style/assets/css/bootstrap.min.css" rel="stylesheet" />
    
        <div>
        <label for="txtFromDateSearch">From:</label> 
        <input id="txtFromDateSearch" style="width:100px" type="text" />
        <label for="txtToDateSearch">to:</label><input id="txtToDateSearch" style="width:100px" type="text" />
        <!--
		<label for="txtNbrSearch">Nbr:</label>
        <input id="txtNbrSearch" type="text" />
        <label for="txtOriginSearch">Origin</label>
        <input id="txtOriginSearch" type="text" />
        <label for="txtContentSearch">Content:</label>
        <input id="txtContentSearch" type="text" />-->
		<label for="txt_popCAllSIGN">CALLSIGN:</label>
		<input id="txt_popCAllSIGN" type="text" class="wid_80px" />
		<label for="txt_popFROM">FROM:</label>
		 <input id="txt_popFROM" type="text" data-autocomplete="AERO" class="wid_80px" />
		 <label for="txt_popTO">TO:</label>
		 <input id="txt_popTO" type="text" data-autocomplete="AERO" class="wid_80px" />
		 
		<select id="ddlSelectPop" class="wid_80px" style="height: 30px;">
                            <option selected value="--">--</option>
                            <option value="FPL">FPL</option>
                            <option value="DEP">DEP</option>
                            <option value="DLA">DLA</option>
                            <option value="CHG">CHG</option>
                            <option value="CNL">CNL</option>
                            <option value="ARR">ARR</option>
                           
                        </select>
        
		<button id="btnSeacrch" type="button" class="btn btn-primary" onclick="btnSeacrch_OnClick()">Search</button>
        <span id="inboxDataWarning" class="inbox-data-warning" role="status" aria-live="polite" aria-atomic="true" hidden="hidden">KIỂM TRA DỮ LIỆU</span>
        <label for="chkInboxAutoRefresh" style="margin-left: 10px; font-weight: normal;">
            <input id="chkInboxAutoRefresh" type="checkbox" checked="checked" /> Tự động tải lại
        </label>
        <span id="inboxAutoRefreshStatus" style="margin-left: 10px; color: #666;">Tự động tải lại</span>
        <span id="inboxLoadStatus" role="status" aria-live="polite" style="margin-left: 10px; color: #666;"></span>
    </div>
    <hr />
    
    <div style="position: relative; width: 100%; height:500px">
        <label for="lblNbr">CID/CSN</label>
        <div style="position: relative;max-width: 150px;overflow-y: scroll; left: 0; right: 0; max-height:100%; border: 1px black solid;">
            
            <div id="lblNbr"></div>
        </div>
        <div style="position: absolute; left: 175px; top: 20px;width:80%;">
            <div>
                <div>Address</div>
            <textarea rows="3" style="width:100%" id="txtAddress"></textarea>
            </div>
            <div>
                Time receive
                <input id="txtTimeReceive" type="text" />
                Origin
                <input id="txtOrigin" disabled="disabled" type="text" />
                <!--Filter by Origin
                <select id="ddlFilterOrigin"></select>
                Desciption-->
                <input id="txtDesciption" disabled="disabled" type="text" />
                <!--<button id="btnSend" type="button" class="btn btn-primary" onclick="btnSend_OnClick()">Forward</button>
                <button id="btnSendAMHS" type="button" class="btn btn-primary" onclick="btnSendAMHS_OnClick()">Forward AMHS</button>
                <button id="btnPrint" type="button" class="btn btn-primary" onclick="btnPrint_OnClick()">Print</button>-->
            </div>
            <div>
                Content
                <textarea style="width:100%; height:350px;" id="txtContent">
                </textarea>
            </div>
        </div>
    </div>


    <script src="../Scripts/CustomDynamic.js"></script>
    <script src="../Scripts/CustumStaticdata.js"></script>
    <script>
        function btnSend_OnClick() {
            var id = $('#txtDesciption').val();
	    console.log($('#txtDesciption').val());
            SubmitImage('../SendMessage/SendMessageFlight.aspx?Menu_ID=89&id='+id, 1200, 580);
            
        }
        function btnSendAMHS_OnClick() {
            var id = $('#txtDesciption').val();
            SubmitImage('../SendMessage/SendMessageFlightAMHS.aspx?Menu_ID=89&id=' + id, 1200, 580);

        }
        function btnPrint_OnClick() {
            var content = $('#txtContent').val();

            var newline = String.fromCharCode(13, 10);

            content = content.replace('\r', '<br>');

            content = content.replace('NNNN', '<br>' + '<br>' + '<br>' + '<br>' + '<br>' + '<br>' + 'NNNN');

            Popup(content);
        }
        function Popup(data) {
            var mywindow = window.open('', 'print page', 'height=800,width=600');
            mywindow.document.write('<html><head><title>print page</title>');
            /*optional stylesheet*/ //mywindow.document.write('<link rel="stylesheet" href="main.css" type="text/css" />');
            mywindow.document.write('</head><body >');
            mywindow.document.write('<textarea style="width:100%; height:100%;border:0px;" id="txtContent">' + data + '</textarea>');

            mywindow.document.write('</body></html>');

            mywindow.print();
            mywindow.close();

            return true;
        }
        // Filtering, refresh, freshness and detail requests are in InboxNew.js.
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
        window.onkeydown = function (e) {
            var charCode = (e.which) ? e.which : e.keyCode;
            
            // len 38 xuong 40
            if (charCode == 38) {
                try {
                    var el = $('#lblNbr div.select');
                    el.removeClass('select');
                    el.focus();
                    el.prev().click();
                } catch (x) { }
            }
            if (charCode == 40) {
                try {
                    var el = $('#lblNbr div.select');
                    el.removeClass('select');
                    el.focus();
                    el.next().click();
                } catch (x) { }
            }
        }
    </script>
    <script src="<%= ResolveUrl("~/Receive_LogFile/InboxNew.js?v=20261119-2") %>"></script>
</asp:Content>
