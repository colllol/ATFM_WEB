using System;
using System.Collections.Generic;
using System.Data;
using System.Reflection;
using System.Runtime.Serialization;
using Newtonsoft.Json.Linq;
using Oracle.DataAccess.Client;
using QLB.BusinessLogic;

internal static class ApiExtensionParameterTests
{
    private static int assertions;
    private static int fixtureNumber;
    private static readonly BindingFlags PrivateInstance = BindingFlags.Instance | BindingFlags.NonPublic;

    private sealed class Argument
    {
        public string Name;
        public OracleDbType Type;
        public ParameterDirection Direction;

        public Argument(string name, OracleDbType type, ParameterDirection direction)
        {
            Name = name;
            Type = type;
            Direction = direction;
        }
    }

    private static void Check(bool condition, string message)
    {
        assertions++;
        if (!condition) throw new Exception("FAIL: " + message);
    }

    // Use the real provider's metadata cache to test the full binding method,
    // without opening Oracle, reading configuration, or changing database data.
    private static List<OracleParameter> Bind(object payload, params Argument[] arguments)
    {
        Type providerType = typeof(oDataProvider);
        Type argumentType = providerType.GetNestedType("ApiExtensionArgumentDefinition", BindingFlags.NonPublic);
        Array definitions = Array.CreateInstance(argumentType, arguments.Length);
        for (int i = 0; i < arguments.Length; i++)
        {
            object definition = Activator.CreateInstance(argumentType, true);
            argumentType.GetProperty("Name").SetValue(definition, arguments[i].Name, null);
            argumentType.GetProperty("OracleDbType").SetValue(definition, arguments[i].Type, null);
            argumentType.GetProperty("Direction").SetValue(definition, arguments[i].Direction, null);
            argumentType.GetProperty("Size").SetValue(definition,
                arguments[i].Type == OracleDbType.Varchar2 ? 4000 : 0, null);
            definitions.SetValue(definition, i);
        }

        string procedure = "PARAMETER_TEST_" + (++fixtureNumber);
        object cache = providerType.GetField("ApiExtensionArgumentCache",
            BindingFlags.Static | BindingFlags.NonPublic).GetValue(null);
        bool added = (bool)cache.GetType().GetMethod("TryAdd").Invoke(cache,
            new object[] { "A_TEST_SEARCH." + procedure, definitions });
        Check(added, "test metadata was cached");

        object provider = FormatterServices.GetUninitializedObject(providerType);
        try
        {
            return (List<OracleParameter>)providerType.GetMethod(
                "GetOracleParameterApiExtension", PrivateInstance).Invoke(provider,
                    new object[] { "A_TEST_SEARCH", procedure, payload });
        }
        catch (TargetInvocationException ex)
        {
            throw ex.InnerException ?? ex;
        }
    }

    private static Argument Input(string name, OracleDbType type)
    {
        return new Argument(name, type, ParameterDirection.Input);
    }

    private static List<OracleParameter> BindId(object value)
    {
        return Bind(new JObject(new JProperty("P_PERM_ID", value)),
            Input("P_PERM_ID", OracleDbType.Int64));
    }

    private static void TestSearchPayload()
    {
        JObject payload = JObject.Parse(@"{
            'P_MODE':'SEARCH','P_FROM_PERMISSION_DATE':'2026-11-19',
            'P_TO_PERMISSION_DATE':'2026-11-19','P_FROM_TIME':'','P_TO_TIME':'',
            'P_FROM_AIRP':'','P_TO_AIRP':'','P_VIA':'','P_REMARK':'',
            'P_SOURCE_TYPE':'','P_PERM_ID':null,'P_PERMNBR':'','P_AUTHOR':'',
            'P_PTYPE':'','P_FTYPE':'','P_NUMBER':'','P_VERSION':'',
            'P_MASTER_DATE':'','P_OPER':''}");
        var arguments = new List<Argument>();
        foreach (JProperty property in payload.Properties())
            arguments.Add(Input(property.Name,
                property.Name == "P_PERM_ID" ? OracleDbType.Int64 : OracleDbType.Varchar2));
        arguments.Add(new Argument("P_OUT_CURSOR", OracleDbType.RefCursor, ParameterDirection.Output));

        List<OracleParameter> parameters = Bind(payload, arguments.ToArray());
        Check(parameters.Count == 20, "19 IN parameters and 1 OUT cursor");
        for (int i = 0; i < 19; i++)
        {
            Check(parameters[i].ParameterName == arguments[i].Name, "parameter order/name preserved " + i);
            Check(!(parameters[i].Value is JToken), "no JSON scalar remains bound " + i);
            Check(parameters[i].Direction == ParameterDirection.Input, "IN direction preserved " + i);
            Check(parameters[i].OracleDbType == arguments[i].Type, "Oracle type preserved " + i);
            if (parameters[i].ParameterName == "P_PERM_ID")
                Check(Object.ReferenceEquals(parameters[i].Value, DBNull.Value), "reported null ID binds as SQL NULL");
            else
            {
                Check(parameters[i].Value is string, "text binds as CLR string " + i);
                Check((string)parameters[i].Value == (string)payload[parameters[i].ParameterName],
                    "text value unchanged " + i);
                Check(parameters[i].Size == 4000, "text size unchanged " + i);
            }
        }
        Check(parameters[19].Direction == ParameterDirection.Output, "cursor is OUT");
        Check(parameters[19].OracleDbType == OracleDbType.RefCursor, "cursor type preserved");
        Check(parameters[19].Value == null, "cursor has no input value");
        Check(payload["P_PERM_ID"].Type == JTokenType.Null, "request payload is not mutated");
    }

    private static void TestScalarValues()
    {
        Check(Object.ReferenceEquals(BindId(null)[0].Value, DBNull.Value), "JSON null ID becomes DBNull");
        Check(Object.ReferenceEquals(BindId(JValue.CreateUndefined())[0].Value, DBNull.Value), "undefined becomes DBNull");
        Check(Convert.ToInt64(BindId(0L)[0].Value) == 0L, "zero is not changed to null");
        Check(Convert.ToInt64(BindId(234651L)[0].Value) == 234651L, "real DETAIL ID is preserved");
        Check(Convert.ToInt64(BindId(Int64.MaxValue)[0].Value) == Int64.MaxValue, "Int64 precision is preserved");

        JObject values = new JObject(
            new JProperty("P_EMPTY", ""), new JProperty("P_SPACES", "  AB  "),
            new JProperty("P_NULL", null), new JProperty("P_BOOLEAN", false),
            new JProperty("P_DECIMAL", 123.45m),
            new JProperty("P_DATE", new DateTime(2026, 11, 19, 10, 15, 0)));
        List<OracleParameter> p = Bind(values,
            Input("P_EMPTY", OracleDbType.Varchar2), Input("P_SPACES", OracleDbType.Varchar2),
            Input("P_NULL", OracleDbType.Varchar2), Input("P_BOOLEAN", OracleDbType.Boolean),
            Input("P_DECIMAL", OracleDbType.Decimal), Input("P_DATE", OracleDbType.Date),
            Input("P_MISSING", OracleDbType.Int64));
        Check((string)p[0].Value == "", "empty text remains empty text");
        Check((string)p[1].Value == "  AB  ", "whitespace is not trimmed");
        Check(Object.ReferenceEquals(p[2].Value, DBNull.Value), "null text becomes DBNull");
        Check(p[3].Value is bool && !(bool)p[3].Value, "false remains a CLR boolean");
        Check(p[4].Value is decimal && (decimal)p[4].Value == 123.45m, "decimal value is preserved");
        Check(p[5].Value is DateTime && (DateTime)p[5].Value == new DateTime(2026, 11, 19, 10, 15, 0),
            "date value is preserved without string conversion");
        Check(Object.ReferenceEquals(p[6].Value, DBNull.Value), "missing input binds as SQL NULL");
    }

    private static void TestDirectionsAndClrValues()
    {
        List<OracleParameter> p = Bind(JObject.Parse(
            "{'P_INOUT':null,'P_OUT_CURSOR':'ignored','P_OUT_NUMBER':999,'RETURN_VALUE':999}"),
            new Argument("P_INOUT", OracleDbType.Int64, ParameterDirection.InputOutput),
            new Argument("P_OUT_CURSOR", OracleDbType.RefCursor, ParameterDirection.Output),
            new Argument("P_OUT_NUMBER", OracleDbType.Int64, ParameterDirection.Output),
            new Argument("RETURN_VALUE", OracleDbType.Int64, ParameterDirection.ReturnValue));
        Check(Object.ReferenceEquals(p[0].Value, DBNull.Value), "IN OUT null is normalized");
        Check(p[0].Direction == ParameterDirection.InputOutput, "IN OUT direction preserved");
        Check(p[1].Value == null && p[2].Value == null && p[3].Value == null,
            "OUT/return values cannot be overwritten by request JSON");
        Check(p[1].Direction == ParameterDirection.Output && p[3].Direction == ParameterDirection.ReturnValue,
            "OUT/return directions preserved");
        List<OracleParameter> populated = Bind(JObject.Parse("{'P_INOUT':234651}"),
            new Argument("P_INOUT", OracleDbType.Int64, ParameterDirection.InputOutput));
        Check(Convert.ToInt64(populated[0].Value) == 234651, "IN OUT real number is preserved");

        var native = new Dictionary<string, object>
        {
            { "P_NULL", null }, { "P_DBNULL", DBNull.Value },
            { "P_NUMBER", 234651L }, { "P_TEXT", "NO" }, { "P_BINARY", new byte[] { 1, 2, 3 } }
        };
        p = Bind(native, Input("P_NULL", OracleDbType.Int64), Input("P_DBNULL", OracleDbType.Int64),
            Input("P_NUMBER", OracleDbType.Int64), Input("P_TEXT", OracleDbType.Varchar2),
            Input("P_BINARY", OracleDbType.Raw));
        Check(Object.ReferenceEquals(p[0].Value, DBNull.Value), "CLR null becomes DBNull");
        Check(Object.ReferenceEquals(p[1].Value, DBNull.Value), "existing DBNull is preserved");
        Check(Object.ReferenceEquals(p[2].Value, native["P_NUMBER"]), "native number is not re-converted");
        Check(Object.ReferenceEquals(p[3].Value, native["P_TEXT"]), "native text is not re-converted");
        Check(Object.ReferenceEquals(p[4].Value, native["P_BINARY"]), "native binary is preserved");

        p = Bind(null, Input("P_ID", OracleDbType.Int64),
            new Argument("P_OUT_CURSOR", OracleDbType.RefCursor, ParameterDirection.Output));
        Check(Object.ReferenceEquals(p[0].Value, DBNull.Value), "null object input becomes SQL NULL");
        Check(p[1].Value == null, "null object does not assign the OUT cursor");
    }

    public static int Main()
    {
        try
        {
            TestSearchPayload();
            TestScalarValues();
            TestDirectionsAndClrValues();
            Console.WriteLine("PASS: " + assertions + " API parameter assertions; no database connection or writes.");
            return 0;
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine(ex);
            return 1;
        }
    }
}
