namespace Loupedeck.AgentPadPlugin
{
    using System;
    using System.Threading.Tasks;

    using AgentPad.Core;

    /// <summary>
    /// Standalone launcher keys ("Launch Claude", "Launch Antigravity", etc.) for a secondary
    /// keypad page. The main 9 Agent keys also turn into a Launchpad automatically when idle.
    /// </summary>
    public class LaunchAgentCommand : PluginDynamicCommand
    {
        public LaunchAgentCommand()
            : base()
        {
            this.SetWidget(true);
            foreach (var spec in Launchpad.AllBuiltIns)
            {
                this.AddParameter(spec.Id, $"Launch {spec.Title}", "Agent launchers");
            }
        }

        protected override void RunCommand(String actionParameter)
        {
            var spec = Launchpad.GetById(ActionParam.Extract(actionParameter, "claude"));
            var cwd = AgentPadPlugin.Hub.Settings.LaunchpadCwd;
            Task.Run(() => Launchpad.Launch(spec, cwd));
        }

        protected override String GetCommandDisplayName(String actionParameter, PluginImageSize imageSize) => "";

        protected override BitmapImage GetCommandImage(String actionParameter, PluginImageSize imageSize)
        {
            var (w, h) = FaceDrawer.Size(imageSize);
            var spec = Launchpad.GetById(ActionParam.Extract(actionParameter, "claude"));
            var tile = new Tile { Kind = TileKind.Launcher, Launcher = spec };
            return FaceDrawer.Draw(KeyFace.Render(tile, w, h, 0), w, h);
        }
    }
}
