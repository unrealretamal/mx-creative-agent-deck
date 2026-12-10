# End-to-end integration test suite for MX Creative Agent Deck (non-C# layers):
#   1. PowerShell AST syntax & UTF-8 mojibake guard across all scripts
#   2. agent-status.ps1 hook contracts (Claude, Codex, Cursor, Antigravity)
#   3. OpenCode v2 plugin (plugins/opencode/agentpad.js) runtime & multi-workspace tests via Node.js
#   4. WoW MXCreativeDeck addon <-> build-profiles.ps1 keybinding alignment
#   5. LogiBridge.ps1 profile integrity validator (valid, mojibake, corrupt JSON, 0-byte image)
param(
    [switch]$IncludeCSharp,
    [string]$DotnetExe = ''
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'lib\LogiBridge.ps1')

$script:Passed = 0
$script:Failed = New-Object System.Collections.ArrayList

function Run-Test([string]$Name, [scriptblock]$Body) {
    try {
        & $Body
        $script:Passed++
        Write-Host "  ok   $Name" -ForegroundColor Green
    } catch {
        [void]$script:Failed.Add("${Name}: $($_.Exception.Message)")
        Write-Host "  FAIL ${Name}: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Assert-True([bool]$Cond, [string]$Msg) {
    if (-not $Cond) { throw $Msg }
}

Write-Host "`n=== MX Creative Agent Deck — Integration Test Suite ===" -ForegroundColor Cyan

# ── 1. PowerShell AST & encoding safety ───────────────────────────────────────
Run-Test 'AllPowerShellScriptsParseCleanly' {
    $files = @(Get-ChildItem (Join-Path $RepoRoot 'scripts') -Recurse -Filter '*.ps1') +
             @(Get-ChildItem (Join-Path $RepoRoot 'agentpad\hooks') -Filter '*.ps1' -ErrorAction SilentlyContinue)
    Assert-True ($files.Count -ge 9) "Expected >= 9 .ps1 files, got $($files.Count)"
    foreach ($f in $files) {
        $tokens = $null; $errs = $null
        [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errs) | Out-Null
        Assert-True ($errs.Count -eq 0) "$($f.Name) has $($errs.Count) parse error(s): $($errs -join '; ')"
    }
}

Run-Test 'BuildProfilesContainsZeroNonAsciiCode' {
    $lines = [System.IO.File]::ReadAllLines((Join-Path $RepoRoot 'scripts\build-profiles.ps1'), [System.Text.Encoding]::UTF8)
    $bad = @()
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '[^\x00-\x7F]' -and $lines[$i] -notmatch '^\s*#') {
            $bad += "Line $($i + 1)"
        }
    }
    Assert-True ($bad.Count -eq 0) "Non-ASCII code lines in build-profiles.ps1 (risk of PS 5.1 mojibake): $($bad -join ', ')"
}

# ── 2. agent-status.ps1 hook contracts ────────────────────────────────────────
Run-Test 'AgentStatusHookHandlesClaudeCodexCursorAgyLifecycle' {
    $tmp = Join-Path $env:TEMP ("mx-test-hooks-" + [Guid]::NewGuid().ToString('N'))
    $prevHome = $env:AGENTPAD_HOME
    $hook = Join-Path $RepoRoot 'agentpad\hooks\agent-status.ps1'
    try {
        $env:AGENTPAD_HOME = $tmp
        $psArgs = @('-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $hook)

        # Claude: PreToolUse -> PermissionRequest -> Stop -> SessionEnd (deletes slot)
        '{"session_id":"c1","hook_event_name":"PreToolUse","tool_name":"Bash","cwd":"C:\\work\\app"}' | & powershell.exe @psArgs claude
        $cFile = Join-Path $tmp 'slots\c1.json'
        Assert-True (Test-Path $cFile) 'Claude PreToolUse did not write slot'
        $c1 = Read-Utf8Text $cFile | ConvertFrom-Json
        Assert-True ($c1.tool -eq 'claude' -and $c1.state -eq 'running' -and $c1.detail -eq 'Bash' -and $c1.project -eq 'app') "Claude running slot mismatch"

        '{"session_id":"c1","hook_event_name":"PermissionRequest","tool_name":"Write","cwd":"C:\\work\\app"}' | & powershell.exe @psArgs claude
        $c2 = Read-Utf8Text $cFile | ConvertFrom-Json
        Assert-True ($c2.state -eq 'needs_you') "Claude PermissionRequest state=$($c2.state)"

        '{"session_id":"c1","hook_event_name":"Stop","cwd":"C:\\work\\app"}' | & powershell.exe @psArgs claude
        $c3 = Read-Utf8Text $cFile | ConvertFrom-Json
        Assert-True ($c3.state -eq 'done') "Claude Stop state=$($c3.state)"

        '{"session_id":"c1","hook_event_name":"SessionEnd","cwd":"C:\\work\\app"}' | & powershell.exe @psArgs claude
        Assert-True (-not (Test-Path $cFile)) 'Claude SessionEnd did not delete slot'

        # Codex: snake_case thread_id + kebab-case thread-id
        '{"thread_id":"x1","hook_event_name":"UserPromptSubmit","cwd":"C:\\work\\codex-proj"}' | & powershell.exe @psArgs codex
        $x1 = Read-Utf8Text (Join-Path $tmp 'slots\x1.json') | ConvertFrom-Json
        Assert-True ($x1.tool -eq 'codex' -and $x1.state -eq 'running' -and $x1.project -eq 'codex-proj') 'Codex thread_id slot mismatch'

        # Cursor: workspace_roots + conversation_id + camelCase event
        '{"conversation_id":"cur1","workspace_roots":["C:\\work\\cursor-app"],"tool_name":"edit_file"}' | & powershell.exe @psArgs cursor PreToolUse
        $cur = Read-Utf8Text (Join-Path $tmp 'slots\cur1.json') | ConvertFrom-Json
        Assert-True ($cur.tool -eq 'cursor' -and $cur.state -eq 'running' -and $cur.project -eq 'cursor-app') 'Cursor slot mismatch'

        # Antigravity (agy): conversationId + toolCall.name + workspacePaths
        '{"conversationId":"agy1","hookEventName":"PreToolUse","toolCall":{"name":"run_command"},"workspacePaths":["C:\\work\\agy-proj"]}' | & powershell.exe @psArgs agy
        $agy = Read-Utf8Text (Join-Path $tmp 'slots\agy1.json') | ConvertFrom-Json
        Assert-True ($agy.tool -eq 'agy' -and $agy.state -eq 'running' -and $agy.detail -eq 'run_command' -and $agy.project -eq 'agy-proj') 'agy slot mismatch'
    } finally {
        if ($null -eq $prevHome) { Remove-Item Env:AGENTPAD_HOME -ErrorAction SilentlyContinue } else { $env:AGENTPAD_HOME = $prevHome }
        Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
    }
}

# ── 3. OpenCode v2 plugin runtime test (Node.js) ──────────────────────────────
Run-Test 'OpenCodeV2PluginLifecycleAndMultiWorkspaceIsolation' {
    Assert-True ($null -ne (Get-Command node -ErrorAction SilentlyContinue)) 'Node.js required for OpenCode v2 plugin test'
    $tmp = Join-Path $env:TEMP ("mx-test-oc-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    $pluginUrl = 'file:///' + ((Join-Path $RepoRoot 'plugins\opencode\agentpad.js') -replace '\\', '/')
    $testMjs = Join-Path $tmp 'test-opencode.mjs'
    $js = @'
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";

const pluginUrl = process.env.TEST_OC_PLUGIN_URL;
const apHome = process.env.AGENTPAD_HOME;
const slotsDir = path.join(apHome, "slots");

const mod = await import(pluginUrl);
const def = mod.default;
assert.equal(typeof def, "object", "default export must be object for OpenCode v2");
assert.equal(def.id, "agentpad", "plugin id must be agentpad");
assert.equal(typeof def.setup, "function", "plugin must expose setup()");
assert.equal(typeof def.server, "function", "plugin must keep v1 server() fallback");

function makeCtx(dir) {
  const hooks = {};
  const queue = [];
  let resolver = null;
  let closed = false;
  const ctx = {
    location: { directory: dir },
    session: { hook: async (name, fn) => { hooks[`session.${name}`] = fn; return { dispose: async () => { delete hooks[`session.${name}`]; } }; } },
    tool: { hook: async (name, fn) => { hooks[`tool.${name}`] = fn; return { dispose: async () => { delete hooks[`tool.${name}`]; } }; } },
    permission: { hook: async (name, fn) => { hooks[`permission.${name}`] = fn; return { dispose: async () => { delete hooks[`permission.${name}`]; } }; } },
    event: {
      subscribe: ({ signal }) => ({
        [Symbol.asyncIterator]() {
          signal?.addEventListener("abort", () => { closed = true; if (resolver) { resolver({ done: true }); resolver = null; } });
          return {
            next() {
              if (queue.length > 0) return Promise.resolve({ value: queue.shift(), done: false });
              if (closed) return Promise.resolve({ done: true });
              return new Promise((r) => { resolver = r; });
            }
          };
        }
      })
    }
  };
  return {
    ctx,
    hooks,
    emit(ev) {
      if (resolver) { const r = resolver; resolver = null; r({ value: ev, done: false }); }
      else queue.push(ev);
    }
  };
}

// Mount two workspaces in the same server process (OpenCode v2 multi-workspace behavior)
const ws1 = makeCtx("C:\\work\\alpha");
const ws2 = makeCtx("C:\\work\\beta");
const cleanup1 = await def.setup(ws1.ctx);
const cleanup2 = await def.setup(ws2.ctx);

assert.equal(typeof ws1.hooks["session.context"], "function", "ws2 must NOT dispose ws1 hooks");
assert.equal(typeof ws2.hooks["session.context"], "function", "ws2 hooks registered");

const readSlot = (sid) => JSON.parse(fs.readFileSync(path.join(slotsDir, `opencode-${sid}.json`), "utf8"));

ws1.hooks["session.context"]({ sessionID: "ses_1", location: { directory: "C:\\work\\alpha" } });
assert.equal(readSlot("ses_1").state, "running");
assert.equal(readSlot("ses_1").project, "alpha");

ws1.hooks["tool.execute.before"]({ sessionID: "ses_1", tool: "edit_file" });
assert.equal(readSlot("ses_1").detail, "edit_file");

ws1.hooks["permission.evaluate"]({ sessionID: "ses_1", effect: "ask", action: "bash" });
assert.equal(readSlot("ses_1").state, "needs_you");

// Emit identical event id from both workspaces; deduplication handles it cleanly and marks done
const doneEv = { id: "evt_done_1", type: "session.execution.succeeded", data: { sessionID: "ses_1" }, location: { directory: "C:\\work\\alpha" } };
ws1.emit(doneEv);
ws2.emit(doneEv);
await new Promise((r) => setTimeout(r, 40));
assert.equal(readSlot("ses_1").state, "done");

// Delete session cleans up slot file
ws1.emit({ id: "evt_del_1", type: "session.deleted", data: { sessionID: "ses_1" } });
await new Promise((r) => setTimeout(r, 40));
assert.equal(fs.existsSync(path.join(slotsDir, "opencode-ses_1.json")), false, "session.deleted must remove slot");

cleanup1();
cleanup2();
'@
    Write-Utf8Text -Path $testMjs -Content $js
    $prevHome = $env:AGENTPAD_HOME
    try {
        $env:AGENTPAD_HOME = $tmp
        $env:TEST_OC_PLUGIN_URL = $pluginUrl
        & node $testMjs
        Assert-True ($LASTEXITCODE -eq 0) "Node OpenCode v2 plugin test failed with exit $LASTEXITCODE"
    } finally {
        Remove-Item Env:TEST_OC_PLUGIN_URL -ErrorAction SilentlyContinue
        if ($null -eq $prevHome) { Remove-Item Env:AGENTPAD_HOME -ErrorAction SilentlyContinue } else { $env:AGENTPAD_HOME = $prevHome }
        Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
    }
}

# ── 4. WoW MXCreativeDeck addon <-> build-profiles.ps1 alignment ──────────────
Run-Test 'WowAddonUsesAlphabeticalModifiersAndMatchesKeypadProfile' {
    $toc = Read-Utf8Text (Join-Path $RepoRoot 'wow-addon\MXCreativeDeck\MXCreativeDeck.toc')
    $lua = Read-Utf8Text (Join-Path $RepoRoot 'wow-addon\MXCreativeDeck\MXCreativeDeck.lua')
    $bp  = Read-Utf8Text (Join-Path $RepoRoot 'scripts\build-profiles.ps1')

    $luaCode = (($lua -split "`r?`n") | Where-Object { $_ -notmatch '^\s*--' }) -join "`n"
    Assert-True ($toc -match '120107' -and $toc -match '16001') 'TOC must declare both Retail (120107) and Forever (16001)'
    Assert-True ($luaCode -notmatch 'CTRL-ALT-SHIFT-') 'WoW SetOverrideBindingClick requires alphabetical ALT-CTRL-SHIFT- order'
    Assert-True ($luaCode -notmatch 'F1[3-9]|F2[0-4]') 'WoW on Windows drops F13-F24 natively'
    Assert-True ($bp  -notmatch '\$K\.F13|\$K\.ShiftF13') 'build-profiles.ps1 still references dropped WoW F13 keys'

    $addonKeys = @([regex]::Matches($lua, 'key\s*=\s*"ALT-CTRL-SHIFT-([A-Z0-9]+)"') | ForEach-Object { $_.Groups[1].Value })
    Assert-True ($addonKeys.Count -eq 20) "Expected 20 WoW addon bindings, got $($addonKeys.Count)"
    Assert-True (-not ($addonKeys -contains 'F4')) 'Must skip F4 to avoid OS Alt+F4 conflict'

    foreach ($k in $addonKeys) {
        $token = if ($k -match '^\d$') { "Digit$k" } else { $k }
        Assert-True ($bp.Contains("ControlOrCommand+AltOrOption+Shift+${token}___")) "build-profiles.ps1 missing keypad shortcut for ALT-CTRL-SHIFT-$k"
    }
}

# ── 5. LogiBridge profile integrity validator ─────────────────────────────────
Run-Test 'LogiBridgeDetectsMojibakeCorruptJsonAndEmptyImages' {
    $tmp = Join-Path $env:TEMP ("mx-test-bridge-" + [Guid]::NewGuid().ToString('N'))
    try {
        $sep = '#' + [char]0x00A4 + '%&+?'

        # Healthy app profile
        $okDir = Join-Path $tmp 'GoodApp\Profiles\P1'
        New-Item -ItemType Directory -Force -Path (Join-Path $okDir 'ActionImages') | Out-Null
        Write-Utf8Text -Path (Join-Path $okDir 'ProfileInfo.json') -Content "{`"action`":`"`$DefaultWin${sep}Volume`"}"
        [System.IO.File]::WriteAllBytes((Join-Path $okDir 'ActionImages\k1.png'), [byte[]]@(137,80,78,71))

        # Mojibake profile
        $mojiDir = Join-Path $tmp 'MojiApp\Profiles\P2'
        New-Item -ItemType Directory -Force -Path $mojiDir | Out-Null
        $badChar = [char]0x00C3
        Write-Utf8Text -Path (Join-Path $mojiDir 'ProfileInfo.json') -Content "{`"action`":`"`$DefaultWin#${badChar}Volume`"}"

        # Corrupt JSON profile
        $badJsonDir = Join-Path $tmp 'BadJsonApp\Profiles\P3'
        New-Item -ItemType Directory -Force -Path $badJsonDir | Out-Null
        Write-Utf8Text -Path (Join-Path $badJsonDir 'ProfileInfo.json') -Content '{not valid json'

        # Zero-byte image profile
        $zeroDir = Join-Path $tmp 'ZeroImgApp\Profiles\P4'
        New-Item -ItemType Directory -Force -Path (Join-Path $zeroDir 'ActionImages') | Out-Null
        Write-Utf8Text -Path (Join-Path $zeroDir 'ProfileInfo.json') -Content '{"ok":true}'
        [System.IO.File]::WriteAllBytes((Join-Path $zeroDir 'ActionImages\empty.png'), [byte[]]@())

        $res = @(Test-ProfileDirectoryIntegrity -LoupedeckDir $tmp)
        $byApp = @{}
        foreach ($item in $res) { $byApp[$item.App] = $item }

        Assert-True ($byApp['GoodApp'].Healthy) 'GoodApp should be healthy'
        Assert-True ((-not $byApp['MojiApp'].Healthy) -and $byApp['MojiApp'].Mojibake) 'MojiApp should fail mojibake check'
        Assert-True ((-not $byApp['BadJsonApp'].Healthy) -and (-not $byApp['BadJsonApp'].JsonOk)) 'BadJsonApp should fail JSON check'
        Assert-True ((-not $byApp['ZeroImgApp'].Healthy) -and ($byApp['ZeroImgApp'].ZeroImages -eq 1)) 'ZeroImgApp should fail 0-byte image check'
    } finally {
        Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
    }
}

if ($IncludeCSharp) {
    Run-Test 'AgentPadCSharpUnitTests' {
        if (-not $DotnetExe) {
            $u = Join-Path $env:USERPROFILE '.dotnet\dotnet.exe'
            $DotnetExe = if (Test-Path $u) { $u } else { 'dotnet' }
        }
        & $DotnetExe run --project (Join-Path $RepoRoot 'agentpad\tests\AgentPad.Tests\AgentPad.Tests.csproj')
        Assert-True ($LASTEXITCODE -eq 0) "AgentPad.Tests exited with $LASTEXITCODE"
    }
}

Write-Host "`n$($script:Passed) passed, $($script:Failed.Count) failed" -ForegroundColor $(if ($script:Failed.Count -eq 0) { 'Green' } else { 'Red' })
if ($script:Failed.Count -gt 0) {
    exit 1
}
