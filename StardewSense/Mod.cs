using System;
using System.Diagnostics;
using System.IO;
using HarmonyLib;
using StardewModdingAPI;
using StardewValley;

namespace StardewSense
{
    public class Mod : StardewModdingAPI.Mod
    {
        static readonly Stopwatch clock = Stopwatch.StartNew();
        static IMonitor log;
        static bool started, broken;
        static double lastFrame;

        public override void Entry(IModHelper helper)
        {
            log = Monitor;
            Cheats.Input = helper.Input;
            Opts.Dir = Path.Combine(helper.DirectoryPath, "configs");
            Directory.CreateDirectory(Opts.Dir);
            System.Runtime.CompilerServices.RuntimeHelpers.RunClassConstructor(typeof(S).TypeHandle);
            Opts.LoadFile("default");
            S.Refresh();
            new Harmony(ModManifest.UniqueID).PatchAll();

            helper.Events.GameLoop.GameLaunched += (s, e) => { In.Init(helper); started = true; Hud.Log($"Press {Menu.KeyText(S.MenuKey.B.Key)} to open StardewSense"); };
            helper.Events.GameLoop.SaveLoaded += (s, e) => Cheats.Loaded();
            helper.Events.GameLoop.UpdateTicking += (s, e) => { if (started) Cheats.BeforeTick(); };
            helper.Events.GameLoop.UpdateTicked += (s, e) =>
            {
                if (!started || Context.ScreenId != 0) return;
                if (!Menu.Typing && !Menu.WantKey && Game1.keyboardDispatcher.Subscriber == null) foreach (var c in Opts.Binds) if (c != S.MenuKey) c.B.Tick();
                Menu.Run();
                Cheats.Tick(e.Ticks);
                if (e.IsMultipleOf(10) && Context.IsWorldReady) Esp.Scan();
            };
            helper.Events.Player.Warped += (s, e) => { if (e.IsLocalPlayer) Esp.Scan(); };
            helper.Events.Display.Rendering += (s, e) => { if (S.Bright.On && Context.IsWorldReady) Game1.drawLighting = false; };
        }

        public static void Render()
        {
            if (!started || broken) return;
            double now = clock.Elapsed.TotalSeconds;
            Hud.Now = (float)now;
            Hud.Fps += (float)(1 / Math.Max(0.0001, now - lastFrame) - Hud.Fps) * 0.05f;
            lastFrame = now;
            var gd = Game1.graphics.GraphicsDevice;
            try
            {
                In.Poll();
                Draw.Begin(gd);
                Esp.Render(gd.Viewport.Width, gd.Viewport.Height);
                Hud.Render(gd.Viewport.Width, gd.Viewport.Height);
                Menu.Render();
                if (Menu.Open) Hud.Cursor();
                Draw.End(gd);
            }
            catch (Exception e)
            {
                // This runs inside the game's own draw loop, where an exception would close the game.
                broken = true;
                log.Log("The menu stopped drawing: " + e, LogLevel.Error);
            }
            In.EndFrame();
        }
    }
}
