<%@ Page Title="Phân tích xu hướng khai thác" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true" CodeBehind="FlightTrendAnalysis.aspx.cs" Inherits="prjApplication.ReportNew.FlightTrendAnalysis" %>
<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">
    <link rel="stylesheet" href="<%= ResolveUrl("~/ReportNew/ReportNew.css") %>" />
    <link rel="stylesheet" data-report-interactive="true" href="<%= ResolveUrl("~/ReportNew/ReportInteractive.css?v=20260727-3") %>" />
    <section class="rn-app" data-report-view="trend-finished" aria-label="Xu hướng sản lượng khai thác"></section>
    <script src="<%= ResolveUrl("~/ReportNew/ReportControls.js?v=20260724-1") %>"></script>
    <script src="<%= ResolveUrl("~/ReportNew/FlightTrendAnalysisFinished.js?v=20261122-2") %>"></script>
</asp:Content>
