# One-command Windows installer for MX Creative Agent Deck (retamal.xyz v3 theme):
# 1. Compiles & installs customized AgentPad (.lplug4) if .NET 10 SDK is available (or skips with -SkipAgentPadBuild)
# 2. Downloads official high-res logos for apps, agents, and WoW web tools
# 3. Builds all Loupedeck70 (Logitech MX Creative Keypad) profiles + .lp5 exports
# 4. Backs up current Logi Options+ profiles, installs the new deck, and restarts LogiPluginService
# 5. Wires live AgentPad hooks for Cursor & OpenCode (+ MCP registration)
param(
    [switch]$SkipAgentPadBuild,
    [switch]$SkipLogos,
    [switch]$SkipHooks,
    [switch]$SkipMcp,
    [switch]$BuildOnly,
    [string]$HomepageAssetsDir = '',
    [string]$BackupIconsDir = ''
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$LogosDir = Join-Path $RepoRoot '.cache\logos'
$StageDir = Join-Path $RepoRoot 'stage'

if (-not $SkipAgentPadBuild -and (Test-Path (Join-Path $RepoRoot 'agentpad\src\AgentPadPlugin\AgentPadPlugin.csproj'))) {
    Write-Host "`n[1/5] Building retamal.xyz v3 AgentPad plugin..." -ForegroundColor Cyan
    $apArgs = @{}
    if (-not $BuildOnly) { $apArgs['InstallPlugin'] = $true }
    & (Join-Path $PSScriptRoot 'build-agentpad.ps1') @apArgs
}

if (-not $SkipLogos) {
    Write-Host "`n[2/5] Fetching official high-res logos..." -ForegroundColor Cyan
    & (Join-Path $PSScriptRoot 'fetch-logos.ps1') -OutDir $LogosDir
}

Write-Host "`n[3/5] Building MX Creative Keypad profiles & full-color icons..." -ForegroundColor Cyan
$buildArgs = @{
    StageDir    = $StageDir
    WebLogosDir = $LogosDir
}
if ($HomepageAssetsDir) { $buildArgs['HomepageAssetsDir'] = $HomepageAssetsDir }
if ($BackupIconsDir)    { $buildArgs['BackupIconsDir']    = $BackupIconsDir }
& (Join-Path $PSScriptRoot 'build-profiles.ps1') @buildArgs

if ($BuildOnly) {
    Write-Host "`nBuild-only mode complete. Output in: $StageDir" -ForegroundColor Green
    exit 0
}

Write-Host "`n[4/5] Backing up & installing into Logi Options+..." -ForegroundColor Cyan
& (Join-Path $PSScriptRoot 'install-profiles.ps1') -StageDir $StageDir

if (-not $SkipHooks) {
    Write-Host "`n[5/5] Wiring live AgentPad hooks for Cursor & OpenCode..." -ForegroundColor Cyan
    $hookArgs = @{}
    if ($SkipMcp) { $hookArgs['SkipMcp'] = $true }
    & (Join-Path $PSScriptRoot 'setup-agent-hooks.ps1') @hookArgs
}

Write-Host "`nAll done! Reopen Logi Options+ to refresh icons and restart active agents to load live hooks." -ForegroundColor Green
