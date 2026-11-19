param()

$ErrorActionPreference = 'Stop'
$testRepoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path

function Resolve-TestDependency([string[]] $Candidates) {
    foreach ($candidate in $Candidates) {
        $dependency = Join-Path $testRepoRoot $candidate
        if (Test-Path -LiteralPath $dependency) { return $dependency }
    }
    throw ('Missing test dependency: ' + ($Candidates -join ', '))
}

$testCompiler = Resolve-TestDependency @('packages\Microsoft.Net.Compilers.1.0.0\tools\csc.exe', 'QLB.API\bin\roslyn\csc.exe')
$testNewtonsoft = Resolve-TestDependency @('packages\Newtonsoft.Json.9.0.1\lib\net45\Newtonsoft.Json.dll', 'QLB.API\bin\Newtonsoft.Json.dll')
$testOracle = Resolve-TestDependency @('ODAC121024Xcopy_x64\odp.net4\odp.net\bin\4\Oracle.DataAccess.dll', 'QLB.API\bin\Oracle.DataAccess.dll')
$testTempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$testBuildDirectory = Join-Path $testTempRoot ('atfm-api-parameter-tests-' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $testBuildDirectory
$testExitCode = 1
try {
    Copy-Item -LiteralPath $testNewtonsoft -Destination $testBuildDirectory
    Copy-Item -LiteralPath $testOracle -Destination $testBuildDirectory
    $testExecutable = Join-Path $testBuildDirectory 'ApiExtensionParameterTests.exe'
    $testCompilerArgs = @(
        '/nologo', '/target:exe', '/platform:x64', '/optimize+', '/define:TRACE',
        ('/out:' + $testExecutable),
        '/reference:System.dll', '/reference:System.Core.dll', '/reference:System.Data.dll',
        '/reference:System.Configuration.dll', '/reference:Microsoft.CSharp.dll',
        ('/reference:' + $testNewtonsoft), ('/reference:' + $testOracle),
        (Join-Path $testRepoRoot 'QLB.BusinessLogic\DataProvido\oDataProvider.cs'),
        (Join-Path $PSScriptRoot 'test_api_extension_parameters.cs')
    )
    & $testCompiler @testCompilerArgs
    if ($LASTEXITCODE -ne 0) { throw 'API parameter test compilation failed.' }
    & $testExecutable
    $testExitCode = $LASTEXITCODE
}
finally {
    $testResolvedBuild = [IO.Path]::GetFullPath($testBuildDirectory)
    $testExpectedPrefix = $testTempRoot.TrimEnd('\') + '\atfm-api-parameter-tests-'
    if (-not $testResolvedBuild.StartsWith($testExpectedPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Refusing to remove a build path outside the test temporary directory.'
    }
    Remove-Item -LiteralPath $testResolvedBuild -Recurse -Force
}
exit $testExitCode
