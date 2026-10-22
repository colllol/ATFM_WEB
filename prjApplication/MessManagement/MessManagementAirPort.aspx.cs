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
    public partial class MessManagementAirPort : PageBaseCallBack
    {
        protected string _phanCach = "::::";
        protected string _phanCachArg = "_____";
        public string _IdSelect = "0";
        private string _AliasSession = "CreateMess";
        private bool IsSearch = false;
        //public string _ObjSearch
        //{
        //    get
        //    {
        //        QlbInBox obj = new QlbInBox();

        //        var ser = new JavaScriptSerializer();
        //        ser.RegisterConverters(new JavaScriptConverter[] { new DateTimeConverter() });
        //        return ser.Serialize(obj);
        //    }
        //}
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
            {
                txtBEGINDATE.Value = DateTime.Now.AddDays(1).ToString("dd/MM/yyyy");
                LoadData(txtBEGINDATE.Value);


            }
        }
        protected void btnSelect_Click(object sender, EventArgs e)
        {
            LoadData(txtBEGINDATE.Value);
        }
        void LoadData(string _date)
        {            
            DataTable dt = new DayFlightsDAL().GetTableWithPartNoAirPort(_date);
            
            if (dt.Rows.Count > 0)
            {

                grdListPartMessage.DataSource = dt;
                grdListPartMessage.DataBind();
            }
            else
            {
                grdListPartMessage.DataSource = null;
                grdListPartMessage.DataBind();
            }
        }
        protected string LoadDataDetail(string _partNo,string messType)
        {
            DataTable dt = new DayFlightsDAL().GetTableWithPartNoIDAirPort(txtBEGINDATE.Value, _partNo, messType);
            string kq="";
            if (dt.Rows.Count > 0)
            {
                kq = dt.Rows[0]["CONTENT"].ToString()+ "::" + dt.Rows[0]["ADDRESS"].ToString();
            }
            return kq;
        }
        protected string LoadAddreeeDetail(string _No)
        {
            DataTable dt = new DayFlightsDAL().GetTableGroupAddressWithPartNoID(_No);
            string kq = "";
            if (dt.Rows.Count > 0)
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
                case "btnGetAddredd":
                    kq = LoadAddreeeDetail(ThamSo[0]);
                    break;
                case "btnSend_Onclick":
                    // kq = btnSend_Onclick(ThamSo[0], ThamSo[1], ThamSo[2]);
                    // break;
                    kq = btnSend_Onclick(ThamSo[4], ThamSo[0], ThamSo[1], ThamSo[2], ThamSo[3]);
                    break;
                case "btnSendAMHS_Onclick":
                    if (ThamSo.Length < 5)
                        return "Gửi AMHS không thành công: thiếu thông tin điện văn.";
                    kq = btnSendAMHS_Onclick(ThamSo[4], ThamSo[0], ThamSo[1], ThamSo[2], ThamSo[3]);
                    break;
            }
            return kq;
        }
        private string btnSend_Onclick(string toOrigin, string partNo, string messType, string toAdd, string content)
        {
            if (partNo == " ")
            {
                return "Not Content!";
            }
            else
            {
                bool a1x = new QlbOutBoxDAL().UpdateStatusNew(txtBEGINDATE.Value, partNo, messType);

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
            if (string.IsNullOrWhiteSpace(partNo) || partNo == " ")
                return "Vui lòng chọn điện văn cần gửi AMHS.";
            if (string.IsNullOrWhiteSpace(messType) || string.IsNullOrWhiteSpace(toAdd) || string.IsNullOrWhiteSpace(content))
                return "Gửi AMHS không thành công: thiếu loại điện văn, địa chỉ nhận hoặc nội dung.";

            try
            {
                object apiResult = new clsResuftAPI().GetValueApiExtension(
                    "MESSAGE_PKG",
                    "message_send_one_amhs",
                    new
                    {
                        P_ORIGIN = toOrigin,
                        P_HEADER = messType.Trim(),
                        P_TOADD = toAdd,
                        P_CONTENT = content
                    });

                string resultCode = Convert.ToString(apiResult);
                if (!string.Equals(resultCode, "1", StringComparison.Ordinal))
                {
                    WriteLogHistory2Database.WriteHistory2Database(
                        _user.UserID, _user.UserFullName,
                        "[MESSAGE_PKG.message_send_one_amhs]", 0,
                        "[SendAMHS][Result=" + (string.IsNullOrEmpty(resultCode) ? "NULL" : resultCode) + "]", 0);
                    return string.IsNullOrEmpty(resultCode)
                        ? "Gửi AMHS không thành công: API không trả về kết quả."
                        : "Gửi AMHS không thành công. Mã kết quả: " + resultCode + ".";
                }

                bool statusUpdated = new QlbOutBoxDAL().UpdateStatusNew(txtBEGINDATE.Value, partNo, messType);
                WriteLogHistory2Database.WriteHistory2Database(
                    _user.UserID, _user.UserFullName,
                    "[MESSAGE_PKG.message_send_one_amhs]", 0,
                    "[SendAMHS][Result=1][StatusUpdated=" + statusUpdated + "]", 0);

                return statusUpdated
                    ? "Gửi AMHS thành công."
                    : "Gửi AMHS thành công nhưng không cập nhật được trạng thái điện văn nguồn.";
            }
            catch (Exception ex)
            {
                return "Gửi AMHS không thành công: " + ex.Message;
            }
        }
        private string btnSend_Onclick(string partNo, string messType, string thamso)
        {
            if (partNo == " ")
            {
                return "Not Content!";
            }
            else
            {
                bool a1x = new QlbOutBoxDAL().UpdateStatusNew(txtBEGINDATE.Value, partNo, messType);

                var dateTimeConverter = new Newtonsoft.Json.Converters.IsoDateTimeConverter { DateTimeFormat = "dd/MM/yyyy" };
                dynamic obj = Newtonsoft.Json.JsonConvert.DeserializeObject(thamso);
                bool ax = new QlbOutBoxDAL().Insert((object)obj);
                WriteLogHistory2Database.WriteHistory2Database(_user.UserID, _user.UserFullName, "[QlbInBoxDAL]", 0, $"[Insert][{ax.ToString()}]", 0);
                return ax ? "Sussess!" : "Error!";
            }
        }
    }
}
