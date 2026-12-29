using System;
using System.Collections.Generic;
using System.IO;
using UnityEngine;
using UnityEngine.EventSystems;

namespace KerbalSense
{
    [KSPAddon(KSPAddon.Startup.Instantly, true)]
    public class Plugin : MonoBehaviour
    {
        const string Hold = "KerbalSenseMenu";
        const ControlTypes OverMenu = ControlTypes.CAMERACONTROLS | ControlTypes.TWEAKABLES_ANYCONTROL | ControlTypes.TWEAKABLES_FULLONLY | ControlTypes.KSC_FACILITIES | ControlTypes.KSC_UI | ControlTypes.MAIN_MENU | ControlTypes.TARGETING
            | ControlTypes.MANNODE_ADDEDIT | ControlTypes.MANNODE_DELETE | ControlTypes.EDITOR_ICON_HOVER | ControlTypes.EDITOR_ICON_PICK | ControlTypes.EDITOR_PAD_PICK_PLACE | ControlTypes.EDITOR_PAD_PICK_COPY | ControlTypes.EDITOR_GIZMO_TOOLS;
        public static int Errors;
        bool due, zapped;
        ControlTypes held;
        readonly HashSet<string> seen = new HashSet<string>();

        // The key presses belong to something else: the menu, a text box or a paused game.
        public static bool Quiet
        {
            get
            {
                if (Menu.Busy || FlightDriver.Pause) return true;
                var o = EventSystem.current ? EventSystem.current.currentSelectedGameObject : null;
                return o && (o.GetComponent<TMPro.TMP_InputField>() || o.GetComponent<UnityEngine.UI.InputField>());
            }
        }

        void Start()
        {
            DontDestroyOnLoad(gameObject);
            // KSP skips PluginData folders when it looks for part configs, so saved settings can't confuse it.
            Opts.Dir = Path.Combine(Path.GetDirectoryName(typeof(Plugin).Assembly.Location), "PluginData");
            Directory.CreateDirectory(Opts.Dir);
            S.Log = s => Hud.Log(s);
            S.Do = s => Try(s, () => Do(s));
            Opts.LoadFile("default");
            S.Refresh();
            Draw.Init();
            Canvas.willRenderCanvases += Overlay;
            Hud.Now = Time.unscaledTime;
            Hud.Log("KerbalSense loaded, press " + Menu.KeyText(S.MenuKey.B.Key) + " for the menu");
            Debug.Log("[KerbalSense] Ready");
        }

        static void Do(string s)
        {
            switch (s)
            {
                case "money": case "science": case "rep": case "tech": case "build": case "contracts": World.Career(s); return;
                case "revive": case "levels": case "hire": case "brave": World.Crew(s); return;
                case "hour": World.Skip(3600); return;
                case "day": World.Skip(FlightGlobals.GetHomeBody() ? FlightGlobals.GetHomeBody().solarDayLength : 21600); return;
                case "nowarp": if (TimeWarp.fetch) { TimeWarp.fetch.CancelAutoWarp(0); TimeWarp.SetRate(0, true); } return;
            }
            if (!HighLogic.LoadedSceneIsFlight || !FlightGlobals.ready || !FlightGlobals.ActiveVessel) { Hud.Log("Fly a ship first"); return; }
            Vessel v;
            switch (s)
            {
                case "fill": Ship.Fill(FlightGlobals.ActiveVessel); break;
                case "orbit": Tele.Orbit(); break;
                case "land": Tele.Land(); break;
                case "undo": Tele.Undo(); break;
                case "save": Tele.Save(); break;
                case "back": Tele.Back(); break;
                case "circle": Tele.Shape(false); break;
                case "flip": Tele.Shape(true); break;
                case "shipgo": if (v = World.Picked()) Tele.To(v); break;
                case "shipmatch": if (v = World.Picked()) Move.Match(v); break;
                case "shipfly": if (v = World.Picked()) FlightGlobals.SetActiveVessel(v); break;
                case "shiptarget": if (v = World.Picked()) { FlightGlobals.fetch.SetVesselTarget(v); Hud.Log("Target is " + v.GetDisplayName()); } break;
                case "shipfill": if (v = World.Picked()) Ship.Fill(v); break;
                case "shipboom": if (v = World.Picked()) World.Boom(v); break;
            }
        }

        void Try(string what, Action a)
        {
            try { a(); }
            catch (Exception e)
            {
                Errors++;
                if (seen.Add(what + e.GetType().Name + e.TargetSite?.Name)) Debug.LogError("[KerbalSense] " + what + ": " + e);
            }
        }

        static bool Flight => HighLogic.LoadedSceneIsFlight && FlightGlobals.ready && FlightGlobals.ActiveVessel;

        void Update()
        {
            Hud.Now = Time.unscaledTime;
            Hud.Fps = Mathf.Lerp(Hud.Fps, 1 / Mathf.Max(Time.unscaledDeltaTime, 1e-4f), 0.05f);
            In.Poll(Menu.WantKey);
            if (!Menu.Typing) Menu.Run();
            Draw.Block(Menu.Open, Menu.Area);
            var want = Menu.Busy ? ControlTypes.All : Menu.Mouse ? OverMenu : ControlTypes.None;
            if (want != held)
            {
                held = want;
                if (want == ControlTypes.None) InputLockManager.RemoveControlLock(Hold); else InputLockManager.SetControlLock(want, Hold);
            }
            bool quiet = Quiet;
            foreach (var b in Opts.Binds) if (!quiet) b.B.Tick(); else if (b.B.Mode == BindMode.Hold) b.B.Active = false;

            Try("world", World.Tick);
            Try("planets", Tele.Tick);
            if (!Flight) { Move.Reset(); Hud.Info.Clear(); return; }
            Try("ship", Ship.Tick);
            Try("fly", Move.Tick);
            Try("info", Hud.Refresh);
            bool zap = S.Zap.On && Mouse.HoveredPart && !Menu.Mouse;
            if (zap && !zapped) Try("zap", () => Mouse.HoveredPart.explode());
            zapped = S.Zap.On;
        }

        void FixedUpdate()
        {
            if (!Flight) return;
            Try("fuel", Ship.Fixed);
            Try("fly physics", Move.Fixed);
        }

        void LateUpdate()
        {
            due = true;
            if (Flight) Try("glow", Esp.Glow);
        }

        void Overlay()
        {
            if (!due) return;
            due = false;
            Draw.Begin();
            if (Flight) Try("esp", Esp.Render);
            Try("hud", () => { Hud.Screen(Screen.width, Screen.height); if (Flight) Hud.InfoPanel(Screen.width); });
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
