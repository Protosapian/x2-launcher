using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using SkiaSharp;

namespace StardewSense
{
    public static class Draw
    {
        struct Glyph { public int X, Y, W, H, U, V, Adv; }

        const int Max = 16000, Atlas = 2048;
        static readonly VertexPositionColorTexture[] v = new VertexPositionColorTexture[Max * 4];
        static readonly short[] index = new short[Max / 2 * 6];
        static readonly Dictionary<int, Glyph> glyphs = new Dictionary<int, Glyph>();
        static readonly SKTypeface[] fonts = new SKTypeface[2];
        static readonly VertexBufferBinding[] none = new VertexBufferBinding[0];
        static Texture2D atlas;
        static BasicEffect fx;
        static int n, penX, penY, rowH;
        const float White = 2f / Atlas;

        // Menu code works in unscaled units; O and K map them to pixels.
        public static Vec O;
        public static float K = 1;

        static void Init(GraphicsDevice gd)
        {
            for (int i = 0; i < 2; i++) fonts[i] ??= SKTypeface.FromFamilyName("Verdana", i == 0 ? SKFontStyle.Normal : SKFontStyle.Bold);
            for (int i = 0; i < Max / 2; i++)
            {
                int a = i * 4, k = i * 6;
                index[k] = (short)a; index[k + 1] = (short)(a + 1); index[k + 2] = (short)(a + 2);
                index[k + 3] = (short)a; index[k + 4] = (short)(a + 2); index[k + 5] = (short)(a + 3);
            }
            atlas = new Texture2D(gd, Atlas, Atlas, false, SurfaceFormat.Color);
            fx = new BasicEffect(gd) { TextureEnabled = true, VertexColorEnabled = true, Texture = atlas };
            Reset();
        }

        static void Reset()
        {
            glyphs.Clear();
            atlas.SetData(new Color[Atlas * Atlas]);
            var white = new Color[16];
            Array.Fill(white, Color.White);
            atlas.SetData(0, new Rectangle(0, 0, 4, 4), white, 0, 16);
            var icons = Icons.Build();
            var c = new Color[icons.Length];
            for (int i = 0; i < c.Length; i++) c[i] = new Color(255, 255, 255, (int)icons[i]);
            atlas.SetData(0, new Rectangle(8, 0, Icons.Count * Icons.Size, Icons.Size), c, 0, c.Length);
            penX = 0; penY = Icons.Size + 2; rowH = 0;
        }

        public static void Begin(GraphicsDevice gd)
        {
            if (atlas == null || atlas.IsDisposed) Init(gd);
            else if (penY > Atlas - 200) Reset();
            n = 0;
            O = Vec.zero; K = 1;
        }

        public static void End(GraphicsDevice gd)
        {
            if (n == 0) return;
            var (blend, depth, raster, sampler, texture) = (gd.BlendState, gd.DepthStencilState, gd.RasterizerState, gd.SamplerStates[0], gd.Textures[0]);
            gd.BlendState = BlendState.NonPremultiplied;
            gd.DepthStencilState = DepthStencilState.None;
            gd.RasterizerState = RasterizerState.CullNone;
            gd.SamplerStates[0] = SamplerState.LinearClamp;
            fx.Projection = Matrix.CreateOrthographicOffCenter(0, gd.Viewport.Width, gd.Viewport.Height, 0, 0, 1);
            fx.CurrentTechnique.Passes[0].Apply();
            for (int i = 0; i < n; i += Max / 2)
                gd.DrawUserIndexedPrimitives(PrimitiveType.TriangleList, v, i * 4, Math.Min(n - i, Max / 2) * 4, index, 0, Math.Min(n - i, Max / 2) * 2);
            (gd.BlendState, gd.DepthStencilState, gd.RasterizerState, gd.SamplerStates[0], gd.Textures[0]) = (blend, depth, raster, sampler, texture);
        }

        static Vec Px(float x, float y) => new Vec(M.Round(O.x + x * K), M.Round(O.y + y * K));
        static Color X(C32 c) => new Color(c.r, c.g, c.b, c.a);

        static void Put(Vec a, Vec b, Vec c, Vec d, C32 ca, C32 cb, C32 cc, C32 cd, float u0 = White, float v0 = White, float u1 = White, float v1 = White)
        {
            if (n >= Max) return;
            int i = n++ * 4;
            v[i] = new VertexPositionColorTexture(new Vector3(a.x, a.y, 0), X(ca), new Vector2(u0, v0));
            v[i + 1] = new VertexPositionColorTexture(new Vector3(b.x, b.y, 0), X(cb), new Vector2(u1, v0));
            v[i + 2] = new VertexPositionColorTexture(new Vector3(c.x, c.y, 0), X(cc), new Vector2(u1, v1));
            v[i + 3] = new VertexPositionColorTexture(new Vector3(d.x, d.y, 0), X(cd), new Vector2(u0, v1));
        }

        public static void Rect(float x, float y, float w, float h, C32 c) => Put(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), c, c, c, c);
        public static void GradV(float x, float y, float w, float h, C32 t, C32 b) => Put(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), t, t, b, b);
        public static void GradH(float x, float y, float w, float h, C32 l, C32 r) => Put(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), l, r, r, l);

        public static void Frame(float x, float y, float w, float h, C32 c)
        {
            Rect(x, y, w, 1, c); Rect(x, y + h - 1, w, 1, c);
            Rect(x, y + 1, 1, h - 2, c); Rect(x + w - 1, y + 1, 1, h - 2, c);
        }

        public static void Line(float x0, float y0, float x1, float y1, C32 c, float w = 1)
        {
            float dx = x1 - x0, dy = y1 - y0, l = M.Sqrt(dx * dx + dy * dy);
            if (l < 0.01f) return;
            float nx = -dy / l * w * 0.5f, ny = dx / l * w * 0.5f;
            Vec P(float x, float y) => new Vec(O.x + x * K, O.y + y * K);
            Put(P(x0 + nx, y0 + ny), P(x1 + nx, y1 + ny), P(x1 - nx, y1 - ny), P(x0 - nx, y0 - ny), c, c, c, c);
        }

        public static void Tri(Vec a, Vec b, Vec c, C32 col)
        {
            Vec P(Vec p) => new Vec(O.x + p.x * K, O.y + p.y * K);
            Put(P(a), P(b), P(c), P(c), col, col, col, col);
        }

        public static void Image(float x, float y, float w, float h, int cell, C32 c)
        {
            float u = (8 + cell * Icons.Size) / (float)Atlas, s = Icons.Size / (float)Atlas;
            Put(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), c, c, c, c, u, 0, u + s, s);
        }

        public static float Width(string s, int size = 11, bool bold = false)
        {
            int px = M.RoundToInt(size * K), w = 0;
            foreach (char ch in s) w += Get(ch, px, bold).Adv;
            return w / K;
        }

        public static float Text(float x, float y, string s, C32 c, int size = 11, bool bold = false, int align = 0, bool shadow = false)
        {
            float w = align == 0 ? 0 : Width(s, size, bold);
            if (align == 1) x -= M.Round(w / 2); else if (align == 2) x -= w;
            if (shadow) Write(Px(x, y) + new Vec(1, 1), s, new C32(0, 0, 0, (byte)(c.a * 0.8f)), size, bold);
            Write(Px(x, y), s, c, size, bold);
            return w;
        }

        static void Write(Vec p, string s, C32 c, int size, bool bold)
        {
            int px = M.RoundToInt(size * K);
            p.y += px;
            foreach (char ch in s)
            {
                var g = Get(ch, px, bold);
                if (g.W > 0)
                {
                    float x = p.x + g.X, y = p.y + g.Y;
                    Put(new Vec(x, y), new Vec(x + g.W, y), new Vec(x + g.W, y + g.H), new Vec(x, y + g.H), c, c, c, c,
                        g.U / (float)Atlas, g.V / (float)Atlas, (g.U + g.W) / (float)Atlas, (g.V + g.H) / (float)Atlas);
                }
                p.x += g.Adv;
            }
        }

        static Glyph Get(char ch, int px, bool bold)
        {
            int key = ch | px << 16 | (bold ? 1 << 30 : 0);
            if (glyphs.TryGetValue(key, out var g)) return g;
            var face = fonts[bold ? 1 : 0];
            if (ch > 126 && !face.ContainsGlyph(ch)) face = SKFontManager.Default.MatchCharacter(ch) ?? face;
            using var paint = new SKPaint { Typeface = face, TextSize = px, IsAntialias = true, Color = SKColors.White, HintingLevel = SKPaintHinting.Full };
            string s = ch.ToString();
            var b = new SKRect();
            g.Adv = M.RoundToInt(paint.MeasureText(s, ref b));
            if (b.Width > 0)
            {
                g.X = (int)MathF.Floor(b.Left) - 1; g.Y = (int)MathF.Floor(b.Top) - 1;
                g.W = (int)MathF.Ceiling(b.Right) + 1 - g.X; g.H = (int)MathF.Ceiling(b.Bottom) + 1 - g.Y;
                if (penX + g.W + 1 > Atlas) { penX = 0; penY += rowH + 1; rowH = 0; }
                g.U = penX; g.V = penY;
                penX += g.W + 1; rowH = Math.Max(rowH, g.H);
                using var bmp = new SKBitmap(new SKImageInfo(g.W, g.H, SKColorType.Rgba8888, SKAlphaType.Premul));
                using (var canvas = new SKCanvas(bmp)) { canvas.Clear(SKColors.Transparent); canvas.DrawText(s, -g.X, -g.Y, paint); }
                var src = MemoryMarshal.Cast<byte, Color>(bmp.GetPixelSpan());
                var dst = new Color[g.W * g.H];
                for (int i = 0; i < dst.Length; i++) dst[i] = new Color(255, 255, 255, (int)src[i].A);
                atlas.SetData(0, new Rectangle(g.U, g.V, g.W, g.H), dst, 0, dst.Length);
            }
            return glyphs[key] = g;
        }
    }

    public static class Icons
    {
        public const int Count = 9, Size = 64;

        static float Seg(Vec p, float ax, float ay, float bx, float by)
        {
            var a = new Vec(ax, ay); var d = new Vec(bx, by) - a; var q = p - a;
            return (q - d * M.Clamp01(Vec.Dot(q, d) / Vec.Dot(d, d))).magnitude;
        }
        static float Ring(Vec p, float x, float y, float r) => M.Abs((p - new Vec(x, y)).magnitude - r);
        static float Dot(Vec p, float x, float y, float r) => (p - new Vec(x, y)).magnitude - r;
        static float Box(Vec p, float x, float y, float w, float h, float r = 0)
        {
            float qx = M.Abs(p.x - x) - w + r, qy = M.Abs(p.y - y) - h + r;
            return new Vec(M.Max(qx, 0), M.Max(qy, 0)).magnitude + M.Min(M.Max(qx, qy), 0) - r;
        }

        // Distance fields over [-1,1], y up; negative is inside.
        static float D(int i, Vec p)
        {
            const float t = 0.07f;
            switch (i)
            {
                case 0: return M.Min(Dot(p, 0, 0.36f, 0.3f), M.Max(Dot(p, 0, -0.75f, 0.68f), -0.7f - p.y));
                case 1: return M.Min(Ring(p, 0, 0, 0.7f) - t, Seg(p, 0, 0.46f, 0, -0.46f) - t * 0.8f, Seg(p, 0.24f, 0.26f, -0.2f, 0.26f) - t, Seg(p, -0.24f, 0.24f, -0.24f, 0.02f) - t, Seg(p, -0.2f, 0, 0.2f, 0) - t, Seg(p, 0.24f, -0.02f, 0.24f, -0.24f) - t, Seg(p, 0.2f, -0.26f, -0.24f, -0.26f) - t);
                case 2: return M.Min(Seg(p, 0, -0.7f, 0, 0.05f) - t, M.Max(Dot(p, -0.62f, -0.16f, 0.65f), Dot(p, -0.02f, 0.66f, 0.65f)), M.Max(Dot(p, 0.62f, 0.06f, 0.65f), Dot(p, 0.04f, 0.88f, 0.65f)), Seg(p, -0.5f, -0.7f, 0.5f, -0.7f) - t);
                case 3: return M.Min(Dot(p, 0.31f, 0.24f, 0.36f), Dot(p, -0.31f, 0.24f, 0.36f), M.Max((M.Abs(p.x) + M.Abs(p.y + 0.02f) - 0.66f) * 0.707f, p.y - 0.26f));
                case 4: return M.Max(M.Min(M.Max(Dot(p, -0.14f, -0.42f, 0.74f), Dot(p, -0.14f, 0.42f, 0.74f)), M.Max(M.Abs(p.y) - (p.x - 0.28f) * 0.85f, p.x - 0.78f) * 0.75f), -Dot(p, -0.42f, 0.07f, 0.08f));
                case 5: return M.Min(Ring(p, 0, 0, 0.7f) - t, Seg(p, 0, 0, 0, 0.44f) - t, Seg(p, 0, 0, 0.3f, -0.16f) - t);
                case 6: return M.Min(M.Abs(Box(p, 0, -0.04f, 0.68f, 0.54f, 0.14f)) - t, M.Max(Seg(p, -0.68f, 0.06f, 0.68f, 0.06f) - t * 0.8f, -Box(p, 0, 0.02f, 0.2f, 0.2f)), Box(p, 0, 0.02f, 0.11f, 0.15f, 0.04f));
                case 7: return M.Min(M.Abs(M.Max(Dot(p, 0, -0.62f, 1.05f), Dot(p, 0, 0.62f, 1.05f))) - t, Dot(p, 0, 0, 0.24f));
                default: return M.Max(M.Min(M.Abs(Box(p, 0, 0, 0.66f, 0.66f, 0.12f)) - t, Box(p, 0, 0.42f, 0.34f, 0.24f), M.Abs(Box(p, 0, -0.32f, 0.4f, 0.3f)) - t * 0.8f), -Box(p, 0.15f, 0.42f, 0.07f, 0.14f));
            }
        }

        public static byte[] Build()
        {
            var px = new byte[Count * Size * Size];
            for (int c = 0; c < Count; c++)
                for (int y = 0; y < Size; y++)
                    for (int x = 0; x < Size; x++)
                        px[y * Count * Size + c * Size + x] = (byte)(M.Clamp01(0.5f - D(c, new Vec((x + 0.5f) / Size * 2 - 1, 1 - (y + 0.5f) / Size * 2)) * Size * 0.35f) * 255);
            return px;
        }
    }
}
