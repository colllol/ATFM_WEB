using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.Linq;
using System.Web.Services;

namespace prjApplication.ReportNew
{
    public partial class FlightOperationOverview : ReportPageBase
    {
        private sealed class FlightRow
        {
            public string Callsign { get; set; }
            public string Oper { get; set; }
            public string Registration { get; set; }
            public string PermType { get; set; }
            public string FromAirp { get; set; }
            public string ToAirp { get; set; }
            public string AtdDay { get; set; }
            public string AtaDay { get; set; }
            public string EobtDay { get; set; }
            public string Status { get; set; }
            public string FlightDate { get; set; }
        }

        private sealed class AirportMetric
        {
            public string Code { get; set; }
            public int Departures { get; set; }
            public int Arrivals { get; set; }
        }

        [WebMethod]
        public static object GetData(string fromDate, string toDate, string airport)
        {
            DateTime from;
            DateTime to;
            ParseDateRange(fromDate, toDate, out from, out to);
            string selectedAirport = NormalizeAirport(airport, true);
            DateTime today = DateTime.UtcNow.AddHours(7).Date;
            bool currentDay = from == today && to == today;

            var flights = new List<FlightRow>();
            var metrics = new Dictionary<string, AirportMetric>(StringComparer.OrdinalIgnoreCase);
            int finished = 0;
            int delay = 0;
            int uniqueFlights = 0;
            int movementOverlap = 0;

            DataTable statusData;
            if (to == today && from < today)
            {
                statusData = FlightStatusRate.LoadStatus(fromDate, today.AddDays(-1).ToString("yyyy-MM-dd"), null, selectedAirport, false);
                DataTable live = FlightStatusRate.LoadStatus(today.ToString("yyyy-MM-dd"), toDate, null, selectedAirport, true);
                statusData.Merge(live);
            }
            else
                statusData = FlightStatusRate.LoadStatus(fromDate, toDate, null, selectedAirport, currentDay);
            foreach (DataRow row in statusData.Rows)
            {
                string state = Convert.ToString(row["FLIGHT_STATE"]);
                string fromAirport = NormalizeAirport(Convert.ToString(row["FROM_AIRP"]), false);
                string toAirport = NormalizeAirport(Convert.ToString(row["TO_AIRP"]), false);
                string permType = Convert.ToString(row["PERMTYPE"]).Trim();
                if (!String.Equals(permType, "LD", StringComparison.OrdinalIgnoreCase)) continue;
                bool selectedFrom = IsVietnamAirport(fromAirport) && (selectedAirport == null || fromAirport == selectedAirport);
                bool selectedTo = IsVietnamAirport(toAirport) && (selectedAirport == null || toAirport == selectedAirport);
                if (!selectedFrom && !selectedTo) continue;
                uniqueFlights++;
                if (state == "FINISHED") finished++;
                else if (IsCompletedOrDelayed(state)) delay++;
                if (selectedFrom && selectedTo)
                    movementOverlap++;
                flights.Add(new FlightRow {
                    Callsign = Convert.ToString(row["FLIGHTNBR"]),
                    Oper = Convert.ToString(row["OPER_ID"]),
                    Registration = Convert.ToString(row["REGISTRATION"]),
                    PermType = permType,
                    FromAirp = fromAirport,
                    ToAirp = toAirport,
                    AtdDay = Convert.ToString(row["ATDDAY"]),
                    AtaDay = Convert.ToString(row["ATADAY"]),
                    EobtDay = Convert.ToString(row["EOBTDAY"]),
                    FlightDate = Convert.ToDateTime(row["FLIGHTDATE"], CultureInfo.InvariantCulture).ToString("yyyy-MM-dd"),
                    Status = state
                });

                if (selectedFrom)
                    GetMetric(metrics, fromAirport).Departures++;
                if (selectedTo)
                    GetMetric(metrics, toAirport).Arrivals++;
            }

            var airportRows = metrics.Values
                .OrderByDescending(item => item.Departures + item.Arrivals)
                .ThenBy(item => item.Code)
                .Select(item => new {
                    code = item.Code,
                    departures = item.Departures,
                    arrivals = item.Arrivals,
                    total = item.Departures + item.Arrivals
                })
                .ToList();

            int totalDepartures = airportRows.Sum(item => item.departures);
            int totalArrivals = airportRows.Sum(item => item.arrivals);
            // Tong chuyen duy nhat = tong luot cat/ha tru cac chuyen co ca hai dau la san bay dang loc.
            int movementReconciledTotal = totalDepartures + totalArrivals - movementOverlap;

            return new {
                source = currentDay ? "T_DAY_FLIGHTS_GOINGON" : to == today ? "T_FINISHED_FLIGHTS + T_DAY_FLIGHTS_GOINGON" : "T_FINISHED_FLIGHTS",
                fromDate = fromDate, toDate = toDate,
                total = uniqueFlights,
                uniqueFlights = uniqueFlights,
                finished = finished,
                delay = delay,
                airportCount = airportRows.Count,
                totalDepartures = totalDepartures,
                totalArrivals = totalArrivals,
                movementReconciledTotal = movementReconciledTotal,
                movementOverlap = movementOverlap,
                airports = airportRows,
                flights = flights.Select(item => new {
                    callsign = item.Callsign,
                    oper = item.Oper,
                    registration = item.Registration,
                    permType = item.PermType,
                    fromAirp = item.FromAirp,
                    toAirp = item.ToAirp,
                    atdDay = item.AtdDay,
                    ataDay = item.AtaDay,
                    eobtDay = item.EobtDay,
                    flightDate = item.FlightDate,
                    status = item.Status
                }).ToList()
            };
        }

        private static void ParseDateRange(string fromDate, string toDate, out DateTime from, out DateTime to)
        {
            if (!DateTime.TryParseExact(fromDate, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out from) ||
                !DateTime.TryParseExact(toDate, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out to))
                throw new ArgumentException("Ngày lọc không hợp lệ.");
            if (from > to || to > DateTime.UtcNow.AddHours(7).Date)
                throw new ArgumentException("Khoảng ngày phải hợp lệ và không vượt quá ngày hiện tại.");
        }

        private static string NormalizeAirport(string value, bool allowAll)
        {
            string normalized = (value ?? String.Empty).Trim().ToUpperInvariant();
            if (allowAll && (normalized.Length == 0 || normalized == "ALL")) return null;
            return normalized;
        }

        private static bool IsVietnamAirport(string code)
        {
            return !String.IsNullOrEmpty(code) && code.StartsWith("VV", StringComparison.Ordinal);
        }

        private static bool IsCompletedOrDelayed(string state)
        {
            return state == "FINISHED" || state.StartsWith("DELAY", StringComparison.Ordinal);
        }

        private static AirportMetric GetMetric(IDictionary<string, AirportMetric> metrics, string code)
        {
            AirportMetric metric;
            if (!metrics.TryGetValue(code, out metric))
            {
                metric = new AirportMetric { Code = code };
                metrics.Add(code, metric);
            }
            return metric;
        }
    }
}
