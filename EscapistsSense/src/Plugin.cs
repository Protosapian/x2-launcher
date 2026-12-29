using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using BepInEx;
using HarmonyLib;
using UnityEngine;

namespace EscapistsSense
{
    [BepInPlugin("escapistssense", "EscapistsSense", "1.0.0")]
    public class Plugin : BaseUnityPlugin
    {
        public static int Errors;
        bool due, was, cursor;
        float info;
        readonly HashSet<string> seen = new HashSet<string>();

        void Start()
        {
            DontDestroyOnLoad(gameObject);
            gameObject.hideFlags = HideFlags.HideAndDontSave;
            Opts.Dir = Path.Combine(Paths.ConfigPath, "EscapistsSense");
            Directory.CreateDirectory(Opts.Dir);
            S.Log = s => Hud.Log(s);
            S.Do = s => { if (Game.Ready) Try(s, () => Do(s)); else Hud.Log(Game.Why); };
            Opts.LoadFile("default");
            S.Refresh();
            Draw.Init();

            var h = new Harmony("escapistssense");
            int good = 0;
            foreach (var t in typeof(Plugin).Assembly.GetTypes().Where(t => t.GetCustomAttributes(typeof(HarmonyPatch), false).Length > 0))
                try { h.CreateClassProcessor(t).Patch(); good++; }
                catch (Exception e) { Errors++; Logger.LogError(t.Name + " did not hook: " + e.Message); }
            Logger.LogInfo($"Ready, {good} hooks. Insert opens the menu.");
            Canvas.willRenderCanvases += Overlay;
            Hud.Now = Time.unscaledTime;
            Hud.Log("EscapistsSense loaded, press " + Menu.KeyText(S.MenuKey.B.Key) + " for the menu");
        }

        static void Do(string s)
        {
            switch (s)
            {
                case "getup": Body.GetUp(); break;
                case "stats": Body.Stats(); S.Log("Stats set"); break;
                case "money": Body.Money(); S.Log("Money set"); break;
                case "goto": Body.Goto(); break;
                case "floorup": Body.Floor(1); break;
                case "floordown": Body.Floor(-1); break;
                case "mark": Body.Mark(); break;
                case "back": Body.Back(); break;
                case "job": Body.Job(); break;
                case "stars": PrisonAlertnessManager.GetInstance().SetAlertness_Quest((PrisonAlertness)(int)(S.StarV.V * 2)); S.Log("Security set"); break;
                case "free": Law.Free(); break;
                case "endlock": SolitaryManager.GetInstance().SetLockdownActive_Quest(false); S.Log("Lockdown ended"); break;
                case "act": Law.Act(); break;
                case "give": Stuff.Pick(); break;
                case "make": Stuff.Make(false); break;
                case "parts": Stuff.Make(true); break;
                case "repair": Stuff.Repair(); break;
                case "dupe": Stuff.Dupe(); break;
                case "empty": Stuff.Empty(); break;
                case "time": World.SetTime((int)S.Hour.V, (int)S.Min.V, false); break;
                case "next": World.Next(); break;
                case "day": World.SetTime(8, 0, true); break;
                case "open": World.Hold(true); break;
                case "shut": World.Hold(false); break;
                case "volts": World.Fences(); break;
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

        void Update()
        {
            Hud.Now = Time.unscaledTime;
            Hud.Fps = Mathf.Lerp(Hud.Fps, 1 / Mathf.Max(Time.unscaledDeltaTime, 1e-4f), 0.05f);
            In.Poll(Menu.WantKey);
            if (!Menu.Typing) Menu.Run();
            Draw.Block(Menu.Open, Menu.Area);
            foreach (var b in Opts.Binds) if (!Menu.Busy) b.B.Tick(); else if (b.B.Mode == BindMode.Hold) b.B.Active = false;

            if (!Game.Tick())
            {
                if (was) { Try("reset", World.Reset); Try("reset", Body.Reset); Try("reset", Law.Reset); Try("reset", Stuff.Reset); Try("reset", Esp.Reset); Hud.Info.Clear(); }
                was = false;
                return;
            }
            was = true;
            Try("player", Body.Tick);
            Try("guards", Law.Tick);
            Try("items", Stuff.Tick);
            Try("world", World.Tick);
            if (Time.unscaledTime < info) return;
            info = Time.unscaledTime + 0.25f;
            Try("info", Info);
        }

        static new void Info()
        {
            Hud.Info.Clear();
            void Row(string k, string v) => Hud.Info.Add(new KeyValuePair<string, string>(k, v));
            var r = RoutineManager.GetInstance();
            Row("clock", r.TimeHourPart.ToString("00") + ":" + r.TimeMinutePart.ToString("00") + (r.IsTimeFrozen() ? " (frozen)" : ""));
            var c = r.GetCurrentRoutine();
            if (c != null) { Localization.Get(c.m_LocalizationTag, out string name); Row("now", name); }
            Row("guard heat", Mathf.RoundToInt(Game.Me.m_CharacterStats.Heat).ToString());
            if (PrisonAlertnessManager.GetInstance()) Row("security", ((int)PrisonAlertnessManager.GetInstance().GetCurrentAlertness() / 2f).ToString("0.#") + " stars");
            Row("guards after you", Character.GetAllCharacters().Count(g => g && Game.Law(g) && g.m_CharacterTarget && g.m_CharacterTarget == Game.Me).ToString());
        }

        void LateUpdate()
        {
            due = true;
            if (Menu.Open && !Cursor.visible) { cursor = true; Cursor.visible = true; }
            else if (!Menu.Open && cursor) { cursor = false; Cursor.visible = false; }
        }

        void Overlay()
        {
            if (!due) return;
            due = false;
            Draw.Begin();
            if (Game.Ready) Try("esp", Esp.Render);
            Try("hud", () => { Hud.Screen(Screen.width, Screen.height); if (Game.Ready) Hud.InfoPanel(Screen.width); });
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
