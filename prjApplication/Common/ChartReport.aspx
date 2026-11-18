<%@ Page Title="VATM Flight Analytics" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true" CodeBehind="ChartReport.aspx.cs" Inherits="prjApplication.Common.ChartReport" %>
<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">
    <link rel="stylesheet" href="<%= ResolveUrl("~/ReportNew/ReportNew.css") %>" />
    <link rel="stylesheet" data-report-interactive="true" href="<%= ResolveUrl("~/ReportNew/ReportInteractive.css?v=20260912-1") %>" />
    <style>
        .rn-app[data-current-day-summary="true"] .rn-filters { grid-template-columns: minmax(0, 1.25fr) minmax(120px, .7fr) auto; }
        .rn-current-status-chart { margin: 12px 0 24px; text-align: center; }
        .rn-current-status-chart svg { display: block; width: 260px; max-width: 100%; height: auto; margin: 0 auto; font-family: inherit; }
        @media (max-width: 600px) { .rn-app[data-current-day-summary="true"] .rn-filters { grid-template-columns: 1fr; } }
    </style>
    <section class="rn-app" data-report-view="dashboard" data-current-day-summary="true"></section>
    <script src="<%= ResolveUrl("~/Style/assets/js/select2.min.js") %>"></script>
    <script src="<%= ResolveUrl("~/ReportNew/ReportNew.js") %>"></script>
    <script src="<%= ResolveUrl("~/ReportNew/ChartReportToday.js?v=20261118-4") %>"></script>
    <script src="<%= ResolveUrl("~/ReportNew/Dashboard.js?v=20261118-3") %>"></script>
</asp:Content>
