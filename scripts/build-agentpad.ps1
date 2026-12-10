# Builds, tests, packages, and optionally installs the customized retamal.xyz v3 AgentPad plugin.
# Outputs:
#   agentpad/dist/AgentPad.lplug4  (ready for Logi Options+)
#   agentpad/src/AgentPadPlugin/package/metadata/Icon*.png  (regenerated in Signal Pink theme)
param(
    [switch]$InstallPlugin,
    [switch]$SkipTests,
    [string]$DotnetExe = ''
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression.FileSystem

$RepoRoot = Split-Path -Parent $PSScriptRoot
$ApRoot   = Join-Path $RepoRoot 'agentpad'
$MetaDir  = Join-Path $ApRoot 'src\AgentPadPlugin\package\metadata'
$OutDir   = Join-Path $ApRoot 'bin\Release'
$DistDir  = Join-Path $ApRoot 'dist'

if (-not $DotnetExe) {
    $userDotnet = Join-Path $env:USERPROFILE '.dotnet\dotnet.exe'
    if (Test-Path $userDotnet) {
        $DotnetExe = $userDotnet
    } else {
        $cmd = Get-Command dotnet -ErrorAction SilentlyContinue
        if ($cmd) { $DotnetExe = $cmd.Source }
    }
}
if (-not $DotnetExe -or -not (Test-Path $DotnetExe)) {
    throw "dotnet SDK not found. Install .NET 10 SDK (or run dotnet-install.ps1 -Channel 10.0) and retry."
}

$env:DOTNET_ROOT = Split-Path -Parent $DotnetExe
$env:DOTNET_SKIP_FIRST_TIME_EXPERIENCE = '1'
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'

function Resize-Png([string]$srcPath, [string]$dstPath, [int]$px) {
    $src = [System.Drawing.Image]::FromFile($srcPath)
    $bmp = New-Object System.Drawing.Bitmap($px, $px, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.DrawImage($src, 0, 0, $px, $px)
    $g.Dispose(); $src.Dispose()
    $bmp.Save($dstPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$icon256 = Join-Path $MetaDir 'Icon256x256.png'
if (-not $SkipTests) {
    Write-Host "==> 1. Running AgentPad unit tests & generating retamal.xyz v3 Signal Pink icon..." -ForegroundColor Cyan
    & $DotnetExe run --project (Join-Path $ApRoot 'tests\AgentPad.Tests\AgentPad.Tests.csproj') -- icon $icon256
    if ($LASTEXITCODE -ne 0) { throw "AgentPad.Tests failed with exit code $LASTEXITCODE" }
    Resize-Png $icon256 (Join-Path $MetaDir 'Icon48x48.png') 48
    Resize-Png $icon256 (Join-Path $MetaDir 'Icon32x32.png') 32
    Resize-Png $icon256 (Join-Path $MetaDir 'Icon16x16.png') 16
}

Write-Host "==> 2. Compiling AgentPadPlugin (Release)..." -ForegroundColor Cyan
if (Test-Path $OutDir) { Remove-Item -Recurse -Force $OutDir }
& $DotnetExe build -c Release -p:SkipPluginLink=true (Join-Path $ApRoot 'src\AgentPadPlugin\AgentPadPlugin.csproj')
if ($LASTEXITCODE -ne 0) { throw "AgentPadPlugin build failed with exit code $LASTEXITCODE" }

# Clean debug symbols & extraneous files before packing
Get-ChildItem -Path (Join-Path $OutDir 'bin') -Include '*.pdb','*.xml' -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
$runtimesDir = Join-Path $OutDir 'bin\runtimes'
if (Test-Path $runtimesDir) { Remove-Item -Recurse -Force $runtimesDir }

Write-Host "==> 3. Packing AgentPad.lplug4..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
$lplug = Join-Path $DistDir 'AgentPad.lplug4'
if (Test-Path $lplug) { Remove-Item -Force $lplug }

$stagePack = Join-Path $DistDir '.pack-stage'
if (Test-Path $stagePack) { Remove-Item -Recurse -Force $stagePack }
New-Item -ItemType Directory -Force -Path $stagePack | Out-Null
Copy-Item -Recurse -Force (Join-Path $OutDir 'bin') (Join-Path $stagePack 'bin')
Copy-Item -Recurse -Force (Join-Path $OutDir 'metadata') (Join-Path $stagePack 'metadata')
[System.IO.Compression.ZipFile]::CreateFromDirectory($stagePack, $lplug)
Remove-Item -Recurse -Force $stagePack
Write-Host "  packed     $lplug ($([Math]::Round((Get-Item $lplug).Length / 1KB, 1)) KB)"

if ($InstallPlugin) {
    Write-Host "==> 4. Installing compiled AgentPad plugin into LogiPluginService..." -ForegroundColor Cyan
    $logiPlugins = Join-Path $env:LOCALAPPDATA 'Logi\LogiPluginService\Plugins'
    $destPluginDir = Join-Path $logiPlugins 'AgentPad'
    New-Item -ItemType Directory -Force -Path $destPluginDir | Out-Null

    # Remove any dev .link file so packaged plugin takes precedence cleanly
    $linkFile = Join-Path $logiPlugins 'AgentPad.link'
    if (Test-Path $linkFile) { Remove-Item -Force $linkFile -ErrorAction SilentlyContinue }

    $stamp = [Guid]::NewGuid().ToString('N').Substring(0, 8)
    Get-ChildItem -Path $destPluginDir -Recurse -Filter '*.dll' -ErrorAction SilentlyContinue | ForEach-Object {
        Move-Item -Force -LiteralPath $_.FullName -Destination ($_.FullName + ".old.$stamp") -ErrorAction SilentlyContinue
    }
    $extractStage = Join-Path $logiPlugins ".AgentPad.stage.$stamp"
    [System.IO.Compression.ZipFile]::ExtractToDirectory($lplug, $extractStage)
    Copy-Item -Recurse -Force -Path (Join-Path $extractStage '*') -Destination $destPluginDir
    Remove-Item -Recurse -Force -LiteralPath $extractStage -ErrorAction SilentlyContinue

    # Also update ~/.agentboard/bin hooks from our bundled patched scripts
    $binDir = Join-Path $env:USERPROFILE '.agentboard\bin'
    New-Item -ItemType Directory -Force -Path $binDir | Out-Null
    Copy-Item -Force (Join-Path $ApRoot 'hooks\agent-status.ps1') (Join-Path $binDir 'agent-status.ps1')
    Copy-Item -Force (Join-Path $ApRoot 'hooks\agentpad.ps1') (Join-Path $binDir 'agentpad.ps1')
    Copy-Item -Force (Join-Path $ApRoot 'hooks\agentpad.cmd') (Join-Path $binDir 'agentpad.cmd')
    Copy-Item -Force (Join-Path $ApRoot 'hooks\agentpad-mcp.py') (Join-Path $binDir 'agentpad-mcp.py')

    # Copy distributable lplug4 into Downloads\MXCreativeAgentDeck\
    $dlDir = Join-Path $env:USERPROFILE 'Downloads\MXCreativeAgentDeck'
    New-Item -ItemType Directory -Force -Path $dlDir | Out-Null
    Copy-Item -Force $lplug (Join-Path $dlDir 'AgentPad.lplug4')

    Write-Host "  installed  $destPluginDir"
    Write-Host "  exported   $(Join-Path $dlDir 'AgentPad.lplug4')"
}
