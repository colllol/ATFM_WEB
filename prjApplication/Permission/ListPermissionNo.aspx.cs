using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;
using prjBusinessLogic;
using prjInfo;
using System.Web.Script.Serialization;
using System.Text;
using System.IO;
using Newtonsoft.Json;
using Newtonsoft.Json.Converters;
using System.Data;
using TuesPechkin;
using System.Web.UI.HtmlControls;
using System.Globalization;
using System.Configuration;
using Oracle.ManagedDataAccess.Client;

namespace prjApplication.Permission
{
    public partial class ListPermissionNo : PageBaseCallBack
    {
        #region newList
        public string _ListAero
        {
            get
            {
                string kq = "";
                foreach (var item in new AeroDAL().GetListAll())
                {
                    kq += item.AE_CODE + ",";
                }
                return kq.Substring(0, kq.Length - 1);
            }
        }
        public string _ListPurpose
        {
            get
            {
                string kq = "";
                foreach (var item in new FlyPurposeDAL().GetAllObject())
                {
                    kq += item.PURPOSE_CODE + ",";
                }
                return kq.Substring(0, kq.Length - 1);
            }
        }
        public string _ListCraft
        {
            get
            {
                string kq = "[";
                foreach (var item in new CraftTypeDAL().GetAllCraftType())
                {
                    kq += "{\"craftid\":\"" + item.ID + "\", \"name\":\"" + item.MA + "\"},";
                }
                kq = kq.Substring(0, kq.Length - 1);
                return kq + "]";
            }
        }
        public string _ListOper
        {
            get
            {
                string kq = "";
                foreach (var item in new OperDAL().GetAllObject())
                {
                    kq += item.OPER_ICAO + ",";
                }
                return kq.Substring(0, kq.Length - 1);
            }
        }
        #endregion
        public string _phanCach = "::::";
        public string _IdSelect = "0";
        private string _AliasSession = "ListPermissionNo";
        protected bool IsAdminUser
        {
            get
            {
                return _user != null
                    && String.Equals(
                        (_user.UserName ?? String.Empty).Trim(),
                        "admin",
                        StringComparison.OrdinalIgnoreCase);
            }
        }

        #region Permission schedule expiry
        private readonly Dictionary<long, DateTime?> _scheduleEndDates = new Dictionary<long, DateTime?>();

        protected bool IsPermissionExpired(object permIdValue)
        {
            long permId;
            DateTime? endDate;
            return Int64.TryParse(Convert.ToString(permIdValue, CultureInfo.InvariantCulture), out permId)
                && _scheduleEndDates.TryGetValue(permId, out endDate)
                && endDate.HasValue
                && endDate.Value.Date < DateTime.Today;
        }

        private void IncludeScheduleEndDate(long permId, object daysFlightValue, object maxDateValue)
        {
            DateTime endDate;
            DateTime? previousEndDate;
            if (!TryGetScheduleEndDate(daysFlightValue, maxDateValue, out endDate))
            {
                // An unknown detail must not make a partly parsed schedule look expired.
                _scheduleEndDates[permId] = null;
                return;
            }

            if (!_scheduleEndDates.TryGetValue(permId, out previousEndDate)
                || (previousEndDate.HasValue && endDate > previousEndDate.Value))
                _scheduleEndDates[permId] = endDate;
        }

        private static bool TryGetScheduleEndDate(object daysFlightValue, object maxDateValue, out DateTime endDate)
        {
            endDate = DateTime.MinValue;
            string daysFlight = Convert.ToString(daysFlightValue, CultureInfo.InvariantCulture);
            if (!String.IsNullOrWhiteSpace(daysFlight))
            {
                string[] dates = daysFlight.Split(new[] { ',', ';', '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries);
                foreach (string date in dates)
                {
                    DateTime flightDate;
                    if (!TryParseScheduleDate(date, out flightDate))
                        return false;
                    if (flightDate > endDate)
                        endDate = flightDate;
                }
                return endDate != DateTime.MinValue;
            }

            // MAX_DATE is the fallback for older details without DAYSFLIGHT.
            return TryParseScheduleDate(maxDateValue, out endDate);
        }

        private static bool TryParseScheduleDate(object value, out DateTime date)
        {
            date = DateTime.MinValue;
            if (value == null || value == DBNull.Value)
                return false;
            if (value is DateTime)
            {
                date = ((DateTime)value).Date;
                return date != DateTime.MinValue;
            }

            // Always interpret numeric dates as day/month/year, regardless of server locale.
            var culture = (CultureInfo)CultureInfo.InvariantCulture.Clone();
            culture.DateTimeFormat.Calendar.TwoDigitYearMax = DateTime.Today.Year / 100 * 100 + 49;
            string[] formats =
            {
                "d/M/yyyy", "d-M-yyyy", "d-MMM-yyyy", "yyyy-MM-dd", "ddMMyyyy",
                "d/M/yy", "d-M-yy", "d-MMM-yy", "ddMMyy",
                "d/M/yyyy HH:mm:ss", "d-M-yyyy HH:mm:ss", "yyyy-MM-dd HH:mm:ss"
            };
            if (!DateTime.TryParseExact(Convert.ToString(value, CultureInfo.InvariantCulture).Trim(),
                    formats, culture, DateTimeStyles.AllowWhiteSpaces, out date))
                return false;
            date = date.Date;
            return date != DateTime.MinValue;
        }
        #endregion

        private void LoadScheduleEndDates(IEnumerable<PermMasterNo> permissions)
        {
            _scheduleEndDates.Clear();
            long[] permIds = (permissions ?? Enumerable.Empty<PermMasterNo>())
                .Where(permission => permission != null && permission.PERM_ID > 0)
                .Select(permission => permission.PERM_ID).Distinct().ToArray();
            if (permIds.Length == 0)
                return;

            try
            {
                ConnectionStringSettings setting = ConfigurationManager.ConnectionStrings["SlotsOracle"];
                if (setting == null || String.IsNullOrWhiteSpace(setting.ConnectionString))
                    throw new ConfigurationErrorsException("Missing SlotsOracle connection string for permission schedules.");

                // Read all details for this page in batches, not one query per permission.
                using (var connection = new OracleConnection(setting.ConnectionString))
                {
                    connection.Open();
                    for (int offset = 0; offset < permIds.Length; offset += 500)
                    {
                        using (OracleCommand command = connection.CreateCommand())
                        {
                            command.BindByName = true;
                            command.CommandTimeout = 30;
                            var binds = new List<string>();
                            foreach (long permId in permIds.Skip(offset).Take(500))
                            {
                                string name = "p" + binds.Count;
                                binds.Add(":" + name);
                                command.Parameters.Add(name, OracleDbType.Int64).Value = permId;
                            }
                            command.CommandText = "SELECT PERM_ID, DAYSFLIGHT, MAX_DATE FROM T_PERMDETAIL_NO"
                                + " WHERE PERM_ID IN (" + String.Join(",", binds) + ")";
                            using (OracleDataReader reader = command.ExecuteReader())
                            {
                                while (reader.Read())
                                    IncludeScheduleEndDate(Convert.ToInt64(reader["PERM_ID"]),
                                        reader["DAYSFLIGHT"], reader["MAX_DATE"]);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                // Keep the list usable, but do not show an expiry warning from incomplete data.
                _scheduleEndDates.Clear();
                System.Diagnostics.Trace.TraceWarning("ListPermissionNo: cannot load schedule end dates. {0}", ex.Message);
            }
        }

        public string _ObjRender
        {
            get
            {
                PermMasterNo obj = new PermMasterNo();

                var ser = new JavaScriptSerializer();
                ser.RegisterConverters(new JavaScriptConverter[] { new DateTimeConverter() });
                return ser.Serialize(obj);
            }
        }

        #region page event
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
            {
                
                LoadData();
                //ddl_Load();
                btnAddNew.Enabled = _Role.R_Add;
            }
        }
        #endregion


        #region Call back

        public override string GetCallbackResult()
        {
            if (_EventArgument == "") return "";
            string kq = "";
            string[] _arg = _EventArgument.Split(new string[] { "_____" }, StringSplitOptions.RemoveEmptyEntries);
            string[] ThamSo = _arg[0].Split(new string[] { "::::" }, StringSplitOptions.RemoveEmptyEntries);
            switch (_arg[1])
            {
                case "btnUpdateOnclick":
                    kq = btnUpdateOnclick(_arg[0]);
                    break;
                case "btnCreateOnclick":
                    kq = btnCreateOnclick(_arg[0]);
                    break;
                case "GetOneFlight":
                    kq = GetOneFlight(_arg[0]);
                    break;
                case "LoadDataGrid":
                    kq = LoadDataGrid(ThamSo);
                    break;
                case "btnDeleteOnclick":
                    kq = btnDeleteOnclick(_arg[0]);
                    break;
                case "mbtnAddNewFlightDetailOnclick":
                    kq = mbtnAddNewFlightDetailOnclick(_arg[0]);
                    break;
                case "mShowDetail":
                    kq = mShowDetail(_arg[0]);
                    break;
                case "mDeleteRowOnclick":
                    kq = mDeleteRowOnclick(_arg[0]).ToLower();
                    break;
                case "mbtnUpdateFlightDetailOnclick":
                    kq = mbtnUpdateFlightDetailOnclick(_arg[0]);
                    break;
                case "RestoreHistory":
                    kq = RestoreHistory(ThamSo);
                    break;
                case "btnSearchExtension_Click":
                    kq = btnSearchExtension_Click(_arg[0]);
                    break;
                case "LoadPermDetailNoActionHistory":
                    kq = LoadPermDetailNoActionHistory(_arg[0]);
                    break;
            }
            return kq;
        }

        #endregion

        #region PHAN SEARCH

        protected void linkSearch_Click(object sender, EventArgs e)
        {

            PhanTrang1.PageIndex = 0;
            LoadData();
        }
        
        public string GetWhereConditionInGrid()
        {
            string where = @" 1=1
                AND PERMDATE >= ADD_MONTHS(TRUNC(SYSDATE), -12)
                AND PERMDATE < TRUNC(SYSDATE) + 1 ";

            where = AppendContainsCondition(where, "PERMNBR_ID", txtSearchPERMNBR_ID.Value);
            where = AppendContainsCondition(where, "AUTHOR_NAME", txtSearchAUTHOR.Value);
            where = AppendContainsCondition(where, "PERMTYPE", txtSearchTYPE.Value);
            where = AppendContainsCondition(where, "FLIGHTTYPE", txtSearchFLIGHTTYPE.Value);
            where = AppendContainsCondition(where, "PERMNBR", txtSearchNUMBER.Value);
            where = AppendContainsCondition(where, "VERSION", txtSearchVERSION.Value);

            if (!String.IsNullOrWhiteSpace(txtSearchDATE.Value))
                where += " AND PERMDATE = " + whereDateHelper(txtSearchDATE.Value.Trim());

            where = AppendContainsCondition(where, "OPER_ID", txtSearchOPER.Value);
            where = AppendContainsCondition(where, "REFERENCE", txtSearchREFERENCE.Value);

            int validHours;
            if (!String.IsNullOrWhiteSpace(txtSearchVALIDHOURS.Value)
                && Int32.TryParse(txtSearchVALIDHOURS.Value.Trim(), out validHours))
                where += " AND VALIDHOURS = " + validHours;

            return HttpUtility.UrlEncode(where.ToUpper());
        }

        private static string AppendContainsCondition(string where, string columnName, string value)
        {
            if (String.IsNullOrWhiteSpace(value))
                return where;

            string safeValue = UltilFunc.SqlFormatText(value.Trim().ToUpperInvariant());
            return where + String.Format(" AND UPPER({0}) LIKE '%{1}%'", columnName, safeValue);
        }
        private string whereDateHelper(string value)
        {
            return $"TO_DATE('{value}', 'DD-MM-YYYY')";
        }

        protected void btnAddNew_Click(object sender, EventArgs e)
        {
            Response.Redirect("~/Permission/Edit_PermNo.aspx?Menu_ID=" + Page.Request["Menu_ID"].ToString());
        }
        #endregion

        #region function
        private string btnSearchExtension_Click(string thamso)
        {
            var dateTimeConverter = new IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            var obj = Newtonsoft.Json.JsonConvert.DeserializeObject<object>(thamso, dateTimeConverter);
            DataTable dt1 = new clsResuftAPI().GetTableApiExtension("PERM_PKG", "SearchExtentsion", obj);
            if (dt1 == null || dt1.Rows.Count < 1) return "0";
            string kq = string.Empty;
            foreach (DataRow r in dt1.Rows)
            {
                kq += $"<tr>";

                /*
                 * 
                 <a href="#" onclick="window.open('<%= Page.ResolveUrl("~/SendMessage/SendMessageFlight.aspx") + "?Menu_Id=" + Request.Params["Menu_ID"] %>','_blank','toolbar=yes,scrollbars=yes,resizable=yes').resizeTo(window.screen.availWidth, window.screen.availHeight).moveTo(0,0)"
                        data-toggle="tooltip" title="Send message">
                 */
                kq += $"<td><a href='#' onclick=\"window.open('{ Page.ResolveUrl("~/Permission/") }{ (r["NHAY"].ToString() == "NO" ? "Edit_PermNo.aspx" : "Edit_PermSc.aspx") }?Menu_Id={Request.Params["Menu_ID"]}&ID={ r["PERM_ID"].ToString()}','_blank','toolbar=yes,scrollbars=yes,resizable=yes').resizeTo(window.screen.availWidth, window.screen.availHeight).moveTo(0,0)\" data-toggle=\"tooltip\" title=\"Go to Perm\">{r["Permnbr_id"]}</a></td>";
                kq += $"<td>{r["author_id"]}</td>";
                kq += $"<td>{r["NHAY"]}</td>";
                kq += $"<td>{r["permnbr"]}</td>";
                kq += $"<td>{r["Version"]}</td>";
                kq += $"<td>{DateTime.Parse(r["permdate"].ToString()).ToString("dd/MM/yyyy")}</td>";
                kq += $"<td>{r["oper_id"]}</td>";
                kq += $"<td>{r["Reference"]}</td>";
                kq += $"<td>{r["Validhours"]}</td>";
                kq += $"<td>{r["Season"]}</td>";
                kq += $"<td>{r["NHAY"]}</td>";
                kq += "</tr>";
            }
            return kq;
        }
        void LoadData()
        {
            List<PermMasterNo> t = new PermMasterNoDAL().GetPageObject(PhanTrang1.PageSize, PhanTrang1.PageIndex, GetWhereConditionInGrid());
            LoadScheduleEndDates(t);
            PhanTrang1.TotalRecord = t.GetTotalRecord<PermMasterNo>();
            rptSource.DataSource = t;
            rptSource.DataBind();
        }
        void ddl_Load()
        {
            this.FillDropdownList(ddlAUTHOR_ID, new FpAuthorDAL().GetAllObject(), "AUTHOR_NAME", "AUTHOR_CODE");
            this.FillDropdownList(ddlOPER_ID, new OperDAL().GetAllObject(), "OPER_NAME", "OPER_ICAO");
            this.FillDropdownList(mAUTHOR_ID, new FpAuthorDAL().GetAllObject(), "AUTHOR_NAME", "AUTHOR_CODE");
            this.FillDropdownList(mOPER_ID, new OperDAL().GetAllObject(), "OPER_NAME", "OPER_ICAO");
        }

        private string LoadDataGrid(string[] ThamSo)
        {
            List<PermMasterNo> t = new PermMasterNoDAL().GetPageObject(PhanTrang1.PageSize, PhanTrang1.PageIndex, GetWhereConditionInGrid());
            LoadScheduleEndDates(t);
            PhanTrang1.TotalRecord = t.GetTotalRecord<PermMasterNo>();
            rptSource.DataSource = t;
            rptSource.DataBind();
            StringBuilder sb = new StringBuilder();
            StringWriter tw = new StringWriter(sb);
            HtmlTextWriter hw = new HtmlTextWriter(tw);
            rptSource.RenderControl(hw);
            return sb.ToString();
        }
        private string btnUpdateOnclick(string ThamSo)
        {
            var dateTimeConverter = new IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            var obj = Newtonsoft.Json.JsonConvert.DeserializeObject<PermMasterNo>(ThamSo, dateTimeConverter);
            obj.LASTUSER = _user.UserID.ToString();
            bool kq = new PermMasterNoDAL().UpdateObject(obj);
            string ax = kq.ToString() == true.ToString() ? "Update sussess" : "Update error";
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[PermMasterNoDAL]", 0, $"[UpdateObject] [{ax}]", 0.0);
            if (!kq)
                return "Update error";
            return "Update sussess";
        }
        private string btnDeleteOnclick(string thamso)
        {
            bool kq = new PermMasterNoDAL().DeleteObject(thamso);
            string ax = kq.ToString() == true.ToString() ? "Delete sussess" : "Delete error";
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[PermMasterNoDAL]", 0, $"[DeleteObject] [{ax}]", 0.0);
            if (!kq)
                return "Delete error";
            return "Delete sussess";

        }
        private string btnCreateOnclick(string ThamSo)
        {
            var dateTimeConverter = new IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            var obj = Newtonsoft.Json.JsonConvert.DeserializeObject<PermMasterNo>(ThamSo, dateTimeConverter);
            //obj.LASTUSER = _user.User_ID.ToString();
            //obj.USER_NAME = _user.User_ID.ToString();
            obj.ID = 0;
            bool kq = new PermMasterNoDAL().InsertObject(obj);
            string ax = kq.ToString() == true.ToString() ? "Insert sussess" : "Insert error";
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[PermMasterNoDAL]", 0, $"[InsertObject] [{ax}]", 0.0);
            if (!kq)
                return "Insert error";
            return "Insert sussess";
        }
        private string GetOneFlight(string ThamSo)
        {
            PermMasterNo obj = new PermMasterNoDAL().GetOneObject(ThamSo);
            var ser = new JavaScriptSerializer();
            ser.RegisterConverters(new JavaScriptConverter[] { new DateTimeConverter() });
            return ser.Serialize(obj);
        }
        private void PutclsSearchDetail()
        {
            //List<clsSearchDetail> lisSearch = new List<clsSearchDetail>();
            //lisSearch.Add(new clsSearchDetail("PERMNBR_ID", "txtSeachPERMNBR", txtSeachPERMNBR.Text.Trim()));
            //Session.SetValueSearch(_AliasSession, lisSearch);
        }
        private string mbtnAddNewFlightDetailOnclick(string thamso) 
        {
            var dateTimeConverter = new IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            var obj = Newtonsoft.Json.JsonConvert.DeserializeObject<PermMasterNo>(thamso, dateTimeConverter);
            obj.LASTUSER = _user.UserID.ToString();
            obj.ID = 0;            
            string id = new PermMasterNoDAL().InsertReturnId(obj);
            string ax = id == "-1".ToString() ? "Insert sussess" : "Insert error";
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[PermMasterNoDAL]", 0, $"[InsertReturnId] [{ax}]", 0.0);
            return id;
        }
        private string mShowDetail(string thamso)
        {
            return GetOneFlight(thamso);
        }
        private string mDeleteRowOnclick(string thamso)
        {
            bool kq = new PermMasterNoDAL().DeleteObject(thamso);
            string ax = kq.ToString() == true.ToString() ? "Delete sussess" : "Delete error";
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[PermMasterNoDAL]", 0, $"[DeleteObject] [{ax}]", 0.0);
            return kq.ToString();
        }
        private string mbtnUpdateFlightDetailOnclick(string thamso)
        {
            var dateTimeConverter = new IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            var obj = Newtonsoft.Json.JsonConvert.DeserializeObject<PermMasterNo>(thamso, dateTimeConverter);
            obj.LASTUSER = _user.UserID.ToString();
            bool kq = new PermMasterNoDAL().UpdateObject(obj);
            string ax = kq.ToString() == true.ToString() ? "Update sussess" : "Update error";
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[PermMasterNoDAL]", 0, $"[UpdateObject] [{ax}]", 0.0);
            return kq.ToString().ToLower();
        }
        private string RestoreHistory(string[] thamso)
        {
            bool kq = new PermMasterNoDAL().RestoreRecode(thamso[0], thamso[1], thamso[2]);
            string ax = kq.ToString() == true.ToString() ? "Restore sussess" : "Restore error";
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[PermMasterNoDAL]", 0, $"[RestoreRecode] [{ax}]", 0.0);
            return kq? "OK" : "NOK";
        }

        private string LoadPermDetailNoActionHistory(string permIdValue)
        {
            long permId;
            if (!long.TryParse(permIdValue, out permId) || permId <= 0)
            {
                return "<tr><td colspan='8' class='history-empty'>PERM_ID không hợp lệ.</td></tr>";
            }

            try
            {
                DataTable history = new PermDetailNoDAL().GetActionHistoryByPermId(permId);
                if (history == null || history.Rows.Count == 0)
                {
                    return "<tr><td colspan='8' class='history-empty'>Chưa có lịch sử thay đổi cho phép bay này.</td></tr>";
                }

                StringBuilder html = new StringBuilder();
                int index = 0;
                foreach (DataRow row in history.Rows)
                {
                    index++;
                    string actionType = Convert.ToString(row["ACTION_TYPE"]).ToUpperInvariant();
                    string actionName;
                    switch (actionType)
                    {
                        case "INSERT":
                            actionName = "Thêm mới";
                            break;
                        case "DELETE":
                            actionName = "Xóa";
                            break;
                        default:
                            actionName = "Cập nhật";
                            break;
                    }

                    string changeDetail = HttpUtility.HtmlEncode(
                        Convert.ToString(row["CHANGE_DETAIL"])
                    )
                    .Replace("\r\n", "<br />")
                    .Replace("\n", "<br />");

                    html.Append("<tr>");
                    html.AppendFormat("<td class='history-center'>{0}</td>", index);
                    html.AppendFormat(
                        "<td class='history-center history-action-{0}'>{1}</td>",
                        HttpUtility.HtmlAttributeEncode(actionType.ToLowerInvariant()),
                        HttpUtility.HtmlEncode(actionName)
                    );
                    html.AppendFormat(
                        "<td class='history-center'>{0}</td>",
                        HttpUtility.HtmlEncode(Convert.ToString(row["PERM_DETAIL_ID"]))
                    );
                    html.AppendFormat(
                        "<td class='history-center'>{0}</td>",
                        HttpUtility.HtmlEncode(Convert.ToString(row["FLIGHT_PK"]))
                    );
                    html.AppendFormat(
                        "<td>{0}</td>",
                        HttpUtility.HtmlEncode(Convert.ToString(row["FLIGHTNBR"]))
                    );
                    html.AppendFormat(
                        "<td>{0}</td>",
                        HttpUtility.HtmlEncode(Convert.ToString(row["ACTION_USER"]))
                    );
                    html.AppendFormat(
                        "<td class='history-center history-date'>{0}</td>",
                        HttpUtility.HtmlEncode(Convert.ToString(row["ACTION_DATE"]))
                    );
                    html.AppendFormat("<td class='history-change-detail'>{0}</td>", changeDetail);
                    html.Append("</tr>");
                }

                return html.ToString();
            }
            catch (Exception)
            {
                return "<tr><td colspan='8' class='history-error'>Không thể tải lịch sử thay đổi.</td></tr>";
            }
        }

        #endregion

        #region control event


        protected void btnAddCountry_Click(object sender, EventArgs e)
        {

        }
        #endregion

        #region grd event     
        protected void grdSource_RowCommand(object sender, GridViewCommandEventArgs e)
        {
            switch (e.CommandName)
            {
                case "Edit":
                    Response.Redirect("~/Permission/Edit_PermNo.aspx?Menu_ID=" + Page.Request["Menu_ID"].ToString() + "&ID=" + e.CommandArgument.ToString());
                    break;
            }
        }
        protected void grdSource_RowDataBound(object sender, GridViewRowEventArgs e)
        {
            
            if (e.Row.RowIndex != -1 && e.Row.RowType != DataControlRowType.Header)
            {
                GridViewRow gvRow = new GridViewRow(0, 0, DataControlRowType.DataRow, DataControlRowState.Insert);
                GridView grd = ((GridView)sender);
                gvRow.CssClass = "detail-row";
                TableCell tCell = new TableCell();
                tCell.CssClass = "text-left";
                tCell.ColumnSpan = ((GridView)sender).Columns.Count;
                string id = grd.DataKeys[e.Row.RowIndex].Value.ToString();

                if (id != "0")
                {
                    tCell.Text = rListHistoryFlightDetails(new PermMasterNoDAL().GetHistoryById(id), id);
                    if (tCell.Text == "")
                        return;
                    gvRow.Cells.Add(tCell);
                    Table tbl = e.Row.Parent as Table;
                    tbl.Rows.Add(gvRow);
                }
                e.Row.Attributes.Add("onmouseover", "this.style.backgroundColor='#FFFFFF'");
                e.Row.Attributes.Add("onmouseout", "this.style.backgroundColor='#FFFFFF'");
            }
            if (e.Row.RowIndex == 0 && e.Row.RowType != DataControlRowType.Header)
            {
                TextBox txtColum01 = (TextBox)e.Row.FindControl("txtColum01");
                txtColum01.Visible = true;
                TextBox txtColum02 = (TextBox)e.Row.FindControl("txtColum02");
                txtColum02.Visible = true;
                TextBox txtColum03 = (TextBox)e.Row.FindControl("txtColum03");
                txtColum03.Visible = true;
                TextBox txtColum04 = (TextBox)e.Row.FindControl("txtColum04");
                txtColum04.Visible = true;
                TextBox txtColum05 = (TextBox)e.Row.FindControl("txtColum05");
                txtColum05.Visible = true;
                TextBox txtColum06 = (TextBox)e.Row.FindControl("txtColum06");
                txtColum06.Visible = true;
                TextBox txtColum07 = (TextBox)e.Row.FindControl("txtColum07");
                txtColum07.Visible = true;

                TextBox txtColum08 = (TextBox)e.Row.FindControl("txtColum08");
                txtColum08.Visible = true;
                TextBox txtColum09 = (TextBox)e.Row.FindControl("txtColum09");
                txtColum09.Visible = true;
                TextBox txtColum10 = (TextBox)e.Row.FindControl("txtColum10");
                txtColum10.Visible = true;
                TextBox txtColum11 = (TextBox)e.Row.FindControl("txtColum11");
                txtColum11.Visible = true;

                Button btnSearch = (Button)e.Row.FindControl("linkSearch");
                btnSearch.Visible = true;

                HtmlControl htmlDivControl = (HtmlControl)e.Row.FindControl("divattribute");
                htmlDivControl.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol01 = (HtmlControl)e.Row.FindControl("col01");
                htmlcol01.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol02 = (HtmlControl)e.Row.FindControl("col02");
                htmlcol02.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol03 = (HtmlControl)e.Row.FindControl("col03");
                htmlcol03.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol04 = (HtmlControl)e.Row.FindControl("col04");
                htmlcol04.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol05 = (HtmlControl)e.Row.FindControl("col05");
                htmlcol05.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol06 = (HtmlControl)e.Row.FindControl("col06");
                htmlcol06.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol07 = (HtmlControl)e.Row.FindControl("col07");
                htmlcol07.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol08 = (HtmlControl)e.Row.FindControl("col08");
                htmlcol08.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol09 = (HtmlControl)e.Row.FindControl("col09");
                htmlcol09.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol10 = (HtmlControl)e.Row.FindControl("col10");
                htmlcol10.Attributes.Add("style", "display:none;");

                HtmlControl htmlcol11 = (HtmlControl)e.Row.FindControl("col11");
                htmlcol11.Attributes.Add("style", "display:none;");

                e.Row.Attributes.Add("onmouseover", "this.style.backgroundColor='#F1F5FA'");
                e.Row.Attributes.Add("onmouseout", "this.style.backgroundColor='#D6E1EA'");

            }

        }

        #endregion

        #region pdf excel 

        protected void btnPDF_Click(object sender, EventArgs e)
        {
            StringWriter sw = new StringWriter();
            HtmlTextWriter htw = new HtmlTextWriter(sw);

            GridView ax = new GridView();
            ax.ID = "grdPDF";
            ax.PreRender += GridView_PreRender;
            ax.Columns[0].Visible = false;
            ax.Columns[ax.Columns.Count - 1].Visible = false;
            ax.DataSource = new PermMasterNoDAL().GetPagePermMasterNoExport(GetWhereConditionInGrid());
            ax.DataBind();

            ax.RenderControl(htw);
            string html = sw.ToString();
            //divContent.InnerHtml += html;
            html = html.Insert(0, "<style>thead {display: table-header-group;}tfoot {display: table-row-group;}tr {page-break-inside: avoid;}</style> ");
            this.CreatePDF(html, DateTime.Now.ToFileTime() + ".pdf", Server.MapPath("~/Style/assets/css/bootstrap1.min.css"), System.Drawing.Printing.PaperKind.A4Extra);

        }

        protected void btnExcel_Click(object sender, EventArgs e)
        {
            StringWriter sw = new StringWriter();
            HtmlTextWriter htw = new HtmlTextWriter(sw);
            GridView ax = new GridView();
            ax.DataSource = new PermMasterNoDAL().GetPagePermMasterNoExport(GetWhereConditionInGrid());
            ax.DataBind();
            ax.RenderControl(htw);
            string html = sw.ToString();
            this.CreateExcel(html, DateTime.Now.ToFileTime() + ".xls");

        }

        protected void GridView_PreRender(object sender, EventArgs e)
        {
            GridView gv = (GridView)sender;

            if ((gv.ShowHeader == true && gv.Rows.Count > 0)
                || (gv.ShowHeaderWhenEmpty == true))
            {
                //Force GridView to use <thead> instead of <tbody> - 11/03/2013 - MCR.
                gv.HeaderRow.TableSection = TableRowSection.TableHeader;

            }
            if (gv.ShowFooter == true && gv.Rows.Count > 0)
            {
                //Force GridView to use <tfoot> instead of <tbody> - 11/03/2013 - MCR.
                gv.FooterRow.TableSection = TableRowSection.TableFooter;
            }

        }

        public override void VerifyRenderingInServerForm(Control control)
        {
            /* Confirms that an HtmlForm control is rendered for the specified ASP.NET
               server control at run time. */
        }
        #endregion

        protected void lnkDelete_Click(object sender, EventArgs e)
        {
            if (!IsAdminUser || !_Role.R_Del)
            {
                this.AlertMessage("Only admin can delete permission!");
                return;
            }

            var ax = new PermMasterNoDAL().DeleteObject(((LinkButton)sender).Attributes["data-id"].ToString());
            if (ax)
            {
                this.AlertMessage("Delete sussess!");
                LoadData();
            }
            else this.AlertMessage("Delete error!");
        }

        protected void PhanTrang1_Paging_IndexChange(object sender, EventArgs e)
        {
            LoadData();
        }

        protected void btnSearch_Click(object sender, EventArgs e)
        {
            linkSearch_Click(sender, e);
        }
    }
}
