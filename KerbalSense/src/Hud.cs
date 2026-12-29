using System;
using System.Collections.Generic;
using UnityEngine;

namespace KerbalSense
{
    public static class Hud
    {
        class LogLine { public string Text; public Color32 C; public float T; }
        static readonly List<LogLine> logs = new List<LogLine>();
        public static float Now, Fps;
        public static readonly List<KeyValuePair<string, string>> Info = new List<KeyValuePair<string, string>>();

        public static void Log(string s) => Log(s, S.Accent.C);
        public static void Log(string s, Color c)
        {
            logs.Add(new LogLine { Text = s, C = c, T = Now });
            if (logs.Count > 9) logs.RemoveAt(0);
        }

        public static string Far(double m) => Math.Abs(m) < 1000 ? m.ToString("0") + " m" : Math.Abs(m) < 1e6 ? (m / 1000).ToString("0.0") + " km" : Math.Abs(m) < 1e9 ? (m / 1e6).ToString("0.0") + " Mm" : (m / 1e9).ToString("0.0") + " Gm";
        public static string Pace(double v) => v < 10000 ? v.ToString("0") + " m/s" : (v / 1000).ToString("0.0") + " km/s";

        public static float FuelOf(Vessel v)
        {
            double have = 0, max = 0;
            foreach (var p in v.parts)
                for (int i = 0; i < p.Resources.Count; i++)
                {
                    var r = p.Resources[i];
                    if (r.resourceName != "LiquidFuel" && r.resourceName != "Oxidizer" && r.resourceName != "SolidFuel" && r.resourceName != "XenonGas") continue;
                    have += r.amount; max += r.maxAmount;
                }
            return max > 0 ? (float)(have / max) : -1;
        }

        static float next;
        public static void Refresh()
        {
            if (!S.Stats.V || Now < next) return;
            next = Now + 0.2f;
            Info.Clear();
            var v = FlightGlobals.ActiveVessel;
            void Row(string k, string t) => Info.Add(new KeyValuePair<string, string>(k, t));
            Row("at", v.mainBody.bodyName);
            Row("height", Far(v.altitude));
            if (v.mainBody.hasSolidSurface) Row("above ground", Far(v.radarAltitude));
            Row("ground speed", Pace(v.srfSpeed));
            Row("up / down", v.verticalSpeed.ToString("0") + " m/s");
            if (!v.LandedOrSplashed)
            {
                Row("orbit speed", Pace(v.obt_speed));
                Row("lowest point", Far(v.orbit.PeA));
                Row("highest point", v.orbit.eccentricity < 1 ? Far(v.orbit.ApA) : "leaving");
            }
            Row("G force", v.geeForce.ToString("0.0"));
            float f = FuelOf(v);
            if (f >= 0) Row("fuel", Mathf.RoundToInt(f * 100) + "%");
            if (v.isEVA) return;
            float push = 0;
            foreach (var p in v.parts) foreach (var m in p.Modules) if (m is ModuleEngines e) push += e.finalThrust;
            double g = v.mainBody.gravParameter / (v.CoMD - v.mainBody.position).sqrMagnitude;
            if (push > 0) Row("push vs weight", (push / (v.GetTotalMass() * g)).ToString("0.0") + "x");
        }

        static Color32 Fade(Color c, float a) { c.a *= a; return c; }

        static void Panel(float x, float y, float w, float h)
        {
            int[] e = { 12, 60, 40, 60 };
            for (int i = 0; i < 4; i++) Draw.Frame(x + i, y + i, w - i * 2, h - i * 2, new Color32((byte)e[i], (byte)e[i], (byte)e[i], 255));
            Draw.Rect(x + 4, y + 4, w - 8, h - 8, new Color32(16, 16, 16, 255));
            for (int i = 0; i < 3; i++)
            {
                float s = (w - 8) / 3;
                Color A(int k) => Color.HSVToRGB(Mathf.Repeat(Now * 0.08f + k * 0.16f, 1), 0.65f, 0.9f);
                Draw.GradH(x + 4 + i * s, y + 4, s, 1, A(i), A(i + 1));
            }
        }

        public static void Screen(float W, float H)
        {
            if (S.Water.V)
            {
                string a = "kerbal", b = "sense", rest = $" | {Mathf.RoundToInt(Fps)} fps | {DateTime.Now:HH:mm}";
                float wa = Draw.Width(a, 11, true), wb = Draw.Width(b, 11, true), w = wa + wb + Draw.Width(rest) + 22;
                Panel(W - w - 12, 48, w, 26);
                Draw.Text(W - w - 1, 54, a, Color.white, 11, true);
                Draw.Text(W - w - 1 + wa, 54, b, S.Accent.C, 11, true);
                Draw.Text(W - w - 1 + wa + wb, 54, rest, new Color32(205, 205, 205, 255));
            }
            if (S.KeyList.V)
            {
                float y = 48, hx = W - 424; bool head = false;
                foreach (var c in Opts.Binds)
                {
                    if (!c.On || c.B.Mode == BindMode.AlwaysOn || c.B.Mode == BindMode.HoldOff || c == S.MenuKey) continue;
                    if (!head) { Panel(hx, y, 200, 24); Draw.Text(hx + 100, y + 6, "hotkeys", new Color32(205, 205, 205, 255), 11, true, 1); y += 28; head = true; }
                    Draw.Text(hx + 6, y, c.Label, Color.white, 11, false, 0, true);
                    Draw.Text(hx + 194, y, "[" + Menu.KeyText(c.B.Key) + "]", new Color32(180, 180, 180, 255), 11, false, 2, true);
                    y += 15;
                }
            }
            if (S.Indic.V && HighLogic.LoadedSceneIsFlight)
            {
                float y = H * 0.62f;
                void I(bool on, string t, Color c)
                {
                    if (!on) return;
                    float w = Draw.Width(t, 22, true);
                    Draw.GradH(10, y, w / 2 + 10, 30, new Color32(0, 0, 0, 0), new Color32(0, 0, 0, 90));
                    Draw.GradH(20 + w / 2, y, w / 2 + 10, 30, new Color32(0, 0, 0, 90), new Color32(0, 0, 0, 0));
                    Draw.Text(20, y + 1, t, c, 22, true, 0, true);
                    y -= 35;
                }
                var g = new Color(0.52f, 0.76f, 0.12f); var or = new Color(0.9f, 0.55f, 0.15f); var bl = new Color(0.3f, 0.75f, 1);
                I(S.Fuel.On, "FUEL", g);
                I(S.Crash.On, "NO CRASH", g);
                I(S.Heat.On, "NO HEAT", g);
                I(Move.Flying, "FLY", bl);
                I(S.Hover.On && !Move.Flying, "HOVER", bl);
                I(S.Stop.On && !Move.Flying, "STOP", bl);
                I(S.Boost.On && !Move.Flying, "BOOST", or);
                I(S.Slow.On, "SLOW", or);
                I(S.Grav.On, "GRAVITY " + S.GravV.Text, or);
            }
            logs.RemoveAll(l => Now - l.T > 6);
            for (int i = 0; S.Logs.V && i < logs.Count; i++)
            {
                float t = Now - logs[i].T, a = Mathf.Clamp01(6 - t), sl = (1 - Mathf.Clamp01(t * 8)) * -20;
                Draw.Text(W / 2, 10 + sl + i * 15, logs[i].Text, Fade((Color)logs[i].C, a), 11, false, 1, true);
            }
        }

        public static void InfoPanel(float W)
        {
            if (!S.Stats.V || Info.Count == 0) return;
            float w = 190, h = 26 + Info.Count * 15, x = W - w - 12, y = 80;
            Panel(x, y, w, h);
            Draw.Text(x + w / 2, y + 6, "flight", new Color32(205, 205, 205, 255), 11, true, 1);
            for (int i = 0; i < Info.Count; i++)
            {
                Draw.Text(x + 12, y + 21 + i * 15, Info[i].Key, new Color32(150, 150, 150, 255));
                Draw.Text(x + w - 12, y + 21 + i * 15, Info[i].Value, S.Accent.C, 11, true, 2);
            }
        }
    }
}
