# Run with Windows PowerShell 5.1 (.NET Framework), not pwsh 7.
# Memory-only WebForms fixture. Does not build or write the application DLL.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Web
Add-Type -ReferencedAssemblies System.Web -TypeDefinition @'
using System;
using System.Reflection;
using System.Web.UI;
public class LogAuthFixture : Page {
    public int AuthCalls, LegacyCalls;
    protected override void OnLoad(EventArgs e) { AuthCalls++; base.OnLoad(e); }
    public void TestLoad() {
        typeof(TemplateControl).GetMethod("HookUpAutomaticHandlers", BindingFlags.Instance | BindingFlags.NonPublic).Invoke(this, null);
        OnLoad(EventArgs.Empty);
    }
}
public class LegacyLogFixture : LogAuthFixture {
    protected void Page_Load(object sender, EventArgs e) { LegacyCalls++; }
}
public class NoAutoLogFixture : LegacyLogFixture {
    protected override bool SupportAutoEvents { get { return false; } }
}
public class AutoLogFixture : LegacyLogFixture {
    protected override bool SupportAutoEvents { get { return true; } }
}
'@
$off = New-Object NoAutoLogFixture
$off.TestLoad()
$on = New-Object AutoLogFixture
$on.TestLoad()
if ($off.AuthCalls -ne 1 -or $off.LegacyCalls -ne 0 -or $on.AuthCalls -ne 1 -or $on.LegacyCalls -ne 1) {
    throw 'WebForms lifecycle mismatch'
}
'PASS WebForms: AutoEventWireup=false skips legacy Page_Load; base OnLoad still executes. Control case=true runs both.'
