param()

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$pageSource = Get-Content -LiteralPath (Join-Path $repoRoot 'prjApplication\Permission\ListPermissionNo.aspx.cs') -Raw
$markup = Get-Content -LiteralPath (Join-Path $repoRoot 'prjApplication\Permission\ListPermissionNo.aspx') -Raw
$rules = [regex]::Match($pageSource, '(?s)#region Permission schedule expiry\s*(.*?)#endregion')
if (-not $rules.Success) { throw 'Permission schedule expiry rules were not found.' }
if ($rules.Value -match 'PERMDATE|VALIDHOURS') { throw 'Expiry must not depend on permit date or valid hours.' }
if ($markup -notmatch 'IsPermissionExpired\(Eval\("PERM_ID"\)\)') { throw 'The list must check expiry by PERM_ID.' }
if ([regex]::Matches($pageSource, 'LoadScheduleEndDates\(t\);').Count -ne 2) {
    throw 'Both initial loading and callback loading must fetch schedule dates.'
}

# Compile the actual rule methods from the page; no Oracle connection or test data writes.
$testSource = @"
using System;
using System.Collections.Generic;
using System.Globalization;

public class PermissionNoExpiryTests
{
$($rules.Groups[1].Value)

    private readonly List<string> passed = new List<string>();

    private void Check(bool condition, string name)
    {
        if (!condition) throw new Exception("FAILED: " + name);
        passed.Add(name);
    }

    public static string[] Run()
    {
        var test = new PermissionNoExpiryTests();
        DateTime today = DateTime.Today;
        string yesterday = today.AddDays(-1).ToString("dd/MM/yyyy");
        string tomorrow = today.AddDays(1).ToString("dd/MM/yyyy");

        test.Check(!test.IsPermissionExpired(1), "No details: not red");
        test.Check(!test.IsPermissionExpired(DBNull.Value), "Missing permit ID: not red");
        test.IncludeScheduleEndDate(1, yesterday, DBNull.Value);
        test.Check(test.IsPermissionExpired(1), "Last flight before today: red");
        test.IncludeScheduleEndDate(2, today.ToString("dd/MM/yyyy"), DBNull.Value);
        test.Check(!test.IsPermissionExpired(2), "Last flight today: not red");
        test.IncludeScheduleEndDate(3, tomorrow, DBNull.Value);
        test.Check(!test.IsPermissionExpired(3), "Last flight in future: not red");

        test.IncludeScheduleEndDate(4, yesterday, DBNull.Value);
        test.IncludeScheduleEndDate(4, tomorrow, DBNull.Value);
        test.IncludeScheduleEndDate(4, yesterday, DBNull.Value);
        test.Check(!test.IsPermissionExpired(4), "Use latest date across every detail");
        test.IncludeScheduleEndDate(5, tomorrow + "," + yesterday, DBNull.Value);
        test.Check(!test.IsPermissionExpired(5), "Unsorted comma-separated dates: use latest");
        test.IncludeScheduleEndDate(6, yesterday + "," + today.AddDays(-2).ToString("d/M/yyyy"), DBNull.Value);
        test.Check(test.IsPermissionExpired(6), "Every listed flight in past: red");

        test.IncludeScheduleEndDate(7, DBNull.Value, today.AddDays(-1));
        test.Check(test.IsPermissionExpired(7), "Blank DAYSFLIGHT: fallback to MAX_DATE");
        test.IncludeScheduleEndDate(8, tomorrow, today.AddDays(-3));
        test.Check(!test.IsPermissionExpired(8), "DAYSFLIGHT overrides stale MAX_DATE");
        test.IncludeScheduleEndDate(9, yesterday, today.AddDays(10));
        test.Check(test.IsPermissionExpired(9), "Parsed DAYSFLIGHT remains authoritative");
        test.IncludeScheduleEndDate(10, DBNull.Value, DBNull.Value);
        test.Check(!test.IsPermissionExpired(10), "Missing schedule: not red");
        test.IncludeScheduleEndDate(11, yesterday + ",not-a-date", DBNull.Value);
        test.Check(!test.IsPermissionExpired(11), "Partly invalid schedule: not red");
        test.IncludeScheduleEndDate(12, "bad", DBNull.Value);
        test.IncludeScheduleEndDate(12, yesterday, DBNull.Value);
        test.Check(!test.IsPermissionExpired(12), "Unknown detail remains unknown after valid detail");
        test.IncludeScheduleEndDate(13, yesterday, DBNull.Value);
        test.IncludeScheduleEndDate(13, "bad", DBNull.Value);
        test.Check(!test.IsPermissionExpired(13), "Unknown detail after valid detail: not red");

        CultureInfo savedCulture = CultureInfo.CurrentCulture;
        try
        {
            foreach (string locale in new[] { "en-US", "vi-VN" })
            {
                CultureInfo.CurrentCulture = CultureInfo.GetCultureInfo(locale);
                DateTime parsed;
                test.Check(TryParseScheduleDate("02/11/2026", out parsed)
                    && parsed == new DateTime(2026, 11, 2), "Day-first parsing in " + locale);
                test.Check(TryParseScheduleDate("2/11/2026", out parsed)
                    && parsed == new DateTime(2026, 11, 2), "Single-digit day in " + locale);
                test.Check(TryParseScheduleDate("13-NOV-2026", out parsed)
                    && parsed == new DateTime(2026, 11, 13), "Legacy English month in " + locale);
                test.Check(TryParseScheduleDate("2026-11-13", out parsed)
                    && parsed == new DateTime(2026, 11, 13), "ISO date in " + locale);
                test.Check(TryParseScheduleDate("13/11/31", out parsed)
                    && parsed == new DateTime(today.Year / 100 * 100 + 31, 11, 13), "Two-digit year in " + locale);
                test.Check(!TryParseScheduleDate("31/02/2026", out parsed), "Invalid date in " + locale);
            }
        }
        finally { CultureInfo.CurrentCulture = savedCulture; }

        test._scheduleEndDates.Clear();
        test.Check(!test.IsPermissionExpired(1), "Reload clears cached dates");
        return test.passed.ToArray();
    }
}
"@
Add-Type -TypeDefinition $testSource -Language CSharp
$results = [PermissionNoExpiryTests]::Run()
$results | ForEach-Object { Write-Output ('PASS: ' + $_) }
Write-Output ('Passed {0} permission expiry checks plus page wiring checks.' -f $results.Count)
