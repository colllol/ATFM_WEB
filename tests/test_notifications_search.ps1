param()
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$compiler = Get-ChildItem "${env:ProgramFiles(x86)}\Microsoft Visual Studio\*\*\MSBuild\Current\Bin\Roslyn\csc.exe" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not $compiler) { throw 'A Roslyn C# compiler is required for the current notification handler.' }
function Dependency([string[]] $paths) {
    foreach ($path in $paths) {
        $resolved = Join-Path $root $path
        if (Test-Path -LiteralPath $resolved) { return $resolved }
    }
    throw ('Missing dependency: ' + ($paths -join ', '))
}
$json = Dependency @('packages\Newtonsoft.Json.10.0.3\lib\net45\Newtonsoft.Json.dll','prjApplication\bin\Newtonsoft.Json.dll')
$info = Dependency @('prjInfo\bin\Debug\prjInfo.dll','prjApplication\bin\prjInfo.dll')
$oracle = Dependency @('packages\Oracle.ManagedDataAccess.12.2.1100\lib\net40\Oracle.ManagedDataAccess.dll','prjApplication\bin\Oracle.ManagedDataAccess.dll')
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$build = Join-Path $tempRoot ('atfm-notifications-search-' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $build
try {
    foreach ($file in @($json,$info,$oracle)) { Copy-Item -LiteralPath $file -Destination $build }
    $exe = Join-Path $build 'NotificationsSearchTests.exe'
    $args = @('/nologo','/codepage:65001','/target:exe',('/out:'+$exe),'/reference:System.dll','/reference:System.Core.dll',
        '/reference:System.Data.dll','/reference:System.Configuration.dll','/reference:System.Web.dll','/reference:System.Xml.dll',
        ('/reference:'+$json),('/reference:'+$info),('/reference:'+$oracle),
        (Join-Path $root 'prjApplication\Handlers\Notification.ashx.cs'),(Join-Path $PSScriptRoot 'test_notifications_search.cs'))
    & $compiler @args
    if ($LASTEXITCODE -ne 0) { throw 'Notification handler compilation failed.' }
    & $exe
    if ($LASTEXITCODE -ne 0) { throw 'Notification handler search tests failed.' }
} finally {
    $resolved = [IO.Path]::GetFullPath($build)
    if (-not $resolved.StartsWith($tempRoot.TrimEnd('\')+'\atfm-notifications-search-', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Refusing to remove a path outside the test temporary directory.'
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
