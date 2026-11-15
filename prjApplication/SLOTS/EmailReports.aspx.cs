using System;
using System.Collections.Generic;
using System.Configuration;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Configuration;
using System.Net.Mail;
using System.Text;
using System.Web.Script.Serialization;
using System.Web.Script.Services;
using System.Web.Services;
using System.Web.UI;
using Oracle.ManagedDataAccess.Client;
using prjBusinessLogic;
using prjInfo;

namespace prjApplication.SLOTS
{
    public partial class EmailReports : Page
    {
        // string DefaultEndpoint = ConfigurationManager.AppSettings["APIEmail"];
        // string DefaultJobsEndpoint = ConfigurationManager.AppSettings["APIEmailJobs"];

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static string GetEmails(string query, string processingStatus, string fileType,
                                       string fromDate, string toDate, string snapshotId,
                                       int page, int size)
        {
            return GetReportData("APIEmail", "email", query, processingStatus, fileType,
                                 fromDate, toDate, snapshotId, page, size);
        }

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static string GetIncoming(string query, string processingStatus, string fileType,
                                         string fromDate, string toDate, string snapshotId,
                                         int page, int size)
        {
            return GetReportData("APIIncoming", "Incoming", query, processingStatus, fileType,
                                 fromDate, toDate, snapshotId, page, size);
        }

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static string GetEmailSummary(string query, string processingStatus, string fileType,
                                             string fromDate, string toDate)
        {
            return GetSummaryData("APIEmail", "email", query, processingStatus, fileType, fromDate, toDate);
        }

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static string GetIncomingSummary(string query, string processingStatus, string fileType,
                                                string fromDate, string toDate)
        {
            return GetSummaryData("APIIncoming", "Incoming", query, processingStatus, fileType, fromDate, toDate);
        }

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static string GetEmailDetail(long id)
        {
            return GetDetailData("APIEmail", "email", id);
        }

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static string GetIncomingDetail(long id)
        {
            return GetDetailData("APIIncoming", "Incoming", id);
        }

        private static string GetReportData(string settingKey, string sourceName, string query,
                                            string processingStatus, string fileType, string fromDate,
                                            string toDate, string snapshotId, int page, int size)
        {
            var parameters = BuildFilterParameters(query, processingStatus, fileType, fromDate, toDate);
            AddParameter(parameters, "snapshotId", snapshotId);
            parameters.Add("page=" + Math.Max(0, page));
            parameters.Add("size=" + Math.Max(1, Math.Min(size, 100)));
            return GetApiContent(BuildConfiguredUrl(settingKey, null, parameters), sourceName, 300000);
        }

        private static string GetSummaryData(string settingKey, string sourceName, string query,
                                             string processingStatus, string fileType,
                                             string fromDate, string toDate)
        {
            return GetApiContent(
                BuildConfiguredUrl(settingKey, "summary",
                    BuildFilterParameters(query, processingStatus, fileType, fromDate, toDate)),
                sourceName + " summary", 30000);
        }

        private static string GetDetailData(string settingKey, string sourceName, long id)
        {
            if (id <= 0)
                throw new ArgumentException("ID email khong hop le.");
            return GetApiContent(BuildConfiguredUrl(settingKey, id.ToString(), null), sourceName + " detail", 90000);
        }

        private static List<string> BuildFilterParameters(string query, string processingStatus,
                                                          string fileType, string fromDate, string toDate)
        {
            var parameters = new List<string>();
            AddParameter(parameters, "query", query);
            AddParameter(parameters, "processingStatus", processingStatus);
            AddParameter(parameters, "fileType", fileType);
            AddParameter(parameters, "from", fromDate);
            AddParameter(parameters, "to", toDate);
            return parameters;
        }

        private static string BuildConfiguredUrl(string settingKey, string childPath,
                                                 ICollection<string> parameters)
        {
            string endpoint = ConfigurationManager.AppSettings[settingKey];
            if (String.IsNullOrWhiteSpace(endpoint))
                throw new ConfigurationErrorsException("Chua cau hinh " + settingKey + " trong Web.config.");

            UriBuilder builder = new UriBuilder(endpoint.Trim());
            if (!String.IsNullOrWhiteSpace(childPath))
                builder.Path = builder.Path.TrimEnd('/') + "/" + Uri.EscapeDataString(childPath);

            var query = new List<string>();
            if (!String.IsNullOrWhiteSpace(builder.Query))
                query.Add(builder.Query.TrimStart('?'));
            if (parameters != null)
                query.AddRange(parameters);
            builder.Query = String.Join("&", query.Where(value => !String.IsNullOrWhiteSpace(value)));
            return builder.Uri.AbsoluteUri;
        }

        private static string GetApiContent(string requestUrl, string sourceName, int timeoutMilliseconds)
        {
            HttpWebRequest request = (HttpWebRequest)WebRequest.Create(requestUrl);
            request.Method = "GET";
            request.Accept = "application/json";
            // The new backend performs filtered counting and ATFM batch verification.
            // Allow the filtered count/ATFM verification to finish while the backend is being optimized.
            request.Timeout = timeoutMilliseconds;
            request.ReadWriteTimeout = timeoutMilliseconds;
            request.AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Deflate;
            if (System.Web.HttpContext.Current != null)
                System.Web.HttpContext.Current.Server.ScriptTimeout = Math.Max(60, timeoutMilliseconds / 1000 + 15);

            try
            {
                using (HttpWebResponse response = (HttpWebResponse)request.GetResponse())
                using (Stream stream = response.GetResponseStream())
                using (StreamReader reader = new StreamReader(stream, Encoding.UTF8, true))
                {
                    return reader.ReadToEnd();
                }
            }
            catch (WebException ex)
            {
                string detail = ReadErrorResponse(ex);
                string prefix = ex.Response == null
                    ? "Khong the ket noi API bao cao " + sourceName + " tu may chu ATFM."
                    : "API bao cao " + sourceName + " tra loi.";
                throw new InvalidOperationException(prefix +
                    (String.IsNullOrWhiteSpace(detail) ? String.Empty : " Chi tiet: " + detail), ex);
            }
        }

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static object GetTargetPermId(string syncJobId)
        {
            if (String.IsNullOrWhiteSpace(syncJobId))
                throw new ArgumentException("Email không có syncJobId.");

            syncJobId = syncJobId.Trim();
            if (syncJobId.Length > 200)
                throw new ArgumentException("syncJobId không hợp lệ.");

            string endpoint = ConfigurationManager.AppSettings["APIEmailJobs"];
            if (String.IsNullOrWhiteSpace(endpoint))
                throw new ConfigurationErrorsException("Chưa cấu hình APIEmailJobs trong Web.config.");
            if (!endpoint.EndsWith("/", StringComparison.Ordinal))
                endpoint += "/";

            string requestUrl = endpoint + Uri.EscapeDataString(syncJobId);
            HttpWebRequest request = (HttpWebRequest)WebRequest.Create(requestUrl);
            request.Method = "GET";
            request.Accept = "application/json";
            request.Timeout = 30000;
            request.ReadWriteTimeout = 30000;
            request.AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Deflate;

            try
            {
                string content;
                using (HttpWebResponse response = (HttpWebResponse)request.GetResponse())
                using (Stream stream = response.GetResponseStream())
                using (StreamReader reader = new StreamReader(stream, Encoding.UTF8, true))
                {
                    content = reader.ReadToEnd();
                }

                object payload = new JavaScriptSerializer().DeserializeObject(content);
                object rawTargetPermId = FindProperty(payload, "targetPermId");
                long targetPermId;
                if (rawTargetPermId == null ||
                    !Int64.TryParse(Convert.ToString(rawTargetPermId), out targetPermId) ||
                    targetPermId <= 0)
                {
                    string permitStatus = Convert.ToString(FindProperty(payload, "permitImportStatus"));
                    string jobStatus = Convert.ToString(FindProperty(payload, "status"));
                    string errorMessage = Convert.ToString(FindProperty(payload, "permitImportError"));
                    string state = ResolveDatabaseState(permitStatus, jobStatus);
                    string message = state == "error"
                        ? ResolveDatabaseErrorMessage(permitStatus, errorMessage)
                        : state == "pending"
                            ? "Job đang chờ worker xử lý, chưa có số phép bay."
                            : "Job chưa tạo dữ liệu số phép bay trong database.";
                    return new
                    {
                        targetPermId = (long?)null,
                        targetMasterId = ParseNullableLong(FindProperty(payload, "targetMasterId")),
                        normalizedPermitId = Convert.ToString(FindProperty(payload, "normalizedPermitId")),
                        hasDatabaseData = false,
                        state = state,
                        permitImportStatus = permitStatus,
                        permitImportError = errorMessage,
                        message = message,
                        oper = String.Empty,
                        targetTable = String.Empty,
                        editPage = String.Empty
                    };
                }

                long? targetMasterId = ParseNullableLong(FindProperty(payload, "targetMasterId"));
                string normalizedPermitId = Convert.ToString(FindProperty(payload, "normalizedPermitId"));
                PermMasterSc permission = new PermMasterScDAL().GetOneObject(targetPermId.ToString());
                PermMasterNo permissionNo = new PermMasterNoDAL().GetOneObject(targetPermId.ToString());
                bool scMatches = permission != null && permission.PERM_ID == targetPermId &&
                    MatchesPermissionIdentity(permission.ID, permission.PERMNBR_ID, targetMasterId, normalizedPermitId);
                bool noMatches = permissionNo != null && permissionNo.PERM_ID == targetPermId &&
                    MatchesPermissionIdentity(permissionNo.ID, permissionNo.PERMNBR_ID, targetMasterId, normalizedPermitId);

                if (scMatches && !noMatches)
                    return BuildPermissionResult(targetPermId, "SC", "Edit_PermSC4Mail.aspx", permission.OPER_NAME, permission.OPER_ID);
                if (noMatches && !scMatches)
                    return BuildPermissionResult(targetPermId, "NO", "Edit_PermNO4Mail.aspx", permissionNo.OPER_NAME, permissionNo.OPER_ID);

                return new
                {
                    targetPermId = (long?)targetPermId,
                    targetMasterId = targetMasterId,
                    normalizedPermitId = normalizedPermitId,
                    hasDatabaseData = false,
                    state = "missing",
                    permitImportStatus = Convert.ToString(FindProperty(payload, "permitImportStatus")),
                    permitImportError = Convert.ToString(FindProperty(payload, "permitImportError")),
                    message = scMatches && noMatches
                        ? "Dữ liệu phép bay bị trùng giữa bảng SC và NO; không thể xác định form an toàn."
                        : "Không tìm thấy đúng bản ghi phép bay đã tạo. Phép có thể đã bị xóa.",
                    oper = String.Empty,
                    targetTable = String.Empty,
                    editPage = String.Empty
                };
            }
            catch (WebException ex)
            {
                string detail = ReadErrorResponse(ex);
                throw new InvalidOperationException(
                    "Không thể lấy thông tin job từ máy chủ ATFM." +
                    (String.IsNullOrWhiteSpace(detail) ? String.Empty : " Chi tiết: " + detail),
                    ex);
            }
        }

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static object GetTargetPermIds(List<string> syncJobIds)
        {
            var ids = (syncJobIds ?? new List<string>())
                .Where(value => !String.IsNullOrWhiteSpace(value))
                .Select(value => value.Trim())
                .Where(value => value.Length <= 200)
                .Distinct(StringComparer.OrdinalIgnoreCase)
                .Take(100)
                .ToList();
            var results = new List<PermitJobLookup>();
            if (ids.Count == 0)
                return results;

            string endpoint = ConfigurationManager.AppSettings["APIEmailJobs"];
            if (String.IsNullOrWhiteSpace(endpoint))
                throw new ConfigurationErrorsException("Chưa cấu hình APIEmailJobs trong Web.config.");
            if (!endpoint.EndsWith("/", StringComparison.Ordinal))
                endpoint += "/";

            System.Threading.Tasks.Parallel.ForEach(
                ids,
                new System.Threading.Tasks.ParallelOptions { MaxDegreeOfParallelism = 6 },
                syncJobId =>
                {
                    try
                    {
                        HttpWebRequest request = (HttpWebRequest)WebRequest.Create(endpoint + Uri.EscapeDataString(syncJobId));
                        request.Method = "GET";
                        request.Accept = "application/json";
                        request.Timeout = 30000;
                        request.ReadWriteTimeout = 30000;
                        request.AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Deflate;
                        object payload;
                        using (HttpWebResponse response = (HttpWebResponse)request.GetResponse())
                        using (Stream stream = response.GetResponseStream())
                        using (StreamReader reader = new StreamReader(stream, Encoding.UTF8, true))
                        {
                            payload = new JavaScriptSerializer().DeserializeObject(reader.ReadToEnd());
                        }
                        long? targetPermId = ParseNullableLong(FindProperty(payload, "targetPermId"));
                        if (targetPermId.HasValue)
                        {
                            lock (results)
                                results.Add(new PermitJobLookup
                                {
                                    syncJobId = syncJobId,
                                    targetPermId = targetPermId.Value,
                                    targetMasterId = ParseNullableLong(FindProperty(payload, "targetMasterId")),
                                    normalizedPermitId = Convert.ToString(FindProperty(payload, "normalizedPermitId"))
                                });
                        }
                    }
                    catch
                    {
                        // Một job lỗi không được làm hỏng toàn bộ trang danh sách.
                    }
                });
            PopulatePermissionStates(results);
            return results;
        }

        private static void PopulatePermissionStates(IList<PermitJobLookup> lookups)
        {
            if (lookups == null || lookups.Count == 0)
                return;
            ConnectionStringSettings setting = ConfigurationManager.ConnectionStrings["SlotsOracle"];
            if (setting == null || String.IsNullOrWhiteSpace(setting.ConnectionString))
                return;

            try
            {
                using (var connection = new OracleConnection(setting.ConnectionString))
                {
                    connection.Open();
                    var acceptedColumns = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                    using (var columnCommand = connection.CreateCommand())
                    {
                        columnCommand.CommandText = @"
SELECT TABLE_NAME
  FROM USER_TAB_COLUMNS
 WHERE TABLE_NAME IN ('T_PERMMASTER_SC', 'T_PERMMASTER_NO')
   AND COLUMN_NAME = 'ISACCEPT'";
                        using (OracleDataReader reader = columnCommand.ExecuteReader())
                            while (reader.Read())
                                acceptedColumns.Add(Convert.ToString(reader[0]));
                    }

                    LoadPermissionStates(connection, "T_PERMMASTER_SC", "SC",
                        acceptedColumns.Contains("T_PERMMASTER_SC"), lookups);
                    LoadPermissionStates(connection, "T_PERMMASTER_NO", "NO",
                        acceptedColumns.Contains("T_PERMMASTER_NO"), lookups);
                }
            }
            catch
            {
                // Không làm hỏng danh sách nếu Oracle tạm thời không truy cập được.
            }
        }

        private static void LoadPermissionStates(OracleConnection connection, string tableName,
                                                 string targetTable, bool hasAcceptColumn,
                                                 IList<PermitJobLookup> lookups)
        {
            var ids = lookups.Select(item => item.targetPermId).Distinct().ToList();
            if (ids.Count == 0)
                return;
            using (OracleCommand command = connection.CreateCommand())
            {
                var binds = new List<string>();
                for (int index = 0; index < ids.Count; index++)
                {
                    string parameterName = "p" + index;
                    binds.Add(":" + parameterName);
                    command.Parameters.Add(parameterName, OracleDbType.Int64).Value = ids[index];
                }
                command.BindByName = true;
                command.CommandText = "SELECT ID, PERM_ID, PERMNBR_ID, " +
                    (hasAcceptColumn ? "NVL(ISACCEPT, 0)" : "0") +
                    " AS ISACCEPT FROM " + tableName +
                    " WHERE PERM_ID IN (" + String.Join(",", binds) + ")";
                using (OracleDataReader reader = command.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        long permId = Convert.ToInt64(reader["PERM_ID"]);
                        long masterId = Convert.ToInt64(reader["ID"]);
                        string permitNumber = Convert.ToString(reader["PERMNBR_ID"]);
                        bool isAccept = Convert.ToInt32(reader["ISACCEPT"]) == 1;
                        foreach (PermitJobLookup lookup in lookups.Where(item =>
                            item.targetPermId == permId && String.IsNullOrEmpty(item.targetTable) &&
                            MatchesPermissionIdentity(masterId, permitNumber,
                                item.targetMasterId, item.normalizedPermitId)))
                        {
                            lookup.targetTable = targetTable;
                            lookup.isAccept = isAccept;
                        }
                    }
                }
            }
        }

        private sealed class PermitJobLookup
        {
            public string syncJobId { get; set; }
            public long targetPermId { get; set; }
            public long? targetMasterId { get; set; }
            public string normalizedPermitId { get; set; }
            public string targetTable { get; set; }
            public bool isAccept { get; set; }
        }

        [WebMethod]
        [ScriptMethod(ResponseFormat = ResponseFormat.Json)]
        public static object SendReport(string recipient, string format, List<EmailReportRow> rows)
        {
            MailAddress to;
            try
            {
                to = new MailAddress((recipient ?? String.Empty).Trim());
            }
            catch (FormatException)
            {
                throw new ArgumentException("Địa chỉ Gmail người nhận không hợp lệ.");
            }

            if (rows == null || rows.Count == 0)
                throw new ArgumentException("Không có dữ liệu để tạo báo cáo.");
            if (rows.Count > 500)
                throw new ArgumentException("Mỗi báo cáo được gửi tối đa 500 dòng.");

            format = String.Equals(format, "word", StringComparison.OrdinalIgnoreCase) ? "word" : "excel";
            string extension = format == "word" ? ".doc" : ".xls";
            string mediaType = format == "word" ? "application/msword" : "application/vnd.ms-excel";
            string fileName = "Bao_cao_Email_" + DateTime.Now.ToString("yyyyMMdd_HHmmss") + extension;
            byte[] report = BuildReport(rows);

            using (MailMessage message = new MailMessage())
            using (MemoryStream stream = new MemoryStream(report))
            using (Attachment attachment = new Attachment(stream, fileName, mediaType))
            using (SmtpClient client = new SmtpClient())
            {
                string fromAddress = ConfigurationManager.AppSettings["EmailReportFrom"];
                SmtpSection smtpSettings = ConfigurationManager.GetSection("system.net/mailSettings/smtp") as SmtpSection;
                if (String.IsNullOrWhiteSpace(fromAddress) && smtpSettings != null)
                    fromAddress = smtpSettings.Network.UserName;
                if (String.IsNullOrWhiteSpace(fromAddress))
                    throw new InvalidOperationException("Chưa cấu hình tài khoản gửi Gmail trong Web.config.");

                message.From = new MailAddress(fromAddress);
                message.To.Add(to);
                message.Subject = "Báo cáo trạng thái dữ liệu email ATFM";
                message.Body = "Báo cáo được tạo tự động từ trang SLOTS/EmailReports.aspx. Dòng có ký hiệu [!] là email không có dữ liệu trong database.";
                message.Attachments.Add(attachment);
                client.EnableSsl = true;
                client.Send(message);
            }

            return new { success = true, message = "Đã gửi báo cáo tới " + to.Address + "." };
        }

        private static byte[] BuildReport(IList<EmailReportRow> rows)
        {
            StringBuilder html = new StringBuilder();
            html.Append("<html><head><meta charset=\"utf-8\"><style>body{font-family:Arial}table{border-collapse:collapse;width:100%}th,td{border:1px solid #777;padding:7px}th{background:#dceef8}.missing{color:#b4232c;background:#fff0f1;font-weight:bold}</style></head><body>");
            html.Append("<h2>BÁO CÁO TRẠNG THÁI DỮ LIỆU EMAIL</h2><table><thead><tr><th>STT</th><th>OPER (Tên hãng)</th><th>Tên file</th><th>Trạng thái</th></tr></thead><tbody>");
            for (int i = 0; i < rows.Count; i++)
            {
                EmailReportRow row = rows[i] ?? new EmailReportRow();
                bool hasData = row.HasDatabaseData;
                string state = hasData
                    ? (String.IsNullOrWhiteSpace(row.Status) ? "CÓ DỮ LIỆU" : row.Status + " - CÓ DỮ LIỆU DB")
                    : String.Equals(row.DatabaseState, "pending", StringComparison.OrdinalIgnoreCase)
                        ? "[~] ĐANG CHỜ WORKER XỬ LÝ"
                    : String.Equals(row.DatabaseState, "error", StringComparison.OrdinalIgnoreCase)
                        ? "[?] KHÔNG KIỂM TRA ĐƯỢC DATABASE"
                        : "[!] KHÔNG CÓ DỮ LIỆU TRONG DATABASE";
                html.Append("<tr").Append(hasData ? String.Empty : " class=\"missing\"").Append("><td>")
                    .Append(i + 1).Append("</td><td>").Append(WebEncode(row.Oper, "--"))
                    .Append("</td><td>").Append(WebEncode(row.FileName, "--"))
                    .Append("</td><td>").Append(WebEncode(state, "--")).Append("</td></tr>");
            }
            html.Append("</tbody></table></body></html>");
            return Encoding.UTF8.GetPreamble().Concat(Encoding.UTF8.GetBytes(html.ToString())).ToArray();
        }

        private static string WebEncode(string value, string fallback)
        {
            return System.Web.HttpUtility.HtmlEncode(String.IsNullOrWhiteSpace(value) ? fallback : value.Trim());
        }

        public sealed class EmailReportRow
        {
            public string Oper { get; set; }
            public string FileName { get; set; }
            public string Status { get; set; }
            public bool HasDatabaseData { get; set; }
            public string DatabaseState { get; set; }
        }

        private static void AddParameter(ICollection<string> parameters, string name, string value)
        {
            if (!String.IsNullOrWhiteSpace(value))
                parameters.Add(name + "=" + Uri.EscapeDataString(value.Trim()));
        }

        private static object FindProperty(object value, string propertyName)
        {
            IDictionary<string, object> dictionary = value as IDictionary<string, object>;
            if (dictionary != null)
            {
                foreach (KeyValuePair<string, object> pair in dictionary)
                {
                    if (String.Equals(pair.Key, propertyName, StringComparison.OrdinalIgnoreCase))
                        return pair.Value;
                }

                foreach (KeyValuePair<string, object> pair in dictionary)
                {
                    object nestedValue = FindProperty(pair.Value, propertyName);
                    if (nestedValue != null)
                        return nestedValue;
                }
            }

            object[] items = value as object[];
            if (items != null)
            {
                foreach (object item in items)
                {
                    object nestedValue = FindProperty(item, propertyName);
                    if (nestedValue != null)
                        return nestedValue;
                }
            }

            return null;
        }

        private static object BuildPermissionResult(long targetPermId,
                                                    string targetTable,
                                                    string editPage,
                                                    string operName,
                                                    string operId)
        {
            string oper = !String.IsNullOrWhiteSpace(operName) ? operName : operId;
            return new
            {
                targetPermId = targetPermId,
                hasDatabaseData = true,
                state = "found",
                targetTable = targetTable,
                editPage = editPage,
                oper = oper ?? String.Empty,
                message = String.Empty
            };
        }

        private static long? ParseNullableLong(object value)
        {
            long parsed;
            return value != null && Int64.TryParse(Convert.ToString(value), out parsed) && parsed > 0
                ? (long?)parsed
                : null;
        }

        private static bool MatchesPermissionIdentity(long? recordMasterId,
                                                      string recordPermitNumber,
                                                      long? targetMasterId,
                                                      string normalizedPermitId)
        {
            if (targetMasterId.HasValue)
            {
                if (!recordMasterId.HasValue || recordMasterId.Value != targetMasterId.Value)
                    return false;
                return String.IsNullOrWhiteSpace(normalizedPermitId) ||
                    String.Equals(NormalizePermitKey(recordPermitNumber),
                                  NormalizePermitKey(normalizedPermitId),
                                  StringComparison.OrdinalIgnoreCase);
            }

            if (!String.IsNullOrWhiteSpace(normalizedPermitId))
                return String.Equals(NormalizePermitKey(recordPermitNumber),
                                     NormalizePermitKey(normalizedPermitId),
                                     StringComparison.OrdinalIgnoreCase);

            // Không đoán SC/NO chỉ từ PERM_ID vì hai bảng có thể trùng giá trị.
            return false;
        }

        private static string NormalizePermitKey(string value)
        {
            return String.Concat((value ?? String.Empty)
                .Where(character => !Char.IsWhiteSpace(character)))
                .ToUpperInvariant();
        }

        private static string ResolveDatabaseState(string permitStatus, string jobStatus)
        {
            string status = (String.IsNullOrWhiteSpace(permitStatus) ? jobStatus : permitStatus) ?? String.Empty;
            status = status.Trim().ToUpperInvariant();
            if (status == "PENDING" || status == "DOWNLOADED" || status == "RESERVED"
                || status == "PROCESSING")
                return "pending";
            if (status == "FAILED" || status == "ERROR" || status == "DRY_RUN"
                || status == "REVISION_REVIEW")
                return "error";
            return "missing";
        }

        private static string ResolveDatabaseErrorMessage(string permitStatus, string errorMessage)
        {
            if (!String.IsNullOrWhiteSpace(errorMessage))
                return errorMessage;
            string status = (permitStatus ?? String.Empty).Trim().ToUpperInvariant();
            if (status == "DRY_RUN")
                return "Worker đang ở chế độ không ghi database.";
            if (status == "REVISION_REVIEW")
                return "Phép bay đang chờ kiểm tra thủ công.";
            return "Worker xử lý phép bay bị lỗi.";
        }

        private static string ReadErrorResponse(WebException exception)
        {
            if (exception.Response == null)
                return exception.Status == WebExceptionStatus.Timeout
                    ? "Kết nối đến API đã hết thời gian chờ."
                    : exception.Message;

            try
            {
                using (Stream stream = exception.Response.GetResponseStream())
                using (StreamReader reader = new StreamReader(stream, Encoding.UTF8, true))
                {
                    string content = reader.ReadToEnd();
                    return content.Length > 500 ? content.Substring(0, 500) : content;
                }
            }
            catch
            {
                return exception.Message;
            }
        }
    }
}
