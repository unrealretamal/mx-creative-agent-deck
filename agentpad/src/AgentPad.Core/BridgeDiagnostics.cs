namespace AgentPad.Core
{
    using System;
    using System.Collections.Generic;
    using System.IO;
    using System.Text;
    using System.Text.Json;

    /// <summary>Snapshot of the local AgentPad / MX Bridge health shown inside Logi Options+ and on keypad control tiles.</summary>
    public sealed record BridgeSnapshot(
        Int32 WiredHooks,
        Int32 TotalHooks,
        Int32 RunningAgents,
        Int32 WaitingAgents,
        Int32 DoneAgents,
        Int32 Fps,
        Boolean Animations,
        Boolean HookScriptPresent,
        IReadOnlyList<String> MissingHooks,
        Int64 CheckedAtUnix)
    {
        public Boolean IsHealthy => this.HookScriptPresent && this.WiredHooks > 0 && this.Fps <= 10;
    }

    /// <summary>
    /// Inspects installed AI coding agent hook integrations and persists a shared snapshot to
    /// <c>~/.agentboard/bridge-status.json</c> for Logi Options+ and CLI diagnostics (<c>mx-doctor.ps1</c>).
    /// </summary>
    public static class BridgeDiagnostics
    {
        private static readonly JsonSerializerOptions PrettyJson = new() { WriteIndented = true, NewLine = "\n" };

        public static BridgeSnapshot Inspect(
            WorkspaceSummary summary,
            PadSettings settings,
            String homeDir = null,
            Boolean persist = true)
        {
            var home = String.IsNullOrEmpty(homeDir)
                ? Environment.GetFolderPath(Environment.SpecialFolder.UserProfile)
                : homeDir;
            var boardRoot = Path.Combine(home, ".agentboard");
            var isWin = OperatingSystem.IsWindows();
            var hookScript = Path.Combine(boardRoot, "bin", isWin ? "agent-status.ps1" : "agent-status");
            var hookScriptPresent = File.Exists(hookScript);

            var checks = new (String Name, Boolean Wired)[]
            {
                ("Claude", FileContains(Path.Combine(home, ".claude", "settings.json"), "agent-status")),
                ("Codex", FileContains(Path.Combine(home, ".codex", "hooks.json"), "agent-status")
                    && FileContains(Path.Combine(home, ".codex", "config.toml"), "codex_hooks")),
                ("Cursor", FileContains(Path.Combine(home, ".cursor", "hooks.json"), "agent-status")),
                ("OpenCode", FileContains(Path.Combine(home, ".config", "opencode", "plugins", "agentpad.js"), "setup")),
                ("Antigravity", File.Exists(Path.Combine(home, ".gemini", "config", "hooks.json"))),
            };

            var wired = 0;
            var missing = new List<String>();
            foreach (var (name, ok) in checks)
            {
                if (ok)
                {
                    wired++;
                }
                else
                {
                    missing.Add(name);
                }
            }

            var cfg = settings ?? new PadSettings();
            var now = DateTimeOffset.UtcNow.ToUnixTimeSeconds();
            var snap = new BridgeSnapshot(
                WiredHooks: wired,
                TotalHooks: checks.Length,
                RunningAgents: summary.Running,
                WaitingAgents: summary.Waiting,
                DoneAgents: summary.Done,
                Fps: cfg.Fps,
                Animations: cfg.Animations,
                HookScriptPresent: hookScriptPresent,
                MissingHooks: missing,
                CheckedAtUnix: now);

            if (persist)
            {
                TryPersist(boardRoot, snap);
            }

            return snap;
        }

        private static Boolean FileContains(String path, String needle)
        {
            try
            {
                if (!File.Exists(path))
                {
                    return false;
                }

                return File.ReadAllText(path, Encoding.UTF8).IndexOf(needle, StringComparison.OrdinalIgnoreCase) >= 0;
            }
            catch (Exception)
            {
                return false;
            }
        }

        private static void TryPersist(String boardRoot, BridgeSnapshot snap)
        {
            try
            {
                Directory.CreateDirectory(boardRoot);
                var dest = Path.Combine(boardRoot, "bridge-status.json");
                var tmp = Path.Combine(boardRoot, ".tmp.bridge." + Guid.NewGuid().ToString("N"));
                var payload = new
                {
                    healthy = snap.IsHealthy,
                    wiredHooks = snap.WiredHooks,
                    totalHooks = snap.TotalHooks,
                    missingHooks = snap.MissingHooks,
                    hookScriptPresent = snap.HookScriptPresent,
                    runningAgents = snap.RunningAgents,
                    waitingAgents = snap.WaitingAgents,
                    doneAgents = snap.DoneAgents,
                    fps = snap.Fps,
                    animations = snap.Animations,
                    checkedAt = snap.CheckedAtUnix,
                };
                File.WriteAllText(tmp, JsonSerializer.Serialize(payload, PrettyJson) + "\n", new UTF8Encoding(false));
                File.Move(tmp, dest, overwrite: true);
            }
            catch (Exception)
            {
            }
        }
    }
}
