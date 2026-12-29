using System;
using System.Collections.Generic;
using UnityEngine;

namespace PeopleSense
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
                string a = "people", b = "sense", rest = $" | {Mathf.RoundToInt(Fps)} fps | {DateTime.Now:HH:mm}";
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
            if (S.Indic.V)
            {
                float y = H * 0.8f, ix = Game.Ready ? Mathf.Clamp(CatalogBehaviour.Main.GetToyboxBounds().max.x, 0, W * 0.6f) : 0;
                void I(bool on, string t, Color c)
                {
                    if (!on) return;
                    float w = Draw.Width(t, 22, true);
                    Draw.GradH(ix + 10, y, w / 2 + 10, 30, new Color32(0, 0, 0, 0), new Color32(0, 0, 0, 90));
                    Draw.GradH(ix + 20 + w / 2, y, w / 2 + 10, 30, new Color32(0, 0, 0, 90), new Color32(0, 0, 0, 0));
                    Draw.Text(ix + 20, y + 1, t, c, 22, true, 0, true);
                    y -= 35;
                }
                var g = new Color(0.52f, 0.76f, 0.12f); var or = new Color(0.9f, 0.55f, 0.15f); var bl = new Color(0.3f, 0.75f, 1);
                var red = new Color(0.9f, 0.2f, 0.3f);
                if (Game.Ready)
                {
                    I(S.God.On, "GOD", g);
                    I(Play.Me, "PLAYING", g);
                    I(Play.Me && S.PlayFly.On, "FLY", bl);
                    I(Clock.Stopped, "STOPPED", bl);
                    I(Tape.Playing, "REWIND " + Tape.Left.ToString("0.0"), bl);
                    I(S.Bullet.On || S.Spd.On, "TIME " + (S.Bullet.On ? S.BulletV : S.SpdV).Text, or);
                    I(Army.Count > 0, "FIGHT", red);
                    I(Power.Active != null, (Power.Active ?? "").ToUpperInvariant(), S.PowC.WithA(1));
                }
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
            Draw.Text(x + w / 2, y + 6, "world", new Color32(205, 205, 205, 255), 11, true, 1);
            for (int i = 0; i < Info.Count; i++)
            {
                Draw.Text(x + 12, y + 21 + i * 15, Info[i].Key, new Color32(150, 150, 150, 255));
                Draw.Text(x + w - 12, y + 21 + i * 15, Info[i].Value, S.Accent.C, 11, true, 2);
            }
        }
    }
}
