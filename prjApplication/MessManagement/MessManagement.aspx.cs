using prjInfo;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;
using prjBusinessLogic;
using System.Data;
using System.IO;
namespace prjApplication.MessManagement
{
    public partial class MessManagement : PageBaseCallBack
    {
        protected string _phanCach = "::::";
        protected string _phanCachArg = "_____";
        public string _IdSelect = "0";
        private string _AliasSession = "CreateMess";
        private bool IsSearch = false;
        private string FixedMessageTypePage
        {
            get
            {
                string path = Request.Url.AbsolutePath;
                if (path.EndsWith("/MessManagementQS.aspx", StringComparison.OrdinalIgnoreCase))
                {
                    return "QS MESSAGE";
                }
                if (path.EndsWith("/MessManagementFire.aspx", StringComparison.OrdinalIgnoreCase))
                {
                    return "LIVE FIRE MESSAGE";
                }
                return null;
            }
        }
        private bool IsFixedMessageTypePage
        {
            get { return FixedMessageTypePage != null; }
        }

        protected void Page_Load(object sender, EventArgs e)
        {
            if (IsFixedMessageTypePage)
            {
                ddlType.Visible = false;
            }

            if (!IsPostBack)
            {
                txtBEGINDATE.Value = DateTime.Now.AddDays(1).ToString("dd/MM/yyyy");
                LoadData(txtBEGINDATE.Value);
            }
        }
        protected void btnSelect_Click(object sender, EventArgs e)
        {
            if (IsFixedMessageTypePage || ddlType.Value == "0")
            {
                LoadData(txtBEGINDATE.Value);
            }
            else
            {
                LoadData_Cancel(txtBEGINDATE.Value);
            }
            
        }
        void LoadData(string _date)
        {
            DayFlightsDAL dayFlightsDal = new DayFlightsDAL();
            DataTable dt = string.Equals(FixedMessageTypePage, "QS MESSAGE", StringComparison.OrdinalIgnoreCase)
                ? dayFlightsDal.GetQsTableWithPartNo(_date)
                : dayFlightsDal.GetTableWithPartNo(_date);
            dt = FilterFixedMessageType(dt);
            dt = FilterMainMessageTypes(dt);

            if (dt.Rows.Count > 0)
            {
                grdListPartMessage.DataSource = dt;
                grdListPartMessage.DataBind();
                rptCacels.DataSource = null;
                rptCacels.DataBind();
            }
            else
            {
                grdListPartMessage.DataSource = null;
                grdListPartMessage.DataBind();
                rptCacels.DataSource = null;
                rptCacels.DataBind();
            }
        }
        void LoadData_Cancel(string _date)
        {
            DataTable dt = new DayFlightsDAL().GetTableWithPartNo_Cancel(_date);
            dt = FilterFixedMessageType(dt);

            if (dt.Rows.Count > 0)
            {
                grdListPartMessage.DataSource = null;
                grdListPartMessage.DataBind();
                rptCacels.DataSource = dt;
                rptCacels.DataBind();
            }
            else
            {
                grdListPartMessage.DataSource = null;
                grdListPartMessage.DataBind();
                rptCacels.DataSource = null;
                rptCacels.DataBind();
            }
        }

        private DataTable FilterFixedMessageType(DataTable source)
        {
            string requiredMessageType = FixedMessageTypePage;
            // The API helper returns null when the remote API reports a non-00
            // result or cannot return a table.  A message page must show an
            // empty list in that case instead of throwing at dt.Rows.Count.
            if (source == null)
            {
                return new DataTable();
            }

            if (requiredMessageType == null)
            {
                return source;
            }

            DataTable filtered = source.Clone();
            if (!source.Columns.Contains("MESS_TYPE"))
            {
                return filtered;
            }

            foreach (DataRow row in source.Rows)
            {
                if (string.Equals(
                    Convert.ToString(row["MESS_TYPE"]).Trim(),
                    requiredMessageType,
                    StringComparison.OrdinalIgnoreCase))
                {
                    filtered.ImportRow(row);
                }
            }

            return filtered;
        }

        /// <summary>
        /// The shared FLIGHT_DAYFLIGHT.View_Message procedure returns every
        /// T_PLAN_MESSAGE type for a day.  This standard page owns only the
        /// three operational groups below; QS and Live Fire retain their
        /// page-specific result sets.
        /// </summary>
        private DataTable FilterMainMessageTypes(DataTable source)
        {
            if (source == null)
            {
                return new DataTable();
            }

            if (IsFixedMessageTypePage)
            {
                return source;
            }

            DataTable filtered = source.Clone();
            if (!source.Columns.Contains("MESS_TYPE"))
            {
                return filtered;
            }

            foreach (DataRow row in source.Rows)
            {
                string messageType = Convert.ToString(row["MESS_TYPE"]).Trim();
                if (string.Equals(messageType, "LANDING FLIGHTS", StringComparison.OrdinalIgnoreCase)
                    || string.Equals(messageType, "OVER FLIGHTS", StringComparison.OrdinalIgnoreCase)
                    || string.Equals(messageType, "HVN MESSAGE", StringComparison.OrdinalIgnoreCase))
                {
                    filtered.ImportRow(row);
                }
            }

            return filtered;
        }

        protected string LoadDataDetail(string _partNo, string messType)
        {
            DayFlightsDAL dayFlightsDal = new DayFlightsDAL();
            DataTable dt = string.Equals(FixedMessageTypePage, "QS MESSAGE", StringComparison.OrdinalIgnoreCase)
                ? dayFlightsDal.GetQsTableWithPartNoID(txtBEGINDATE.Value, _partNo)
                : dayFlightsDal.GetTableWithPartNoID(txtBEGINDATE.Value, _partNo, messType);
            string kq = "";
            if (dt != null && dt.Rows.Count > 0)
            {
                kq = dt.Rows[0]["CONTENT"].ToString();
            }
            return kq;
        }

        protected string LoadDataDetail_Cancel(string _partNo, string messType)
        {
            DataTable dt = new DayFlightsDAL().GetTableWithPartNoID_Cancel(txtBEGINDATE.Value, _partNo, messType);
            string kq = "";
            if (dt != null && dt.Rows.Count > 0)
            {
                kq = dt.Rows[0]["CONTENT"].ToString();
            }
            return kq;
        }
        protected string LoadAddreeeDetail(string _No)
        {
            DataTable dt = new DayFlightsDAL().GetTableGroupAddressWithPartNoID(_No);
            string kq = "";
            if (dt != null && dt.Rows.Count > 0)
            {
                foreach (DataRow row in dt.Rows)
                {
                    if (kq == "")
                    {
                        kq = row["Address"].ToString();
                    }
                    else
                    {
                        kq += "," + row["Address"].ToString();
                    }
                }

            }
            return kq;
        }
        public override string GetCallbackResult()
        {
            if (_EventArgument == "") return "";
            string kq = "";
            string[] _arg = _EventArgument.Split(new string[] { _phanCachArg }, StringSplitOptions.RemoveEmptyEntries);
            string[] ThamSo = _arg[0].Split(new string[] { _phanCach }, StringSplitOptions.RemoveEmptyEntries);
            switch (_arg[1])
            {
                case "ViewContent":
                    kq = LoadDataDetail(ThamSo[0], ThamSo[1]);
                    break;
                case "ViewContentCL":
                    kq = LoadDataDetail_Cancel(ThamSo[0], ThamSo[1]);
                    break;
                case "btnGetAddredd":
                    kq = LoadAddreeeDetail(ThamSo[0]);
                    break;
                case "btnSend_Onclick":
                    kq = btnSend_Onclick(ThamSo[4],ThamSo[0], ThamSo[1], ThamSo[2], ThamSo[3]);
                    break;
                case "btnSendAMHS_Onclick":
                    kq = btnSendAMHS_Onclick(ThamSo[4], ThamSo[0], ThamSo[1], ThamSo[2], ThamSo[3]);
                    break;
                case "btnOnclickAll":
                    kq = btnSendOnclickAll(ThamSo[0], ThamSo[1], ThamSo[2],ThamSo[4], ThamSo[3], ThamSo[5]);
                    break;
                case "btnOnAMHSclickAll":
                    kq = btnSendAMHSOnclickAll(
                        ThamSo[0],
                        ThamSo[1],
                        ThamSo[2],
                        ThamSo[4],
                        ThamSo[3],
                        ThamSo[5],
                        ThamSo.Length > 6 ? ThamSo[6] : string.Empty
                    );
                    break;
                    
            }
            return kq;
        }

        private string btnSendOnclickAll(string vn, string ld, string of,string toOrigin, string toAdd, string _date)
        {
            bool ax = Convert.ToBoolean(new clsResuftAPI().GetValueApiExtension("MESSAGE_PKG", "Khb_SendAll_MessageAll", new { P_VN=vn, P_LD=ld, P_OF=of, P_ORIGIN = toOrigin, P_TOADD = toAdd, P_DATE = DateTime.Parse(_date) }).ToString() == "1" ? true : false);
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbInBoxDAL]", 0, $"[Insert][{ax.ToString()}]", 0);
             return ax ? "Sussess!" : "Error!";
           
        }
        private string btnSendAMHSOnclickAll(
            string vn,
            string ld,
            string of,
            string toOrigin,
            string toAdd,
            string _date,
            string messType)
        {
            if (string.IsNullOrWhiteSpace(messType))
            {
                return "Chưa xác định loại điện văn để tạo Subject AMHS.";
            }

            try
            {
                object apiResult = new clsResuftAPI().GetValueApiExtension(
                    "MESSAGE_AMHS_PKG",
                    "SEND_ALL_AMHS",
                    new
                    {
                        P_VN = vn,
                        P_LD = ld,
                        P_OF = of,
                        P_ORIGIN = toOrigin,
                        P_HEADER = messType.Trim(),
                        P_TOADD = toAdd,
                        P_DATE = DateTime.Parse(_date)
                    });

                string resultCode = Convert.ToString(apiResult);
                bool isSuccess = string.Equals(resultCode, "1", StringComparison.Ordinal);

                WriteLogHistory2Database.WriteHistory2Database(
                    _user.UserID,
                    _user.UserFullName,
                    "[MESSAGE_AMHS_PKG-SEND_ALL_AMHS]",
                    0,
                    string.Format(
                        "[Insert][Result={0}][Subject={1}]",
                        string.IsNullOrEmpty(resultCode) ? "NULL" : resultCode,
                        messType.Trim()),
                    0);

                return isSuccess
                    ? "Gửi tất cả AMHS thành công."
                    : "Gửi tất cả AMHS không thành công. Mã kết quả: " +
                      (string.IsNullOrEmpty(resultCode) ? "NULL" : resultCode) + ".";
            }
            catch (Exception ex)
            {
                WriteLogHistory2Database.WriteHistory2Database(
                    _user.UserID,
                    _user.UserFullName,
                    "[MESSAGE_AMHS_PKG-SEND_ALL_AMHS]",
                    0,
                    "[Insert][Exception] " + GetExceptionMessage(ex),
                    0);
                return "Gửi tất cả AMHS không thành công: " + GetExceptionMessage(ex);
            }

        }

        private static string GetExceptionMessage(Exception exception)
        {
            if (exception == null)
                return "Lỗi không xác định.";

            var messages = new List<string>();
            Exception current = exception;
            while (current != null)
            {
                if (!string.IsNullOrWhiteSpace(current.Message)
                    && !messages.Contains(current.Message))
                {
                    messages.Add(current.Message);
                }

                var aggregate = current as AggregateException;
                if (aggregate != null && aggregate.InnerExceptions.Count > 0)
                {
                    current = aggregate.InnerExceptions[0];
                }
                else
                {
                    current = current.InnerException;
                }
            }

            return messages.Count == 0
                ? "Lỗi không xác định."
                : string.Join(" | ", messages);
        }
        
        private string btnOnclickAll(string[] thamso)
        {
            bool ax = Convert.ToBoolean(new clsResuftAPI().GetValueApiExtension("MESSAGE_PKG", "Khb_SendAll_Message", new { P_HEADER= thamso[0], P_DATE= DateTime.Parse(thamso[1])}).ToString() == "1" ? true : false);
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbInBoxDAL]", 0, $"[Insert][{ax.ToString()}]", 0);
            return ax ? "Sussess!" : "Error!";
        }
        private string btnSend_Onclick(string partNo, string messType, string toAdd, string content)
        {
            if (partNo == " ")
            {
                return "Not Content!";
            }
            else
            {
                bool a1x = new QlbOutBoxDAL().UpdateStatus(txtBEGINDATE.Value, partNo, messType);

                var dateTimeConverter = new Newtonsoft.Json.Converters.IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
                //dynamic obj = Newtonsoft.Json.JsonConvert.DeserializeObject(thamso);
                //bool ax = new QlbOutBoxDAL().Insert((object)obj);
                bool ax = new clsResuftAPI().GetValueApiExtension("MESSAGE_PKG", "message_send_one", new { P_TOADD = toAdd, P_CONTENT = content }).ToString() == "1" ? true : false;
                WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbInBoxDAL]", 0, $"[Insert][{ax.ToString()}]", 0);
                return ax ? "Sussess!" : "Error!";
            }
        }



        private string btnSend_Onclick1(string toOrigin, string toAdd, string content)
        {
            //var dateTimeConverter = new IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            //dynamic obj = JsonConvert.DeserializeObject(thamso);
            //bool ax = new QlbOutBoxDAL().Insert((object)obj);
            //WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbOutBoxDAL]", 0, $"[Insert][{ax.ToString()}]", 0);
            //return ax?"Sussess!":"Error!";

            var dateTimeConverter = new Newtonsoft.Json.Converters.IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            //dynamic obj = Newtonsoft.Json.JsonConvert.DeserializeObject(thamso);
            //bool ax = new QlbOutBoxDAL().Insert((object)obj);
            bool ax = new clsResuftAPI().GetValueApiExtension("MESSAGE_PKG", "message_send_one_origin", new { P_ORIGIN = toOrigin, P_TOADD = toAdd, P_CONTENT = content }).ToString() == "1" ? true : false;
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbInBoxDAL]", 0, $"[InsertOrigin][{ax.ToString()}]", 0);
            return ax ? "Sussess!" : "Error!";

        }

        private string btnSend_Onclick(string toOrigin, string toAdd, string content)
        {
            //var dateTimeConverter = new IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            //dynamic obj = JsonConvert.DeserializeObject(thamso);
            //bool ax = new QlbOutBoxDAL().Insert((object)obj);
            //WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbOutBoxDAL]", 0, $"[Insert][{ax.ToString()}]", 0);
            //return ax?"Sussess!":"Error!";

            var dateTimeConverter = new Newtonsoft.Json.Converters.IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
            //dynamic obj = Newtonsoft.Json.JsonConvert.DeserializeObject(thamso);
            //bool ax = new QlbOutBoxDAL().Insert((object)obj);
            bool ax = new clsResuftAPI().GetValueApiExtension("MESSAGE_PKG", "message_send_one_origin", new { P_ORIGIN = toOrigin, P_TOADD = toAdd, P_CONTENT = content }).ToString() == "1" ? true : false;
            WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbInBoxDAL]", 0, $"[InsertOrigin][{ax.ToString()}]", 0);
            return ax ? "Sussess!" : "Error!";

        }
        private string btnSend_Onclick(string toOrigin, string partNo, string messType, string toAdd, string content)
        {
            if (partNo == " ")
            {
                return "Not Content!";
            }
            else
            {
                bool a1x = new QlbOutBoxDAL().UpdateStatus(txtBEGINDATE.Value, partNo, messType);

                var dateTimeConverter = new Newtonsoft.Json.Converters.IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
                //dynamic obj = Newtonsoft.Json.JsonConvert.DeserializeObject(thamso);
                //bool ax = new QlbOutBoxDAL().Insert((object)obj);
                //bool ax = new clsResuftAPI().GetValueApiExtension("MESSAGE_PKG", "message_send_one", new { P_TOADD = toAdd, P_CONTENT = content }).ToString() == "1" ? true : false;
                bool ax = new clsResuftAPI().GetValueApiExtension("MESSAGE_PKG", "message_send_one_origin", new { P_ORIGIN = toOrigin, P_TOADD = toAdd, P_CONTENT = content }).ToString() == "1" ? true : false;
                WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbInBoxDAL]", 0, $"[Insert][{ax.ToString()}]", 0);
                return ax ? "Sussess!" : "Error!";
            }
        }
        private string btnSendAMHS_Onclick(string toOrigin, string partNo, string messType, string toAdd, string content)
        {
            if (string.IsNullOrWhiteSpace(partNo) || string.IsNullOrWhiteSpace(content))
            {
                return "Không có nội dung điện văn để gửi AMHS.";
            }

            if (string.IsNullOrWhiteSpace(toAdd))
            {
                return "Chưa nhập địa chỉ nhận AMHS.";
            }

            if (string.IsNullOrWhiteSpace(messType))
            {
                return "Chưa xác định loại điện văn để tạo Subject AMHS.";
            }

            try
            {
                // Luồng AMHS phải gọi message_send_one_amhs. Store này ghi dữ liệu vào
                // OUTBOX_ORACLE và OUTBOX_ADDRESS_ORACLE trong cùng transaction.
                object apiResult = new clsResuftAPI().GetValueApiExtension(
                    "MESSAGE_PKG",
                    "message_send_one_amhs",
                    new
                    {
                        P_ORIGIN = toOrigin,
                        // MESSAGE_PKG dùng P_HEADER làm SUBJECT của OUTBOX_ORACLE.
                        P_HEADER = messType.Trim(),
                        P_TOADD = toAdd,
                        P_CONTENT = content
                    });

                string resultCode = Convert.ToString(apiResult);
                bool isSuccess = string.Equals(resultCode, "1", StringComparison.Ordinal);

                WriteLogHistory2Database.WriteHistory2Database(
                    _user.UserID,
                    _user.UserFullName,
                    "[MESSAGE_PKG.message_send_one_amhs]",
                    0,
                    string.Format("[SendAMHS][Result={0}]", string.IsNullOrEmpty(resultCode) ? "NULL" : resultCode),
                    0);

                if (!isSuccess)
                {
                    return string.IsNullOrEmpty(resultCode)
                        ? "Gửi AMHS không thành công: API không trả về kết quả. Kiểm tra kết nối API và log MESSAGE_PKG."
                        : "Gửi AMHS không thành công. Mã kết quả: " + resultCode + ".";
                }

                // QS uses T_PLAN_MESSAGE.ID in the UI, while the legacy
                // UpdateStatus method works with PART_NO.  Use the dedicated
                // package procedure so the correct QS record is marked sent.
                bool statusUpdated;
                if (string.Equals(FixedMessageTypePage, "QS MESSAGE", StringComparison.OrdinalIgnoreCase))
                {
                    object updateResult = new clsResuftAPI().GetValueApiExtension(
                        "QS_MESSAGE_PKG",
                        "MARK_QS_MESSAGE_SENT",
                        new { P_ID = partNo, P_DATE = txtBEGINDATE.Value });
                    long updatedId;
                    statusUpdated = Int64.TryParse(Convert.ToString(updateResult), out updatedId) && updatedId > 0;
                }
                else
                {
                    statusUpdated = new QlbOutBoxDAL().UpdateStatus(txtBEGINDATE.Value, partNo, messType);
                }
                if (!statusUpdated)
                {
                    return "Gửi AMHS thành công, nhưng chưa cập nhật được trạng thái điện văn nguồn.";
                }

                return "Gửi AMHS thành công.";
            }
            catch (Exception ex)
            {
                WriteLogHistory2Database.WriteHistory2Database(
                    _user.UserID,
                    _user.UserFullName,
                    "[MESSAGE_PKG.message_send_one_amhs]",
                    0,
                    "[SendAMHS][Exception] " + ex.Message,
                    0);

                return "Gửi AMHS không thành công: " + ex.Message;
            }
        }

    }
}
