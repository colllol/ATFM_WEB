using System;
using System.Data;
using QLB.Info;

namespace QLB.BusinessLogic
{
    public class AdsbPerformanceLogsDAL
    {
        private const string PackageName = "ADSB_PERFORMANCE_PKG";
        private const string ProcedureName = "GET_LOGS";

        public DataTable GetData(AdsbPerformanceLogs request)
        {
            DataSet dataSet = new oDataProvider().ExecuteDataseForApiExtension(
                PackageName,
                ProcedureName,
                request ?? new AdsbPerformanceLogs());

            if (dataSet == null || dataSet.Tables.Count == 0)
                throw new InvalidOperationException("Procedure ADSB_PERFORMANCE_PKG.GET_LOGS không trả về dữ liệu.");

            return dataSet.Tables[0];
        }
    }
}
