<%@ Page Title="" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master"
AutoEventWireup="true" CodeBehind="SearchExtension.aspx.cs"
Inherits="prjApplication.Permission.SearchExtension" %> <%@ Register
Assembly="CustomControl" Namespace="CustomControl" TagPrefix="cc1" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
  <link href="../Style/assets/css/bootstrap.min.css" rel="stylesheet" />

  <style>
    .preloader {
      display: inline-block;
      padding: 0px;
      border-radius: 100%;
      border: 2px solid;
      border-top-color: rgba(0, 0, 0, 0.65);
      border-bottom-color: rgba(0, 0, 0, 0.15);
      border-left-color: rgba(0, 0, 0, 0.65);
      border-right-color: rgba(0, 0, 0, 0.15);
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
    input {
      text-transform: uppercase;
    }

    #tblSearch {
      width: 100%;
      border-collapse: separate;
      border-spacing: 9px 0;
      background: #f3f9fd;
    }

    #tblSearch .search-extension-time-range-input {
      box-sizing: border-box;
      width: 104px;
    }

    #tblSearch .search-extension-via-input {
      box-sizing: border-box;
      width: 90px;
    }

    #tblSearch .search-extension-remark-input {
      box-sizing: border-box;
      width: 110px;
    }

    #tblSearch .search-extension-flight-date-range {
      display: flex;
      gap: 4px;
      min-width: 218px;
    }

    #tblSearch .search-extension-flight-date-range input {
      box-sizing: border-box;
      width: 107px;
      min-width: 0;
    }

    #tblSearch td {
      padding: 0;
      vertical-align: top;
      white-space: nowrap;
    }

    #tblSearch tr:first-child td {
      padding: 0 2px 5px;
      color: #234761;
      font-size: 11px;
      font-weight: 600;
      line-height: 16px;
    }

    #tblSearch tr:nth-child(2) td {
      padding-bottom: 8px;
    }

    #tblSource {
      font-size: 12px !important;
      width: 100%;
      min-width: 1080px;
      table-layout: fixed;
      margin-bottom: 0;
    }

    #tblSource th,
    #tblSource td {
      padding: 5px 2px;
      white-space: normal !important;
      overflow-wrap: anywhere;
      vertical-align: middle;
    }

    #tblSource th {
      overflow-wrap: normal;
    }

    /* Nhom ma/gio tu Callsign den Craft: gon va can giua ca tieu de/du lieu. */
    #tblSource th:nth-child(n+7):nth-child(-n+16),
    #tblSource td:nth-child(n+7):nth-child(-n+16) {
      text-align: center;
      padding-left: 1px;
      padding-right: 1px;
    }

    #tblSource th:nth-child(n+7):nth-child(-n+16) {
      font-size: 11px;
    }

    #tblSource .search-extension-col-callsign,
    #tblSource .search-extension-col-airport,
    #tblSource .search-extension-col-etd,
    #tblSource .search-extension-col-type,
    #tblSource .search-extension-col-craft {
      min-width: 0;
    }

    #tblSource td:nth-child(17),
    #tblSource td:nth-child(18) {
      white-space: pre-wrap !important;
      text-align: left;
    }

    .search-extension-table-shell {
      position: relative;
      margin-top: 8px;
    }

    .search-extension-table-scroll {
      width: 100%;
      overflow-x: auto;
      overflow-y: visible;
      border: 1px solid #c5d9ea;
      border-radius: 5px;
      -webkit-overflow-scrolling: touch;
    }

    .search-extension-scroll-controls {
      position: absolute;
      top: 50%;
      right: 4px;
      z-index: 5000;
      display: flex !important;
      flex-direction: column;
      gap: 5px;
      transform: translateY(-50%);
      visibility: visible !important;
    }

    .search-extension-scroll-button {
      display: flex;
      width: 34px;
      height: 40px;
      padding: 0;
      align-items: center;
      justify-content: center;
      border: 1px solid rgba(255, 255, 255, .8);
      border-radius: 8px;
      background: linear-gradient(135deg, #337ab7, #185d93);
      color: #fff;
      box-shadow: 0 4px 12px rgba(20, 68, 105, .3);
      transition: background .18s ease, box-shadow .18s ease, transform .18s ease, opacity .18s ease;
      touch-action: none;
      user-select: none;
    }

    .search-extension-scroll-button:hover,
    .search-extension-scroll-button:focus {
      outline: 0;
      background: linear-gradient(135deg, #2f8dcc, #174f7d);
      box-shadow: 0 6px 16px rgba(20, 68, 105, .4);
    }

    .search-extension-scroll-button:active,
    .search-extension-scroll-button.is-holding {
      transform: scale(.95);
    }

    .search-extension-scroll-button:disabled {
      cursor: default;
      opacity: .42;
      box-shadow: none;
      visibility: hidden;
    }

    .search-extension-scroll-symbol {
      font-size: 22px;
      font-weight: 700;
      line-height: 1;
    }
  </style>

  <table id="tblSearch">
    <tr>
      <td>CALLSIGN</td>
      <td>FROM</td>
      <td>TO</td>
      <td>CRAFT</td>
      <td>VIA</td>
      <td>FLIGHT DATE TỪ - ĐẾN</td>
      <td>ETD</td>
      <td>ETA</td>
      <td>FLIGHT TYPE</td>
      <td>TYPE</td>
      <td>PURPOSE</td>
      <td>REMARK</td>
    </tr>
    <tr>
      <td>
        <input id="sCallSign" maxlength="8" class="wid_100px" type="text" />
      </td>
      <td>
        <input id="sFrom_Airp" class="wid_60px" type="text" />
      </td>
      <td>
        <input id="sTo_Airp" class="wid_60px" type="text" />
      </td>
      <td>
        <input
          id="sCraft"
          class="wid_75px"
          data-autocomplete="CRAFT"
          type="text"
        />
      </td>
      <td>
        <input id="sVia" class="search-extension-via-input" maxlength="200" type="text" />
      </td>
      <td>
        <div class="search-extension-flight-date-range">
          <input id="sFromFlightDate" type="text" inputmode="numeric"
            maxlength="10" placeholder="Từ DD-MM-YYYY" autocomplete="off" />
          <input id="sToFlightDate" type="text" inputmode="numeric"
            maxlength="10" placeholder="Đến DD-MM-YYYY" autocomplete="off" />
        </div>
      </td>
      <td>
        <input
          id="sEtdRange"
          class="search-extension-time-range-input"
          type="text"
          inputmode="text"
          maxlength="11"
          placeholder="0800 0900"
          autocomplete="off"
          title="Nhập từ giờ đến giờ ETD, ví dụ 0800 0900"
        />
      </td>
      <td>
        <input
          id="sEtaRange"
          class="search-extension-time-range-input"
          type="text"
          inputmode="text"
          maxlength="11"
          placeholder="0800 0900"
          autocomplete="off"
          title="Nhập từ giờ đến giờ ETA, ví dụ 0800 0900"
        />
      </td>
      <td>
        <input
          id="sFlightType"
          data-autocomplete="FLIGHTTYPE"
          class="wid_60px"
          type="text"
        />
      </td>
      <td style="width: 90px">
        <input
          id="sPermType"
          data-autocomplete="PERMTYPE"
          class="wid_60px"
          type="text"
        />
      </td>
      <td>
        <input
          id="sPurpose"
          data-autocomplete="PURPOSE"
          type="text"
          class="wid_60px"
        />
      </td>
      <td><input id="sRemark" class="search-extension-remark-input" maxlength="500" type="text" /></td>
    </tr>
  </table>

  <button
    type="button"
    id="btnSearchExtension"
    class="btn btn-sm btn-primary"
    onclick="btnSearchExtension_Click()"
  >
    Search
  </button>
  <button
    type="button"
    id="btnClearSearchExten"
    class="btn btn-sm btn-primary"
    onclick="btnClearSearchExten_Click()"
  >
    Clear
  </button>
  <button type="button" id="btnExportSearchExten" class="btn btn-sm btn-success"
    onclick="btnExportSearchExten_Click()">
    <i class="fa fa-file-excel-o"></i> Export Excel
  </button>
  <div class="search-extension-table-shell">
    <div id="searchExtensionTableScroll" class="search-extension-table-scroll">
      <table id="tblSource" class="table table-bordered" data-atfm-responsive-table="off">
        <!-- Tong 100%: thu gon cac cot ma/gio, danh 14.8% cho Remark. -->
        <colgroup>
          <col style="width: 3%" />
          <col style="width: 12%" />
          <col style="width: 7%" />
          <col style="width: 6.3%" />
          <col style="width: 6.2%" />
          <col style="width: 10%" />
          <col style="width: 5.2%" />
          <col style="width: 3.6%" />
          <col style="width: 3.6%" />
          <col style="width: 3.5%" />
          <col style="width: 3.5%" />
          <col style="width: 2.8%" />
          <col style="width: 3.5%" />
          <col style="width: 2.8%" />
          <col style="width: 4.3%" />
          <col style="width: 3.4%" />
          <col style="width: 4.5%" />
          <col style="width: 14.8%" />
        </colgroup>
        <thead>
          <tr>
            <th></th>
            <th>Permission number</th>
            <th>Permission date</th>
            <th>Daily</th>
            <th>Valid<wbr />Hours</th>
            <th>ValidDate</th>
            <th class="search-extension-col-callsign">Callsign</th>

            <th class="search-extension-col-airport">From</th>
            <th class="search-extension-col-airport">To</th>
            <th class="search-extension-col-etd">Etd</th>
            <th class="search-extension-col-etd">Eta</th>
            <th class="search-extension-col-type">Type</th>
            <th>Flight type</th>
            <th>Oper</th>
            <th>Purpose</th>
            <th class="search-extension-col-craft">Craft</th>
            <th>Via</th>
            <th>Remark</th>
          </tr>
        </thead>
        <tbody></tbody>
      </table>
    </div>
    <div class="search-extension-scroll-controls" aria-label="Horizontal table controls">
      <button id="searchExtensionScrollLeft" class="search-extension-scroll-button" type="button"
        title="Scroll table left" aria-label="Scroll table left">
        <span class="search-extension-scroll-symbol" aria-hidden="true">&#10094;</span>
      </button>
      <button id="searchExtensionScrollRight" class="search-extension-scroll-button" type="button"
        title="Scroll table right" aria-label="Scroll table right">
        <span class="search-extension-scroll-symbol" aria-hidden="true">&#10095;</span>
      </button>
    </div>
  </div>

  <script src="../Scripts/CustomDynamic.js"></script>
  <script src="../Scripts/CustumStaticdata.js"></script>
  <script src="../Scripts/CustomPaging.js"></script>
  <script>
           function btnSearchExtension_Click() {
               if (!validateSearchExtensionTimeRanges() || !validateSearchExtensionFlightDateRange()) return;
               $('#tblSource').attr('data-pageindex', '1');
               $('#tblSource').attr('data-total', 0);
               LoadDataBySearch();
           }
           function LoadDataBySearch() {
               var $request = $.ajax({
                   method: "PUT",
                   url: getSearchPermissionsApiUrl(),
                   data: JSON.stringify(getSearchPermissionsApiRequest(getObjectSearch())),
                   contentType: "application/json; charset=utf-8",
                   dataType: "json",
                   beforeSend: function () {
                       $('#tblSource tbody tr').remove();
                       preloadImg('tblSource', 'loadingData', '25px', '25px');
                   },
                   complete: function () {
                       unLoadingData('loadingData');
                       $('#tblSource').paging({
                           onClickButton: 'LoadDataBySearch',
                       });
                       $(window).trigger('resize');
                   },
               }).done(function (response) {
                   var data = readSearchPermissionsApiResponse(response);
                   if (!data || data.Code !== '00') {
                       unLoadingData('loadingData');
                       $('#tblSource').attr('data-total', '0');
                       alert(data && data.Message ? data.Message : 'Không thể tải dữ liệu tìm kiếm.');
                       return;
                   }
                   $('#tblSource tbody tr').remove();
                   $('#tblSource').attr('data-total', data.Total || 0);
                   $.each(data.Items || [], function (a, b) {
                       var permId = parseInt(b.PERM_ID, 10);
                       var permLink = returnEmpty(b.PERMNBR_ID);
                       if (!isNaN(permId) && permId > 0) {
                           permLink = "<a href='#' class='js-view-permission' data-source-type='" + returnEmpty(b.SOURCE_TYPE)
                               + "' data-perm-id='" + permId
                               + "' data-flight-nbr='" + encodeURIComponent(returnEmpty(b.FLIGHTNBR))
                               + "' title='View permission details'>" + returnEmpty(b.PERMNBR_ID) + "</a>";
                       }

                       $('#tblSource tbody').append("<tr>"
                       + "<td>" + b.RNUM + "</td>"
                       + "<td style='white-space: nowrap;'>" + permLink + "</td>"
                       + "<td>" + returnEmpty(new Date(b.PERMDATE).format('dd-mm-yyyy')) + "</td>"
                       + "<td style='white-space: nowrap;'>" + returnEmpty(b.DAYLY) + "</td>"
                       + "<td style='text-align:center; white-space: nowrap;'>" + returnEmpty(b.VALIDDATE) + "</td>"
                       + "<td style='text-align:center; white-space: nowrap;'>" + returnEmpty(b.VALIDDATEPER) + "</td>"
                       + "<td class='search-extension-col-callsign'>" + returnEmpty(b.FLIGHTNBR) + "</td>"

                       + "<td class='search-extension-col-airport'>" + returnEmpty(b.FROM_AIRP) + "</td>"
                       + "<td class='search-extension-col-airport'>" + returnEmpty(b.TO_AIRP) + "</td>"
                       + "<td class='search-extension-col-etd'>" + returnEmpty(b.ETD) + "</td>"
                       + "<td class='search-extension-col-etd'>" + returnEmpty(b.ETA) + "</td>"
                       + "<td class='search-extension-col-type'>" + returnEmpty(b.PERMTYPE) + "</td>"
                       + "<td>" + returnEmpty(b.FTYPE) + "</td>"
                       + "<td>" + returnEmpty(b.OPER_ID) + "</td>"
                       + "<td>" + returnEmpty(b.PURPOSE_ID) + "</td>"
                       + "<td class='search-extension-col-craft'>" + returnEmpty(b.CRAFT) + "</td>"
                       + "<td>" + returnEmpty(b.VIA) + "</td>"
                       + "<td>" + returnEmpty(b.REMARK) + "</td>"
                       + "</tr>");
                   });
               }).fail(function (xhr) {
                   $('#tblSource tbody tr').remove();
                   $('#tblSource').attr('data-total', '0');
                   var message = 'Không thể tải dữ liệu tìm kiếm.';
                   if (xhr.responseJSON && xhr.responseJSON.Message) message += ' ' + xhr.responseJSON.Message;
                   alert(message);
               });
           }
           function getObjectSearch() {
               if ($('#tblSource').attr('data-pageSize') == null) $('#tblSource').attr('data-pageSize', 500);
               if ($('#tblSource').attr('data-pageIndex') == null) $('#tblSource').attr('data-pageIndex', 1);
               var etdRange = parseSearchExtensionTimeRange($('#sEtdRange').val());
               var etaRange = parseSearchExtensionTimeRange($('#sEtaRange').val());
               return {
                   FlightNbr: $.trim($('#sCallSign').val()),
                   FromAirp: $.trim($('#sFrom_Airp').val()),
                   ToAirp: $.trim($('#sTo_Airp').val()),
                   Craft: $.trim($('#sCraft').val()),
                   Via: $.trim($('#sVia').val()),
                   FromFlightDate: $.trim($('#sFromFlightDate').val()),
                   ToFlightDate: $.trim($('#sToFlightDate').val()),
                   FromEtd: etdRange ? etdRange.from : '',
                   ToEtd: etdRange ? etdRange.to : '',
                   FromEta: etaRange ? etaRange.from : '',
                   ToEta: etaRange ? etaRange.to : '',
                   FlightType: $.trim($('#sFlightType').val()),
                   PermType: $.trim($('#sPermType').val()),
                   Purpose: $.trim($('#sPurpose').val()),
                   Remark: $.trim($('#sRemark').val()),
                   PageSize: parseInt($('#tblSource').attr('data-pageSize'), 10) || 500,
                   PageIndex: Math.max(0, (parseInt($('#tblSource').attr('data-pageIndex'), 10) || 1) - 1)
               };
           }
           function getSearchPermissionsApiUrl() {
               var _urlPath = "";
               _urlPath = "api/ApiExtension/ExcuteTable?packageName=A_TEST_SEARCH&storeName=SearchPermissions";
               return urlApi.replace(/\/?$/, '/') + _urlPath;
           }
           function getSearchPermissionsApiRequest(request) {
               return {
                   P_FLIGHTNBR: request.FlightNbr,
                   P_FROM_AIRP: request.FromAirp,
                   P_TO_AIRP: request.ToAirp,
                   P_CRAFT: request.Craft,
                   P_VIA: request.Via,
                   P_FROM_FLIGHTDATE: request.FromFlightDate,
                   P_TO_FLIGHTDATE: request.ToFlightDate,
                   P_FROM_ETD: request.FromEtd,
                   P_TO_ETD: request.ToEtd,
                   P_FROM_ETA: request.FromEta,
                   P_TO_ETA: request.ToEta,
                   P_FLIGHT_TYPE: request.FlightType,
                   P_PERMTYPE: request.PermType,
                   P_PURPOSE: request.Purpose,
                   P_REMARK: request.Remark,
                   P_PAGE_SIZE: request.PageSize,
                   P_PAGE_INDEX: request.PageIndex
               };
           }
           function readSearchPermissionsApiResponse(response) {
               var data = response && response.d ? response.d : response;
               if (!data || data.Code !== '00') {
                   return { Code: data && data.Code || '99',
                       Message: data && data.Message || 'Không thể tải dữ liệu tìm kiếm.',
                       Total: 0, Items: [] };
               }
               var items = data.ListValue;
               if (typeof items === 'string') {
                   try { items = JSON.parse(items); }
                   catch (error) {
                       return { Code: '99', Message: 'Dữ liệu tìm kiếm API trả về không hợp lệ.', Total: 0, Items: [] };
                   }
               }
               if (items == null) items = [];
               if (!$.isArray(items)) {
                   return { Code: '99', Message: 'Danh sách tìm kiếm API trả về không hợp lệ.', Total: 0, Items: [] };
               }
               var total = items.length && items[0] ? Number(items[0].RECORD_SUM) : 0;
               if (!isFinite(total) || total < items.length || Math.floor(total) !== total) {
                   return { Code: '99', Message: 'Tổng số kết quả tìm kiếm API trả về không hợp lệ.', Total: 0, Items: [] };
               }
               return { Code: '00', Message: data.Message || 'Success', Total: total, Items: items };
           }
           function returnEmpty(val) {
               return val == null ? "" : val;
           }
           function btnClearSearchExten_Click() {
               $('#sCallSign').val('');
               $('#sFrom_Airp').val('');
               $('#sTo_Airp').val('');
               $('#sCraft').val('');
               $('#sVia').val('');
               $('#sFromFlightDate, #sToFlightDate').val('');
               $('#sEtdRange').val('');
               $('#sEtaRange').val('');
               $('#sFlightType').val('');
               $('#sPermType').val('');
               $('#sPurpose').val('');
               $('#sRemark').val('');
           }

           function formatSearchExtensionDateInput(input) {
               var digits = (input.value || '').replace(/\D/g, '').slice(0, 8);
               input.value = digits.length > 4
                   ? digits.slice(0, 2) + '-' + digits.slice(2, 4) + '-' + digits.slice(4)
                   : (digits.length > 2 ? digits.slice(0, 2) + '-' + digits.slice(2) : digits);
           }

           function normalizeSearchExtensionTimeToken(value) {
               var digits = String(value || '').replace(/:/g, '');
               if (!/^\d{4}$/.test(digits)) return null;
               var hour = parseInt(digits.slice(0, 2), 10);
               var minute = parseInt(digits.slice(2), 10);
               return hour <= 23 && minute <= 59 ? digits : null;
           }

           function parseSearchExtensionTimeRange(value) {
               var raw = $.trim(value || '');
               if (!raw) return { from: '', to: '', display: '' };
               var parts = raw.replace(/[;,\-]+/g, ' ').split(/\s+/);
               if (parts.length < 1 || parts.length > 2) return null;
               var from = normalizeSearchExtensionTimeToken(parts[0]);
               var to = normalizeSearchExtensionTimeToken(parts.length === 2 ? parts[1] : parts[0]);
               if (!from || !to || from > to) return null;
               return { from: from, to: to, display: from + ' ' + to };
           }

           function validateSearchExtensionTimeRange(inputId, label) {
               var input = document.getElementById(inputId);
               var raw = $.trim(input.value);
               if (!raw) return true;
               var range = parseSearchExtensionTimeRange(raw);
               if (!range) {
                   alert('Khung giờ ' + label + ' phải có dạng 0800 0900 hoặc 08:00 09:00; từ giờ không được lớn hơn đến giờ.');
                   input.focus();
                   return false;
               }
               input.value = range.display;
               return true;
           }

           function validateSearchExtensionTimeRanges() {
               return validateSearchExtensionTimeRange('sEtdRange', 'ETD')
                   && validateSearchExtensionTimeRange('sEtaRange', 'ETA');
           }

           function parseSearchExtensionDate(value) {
               var match = /^(\d{2})-(\d{2})-(\d{4})$/.exec($.trim(value || ''));
               if (!match) return null;
               var day = parseInt(match[1], 10), month = parseInt(match[2], 10), year = parseInt(match[3], 10);
               var date = new Date(year, month - 1, day);
               return date.getFullYear() === year && date.getMonth() === month - 1 && date.getDate() === day
                   ? date : null;
           }

           function validateSearchExtensionFlightDateRange() {
               var fromValue = $.trim($('#sFromFlightDate').val());
               var toValue = $.trim($('#sToFlightDate').val());
               if (!fromValue && !toValue) return true;
               var fromDate = fromValue ? parseSearchExtensionDate(fromValue) : null;
               var toDate = toValue ? parseSearchExtensionDate(toValue) : null;
               if ((fromValue && !fromDate) || (toValue && !toDate)) {
                   alert('FLIGHT DATE phải đúng định dạng DD-MM-YYYY và là ngày hợp lệ.');
                   (fromValue && !fromDate ? $('#sFromFlightDate') : $('#sToFlightDate')).focus();
                   return false;
               }
               if (fromDate && toDate && fromDate > toDate) {
                   alert('Từ ngày FLIGHT DATE không được lớn hơn Đến ngày.');
                   $('#sFromFlightDate').focus();
                   return false;
               }
               return true;
           }

           function escapeExcelCell(value) {
               return $('<div/>').text(value == null ? '' : String(value)).html();
           }

           function btnExportSearchExten_Click() {
               if (!validateSearchExtensionTimeRanges() || !validateSearchExtensionFlightDateRange()) return;
               var request = getObjectSearch();
               var pageSize = 1000;
               var pageIndex = 0;
               var total = 0;
               var allItems = [];
               var exportFinished = false;
               var $button = $('#btnExportSearchExten').prop('disabled', true);

               function loadPage() {
                   request.PageSize = pageSize;
                   request.PageIndex = pageIndex;
                   $.ajax({
                       method: 'PUT',
                       url: getSearchPermissionsApiUrl(),
                       data: JSON.stringify(getSearchPermissionsApiRequest(request)),
                       contentType: 'application/json; charset=utf-8',
                       dataType: 'json'
                   }).done(function (response) {
                       var data = readSearchPermissionsApiResponse(response);
                       if (!data || data.Code !== '00') {
                           exportFinished = true;
                           alert(data && data.Message ? data.Message : 'Không thể tải dữ liệu để export.');
                           return;
                       }
                       total = data.Total || 0;
                       allItems = allItems.concat(data.Items || []);
                       if (allItems.length < total && (data.Items || []).length) {
                           pageIndex++;
                           loadPage();
                           return;
                       }
                       exportFinished = true;
                       exportSearchExtensionExcel(allItems);
                   }).fail(function (xhr) {
                       exportFinished = true;
                       alert('Không thể tải dữ liệu để export.' + (xhr.responseJSON && xhr.responseJSON.Message ? ' ' + xhr.responseJSON.Message : ''));
                   }).always(function () {
                       if (exportFinished) $button.prop('disabled', false);
                   });
               }
               loadPage();
           }

           function exportSearchExtensionExcel(items) {
               var headers = ['NO', 'PERMISSION NUMBER', 'PERMISSION DATE', 'DAILY', 'VALID HOURS', 'VALID DATE',
                    'CALLSIGN', 'FROM', 'TO', 'ETD', 'ETA', 'TYPE', 'FLIGHT TYPE', 'OPER', 'PURPOSE', 'CRAFT', 'VIA', 'REMARK'];
               var keys = ['RNUM', 'PERMNBR_ID', 'PERMDATE', 'DAYLY', 'VALIDDATE', 'VALIDDATEPER',
                    'FLIGHTNBR', 'FROM_AIRP', 'TO_AIRP', 'ETD', 'ETA', 'PERMTYPE', 'FTYPE', 'OPER_ID', 'PURPOSE_ID', 'CRAFT', 'VIA', 'REMARK'];
               var html = '<html><head><meta charset="utf-8">'
                    + '<style>.excel-time-text { mso-number-format:"\\@"; }</style>'
                    + '</head><body><table border="1"><thead><tr>';
               $.each(headers, function (_, header) { html += '<th>' + escapeExcelCell(header) + '</th>'; });
               html += '</tr></thead><tbody>';
               $.each(items, function (_, item) {
                   html += '<tr>';
                   $.each(keys, function (_, key) {
                       var cssClass = key === 'ETD' || key === 'ETA' ? ' class="excel-time-text"' : '';
                       html += '<td' + cssClass + '>' + escapeExcelCell(item[key]) + '</td>';
                   });
                   html += '</tr>';
               });
               html += '</tbody></table></body></html>';
               var blob = new Blob(['\ufeff', html], { type: 'application/vnd.ms-excel;charset=utf-8' });
               var url = window.URL.createObjectURL(blob);
               var link = document.createElement('a');
               var now = new Date();
               function two(value) { return value < 10 ? '0' + value : String(value); }
               var timestamp = now.getFullYear() + two(now.getMonth() + 1) + two(now.getDate()) + '_'
                   + two(now.getHours()) + two(now.getMinutes()) + two(now.getSeconds());
               link.href = url;
               link.download = 'SearchExtension_' + timestamp + '.xls';
               document.body.appendChild(link);
               link.click();
               document.body.removeChild(link);
               window.URL.revokeObjectURL(url);
           }

           function initializeSearchExtensionScrollControls() {
               var scrollContainer = document.getElementById('searchExtensionTableScroll');
               var leftButton = document.getElementById('searchExtensionScrollLeft');
               var rightButton = document.getElementById('searchExtensionScrollRight');
               if (!scrollContainer || !leftButton || !rightButton
                   || rightButton.getAttribute('data-bound') === 'true') return;

               leftButton.setAttribute('data-bound', 'true');
               rightButton.setAttribute('data-bound', 'true');

               function updateButtonState() {
                   var maxScrollLeft = Math.max(0, scrollContainer.scrollWidth - scrollContainer.clientWidth);
                   leftButton.disabled = scrollContainer.scrollLeft <= 1;
                   rightButton.disabled = maxScrollLeft <= 1 || scrollContainer.scrollLeft >= maxScrollLeft - 1;
               }

               function getScrollStep() {
                   var header = document.querySelector('#tblSource thead .search-extension-col-callsign');
                   var columnWidth = header ? header.getBoundingClientRect().width : 110;
                   return Math.max(180, Math.round(columnWidth * 2));
               }

               function bindScrollButton(button, direction) {
                   var holdTimer = null;
                   var holdFrame = null;
                   var isHolding = false;

                   function scrollOneStep() {
                       scrollContainer.scrollBy({
                           left: direction * getScrollStep(),
                           behavior: 'smooth'
                       });
                   }

                   function scrollContinuously() {
                       scrollContainer.scrollLeft += direction * 4;
                       holdFrame = window.requestAnimationFrame(scrollContinuously);
                   }

                   function beginHold(event) {
                       if (button.disabled || (event.button !== undefined && event.button !== 0)) return;
                       event.preventDefault();
                       isHolding = false;
                       if (button.setPointerCapture && event.pointerId !== undefined) {
                           button.setPointerCapture(event.pointerId);
                       }
                       holdTimer = window.setTimeout(function () {
                           isHolding = true;
                           button.classList.add('is-holding');
                           scrollContinuously();
                       }, 280);
                   }

                   function endHold(event) {
                       if (holdTimer === null && holdFrame === null) return;
                       window.clearTimeout(holdTimer);
                       holdTimer = null;
                       if (holdFrame !== null) window.cancelAnimationFrame(holdFrame);
                       holdFrame = null;
                       button.classList.remove('is-holding');
                       if (!isHolding) scrollOneStep();
                       isHolding = false;
                       if (event) event.preventDefault();
                   }

                   button.addEventListener('pointerdown', beginHold);
                   button.addEventListener('pointerup', endHold);
                   button.addEventListener('pointercancel', endHold);
                   button.addEventListener('lostpointercapture', endHold);
                   button.addEventListener('click', function (event) {
                       if (event.detail === 0 && !button.disabled) scrollOneStep();
                   });
               }

               bindScrollButton(leftButton, -1);
               bindScrollButton(rightButton, 1);
               scrollContainer.addEventListener('scroll', updateButtonState);
               window.addEventListener('resize', updateButtonState);
               updateButtonState();
           }

           $(document).ready(function () {
               initializeSearchExtensionScrollControls();
               $('#sEtdRange, #sEtaRange').on('blur', function () {
                   var range = parseSearchExtensionTimeRange(this.value);
                   if (range) this.value = range.display;
               });
           });

           $('#tblSearch input[type="text"]').each(function () {
               if (this.id === 'sFromFlightDate' || this.id === 'sToFlightDate') return;
               $(this).ValidateTip();
           })
           $('#sFromFlightDate, #sToFlightDate').on('input', function () {
               formatSearchExtensionDateInput(this);
           });
           $('#tblSource').on('click', '.js-view-permission', function (event) {
               event.preventDefault();
               getcontentPerm(
                   $(this).attr('data-perm-id'),
                   decodeURIComponent($(this).attr('data-flight-nbr') || ''),
                   $(this).attr('data-source-type')
               );
           });

           function getcontentPerm(permId, flightNbr, sourceType) {
               var normalizedPermId = parseInt(permId, 10);
               if (isNaN(normalizedPermId) || normalizedPermId <= 0) {
                   alert('Permission ID is invalid.');
                   return false;
               }

               var normalizedSourceType = String(sourceType || '').toUpperCase() === 'NO' ? 'NO' : 'SC';
               var viewPage = normalizedSourceType === 'NO' ? 'View_PermNo.aspx' : 'View_PermSC.aspx';
               var viewUrl = '<%= Page.ResolveUrl("~/Permission/") %>' + viewPage
                   + '?Menu_Id=' + encodeURIComponent('<%= System.Web.HttpUtility.JavaScriptStringEncode(Request.Params["Menu_ID"] ?? string.Empty) %>')
                   + '&ID=' + encodeURIComponent(normalizedPermId)
                   + '&FlightNbr=' + encodeURIComponent($.trim(flightNbr || ''));
               var detailWindow = window.open(
                   viewUrl,
                   '_blank',
                   'toolbar=yes,scrollbars=yes,resizable=yes'
               );

               if (detailWindow) {
                   detailWindow.resizeTo(window.screen.availWidth, window.screen.availHeight);
                   detailWindow.focus();
               } else {
                   alert('Please allow pop-ups to view permission details.');
               }

               return false;
           }
  </script>
</asp:Content>
