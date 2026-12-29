using System;

namespace StardewSense
{
    public struct Vec
    {
        public float x, y;
        public Vec(float x, float y) { this.x = x; this.y = y; }
        public static readonly Vec zero = new Vec(0, 0);
        public float magnitude => MathF.Sqrt(x * x + y * y);
        public static float Dot(Vec a, Vec b) => a.x * b.x + a.y * b.y;
        public static Vec operator +(Vec a, Vec b) => new Vec(a.x + b.x, a.y + b.y);
        public static Vec operator -(Vec a, Vec b) => new Vec(a.x - b.x, a.y - b.y);
        public static Vec operator *(Vec a, float f) => new Vec(a.x * f, a.y * f);
        public static Vec operator /(Vec a, float f) => new Vec(a.x / f, a.y / f);
    }

    public struct C32
    {
        public byte r, g, b, a;
        public C32(byte r, byte g, byte b, byte a) { this.r = r; this.g = g; this.b = b; this.a = a; }
    }

    public struct Rgb
    {
        public float r, g, b, a;
        public Rgb(float r, float g, float b, float a = 1) { this.r = r; this.g = g; this.b = b; this.a = a; }
        public static readonly Rgb white = new Rgb(1, 1, 1), black = new Rgb(0, 0, 0);
        static byte B(float f) => (byte)MathF.Round(M.Clamp01(f) * 255);
        public static implicit operator C32(Rgb c) => new C32(B(c.r), B(c.g), B(c.b), B(c.a));
        public static implicit operator Rgb(C32 c) => new Rgb(c.r / 255f, c.g / 255f, c.b / 255f, c.a / 255f);

        public static Rgb HSVToRGB(float h, float s, float v)
        {
            float F(float n) { float k = (n + h * 6) % 6; return v - v * s * MathF.Max(0, MathF.Min(MathF.Min(k, 4 - k), 1)); }
            return new Rgb(F(5), F(3), F(1));
        }

        public static void RGBToHSV(Rgb c, out float h, out float s, out float v)
        {
            float max = MathF.Max(c.r, MathF.Max(c.g, c.b)), d = max - MathF.Min(c.r, MathF.Min(c.g, c.b));
            v = max;
            s = max == 0 ? 0 : d / max;
            h = d == 0 ? 0 : max == c.r ? ((c.g - c.b) / d + 6) % 6 / 6 : max == c.g ? ((c.b - c.r) / d + 2) / 6 : ((c.r - c.g) / d + 4) / 6;
        }
    }

    public static class M
    {
        public const float PI = MathF.PI;
        public static float Clamp01(float f) => Math.Clamp(f, 0, 1);
        public static float Clamp(float f, float a, float b) => f < a ? a : f > b ? b : f;
        public static int Clamp(int f, int a, int b) => f < a ? a : f > b ? b : f;
        public static float Lerp(float a, float b, float t) => a + (b - a) * Clamp01(t);
        public static float InverseLerp(float a, float b, float v) => Clamp01((v - a) / (b - a));
        public static float Repeat(float v, float n) => v - MathF.Floor(v / n) * n;
        public static float Round(float f) => MathF.Round(f);
        public static int RoundToInt(float f) => (int)MathF.Round(f);
        public static float Max(float a, float b) => a > b ? a : b;
        public static float Min(float a, float b) => a < b ? a : b;
        public static float Min(params float[] v) { float m = v[0]; foreach (float f in v) if (f < m) m = f; return m; }
        public static float Abs(float f) => MathF.Abs(f);
        public static float Sqrt(float f) => MathF.Sqrt(f);
        public static float Sin(float f) => MathF.Sin(f);
        public static float Cos(float f) => MathF.Cos(f);
        public static float Atan2(float y, float x) => MathF.Atan2(y, x);
    }
}
