using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Data;
using Oracle.DataAccess.Client;
using System.Reflection;
using System.Collections.Concurrent;
using System.Diagnostics;
using Newtonsoft.Json.Linq;


namespace QLB.BusinessLogic
{
    public class oDataProvider
    {
        private sealed class ApiExtensionArgumentDefinition
        {
            public string Name { get; set; }
            public ParameterDirection Direction { get; set; }
            public OracleDbType OracleDbType { get; set; }
            public int Size { get; set; }
        }

        private static readonly ConcurrentDictionary<string, ApiExtensionArgumentDefinition[]>
            ApiExtensionArgumentCache =
                new ConcurrentDictionary<string, ApiExtensionArgumentDefinition[]>(
                    StringComparer.OrdinalIgnoreCase);

        // Oracle connection is supplied by environment-specific configuration.
        private string _cnnOracle = System.Configuration.ConfigurationManager.AppSettings["ConnectDB"].ToString();
        public string LastApiExtensionTiming { get; private set; }

        public bool ExecuteDelete(string packageName, string produceName, string id)
        {
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            int kq = -1;
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName}.{produceName}".ToUpper();
                cmd.CommandType = CommandType.StoredProcedure;
                List<OracleParameter> lisParam = GetOracleParameterOUT(packageName, produceName);
                lisParam.Insert(0, new OracleParameter("P_ID", id) { Direction = ParameterDirection.Input, OracleDbType = OracleDbType.Int64 });
                if (lisParam.Count > 0)
                    cmd.Parameters.AddRange(lisParam.ToArray());
                kq = cmd.ExecuteNonQuery();
                cmd.Connection.Close();
            }
            catch (Exception ex) { cmd.Connection.Close(); }
            return kq > 0 ? true : false;
        }

        //Restore Perm
        public Int64 ExecuteNonQuery(string produceName, params OracleParameter[] papa)
        {

            OracleConnection cnn = new OracleConnection(_cnnOracle);
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand(produceName, cnn);
            Int64 kq = -1;
            try
            {
                //cmd.Connection = cnn;
                cmd.Connection.Open();
                //cmd.CommandText = $"{ produceName}";
                cmd.CommandType = CommandType.StoredProcedure;
                //List<OracleParameter> lisParam = GetOracleParameter(packageName, produceName, obj);
                //if (lisParam.Count > 0)

                cmd.Parameters.AddRange(papa.ToArray());
                kq = cmd.ExecuteNonQuery();
                foreach (var item in papa)
                {
                    if (item.Direction == ParameterDirection.Output)
                    {
                        try { kq = Int64.Parse(item.Value.ToString()); } catch { }
                    }
                }
                cmd.Connection.Close();
            }
            catch { cmd.Connection.Close(); }
            if (kq == 0) kq = -1;
            return kq;
        }
        public Int64 ExecuteNonQuery(string packageName, string produceName, object obj)
        {
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            Int64 kq = -1;
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName}.{produceName}".ToUpper();
                cmd.CommandType = CommandType.StoredProcedure;

                /* 
                 * note hungtn change 21/12/2017 1548
                 * List<OracleParameter> lisParam = GetOracleParameter(packageName, produceName, obj);
                */
                List<OracleParameter> lisParam = GetOracleParameter2(packageName, produceName, obj);
                if (lisParam.Count > 0)
                    cmd.Parameters.AddRange(lisParam.ToArray());
                kq = cmd.ExecuteNonQuery();
                foreach (var item in lisParam)
                {
                    if (item.Direction == ParameterDirection.Output)
                    {
                        try { kq = Int64.Parse(item.Value.ToString()); break; } catch { }
                    }
                }
                cmd.Connection.Close();
            }
            catch { cmd.Connection.Close(); }
            if (kq == 0) kq = -1;
            return kq;
        }        
        public Int64 ExecuteNonQuery(string packageName, string produceName, params OracleParameter[] papa)
        {
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            Int64 kq = -1;
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName}.{produceName}".ToUpper();
                cmd.CommandType = CommandType.StoredProcedure;
                //if (papa.Length > 0)
                //cmd.Parameters.AddRange(papa.ToArray());
                cmd.Parameters.AddRange(GetOracleParameter(packageName, produceName, papa).ToArray());
                cmd.ExecuteNonQuery();


                //03082018
                foreach (OracleParameter item in cmd.Parameters)
                {
                    if (item.Direction == ParameterDirection.Output)
                    {
                        try { kq = Int64.Parse(item.Value.ToString()); } catch { }
                    }
                }
                cmd.Connection.Close();
            }
            catch (Exception ex) { cmd.Connection.Close(); }
            return kq;
        }
        public DataSet ExecuteDatase(string packageName, string produceName, object obj)
        {
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            DataSet ds = new DataSet();
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName}.{produceName}".ToUpper();
                cmd.CommandType = CommandType.StoredProcedure;
                List<OracleParameter> lisParam = GetOracleParameter2(packageName, produceName, obj);
                if (lisParam.Count > 0)
                    cmd.Parameters.AddRange(lisParam.ToArray());
                cmd.ExecuteReader();
                OracleDataAdapter oda = new OracleDataAdapter(cmd);
                oda.Fill(ds);
                cmd.Connection.Close();
                return ds;
            }
            catch (Exception ex) {

                //LogAPI.LogToFile(LogFileType.EXCEPTION, "UsersRepository.GetUserByUserPass:" + ex.ToString());
                //oResponse.Code = "-99";
                //oResponse.Message = "Có lỗi xảy ra trong quá trình lấy dữ liệu";

                cmd.Connection.Close(); return ds;
            }
        }
        public DataSet ExecuteDatase(string packageName, string produceName, params OracleParameter[] param)
        {

            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            DataSet ds = new DataSet();
            try
            {

                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName}.{produceName}".ToUpper();
                cmd.CommandType = CommandType.StoredProcedure;
                //cmd.Parameters.AddRange(papa.ToArray());
                cmd.Parameters.AddRange(GetOracleParameter(packageName, produceName, param).ToArray());
                OracleDataAdapter oda = new OracleDataAdapter(cmd);
                //cb = new OracleCommandBuilder(oda);
                oda.Fill(ds);
                cmd.Connection.Close();
                return ds;
            }
            catch (Exception ex) { cmd.Connection.Close(); return ds; }
        }
        public object ExecuteScalar(string packageName, string produceName, object obj)
        {
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            object kq = new object();
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName}.{produceName}".ToUpper();
                cmd.CommandType = CommandType.StoredProcedure;
                List<OracleParameter> lisParam = GetOracleParameter(packageName, produceName, obj);
                if (lisParam.Count > 0)
                    cmd.Parameters.AddRange(lisParam.ToArray());
                cmd.ExecuteNonQuery();
                cmd.Connection.Close();
                foreach (var item in lisParam)
                {
                    if (item.Direction == ParameterDirection.Output)
                    {
                        kq = item.Value;
                        break;
                    }
                }
                return kq;
            }
            catch (Exception ex) { cmd.Connection.Close(); return new object(); }
        }
        public object ExecuteScalar_ForReport(string packageName, string produceName, params OracleParameter[] papa)
        {
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            object kq = -1;
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName}.{produceName}".ToUpper();
                cmd.CommandType = CommandType.StoredProcedure;
                //if (papa.Length > 0)
                //cmd.Parameters.AddRange(papa.ToArray());
                cmd.Parameters.AddRange(GetOracleParameter(packageName, produceName, papa).ToArray());
                cmd.ExecuteNonQuery();
                foreach (OracleParameter item in cmd.Parameters)
                {
                    if (item.Direction == ParameterDirection.Output)
                    {
                        try { return item.Value; } catch { }
                    }
                }
                cmd.Connection.Close();
            }
            catch (Exception ex) { cmd.Connection.Close(); }
            return kq;
        }
        public Int64 ExecuteReturnID(string packageName, string produceName, object obj)
        {
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            Int64 kq = -1;
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName.ToUpper()}.{produceName.ToUpper()}";
                cmd.CommandType = CommandType.StoredProcedure;
                List<OracleParameter> lisParam = GetOracleParameter(packageName, produceName, obj);
                if (lisParam.Count > 0)
                    cmd.Parameters.AddRange(lisParam.ToArray());
                cmd.ExecuteNonQuery();
                cmd.Connection.Close();
                foreach (var item in lisParam)
                {
                    if (item.Direction == ParameterDirection.Output)
                    {
                        kq = Int64.Parse(item.Value.ToString());
                        break;
                    }
                }
                return kq;
            }
            catch (Exception ex) { cmd.Connection.Close(); return -1; }
        }
        #region privae
        private List<OracleParameter> GetOracleParameter2(string packageName, string produceName, object obj)
        {
            var lis = new List<OracleParameter>();
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            DataTable dt = new DataTable();
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"select argument_name, data_type,in_out,position  from ALL_ARGUMENTS where package_name='{packageName.ToUpper()}' and object_name = '{produceName.ToUpper()}' and owner = 'ATFM' order by position asc";
                cmd.CommandType = CommandType.Text;
                cmd.ExecuteReader();
                OracleDataAdapter oda = new OracleDataAdapter(cmd);
                oda.Fill(dt);
                cmd.Connection.Close();
            }
            catch { cmd.Connection.Close(); return new List<OracleParameter>(); }
            if (dt.Rows.Count > 0)
            {
                OracleParameter item;
                foreach (DataRow r in dt.Rows)
                {
                    item = new OracleParameter();
                    item.ParameterName = r["ARGUMENT_NAME"].ToString();
                    item.Direction = r["IN_OUT"].ToString() == "IN" ? ParameterDirection.Input : ParameterDirection.Output;
                    item.OracleDbType = ConvertOracleDbType(r["DATA_TYPE"].ToString());
                    lis.Add(item);
                }
            }
            if (obj == null) return lis;
            var properties = GetProperties(obj);
            for (int i = 0; i < lis.Count; i++)
            {
                for (int j = 0; j < properties.Length; j++)
                {
                    if (lis[i].ParameterName.ToUpper().Substring(2) == properties[j].Name.ToUpper())
                    {
                        lis[i].Value = properties[j].GetValue(obj, null);
                    }
                }
            }
            return lis;
        }

        //Tuy bien param
        private List<OracleParameter> GetOracleParameter(string packageName, string produceName, object obj)
        {
            var lis = new List<OracleParameter>();
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            DataTable dt = new DataTable();
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"select argument_name, data_type,in_out,position  from ALL_ARGUMENTS where package_name='{packageName.ToUpper()}' and object_name = '{produceName.ToUpper()}' and owner = 'ATFM' order by position asc";
                cmd.CommandType = CommandType.Text;
                cmd.ExecuteReader();
                OracleDataAdapter oda = new OracleDataAdapter(cmd);
                oda.Fill(dt);
                cmd.Connection.Close();
            }
            catch { cmd.Connection.Close(); return new List<OracleParameter>(); }
            if (dt.Rows.Count > 0)
            {
                OracleParameter item;
                foreach (DataRow r in dt.Rows)
                {
                    item = new OracleParameter();
                    item.ParameterName = r["ARGUMENT_NAME"].ToString();
                    if (r["IN_OUT"].ToString() == "OUT")
                    {
                        item.Direction = ParameterDirection.Output;
                        item.OracleDbType = OracleDbType.Int64;
                    }
                    if (r["DATA_TYPE"].ToString().Equals("NVARCHAR2"))
                        item.OracleDbType = OracleDbType.NVarchar2;
                    lis.Add(item);
                }
                var properties = GetProperties(obj);
                if (obj != null)
                {
                    foreach (var p in properties)
                    {
                        string name = p.Name;
                        var value = p.GetValue(obj, null);
                        foreach (var item2 in lis)
                        {
                            if (item2.ParameterName.Substring(2).ToLower() == name.ToLower())
                            {
                                item2.Value = value;
                            }
                        }
                    }
                }
            }
            return lis;
        }
        private static PropertyInfo[] GetProperties(object obj)
        {
            return obj.GetType().GetProperties();
        }
        private List<OracleParameter> GetOracleParameterOUT(string packageName, string produceName)
        {
            var lis = new List<OracleParameter>();
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            DataTable dt = new DataTable();
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"select argument_name, data_type,in_out,position  from ALL_ARGUMENTS where package_name='{packageName.ToUpper()}' and object_name = '{produceName.ToUpper()}' and owner = 'ATFM' order by position asc";
                cmd.CommandType = CommandType.Text;
                cmd.ExecuteReader();
                OracleDataAdapter oda = new OracleDataAdapter(cmd);
                oda.Fill(dt);
                cmd.Connection.Close();
            }
            catch { cmd.Connection.Close(); return new List<OracleParameter>(); }
            if (dt.Rows.Count > 0)
            {
                OracleParameter item;
                foreach (DataRow r in dt.Rows)
                {
                    item = new OracleParameter();
                    item.ParameterName = r["ARGUMENT_NAME"].ToString();
                    if (r["IN_OUT"].ToString() == "OUT")
                    {
                        item.Direction = ParameterDirection.Output;
                        item.OracleDbType = OracleDbType.Int64;
                        lis.Add(item);
                    }
                }
            }
            return lis;
        }
        private List<OracleParameter> GetOracleParameter(string packageName, string produceName, params OracleParameter[] paramsValue)
        {
            var lis = new List<OracleParameter>();
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            DataTable dt = new DataTable();
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"select argument_name, data_type,in_out,position  from ALL_ARGUMENTS where package_name='{packageName.ToUpper()}' and object_name = '{produceName.ToUpper()}' and owner = 'ATFM' order by position asc";
                cmd.CommandType = CommandType.Text;
                cmd.ExecuteReader();
                OracleDataAdapter oda = new OracleDataAdapter(cmd);
                oda.Fill(dt);
                cmd.Connection.Close();
            }
            catch { cmd.Connection.Close(); return new List<OracleParameter>(); }
            if (dt.Rows.Count > 0)
            {
                OracleParameter item;
                foreach (DataRow r in dt.Rows)
                {
                    item = new OracleParameter();
                    item.ParameterName = r["ARGUMENT_NAME"].ToString();
                    item.Direction = r["IN_OUT"].ToString() == "IN" ? ParameterDirection.Input : ParameterDirection.Output;
                    item.OracleDbType = ConvertOracleDbType(r["DATA_TYPE"].ToString());
                    lis.Add(item);
                }
            }
            for (int i = 0; i < lis.Count; i++)
            {
                for (int j = 0; j < paramsValue.Length; j++)
                {
                    if (lis[i].ParameterName.ToUpper() == paramsValue[j].ParameterName.ToUpper())
                    {
                        lis[i] = paramsValue[j];
                    }
                }
            }
            return lis;
        }
        private OracleDbType ConvertOracleDbType(string typeDB)
        {
            string kq = string.Empty;
            int keyCount = DBTypeConversionKey.GetLength(0);

            for (int i = 0; i < keyCount; i++)
            {
                if (DBTypeConversionKey[i, 1].ToLower().Equals(typeDB.ToLower()))
                {
                    kq = DBTypeConversionKey[i, 0];
                    break;
                }
            }
            return (OracleDbType)Enum.Parse(typeof(OracleDbType), kq);
        }
        private static String[,] DBTypeConversionKey = new String[,] {
             { "Int64","NUMBER"},
             { "Array","ARRAY"},
             { "BFile","BFILE"},
             { "BinaryDouble","BinaryDouble"},
             { "BinaryFloat","BinaryFloat"},
             { "Blob","Blob"},
             { "Boolean","Boolean"},
             { "Byte","Byte"},
             { "Char","Char"},
             { "Clob","Clob"},
             { "Date","Date"},
             { "Decimal","Decimal"},
             { "Double","Double"},
             { "Int16","Int16"},
             { "Int32","Int32"},
             { "Int64","Int64"},
             { "IntervalDS","IntervalDS"},
             { "IntervalYM","IntervalYM"},
             { "Long","Long"},
             { "LongRaw","LongRaw"},
             { "NChar","NChar"},
             { "NClob","NClob"},
             { "NVarchar2","NVarchar2"},
             { "Object","Object"},
             { "Raw","Raw"},
             { "Ref","Ref"},
             { "RefCursor","REF CURSOR"},
             { "Single","Single"},
             { "TimeStamp","TimeStamp"},
             { "TimeStampLTZ","TimeStampLTZ"},
             { "TimeStampTZ","TimeStampTZ"},
             { "Varchar2","Varchar2"},
             { "XmlType","XmlType"},
             { "Int32","INT"}
        };
        #endregion
        #region api extension : excute by (packageName) packagename,(produceName) procedure,(object) new {parameternameUpper = Value}
        public object ExecuteNonQueryForApiExtension(string packageName, string produceName, object obj)
        {
            object kq = -1;
            var totalTimer = Stopwatch.StartNew();
            long metadataMilliseconds = 0;
            long executeMilliseconds = 0;
            var parameterCount = 0;

            try
            {
                var metadataTimer = Stopwatch.StartNew();
                List<OracleParameter> lisParam = GetOracleParameterApiExtension(packageName, produceName, obj);
                metadataTimer.Stop();
                metadataMilliseconds = metadataTimer.ElapsedMilliseconds;
                parameterCount = lisParam.Count;

                using (OracleConnection cnn = new OracleConnection(_cnnOracle))
                using (OracleCommand cmd = cnn.CreateCommand())
                {
                    cnn.Open();
                    cmd.CommandText = $"{packageName}.{produceName}".ToUpperInvariant();
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.BindByName = true;

                    if (lisParam.Count > 0)
                        cmd.Parameters.AddRange(lisParam.ToArray());

                    var executeTimer = Stopwatch.StartNew();
                    kq = cmd.ExecuteNonQuery();
                    executeTimer.Stop();
                    executeMilliseconds = executeTimer.ElapsedMilliseconds;

                    foreach (var item in lisParam)
                    {
                        if (item.Direction == ParameterDirection.Output
                            || item.Direction == ParameterDirection.InputOutput
                            || item.Direction == ParameterDirection.ReturnValue)
                        {
                            try
                            {
                                kq = item.Value == null ? null : item.Value.ToString();
                                break;
                            }
                            catch { }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                Trace.TraceError(
                    "[ApiExtension] {0}.{1} failed after {2} ms: {3}",
                    packageName,
                    produceName,
                    totalTimer.ElapsedMilliseconds,
                    ex);
            }
            finally
            {
                totalTimer.Stop();
                LastApiExtensionTiming = string.Format(
                    "metadata={0} ms; procedure={1} ms; providerTotal={2} ms; params={3}",
                    metadataMilliseconds,
                    executeMilliseconds,
                    totalTimer.ElapsedMilliseconds,
                    parameterCount);
                Trace.TraceInformation(
                    "[ApiExtension] {0}.{1} {2}",
                    packageName,
                    produceName,
                    LastApiExtensionTiming);
            }

            return kq;
        }

        private List<OracleParameter> GetOracleParameterApiExtension(string packageName, string produceName, object obj)
        {
            var lis = new List<OracleParameter>();
            ApiExtensionArgumentDefinition[] definitions =
                GetApiExtensionArgumentDefinitions(packageName, produceName);

            foreach (ApiExtensionArgumentDefinition definition in definitions)
            {
                var item = new OracleParameter
                {
                    ParameterName = definition.Name,
                    Direction = definition.Direction,
                    OracleDbType = definition.OracleDbType
                };

                if (definition.Size > 0)
                    item.Size = definition.Size;

                lis.Add(item);
            }

            for (int i = 0; i < lis.Count; i++)
            {
                if (lis[i].Direction != ParameterDirection.Input
                    && lis[i].Direction != ParameterDirection.InputOutput)
                    continue;

                object value = GetValueFromObjectDynamic(lis[i].ParameterName.ToUpperInvariant(), obj);
                lis[i].Value = NormalizeApiExtensionParameterValue(value);
            }

            return lis;
        }

        private static object NormalizeApiExtensionParameterValue(object value)
        {
            // JSON scalar tokens must be unwrapped before binding to Oracle.
            // In particular, a JValue containing null is not a CLR null.
            JValue jsonValue = value as JValue;
            if (jsonValue != null)
                value = jsonValue.Value;

            return value ?? DBNull.Value;
        }

        private ApiExtensionArgumentDefinition[] GetApiExtensionArgumentDefinitions(
            string packageName,
            string produceName)
        {
            string normalizedPackageName = (packageName ?? string.Empty).Trim().ToUpperInvariant();
            string normalizedProduceName = (produceName ?? string.Empty).Trim().ToUpperInvariant();
            string cacheKey = normalizedPackageName + "." + normalizedProduceName;

            ApiExtensionArgumentDefinition[] cachedDefinitions;
            if (ApiExtensionArgumentCache.TryGetValue(cacheKey, out cachedDefinitions))
                return cachedDefinitions;

            var definitions = new List<ApiExtensionArgumentDefinition>();

            using (OracleConnection cnn = new OracleConnection(_cnnOracle))
            using (OracleCommand cmd = cnn.CreateCommand())
            {
                cnn.Open();
                cmd.CommandText = @"
                    SELECT argument_name, data_type, in_out, position
                    FROM all_arguments
                    WHERE package_name = :package_name
                      AND object_name = :object_name
                      AND owner = 'ATFM'
                    ORDER BY position";
                cmd.CommandType = CommandType.Text;
                cmd.BindByName = true;
                cmd.Parameters.Add("package_name", OracleDbType.Varchar2).Value = normalizedPackageName;
                cmd.Parameters.Add("object_name", OracleDbType.Varchar2).Value = normalizedProduceName;

                using (OracleDataReader reader = cmd.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        string argumentName = reader["ARGUMENT_NAME"].ToString();
                        string dataType = reader["DATA_TYPE"].ToString();
                        string inOut = reader["IN_OUT"].ToString();

                        if (string.IsNullOrWhiteSpace(argumentName))
                            continue;

                        ParameterDirection direction;
                        switch (inOut.ToUpperInvariant())
                        {
                            case "OUT":
                                direction = ParameterDirection.Output;
                                break;
                            case "IN/OUT":
                                direction = ParameterDirection.InputOutput;
                                break;
                            default:
                                direction = ParameterDirection.Input;
                                break;
                        }

                        definitions.Add(new ApiExtensionArgumentDefinition
                        {
                            Name = argumentName,
                            Direction = direction,
                            OracleDbType = ConvertOracleDbType(dataType),
                            Size = dataType.IndexOf("VARCHAR", StringComparison.OrdinalIgnoreCase) >= 0
                                ? 4000
                                : 0
                        });
                    }
                }
            }

            ApiExtensionArgumentDefinition[] loadedDefinitions = definitions.ToArray();
            if (loadedDefinitions.Length > 0)
                ApiExtensionArgumentCache.TryAdd(cacheKey, loadedDefinitions);

            return loadedDefinitions;
        }
        private object GetValueFromObjectDynamic(string nameProp, object obj)
        {
            try
            {
                dynamic o = obj;
                return o[nameProp];
            }
            catch
            {
                return null;
            }
        }
        public DataSet ExecuteDataseForApiExtension(string packageName, string produceName, object obj)
        {
            Oracle.DataAccess.Client.OracleCommand cmd = new Oracle.DataAccess.Client.OracleCommand();
            OracleConnection cnn = new OracleConnection(_cnnOracle);
            DataSet ds = new DataSet();
            try
            {
                cmd.Connection = cnn;
                cmd.Connection.Open();
                cmd.CommandText = $"{ packageName}.{produceName}".ToUpper();
                cmd.CommandType = CommandType.StoredProcedure;
                List<OracleParameter> lisParam = GetOracleParameterApiExtension(packageName, produceName, obj);
                if (lisParam.Count > 0)
                    cmd.Parameters.AddRange(lisParam.ToArray());
                //cmd.ExecuteReader();
                OracleDataAdapter oda = new OracleDataAdapter(cmd);
                oda.Fill(ds);
                cmd.Connection.Close();
                return ds;
            }
            catch (Exception ex) { cmd.Connection.Close(); return ds; }
        }
        #endregion

    }

}
