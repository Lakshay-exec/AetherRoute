param([string]$OutputFileName = 'AetherRoute_V7.exe')

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$outputPath = Join-Path $root $OutputFileName
if ([IO.Path]::GetFileName($OutputFileName) -ne $OutputFileName) {
    throw 'OutputFileName must be a file name in the project folder.'
}
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$automation = Join-Path $env:WINDIR 'Microsoft.Net\assembly\GAC_MSIL\System.Management.Automation\v4.0_3.0.0.0__31bf3856ad364e35\System.Management.Automation.dll'
$required = @(
    $compiler,
    $automation,
    (Join-Path $root 'AetherRouteHost.cs'),
    (Join-Path $root 'AetherGlass.cs'),
    (Join-Path $root 'AetherTransparentRelay.cs'),
    (Join-Path $root 'AetherRoute_V7.ps1'),
    (Join-Path $root 'domains.txt'),
    (Join-Path $root 'direct-domains.txt'),
    (Join-Path $root 'render-only-domains.txt'),
    (Join-Path $root 'cloudflare-only-domains.txt'),
    (Join-Path $root 'logo.ico'),
    (Join-Path $root 'app.manifest'),
    (Join-Path $root 'assets\render\render-service.png'),
    (Join-Path $root 'assets\render\render-env.png'),
    (Join-Path $root 'assets\render\render-health.png'),
    (Join-Path $root 'assets\render\render-compute.png')
)
foreach ($path in $required) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required build file is missing: $path"
    }
}

$arguments = @(
    '/nologo',
    '/target:winexe',
    '/platform:x64',
    '/optimize+',
    "/win32icon:$root\logo.ico",
    "/win32manifest:$root\app.manifest",
    "/resource:$root\AetherRoute_V7.ps1,AetherRoute_V7.ps1",
    "/resource:$root\assets\render\render-service.png,render-service.png",
    "/resource:$root\assets\render\render-env.png,render-env.png",
    "/resource:$root\assets\render\render-health.png,render-health.png",
    "/resource:$root\assets\render\render-compute.png,render-compute.png",
    "/reference:$automation",
    '/reference:System.Windows.Forms.dll',
    "/out:$outputPath",
    (Join-Path $root 'AetherRouteHost.cs'),
    (Join-Path $root 'AetherGlass.cs'),
    (Join-Path $root 'AetherTransparentRelay.cs')
)

Push-Location $root
try {
    & $compiler @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "C# compilation failed with exit code $LASTEXITCODE."
    }
} finally {
    Pop-Location
}

Write-Host "Built $outputPath"
