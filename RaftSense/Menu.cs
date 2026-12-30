using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace RaftSense
{
    public static class Menu
    {
        public static bool Open;
        public static Vector2 Pos = new Vector2(120, 90);
        public static int TabIx;
        public static bool Typing => Open && focus != null;
        public static bool WantKey => Open && capture != null;

        const float W = 700, H = 620, Side = 76, Pad = 7;
        static object active, focus, pop;
        static Bind capture;
        static Vector2 grab, popPos;
        static bool popFresh;
        static float mx, my;
        static bool click, rclick;

        static Color32 G(int v, int a = 255) => new Color32((byte)v, (byte)v, (byte)v, (byte)a);
        static Color32 Acc(float m = 1) { var c = S.Accent.C; return new Color(c.r * m, c.g * m, c.b * m, 1); }
        static bool Over(float x, float y, float w, float h) => mx >= x && my >= y && mx < x + w && my < y + h;

        public static void Run()
        {
            if (S.MenuKey.B.Key != KeyCode.None && In.KeyDown(S.MenuKey.B.Key) && capture == null) { Open = !Open; pop = active = focus = capture = null; }
        }

        public static void Render()
        {
            if (!Open) return;
            Draw.Layered = false;
            Draw.K = S.Px;
            Draw.O = Pos;
            Vector2 m = (In.Mouse - Pos) / Draw.K;
            mx = m.x; my = m.y;
            click = In.Click; rclick = In.RClick;
            if (!In.Down) active = null;

            if (capture != null && In.Pressed != KeyCode.None)
            {
                capture.Key = In.Pressed == KeyCode.Escape ? KeyCode.None : In.Pressed;
                capture = null;
                click = rclick = false;
            }

            bool modal = pop != null && !popFresh;
            float hx = mx, hy = my; bool hc = click, hr = rclick;
            if (modal) { mx = my = -1e6f; click = rclick = false; }

            Window();
            if (pop != null)
            {
                mx = hx; my = hy;
                if (modal) { click = hc; rclick = hr; } else click = rclick = false;
                popFresh = false;
                Popup();
            }
            if (ReferenceEquals(active, Drag)) Pos = In.Mouse - grab;
            Draw.K = 1; Draw.O = Vector2.zero;
            Draw.Layered = true;
        }

        static readonly object Drag = new object();

        static void Window()
        {
            int[] edge = { 12, 60, 40, 40, 40, 60 };
            for (int i = 0; i < edge.Length; i++) Draw.Frame(i, i, W - i * 2, H - i * 2, G(edge[i]));
            Draw.Rect(6, 6, W - 12, H - 12, G(18));
            for (float y = 10; y < H - 8; y += 4)
                Draw.Rect(6 + Side, y, W - 12 - Side, 1, G(13));
            for (float x = 8 + Side; x < W - 8; x += 4)
                Draw.Rect(x, 10, 1, H - 18, G(20));
            float half = (W - 14) / 2;
            Draw.GradH(7, 7, half, 1, new Color32(55, 177, 218, 255), new Color32(201, 72, 205, 255));
            Draw.GradH(7 + half, 7, half, 1, new Color32(201, 72, 205, 255), new Color32(204, 227, 53, 255));
            Draw.GradH(7, 8, half, 1, new Color32(28, 88, 109, 255), new Color32(100, 36, 102, 255));
            Draw.GradH(7 + half, 8, half, 1, new Color32(100, 36, 102, 255), new Color32(102, 113, 26, 255));

            float th = (H - 20 - 9) / Opts.Tabs.Count, tx = 6;
            Draw.Rect(tx, 9, Side, H - 15, G(12));
            Draw.Rect(tx + Side - 1, 9, 1, H - 15, G(40));
            for (int i = 0; i < Opts.Tabs.Count; i++)
            {
                float y = 14 + i * th;
                bool sel = i == TabIx, over = Over(tx, y, Side, th);
                if (sel)
                {
                    Draw.Rect(tx, y, Side, th, G(18));
                    Draw.Rect(tx, y, Side, 1, G(40)); Draw.Rect(tx, y + th - 1, Side, 1, G(40));
                }
                Draw.Image(tx + Side / 2 - 19, y + th / 2 - 19, 38, 38, Opts.Tabs[i].Icon, sel ? G(210) : over ? G(150) : G(90));
                if (over && click) { TabIx = i; focus = null; }
            }

            float cx = 6 + Side + 16, cw = (W - 6 - cx - 16 - 14) / 2, top = 26, avail = H - top - 22;
            for (int c = 0; c < 2; c++)
            {
                float y = top;
                foreach (var g in Opts.Tabs[TabIx].Groups.Where(g => g.Col == c))
                {
                    float n = Opts.Tabs[TabIx].Groups.Count(q => q.Col == c), h = (avail - (n - 1) * 16) * g.Frac;
                    Box(g, cx + c * (cw + 14), y, cw, h);
                    y += h + 16;
                }
            }
            if (click && active == null && !S.LockMenu.V && Over(0, 0, W, 24)) { active = Drag; grab = In.Mouse - Pos; }
        }

        static float HeightOf(Opt o) =>
            o is Check ? 16 : o is Slider ? 30 : o is Combo ? 38 : o is Button ? 30 : o is TextBox ? 28 : o is ListBox l ? l.Rows * 18 + 10 : o is Picture ? 162 : 15;

        static void Box(Group g, float x, float y, float w, float h)
        {
            Draw.Rect(x + 1, y + 1, w - 2, h - 2, G(23));
            Draw.Frame(x, y, w, h, G(12));
            Draw.Frame(x + 1, y + 1, w - 2, h - 2, G(48));
            float tw = Draw.Width(g.Name, 11, true);
            Draw.Rect(x + 11, y, tw + 6, 2, G(20));
            Draw.Text(x + 14, y - 6, g.Name, G(205), 11, true);

            float total = 26;
            foreach (var o in g.Items) if (o.Visible) total += HeightOf(o);
            float maxS = Mathf.Max(0, total - h);
            if (Over(x, y, w, h) && In.Wheel != 0 && !(OverList(g, x, y, w))) g.Scroll -= In.Wheel * 40;
            g.Scroll = Mathf.Clamp(g.Scroll, 0, maxS);
            if (maxS > 0)
            {
                float bh = Mathf.Max(20, h / total * (h - 4)), by = y + 2 + (h - 4 - bh) * (g.Scroll / maxS);
                Draw.Rect(x + w - 7, y + 2, 5, h - 4, G(36));
                Draw.Rect(x + w - 6, by, 3, bh, G(80));
                if (click && Over(x + w - 9, y + 2, 9, h - 4)) active = g;
                if (ReferenceEquals(active, g)) g.Scroll = Mathf.Clamp((my - y - 2 - bh / 2) / (h - 4 - bh), 0, 1) * maxS;
            }

            float cy = y + 16 - Mathf.Round(g.Scroll);
            foreach (var o in g.Items)
            {
                if (!o.Visible) continue;
                float ih = HeightOf(o);
                if (cy >= y + 5 && cy + ih <= y + h - 3) Item(o, x + 18, cy, w - 18);
                cy += ih;
            }
        }

        static bool OverList(Group g, float x, float y, float w)
        {
            float cy = y + 16 - g.Scroll;
            foreach (var o in g.Items)
            {
                if (!o.Visible) continue;
                if (o is ListBox && Over(x, cy, w, HeightOf(o))) return true;
                cy += HeightOf(o);
            }
            return false;
        }

        static void Item(Opt o, float x, float y, float w)
        {
            float ix = x + 20, iw = Mathf.Min(170, w - 52);
            switch (o)
            {
                case Check c: CheckRow(c, x, y, w); break;
                case Slider s:
                    Draw.Text(ix, y - 1, s.Label, G(205));
                    float by = y + 14, f = Mathf.InverseLerp(s.Min, s.Max, s.V);
                    Draw.Rect(ix, by, iw, 7, G(12));
                    Draw.GradV(ix + 1, by + 1, iw - 2, 5, G(Over(ix, by, iw, 7) ? 62 : 52), G(68));
                    if (s.Min < 0)
                    {
                        float z = Mathf.InverseLerp(s.Min, s.Max, 0), a = Mathf.Min(z, f), b = Mathf.Max(z, f);
                        Draw.GradV(ix + 1 + (iw - 2) * a, by + 1, (iw - 2) * (b - a), 5, Acc(), Acc(0.7f));
                    }
                    else Draw.GradV(ix + 1, by + 1, (iw - 2) * f, 5, Acc(), Acc(0.7f));
                    float vx = ix + 1 + (iw - 2) * f;
                    foreach (var d in shadow) Draw.Text(vx + d.x, by + 1 + d.y, s.Text, G(18), 11, true, 1);
                    Draw.Text(vx, by + 1, s.Text, G(205), 11, true, 1);
                    if (click && Over(ix, by - 2, iw, 11)) active = s;
                    if (ReferenceEquals(active, s)) s.Set(Mathf.Lerp(s.Min, s.Max, (mx - ix - 1) / (iw - 2)));
                    else if (Over(ix - 12, by - 2, 11, 11) && s.V > s.Min) Step(s, ix - 9, by, "-", -1);
                    else if (Over(ix + iw + 1, by - 2, 11, 11) && s.V < s.Max) Step(s, ix + iw + 3, by, "+", 1);
                    if (s.V > s.Min) Draw.Rect(ix - 7, by + 3, 3, 1, G(110));
                    if (s.V < s.Max) { Draw.Rect(ix + iw + 4, by + 3, 3, 1, G(110)); Draw.Rect(ix + iw + 5, by + 2, 1, 3, G(110)); }
                    break;
                case Combo c:
                    Draw.Text(ix, y - 1, c.Label, G(205));
                    bool over = Over(ix, y + 13, iw, 20);
                    Draw.Rect(ix, y + 13, iw, 20, G(12));
                    Draw.GradV(ix + 1, y + 14, iw - 2, 18, G(over ? 41 : 31), G(over ? 46 : 36));
                    Draw.Text(ix + 9, y + 16, Fit(c.Text, iw - 30), G(155));
                    for (int k = 0; k < 3; k++) Draw.Rect(ix + iw - 13 + k, y + 21 + k, 5 - k * 2, 1, G(155));
                    if (over && click) { pop = c; popPos = new Vector2(ix, y + 34); popFresh = true; popW = iw; }
                    break;
                case Button b:
                    bool ov = Over(ix, y + 2, iw, 24), press = ov && In.Down;
                    Draw.Frame(ix, y + 2, iw, 24, G(12));
                    Draw.Frame(ix + 1, y + 3, iw - 2, 22, G(50));
                    Draw.GradV(ix + 2, y + 4, iw - 4, 20, G(press ? 28 : ov ? 40 : 35), G(press ? 32 : ov ? 35 : 28));
                    Draw.Text(ix + iw / 2, y + 7, b.Label, G(205), 11, true, 1);
                    if (ov && click) b.Click();
                    break;
                case TextBox t:
                    Draw.Rect(ix, y + 3, iw, 20, G(12));
                    Draw.Frame(ix + 1, y + 4, iw - 2, 18, G(ReferenceEquals(focus, t) ? 70 : 50));
                    Draw.Rect(ix + 2, y + 5, iw - 4, 16, G(24));
                    if (ReferenceEquals(focus, t))
                        foreach (char ch in In.Typed)
                        {
                            if (ch == '\b') { if (t.V.Length > 0) t.V = t.V.Substring(0, t.V.Length - 1); }
                            else if (ch == '\n' || ch == '\r') { focus = null; break; }
                            else if (ch >= ' ' && t.V.Length < 24) t.V += ch;
                        }
                    if (t.V == "" && !ReferenceEquals(focus, t)) Draw.Text(ix + 8, y + 6, t.Label, G(95));
                    Draw.Text(ix + 8, y + 6, t.V + (ReferenceEquals(focus, t) ? "_" : ""), G(205));
                    if (click) { if (Over(ix, y + 3, iw, 20)) focus = t; else if (ReferenceEquals(focus, t)) focus = null; }
                    break;
                case ListBox l:
                    var rows = l.Items();
                    float lh = l.Rows * 18;
                    Draw.Rect(ix, y, iw, lh + 4, G(12));
                    Draw.Rect(ix + 1, y + 1, iw - 2, lh + 2, G(35));
                    if (Over(ix, y, iw, lh)) l.Scroll -= In.Wheel * 3;
                    l.Scroll = Mathf.Clamp(l.Scroll, 0, Mathf.Max(0, rows.Count - l.Rows));
                    for (int r = 0; r < l.Rows && r + (int)l.Scroll < rows.Count; r++)
                    {
                        int i = r + (int)l.Scroll;
                        float ry = y + 2 + r * 18;
                        bool ho = Over(ix, ry, iw, 18);
                        if (ho || i == l.Sel) Draw.Rect(ix + 1, ry, iw - 2, 18, G(26));
                        Draw.Text(ix + 9, ry + 2, Fit(rows[i], iw - 20), i == l.Sel ? Acc() : G(205), 11, i == l.Sel);
                        if (ho && click) l.Sel = i;
                    }
                    if (rows.Count > l.Rows)
                    {
                        float sh = Mathf.Max(12, lh * l.Rows / rows.Count);
                        Draw.Rect(ix + iw - 5, y + 2 + (lh - sh) * l.Scroll / (rows.Count - l.Rows), 3, sh, G(80));
                    }
                    break;
                case Picture _:
                    Draw.Rect(ix - 18, y, 246, 156, G(12));
                    Draw.Frame(ix - 17, y + 1, 244, 154, G(50));
                    Draw.Rect(ix - 16, y + 2, 242, 152, G(26));
                    Draw.Picture(ix - 16, y + 2, 242, 152);
                    break;
                default: Draw.Text(ix, y, o.Label, G(140)); break;
            }
        }

        static readonly Vector2[] shadow = { new Vector2(1, 0), new Vector2(-1, 0), new Vector2(0, 1), new Vector2(0, -1) };
        static float popW;

        static void Step(Slider s, float x, float y, string t, int d) { if (click) s.Set(s.V + s.Step * d); }

        static string Fit(string s, float w)
        {
            if (Draw.Width(s) <= w) return s;
            while (s.Length > 1 && Draw.Width(s + "...") > w) s = s.Substring(0, s.Length - 1);
            return s + "...";
        }

        static void CheckRow(Check c, float x, float y, float w)
        {
            float tw = Draw.Width(c.Label);
            bool fixedRow = c == S.MenuKey || c == S.MenuCol, over = Over(x, y - 1, 24 + tw, 13);
            if (!fixedRow)
            {
                Draw.Rect(x, y + 2, 8, 8, G(12));
                if (c.V) Draw.GradV(x + 1, y + 3, 6, 6, Acc(), Acc(0.7f));
                else Draw.GradV(x + 1, y + 3, 6, 6, G(over ? 84 : 74), G(over ? 60 : 50));
                if (over && click) c.V = !c.V;
            }
            Draw.Text(x + 20, y - 1, c.Label, G(205));
            float rx = x + w - 14;
            foreach (var col in Enumerable.Reverse(c.Cols))
            {
                rx -= 17;
                Draw.Rect(rx, y + 1, 17, 9, G(12));
                Color32 full = col.C; full.a = 255;
                Color32 lo = new Color(col.C.r * 0.75f, col.C.g * 0.75f, col.C.b * 0.75f);
                Draw.GradV(rx + 1, y + 2, 15, 7, full, lo);
                if (Over(rx, y + 1, 17, 9) && click) { pop = col; popPos = new Vector2(Mathf.Min(rx, W - 200), y + 13); popFresh = true; }
                rx -= 4;
            }
            if (c.B == null) return;
            string k = capture == c.B ? "[...]" : c.B.Mode == BindMode.AlwaysOn ? "[on]" : "[" + KeyText(c.B.Key) + "]";
            float kw = Draw.Width(k, 9);
            bool ko = Over(rx - kw - 2, y - 1, kw + 4, 13);
            Draw.Text(rx, y, k, capture == c.B ? new Color32(255, 60, 60, 255) : ko ? G(160) : G(114), 9, false, 2);
            if (ko && click) { capture = c.B; if (c.B.Mode == BindMode.AlwaysOn) c.B.Mode = BindMode.Hold; }
            if (ko && rclick && c != S.MenuKey) { pop = c.B; popPos = new Vector2(Mathf.Min(rx - 40, W - 120), y + 12); popFresh = true; }
        }

        static readonly Dictionary<KeyCode, string> names = new Dictionary<KeyCode, string>
        {
            { KeyCode.None, "-" }, { KeyCode.Mouse0, "M1" }, { KeyCode.Mouse1, "M2" }, { KeyCode.Mouse2, "M3" }, { KeyCode.Mouse3, "M4" }, { KeyCode.Mouse4, "M5" },
            { KeyCode.LeftShift, "SHFT" }, { KeyCode.RightShift, "RSHFT" }, { KeyCode.LeftControl, "CTRL" }, { KeyCode.LeftAlt, "ALT" }, { KeyCode.Insert, "INS" },
            { KeyCode.Delete, "DEL" }, { KeyCode.CapsLock, "CAPS" }, { KeyCode.Space, "SPC" }, { KeyCode.PageUp, "PGUP" }, { KeyCode.PageDown, "PGDN" }
        };
        public static string KeyText(KeyCode k) => names.TryGetValue(k, out var n) ? n : k.ToString().Replace("Alpha", "").ToUpperInvariant();

        static void Popup()
        {
            float x = popPos.x, y = popPos.y;
            bool inside = false;
            switch (pop)
            {
                case Combo c:
                    float h = c.Items.Length * 20;
                    y = Mathf.Min(y, H - h - 10);
                    Draw.Rect(x, y, popW, h + 2, G(12));
                    Draw.Rect(x + 1, y + 1, popW - 2, h, G(35));
                    for (int i = 0; i < c.Items.Length; i++)
                    {
                        bool o = Over(x, y + 1 + i * 20, popW, 20), sel = c.Multi ? c.Has(i) : c.V == i;
                        if (o) Draw.Rect(x + 1, y + 1 + i * 20, popW - 2, 20, G(25));
                        Draw.Text(x + 9, y + 4 + i * 20, c.Items[i], sel ? Acc() : G(205), 11, sel || o);
                        if (!o || !click) continue;
                        if (c.Multi) c.V ^= 1 << i; else { c.V = i; pop = null; }
                    }
                    inside = Over(x, y, popW, h + 2);
                    break;
                case Bind b:
                    string[] modes = { "Always on", "On hotkey", "Toggle", "Off hotkey" };
                    Draw.Rect(x, y, 100, 82, G(12));
                    Draw.Rect(x + 1, y + 1, 98, 80, G(35));
                    for (int i = 0; i < 4; i++)
                    {
                        bool o = Over(x, y + 1 + i * 20, 100, 20), sel = (int)b.Mode == i;
                        if (o) Draw.Rect(x + 1, y + 1 + i * 20, 98, 20, G(25));
                        Draw.Text(x + 9, y + 4 + i * 20, modes[i], sel ? Acc() : G(205), 11, sel || o);
                        if (o && click) { b.Mode = (BindMode)i; b.Toggled = false; pop = null; }
                    }
                    inside = Over(x, y, 100, 82);
                    break;
                case Col k:
                    y = Mathf.Min(y, H - 190);
                    Draw.Rect(x, y, 180, 175, G(12));
                    Draw.Frame(x + 1, y + 1, 178, 173, G(60));
                    Draw.Rect(x + 2, y + 2, 176, 171, G(40));
                    Color hue = Color.HSVToRGB(k.H, 1, 1);
                    Draw.Rect(x + 4, y + 4, 152, 152, G(12));
                    Draw.GradH(x + 5, y + 5, 150, 150, Color.white, hue);
                    Draw.GradV(x + 5, y + 5, 150, 150, new Color32(0, 0, 0, 0), G(0));
                    Draw.Rect(x + 160, y + 4, 16, 152, G(12));
                    for (int i = 0; i < 6; i++) Draw.GradV(x + 161, y + 5 + i * 25, 14, 25, Color.HSVToRGB(i / 6f, 1, 1), Color.HSVToRGB((i + 1) / 6f % 1, 1, 1));
                    Draw.Rect(x + 4, y + 160, 152, 11, G(12));
                    Color cc = k.C;
                    Draw.GradH(x + 5, y + 161, 150, 9, new Color(0.1f, 0.1f, 0.1f), new Color(cc.r, cc.g, cc.b));
                    Draw.Frame(x + 3 + k.S * 150, y + 3 + (1 - k.Br) * 150, 5, 5, G(0));
                    Draw.Frame(x + 4 + k.S * 150, y + 4 + (1 - k.Br) * 150, 3, 3, G(255));
                    Draw.Frame(x + 160, y + 4 + k.H * 148, 16, 4, G(0));
                    Draw.Rect(x + 161, y + 5 + k.H * 148, 14, 2, G(255));
                    Draw.Frame(x + 4 + k.A * 146, y + 160, 5, 11, G(0));
                    Draw.Rect(x + 5 + k.A * 146, y + 161, 3, 9, G(255));
                    if (click)
                    {
                        if (Over(x + 4, y + 4, 152, 152)) active = svA;
                        else if (Over(x + 160, y + 4, 16, 152)) active = hueA;
                        else if (Over(x + 4, y + 160, 152, 11)) active = alA;
                    }
                    if (active == svA) { k.S = Mathf.Clamp01((mx - x - 5) / 150); k.Br = 1 - Mathf.Clamp01((my - y - 5) / 150); k.Update(); }
                    if (active == hueA) { k.H = Mathf.Clamp((my - y - 5) / 150, 0, 0.999f); k.Update(); }
                    if (active == alA) { k.A = Mathf.Clamp01((mx - x - 5) / 150); k.Update(); }
                    inside = Over(x, y, 180, 175) || active != null;
                    break;
            }
            if (click && !inside) pop = null;
        }

        static readonly object svA = new object(), hueA = new object(), alA = new object();

        public static void Peek(Opt o, Vector2 at) { pop = o; popPos = at; popW = 170; popFresh = true; }
    }
}
