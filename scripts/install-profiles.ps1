# Backs up current Loupedeck70 (MX Creative Keypad) configuration, installs staged profiles
# + .lp5 backups, validates integrity, and cleanly reloads LogiPluginService via LogiBridge.
param(
    [Parameter(Mandatory=$true)][string]$StageDir,
    [string]$ExportsRoot = (Join-Path $env:USERPROFILE 'Downloads\MXCreativeAgentDeck')
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\LogiBridge.ps1')

$LogiAppsDir = Join-Path $env:LOCALAPPDATA 'Logi\LogiPluginService\Applications\Loupedeck70'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupDir = Join-Path $ExportsRoot "backup-$Stamp"

Write-Host "==> 1. Backing up existing Loupedeck70 profiles to $BackupDir"
New-Item -ItemType Directory -Force -Path $BackupDir, (Join-Path $ExportsRoot 'profiles') | Out-Null
if (Test-Path $LogiAppsDir) {
    Copy-Item -Recurse -Force -Path (Join-Path $LogiAppsDir '*') -Destination $BackupDir
    Write-Host "  backed up  $LogiAppsDir"
}

Write-Host "==> 2. Copying .lp5 profile exports to $ExportsRoot\profiles"
Copy-Item -Force -Path (Join-Path $StageDir 'lp5\*.lp5') -Destination (Join-Path $ExportsRoot 'profiles')

Write-Host "==> 3. Stopping LogiPluginService safely (preserving logioptionsplus_agent)"
if (Stop-LogiPluginServiceSafe) {
    Write-Host "  stopped    LogiPluginService"
}

Write-Host "==> 4. Installing profiles into $LogiAppsDir"
New-Item -ItemType Directory -Force -Path $LogiAppsDir | Out-Null
$StagedApps = Get-ChildItem (Join-Path $StageDir 'Applications') -Directory
foreach ($appDir in $StagedApps) {
    $dest = Join-Path $LogiAppsDir $appDir.Name
    if ($appDir.Name -eq '@_defaultwin') {
        $srcProfilesRoot = Join-Path $appDir.FullName 'Profiles'
        $srcProf = (Get-ChildItem $srcProfilesRoot -Directory | Select-Object -First 1).FullName
        $dstProfilesRoot = Join-Path $dest 'Profiles'
        $existingDstProf = if (Test-Path $dstProfilesRoot) {
            (Get-ChildItem $dstProfilesRoot -Directory | Select-Object -First 1).FullName
        } else { $null }
        $dstProf = if ($existingDstProf) { $existingDstProf } else { Join-Path $dstProfilesRoot (Split-Path -Leaf $srcProf) }

        # Keep existing Default Profile GUID if the user's machine has a different GUID
        $targetGuid = Split-Path -Leaf $dstProf
        $srcGuid = Split-Path -Leaf $srcProf
        New-Item -ItemType Directory -Force -Path $dstProf, (Join-Path $dstProf 'ActionIcons'), (Join-Path $dstProf 'ActionImages'), (Join-Path $dstProf 'metadata') | Out-Null
        $profRaw = Read-Utf8Text (Join-Path $srcProf 'ProfileInfo.json')
        if ($targetGuid -ne $srcGuid) {
            $profRaw = $profRaw.Replace($srcGuid, $targetGuid)
        }
        Write-Utf8Text -Path (Join-Path $dstProf 'ProfileInfo.json') -Content $profRaw
        Copy-Item -Force (Join-Path $srcProf 'ActionIcons\*') (Join-Path $dstProf 'ActionIcons')
        Copy-Item -Force (Join-Path $srcProf 'ActionImages\*') (Join-Path $dstProf 'ActionImages')
        Write-Host "  updated    @_defaultwin (Profile: $targetGuid)"
    } else {
        if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
        Copy-Item -Recurse -Force $appDir.FullName $dest
        Write-Host "  installed  $($appDir.Name)"
    }
}

Write-Host "==> 5. Verifying deployed profile integrity"
$integrity = @(Test-ProfileDirectoryIntegrity -LoupedeckDir $LogiAppsDir)
$broken = @($integrity | Where-Object { -not $_.Healthy })
if ($broken.Count -gt 0) {
    throw "Profile integrity check failed for: $(($broken | ForEach-Object { $_.App }) -join ', ')"
}
Write-Host "  verified   $($integrity.Count) profile(s) OK (valid JSON, 0 mojibake, 0 empty images)"

Write-Host "==> 6. Waiting for logioptionsplus_agent to respawn LogiPluginService"
$ready = Wait-LogiPluginServiceReady -TimeoutSeconds 12
if ($ready.Ready) {
    Write-Host "  ready      $($ready.Message)"
} else {
    Write-Host "  note       $($ready.Message)" -ForegroundColor Yellow
}

Write-Host "==> Done! Installed applications in Loupedeck70:"
Get-ChildItem $LogiAppsDir -Directory | Select-Object -ExpandProperty Name
