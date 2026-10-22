<%@ Page Title="" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true"
    CodeBehind="Inbox.aspx.cs" Inherits="prjApplication.Receive_LogFile.Inbox" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <style>
        .select {
        background-color: cadetblue;
        }
        .inbox-item {
            cursor: pointer;
        }
    </style>
    <link href="../Style/assets/css/bootstrap.min.css" rel="stylesheet" />
    
        <div>
        <label for="txtFromDateSearch">From:</label> 
        <input id="txtFromDateSearch" style="width:100px" type="text" />
        <label for="txtToDateSearch">to:</label><input id="txtToDateSearch" style="width:100px" type="text" />
        <label for="txtNbrSearch">Nbr:</label>
        <input id="txtNbrSearch" type="text" />
        <label for="txtOriginSearch">Origin</label>
        <input id="txtOriginSearch" type="text" />
        <label for="txtContentSearch">Content:</label>
        <input id="txtContentSearch" type="text" />
        <button id="btnSeacrch" type="button" class="btn btn-primary" onclick="btnSeacrch_OnClick()">Search</button>
        <button id="btnExportExcel" type="button" class="btn btn-success" onclick="btnExportExcel_OnClick()">Export Excel</button>
    </div>
    <div id="inboxResultSummary" style="display: none; margin-top: 8px; font-weight: 600;">
        <span id="lblTotalRecords">Tổng số bản ghi: 0</span>
        <span id="inboxPager" style="margin-left: 16px; white-space: nowrap; font-weight: normal;">
            <button id="btnInboxPrev" type="button" class="btn btn-xs btn-default" onclick="changeInboxPage(-1)" disabled="disabled">&lt;</button>
            <span style="margin: 0 3px;">Trang</span>
            <input id="txtInboxPage" type="number" min="1" value="1" aria-label="Số trang"
                style="width: 58px; height: 26px; text-align: center; padding: 2px;"
                onkeydown="if(event.key==='Enter'){event.preventDefault();goInboxPage();}" onchange="goInboxPage()" />
            <span style="margin: 0 3px;">/ <span id="lblInboxTotalPages">1</span></span>
            <button id="btnInboxNext" type="button" class="btn btn-xs btn-default" onclick="changeInboxPage(1)" disabled="disabled">&gt;</button>
        </span>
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
                <button id="btnSend" type="button" class="btn btn-primary" onclick="btnSend_OnClick()">Forward</button>
                <button id="btnSendAMHS" type="button" class="btn btn-primary" onclick="btnSendAMHS_OnClick()">Forward AMHS</button>
                <button id="btnPrint" type="button" class="btn btn-primary" onclick="btnPrint_OnClick()">Print</button>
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
        $(document).ready(function () {
            $('#txtFromDateSearch').val(new Date().format('dd-mm-yyyy'));
            $('#txtToDateSearch').val(new Date().format('dd-mm-yyyy'));
            $('#txtFromDateSearch').multiDate();
            $('#txtToDateSearch').multiDate();
        })
    </script>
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
        function formatDateForApi(value) {
            var match = /^(\d{2})-(\d{2})-(\d{4})$/.exec($.trim(value));
            return match ? match[3] + '-' + match[2] + '-' + match[1] : value;
        }

        function parseSearchDate(value) {
            var match = /^(\d{2})-(\d{2})-(\d{4})$/.exec($.trim(value));
            return match ? Date.UTC(parseInt(match[3], 10), parseInt(match[2], 10) - 1, parseInt(match[1], 10)) : null;
        }

        function getTotalRecords(data) {
            if (!data || !data.ListValue || data.ListValue.length === 0) {
                return 0;
            }

            var totalRecords = parseInt(data.ListValue[0].TOTAL_RECORDS, 10);
            return isNaN(totalRecords) ? data.ListValue.length : totalRecords;
        }

        var inboxPageSize = 100;
        var inboxPageIndex = 1;
        var inboxTotalRecords = 0;
        var inboxExportRequest = null;

        function escapeExcelHtml(value) {
            return $('<div>').text(value == null ? '' : String(value)).html();
        }

        function getSearchRequestData(start, end) {
            return {
                P_START: start,
                P_END: end,
                P_FROMDATE: formatDateForApi($('#txtFromDateSearch').val()),
                P_TODATE: formatDateForApi($('#txtToDateSearch').val()),
                P_NBR: $('#txtNbrSearch').val(),
                P_ORIGIN: $('#txtOriginSearch').val(),
                P_CONTENT: $('#txtContentSearch').val()
            };
        }

        function btnExportExcel_OnClick() {
            var fromDate = parseSearchDate($('#txtFromDateSearch').val());
            var toDate = parseSearchDate($('#txtToDateSearch').val());
            if (fromDate === null || toDate === null) {
                alert('Vui lòng nhập ngày theo định dạng dd-mm-yyyy.');
                return;
            }
            if (fromDate > toDate) {
                alert('Ngày From không được lớn hơn ngày To.');
                return;
            }
            if (inboxExportRequest) return;

            var $button = $('#btnExportExcel');
            var $search = $('#btnSeacrch');
            $button.prop('disabled', true).text('Đang xuất...');
            $search.prop('disabled', true);

            var requestUrl = urlApi + 'api/ApiExtension/ExcuteTable?packageName=MESSAGE_PKG&storeName=GetInboxBySearch';
            var detailUrl = urlApi + 'api/ApiExtension/ExcuteTable?packageName=MESSAGE_PKG&storeName=GetInboxDetailBy';
            var allItems = [];

            function loadExportPage(start) {
                var end = start + inboxPageSize - 1;
                return $.ajax({
                    method: 'PUT',
                    url: requestUrl,
                    contentType: 'application/json; charset=utf-8',
                    data: JSON.stringify(getSearchRequestData(start, end))
                }).then(function (data) {
                    var items = data && data.ListValue ? data.ListValue : [];
                    for (var i = 0; i < items.length; i++) allItems.push(items[i]);
                    var total = getTotalRecords(data);
                    return (items.length > 0 && allItems.length < total)
                        ? loadExportPage(end + 1)
                        : allItems;
                });
            }

            function loadDetails(items, index, result) {
                if (index >= items.length) return $.Deferred().resolve(result).promise();
                var item = items[index] || {};
                return $.ajax({
                    method: 'PUT',
                    url: detailUrl,
                    contentType: 'application/json; charset=utf-8',
                    data: JSON.stringify({ P_TYPE: item.TYPE, P_ID: item.ID })
                }).then(function (data) {
                    var detail = data && data.ListValue && data.ListValue[0] ? data.ListValue[0] : {};
                    result.push({ NBR: item.NBR, CONTENT: detail.CONTENT, ORIGIN: detail.FROM_PL });
                    return loadDetails(items, index + 1, result);
                });
            }

            function downloadExcel(items) {
                var html = '<html><head><meta charset="UTF-8"></head><body><table border="1">'
                    + '<tr><th>NBR</th><th>CONTENT</th><th>ORIGIN</th></tr>';
                for (var i = 0; i < items.length; i++) {
                    html += '<tr><td>' + escapeExcelHtml(items[i].NBR)
                        + '</td><td>' + escapeExcelHtml(items[i].CONTENT)
                        + '</td><td>' + escapeExcelHtml(items[i].ORIGIN) + '</td></tr>';
                }
                html += '</table></body></html>';
                var blob = new Blob([html], { type: 'application/vnd.ms-excel;charset=utf-8' });
                var link = document.createElement('a');
                link.href = window.URL.createObjectURL(blob);
                link.download = 'Inbox_' + $('#txtFromDateSearch').val().replace(/-/g, '')
                    + '_' + $('#txtToDateSearch').val().replace(/-/g, '') + '.xls';
                document.body.appendChild(link);
                link.click();
                window.setTimeout(function () { window.URL.revokeObjectURL(link.href); link.remove(); }, 0);
            }

            inboxExportRequest = loadExportPage(1)
                .then(function (items) { return loadDetails(items, 0, []); })
                .then(function (details) {
                    downloadExcel(details);
                    alert('Đã xuất ' + details.length + ' bản ghi ra Excel.');
                })
                .fail(function () { alert('Không thể xuất dữ liệu Excel. Vui lòng thử lại.'); })
                .always(function () {
                    inboxExportRequest = null;
                    $button.prop('disabled', false).text('Export Excel');
                    $search.prop('disabled', false);
                });
        }

        function updateInboxPager(totalRecords) {
            inboxTotalRecords = totalRecords || 0;
            var totalPages = Math.max(1, Math.ceil(inboxTotalRecords / inboxPageSize));
            $('#txtInboxPage').val(inboxPageIndex).attr('max', totalPages);
            $('#lblInboxTotalPages').text(totalPages);
            $('#btnInboxPrev').prop('disabled', inboxPageIndex <= 1);
            $('#btnInboxNext').prop('disabled', inboxPageIndex >= totalPages);
        }

        function goInboxPage() {
            var totalPages = Math.max(1, Math.ceil(inboxTotalRecords / inboxPageSize));
            var pageValue = String($('#txtInboxPage').val() || '');
            var requestedPage = /^\d+$/.test(pageValue) ? parseInt(pageValue, 10) : NaN;
            if (isNaN(requestedPage) || requestedPage < 1 || requestedPage > totalPages) {
                alert('Vui lòng nhập số trang từ 1 đến ' + totalPages + '.');
                $('#txtInboxPage').val(inboxPageIndex);
                return;
            }
            if (requestedPage === inboxPageIndex) return;
            inboxPageIndex = requestedPage;
            btnSeacrch_OnClick(false);
        }

        function changeInboxPage(delta) {
            var totalPages = Math.max(1, Math.ceil(inboxTotalRecords / inboxPageSize));
            var nextPage = inboxPageIndex + delta;
            if (nextPage < 1 || nextPage > totalPages) {
                return;
            }

            inboxPageIndex = nextPage;
            btnSeacrch_OnClick(false);
        }

        var getInboxRequest = null;

        function LoadData() {
            if (getInboxRequest && getInboxRequest.readyState !== 4) {
                console.warn('[GetInboxBySearch] Duplicate request blocked');
                return getInboxRequest;
            }

            $('#lblNbr').html('');
            $('#inboxResultSummary').hide();
            var requestUrl = urlApi + "api/ApiExtension/ExcuteTable?packageName=MESSAGE_PKG&storeName=GetInboxBySearch";
            var requestData = {
                P_START: ((inboxPageIndex - 1) * inboxPageSize) + 1,
                P_END: inboxPageIndex * inboxPageSize,
                P_FROMDATE: formatDateForApi($('#txtFromDateSearch').val()),
                P_TODATE: formatDateForApi($('#txtToDateSearch').val()),
                P_NBR: $('#txtNbrSearch').val(),
                P_ORIGIN: $('#txtOriginSearch').val(),
                P_CONTENT: $('#txtContentSearch').val()
            };

            console.log('[GetInboxBySearch] Sending request', {
                method: 'PUT',
                url: requestUrl,
                data: requestData
            });

            getInboxRequest = $.ajax({
                method: "PUT",
                url: requestUrl,
                contentType: "application/json; charset=utf-8",
                data: JSON.stringify(requestData),
                beforeSend: function () {
                    $('#btnSeacrch').prop('disabled', true);
                }
            }).done(function (data, textStatus, jqXHR) {
                console.log('[GetInboxBySearch] Success', {
                    status: jqXHR.status,
                    textStatus: textStatus,
                    response: data
                });

                var totalRecords = getTotalRecords(data);
                updateInboxPager(totalRecords);
                $('#lblTotalRecords').text('Tổng số bản ghi: ' + totalRecords);
                $('#inboxResultSummary').show();

                if (totalRecords > 0 && data.ListValue[0] != null) {
                    $(data.ListValue).each(function (a, b) {
                        var c = "<div class=\"inbox-item\" onclick=\"lblNbr_OnRowClick('" + b.TYPE + "', " + b.ID + "); $(this).addClass('select');\">" + b.NBR + "</div>";
                        $('#lblNbr').append(c);
                    })
                }
            }).fail(function (jqXHR, textStatus, errorThrown) {
                console.error('[GetInboxBySearch] Request failed', {
                    url: requestUrl,
                    status: jqXHR.status,
                    statusText: jqXHR.statusText,
                    textStatus: textStatus,
                    errorThrown: errorThrown,
                    responseText: jqXHR.responseText,
                    responseJSON: jqXHR.responseJSON,
                    readyState: jqXHR.readyState
                });
            }).always(function (dataOrJqXHR, textStatus) {
                console.log('[GetInboxBySearch] Request completed', { textStatus: textStatus });
                $('#btnSeacrch').prop('disabled', false);
                getInboxRequest = null;
            });

            return getInboxRequest;
        }

        var getInboxLogRequest = null;

        function LoadDataLogFile() {
            if (getInboxLogRequest && getInboxLogRequest.readyState !== 4) {
                console.warn('[GetInboxBySearchLogFile] Duplicate request blocked');
                return getInboxLogRequest;
            }

            $('#lblNbr').html('');
            $('#inboxResultSummary').hide();
            var requestUrl = urlApi + "api/ApiExtension/ExcuteTable?packageName=MESSAGE_PKG&storeName=GetInboxBySearchLogFile";
            var requestData = {
                P_START: ((inboxPageIndex - 1) * inboxPageSize) + 1,
                P_END: inboxPageIndex * inboxPageSize,
                P_FROMDATE: formatDateForApi($('#txtFromDateSearch').val()),
                P_TODATE: formatDateForApi($('#txtToDateSearch').val()),
                P_NBR: $('#txtNbrSearch').val(),
                P_ORIGIN: $('#txtOriginSearch').val(),
                P_CONTENT: $('#txtContentSearch').val()
            };

            console.log('[GetInboxBySearchLogFile] Sending request', {
                method: 'PUT',
                url: requestUrl,
                data: requestData
            });

            getInboxLogRequest = $.ajax({
                method: "PUT",
                url: requestUrl,
                contentType: "application/json; charset=utf-8",
                data: JSON.stringify(requestData),
                beforeSend: function () {
                    $('#btnSeacrch').prop('disabled', true);
                }
            }).done(function (data, textStatus, jqXHR) {
                console.log('[GetInboxBySearchLogFile] Success', {
                    status: jqXHR.status,
                    textStatus: textStatus,
                    response: data
                });

                // Procedure chỉ tính TOTAL_RECORDS ở trang đầu; các trang sau dùng lại
                // tổng số đã nhận khi người dùng thực hiện tìm kiếm.
                var totalRecords = inboxPageIndex > 1
                    ? inboxTotalRecords
                    : getTotalRecords(data);
                updateInboxPager(totalRecords);
                $('#lblTotalRecords').text('Tổng số bản ghi: ' + totalRecords);
                $('#inboxResultSummary').show();

                if (totalRecords > 0 && data.ListValue[0] != null) {
                    $(data.ListValue).each(function (a, b) {
                        var c = "<div class=\"inbox-item\" onclick=\"lblNbr_OnRowClickLogFile('" + b.TYPE + "', " + b.ID + "); $(this).addClass('select');\">" + b.NBR + "</div>";
                        $('#lblNbr').append(c);
                    })
                }
            }).fail(function (jqXHR, textStatus, errorThrown) {
                console.error('[GetInboxBySearchLogFile] Request failed', {
                    url: requestUrl,
                    status: jqXHR.status,
                    statusText: jqXHR.statusText,
                    textStatus: textStatus,
                    errorThrown: errorThrown,
                    responseText: jqXHR.responseText,
                    responseJSON: jqXHR.responseJSON,
                    readyState: jqXHR.readyState
                });
            }).always(function (dataOrJqXHR, textStatus) {
                console.log('[GetInboxBySearchLogFile] Request completed', { textStatus: textStatus });
                $('#btnSeacrch').prop('disabled', false);
                getInboxLogRequest = null;
            });

            return getInboxLogRequest;
        }



        function btnSeacrch_OnClick(resetPage) {
            var fromDate = parseSearchDate($('#txtFromDateSearch').val());
            var toDate = parseSearchDate($('#txtToDateSearch').val());

            if (fromDate === null || toDate === null) {
                alert('Vui lòng nhập ngày theo định dạng dd-mm-yyyy.');
                return;
            }

            if (fromDate > toDate) {
                alert('Ngày From không được lớn hơn ngày To.');
                return;
            }

            if (toDate - fromDate > 60 * 24 * 60 * 60 * 1000) {
                alert('Khoảng thời gian tìm kiếm vượt quá 60 ngày. Vui lòng thu hẹp khoảng From–To còn tối đa 60 ngày.');
                return;
            }

            if (resetPage !== false) {
                inboxPageIndex = 1;
            }

            var _date1 = new Date().format('mm-yyyy');
            var _date2 = $('#txtFromDateSearch').val().substring(3,($('#txtFromDateSearch').val().length));
            
            //if (_date1 == _date2)
            //{                
            //    LoadData();
            //}                
            //else
            //{                
            //    LoadDataLogFile();
            //}
            LoadData();
               
        }
        function lblNbr_OnRowClick(ty, id) {
            
            $('#lblNbr div').removeClass('select');
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=MESSAGE_PKG&storeName=GetInboxDetailBy",
                data: JSON.stringify({ P_TYPE: ty, P_ID: id })
            }).always(function (data) {
                if (data.ListValue[0] != null) {
                    var ct = data.ListValue[0].CONTENT;
                    $('#txtAddress').val(getAddress(ct));
                    $('#txtTimeReceive').val(new Date(data.ListValue[0].LETTERNBR_PK).format('dd-mm-yyyy HH:MM'));
                    $('#txtOrigin').val(data.ListValue[0].FROM_PL);
                    $('#txtContent').val(data.ListValue[0].CONTENT);
                    $('#txtDesciption').val(id);
                    
                }
            });
        }


        function lblNbr_OnRowClickLogFile(ty, id) {            
            $('#lblNbr div').removeClass('select');
            var $request = $.ajax({
                method: "PUT",
                url: urlApi + "api/ApiExtension/ExcuteTable?packageName=MESSAGE_PKG&storeName=GetInboxDetailByLogFile",
                data: JSON.stringify({ P_TYPE: ty, P_ID: id })
            }).always(function (data) {
                if (data.ListValue[0] != null) {
                    var ct = data.ListValue[0].CONTENT;
                    $('#txtAddress').val(getAddress(ct));
                    $('#txtTimeReceive').val(new Date(data.ListValue[0].LETTERNBR_PK).format('dd-mm-yyyy HH:MM'));
                    $('#txtOrigin').val(data.ListValue[0].FROM_PL);
                    $('#txtContent').val(data.ListValue[0].CONTENT);
                    $('#txtDesciption').val(id);

                }
            });
        }

        function getAddress(ct) {
            var kq = '',
                fi = 0,
                ta = 0
                tn = '';
            fi = ct.substring(ct.indexOf('\n') + 1, ct.indexOf(' ', ct.indexOf('\n') + 1));
            if (fi.length == 2) {
                fi = ct.indexOf(' ', ct.indexOf('\n') -2);
                ta = ct.indexOf('\n', fi) + 1;
                tn = ct.substring(ta, ct.indexOf(' ', ta));
                while (tn.length != 6) {
                    ta = ct.indexOf('\n', ta) + 1;
                    tn = ct.substring(ta, ct.indexOf(' ', ta));
                }
                kq = ct.substring(fi+3, ta-1);
            }
            return kq;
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
</asp:Content>
