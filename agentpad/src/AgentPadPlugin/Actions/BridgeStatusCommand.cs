namespace Loupedeck.AgentPadPlugin
{
    using System;

    using AgentPad.Core;

    /// <summary>
    /// Clear MX Bridge status tile exposed directly in Logi Options+ under "AgentPad Bridge".
    /// Shows wired agent hooks, active session counts, and FPS; tap to force a hub refresh
    /// and update <c>~/.agentboard/bridge-status.json</c>.
    /// </summary>
    public class BridgeStatusCommand : PluginDynamicCommand
    {
        private BridgeSnapshot _snapshot;

        public BridgeStatusCommand()
            : base(
                displayName: "MX Bridge Status",
                description: "Live status of AgentPad hooks (Claude, Codex, OpenCode, Cursor, Antigravity), active sessions, and HID FPS; tap to refresh",
                groupName: "AgentPad Bridge")
        {
            this.SetWidget(true);
            AgentPadPlugin.Hub.SummaryChanged += this.RefreshSnapshotAndRedraw;
            AgentPadPlugin.Hub.SteeringChanged += this.RefreshSnapshotAndRedraw;
            PluginProvisioner.SetupCompleted += this.RefreshSnapshotAndRedraw;
        }

        protected override void RunCommand(String actionParameter)
        {
            AgentPadPlugin.Hub.Refresh();
            this._snapshot = BridgeDiagnostics.Inspect(AgentPadPlugin.Hub.Summary, AgentPadPlugin.Hub.Settings, persist: true);
            PluginLog.Info(
                $"MX Bridge status: hooks={this._snapshot.WiredHooks}/{this._snapshot.TotalHooks}, " +
                $"running={this._snapshot.RunningAgents}, waiting={this._snapshot.WaitingAgents}, fps={this._snapshot.Fps}");
            this.ActionImageChanged();
        }

        protected override String GetCommandDisplayName(String actionParameter, PluginImageSize imageSize) => "";

        protected override BitmapImage GetCommandImage(String actionParameter, PluginImageSize imageSize)
        {
            var snap = this._snapshot ?? BridgeDiagnostics.Inspect(AgentPadPlugin.Hub.Summary, AgentPadPlugin.Hub.Settings, persist: false);
            return FaceDrawer.Control(imageSize, ControlDeck.BridgeStatus(snap));
        }

        private void RefreshSnapshotAndRedraw()
        {
            this._snapshot = BridgeDiagnostics.Inspect(AgentPadPlugin.Hub.Summary, AgentPadPlugin.Hub.Settings, persist: false);
            this.ActionImageChanged();
        }
    }
}
