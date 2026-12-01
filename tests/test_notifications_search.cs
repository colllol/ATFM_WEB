using System;
using System.IO;
using System.Security.Principal;
using System.Text;
using System.Web;
using System.Web.Hosting;
using System.Web.SessionState;
using Newtonsoft.Json.Linq;
using prjApplication.Handlers;
using prjInfo;

internal static class NotificationsSearchTests
{
    private sealed class Request : SimpleWorkerRequest
    {
        private readonly string query;
        internal Request(string value, TextWriter output)
            : base("/", AppDomain.CurrentDomain.BaseDirectory, "Notification.ashx", value, output) { query = value; }
        public override string GetHttpVerbName() { return "GET"; }
        public override byte[] GetQueryStringRawBytes() { return Encoding.ASCII.GetBytes(query); }
    }

    private sealed class Reader : NotificationHandler
    {
        internal int Calls, UserId, Status, Page;
        internal string Source, Keyword;
        internal bool Fail;
        protected override JObject ReadDirectNotificationPage(int userId, int status, int page, string source, string keyword)
        {
            Calls++; UserId = userId; Status = status; Page = page; Source = source; Keyword = keyword;
            if (Fail) throw new InvalidOperationException("private-synthetic-error");
            return JObject.Parse("{\"Code\":\"00\",\"SumRecord\":201,\"Value\":5,\"AIUnreadCount\":2,\"ListValue\":[]}");
        }
    }

    private static int count;
    private static void Check(bool valid, string message)
    {
        if (!valid) throw new Exception(message);
        count++;
    }

    private static HttpContext Invoke(Reader handler, string query, bool authenticated = true)
    {
        var output = new StringWriter();
        var context = new HttpContext(new Request(query, output));
        context.Request.ContentEncoding = Encoding.UTF8;
        context.User = new GenericPrincipal(new GenericIdentity(authenticated ? "test-user" : "", authenticated ? "Test" : ""), new string[0]);
        var items = new SessionStateItemCollection();
        items["ATFM_CURRENT_USER"] = new T_Users { UserID = 42, UserName = "test-user" };
        var session = new HttpSessionStateContainer("test-search", items, new HttpStaticObjectsCollection(),
            20, true, HttpCookieMode.UseCookies, SessionStateMode.InProc, true);
        SessionStateUtility.AddHttpSessionStateToContext(context, session);
        handler.ProcessRequest(context);
        context.Response.Flush();
        context.Items["test-output"] = output.ToString();
        return context;
    }

    private static int Main()
    {
        try { return Run(); }
        catch (Exception ex) { Console.Error.WriteLine("FAIL: " + ex.Message); return 1; }
    }

    private static int Run()
    {
        var reader = new Reader();
        var response = Invoke(reader, "action=list&status=-1&page=2&source=ALL&userId=999&q=" + HttpUtility.UrlEncode("  Điện văn & kế hoạch  "));
        Check(response.Response.StatusCode == 200 && reader.Calls == 1, "Search must use the filtered reader.");
        Check(reader.UserId == 42, "Use authenticated session user, not query user ID.");
        Check(reader.Status == -1 && reader.Page == 2 && reader.Source == "ALL", "Preserve filters and page.");
        Check(reader.Keyword == "Điện văn & kế hoạch", "Trim and preserve Unicode query.");
        Check((string)JObject.Parse((string)response.Items["test-output"])["Code"] == "00", "Return the normal JSON contract.");

        reader = new Reader();
        Invoke(reader, "action=list&status=0&page=1&source=AI_QUERY&q=abc");
        Check(reader.Calls == 1 && reader.Source == "AI_QUERY" && reader.Status == 0, "Search combines with AI/unread filters.");
        reader = new Reader();
        Invoke(reader, "action=list&status=1&page=3&source=AI_QUERY");
        Check(reader.Calls == 1 && reader.Keyword == "" && reader.Page == 3, "Existing AI page remains supported without a query.");

        reader = new Reader();
        response = Invoke(reader, "action=list&status=-1&page=1&q=" + new string('a', 251));
        Check(response.Response.StatusCode == 400 && reader.Calls == 0, "Reject query longer than 250 before reading data.");
        reader = new Reader();
        response = Invoke(reader, "action=list&status=-1&page=1&q=" + new string('a', 250));
        Check(response.Response.StatusCode == 200 && reader.Keyword.Length == 250, "Accept the 250-character boundary.");
        foreach (string query in new[] { "action=list&status=9&page=1&q=abc", "action=list&status=-1&page=0&q=abc", "action=list&status=-1&page=1&source=OTHER&q=abc" })
        {
            reader = new Reader(); response = Invoke(reader, query);
            Check(response.Response.StatusCode == 400 && reader.Calls == 0, "Reject invalid filters before searching.");
        }
        reader = new Reader();
        response = Invoke(reader, "action=list&status=-1&page=1&q=abc", false);
        Check(response.Response.StatusCode == 401 && reader.Calls == 0, "Search cannot bypass login.");

        reader = new Reader { Fail = true };
        response = Invoke(reader, "action=list&status=-1&page=1&q=abc");
        Check(response.Response.StatusCode == 502, "Report a local data-reader failure safely.");
        Check(!((string)response.Items["test-output"]).Contains("private-synthetic-error"), "Do not expose private exception details.");
        reader = new Reader();
        Invoke(reader, "action=list&status=-1&page=1&q=" + HttpUtility.UrlEncode("' OR 1=1 -- %_"));
        Check(reader.Keyword == "' OR 1=1 -- %_", "Pass keyword literally to the bound query, never compose SQL.");
        Console.WriteLine("PASS: {0} notification search handler checks; no real database/API calls.", count);
        return 0;
    }
}
