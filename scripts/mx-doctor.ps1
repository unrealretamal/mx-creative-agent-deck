# MX Creative Agent Deck — Bridge Doctor & Status Interface
# Inspects the full MX Creative Keypad bridge (USB HID -> Logi Options+ Agent ->
# LogiPluginService -> AgentPad -> Profiles -> AI Agent Hooks -> WoW AddOn).
param(
    [switch]$Json,
    [switch]$FixFps
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\LogiBridge.ps1')

if ($FixFps) {
    $cfgPath = Join-Path $env:USERPROFILE '.agentboard\config.json'
    if (Test-Path $cfgPath) {
        $cfg = Read-Utf8Text $cfgPath | ConvertFrom-Json
        $cfg | Add-Member -NotePropertyName 'fps' -NotePropertyValue 6 -Force
        Write-Utf8Text -Path $cfgPath -Content (($cfg | ConvertTo-Json -Depth 6) + "`n")
        Write-Host "Updated $cfgPath -> fps=6 (safe HID rate)" -ForegroundColor Green
    }
}

$r = Get-MxBridgeReport

if ($Json) {
    $r | ConvertTo-Json -Depth 8
    exit 0
}

function Show-Check([string]$Status, [string]$Label, [string]$Detail) {
    $color = switch ($Status) {
        'OK'    { 'Green' }
        'WARN'  { 'Yellow' }
        default { 'Red' }
    }
    Write-Host ("  [{0,-4}] {1,-22} {2}" -f $Status, $Label, $Detail) -ForegroundColor $color
}

Write-Host "`n=== MX Creative Agent Deck — Bridge Doctor ===" -ForegroundColor Cyan

$usbStatus = if ($r.UsbConnected) { 'OK' } else { 'FAIL' }
$usbDetail = if ($r.UsbConnected) { "$($r.UsbDeviceCount) HID interface(s) OK" } else { 'Not detected — check USB-C cable' }
Show-Check $usbStatus 'USB Keypad (046D:C354)' $usbDetail

foreach ($pn in @('logioptionsplus_appbroker', 'logioptionsplus_agent', 'LogiPluginService', 'LogiPluginServiceExt')) {
    $p = $r.Processes[$pn]
    $st = if ($p.Running) { 'OK' } elseif ($pn -eq 'LogiPluginServiceExt') { 'WARN' } else { 'FAIL' }
    $detail = if ($p.Running) { "PID=$($p.Pid)  CPU=$($p.CpuSec)s" } else { 'Not running' }
    Show-Check $st $pn $detail
}

$lpsStatus = if ($r.ConnectedDevices.Count -gt 0) { 'OK' } else { 'WARN' }
$lpsDevices = if ($r.ConnectedDevices.Count -gt 0) { $r.ConnectedDevices -join ', ' } else { 'none (unplug/replug USB-C or reopen Logi Options+)' }
Show-Check $lpsStatus 'LPS ConnectedDevices' "$lpsDevices  (app=$($r.CurrentApp), bright=$($r.Brightness))"

$apStatus = if ($r.AgentPadLoaded -and $r.PluginCrashes -eq 0) { 'OK' } else { 'FAIL' }
$apDetail = if ($r.AgentPadLoaded) { "Loaded cleanly, crashes=$($r.PluginCrashes)" } else { "Not loaded (crashes=$($r.PluginCrashes))" }
Show-Check $apStatus 'AgentPad Plugin' $apDetail

$fpsStatus = if ($r.Fps -le 10) { 'OK' } else { 'WARN' }
Show-Check $fpsStatus 'AgentPad Config' "fps=$($r.Fps) (recommended <=6 for HID stability), doneSeconds=$($r.DoneSeconds)"

$profStatus = if ($r.BadProfiles.Count -eq 0) { 'OK' } else { 'FAIL' }
$profDetail = if ($r.BadProfiles.Count -eq 0) {
    "$($r.ProfileCount) profile(s) valid, 0 mojibake, 0 corrupt images"
} else {
    "Issues in: $(($r.BadProfiles | ForEach-Object { $_.App }) -join ', ')"
}
Show-Check $profStatus 'Loupedeck70 Profiles' $profDetail

$wired = @($r.Hooks.Keys | Where-Object { $r.Hooks[$_] })
$missing = @($r.Hooks.Keys | Where-Object { -not $r.Hooks[$_] })
$hookStatus = if ($missing.Count -eq 0) { 'OK' } else { 'WARN' }
$hookDetail = "$($wired.Count)/$($r.Hooks.Count) wired ($($wired -join ', '))"
if ($missing.Count -gt 0) { $hookDetail += " | missing: $($missing -join ', ')" }
Show-Check $hookStatus 'Agent Hooks' $hookDetail

$slotSummary = if ($r.ActiveSlots.Count -gt 0) {
    ($r.ActiveSlots | ForEach-Object { "$($_.Tool):$($_.Project)($($_.State))" }) -join ', '
} else { 'none (Launchpad idle)' }
Show-Check 'OK' 'Live Agent Slots' $slotSummary

$wowStatus = if ($r.WowAddons.Forever -and $r.WowAddons.Retail) { 'OK' } else { 'WARN' }
Show-Check $wowStatus 'WoW MXCreativeDeck' "Forever=$($r.WowAddons.Forever), Retail=$($r.WowAddons.Retail)"

Write-Host ""
