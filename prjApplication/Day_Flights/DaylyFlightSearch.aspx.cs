using System;

namespace prjApplication.Day_Flights
{
    public partial class DaylyFlightSearch : DaylyFlight
    {
        // Search-only page: accept read-only callbacks needed to load and inspect results.
        public override string GetCallbackResult()
        {
            if (String.IsNullOrWhiteSpace(_EventArgument))
                return String.Empty;

            string[] callback = _EventArgument.Split(
                new[] { "_____" },
                StringSplitOptions.RemoveEmptyEntries);

            if (callback.Length < 2)
                return String.Empty;

            switch (callback[1])
            {
                case "RenderTopBarInfo":
                case "btnSearch_Onclick":
                case "LoadGrdSourceScroll":
                case "viewPopupInfoExtension":
                case "RuntimeSoundNotification":
                case "GetMessageAlert":
                case "GetAlarmEvent":
                    return base.GetCallbackResult();
                default:
                    return String.Empty;
            }
        }
    }
}
