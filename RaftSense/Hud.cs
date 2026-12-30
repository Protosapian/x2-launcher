using System;
using System.Collections.Generic;
using UnityEngine;

namespace RaftSense
{
    public class EspInfo
    {
        public float X, Y, W, H, Hp = -1, Dist, Alpha = 1;
        public string Name;
        public Color C;
        public readonly List<KeyValuePair<string, Color32>> Flags = new List<KeyValuePair<string, Color32>>();
        public void Flag(string s, Color32 c) => Flags.Add(new KeyValuePair<string, Color32>(s, c));
    }

    public static class Hud
    {
        class LogLine { public string Text; public Color32 C; public float T; }
        static readonly List<LogLine> logs = new List<LogLine>();
        public static float Now, Fps, HitT = -9, KillT = -9;
        public static bool HitHead;
        public static int Streak;
        public static bool Host;
        public static readonly List<KeyValuePair<string, string>> Info = new List<KeyValuePair<string, string>>();
        public static string BannerText = "";
        static readonly Color32 black = new Color32(0, 0, 0, 200);

        public static void Log(string s) => Log(s, S.Accent.C);
        public static void Log(string s, Color c)
        {
            logs.Add(new LogLine { Text = s, C = c, T = Now });
            if (logs.Count > 9) logs.RemoveAt(0);
        }

        static Color32 Fade(Color c, float a) { c.a *= a; return c; }

        public static void Player(EspInfo e)
        {
            float x = Mathf.Round(e.X), y = Mathf.Round(e.Y), w = Mathf.Round(e.W), h = Mathf.Round(e.H), a = e.Alpha, right = x + w + 3;
            Color box = e.C;
            if (S.EspBox.V)
            {
                Color32 bc = Fade(box, a), ol = Fade(Color.black, a * 0.7f);
                if (S.EspBoxStyle.V == 1)
                {
                    float l = Mathf.Max(3, Mathf.Round(w * 0.28f));
                    for (int p = 0; p < 2; p++)
                    {
                        Color32 c = p == 0 ? ol : bc; float g = p == 0 ? 1 : 0, t = 1 + g * 2;
                        Draw.Rect(x - g, y - g, l + g * 2, t, c); Draw.Rect(x + w - l - g, y - g, l + g * 2, t, c);
                        Draw.Rect(x - g, y + h - 1 - g, l + g * 2, t, c); Draw.Rect(x + w - l - g, y + h - 1 - g, l + g * 2, t, c);
                        Draw.Rect(x - g, y - g, t, l + g * 2, c); Draw.Rect(x + w - 1 - g, y - g, t, l + g * 2, c);
                        Draw.Rect(x - g, y + h - l - g, t, l + g * 2, c); Draw.Rect(x + w - 1 - g, y + h - l - g, t, l + g * 2, c);
                    }
                }
                else
                {
                    if (S.EspBoxStyle.V == 2) Draw.GradV(x + 1, y + 1, w - 2, h - 2, Fade(box, a * 0.04f), Fade(box, a * 0.38f));
                    Draw.Frame(x - 1, y - 1, w + 2, h + 2, ol);
                    Draw.Frame(x + 1, y + 1, w - 2, h - 2, ol);
                    Draw.Frame(x, y, w, h, bc);
                }
            }
            if (S.EspHp.V && e.Hp >= 0)
            {
                float f = Mathf.Clamp01(e.Hp), bh = Mathf.Round((h) * f);
                Color c = Color.HSVToRGB(f * 0.33f, 0.85f, 0.95f);
                Draw.Rect(x - 6, y - 1, 4, h + 2, Fade(Color.black, a * 0.7f));
                Draw.GradV(x - 5, y + h - bh, 2, bh, Fade(c, a), Fade(c * 0.75f + Color.black * 0.25f, a));
                if (f < 0.93f && h > 26) Draw.Text(x - 5, y + h - bh - 5, Mathf.CeilToInt(e.Hp * 100).ToString(), Fade(Color.white, a), 9, false, 1, true);
            }
            if (S.EspName.V) Draw.Text(x + w / 2, y - 15, e.Name, Fade(S.EspNameC.C, a), 11, false, 1, true);
            float by = y + h + 3;
            if (S.EspDst.V) Draw.Text(x + w / 2, by - 1, Mathf.RoundToInt(e.Dist) + "m", Fade(new Color(0.8f, 0.8f, 0.8f), a), 9, false, 1, true);
            if (S.EspFlags.V)
                for (int i = 0; i < e.Flags.Count; i++) Draw.Text(right, y - 2 + i * 10, e.Flags[i].Key, Fade(e.Flags[i].Value, a), 9, false, 0, true);
        }

        public static void Arrow(float cx, float cy, float ang, float r, Color c)
        {
            float pulse = 0.55f + 0.45f * Mathf.Sin(Now * 6);
            var d = new Vector2(Mathf.Cos(ang), Mathf.Sin(ang)); var n = new Vector2(-d.y, d.x);
            var o = new Vector2(cx, cy) + d * r;
            Draw.Tri(o + d * 17, o - d * 5 + n * 9, o - d * 5 - n * 9, Fade(c, pulse));
        }

        public static void HitMarker(float cx, float cy)
        {
            float t = (Now - HitT) / 0.5f;
            if (t >= 1 || !S.HitMark.V) return;
            float a = 1 - t, g = 4 + (1 - Mathf.Clamp01(t * 6)) * 5, l = 7;
            Color c = HitHead ? new Color(1, 0.25f, 0.3f) : S.HitMarkC.C;
            for (int i = 0; i < 4; i++)
            {
                float sx = i < 2 ? 1 : -1, sy = i % 2 == 0 ? 1 : -1;
                Draw.Line(cx + sx * g, cy + sy * g, cx + sx * (g + l), cy + sy * (g + l), Fade(Color.black, a * 0.6f), 4);
                Draw.Line(cx + sx * g, cy + sy * g, cx + sx * (g + l), cy + sy * (g + l), Fade(c, a), 2);
            }
        }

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
            float cx = W / 2, cy = H / 2;
            if (S.Water.V)
            {
                string a = "raft", b = "sense", rest = $" | {Mathf.RoundToInt(Fps)} fps | {DateTime.Now:HH:mm}";
                float wa = Draw.Width(a, 11, true), wb = Draw.Width(b, 11, true), w = wa + wb + Draw.Width(rest) + 22;
                Panel(W - w - 12, 10, w, 26);
                Draw.Text(W - w - 1, 16, a, Color.white, 11, true);
                Draw.Text(W - w - 1 + wa, 16, b, S.Accent.C, 11, true);
                Draw.Text(W - w - 1 + wa + wb, 16, rest, new Color32(205, 205, 205, 255));
            }
            if (S.KeyList.V)
            {
                float y = H * 0.42f; bool head = false;
                foreach (var c in Opts.Binds)
                {
                    if (!c.On || c.B.Mode == BindMode.AlwaysOn || c == S.MenuKey) continue;
                    if (!head) { Panel(14, y, 170, 24); Draw.Text(99, y + 6, "hotkeys", new Color32(205, 205, 205, 255), 11, true, 1); y += 28; head = true; }
                    Draw.Text(20, y, c.Label, Color.white, 11, false, 0, true);
                    Draw.Text(178, y, "[" + Menu.KeyText(c.B.Key) + "]", new Color32(180, 180, 180, 255), 11, false, 2, true);
                    y += 15;
                }
            }
            if (S.Indic.V)
            {
                float y = H * 0.72f;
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
                I(S.God.On && Host, "GOD", g);
                I(S.Coll.On && Host, "COLLECT", g);
                I(S.Cook.On && Host, "COOK", or);
                I(S.Fish.On && Host, "FISH", bl);
                I(S.Killa.On && Host, "AURA", new Color(0.9f, 0.2f, 0.3f));
                I(S.Anchor.On && Host, "HOLD", or);
                I(S.Fly.On && Host, "FLY", bl);
            }
            string job = Host ? Builder.Status : null;
            if (job != null)
            {
                float w = Draw.Width(job, 12, true) + 24;
                Panel(cx - w / 2, H * 0.8f, w, 28);
                Draw.Text(cx, H * 0.8f + 7, job, S.BHoloC.C, 12, true, 1);
            }
            logs.RemoveAll(l => Now - l.T > 6);
            for (int i = 0; i < logs.Count; i++)
            {
                float t = Now - logs[i].T, a = Mathf.Clamp01(6 - t), sl = (1 - Mathf.Clamp01(t * 8)) * -30;
                Draw.Text(10 + sl, 8 + i * 15, logs[i].Text, Fade((Color)logs[i].C, a), 11, false, 0, true);
            }
            float k = Now - KillT;
            if (S.KillBan.V && k < 2.2f)
            {
                float a = Mathf.Clamp01(k * 8) * Mathf.Clamp01((2.2f - k) * 2), w = 150 + 60 * Mathf.Clamp01(k * 5), y = H * 0.74f;
                Color c = S.KillBanC.C;
                Draw.GradH(cx - w, y, w, 34, Fade(c, 0), Fade(c, a * 0.35f)); Draw.GradH(cx, y, w, 34, Fade(c, a * 0.35f), Fade(c, 0));
                Draw.GradH(cx - w, y, w, 1, Fade(c, 0), Fade(c, a)); Draw.GradH(cx, y, w, 1, Fade(c, a), Fade(c, 0));
                Draw.GradH(cx - w, y + 33, w, 1, Fade(c, 0), Fade(c, a)); Draw.GradH(cx, y + 33, w, 1, Fade(c, a), Fade(c, 0));
                Draw.Text(cx, y + 7, BannerText, Fade(Color.white, a), 14, true, 1, true);
            }
        }

        public static void InfoPanel(float W)
        {
            if (!S.Stats.V || Info.Count == 0) return;
            float w = 190, h = 26 + Info.Count * 15, x = W - w - 12, y = 44;
            Panel(x, y, w, h);
            Draw.Text(x + w / 2, y + 6, "raft", new Color32(205, 205, 205, 255), 11, true, 1);
            for (int i = 0; i < Info.Count; i++)
            {
                Draw.Text(x + 12, y + 21 + i * 15, Info[i].Key, new Color32(150, 150, 150, 255));
                Draw.Text(x + w - 12, y + 21 + i * 15, Info[i].Value, S.Accent.C, 11, true, 2);
            }
        }
#if PREVIEW
        public static void Demo()
        {
            Now = 1.3f; Fps = 97; Host = true;
        }
#endif
    }
}
