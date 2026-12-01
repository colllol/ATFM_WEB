using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Globalization;
using System.Linq;
using Oracle.DataAccess.Client;
using QLB.Info;

namespace QLB.BusinessLogic
{
    public class FlightAnalyticsDAL
    {
        public ChartReportResponse GetDashboard(FlightAnalyticsRequest request)
        {
            return new ChartReportResponse { Status = GetStatus(request), Overview = GetOverview(request), Trend = GetTrend(request) };
        }

        public FlightStatusRateResponse GetStatus(FlightAnalyticsRequest request)
        {
            DateTime from, to; Validate(request, out from, out to);
            bool live = request.CurrentDay || (from.Date == DateTime.Today && to.Date == DateTime.Today);
            var rows = Load(from, to, Filter(request.Oper), Filter(request.Airport), live, "LD");
            return new FlightStatusRateResponse { Source = live ? "T_DAY_FLIGHTS_GOINGON" : "T_FINISHED_FLIGHTS", Total = rows.Count, Finished = rows.Count(x => x.Status == "FINISHED"), Cancel = rows.Count(x => x.Status == "CANCEL"), Delay = rows.Count(x => x.Status.StartsWith("DELAY", StringComparison.Ordinal)), Wait = rows.Count(x => x.Status == "WAIT"), Flights = rows };
        }

        public List<string> GetOperators(FlightAnalyticsRequest request)
        {
            DateTime from, to; Validate(request, out from, out to); var result = new List<string>();
            const string sql = @"SELECT OPER_ID FROM (SELECT UPPER(TRIM(OPER_ID)) OPER_ID FROM T_DAY_FLIGHTS_GOINGON WHERE PERMTYPE='LD' AND OPER_ID IS NOT NULL AND FLIGHTDATE>=:fromDate AND FLIGHTDATE<:toDate UNION SELECT UPPER(TRIM(OPER_ID)) FROM T_FINISHED_FLIGHTS WHERE ISACCEPTED=1 AND PERMTYPE='LD' AND OPER_ID IS NOT NULL AND FLIGHTDATE>=:fromDate AND FLIGHTDATE<:toDate) ORDER BY OPER_ID";
            using (var c = Connection()) using (var cmd = new OracleCommand(sql, c)) { cmd.BindByName = true; cmd.Parameters.Add("fromDate", OracleDbType.Date).Value = from; cmd.Parameters.Add("toDate", OracleDbType.Date).Value = to.AddDays(1); c.Open(); using (var r = cmd.ExecuteReader()) while (r.Read()) result.Add(Convert.ToString(r[0])); }
            return result;
        }

        public FlightOperationOverviewResponse GetOverview(FlightAnalyticsRequest request)
        {
            DateTime from, to; Validate(request, out from, out to); bool live = request.CurrentDay || (from.Date == DateTime.Today && to.Date == DateTime.Today);
            var rows = Load(from, to, null, Filter(request.Airport), live, "LD").Where(Completed).ToList();
            var airports = AirportRows(rows);
            int totalDepartures = airports.Sum(x => x.Departures);
            int totalArrivals = airports.Sum(x => x.Arrivals);
            int duplicates = Math.Max(0, totalDepartures + totalArrivals - rows.Count);
            return new FlightOperationOverviewResponse { Source=live ? "T_DAY_FLIGHTS_GOINGON" : "T_FINISHED_FLIGHTS", Total=rows.Count + duplicates, Finished=rows.Count(x=>x.Status=="FINISHED"), Delay=rows.Count(x=>x.Status.StartsWith("DELAY")), DuplicateMovements=duplicates, AirportCount=airports.Count, TotalDepartures=totalDepartures, TotalArrivals=totalArrivals, Airports=airports, Flights=rows };
        }

        public FlightTrendResponse GetTrend(FlightAnalyticsRequest request)
        {
            DateTime from, to; Validate(request, out from, out to);
            string mode = String.Equals(request.Period, "month", StringComparison.OrdinalIgnoreCase) ? "month" : "day";
            if (mode == "day" && (to - from).TotalDays > 366) throw new ArgumentException("Ch??? ????? theo ng??y h??? tr??? t???i ??a 367 ng??y.");
            int yearsBack = Math.Max(1, Math.Min(5, request.YearsBack <= 0 ? 1 : request.YearsBack));
            string oper = Filter(request.Oper), airport = Filter(request.Airport);
            bool live = request.CurrentDay || (from.Date == DateTime.Today && to.Date == DateTime.Today);
            var current = Load(from, to, oper, airport, live, "LD").Where(Completed).ToList();
            var labels = new List<string>(); var currentValues = new List<int>();
            DateTime cursor = mode == "month" ? new DateTime(from.Year, from.Month, 1) : from.Date;
            DateTime end = mode == "month" ? new DateTime(to.Year, to.Month, 1) : to.Date;
            while (cursor <= end) { labels.Add(mode == "month" ? cursor.ToString("MM/yyyy") : cursor.ToString("dd/MM")); cursor = mode == "month" ? cursor.AddMonths(1) : cursor.AddDays(1); }
            var currentGroups = current.GroupBy(x => Bucket(DateTime.ParseExact(x.FlightDate, "yyyy-MM-dd", CultureInfo.InvariantCulture), mode)).ToDictionary(x => x.Key, x => x.Count());
            cursor = mode == "month" ? new DateTime(from.Year, from.Month, 1) : from.Date;
            while (cursor <= end) { int count; currentValues.Add(currentGroups.TryGetValue(Bucket(cursor, mode), out count) ? count : 0); cursor = mode == "month" ? cursor.AddMonths(1) : cursor.AddDays(1); }
            var periods = new List<ComparisonPeriod>();
            for (int years = 1; years <= yearsBack; years++)
            {
                DateTime periodFrom = from.AddYears(-years), periodTo = to.AddYears(-years);
                var rows = Load(periodFrom, periodTo, oper, airport, false, "LD").Where(Completed).ToList();
                var groups = rows.GroupBy(x => Bucket(DateTime.ParseExact(x.FlightDate, "yyyy-MM-dd", CultureInfo.InvariantCulture), mode)).ToDictionary(x => x.Key, x => x.Count());
                var values = new List<int>(); DateTime bucket = mode == "month" ? new DateTime(periodFrom.Year, periodFrom.Month, 1) : periodFrom.Date;
                for (int i = 0; i < labels.Count; i++) { int count; values.Add(groups.TryGetValue(Bucket(bucket, mode), out count) ? count : 0); bucket = mode == "month" ? bucket.AddMonths(1) : bucket.AddDays(1); }
                periods.Add(new ComparisonPeriod { Year = from.Year - years, From = periodFrom.ToString("dd/MM/yyyy"), To = periodTo.ToString("dd/MM/yyyy"), Total = rows.Count, Average = labels.Count == 0 ? 0 : Math.Round(rows.Count / (double)labels.Count, 1), Values = values });
            }
            var previous = Load(from.AddYears(-1), to.AddYears(-1), oper, airport, false, "LD").Where(Completed).ToList();
            int difference = current.Count - previous.Count;
            return new FlightTrendResponse { Source = live ? "T_DAY_FLIGHTS_GOINGON" : "T_FINISHED_FLIGHTS", Period = mode, CurrentFrom = from.ToString("dd/MM/yyyy"), CurrentTo = to.ToString("dd/MM/yyyy"), PreviousFrom = from.AddYears(-1).ToString("dd/MM/yyyy"), PreviousTo = to.AddYears(-1).ToString("dd/MM/yyyy"), CurrentTotal = current.Count, PreviousTotal = previous.Count, CurrentFinished = current.Count(x => x.Status == "FINISHED"), CurrentDelay = current.Count(x => x.Status.StartsWith("DELAY")), Difference = difference, ChangePercent = previous.Count == 0 ? (current.Count == 0 ? 0 : 100) : Math.Round(difference * 100.0 / previous.Count, 1), Labels = labels, Current = currentValues, ComparisonPeriods = periods };
        }

        public CivilFlightSummaryResponse GetCivil(FlightAnalyticsRequest request)
        {
            DateTime from,to; Validate(request,out from,out to); var rows=Load(from,to,Filter(request.Oper),Filter(request.Airport),request.CurrentDay,"LD"); int finished=rows.Count(x=>x.Status=="FINISHED"), delay=rows.Count(x=>x.Status.StartsWith("DELAY"));
            // “Nội địa” dùng cùng quy tắc nghiệp vụ hiện hữu: cả hai đầu rỗng hoặc mang mã ICAO Việt Nam VV*.
            Func<FlightAnalyticsRow,bool> domestic=x=>(String.IsNullOrWhiteSpace(x.FromAirp)||x.FromAirp.StartsWith("VV"))&&(String.IsNullOrWhiteSpace(x.ToAirp)||x.ToAirp.StartsWith("VV"));
            return new CivilFlightSummaryResponse { Source=request.CurrentDay?"T_DAY_FLIGHTS_GOINGON":"T_FINISHED_FLIGHTS",Total=rows.Count,Domestic=rows.Count(domestic),International=rows.Count(x=>!domestic(x)),Finished=finished,Delay=delay,Cancel=rows.Count(x=>x.Status=="CANCEL"),Wait=rows.Count(x=>x.Status=="WAIT"),OnTimePercent=finished+delay==0?0:Math.Round(finished*100.0/(finished+delay),1),Airports=AirportRows(rows.Where(Completed).ToList()),Flights=rows };
        }

        public MilitaryFlightResponse GetMilitary(FlightAnalyticsRequest request)
        {
            DateTime from,to; Validate(request,out from,out to);
            var allRows=LoadMilitaryReport(from,to);
            string airport=Filter(request.Airport), purpose=Filter(request.Purpose);
            var rows=allRows.Where(x=>(airport==null||x.FromAirp==airport||x.ToAirp==airport)&&(purpose==null||String.Equals(x.Purpose,purpose,StringComparison.OrdinalIgnoreCase))).ToList();
            var airports=allRows.SelectMany(x=>new[]{x.FromAirp,x.ToAirp}).Where(x=>!String.IsNullOrWhiteSpace(x)).Distinct(StringComparer.OrdinalIgnoreCase).OrderBy(x=>x).ToList();
            var purposes=allRows.Select(x=>x.Purpose).Where(x=>!String.IsNullOrWhiteSpace(x)).Distinct(StringComparer.OrdinalIgnoreCase).OrderBy(x=>x).ToList();
            return new MilitaryFlightResponse { Source="T_FINISHFLIGHTS_MILITARY",Total=rows.Count,Airports=airports,Purposes=purposes,Flights=rows };
        }

        private static List<MilitaryFlightRow> LoadMilitaryReport(DateTime from, DateTime to)
        {
            const string sql=@"SELECT P_TYPE,FROM_AIRP,TO_AIRP,ETD,ETA,ATD,ATA,PURPOSE,FLIGHTDATE
FROM T_FINISHFLIGHTS_MILITARY
WHERE FLIGHTDATE>=:fromDate AND FLIGHTDATE<:toDate
ORDER BY FLIGHTDATE,P_TYPE,FROM_AIRP,TO_AIRP";
            var rows=new List<MilitaryFlightRow>();
            using(var connection=Connection()) using(var command=new OracleCommand(sql,connection))
            {
                command.BindByName=true;
                command.CommandTimeout=120;
                command.Parameters.Add("fromDate",OracleDbType.Date).Value=from.Date;
                command.Parameters.Add("toDate",OracleDbType.Date).Value=to.Date.AddDays(1);
                connection.Open();
                using(var reader=command.ExecuteReader())
                {
                    while(reader.Read()) rows.Add(new MilitaryFlightRow {
                        PType=ReaderCell(reader,"P_TYPE"),FromAirp=ReaderCell(reader,"FROM_AIRP").ToUpperInvariant(),ToAirp=ReaderCell(reader,"TO_AIRP").ToUpperInvariant(),
                        Etd=ReaderCell(reader,"ETD"),Eta=ReaderCell(reader,"ETA"),Atd=ReaderCell(reader,"ATD"),Ata=ReaderCell(reader,"ATA"),Purpose=ReaderCell(reader,"PURPOSE"),
                        FlightDate=reader["FLIGHTDATE"]==DBNull.Value?String.Empty:Convert.ToDateTime(reader["FLIGHTDATE"]).ToString("yyyy-MM-dd")
                    });
                }
            }
            return rows;
        }

        private static string ReaderCell(OracleDataReader reader,string column){return reader[column]==DBNull.Value?String.Empty:Convert.ToString(reader[column]).Trim();}

        private static string Cell(DataRow row, string column)
        {
            return row.Table.Columns.Contains(column) && row[column] != DBNull.Value ? Convert.ToString(row[column]).Trim() : String.Empty;
        }

        private static bool TryDate(DataRow row, string column, out DateTime value)
        {
            value = DateTime.MinValue;
            if (!row.Table.Columns.Contains(column) || row[column] == DBNull.Value) return false;
            if (row[column] is DateTime) { value = (DateTime)row[column]; return true; }
            return DateTime.TryParse(Convert.ToString(row[column]), CultureInfo.InvariantCulture, DateTimeStyles.None, out value)
                || DateTime.TryParse(Convert.ToString(row[column]), new CultureInfo("vi-VN"), DateTimeStyles.None, out value);
        }

        private static List<FlightAnalyticsRow> Load(DateTime from,DateTime to,string oper,string airport,bool current,string permType)
        {
            var list=new List<FlightAnalyticsRow>(); string sql=BuildStatusSql(current);
            using(var c=Connection()) using(var cmd=new OracleCommand(sql,c)){cmd.BindByName=true;cmd.CommandTimeout=120;cmd.Parameters.Add("fromDate",OracleDbType.Date).Value=from;cmd.Parameters.Add("toDate",OracleDbType.Date).Value=to.AddDays(1);cmd.Parameters.Add("oper",OracleDbType.Varchar2).Value=(object)oper??DBNull.Value;cmd.Parameters.Add("airport",OracleDbType.Varchar2).Value=(object)airport??DBNull.Value;cmd.Parameters.Add("permType",OracleDbType.Varchar2).Value=permType;c.Open();using(var r=cmd.ExecuteReader())while(r.Read())list.Add(new FlightAnalyticsRow{Callsign=S(r,"FLIGHTNBR"),Oper=S(r,"OPER_ID"),Registration=S(r,"REGISTRATION"),PermType=S(r,"PERMTYPE"),FromAirp=S(r,"FROM_AIRP"),ToAirp=S(r,"TO_AIRP"),AtdDay=S(r,"ATDDAY"),AtaDay=S(r,"ATADAY"),EobtDay=S(r,"EOBTDAY"),Status=S(r,"FLIGHT_STATE"),FlightDate=Convert.ToDateTime(r["FLIGHTDATE"]).ToString("yyyy-MM-dd")});} return list;
        }

        // Shared/public so other report DALs can reuse the exact status classification contract.
        public static string BuildStatusSql(bool current)
        {
            string auxiliary = current ? String.Empty : BuildHistoricalFplCtes();
            string fromClause = current ? "T_DAY_FLIGHTS_GOINGON f" : @"T_FINISHED_FLIGHTS f
                    LEFT JOIN historical_fpl day_fpl ON day_fpl.finished_rowid=ROWIDTOCHAR(f.ROWID) AND day_fpl.match_order=1";
            string planned = current
                ? BuildEobtFallbackSql("f.EOBTDATE", "f.EOBT", "NULL")
                : BuildEobtFallbackSql("day_fpl.EOBTDATE", "day_fpl.EOBT", "NULL");
            string plannedTimestamp = BuildFlightTimestampSql("planned_raw");
            string actualTimestamp = BuildFlightTimestampSql("actual_departure_raw");
            return @"WITH " + auxiliary + @"source_rows AS (
 SELECT f.*," + planned + @" planned_raw,NULLIF(TRIM(f.ATD),'') actual_departure_raw,
 CASE WHEN (NULLIF(TRIM(f.FROM_AIRP),'') IS NULL OR UPPER(TRIM(f.FROM_AIRP)) LIKE 'VV%') AND (NULLIF(TRIM(f.TO_AIRP),'') IS NULL OR UPPER(TRIM(f.TO_AIRP)) LIKE 'VV%') THEN 1 ELSE 0 END domestic,
 CASE WHEN NULLIF(TRIM(f.FROM_AIRP),'') IS NOT NULL THEN 1 ELSE 0 END has_from,
 CASE WHEN NULLIF(TRIM(f.TO_AIRP),'') IS NOT NULL THEN 1 ELSE 0 END has_to,
 CASE WHEN NULLIF(TRIM(f.ATD),'') IS NOT NULL THEN 1 ELSE 0 END has_atd,
 CASE WHEN NULLIF(TRIM(f.ATA),'') IS NOT NULL THEN 1 ELSE 0 END has_ata,
 CASE WHEN NULLIF(TRIM(f.FROM_AIRP),'') IS NOT NULL AND UPPER(TRIM(f.FROM_AIRP)) LIKE 'VV%' THEN 1 ELSE 0 END departing_vietnam,
 CASE WHEN NULLIF(TRIM(f.FROM_AIRP),'') IS NOT NULL AND UPPER(TRIM(f.FROM_AIRP)) NOT LIKE 'VV%' THEN 1 ELSE 0 END foreign_from,
 CASE WHEN NULLIF(TRIM(f.TO_AIRP),'') IS NOT NULL AND UPPER(TRIM(f.TO_AIRP)) NOT LIKE 'VV%' THEN 1 ELSE 0 END foreign_to
 FROM " + fromClause + @" WHERE " + (current ? "1=1" : "f.ISACCEPTED=1") + @" AND f.PERMTYPE=:permType AND f.OPER_ID IS NOT NULL AND f.FLIGHTDATE>=:fromDate AND f.FLIGHTDATE<:toDate
 AND (:oper IS NULL OR UPPER(TRIM(f.OPER_ID))=:oper) AND (:airport IS NULL OR UPPER(TRIM(f.FROM_AIRP))=:airport OR UPPER(TRIM(f.TO_AIRP))=:airport)
), parsed_rows AS (SELECT s.*," + plannedTimestamp + @" planned_timestamp," + actualTimestamp + @" actual_departure_timestamp FROM source_rows s),
metric_rows AS (SELECT p.*,CASE WHEN planned_timestamp IS NOT NULL AND actual_departure_timestamp IS NOT NULL AND actual_departure_timestamp>=planned_timestamp-(6/24) AND actual_departure_timestamp<=planned_timestamp+1 THEN ROUND((actual_departure_timestamp-planned_timestamp)*1440) END delay_minutes FROM parsed_rows p)
SELECT FLIGHTDATE,FLIGHTNBR,OPER_ID,REGISTRATION,PERMTYPE,FROM_AIRP,TO_AIRP,NULLIF(TRIM(ATD),'') ATDDAY,NULLIF(TRIM(ATA),'') ATADAY,planned_raw EOBTDAY,
 CASE WHEN departing_vietnam=1 AND has_to=1 AND has_atd=1 AND delay_minutes>=60 THEN 'DELAY_60_PLUS'
 WHEN departing_vietnam=1 AND has_to=1 AND has_atd=1 AND delay_minutes>=30 THEN 'DELAY_30_59'
 WHEN departing_vietnam=1 AND has_to=1 AND has_atd=1 AND delay_minutes>=15 THEN 'DELAY_15_29'
 WHEN (domestic=1 AND has_from=1 AND has_to=1 AND has_atd=1 AND has_ata=1) OR (domestic=0 AND ((foreign_from=1 AND has_to=1 AND has_ata=1) OR (foreign_to=1 AND has_from=1 AND has_atd=1))) THEN 'FINISHED'
 WHEN domestic=0 AND ((foreign_to=1 AND (has_from=0 OR has_atd=0)) OR (foreign_from=1 AND (has_to=0 OR has_ata=0))) THEN 'CANCEL'
 WHEN " + (current ? "1" : "0") + @"=1 AND domestic=1 AND departing_vietnam=1 AND has_to=1 AND planned_timestamp IS NOT NULL AND has_atd=0 THEN 'WAIT'
 WHEN domestic=1 AND (has_from=0 OR has_to=0 OR has_atd=0 OR has_ata=0) THEN 'CANCEL' ELSE 'CANCEL' END FLIGHT_STATE
FROM metric_rows ORDER BY FLIGHTDATE,FLIGHTNBR";
        }

        private static string BuildFlightTimestampSql(string expression)
        {
            string value = "TRIM(" + expression + ")";
            return @"CASE WHEN REGEXP_LIKE(" + value + @",'^(0[1-9]|[12][0-9]|3[01])([01][0-9]|2[0-3])[0-5][0-9]$') THEN
 CASE WHEN SUBSTR(" + value + @",1,2)=TO_CHAR(FLIGHTDATE,'DD') THEN TRUNC(FLIGHTDATE) WHEN SUBSTR(" + value + @",1,2)=TO_CHAR(FLIGHTDATE+1,'DD') THEN TRUNC(FLIGHTDATE)+1 WHEN SUBSTR(" + value + @",1,2)=TO_CHAR(FLIGHTDATE-1,'DD') THEN TRUNC(FLIGHTDATE)-1 END
 +TO_NUMBER(SUBSTR(" + value + @",3,2))/24+TO_NUMBER(SUBSTR(" + value + @",5,2))/1440
 WHEN REGEXP_LIKE(" + value + @",'^([01][0-9]|2[0-3])[0-5][0-9]$') THEN TRUNC(FLIGHTDATE)+TO_NUMBER(SUBSTR(" + value + @",1,2))/24+TO_NUMBER(SUBSTR(" + value + @",3,2))/1440 END";
        }

        private static string BuildEobtFallbackSql(string dateExpression, string timeExpression, string fallback)
        {
            return @"CASE WHEN REGEXP_LIKE(TRIM(" + dateExpression + @"),'^(0[1-9]|[12][0-9]|3[01])([01][0-9]|2[0-3])[0-5][0-9]$') THEN TRIM(" + dateExpression + @")
 WHEN REGEXP_LIKE(TRIM(" + timeExpression + @"),'^((0[1-9]|[12][0-9]|3[01]))?([01][0-9]|2[0-3])[0-5][0-9]$') THEN TRIM(" + timeExpression + @") ELSE " + fallback + " END";
        }

        private static string BuildHistoricalFplCtes()
        {
            return @"historical_fpl_source AS (
 SELECT 1 source_priority,FLIGHT_ID,FLIGHTDATE,FLIGHTNBR,REGISTRATION,FROM_AIRP,TO_AIRP,EOBTDATE,EOBT FROM T_DAY_FLIGHTS_GOINGON WHERE FLIGHTDATE>=TRUNC(:fromDate) AND FLIGHTDATE<TRUNC(:toDate)
 UNION ALL SELECT 2,FLIGHT_ID,FLIGHTDATE,FLIGHTNBR,REGISTRATION,FROM_AIRP,TO_AIRP,EOBTDATE,EOBT FROM T_DAY_FLIGHTS_GOINGON032024 WHERE FLIGHTDATE>=TRUNC(:fromDate) AND FLIGHTDATE<TRUNC(:toDate)
 UNION ALL SELECT 3,FLIGHT_ID,FLIGHTDATE,FLIGHTNBR,REGISTRATION,FROM_AIRP,TO_AIRP,EOBTDATE,EOBT FROM T_T_DAY_FLIGHTS_GOINGON WHERE FLIGHTDATE>=TRUNC(:fromDate) AND FLIGHTDATE<TRUNC(:toDate)
), historical_fpl_candidates AS (
 SELECT ROWIDTOCHAR(f.ROWID) finished_rowid,d.EOBTDATE,d.EOBT,d.source_priority,d.FLIGHT_ID source_flight_id,
 CASE WHEN UPPER(TRIM(d.FLIGHTNBR))=UPPER(TRIM(f.FLIGHTNBR)) AND NVL(UPPER(TRIM(d.FROM_AIRP)),'#')=NVL(UPPER(TRIM(f.FROM_AIRP)),'#') AND NVL(UPPER(TRIM(d.TO_AIRP)),'#')=NVL(UPPER(TRIM(f.TO_AIRP)),'#') THEN 0 WHEN UPPER(TRIM(d.FLIGHTNBR))=UPPER(TRIM(f.FLIGHTNBR)) THEN 1 WHEN NVL(UPPER(TRIM(d.FROM_AIRP)),'#')=NVL(UPPER(TRIM(f.FROM_AIRP)),'#') AND NVL(UPPER(TRIM(d.TO_AIRP)),'#')=NVL(UPPER(TRIM(f.TO_AIRP)),'#') THEN 2 ELSE 3 END match_rank
 FROM T_FINISHED_FLIGHTS f JOIN historical_fpl_source d ON d.FLIGHTDATE>=TRUNC(f.FLIGHTDATE) AND d.FLIGHTDATE<TRUNC(f.FLIGHTDATE)+1 AND UPPER(TRIM(d.REGISTRATION))=UPPER(TRIM(f.REGISTRATION))
 WHERE f.ISACCEPTED=1 AND f.PERMTYPE=:permType AND f.OPER_ID IS NOT NULL AND f.REGISTRATION IS NOT NULL AND f.FLIGHTDATE>=:fromDate AND f.FLIGHTDATE<:toDate
 AND (:oper IS NULL OR UPPER(TRIM(f.OPER_ID))=:oper) AND (:airport IS NULL OR UPPER(TRIM(f.FROM_AIRP))=:airport OR UPPER(TRIM(f.TO_AIRP))=:airport)
 AND COALESCE(TRIM(d.EOBTDATE),TRIM(d.EOBT)) IS NOT NULL AND (d.FLIGHT_ID=f.FLIGHT_ID OR UPPER(TRIM(d.FLIGHTNBR))=UPPER(TRIM(f.FLIGHTNBR)) OR (NVL(UPPER(TRIM(d.FROM_AIRP)),'#')=NVL(UPPER(TRIM(f.FROM_AIRP)),'#') AND NVL(UPPER(TRIM(d.TO_AIRP)),'#')=NVL(UPPER(TRIM(f.TO_AIRP)),'#')))
), historical_fpl AS (SELECT c.*,ROW_NUMBER() OVER(PARTITION BY c.finished_rowid ORDER BY c.match_rank,CASE WHEN REGEXP_LIKE(TRIM(c.EOBTDATE),'^(0[1-9]|[12][0-9]|3[01])([01][0-9]|2[0-3])[0-5][0-9]$') THEN 0 ELSE 1 END,c.source_priority,c.source_flight_id) match_order FROM historical_fpl_candidates c), ";
        }
        private static List<AirportTrafficRow> AirportRows(List<FlightAnalyticsRow> rows){return rows.SelectMany(x=>new[]{new{Code=x.FromAirp,D=1,A=0},new{Code=x.ToAirp,D=0,A=1}}).Where(x=>!String.IsNullOrEmpty(x.Code)&&x.Code.StartsWith("VV")).GroupBy(x=>x.Code).Select(g=>new AirportTrafficRow{Code=g.Key,Departures=g.Sum(x=>x.D),Arrivals=g.Sum(x=>x.A),Total=g.Count()}).OrderByDescending(x=>x.Total).ThenBy(x=>x.Code).ToList();}
        private static bool Completed(FlightAnalyticsRow x){return x.Status=="FINISHED"||x.Status.StartsWith("DELAY",StringComparison.Ordinal);}
        private static string Bucket(DateTime d,string mode){return mode=="month"?d.ToString("yyyy-MM"):d.ToString("yyyy-MM-dd");}
        private static string S(OracleDataReader r,string n){return Convert.ToString(r[n]).Trim();}
        private static string Filter(string s){s=(s??"").Trim().ToUpperInvariant();return s.Length==0||s=="ALL"?null:s;}
        private static void Validate(FlightAnalyticsRequest r,out DateTime from,out DateTime to){if(r==null||!DateTime.TryParseExact(r.FromDate,"yyyy-MM-dd",CultureInfo.InvariantCulture,DateTimeStyles.None,out from)||!DateTime.TryParseExact(r.ToDate,"yyyy-MM-dd",CultureInfo.InvariantCulture,DateTimeStyles.None,out to))throw new ArgumentException("Ngày lọc không hợp lệ.");if(from>to)throw new ArgumentException("Từ ngày không được lớn hơn đến ngày.");}
        private static OracleConnection Connection(){string value=ConfigurationManager.AppSettings["ConnectDB"];if(String.IsNullOrWhiteSpace(value))throw new ConfigurationErrorsException("Thiếu cấu hình AppSettings ConnectDB.");return new OracleConnection(value);}
    }
}
