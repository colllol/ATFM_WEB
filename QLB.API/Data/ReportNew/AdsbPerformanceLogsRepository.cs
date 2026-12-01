using System;
using QLB.API.Models;
using QLB.BusinessLogic;
using QLB.Info;

namespace QLB.API.Data
{
    public class AdsbPerformanceLogsRepository
    {
        public ReponseReportEntity GetTableData(AdsbPerformanceLogs request)
        {
            return Execute(() => new AdsbPerformanceLogsDAL().GetData(request));
        }

        private static ReponseReportEntity Execute(Func<object> action)
        {
            try
            {
                return new ReponseReportEntity
                {
                    Code = "00",
                    Message = "Lấy dữ liệu thành công",
                    ListValue = action()
                };
            }
            catch (ArgumentException ex)
            {
                return new ReponseReportEntity { Code = "-1", Message = ex.Message };
            }
            catch (Exception)
            {
                return new ReponseReportEntity
                {
                    Code = "-99",
                    Message = "Có lỗi trong quá trình lấy dữ liệu"
                };
            }
        }
    }
}
