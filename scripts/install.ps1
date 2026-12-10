# One-command Windows installer for MX Creative Agent Deck:
# 1. Downloads official high-res logos for apps, agents, and WoW web tools
# 2. Builds all Loupedeck70 (Logitech MX Creative Keypad) profiles + .lp5 exports
# 3. Backs up current Logi Options+ profiles, installs the new deck, and restarts LogiPluginService
# 4. Wires live AgentPad hooks for Cursor & OpenCode (+ MCP registration)
param(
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

if (-not $SkipLogos) {
    Write-Host "`n[1/4] Fetching official high-res logos..." -ForegroundColor Cyan
    & (Join-Path $PSScriptRoot 'fetch-logos.ps1') -OutDir $LogosDir
}

Write-Host "`n[2/4] Building MX Creative Keypad profiles & full-color icons..." -ForegroundColor Cyan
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

Write-Host "`n[3/4] Backing up & installing into Logi Options+..." -ForegroundColor Cyan
& (Join-Path $PSScriptRoot 'install-profiles.ps1') -StageDir $StageDir

if (-not $SkipHooks) {
    Write-Host "`n[4/4] Wiring live AgentPad hooks for Cursor & OpenCode..." -ForegroundColor Cyan
    $hookArgs = @{}
    if ($SkipMcp) { $hookArgs['SkipMcp'] = $true }
    & (Join-Path $PSScriptRoot 'setup-agent-hooks.ps1') @hookArgs
}

Write-Host "`nAll done! Reopen Logi Options+ to refresh icons and restart active agents to load live hooks." -ForegroundColor Green
