using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using BepInEx;
using HarmonyLib;
using UnityEngine;

namespace PeopleSense
{
    [BepInPlugin("peoplesense", "PeopleSense", "1.0.0")]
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
            Opts.Dir = Path.Combine(Paths.ConfigPath, "PeopleSense");
            Directory.CreateDirectory(Opts.Dir);
            S.Log = s => Hud.Log(s);
            S.Do = s => { if (Game.Ready) Try(s, () => Do(s)); else Hud.Log("Open a map first"); };
            Opts.LoadFile("default");
            S.Refresh();
            Draw.Init();

            var h = new Harmony("peoplesense");
            int good = 0;
            foreach (var t in typeof(Plugin).Assembly.GetTypes().Where(t => t.GetCustomAttributes(typeof(HarmonyPatch), false).Length > 0))
                try { h.CreateClassProcessor(t).Patch(); good++; }
                catch (Exception e) { Errors++; Logger.LogError(t.Name + " did not hook: " + e.Message); }
            Logger.LogInfo($"Ready, {good} hooks. Insert opens the menu.");
            Canvas.willRenderCanvases += Overlay;
            Hud.Now = Time.unscaledTime;
            Hud.Log("PeopleSense loaded, press " + Menu.KeyText(S.MenuKey.B.Key) + " for the menu");
        }

        static void Do(string s)
        {
            switch (s)
            {
                case "play": Play.Toggle(); break;
                case "pause": Game.G.TogglePaused(); break;
                case "step": Clock.Step(); break;
                case "mark": Tape.Mark(); break;
                case "back": Tape.Back(); break;
                case "pick": Man.Pick(); break;
                case "unpick": Game.Picked.Clear(); break;
                case "act": Man.Act(); break;
                case "spawnmid": Things.Spawn(Things.Middle()); break;
                case "armed": Things.Armed(); break;
                case "give": Things.Give(); break;
                case "teams": Things.Teams(); break;
                case "shoot": Things.Shoot(); break;
                case "cleardead": Things.Clear(false, true, false); break;
                case "clearpeople": Things.Clear(true, false, false); break;
                case "clearobjects": Things.Clear(false, false, true); break;
                case "clearall": Things.Clear(true, false, true); Things.Debris(); break;
                case "cleardebris": Things.Debris(); break;
                case "freezeall": Things.FreezeAll(); break;
                case "unfreezeall": Things.UnfreezeAll(); break;
                case "fireall": Things.Fire(true); break;
                case "outall": Things.Fire(false); break;
                case "launchall": Things.Launch(); break;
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

        static bool Quiet => Menu.Busy || Game.Ready && (Game.G.GetPausedMenu() || DialogBox.IsAnyDialogboxOpen || Global.ActiveUiBlock || TriggerEditorBehaviour.IsBeingEdited);

        void Update()
        {
            Hud.Now = Time.unscaledTime;
            Hud.Fps = Mathf.Lerp(Hud.Fps, 1 / Mathf.Max(Time.unscaledDeltaTime, 1e-4f), 0.05f);
            In.Poll(Menu.WantKey);
            if (!Menu.Typing) Menu.Run();
            Draw.Block(Menu.Open, Menu.Area);
            foreach (var b in Opts.Binds) if (!Quiet) b.B.Tick(); else if (b.B.Mode == BindMode.Hold) b.B.Active = false;

            if (!Game.Tick()) { Play.Reset(); Power.Reset(); Clock.Reset(); Man.Reset(); Things.Reset(); Sky.Reset(); Army.Reset(); Hud.Info.Clear(); }
            if (!Game.Ready) return;
            Try("play", Play.Tick);
            Try("time", Clock.Tick);
            Try("powers", Power.Tick);
            Try("people", Man.Tick);
            Try("things", Things.Tick);
            Try("world", Sky.Tick);
            if (Time.unscaledTime < info) return;
            info = Time.unscaledTime + 0.25f;
            Hud.Info.Clear();
            int alive = Game.People.Count(p => p && p.IsAlive());
            void Row(string k, string v) => Hud.Info.Add(new KeyValuePair<string, string>(k, v));
            Row("people alive", alive.ToString());
            Row("people dead", (Game.People.Count - alive).ToString());
            Row("parts in the world", Game.Things.Count.ToString());
            Row("time speed", Mathf.RoundToInt(Time.timeScale * 100) + "%");
            if (S.Rew.V) Row("can rewind", Tape.Length.ToString("0.0") + "s");
        }

        void FixedUpdate()
        {
            if (!Game.Ready || Game.G != Global.main) return;
            Clock.Fixed();
            Try("rewind", Tape.Fixed);
            Try("play physics", Play.Fixed);
            Try("power physics", Power.Fixed);
            Try("fight", Army.Fixed);
        }

        void LateUpdate()
        {
            due = true;
            if (Game.Ready) Clock.Late();
        }

        void Overlay()
        {
            if (!due) return;
            due = false;
            bool world = Game.Ready && Game.G && !Game.G.GetPausedMenu();
            Draw.Begin();
            if (world)
            {
                if (Clock.Stopped && S.StopTint.V) Draw.Rect(0, 0, Screen.width, Screen.height, S.StopC.C);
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
