# Wires live AgentPad monitoring for Cursor (~/.cursor/hooks.json, preserving any existing
# Logitech Cursor plugin hooks) and OpenCode (~/.config/opencode/plugins/agentpad.js + MCP),
# and ensures ~/.agentboard/bin/agent-status.ps1 supports Cursor's workspace_roots + camelCase events.
param(
    [switch]$SkipMcp
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$HomeDir = $env:USERPROFILE
$AgentStatusPath = Join-Path $HomeDir '.agentboard\bin\agent-status.ps1'
$AgentPadPs1 = Join-Path $HomeDir '.agentboard\bin\agentpad.ps1'

Write-Host "==> 1. Checking AgentPad hook script ($AgentStatusPath)"
if (Test-Path $AgentStatusPath) {
    $raw = Get-Content -Raw $AgentStatusPath
    $changed = $false
    if (-not $raw.Contains('workspace_roots')) {
        $oldWs = '$ws0 = if ($in.workspacePaths -and $in.workspacePaths.Count -gt 0) { $in.workspacePaths[0] } else { $null }'
        $newWs = @'
$ws0 = if ($in.workspacePaths -and $in.workspacePaths.Count -gt 0) {
        $in.workspacePaths[0]
    } elseif ($in.workspace_roots -and $in.workspace_roots.Count -gt 0) {
        $in.workspace_roots[0]
    } else { $null }
'@
        if ($raw.Contains($oldWs)) {
            $raw = $raw.Replace($oldWs, $newWs)
            $changed = $true
        }
    }
    if (-not $raw.Contains('beforeSubmitPrompt')) {
        $raw = $raw.Replace("'SessionStart' {", "{ `$_ -in @('SessionStart', 'sessionStart') } {")
        $raw = $raw.Replace("'UserPromptSubmit', 'BeforeAgent', 'PreInvocation'", "'UserPromptSubmit', 'BeforeAgent', 'PreInvocation', 'beforeSubmitPrompt'")
        $raw = $raw.Replace("'PreToolUse', 'BeforeTool'", "'PreToolUse', 'BeforeTool', 'preToolUse'")
        $raw = $raw.Replace("'PostToolUse', 'AfterTool', 'PostToolUseFailure', 'PermissionDenied', 'SubagentStart'", "'PostToolUse', 'AfterTool', 'PostToolUseFailure', 'PermissionDenied', 'SubagentStart', 'postToolUse', 'postToolUseFailure', 'subagentStart', 'afterAgentResponse', 'preCompact'")
        $raw = $raw.Replace("'Stop', 'AfterAgent', 'SubagentStop', 'agent-turn-complete'", "'Stop', 'AfterAgent', 'SubagentStop', 'agent-turn-complete', 'stop', 'subagentStop'")
        $raw = $raw.Replace("'SessionEnd' {", "{ `$_ -in @('SessionEnd', 'sessionEnd') } {")
        $changed = $true
    }
    if ($changed) {
        Copy-Item -Force $AgentStatusPath "$AgentStatusPath.bak"
        [System.IO.File]::WriteAllText($AgentStatusPath, $raw, [System.Text.UTF8Encoding]::new($false))
        Write-Host "  patched    $AgentStatusPath (added Cursor workspace_roots + camelCase events)"
    } else {
        Write-Host "  ok         $AgentStatusPath already supports Cursor events"
    }
} else {
    Write-Host "  note       AgentPad not installed yet. Install it first: irm https://raw.githubusercontent.com/rickcrawford/agentpad/main/install.ps1 | iex"
}

Write-Host "==> 2. Wiring Cursor live hooks (~/.cursor/hooks.json)"
$CursorDir = Join-Path $HomeDir '.cursor'
$CursorHooksPath = Join-Path $CursorDir 'hooks.json'
if (Test-Path $CursorDir) {
    $hookCmdBase = "powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$AgentStatusPath`" cursor"
    $eventMap = [ordered]@{
        'sessionStart'       = 'SessionStart'
        'beforeSubmitPrompt' = 'UserPromptSubmit'
        'preToolUse'         = 'PreToolUse'
        'postToolUse'        = 'PostToolUse'
        'postToolUseFailure' = 'PostToolUseFailure'
        'subagentStart'      = 'SubagentStart'
        'subagentStop'       = 'SubagentStop'
        'stop'               = 'Stop'
        'sessionEnd'         = 'SessionEnd'
    }

    if (Get-Command node -ErrorAction SilentlyContinue) {
        $nodeScript = @'
const fs = require("fs");
const file = process.argv[1];
const cmdBase = process.argv[2];
const map = JSON.parse(process.argv[3]);
let doc = { version: 1, hooks: {} };
if (fs.existsSync(file)) {
  const raw = fs.readFileSync(file, "utf8");
  if (!fs.existsSync(file + ".agentpad.bak")) fs.writeFileSync(file + ".agentpad.bak", raw, "utf8");
  doc = JSON.parse(raw);
}
doc.version = doc.version || 1;
doc.hooks = doc.hooks || {};
for (const [ev, mapped] of Object.entries(map)) {
  const arr = Array.isArray(doc.hooks[ev]) ? doc.hooks[ev] : [];
  const filtered = arr.filter((h) => !(h && typeof h.command === "string" && h.command.includes("agent-status.ps1")));
  filtered.push({ command: `${cmdBase} ${mapped}`, timeout: 5, failClosed: false });
  doc.hooks[ev] = filtered;
}
fs.writeFileSync(file, JSON.stringify(doc, null, 2) + "\n", "utf8");
'@
        $tmpJs = Join-Path $env:TEMP "wire-cursor-hooks-$([Guid]::NewGuid().ToString('N')).js"
        [System.IO.File]::WriteAllText($tmpJs, $nodeScript, [System.Text.UTF8Encoding]::new($false))
        try {
            & node $tmpJs $CursorHooksPath $hookCmdBase ($eventMap | ConvertTo-Json -Compress)
            Write-Host "  updated    $CursorHooksPath (preserved existing hooks)"
        } finally {
            Remove-Item -Force -ErrorAction SilentlyContinue $tmpJs
        }
    } else {
        Write-Host "  warn       Node.js not found; skipping automated Cursor hooks.json merge."
    }
}

Write-Host "==> 3. Installing OpenCode live AgentPad plugin"
$OpenCodeConfigDir = Join-Path $HomeDir '.config\opencode'
$OpenCodePluginsDir = Join-Path $OpenCodeConfigDir 'plugins'
$SrcPlugin = Join-Path $RepoRoot 'plugins\opencode\agentpad.js'
if (Test-Path $SrcPlugin) {
    New-Item -ItemType Directory -Force -Path $OpenCodePluginsDir | Out-Null
    Copy-Item -Force $SrcPlugin (Join-Path $OpenCodePluginsDir 'agentpad.js')
    Write-Host "  installed  $(Join-Path $OpenCodePluginsDir 'agentpad.js')"
}

if (-not $SkipMcp -and (Test-Path $AgentPadPs1) -and (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "==> 4. Registering AgentPad MCP server (Cursor, Antigravity, Claude Code, OpenCode)"
    $mcpJs = @'
const fs = require("fs");
const home = process.env.USERPROFILE;
const ap = process.argv[1];
const entry = {
  command: "powershell.exe",
  args: ["-NoLogo", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ap, "mcp"]
};
for (const file of [
  `${home}\\.cursor\\mcp.json`,
  `${home}\\.gemini\\antigravity\\mcp_config.json`,
  `${home}\\.claude.json`
]) {
  if (!fs.existsSync(file)) continue;
  const raw = fs.readFileSync(file, "utf8");
  if (!fs.existsSync(file + ".agentpad.bak")) fs.writeFileSync(file + ".agentpad.bak", raw, "utf8");
  const j = JSON.parse(raw);
  j.mcpServers = j.mcpServers || {};
  j.mcpServers.agentpad = entry;
  fs.writeFileSync(file, JSON.stringify(j, null, 2) + "\n", "utf8");
  console.log("  mcp ok    ", file);
}
const ocFile = `${home}\\.config\\opencode\\opencode.json`;
if (fs.existsSync(ocFile)) {
  const raw = fs.readFileSync(ocFile, "utf8");
  if (!fs.existsSync(ocFile + ".agentpad.bak")) fs.writeFileSync(ocFile + ".agentpad.bak", raw, "utf8");
  const j = JSON.parse(raw);
  j.mcp = j.mcp || {};
  j.mcp.agentpad = {
    type: "local",
    enabled: true,
    command: ["powershell.exe", "-NoLogo", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ap, "mcp"]
  };
  fs.writeFileSync(ocFile, JSON.stringify(j, null, 2) + "\n", "utf8");
  console.log("  mcp ok    ", ocFile);
}
'@
    $tmpMcp = Join-Path $env:TEMP "wire-mcp-$([Guid]::NewGuid().ToString('N')).js"
    [System.IO.File]::WriteAllText($tmpMcp, $mcpJs, [System.Text.UTF8Encoding]::new($false))
    try {
        & node $tmpMcp $AgentPadPs1
    } finally {
        Remove-Item -Force -ErrorAction SilentlyContinue $tmpMcp
    }
}
Write-Host "==> Agent hooks setup complete!"
