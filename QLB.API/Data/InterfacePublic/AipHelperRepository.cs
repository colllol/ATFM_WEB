using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using QLB.API.Models;
using System.Data.Common;
using QLB.API.Common;
using System.Data;
using QLB.Info;
//using Oracle.ManagedDataAccess;
using QLB.BusinessLogic;
using System.Reflection;
using System.Diagnostics;

namespace QLB.API.Data.AipHelper
{
    public class ApiHelperRepository
    {
        public ReponseReportEntity ExcuteDataTable(string packageName, string storeName, object obj)
        {
            ReponseReportEntity oResponse = new ReponseReportEntity();

            try
            {

                oResponse= new ReponseEntityHelper().AipHelper(new oDataProvider().ExecuteDataseForApiExtension(packageName, storeName, obj).Tables[0]);
            }
            catch (Exception ex)
            {
                LogAPI.LogToFile(LogFileType.EXCEPTION, packageName + "--" + storeName + ex.ToString());
                oResponse.Code = "-99";
                oResponse.Message = "Có lỗi xảy ra trong quá trình lấy dữ liệu";
            }
            return oResponse;
        }
        public ReponseReportEntity ExecuteScalar(string packageName, string storeName, object obj)
        {
            ReponseReportEntity oResponse = new ReponseReportEntity();
            Stopwatch timer = Stopwatch.StartNew();
            string providerTiming = null;
            try
            {
                var provider = new oDataProvider();
                object result = provider.ExecuteNonQueryForApiExtension(packageName, storeName, obj);
                providerTiming = provider.LastApiExtensionTiming;
                oResponse = new ReponseEntityHelper().AipHelper(result);
            }
            catch (Exception ex)
            {
                LogAPI.LogToFile(LogFileType.EXCEPTION, packageName + "--" + storeName  + ex.ToString());
                oResponse.Code = "-99";
                oResponse.Message = "Có lỗi xảy ra trong quá trình lấy dữ liệu";
            }
            finally
            {
                timer.Stop();
                if (timer.ElapsedMilliseconds >= 1000
                    || string.Equals(packageName, "MAKE_FINISHED", StringComparison.OrdinalIgnoreCase)
                    || string.Equals(storeName, "sp_CoppyBravoFlight", StringComparison.OrdinalIgnoreCase))
                {
                    try
                    {
                        LogAPI.LogToFile(
                            LogFileType.TRACE,
                            string.Format(
                                "ApiExtension ExecuteScalar {0}.{1} completed in {2} ms; Code={3}; {4}",
                                packageName,
                                storeName,
                                timer.ElapsedMilliseconds,
                                oResponse == null ? "NULL" : oResponse.Code,
                                providerTiming ?? "providerTiming=unavailable"));
                    }
                    catch
                    {
                        // Telemetry must never change the API result.
                    }
                }
            }
            return oResponse;
        }
    }
}
