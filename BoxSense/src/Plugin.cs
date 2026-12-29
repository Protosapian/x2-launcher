using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using BepInEx;
using HarmonyLib;
using UnityEngine;

namespace BoxSense
{
    [BepInPlugin("boxsense", "BoxSense", "1.0.0")]
    public class Plugin : BaseUnityPlugin
    {
        public static Plugin Me;
        public static int Errors;
        bool due;
        float info;
        readonly HashSet<string> seen = new HashSet<string>();

        void Start()
        {
            Me = this;
            DontDestroyOnLoad(gameObject);
            gameObject.hideFlags = HideFlags.HideAndDontSave;
            Opts.Dir = Path.Combine(Paths.ConfigPath, "BoxSense");
            Directory.CreateDirectory(Opts.Dir);
            S.Log = s => Hud.Log(s);
            S.Do = s => { if (W.Ready) Try(s, () => Do(s)); else Hud.Log("Open a world first"); };
            Opts.LoadFile("default");
            S.Refresh();
            Draw.Init();

            var h = new Harmony("boxsense");
            int good = 0;
            foreach (var t in typeof(Plugin).Assembly.GetTypes().Where(t => t.GetCustomAttributes(typeof(HarmonyPatch), false).Length > 0))
                try { h.CreateClassProcessor(t).Patch(); good++; }
                catch (Exception e) { Errors++; Logger.LogError(t.Name + " did not hook: " + e.Message); }
            Logger.LogInfo($"Ready, {good} hooks. Insert opens the menu.");
            Canvas.willRenderCanvases += Overlay;
            Hud.Now = Time.unscaledTime;
            Hud.Log("BoxSense loaded, press " + Menu.KeyText(S.MenuKey.B.Key) + " for the menu");
        }

        static void Do(string s)
        {
            switch (s)
            {
                case "pause": global::Config.paused = !global::Config.paused; break;
                case "act": Units.Group(); break;
                case "unmark": W.Marked.Clear(); break;
                case "trait+": Units.Trait(true); break;
                case "trait-": Units.Trait(false); break;
                case "spawnmid": Spawner.Middle(); break;
                case "killmob": Sky.Cull(false); break;
                case "killanimal": Sky.Cull(true); break;
                case "ruins": Sky.Ruins(); break;
                case "fires": Sky.Fires(); break;
                case "age": Sky.Age(true); break;
                case "res": Sky.Resources(); break;
                case "finish": Sky.Finish(); break;
                case "upgrade": Sky.Upgrade(); break;
                case "war": Sky.War(); break;
                case "peace": Sky.Peace(); break;
            }
        }

        void Try(string what, Action a)
        {
            try { a(); }
            catch (Exception e)
            {
                Errors++;
                if (seen.Add(what + e.GetType().Name + e.TargetSite?.Name)) Logger.LogError(what + ": " + e);
            }
        }

        static bool Quiet => Menu.Busy || W.Ready && (ScrollWindow.isWindowActive() || AssetManager.hotkey_library.isInputActive());
        bool was;

        void Update()
        {
            Hud.Now = Time.unscaledTime;
            Hud.Fps = Mathf.Lerp(Hud.Fps, 1 / Mathf.Max(Time.unscaledDeltaTime, 1e-4f), 0.05f);
            In.Poll(Menu.WantKey);
            if (!Menu.Typing) Menu.Run();
            Draw.Block(Menu.Open, Menu.Area);
            foreach (var b in Opts.Binds) if (!Quiet) b.B.Tick(); else if (b.B.Mode == BindMode.Hold) b.B.Active = false;

            if (!W.Ready)
            {
                if (was) { Power.Reset(); Units.Reset(); Spawner.Reset(); Hud.Info.Clear(); }
                was = false;
                return;
            }
            was = true;
            Try("time", Sky.Tick);
            Try("powers", Power.Tick);
            Try("units", Units.Tick);
            Try("spawn", Spawner.Tick);
            if (Time.unscaledTime < info) return;
            info = Time.unscaledTime + 0.5f;
            Hud.Info.Clear();
            void Row(string k, string v) => Hud.Info.Add(new KeyValuePair<string, string>(k, v));
            Row("units", W.M.units.Count.ToString());
            Row("kingdoms", W.M.kingdoms.Count.ToString());
            Row("towns", W.M.cities.Count.ToString());
            Row("wars", W.M.wars.Count.ToString());
            Row("buildings", W.M.buildings.Count.ToString());
            if (W.Marked.Count > 0) Row("marked", W.Marked.Count.ToString());
        }

        void LateUpdate() => due = true;

        void Overlay()
        {
            if (!due) return;
            due = false;
            bool world = W.Ready && !ScrollWindow.isWindowActive();
            Draw.Begin();
            if (world)
            {
                Try("esp", Esp.Render);
                Try("effects", Power.Render);
            }
            Try("hud", () => { Hud.Screen(Screen.width, Screen.height); if (world) Hud.InfoPanel(Screen.width); });
            Try("overlay", Draw.End);
            Draw.Begin();
            Try("menu", Menu.Render);
            Try("menu overlay", Draw.End);
            Draw.Frame();
            In.EndFrame();
        }

        void OnDestroy() => Canvas.willRenderCanvases -= Overlay;
    }
}
