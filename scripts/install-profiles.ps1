# Backs up current Loupedeck70 (MX Creative Keypad) configuration, installs staged profiles
# + .lp5 backups, and cleanly reloads LogiPluginService.
param(
    [Parameter(Mandatory=$true)][string]$StageDir,
    [string]$ExportsRoot = (Join-Path $env:USERPROFILE 'Downloads\MXCreativeAgentDeck')
)

$ErrorActionPreference = 'Stop'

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

Write-Host "==> 3. Stopping LogiPluginService cleanly before updating profiles"
$wasRunning = @(Get-Process -Name 'LogiPluginService' -ErrorAction SilentlyContinue)
if ($wasRunning.Count -gt 0) {
    Stop-Process -Name 'LogiPluginService' -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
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
        $profRaw = [System.IO.File]::ReadAllText((Join-Path $srcProf 'ProfileInfo.json'), [System.Text.Encoding]::UTF8)
        if ($targetGuid -ne $srcGuid) {
            $profRaw = $profRaw.Replace($srcGuid, $targetGuid)
        }
        [System.IO.File]::WriteAllText((Join-Path $dstProf 'ProfileInfo.json'), $profRaw, [System.Text.UTF8Encoding]::new($false))
        Copy-Item -Force (Join-Path $srcProf 'ActionIcons\*') (Join-Path $dstProf 'ActionIcons')
        Copy-Item -Force (Join-Path $srcProf 'ActionImages\*') (Join-Path $dstProf 'ActionImages')
        Write-Host "  updated    @_defaultwin (Profile: $targetGuid)"
    } else {
        if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
        Copy-Item -Recurse -Force $appDir.FullName $dest
        Write-Host "  installed  $($appDir.Name)"
    }
}

Write-Host "==> 5. Restarting LogiPluginService"
$svcExe = Join-Path $env:ProgramFiles 'Logi\LogiPluginService\LogiPluginService.exe'
if (Test-Path $svcExe) {
    Start-Process -FilePath $svcExe -WindowStyle Hidden
    Start-Sleep -Seconds 4
    $running = @(Get-Process -Name 'LogiPluginService' -ErrorAction SilentlyContinue)
    if ($running.Count -gt 0) {
        Write-Host "  running    LogiPluginService (PID: $($running[0].Id))"
    } else {
        Write-Host "  warning    LogiPluginService did not stay running; open Logi Options+ to launch it."
    }
} else {
    Write-Host "  note       Start Logi Options+ manually to reload profiles."
}

Write-Host "==> Done! Installed applications in Loupedeck70:"
Get-ChildItem $LogiAppsDir -Directory | Select-Object -ExpandProperty Name
