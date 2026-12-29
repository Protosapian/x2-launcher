using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using BepInEx;
using BepInEx.Bootstrap;
using HarmonyLib;
using UnityEngine;

namespace RavenSense
{
    [BepInPlugin("ravensense", "RavenSense", "1.3.0")]
    public class Plugin : BaseUnityPlugin
    {
        bool open, off;
        CursorLockMode oldLock;
        bool oldCursor;
        readonly HashSet<string> seen = new HashSet<string>();

        // Written for matches against bots only, so it stays off when a multiplayer mod is installed.
        static bool Online() => Chainloader.PluginInfos.Any(p => (p.Key + p.Value.Metadata.Name).IndexOf("ravenm", StringComparison.OrdinalIgnoreCase) >= 0)
            || AppDomain.CurrentDomain.GetAssemblies().Any(a => a.GetName().Name.StartsWith("RavenM", StringComparison.OrdinalIgnoreCase));

        void Start()
        {
            if (Online()) { Logger.LogWarning("Multiplayer mod found, RavenSense stays off"); off = true; return; }
            useGUILayout = false;
            DontDestroyOnLoad(gameObject);
            gameObject.hideFlags = HideFlags.HideAndDontSave;
            Opts.Dir = Path.Combine(Paths.ConfigPath, "RavenSense");
            Directory.CreateDirectory(Opts.Dir);
            S.Log = s => Hud.Log(s);
            S.PlayerRows = () => rows;
            S.PlayerFlag = Flag;
            S.KillAll = Cheats.KillAll;
            Models.Dir = Path.Combine(Paths.GameRootPath, "RavenSense models");
            Directory.CreateDirectory(Models.Dir);
            S.ModelRows = () => Models.Files;
            S.ModelDo = Models.Do;
            Models.Error = m => Logger.LogWarning(m);
            Opts.LoadFile("default");
            S.Refresh();
            Models.Refresh();
            Draw.Init();
            Fx.Init(gameObject);
            Voice.Dir = Path.Combine(Paths.GameRootPath, "RavenSense sounds");
            Directory.CreateDirectory(Voice.Dir);
            Voice.Error = m => Logger.LogWarning(m);
            Try("kill voice", () => Voice.Init(gameObject));
            S.VoiceDo = i =>
            {
                if (i == 0) Voice.Test();
                else if (i == 1) System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo { FileName = Voice.Dir, UseShellExecute = true });
                else { Voice.Load(); Hud.Log("Sounds reloaded"); }
            };

            var h = new Harmony("ravensense");
            int good = 0;
            foreach (var t in typeof(Plugin).Assembly.GetTypes().Where(t => t.GetCustomAttributes(typeof(HarmonyPatch), false).Length > 0))
                try { h.CreateClassProcessor(t).Patch(); good++; }
                catch (Exception e) { Logger.LogError(t.Name + " did not hook: " + e.Message); }
            Logger.LogInfo($"Ready, {good} hooks. Insert opens the menu, Mouse5 is third person.");
            Camera.onPreCull += PreCull;
            Camera.onPostRender += PostRender;
            Hud.Now = Time.unscaledTime;
            Hud.Log("RavenSense loaded, press " + Menu.KeyText(S.MenuKey.B.Key) + " for the menu");
        }

        static readonly List<string> rows = new List<string>();
        static readonly List<Info> rowInfo = new List<Info>();

        static void Flag(int f)
        {
            if (f == 3) { foreach (var i in Game.Infos.Values) i.White = i.Prio = i.BodyOnly = false; return; }
            if (S.PlrList.Sel >= rowInfo.Count) return;
            var p = rowInfo[S.PlrList.Sel];
            if (f == 0) p.White = !p.White; else if (f == 1) p.Prio = !p.Prio; else p.BodyOnly = !p.BodyOnly;
        }

        static void Rows()
        {
            rows.Clear(); rowInfo.Clear();
            foreach (var i in Game.Infos.Values.Where(x => x.A != null && x.A != Game.Me && x.A.team != Game.Me.team).OrderBy(x => x.Name))
            {
                rowInfo.Add(i);
                rows.Add(i.Name + (i.White ? "  [safe]" : "") + (i.Prio ? "  [priority]" : "") + (i.BodyOnly ? "  [body]" : ""));
            }
        }

        bool Try(string what, Action a)
        {
            try { a(); return true; }
            catch (Exception e) when (seen.Add(what + e.GetType().Name + e.TargetSite?.Name)) { Logger.LogError(what + ": " + e); return false; }
            catch (Exception) { return false; }
        }

        void Update()
        {
            if (off) return;
            Hud.Now = Time.unscaledTime;
            Hud.Fps = Mathf.Lerp(Hud.Fps, 1 / Mathf.Max(Time.unscaledDeltaTime, 1e-4f), 0.05f);
            In.Poll(Menu.WantKey);
            Menu.Run();
            if (!Menu.Typing) foreach (var b in Opts.Binds) b.B.Tick();
            if (Menu.Open != open)
            {
                open = Menu.Open;
                if (open) Models.Refresh();
                if (open) { oldLock = Cursor.lockState; oldCursor = Cursor.visible; }
                else { Cursor.lockState = oldLock; Cursor.visible = oldCursor; }
                SteelInput.SetScrollEnabled(!open);
            }
            if (open) { Cursor.lockState = CursorLockMode.None; Cursor.visible = true; }

            bool was = Game.Ready;
            Try("game", Game.Tick);
            if (was && !Game.Ready) { Fx.Reset(); Aim.Reset(); PSpawn.Reset(); Models.Reset(); Voice.Reset(); Esp.Nades.Clear(); }
            Try("movement", Motion.Tick);
            Try("kill voice", Voice.Tick);
            if (!Game.Ready) return;
            if (open && Menu.TabIx == Opts.Tabs.FindIndex(t => t.Name == "Players")) Rows();
            Try("anti-aim", AntiAim.Tick);
            Try("aimbot", Aim.Tick);
            Try("cheats", Cheats.Tick);
            Try("effects", Fx.Tick);
        }

        void FixedUpdate() { if (!off && Game.Ready) Try("vehicle", Cheats.Fixed); }

        void LateUpdate()
        {
            if (off) return;
            Try("view", View.Tick);
            if (!Game.Ready) return;
            Try("anti-aim pose", () => AntiAim.Apply(false));
            Try("models", Models.Tick);
            if (S.Radar.V)
            {
                var d = ActorManager.instance.actorData;
                foreach (var e in Game.Enemies)
                {
                    int i = e.A.actorIndex;
                    var x = d[i];
                    x.visibleOnMinimap = true;
                    d[i] = x;
                }
            }
            Try("hands", Fx.Hands);
        }

        void PreCull(Camera c)
        {
            if (!Game.Ready || Game.Ctl == null) return;
            bool main = c == Game.Ctl.GetActiveCamera();
            bool sky = BackgroundCamera.instance != null && c.gameObject == BackgroundCamera.instance.gameObject || SceneryCamera.instance != null && c == SceneryCamera.instance.camera;
            if (!main && !sky && c != Game.Ctl.fpViewModelCamera) return;
            Try("world", () => World.Set(c));
            if (!main) return;
            Game.Cam = c;
            Try("third person", () => View.Place(c));
            Try("3D effects", () => Fx.Build(c));
        }

        void PostRender(Camera c) => World.Undo();

        void OnGUI()
        {
            if (off || Event.current.type != EventType.Repaint) return;
            GUI.depth = -1000;
            Draw.Begin();
            if (Game.Ready && Game.Cam != null && !GameManager.IsPaused()) Try("esp", Esp.Render);
            Try("hud", () => Hud.Screen(Screen.width, Screen.height, Game.Me != null ? Game.Me.name : "player"));
            Draw.End(0);
            Draw.Begin();
            Try("menu", Menu.Render);
            Draw.End(1);
            In.EndFrame();
        }

        void OnDestroy()
        {
            if (off) return;
            Camera.onPreCull -= PreCull;
            Camera.onPostRender -= PostRender;
            World.Undo();
        }
    }
}
