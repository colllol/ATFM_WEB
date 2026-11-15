using System;
using System.Collections.Generic;
using System.Configuration;
using System.Globalization;
using System.Web.Services;
using System.Web.UI;
using Oracle.ManagedDataAccess.Client;

namespace prjApplication.Permission
{
    public partial class SearchExtension : Page
    {
        public sealed class SearchRequest
        {
            public string FlightNbr { get; set; }
            public string FromAirp { get; set; }
            public string ToAirp { get; set; }
            public string Craft { get; set; }
            public string Via { get; set; }
            public string FromFlightDate { get; set; }
            public string ToFlightDate { get; set; }
            public string FromEtd { get; set; }
            public string ToEtd { get; set; }
            public string FromEta { get; set; }
            public string ToEta { get; set; }
            public string FlightType { get; set; }
            public string PermType { get; set; }
            public string Purpose { get; set; }
            public string Remark { get; set; }
            public int PageSize { get; set; }
            public int PageIndex { get; set; }
        }

        private sealed class SearchItem
        {
            public long RNUM { get; set; }
            public long RECORD_SUM { get; set; }
            public string SOURCE_TYPE { get; set; }
            public long PERM_ID { get; set; }
            public string PERMNBR_ID { get; set; }
            public string PERMDATE { get; set; }
            public string DAYLY { get; set; }
            public string VALIDDATE { get; set; }
            public string VALIDDATEPER { get; set; }
            public string FLIGHTNBR { get; set; }
            public string FROM_AIRP { get; set; }
            public string TO_AIRP { get; set; }
            public string ETD { get; set; }
            public string ETA { get; set; }
            public string PERMTYPE { get; set; }
            public string FTYPE { get; set; }
            public string OPER_ID { get; set; }
            public string PURPOSE_ID { get; set; }
            public string CRAFT { get; set; }
            public string VIA { get; set; }
            public string REMARK { get; set; }
        }

        protected void Page_Load(object sender, EventArgs e)
        {
        }

        [WebMethod]
        public static object SearchPermissions(SearchRequest request)
        {
            try
            {
                request = request ?? new SearchRequest();
                int pageSize = Math.Max(1, Math.Min(request.PageSize <= 0 ? 500 : request.PageSize, 1000));
                int pageIndex = Math.Max(0, request.PageIndex);
                int firstRow = pageIndex * pageSize + 1;
                int lastRow = firstRow + pageSize - 1;
                DateTime? fromFlightDate = ParseOptionalDate(request.FromFlightDate, "Từ ngày FLIGHT DATE");
                DateTime? toFlightDate = ParseOptionalDate(request.ToFlightDate, "Đến ngày FLIGHT DATE");
                if (fromFlightDate.HasValue && toFlightDate.HasValue
                    && fromFlightDate.Value > toFlightDate.Value)
                    throw new ArgumentException("Từ ngày FLIGHT DATE không được lớn hơn Đến ngày FLIGHT DATE.");
                bool hasFromEtd = !String.IsNullOrWhiteSpace(request.FromEtd);
                bool hasToEtd = !String.IsNullOrWhiteSpace(request.ToEtd);
                bool useEtdFilter = hasFromEtd || hasToEtd;
                TimeSpan selectedFromEtd = hasFromEtd
                    ? ParseSearchTime(request.FromEtd, "Từ giờ ETD")
                    : TimeSpan.Zero;
                TimeSpan selectedToEtd = hasToEtd
                    ? ParseSearchTime(request.ToEtd, "Đến giờ ETD")
                    : new TimeSpan(23, 59, 0);
                if (useEtdFilter && selectedFromEtd > selectedToEtd)
                    throw new ArgumentException("Từ giờ ETD không được lớn hơn Đến giờ ETD.");
                string fromEtdHhmm = selectedFromEtd.ToString(@"hhmm", CultureInfo.InvariantCulture);
                string toEtdHhmm = selectedToEtd.ToString(@"hhmm", CultureInfo.InvariantCulture);
                bool hasFromEta = !String.IsNullOrWhiteSpace(request.FromEta);
                bool hasToEta = !String.IsNullOrWhiteSpace(request.ToEta);
                bool useEtaFilter = hasFromEta || hasToEta;
                TimeSpan selectedFromEta = hasFromEta
                    ? ParseSearchTime(request.FromEta, "Từ giờ ETA")
                    : TimeSpan.Zero;
                TimeSpan selectedToEta = hasToEta
                    ? ParseSearchTime(request.ToEta, "Đến giờ ETA")
                    : new TimeSpan(23, 59, 0);
                if (useEtaFilter && selectedFromEta > selectedToEta)
                    throw new ArgumentException("Từ giờ ETA không được lớn hơn Đến giờ ETA.");
                string fromEtaHhmm = selectedFromEta.ToString(@"hhmm", CultureInfo.InvariantCulture);
                string toEtaHhmm = selectedToEta.ToString(@"hhmm", CultureInfo.InvariantCulture);
                var items = new List<SearchItem>();

                const string sql = @"
                    SELECT RNUM, RECORD_SUM, SOURCE_TYPE, PERM_ID, PERMNBR_ID, PERMDATE,
                           DAYLY, VALIDDATE, VALIDDATEPER, FLIGHTNBR,
                           FROM_AIRP, TO_AIRP, ETD, ETA, PERMTYPE, FTYPE,
                           OPER_ID, PURPOSE_ID, CRAFT, VIA, REMARK
                    FROM
                    (
                        SELECT ROW_NUMBER() OVER
                               (
                                   ORDER BY candidates.PERMDATE DESC,
                                            candidates.PERM_ID DESC,
                                            candidates.DETAIL_ID DESC
                               ) RNUM,
                               COUNT(*) OVER () RECORD_SUM,
                               candidates.SOURCE_TYPE,
                               candidates.PERM_ID,
                               candidates.PERMNBR_ID,
                               candidates.PERMDATE,
                               candidates.DAYLY,
                               candidates.VALIDDATE,
                               candidates.VALIDDATEPER,
                               candidates.FLIGHTNBR,
                               candidates.FROM_AIRP,
                               candidates.TO_AIRP,
                               candidates.ETD,
                                candidates.ETA,
                               candidates.PERMTYPE,
                               candidates.FTYPE,
                               candidates.OPER_ID,
                               candidates.PURPOSE_ID,
                               candidates.CRAFT,
                               candidates.VIA,
                               candidates.REMARK
                        FROM
                        (
                        SELECT 'SC' SOURCE_TYPE,
                               m.PERM_ID,
                               d.ID DETAIL_ID,
                               NVL(TRIM(m.PERMNBR_ID), TRIM(m.PERMNBR)) PERMNBR_ID,
                               TO_CHAR(m.PERMDATE, 'YYYY-MM-DD') PERMDATE,
                               CASE WHEN NVL(TRIM(TO_CHAR(d.DAY1)), '0') = '0' THEN '.' ELSE '1' END ||
                               CASE WHEN NVL(TRIM(TO_CHAR(d.DAY2)), '0') = '0' THEN '.' ELSE '2' END ||
                               CASE WHEN NVL(TRIM(TO_CHAR(d.DAY3)), '0') = '0' THEN '.' ELSE '3' END ||
                               CASE WHEN NVL(TRIM(TO_CHAR(d.DAY4)), '0') = '0' THEN '.' ELSE '4' END ||
                               CASE WHEN NVL(TRIM(TO_CHAR(d.DAY5)), '0') = '0' THEN '.' ELSE '5' END ||
                               CASE WHEN NVL(TRIM(TO_CHAR(d.DAY6)), '0') = '0' THEN '.' ELSE '6' END ||
                               CASE WHEN NVL(TRIM(TO_CHAR(d.DAY7)), '0') = '0' THEN '.' ELSE '7' END DAYLY,
                               NVL(TRIM(TO_CHAR(m.VALIDHOURS)), '') VALIDDATE,
                               TO_CHAR(d.BEGINDATE, 'DD-MM-YYYY') || '->' ||
                                   TO_CHAR(d.ENDDATE, 'DD-MM-YYYY') VALIDDATEPER,
                               TRIM(d.FLIGHTNBR) FLIGHTNBR,
                               TRIM(d.FROM_AIRP) FROM_AIRP,
                               TRIM(d.TO_AIRP) TO_AIRP,
                               TRIM(d.ETD) ETD,
                                TRIM(d.ETA) ETA,
                               TRIM(m.PERMTYPE) PERMTYPE,
                               TRIM(m.FLIGHTTYPE) FTYPE,
                               TRIM(m.OPER_ID) OPER_ID,
                               TRIM(d.PURPOSE_ID) PURPOSE_ID,
                               TRIM(c.MA) CRAFT,
                               TRIM(d.VIA) VIA,
                               TRIM(d.REMARK) REMARK
                        FROM T_PERMMASTER_SC m
                        JOIN T_PERMDETAIL_SC d ON d.PERM_ID = m.PERM_ID
                        LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = d.CRAFT_ID
                        WHERE (:flightNbr IS NULL OR UPPER(TRIM(d.FLIGHTNBR)) = :flightNbr)
                          AND (:fromAirp IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || :fromAirp || '%')
                          AND (:toAirp IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || :toAirp || '%')
                          AND (:craft IS NULL OR UPPER(TRIM(c.MA)) LIKE '%' || :craft || '%')
                          AND (:via IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || :via || '%')
                          AND
                          (
                              :useEtdFilter = 0
                              OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN :fromEtd AND :toEtd
                          )
                          AND
                          (
                              :useEtaFilter = 0
                              OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN :fromEta AND :toEta
                          )
                          AND (:flightType IS NULL OR UPPER(TRIM(m.FLIGHTTYPE)) = :flightType)
                          AND (:permType IS NULL OR UPPER(TRIM(m.PERMTYPE)) = :permType)
                          AND (:purpose IS NULL OR UPPER(TRIM(d.PURPOSE_ID)) = :purpose)
                          AND (:remark IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || :remark || '%')
                          AND
                          (
                              (:fromFlightDate IS NULL AND :toFlightDate IS NULL)
                              OR
                              (
                                  GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))
                                      <= LEAST(NVL(:toFlightDate, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))),
                                               TRUNC(NVL(d.ENDDATE, d.BEGINDATE)))
                                  AND
                                  (
                                      (NVL(TRIM(TO_CHAR(d.DAY1)), '0') <> '0' AND
                                       GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                                       MOD(1 - (TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                                TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                                           <= LEAST(NVL(:toFlightDate, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                                      OR (NVL(TRIM(TO_CHAR(d.DAY2)), '0') <> '0' AND
                                       GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                                       MOD(2 - (TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                                TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                                           <= LEAST(NVL(:toFlightDate, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                                      OR (NVL(TRIM(TO_CHAR(d.DAY3)), '0') <> '0' AND
                                       GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                                       MOD(3 - (TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                                TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                                           <= LEAST(NVL(:toFlightDate, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                                      OR (NVL(TRIM(TO_CHAR(d.DAY4)), '0') <> '0' AND
                                       GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                                       MOD(4 - (TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                                TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                                           <= LEAST(NVL(:toFlightDate, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                                      OR (NVL(TRIM(TO_CHAR(d.DAY5)), '0') <> '0' AND
                                       GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                                       MOD(5 - (TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                                TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                                           <= LEAST(NVL(:toFlightDate, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                                      OR (NVL(TRIM(TO_CHAR(d.DAY6)), '0') <> '0' AND
                                       GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                                       MOD(6 - (TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                                TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                                           <= LEAST(NVL(:toFlightDate, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                                      OR (NVL(TRIM(TO_CHAR(d.DAY7)), '0') <> '0' AND
                                       GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)) +
                                       MOD(7 - (TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE))) -
                                                TRUNC(GREATEST(NVL(:fromFlightDate, TRUNC(d.BEGINDATE)), TRUNC(d.BEGINDATE)), 'IW') + 1), 7)
                                           <= LEAST(NVL(:toFlightDate, TRUNC(NVL(d.ENDDATE, d.BEGINDATE))), TRUNC(NVL(d.ENDDATE, d.BEGINDATE))))
                                  )
                              )
                          )
                        UNION ALL

                        SELECT 'NO' SOURCE_TYPE,
                               m.PERM_ID,
                               d.ID DETAIL_ID,
                               NVL(TRIM(m.PERMNBR_ID), TRIM(m.PERMNBR)) PERMNBR_ID,
                               TO_CHAR(m.PERMDATE, 'YYYY-MM-DD') PERMDATE,
                               NVL(TRIM(d.DAYSFLIGHT), '') DAYLY,
                               NVL(TRIM(TO_CHAR(m.VALIDHOURS)), '') VALIDDATE,
                               CASE
                                   WHEN d.MAX_DATE IS NOT NULL THEN
                                       TO_CHAR(d.MAX_DATE, 'DD-MM-YYYY') || '->' ||
                                       TO_CHAR(d.MAX_DATE, 'DD-MM-YYYY')
                                   ELSE ''
                               END VALIDDATEPER,
                               TRIM(d.FLIGHTNBR) FLIGHTNBR,
                               TRIM(d.FROM_AIRP) FROM_AIRP,
                               TRIM(d.TO_AIRP) TO_AIRP,
                               TRIM(d.ETD) ETD,
                                TRIM(d.ETA) ETA,
                               TRIM(m.PERMTYPE) PERMTYPE,
                               TRIM(m.FLIGHTTYPE) FTYPE,
                               TRIM(m.OPER_ID) OPER_ID,
                               TRIM(d.PURPOSE_ID) PURPOSE_ID,
                               TRIM(c.MA) CRAFT,
                               TRIM(d.VIA) VIA,
                               TRIM(d.REMARK) REMARK
                        FROM T_PERMMASTER_NO m
                        JOIN T_PERMDETAIL_NO d ON d.PERM_ID = m.PERM_ID
                        LEFT JOIN M_CRAFT_TYPE c ON c.CRAFT_ID = d.CRAFT_ID
                        WHERE (:flightNbr IS NULL OR UPPER(TRIM(d.FLIGHTNBR)) = :flightNbr)
                          AND (:fromAirp IS NULL OR UPPER(TRIM(d.FROM_AIRP)) LIKE '%' || :fromAirp || '%')
                          AND (:toAirp IS NULL OR UPPER(TRIM(d.TO_AIRP)) LIKE '%' || :toAirp || '%')
                          AND (:craft IS NULL OR UPPER(TRIM(c.MA)) LIKE '%' || :craft || '%')
                          AND (:via IS NULL OR UPPER(TRIM(d.VIA)) LIKE '%' || :via || '%')
                          AND
                          (
                              :useEtdFilter = 0
                              OR LPAD(TRIM(d.ETD), 4, '0') BETWEEN :fromEtd AND :toEtd
                          )
                          AND
                          (
                              :useEtaFilter = 0
                              OR LPAD(TRIM(d.ETA), 4, '0') BETWEEN :fromEta AND :toEta
                          )
                          AND (:flightType IS NULL OR UPPER(TRIM(m.FLIGHTTYPE)) = :flightType)
                          AND (:permType IS NULL OR UPPER(TRIM(m.PERMTYPE)) = :permType)
                          AND (:purpose IS NULL OR UPPER(TRIM(d.PURPOSE_ID)) = :purpose)
                          AND (:remark IS NULL OR UPPER(TRIM(d.REMARK)) LIKE '%' || :remark || '%')
                          AND
                          (
                              (:fromFlightDate IS NULL AND :toFlightDate IS NULL)
                              OR TRUNC(NVL(d.MAX_DATE, m.PERMDATE))
                                  BETWEEN NVL(:fromFlightDate, TRUNC(NVL(d.MAX_DATE, m.PERMDATE)))
                                      AND NVL(:toFlightDate, TRUNC(NVL(d.MAX_DATE, m.PERMDATE)))
                          )
                        ) candidates
                    ) filtered
                    WHERE filtered.RNUM BETWEEN :firstRow AND :lastRow
                    ORDER BY filtered.RNUM";

                using (var connection = CreateConnection())
                using (var command = new OracleCommand(sql, connection))
                {
                    command.BindByName = true;
                    command.CommandTimeout = 60;
                    AddString(command, "flightNbr", Normalize(request.FlightNbr));
                    AddString(command, "fromAirp", Normalize(request.FromAirp));
                    AddString(command, "toAirp", Normalize(request.ToAirp));
                    AddString(command, "craft", Normalize(request.Craft));
                    AddString(command, "via", Normalize(request.Via));
                    command.Parameters.Add("useEtdFilter", OracleDbType.Int32).Value = useEtdFilter ? 1 : 0;
                    command.Parameters.Add("fromEtd", OracleDbType.Varchar2).Value = fromEtdHhmm;
                    command.Parameters.Add("toEtd", OracleDbType.Varchar2).Value = toEtdHhmm;
                    command.Parameters.Add("useEtaFilter", OracleDbType.Int32).Value = useEtaFilter ? 1 : 0;
                    command.Parameters.Add("fromEta", OracleDbType.Varchar2).Value = fromEtaHhmm;
                    command.Parameters.Add("toEta", OracleDbType.Varchar2).Value = toEtaHhmm;
                    AddString(command, "flightType", Normalize(request.FlightType));
                    AddString(command, "permType", Normalize(request.PermType));
                    AddString(command, "purpose", Normalize(request.Purpose));
                    AddString(command, "remark", Normalize(request.Remark));
                    command.Parameters.Add("fromFlightDate", OracleDbType.Date).Value =
                        fromFlightDate.HasValue ? (object)fromFlightDate.Value.Date : DBNull.Value;
                    command.Parameters.Add("toFlightDate", OracleDbType.Date).Value =
                        toFlightDate.HasValue ? (object)toFlightDate.Value.Date : DBNull.Value;
                    command.Parameters.Add("firstRow", OracleDbType.Int32).Value = firstRow;
                    command.Parameters.Add("lastRow", OracleDbType.Int32).Value = lastRow;
                    connection.Open();

                    using (var reader = command.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            items.Add(new SearchItem
                            {
                                RNUM = ReadInt64(reader, "RNUM"),
                                RECORD_SUM = ReadInt64(reader, "RECORD_SUM"),
                                SOURCE_TYPE = ReadString(reader, "SOURCE_TYPE"),
                                PERM_ID = ReadInt64(reader, "PERM_ID"),
                                PERMNBR_ID = ReadString(reader, "PERMNBR_ID"),
                                PERMDATE = ReadString(reader, "PERMDATE"),
                                DAYLY = ReadString(reader, "DAYLY"),
                                VALIDDATE = ReadString(reader, "VALIDDATE"),
                                VALIDDATEPER = ReadString(reader, "VALIDDATEPER"),
                                FLIGHTNBR = ReadString(reader, "FLIGHTNBR"),
                                FROM_AIRP = ReadString(reader, "FROM_AIRP"),
                                TO_AIRP = ReadString(reader, "TO_AIRP"),
                                ETD = ReadString(reader, "ETD"),
                                ETA = ReadString(reader, "ETA"),
                                PERMTYPE = ReadString(reader, "PERMTYPE"),
                                FTYPE = ReadString(reader, "FTYPE"),
                                OPER_ID = ReadString(reader, "OPER_ID"),
                                PURPOSE_ID = ReadString(reader, "PURPOSE_ID"),
                                CRAFT = ReadString(reader, "CRAFT"),
                                VIA = ReadString(reader, "VIA"),
                                REMARK = ReadString(reader, "REMARK")
                            });
                        }
                    }
                }

                return new
                {
                    Code = "00",
                    Message = "Success",
                    Total = items.Count == 0 ? 0L : items[0].RECORD_SUM,
                    Items = items
                };
            }
            catch (Exception ex)
            {
                Exception rootError = ex.GetBaseException();
                System.Diagnostics.Trace.TraceError("SearchExtension.SearchPermissions failed: {0}", ex);
                return new { Code = "99", Message = rootError.Message, Total = 0, Items = new SearchItem[0] };
            }
        }

        private static DateTime? ParseOptionalDate(string value, string fieldName)
        {
            if (String.IsNullOrWhiteSpace(value)) return null;

            DateTime parsed;
            string[] formats = { "dd-MM-yyyy", "dd/MM/yyyy", "yyyy-MM-dd" };
            if (!DateTime.TryParseExact(value.Trim(), formats, CultureInfo.InvariantCulture,
                DateTimeStyles.None, out parsed))
                throw new ArgumentException(fieldName + " không hợp lệ. Định dạng yêu cầu DD-MM-YYYY.");
            return parsed.Date;
        }

        private static TimeSpan ParseSearchTime(string value, string fieldName)
        {
            string normalized = (value ?? String.Empty).Trim();
            if (normalized.Length == 4 && normalized.IndexOf(':') < 0)
                normalized = normalized.Insert(2, ":");

            TimeSpan parsed;
            if (!TimeSpan.TryParseExact(normalized, @"hh\:mm", CultureInfo.InvariantCulture, out parsed)
                || parsed < TimeSpan.Zero
                || parsed >= TimeSpan.FromDays(1))
            {
                throw new ArgumentException(fieldName
                    + " không hợp lệ. Định dạng yêu cầu HH:mm từ 00:00 đến 23:59.");
            }

            return parsed;
        }

        private static string Normalize(string value)
        {
            return String.IsNullOrWhiteSpace(value) ? null : value.Trim().ToUpperInvariant();
        }

        private static void AddString(OracleCommand command, string name, string value)
        {
            command.Parameters.Add(name, OracleDbType.Varchar2).Value =
                String.IsNullOrEmpty(value) ? (object)DBNull.Value : value;
        }

        private static OracleConnection CreateConnection()
        {
            ConnectionStringSettings setting = ConfigurationManager.ConnectionStrings["SlotsOracle"];
            if (setting == null || String.IsNullOrWhiteSpace(setting.ConnectionString))
                throw new ConfigurationErrorsException("Chưa cấu hình connection string SlotsOracle.");
            return new OracleConnection(setting.ConnectionString);
        }

        private static long ReadInt64(OracleDataReader reader, string columnName)
        {
            object value = reader[columnName];
            return value == DBNull.Value ? 0L : Convert.ToInt64(value, CultureInfo.InvariantCulture);
        }

        private static string ReadString(OracleDataReader reader, string columnName)
        {
            object value = reader[columnName];
            return value == DBNull.Value ? String.Empty : Convert.ToString(value, CultureInfo.InvariantCulture);
        }
    }
}
