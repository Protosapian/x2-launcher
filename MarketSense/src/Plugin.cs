using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using BepInEx;
using BepInEx.Logging;
using BepInEx.Unity.IL2CPP;
using HarmonyLib;
using UnityEngine;

namespace MarketSense
{
    [BepInPlugin("marketsense", "MarketSense", "1.0.0")]
    public class Plugin : BasePlugin
    {
        public static ManualLogSource Out;
        public static int Errors;
        static readonly HashSet<string> seen = new HashSet<string>();

        public override void Load()
        {
            Out = Log;
            Opts.Dir = Path.Combine(Paths.ConfigPath, "MarketSense");
            Directory.CreateDirectory(Opts.Dir);
            S.Log = s => Hud.Log(s);
            S.Do = s =>
            {
                if (!Game.Ready) Hud.Log("Load your store first");
                else if (!Game.Host) Hud.Log("Only works in your own store");
                else Try(s, () => Do(s));
            };
            Opts.LoadFile("default");
            S.Refresh();
            var h = new Harmony("marketsense");
            int good = 0;
            foreach (var t in typeof(Plugin).Assembly.GetTypes().Where(t => t.GetCustomAttributes(typeof(HarmonyPatch), false).Length > 0))
                try { h.CreateClassProcessor(t).Patch(); good++; }
                catch (Exception e) { Errors++; Log.LogError(t.Name + " did not hook: " + e.Message); }
            AddComponent<Loop>();
            Log.LogInfo($"Ready, {good} hooks. Insert opens the menu.");
        }

        static void Do(string s)
        {
            switch (s)
            {
                case "max money": Cash.Set(Cash.Max); break;
                case "add money": Cash.Typed(false); break;
                case "set money": Cash.Typed(true); break;
                case "max level": Cash.Level(100); break;
                case "set level": Cash.Level((int)S.Lvl.V); break;
                case "add points": Cash.Points(500); break;
                case "licenses": Cash.Licenses(); break;
                case "grow store": Cash.Store(false); break;
                case "max store": Cash.Store(true); break;
                case "grow storage": Cash.Storage(false); break;
                case "max storage": Cash.Storage(true); break;
                case "refill": Stock.FillNow(); break;
                case "fill shelves": Stock.FillAll(); break;
                case "fill racks": Stock.Racks(); break;
                case "clear shelves": Stock.Clear(); break;
                case "prices": Stock.SetPrices(true); break;
                case "customer": World.Customers(1); break;
                case "customers": World.Customers(10); break;
                case "shoplifter": World.Thief(); break;
                case "clean": World.CleanNow(); break;
            }
        }

        public static void Try(string what, Action a)
        {
            try { a(); }
            catch (Exception e)
            {
                Errors++;
                if (seen.Add(what + e.GetType().Name + e.TargetSite?.Name)) Out.LogError(what + ": " + e);
            }
        }
    }

    public class Loop : MonoBehaviour
    {
        public Loop(IntPtr p) : base(p) { }
        bool up, was, due;
        float info;

        void Update()
        {
            if (!up)
            {
                up = true;
                Draw.Init();
                Canvas.add_preWillRenderCanvases((Canvas.WillRenderCanvases)(Action)Overlay);
                Hud.Now = Time.unscaledTime;
                Hud.Log("MarketSense loaded, press " + Menu.KeyText(S.MenuKey.B.Key) + " for the menu");
            }
            Hud.Now = Time.unscaledTime;
            Hud.Fps = Mathf.Lerp(Hud.Fps, 1 / Mathf.Max(Time.unscaledDeltaTime, 1e-4f), 0.05f);
            In.Poll(Menu.WantKey);
            if (!Menu.Typing) Menu.Run();
            Draw.Block(Menu.Open, Menu.Area);
            Plugin.Try("focus", Focus.Tick);
            bool typing = Menu.Busy || Typing;
            foreach (var b in Opts.Binds) if (!typing) b.B.Tick(); else if (b.B.Mode == BindMode.Hold) b.B.Active = false;

            Plugin.Try("game", () => Game.Tick());
            if (!Game.Ready)
            {
                if (was) { Stock.Reset(); Tills.Reset(); World.Reset(); Me.Reset(); Esp.Reset(); Focus.Forget(); Hud.Info.Clear(); }
                was = false;
                return;
            }
            was = true;
            Plugin.Try("stock", Stock.Tick);
            if (Game.Host)
            {
                Plugin.Try("money", Cash.Tick);
                Plugin.Try("checkout", Tills.Tick);
                Plugin.Try("world", World.Tick);
                Plugin.Try("player", Me.Tick);
            }
            if (Time.unscaledTime < info || !S.Stats.V) return;
            info = Time.unscaledTime + 0.25f;
            Plugin.Try("panel", Panel);
        }

        // Typing a store name or a price in the game must not set off hotkeys.
        static bool Typing
        {
            get
            {
                var e = UnityEngine.EventSystems.EventSystem.current;
                var o = e ? e.currentSelectedGameObject : null;
                var t = o ? o.GetComponent<TMPro.TMP_InputField>() : null;
                return t && t.isFocused;
            }
        }

        static void Panel()
        {
            Hud.Info.Clear();
            void Row(string k, string v) => Hud.Info.Add(new KeyValuePair<string, string>(k, v));
            Row("money", "$" + Game.Get<MoneyManager>().Money.ToString("N0", CultureInfo.InvariantCulture));
            Row("store level", Game.Get<StoreLevelManager>().CurrentLevel.ToString());
            var c = Game.Get<CustomerManager>();
            if (c) Row("customers", c.ActiveCustomers.Count.ToString());
            Row("in line", Tills.Waiting.ToString());
            Row("auto checkouts", Tills.Served.ToString());
            Row("empty shelves", Stock.Empty + "/" + Stock.Labeled);
        }

        void LateUpdate() => due = true;

        void Overlay()
        {
            if (!due) return;
            due = false;
            Draw.Begin();
            if (Game.Ready) Plugin.Try("esp", Esp.Render);
            Plugin.Try("hud", () => { Hud.Screen(Screen.width, Screen.height); if (Game.Ready) Hud.InfoPanel(Screen.width); });
            Plugin.Try("overlay", Draw.End);
            Draw.Begin();
            Plugin.Try("menu", Menu.Render);
            Plugin.Try("menu overlay", Draw.End);
            Draw.Frame();
            In.EndFrame();
        }
    }
}
