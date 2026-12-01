using System;
using System.Collections.Generic;

namespace QLB.Info
{
    public class AdsbPerformanceLogs : Dictionary<string, object>
    {
        public AdsbPerformanceLogs()
            : base(StringComparer.OrdinalIgnoreCase)
        {
        }
    }
}
