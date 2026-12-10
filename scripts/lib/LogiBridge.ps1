# Shared MX Creative Keypad / Logi Options+ Bridge helpers (Windows PowerShell 5.1 & 7+ safe).
# Provides UTF-8 no-BOM I/O, Job-Object-safe LogiPluginService reload, profile validation,
# and structured MX Bridge diagnostics.

$script:Utf8NoBomEncoding = New-Object System.Text.UTF8Encoding($false)

function Read-Utf8Text {
    param([Parameter(Mandatory=$true)][string]$Path)
    return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
}

function Write-Utf8Text {
    param(
        [Parameter(Mandatory=$true)][string]$Path,
        [Parameter(Mandatory=$true)][string]$Content
    )
    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Content, $script:Utf8NoBomEncoding)
}

function Stop-LogiPluginServiceSafe {
    <#
    .SYNOPSIS
    Stops LogiPluginService without touching logioptionsplus_agent so the USB/HID bridge
    stays owned by Logi Options+ and auto-respawns LogiPluginService outside any CLI Job Object.
    #>
    $running = @(Get-Process -Name 'LogiPluginService', 'LogiPluginServiceExt' -ErrorAction SilentlyContinue)
    if ($running.Count -gt 0) {
        Stop-Process -Name 'LogiPluginService', 'LogiPluginServiceExt' -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
        return $true
    }
    return $false
}

function Wait-LogiPluginServiceReady {
    param([int]$TimeoutSeconds = 12)

    $agent = @(Get-Process -Name 'logioptionsplus_agent' -ErrorAction SilentlyContinue)
    if ($agent.Count -eq 0) {
        return [pscustomobject]@{
            Ready         = $false
            AgentRunning  = $false
            PluginPid     = $null
            Message       = 'logioptionsplus_agent is not running. Open Logi Options+ from the Start Menu to reconnect the keypad.'
        }
    }

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        $svc = @(Get-Process -Name 'LogiPluginService' -ErrorAction SilentlyContinue)
        if ($svc.Count -gt 0) {
            return [pscustomobject]@{
                Ready        = $true
                AgentRunning = $true
                PluginPid    = $svc[0].Id
                Message      = "LogiPluginService respawned by logioptionsplus_agent (PID: $($svc[0].Id))"
            }
        }
        Start-Sleep -Milliseconds 500
    }

    return [pscustomobject]@{
        Ready        = $false
        AgentRunning = $true
        PluginPid    = $null
        Message      = 'logioptionsplus_agent is running but did not respawn LogiPluginService in time. Reopen Logi Options+ to refresh.'
    }
}

function Test-ProfileDirectoryIntegrity {
    param(
        [string]$LoupedeckDir = (Join-Path $env:LOCALAPPDATA 'Logi\LogiPluginService\Applications\Loupedeck70')
    )

    $results = New-Object System.Collections.ArrayList
    if (-not (Test-Path $LoupedeckDir)) {
        return @()
    }

    foreach ($appDir in (Get-ChildItem $LoupedeckDir -Directory -ErrorAction SilentlyContinue)) {
        $profDir = Get-ChildItem (Join-Path $appDir.FullName 'Profiles') -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $profDir) { continue }

        $profFile = Join-Path $profDir.FullName 'ProfileInfo.json'
        $jsonOk = $false
        $mojibake = $false
        $zeroImages = 0
        $imageCount = 0

        if (Test-Path $profFile) {
            try {
                $raw = Read-Utf8Text $profFile
                $null = $raw | ConvertFrom-Json
                $jsonOk = $true
                $mojibake = $raw.Contains([char]0x00C3)
            } catch {
                $jsonOk = $false
            }
        }

        $imgDir = Join-Path $profDir.FullName 'ActionImages'
        if (Test-Path $imgDir) {
            $imgs = @(Get-ChildItem $imgDir -File -ErrorAction SilentlyContinue)
            $imageCount = $imgs.Count
            $zeroImages = @($imgs | Where-Object { $_.Length -eq 0 }).Count
        }

        [void]$results.Add([pscustomobject]@{
            App        = $appDir.Name
            ProfileId  = $profDir.Name
            JsonOk     = $jsonOk
            Mojibake   = $mojibake
            Images     = $imageCount
            ZeroImages = $zeroImages
            Healthy    = ($jsonOk -and (-not $mojibake) -and ($zeroImages -eq 0))
        })
    }

    return @($results)
}

function Get-MxBridgeReport {
    param(
        [string]$HomeDir = $env:USERPROFILE,
        [string]$LocalAppData = $env:LOCALAPPDATA
    )

    $logiBase = Join-Path $LocalAppData 'Logi\LogiPluginService'
    $agentBoard = Join-Path $HomeDir '.agentboard'

    # 1. USB HID hardware check (MX Creative Keypad = VID_046D & PID_C354)
    $usbNodes = @()
    try {
        $usbNodes = @(Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match 'VID_046D&PID_C354' })
    } catch {}
    $usbOk = @($usbNodes | Where-Object { $_.Status -eq 'OK' }).Count -gt 0

    # 2. Logi process stack
    $procNames = @('logioptionsplus_appbroker', 'logioptionsplus_agent', 'LogiPluginService', 'LogiPluginServiceExt')
    $procs = [ordered]@{}
    foreach ($pn in $procNames) {
        $found = @(Get-Process -Name $pn -ErrorAction SilentlyContinue)
        $procs[$pn] = if ($found.Count -gt 0) {
            [pscustomobject]@{
                Running = $true
                Pid     = $found[0].Id
                CpuSec  = if ($null -ne $found[0].CPU) { [math]::Round($found[0].CPU, 1) } else { 0 }
            }
        } else {
            [pscustomobject]@{ Running = $false; Pid = $null; CpuSec = 0 }
        }
    }

    # 3. LogiPluginService state & AgentPad plugin log
    $serviceStatePath = Join-Path $logiBase 'Temp\GetServiceState.json'
    $connectedDevices = @()
    $stateUpdated = $null
    if (Test-Path $serviceStatePath) {
        try {
            $st = Read-Utf8Text $serviceStatePath | ConvertFrom-Json
            if ($st.connectedDevices) { $connectedDevices = @($st.connectedDevices) }
            $stateUpdated = (Get-Item $serviceStatePath).LastWriteTime.ToString('s')
        } catch {}
    }

    $currentApp = ''
    $brightness = $null
    $iniPath = Join-Path $logiBase 'LoupedeckSettings.ini'
    if (Test-Path $iniPath) {
        foreach ($line in (Get-Content $iniPath -ErrorAction SilentlyContinue)) {
            if ($line -match '^CurrentApplication/Loupedeck70=(.+)$') { $currentApp = $Matches[1].Trim() }
            if ($line -match '^Extended/DisplayBrightness70=(\d+)$') { $brightness = [int]$Matches[1] }
        }
    }

    $agentPadLogPath = Join-Path $logiBase 'Logs\plugin_logs\AgentPad.log'
    $agentPadLoaded = $false
    $agentPadLoadLine = ''
    if (Test-Path $agentPadLogPath) {
        $match = Get-Content $agentPadLogPath -ErrorAction SilentlyContinue | Select-String -Pattern "Plugin 'AgentPad' enabled 'True'.*loaded" | Select-Object -Last 1
        if ($match) {
            $agentPadLoaded = $true
            $agentPadLoadLine = $match.Line.Trim()
        }
    }

    $crashesDir = Join-Path $logiBase 'Logs\plugin_crashes'
    $crashCount = if (Test-Path $crashesDir) { @(Get-ChildItem $crashesDir -File -ErrorAction SilentlyContinue).Count } else { 0 }

    # 4. Profile integrity
    $profiles = @(Test-ProfileDirectoryIntegrity -LoupedeckDir (Join-Path $logiBase 'Applications\Loupedeck70'))
    $badProfiles = @($profiles | Where-Object { -not $_.Healthy })

    # 5. AgentPad config, live slots, and wired hooks
    $fps = 6
    $doneSeconds = 45
    $cfgPath = Join-Path $agentBoard 'config.json'
    if (Test-Path $cfgPath) {
        try {
            $cfg = Read-Utf8Text $cfgPath | ConvertFrom-Json
            if ($null -ne $cfg.fps) { $fps = [int]$cfg.fps }
            if ($null -ne $cfg.doneSeconds) { $doneSeconds = [int]$cfg.doneSeconds }
        } catch {}
    }

    $slotsDir = Join-Path $agentBoard 'slots'
    $slots = @()
    if (Test-Path $slotsDir) {
        foreach ($sf in (Get-ChildItem $slotsDir -Filter '*.json' -File -ErrorAction SilentlyContinue)) {
            try {
                $s = Read-Utf8Text $sf.FullName | ConvertFrom-Json
                $slots += [pscustomobject]@{ Tool = $s.tool; Project = $s.project; State = $s.state; Event = $s.event; Pid = $s.pid }
            } catch {}
        }
    }

    $hooks = [ordered]@{
        Claude   = (Test-Path (Join-Path $HomeDir '.claude\settings.json')) -and ((Read-Utf8Text (Join-Path $HomeDir '.claude\settings.json')) -match 'agent-status\.ps1')
        Codex    = (Test-Path (Join-Path $HomeDir '.codex\hooks.json')) -and (Test-Path (Join-Path $HomeDir '.codex\config.toml')) -and ((Read-Utf8Text (Join-Path $HomeDir '.codex\config.toml')) -match 'codex_hooks\s*=\s*true')
        Cursor   = (Test-Path (Join-Path $HomeDir '.cursor\hooks.json')) -and ((Read-Utf8Text (Join-Path $HomeDir '.cursor\hooks.json')) -match 'agent-status\.ps1')
        OpenCode = (Test-Path (Join-Path $HomeDir '.config\opencode\plugins\agentpad.js')) -and ((Read-Utf8Text (Join-Path $HomeDir '.config\opencode\plugins\agentpad.js')) -match 'setup:\s*\(')
        Agy      = (Test-Path (Join-Path $HomeDir '.gemini\config\hooks.json'))
    }

    # 6. WoW MXCreativeDeck addon
    $wowBase = 'C:\Program Files (x86)\World of Warcraft'
    $wowAddons = [ordered]@{
        Forever = Test-Path (Join-Path $wowBase '_forever_\Interface\AddOns\MXCreativeDeck\MXCreativeDeck.toc')
        Retail  = Test-Path (Join-Path $wowBase '_retail_\Interface\AddOns\MXCreativeDeck\MXCreativeDeck.toc')
    }

    return [pscustomobject]@{
        Timestamp        = (Get-Date).ToString('s')
        UsbConnected     = $usbOk
        UsbDeviceCount   = $usbNodes.Count
        Processes        = $procs
        ConnectedDevices = $connectedDevices
        StateUpdated     = $stateUpdated
        CurrentApp       = $currentApp
        Brightness       = $brightness
        AgentPadLoaded   = $agentPadLoaded
        AgentPadLoadLine = $agentPadLoadLine
        PluginCrashes    = $crashCount
        ProfileCount     = $profiles.Count
        BadProfiles      = $badProfiles
        Fps              = $fps
        DoneSeconds      = $doneSeconds
        ActiveSlots      = $slots
        Hooks            = $hooks
        WowAddons        = $wowAddons
    }
}
