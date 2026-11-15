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
                case "btnSendAll_Onclick":
                    if (ThamSo.Length < 3)
                        return "Gửi tất cả không thành công: thiếu sân bay, địa chỉ nhận hoặc origin.";
                    kq = SendAllAirportMessages(ThamSo[0], ThamSo[1], ThamSo[2], false);
                    break;
                case "btnSendAllAMHS_Onclick":
                    if (ThamSo.Length < 3)
                        return "Gửi tất cả AMHS không thành công: thiếu sân bay, địa chỉ nhận hoặc origin.";
                    kq = SendAllAirportMessages(ThamSo[0], ThamSo[1], ThamSo[2], true);
                    break;
            }
            return kq;
        }

        private string SendAllAirportMessages(string messType, string toAdd, string toOrigin, bool sendAmhs)
        {
            string sendName = sendAmhs ? "AMHS" : "AFTN";
            if (string.IsNullOrWhiteSpace(messType))
                return "Gửi tất cả " + sendName + " không thành công: chưa chọn sân bay.";
            if (string.IsNullOrWhiteSpace(toAdd))
                return "Gửi tất cả " + sendName + " không thành công: chưa nhập địa chỉ nhận.";

            int sentCount = 0;
            int statusErrorCount = 0;
            try
            {
                DayFlightsDAL dayFlightsDal = new DayFlightsDAL();
                DataTable messages = dayFlightsDal.GetTableWithPartNoAirPort(txtBEGINDATE.Value);
                DataRow[] airportMessages = messages.Select(
                    "MESS_TYPE = '" + messType.Trim().Replace("'", "''") + "'",
                    "PART_NO ASC");

                if (airportMessages.Length == 0)
                    return "Không có điện văn của sân bay " + messType.Trim() + " trong ngày " + txtBEGINDATE.Value + ".";

                foreach (DataRow row in airportMessages)
                {
                    string messageId = Convert.ToString(row["ID"]);
                    string partNo = Convert.ToString(row["PART_NO"]);
                    DataTable detail = dayFlightsDal.GetTableWithPartNoIDAirPort(
                        txtBEGINDATE.Value, messageId, messType.Trim());

                    if (detail == null || detail.Rows.Count == 0)
                        return BuildSendAllError(sendName, messType, partNo, sentCount, "không đọc được nội dung điện văn");

                    string content = Convert.ToString(detail.Rows[0]["CONTENT"]);
                    if (string.IsNullOrWhiteSpace(content))
                        return BuildSendAllError(sendName, messType, partNo, sentCount, "nội dung điện văn rỗng");

                    object apiResult;
                    if (sendAmhs)
                    {
                        apiResult = new clsResuftAPI().GetValueApiExtension(
                            "MESSAGE_PKG",
                            "message_send_one_amhs",
                            new
                            {
                                P_ORIGIN = toOrigin,
                                P_HEADER = messType.Trim(),
                                P_TOADD = toAdd,
                                P_CONTENT = content
                            });
                    }
                    else
                    {
                        apiResult = new clsResuftAPI().GetValueApiExtension(
                            "MESSAGE_PKG",
                            "message_send_one_origin",
                            new
                            {
                                P_ORIGIN = toOrigin,
                                P_TOADD = toAdd,
                                P_CONTENT = content
                            });
                    }

                    string resultCode = Convert.ToString(apiResult);
                    if (!string.Equals(resultCode, "1", StringComparison.Ordinal))
                    {
                        return BuildSendAllError(
                            sendName, messType, partNo, sentCount,
                            "MESSAGE_PKG trả về " + (string.IsNullOrEmpty(resultCode) ? "NULL" : resultCode));
                    }

                    sentCount++;
                    if (!new QlbOutBoxDAL().UpdateStatusNew(txtBEGINDATE.Value, messageId, messType.Trim()))
                        statusErrorCount++;
                }

                WriteLogHistory2Database.WriteHistory2Database(
                    _user.UserID,
                    _user.UserFullName,
                    sendAmhs ? "[MESSAGE_PKG.message_send_one_amhs]" : "[MESSAGE_PKG.message_send_one_origin]",
                    0,
                    "[SendAllAirport][Type=" + messType.Trim() + "][Sent=" + sentCount + "]" +
                    "[StatusErrors=" + statusErrorCount + "]",
                    0);

                return statusErrorCount == 0
                    ? "Đã gửi " + sentCount + " điện văn " + sendName + " của sân bay " + messType.Trim() + " thành công."
                    : "Đã gửi " + sentCount + " điện văn " + sendName + ", nhưng có " + statusErrorCount +
                      " điện văn chưa cập nhật được trạng thái nguồn.";
            }
            catch (Exception ex)
            {
                WriteLogHistory2Database.WriteHistory2Database(
                    _user.UserID,
                    _user.UserFullName,
                    sendAmhs ? "[MESSAGE_PKG.message_send_one_amhs]" : "[MESSAGE_PKG.message_send_one_origin]",
                    0,
                    "[SendAllAirport][Type=" + messType.Trim() + "][Sent=" + sentCount + "][Exception=" + ex.Message + "]",
                    0);
                return "Gửi tất cả " + sendName + " không thành công sau " + sentCount +
                       " điện văn: " + ex.Message;
            }
        }

        private static string BuildSendAllError(
            string sendName, string messType, string partNo, int sentCount, string detail)
        {
            return "Gửi tất cả " + sendName + " dừng tại sân bay " + messType.Trim() +
                   ", PART " + partNo + " sau " + sentCount + " điện văn: " + detail + ".";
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
