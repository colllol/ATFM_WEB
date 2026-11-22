<%@ Page Title="" Language="C#" MasterPageFile="~/Masters/ATFM_New.Master" AutoEventWireup="true"
    CodeBehind="ListCancel.aspx.cs" Inherits="prjApplication.CancelFlight.ListCancel" %>

<%@ Register TagPrefix="cc1" Namespace="prjComponents.UI.WebControls" Assembly="prjComponents" %>
<%@ Import Namespace="prjComponents" %>
<%@ Register Assembly="AjaxControlToolkit" Namespace="AjaxControlToolkit" TagPrefix="cc2" %>
<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
     <link href="../Style/StyleReports.css" rel="stylesheet" />
    <link href="../Scripts/DateTimeJQ/jquery.datetimepicker.css" rel="stylesheet" />    
    <script src="../Scripts/DateTimeJQ/jquery.datetimepicker.js"></script>
    <link href="../Style/assets/css/bootstrap.min.css" rel="stylesheet" />
     <style type="text/css">
        .w3-example {
        background-color: #f1f1f1;
       
    }
       
   </style>
   <script type="text/javascript" src="../Scripts/jsapi.js"></script>
   <script type="text/javascript" src="../Scripts/uds_api_contents.js"></script>     
     <asp:Panel ID="pnlList" runat="server">
        <div id="cancelListApp" data-oper="<%= txtSearch_UserName.ClientID %>" data-date="<%= txtd.ClientID %>" data-search="<%= btnExportExel.ClientID %>">
        <span style="font-weight: bold;">+ FLIGHT LIST</span>

         <table border="0" cellspacing="1px" cellspacing="1px" style="width: 100%">
            <tr>
                <td style="text-align: right">
                    <div class="classSearchHeader">
                        <table border="0" cellspacing="1px" cellspacing="1px" style="text-align: right; width: 100%">
                            <tr>
                                <td style="width: 20%; text-align: left;">  
                                   
                                     <asp:TextBox ID="txtSearch_UserName" Width="90%" CssClass="inputtext" runat="server"
                                    placeholder="Search OPER"
                                   ></asp:TextBox>                                  
                                </td>
                                <td style="width: 20%; text-align: left;">  
                                    <asp:TextBox ID="txtd" Width="90%" CssClass="inputtext" runat="server"
                                    placeholder="Search date"
                                   ></asp:TextBox> 
                                                                      
                                </td>
                                <td style="width: 20%; text-align: left;">
                                    <input id="txtCancelCallsign" type="text" maxlength="20" class="inputtext" style="width:90%;text-transform:uppercase"
                                        placeholder="Search CALLSIGN (HVN7203 / 7203)" aria-label="Tìm theo CALLSIGN" autocomplete="off" />
                                </td>
                                <td style="width: 40%; text-align: left;">
                                   
                                    <asp:LinkButton runat="server" ID="btnExportExel" CssClass="btn btn-sm btn-primary btn-bold"
                                    OnClick="btnExcel_Click" OnClientClick="return window.cancelListSearch ? window.cancelListSearch() : false;">
                                                    <span class="glyphicon glyphicon-download-alt"></span>
                                                    Search
                                </asp:LinkButton>
                                    <asp:Literal ID="lit" runat="server"></asp:Literal>
                                </td>
                            </tr>
                        </table>
                    </div>
                </td>
            </tr>
            <tr>
                <td style="height: 10px"></td>
            </tr>
            <tr>
                <td>
                    <div id="cancelListMessage" role="status" aria-live="polite">Chọn ngày, OPER/CALLSIGN rồi bấm Search.</div>
                    <div id="cancelListResults"></div>
                    <div id="cancelListPager"></div>
                    <div id="cancelListLegacy" hidden="hidden">
                    <asp:DataGrid runat="server" ID="grdListUser" AutoGenerateColumns="false" 
                        Width="100%" 
                        CssClass="Grid">
                        <ItemStyle CssClass="GridItem"></ItemStyle>
                        <AlternatingItemStyle CssClass="GridAltItem" />
                        <HeaderStyle CssClass="GridHeader"></HeaderStyle>
                        <Columns>
                            <asp:TemplateColumn>
                                <HeaderStyle HorizontalAlign="Center" Width="5%"></HeaderStyle>
                                <ItemStyle HorizontalAlign="Center" Width="5%"></ItemStyle>
                                <HeaderTemplate>
                                    OPER
                                </HeaderTemplate>
                                <ItemTemplate>
                                    <%# DataBinder.Eval(Container.DataItem, "OPER_ID") %>
                                </ItemTemplate>
                            </asp:TemplateColumn>
                            <asp:TemplateColumn>
                                <HeaderStyle HorizontalAlign="Center" Width="8%"></HeaderStyle>
                                <ItemStyle HorizontalAlign="Center" Width="8%"></ItemStyle>
                                <HeaderTemplate>
                                    FLIGHTDATE
                                </HeaderTemplate>
                                <ItemTemplate>
                                   <%--<%# Convert.ToDateTime(DataBinder.Eval(Container.DataItem, "FLIGHTDATE")).ToString("dd-mm-yyyy") %>--%>
                                    <%# DataBinder.Eval(Container.DataItem, "FLIGHTDATE") %>
                                </ItemTemplate>
                            </asp:TemplateColumn>
                           <asp:TemplateColumn>
                                <HeaderStyle HorizontalAlign="Center" Width="5%"></HeaderStyle>
                                <ItemStyle HorizontalAlign="Center" Width="5%"></ItemStyle>
                                <HeaderTemplate>
                                    CALLSIGN
                                </HeaderTemplate>
                                <ItemTemplate>
                                   <%# DataBinder.Eval(Container.DataItem, "CALLSIGN") %>
                                </ItemTemplate>
                            </asp:TemplateColumn>
                             <asp:TemplateColumn>
                                <HeaderStyle HorizontalAlign="Center" Width="20%"></HeaderStyle>
                                <ItemStyle HorizontalAlign="Center" Width="20%"></ItemStyle>
                                <HeaderTemplate>
                                    FROM_AIRP
                                </HeaderTemplate>
                                <ItemTemplate>
                                   <%# DataBinder.Eval(Container.DataItem, "FROM_AIRP") %>
                                </ItemTemplate>
                            </asp:TemplateColumn>
                           <asp:TemplateColumn>
                                <HeaderStyle HorizontalAlign="Left" Width="20%"></HeaderStyle>
                                <ItemStyle HorizontalAlign="left" Width="20%"></ItemStyle>
                                <HeaderTemplate>
                                    TO_AIRP
                                </HeaderTemplate>
                                <ItemTemplate>
                                   <%# DataBinder.Eval(Container.DataItem, "TO_AIRP") %>
                                </ItemTemplate>
                            </asp:TemplateColumn>

                            <asp:TemplateColumn>
                                <HeaderStyle HorizontalAlign="Left" Width="20%"></HeaderStyle>
                                <ItemStyle HorizontalAlign="left" Width="20%"></ItemStyle>
                                <HeaderTemplate>
                                    ETD
                                </HeaderTemplate>
                                <ItemTemplate>
                                    <%# DataBinder.Eval(Container.DataItem, "ETD") %>
                                </ItemTemplate>
                            </asp:TemplateColumn>
                        </Columns>
                    </asp:DataGrid>
                    </div>

                </td>
            </tr>            
        </table>
<script language="javascript" type="text/javascript">

        $('#<%= txtd.ClientID %>').datetimepicker({
            mask: '39/19/9999',
            timepicker: false,
            formatTime: '',
            format: 'd/m/Y',
            formatDate: 'd/m/Y'
        });       
    </script>
        </div>
    </asp:Panel>
    <script src="<%= ResolveUrl("~/CancelFlight/ListCancel.js?v=20261122-1") %>"></script>
    
</asp:Content>
