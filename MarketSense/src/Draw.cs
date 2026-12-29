using System;
using System.Collections.Generic;
using UnityEngine;

namespace MarketSense
{
    public struct Glyph { public bool Ok; public Vector2 U0, U1, U2, U3; public int X0, Y0, X1, Y1, Adv; }

    public class Buf
    {
        public const int Max = 16000;
        public readonly Vector3[] P = new Vector3[Max * 4];
        public readonly Color32[] C = new Color32[Max * 4];
        public readonly Vector2[] U = new Vector2[Max * 4];
        public int N;
        public readonly List<KeyValuePair<int, int>> Batches = new List<KeyValuePair<int, int>>();
        public void Clear() { N = 0; Batches.Clear(); }
        public int Quad(int tex)
        {
            if (N >= Max) N = Max - 1;
            if (Batches.Count == 0 || Batches[Batches.Count - 1].Key != tex) Batches.Add(new KeyValuePair<int, int>(tex, N));
            return N++ * 4;
        }
    }

    public static partial class Draw
    {
        public const int Shape = 0, Font = 1, FontBold = 2, Icon = 3;
        public static readonly Buf Shapes = new Buf(), Texts = new Buf();
        static Buf tb = Texts;
        public static bool Layered { set => tb = value ? Texts : Shapes; }

        // Menu code works in unscaled units; O and K map them to pixels.
        public static Vector2 O;
        public static float K = 1;

        static Vector3 Px(float x, float y) => new Vector3(Mathf.Round(O.x + x * K), Mathf.Round(O.y + y * K));

        public static void Quad4(Vector3 a, Vector3 b, Vector3 c, Vector3 d, Color32 ca, Color32 cb, Color32 cc, Color32 cd)
        {
            int i = Shapes.Quad(Shape);
            var P = Shapes.P; var C = Shapes.C;
            P[i] = a; P[i + 1] = b; P[i + 2] = c; P[i + 3] = d;
            C[i] = ca; C[i + 1] = cb; C[i + 2] = cc; C[i + 3] = cd;
        }

        public static void Rect(float x, float y, float w, float h, Color32 c) => Quad4(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), c, c, c, c);
        public static void GradV(float x, float y, float w, float h, Color32 t, Color32 b) => Quad4(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), t, t, b, b);
        public static void GradH(float x, float y, float w, float h, Color32 l, Color32 r) => Quad4(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), l, r, r, l);

        public static void Frame(float x, float y, float w, float h, Color32 c)
        {
            Rect(x, y, w, 1, c); Rect(x, y + h - 1, w, 1, c);
            Rect(x, y + 1, 1, h - 2, c); Rect(x + w - 1, y + 1, 1, h - 2, c);
        }

        public static void Line(float x0, float y0, float x1, float y1, Color32 c, float w = 1)
        {
            float dx = x1 - x0, dy = y1 - y0, l = Mathf.Sqrt(dx * dx + dy * dy);
            if (l < 0.01f) return;
            float nx = -dy / l * w * 0.5f, ny = dx / l * w * 0.5f;
            Vector3 P(float x, float y) => new Vector3(O.x + x * K, O.y + y * K);
            Quad4(P(x0 + nx, y0 + ny), P(x1 + nx, y1 + ny), P(x1 - nx, y1 - ny), P(x0 - nx, y0 - ny), c, c, c, c);
        }

        public static void Tri(Vector2 a, Vector2 b, Vector2 c, Color32 col)
        {
            Vector3 P(Vector2 v) => new Vector3(O.x + v.x * K, O.y + v.y * K);
            Quad4(P(a), P(b), P(c), P(c), col, col, col, col);
        }

        public static void Circle(float x, float y, float r, Color32 c, float w = 1, int seg = 48)
        {
            float px = x + r, py = y;
            for (int i = 1; i <= seg; i++)
            {
                float a = i * Mathf.PI * 2 / seg, nx = x + Mathf.Cos(a) * r, ny = y + Mathf.Sin(a) * r;
                Line(px, py, nx, ny, c, w);
                px = nx; py = ny;
            }
        }

        public static void Disc(float x, float y, float r, Color32 mid, Color32 edge, int seg = 32)
        {
            Vector3 P(float a) => new Vector3(O.x + (x + Mathf.Cos(a) * r) * K, O.y + (y + Mathf.Sin(a) * r) * K);
            var o = new Vector3(O.x + x * K, O.y + y * K);
            for (int i = 0; i < seg; i++)
            {
                Vector3 a = P(i * Mathf.PI * 2 / seg), b = P((i + 1) * Mathf.PI * 2 / seg);
                Quad4(o, a, b, b, mid, edge, edge, edge);
            }
        }

        public static void Image(float x, float y, float w, float h, int cell, Color32 c)
        {
            int i = Shapes.Quad(Icon);
            Vector3 a = Px(x, y), b = Px(x + w, y + h);
            Shapes.P[i] = a; Shapes.P[i + 1] = new Vector3(b.x, a.y); Shapes.P[i + 2] = b; Shapes.P[i + 3] = new Vector3(a.x, b.y);
            float u0 = cell / (float)Icons.Count, u1 = (cell + 1) / (float)Icons.Count;
            Shapes.U[i] = new Vector2(u0, 1); Shapes.U[i + 1] = new Vector2(u1, 1); Shapes.U[i + 2] = new Vector2(u1, 0); Shapes.U[i + 3] = new Vector2(u0, 0);
            for (int k = 0; k < 4; k++) Shapes.C[i + k] = c;
        }

        public static float Width(string s, int size = 11, bool bold = false)
        {
            int px = Mathf.RoundToInt(size * K), w = 0;
            foreach (char ch in s) w += GetGlyph(ch, px, bold).Adv;
            return w / K;
        }

        public static float Text(float x, float y, string s, Color32 c, int size = 11, bool bold = false, int align = 0, bool shadow = false)
        {
            float w = align == 0 ? 0 : Width(s, size, bold);
            if (align == 1) x -= Mathf.Round(w / 2); else if (align == 2) x -= w;
            if (shadow) Glyphs(Px(x, y) + new Vector3(1, 1), s, new Color32(0, 0, 0, (byte)(c.a * 0.8f)), size, bold);
            Glyphs(Px(x, y), s, c, size, bold);
            return w;
        }

        static void Glyphs(Vector3 p, string s, Color32 c, int size, bool bold)
        {
            int px = Mathf.RoundToInt(size * K), tex = bold ? FontBold : Font;
            p.y += Mathf.Round(px * 1.0f);
            foreach (char ch in s)
            {
                var g = GetGlyph(ch, px, bold);
                if (g.Ok && g.X1 > g.X0)
                {
                    int i = tb.Quad(tex);
                    tb.P[i] = new Vector3(p.x + g.X0, p.y - g.Y1); tb.U[i] = g.U0;
                    tb.P[i + 1] = new Vector3(p.x + g.X1, p.y - g.Y1); tb.U[i + 1] = g.U1;
                    tb.P[i + 2] = new Vector3(p.x + g.X1, p.y - g.Y0); tb.U[i + 2] = g.U2;
                    tb.P[i + 3] = new Vector3(p.x + g.X0, p.y - g.Y0); tb.U[i + 3] = g.U3;
                    tb.C[i] = tb.C[i + 1] = tb.C[i + 2] = tb.C[i + 3] = c;
                }
                p.x += g.Adv;
            }
        }
    }

    public static class Icons
    {
        public const int Count = 16, Size = 64;

        static float Seg(Vector2 p, float ax, float ay, float bx, float by)
        {
            var a = new Vector2(ax, ay); var d = new Vector2(bx, by) - a; var q = p - a;
            return (q - d * Mathf.Clamp01(Vector2.Dot(q, d) / Vector2.Dot(d, d))).magnitude;
        }
        static float Ring(Vector2 p, float x, float y, float r) => Mathf.Abs((p - new Vector2(x, y)).magnitude - r);
        static float Dot(Vector2 p, float x, float y, float r) => (p - new Vector2(x, y)).magnitude - r;
        static float Box(Vector2 p, float x, float y, float w, float h, float r = 0)
        {
            float qx = Mathf.Abs(p.x - x) - w + r, qy = Mathf.Abs(p.y - y) - h + r;
            return new Vector2(Mathf.Max(qx, 0), Mathf.Max(qy, 0)).magnitude + Mathf.Min(Mathf.Max(qx, qy), 0) - r;
        }
        static float Min(params float[] v) => Mathf.Min(v);

        // Distance fields over [-1,1], y up; negative is inside.
        static float D(int i, Vector2 p)
        {
            const float t = 0.07f;
            float an = Mathf.Atan2(p.y, p.x);
            switch (i)
            {
                case 0: return Min(Ring(p, 0, 0, 0.55f) - t, Seg(p, 0, 0.3f, 0, 0.85f) - t, Seg(p, 0, -0.3f, 0, -0.85f) - t, Seg(p, 0.3f, 0, 0.85f, 0) - t, Seg(p, -0.3f, 0, -0.85f, 0) - t, Dot(p, 0, 0, 0.09f));
                case 1: return Min(Mathf.Max(Ring(p, 0, 0, 0.68f) - t, 0.6f - Mathf.Abs(an - 0.4f) > 0 ? 0.6f - Mathf.Abs(an - 0.4f) : -1), Seg(p, 0.38f, 0.62f, 0.72f, 0.72f) - t, Seg(p, 0.38f, 0.62f, 0.44f, 0.26f) - t, Dot(p, 0, 0.27f, 0.16f), Box(p, 0, -0.18f, 0.2f, 0.22f, 0.12f));
                case 2: return Min(Mathf.Abs(Box(p, 0, 0, 0.45f, 0.72f, 0.42f)) - t, Seg(p, 0, 0.7f, 0, 0.1f) - t * 0.8f, Seg(p, -0.42f, 0.08f, 0.42f, 0.08f) - t * 0.8f);
                case 3: return Min(Mathf.Abs(Mathf.Max(Dot(p, 0, -0.62f, 1.05f), Dot(p, 0, 0.62f, 1.05f))) - t, Dot(p, 0, 0, 0.24f));
                case 4: return Min(Star(p, 0.05f, 0.05f, 0.62f), Star(p, -0.55f, 0.55f, 0.3f), Star(p, 0.6f, -0.55f, 0.3f));
                case 5: return Mathf.Max(Min(Dot(p, 0, 0, 0.55f), Mathf.Max(Dot(p, 0, 0, 0.78f), 0.25f * (0.2f - Mathf.Cos(an * 8)))), -Dot(p, 0, 0, 0.24f));
                case 6: return Min(Seg(p, -0.62f, -0.62f, -0.1f, -0.1f) - 0.13f, Mathf.Abs(Tri(p)) - t);
                case 7: return Min(Dot(p, 0, 0.36f, 0.3f), Mathf.Max(Dot(p, 0, -0.75f, 0.68f), -0.7f - p.y));
                case 9: return Min(Mathf.Max(Dot(p, 0, 0.35f, 0.95f), p.y + 0.2f), Seg(p, 0, -0.2f, 0, 0.8f) - t, Mathf.Max(Mathf.Max(p.x - 0.62f + (p.y + 0.05f) * 0.72f, 0.12f - p.x), -0.05f - p.y));
                case 10: return Min(Mathf.Abs(Box(p, 0, -0.18f, 0.6f, 0.5f, 0.14f)) - t, Mathf.Max(Ring(p, 0, 0.32f, 0.32f) - t, 0.32f - p.y), Seg(p, -0.6f, -0.1f, 0.6f, -0.1f) - t * 0.8f, Box(p, 0, -0.14f, 0.12f, 0.16f, 0.04f));
                case 11: return Min(Ring(p, 0, 0, 0.7f) - t, Seg(p, 0, 0, 0, 0.45f) - t, Seg(p, 0, 0, 0.32f, -0.18f) - t);
                case 12: return Min(Ring(p, 0, 0, 0.7f) - t, Mathf.Abs(Mathf.Max(Dot(p, -0.75f, 0, 1.03f), Dot(p, 0.75f, 0, 1.03f))) - t * 0.8f, Seg(p, -0.68f, 0, 0.68f, 0) - t * 0.8f);
                case 13: return Min(Mathf.Abs(Mathf.Max(Box(p, 0, -0.22f, 0.66f, 0.42f, 0.1f), Mathf.Abs(p.x) * 0.95f + (-p.y) * 0.25f - 0.62f)) - t, Seg(p, -0.8f, 0.2f, 0.8f, 0.2f) - t, Seg(p, -0.45f, 0.22f, -0.15f, 0.75f) - t, Seg(p, 0.45f, 0.22f, 0.15f, 0.75f) - t, Seg(p, -0.22f, 0.02f, -0.18f, -0.42f) - t * 0.7f, Seg(p, 0.22f, 0.02f, 0.18f, -0.42f) - t * 0.7f);
                case 14: return Min(Ring(p, 0, 0, 0.72f) - t, Seg(p, 0, 0.5f, 0, -0.5f) - t * 0.8f, Seg(p, 0.24f, 0.3f, -0.1f, 0.33f) - t, Seg(p, -0.1f, 0.33f, -0.24f, 0.16f) - t, Seg(p, -0.24f, 0.16f, 0.24f, -0.16f) - t, Seg(p, 0.24f, -0.16f, 0.1f, -0.33f) - t, Seg(p, 0.1f, -0.33f, -0.24f, -0.3f) - t);
                case 15: return Min(Mathf.Abs(Box(p, 0, -0.45f, 0.72f, 0.26f, 0.06f)) - t, Mathf.Abs(Box(p, -0.1f, 0.08f, 0.5f, 0.24f, 0.06f)) - t, Seg(p, 0.1f, 0.35f, 0.1f, 0.55f) - t, Box(p, 0.22f, 0.66f, 0.36f, 0.14f, 0.04f), Seg(p, -0.2f, -0.45f, 0.2f, -0.45f) - t * 0.8f);
                default: return Mathf.Max(Min(Mathf.Abs(Box(p, 0, 0, 0.66f, 0.66f, 0.12f)) - t, Box(p, 0, 0.42f, 0.34f, 0.24f), Mathf.Abs(Box(p, 0, -0.32f, 0.4f, 0.3f)) - t * 0.8f), -Box(p, 0.15f, 0.42f, 0.07f, 0.14f));
            }
        }
        static float Star(Vector2 p, float x, float y, float r) { p -= new Vector2(x, y); return (Mathf.Sqrt(Mathf.Abs(p.x)) + Mathf.Sqrt(Mathf.Abs(p.y)) - Mathf.Sqrt(r)) * 0.35f; }
        static float Tri(Vector2 p) { float a = (p.x + p.y) * 0.707f, b = (p.x - p.y) * 0.707f; return Mathf.Max(Mathf.Abs(b) - 0.24f, Mathf.Abs(a - 0.42f) - 0.48f); }

        public static Color32[] Build()
        {
            var px = new Color32[Count * Size * Size];
            for (int c = 0; c < Count; c++)
                for (int y = 0; y < Size; y++)
                    for (int x = 0; x < Size; x++)
                    {
                        float d = D(c, new Vector2((x + 0.5f) / Size * 2 - 1, (y + 0.5f) / Size * 2 - 1));
                        px[y * Count * Size + c * Size + x] = new Color32(255, 255, 255, (byte)(Mathf.Clamp01(0.5f - d * Size * 0.35f) * 255));
                    }
            return px;
        }
    }
}
