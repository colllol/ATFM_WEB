using System.Web.Http;
using QLB.API.Data;
using QLB.API.Models;
using QLB.Info;

namespace QLB.API.Controllers.REPORTNEW
{
    public class AdsbPerformanceLogsController : ApiController
    {
        [AcceptVerbs("Post", "Put")]
        public ReponseReportEntity GetData(AdsbPerformanceLogs request) { return new AdsbPerformanceLogsRepository().GetTableData(request); }
    }
}
