using System;
using Microsoft.Xna.Framework;

namespace TerraSense
{
    public struct V2
    {
        public float x, y;
        public V2(float x, float y) { this.x = x; this.y = y; }
        public static readonly V2 zero = new V2(0, 0);
        public float magnitude => MathF.Sqrt(x * x + y * y);
        public static float Dot(V2 a, V2 b) => a.x * b.x + a.y * b.y;
        public static V2 operator +(V2 a, V2 b) => new V2(a.x + b.x, a.y + b.y);
        public static V2 operator -(V2 a, V2 b) => new V2(a.x - b.x, a.y - b.y);
        public static V2 operator *(V2 a, float f) => new V2(a.x * f, a.y * f);
        public static V2 operator /(V2 a, float f) => new V2(a.x / f, a.y / f);
        public static implicit operator V2(Vector2 v) => new V2(v.X, v.Y);
        public static implicit operator Vector2(V2 v) => new Vector2(v.x, v.y);
    }

    public struct Cf
    {
        public float r, g, b, a;
        public Cf(float r, float g, float b, float a = 1) { this.r = r; this.g = g; this.b = b; this.a = a; }
        public static readonly Cf white = new Cf(1, 1, 1), black = new Cf(0, 0, 0);
        public static Cf operator *(Cf c, float f) => new Cf(c.r * f, c.g * f, c.b * f, c.a * f);
        public static Cf operator +(Cf a, Cf b) => new Cf(a.r + b.r, a.g + b.g, a.b + b.b, a.a + b.a);
        public static implicit operator C32(Cf c) => new C32(B(c.r), B(c.g), B(c.b), B(c.a));
        public static implicit operator Cf(C32 c) => new Cf(c.r / 255f, c.g / 255f, c.b / 255f, c.a / 255f);
        static byte B(float v) => (byte)(Mathf.Clamp01(v) * 255 + 0.5f);
        public Color Xna(float alpha = 1) => new Color(r, g, b) * (a * alpha);

        public static Cf HSVToRGB(float h, float s, float v)
        {
            float C(float n) { float k = (n + h * 6) % 6; return v - v * s * Math.Max(0, Math.Min(Math.Min(k, 4 - k), 1)); }
            return new Cf(C(5), C(3), C(1));
        }

        public static void RGBToHSV(Cf c, out float h, out float s, out float v)
        {
            float lo = Math.Min(c.r, Math.Min(c.g, c.b)), d;
            v = Math.Max(c.r, Math.Max(c.g, c.b));
            d = v - lo;
            s = v <= 0 ? 0 : d / v;
            h = d <= 0 ? 0 : (v == c.r ? (c.g - c.b) / d : v == c.g ? 2 + (c.b - c.r) / d : 4 + (c.r - c.g) / d) / 6;
            if (h < 0) h++;
        }
    }

    public struct C32
    {
        public byte r, g, b, a;
        public C32(byte r, byte g, byte b, byte a) { this.r = r; this.g = g; this.b = b; this.a = a; }
        public Color Premultiplied => new Color(r * a / 255, g * a / 255, b * a / 255, (int)a);
    }

    public static class Mathf
    {
        public const float PI = MathF.PI;
        public static float Round(float v) => MathF.Round(v);
        public static int RoundToInt(float v) => (int)MathF.Round(v);
        public static int CeilToInt(float v) => (int)MathF.Ceiling(v);
        public static float Sqrt(float v) => MathF.Sqrt(v);
        public static float Abs(float v) => MathF.Abs(v);
        public static float Sin(float v) => MathF.Sin(v);
        public static float Cos(float v) => MathF.Cos(v);
        public static float Atan2(float y, float x) => MathF.Atan2(y, x);
        public static float Min(params float[] v) { float m = v[0]; foreach (float f in v) m = Math.Min(m, f); return m; }
        public static float Min(float a, float b) => Math.Min(a, b);
        public static float Max(float a, float b) => Math.Max(a, b);
        public static float Clamp(float v, float a, float b) => v < a ? a : v > b ? b : v;
        public static int Clamp(int v, int a, int b) => v < a ? a : v > b ? b : v;
        public static float Clamp01(float v) => Clamp(v, 0, 1);
        public static float Lerp(float a, float b, float t) => a + (b - a) * Clamp01(t);
        public static float InverseLerp(float a, float b, float v) => a == b ? 0 : Clamp01((v - a) / (b - a));
        public static float Repeat(float v, float n) => v - MathF.Floor(v / n) * n;
    }
}
