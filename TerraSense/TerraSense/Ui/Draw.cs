using System;
using System.Collections.Generic;
using System.IO;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;

namespace TerraSense
{
    public static class Draw
    {
        struct Glyph { public int X, Y, W, H, L, T, Adv; }

        class Buf
        {
            public VertexPositionColorTexture[] V = new VertexPositionColorTexture[4096];
            public int N;
            public readonly List<(Texture2D Tex, bool Smooth, int From)> Batches = new List<(Texture2D, bool, int)>();
            public void Clear() { N = 0; Batches.Clear(); }
            public int Quad(Texture2D t, bool smooth)
            {
                if (N + 4 > V.Length) Array.Resize(ref V, V.Length * 2);
                int last = Batches.Count - 1;
                if (last < 0 || Batches[last].Tex != t || Batches[last].Smooth != smooth) Batches.Add((t, smooth, N));
                N += 4;
                return N - 4;
            }
        }

        static readonly Buf shapes = new Buf(), texts = new Buf();
        static Buf tb = texts;
        static readonly Dictionary<int, Glyph> glyphs = new Dictionary<int, Glyph>();
        static readonly int[] sizes = { 9, 11, 14, 16, 18, 19, 22 };
        static int aw, ah;
        static byte[] alpha;
        static Texture2D atlas, icons;
        static BasicEffect fx;
        static int[] index = new int[0];

        // Text normally sits above every shape; the menu turns that off so its popups can cover text.
        public static bool Layered { set => tb = value ? texts : shapes; }

        // Menu code works in unscaled units; O and K map them to pixels.
        public static V2 O;
        public static float K = 1;

        public static void Load(byte[] font)
        {
            var r = new BinaryReader(new MemoryStream(font));
            aw = r.ReadInt32(); ah = r.ReadInt32();
            int n = r.ReadInt32();
            glyphs.Clear();
            for (int i = 0; i < n; i++)
            {
                int key = r.ReadUInt16() | r.ReadByte() << 16;
                if (r.ReadByte() == 1) key |= 1 << 30;
                glyphs[key] = new Glyph { X = r.ReadInt16(), Y = r.ReadInt16(), W = r.ReadInt16(), H = r.ReadInt16(), L = r.ReadInt16(), T = r.ReadInt16(), Adv = r.ReadInt16() };
            }
            alpha = r.ReadBytes(aw * ah);
        }

        static void Make(GraphicsDevice g)
        {
            var px = new Color[alpha.Length];
            for (int i = 0; i < px.Length; i++) px[i] = new Color(alpha[i], alpha[i], alpha[i], alpha[i]);
            atlas = new Texture2D(g, aw, ah);
            atlas.SetData(px);
            icons = new Texture2D(g, Icons.Count * Icons.Size, Icons.Size);
            icons.SetData(Icons.Build());
            fx = new BasicEffect(g) { TextureEnabled = true, VertexColorEnabled = true, World = Matrix.Identity, View = Matrix.Identity };
        }

        public static void Free()
        {
            atlas?.Dispose(); icons?.Dispose(); fx?.Dispose();
            atlas = icons = null; fx = null;
        }

        public static void Begin(GraphicsDevice g)
        {
            if (fx == null || fx.IsDisposed || atlas.IsDisposed) Make(g);
            shapes.Clear(); texts.Clear();
            O = V2.zero; K = 1; Layered = true;
        }

        public static void End(GraphicsDevice g)
        {
            var vp = g.Viewport;
            fx.Projection = Matrix.CreateOrthographicOffCenter(0, vp.Width, vp.Height, 0, 0, 1);
            var blend = g.BlendState; var depth = g.DepthStencilState; var raster = g.RasterizerState; var sampler = g.SamplerStates[0]; var old = g.Textures[0];
            g.BlendState = BlendState.AlphaBlend; g.DepthStencilState = DepthStencilState.None; g.RasterizerState = RasterizerState.CullNone;
            Flush(g, shapes); Flush(g, texts);
            g.BlendState = blend; g.DepthStencilState = depth; g.RasterizerState = raster; g.SamplerStates[0] = sampler; g.Textures[0] = old;
        }

        static void Flush(GraphicsDevice g, Buf b)
        {
            for (int i = 0; i < b.Batches.Count; i++)
            {
                var (tex, smooth, from) = b.Batches[i];
                int count = (i + 1 < b.Batches.Count ? b.Batches[i + 1].From : b.N) - from;
                if (tex.IsDisposed) continue;
                fx.Texture = tex;
                g.SamplerStates[0] = smooth ? SamplerState.LinearClamp : SamplerState.PointClamp;
                foreach (var pass in fx.CurrentTechnique.Passes)
                {
                    pass.Apply();
                    for (int at = 0; at < count; at += 32768)
                    {
                        int n = Math.Min(32768, count - at) / 4;
                        Indices(n);
                        g.DrawUserIndexedPrimitives(PrimitiveType.TriangleList, b.V, from + at, n * 4, index, 0, n * 2);
                    }
                }
            }
        }

        static void Indices(int quads)
        {
            if (index.Length >= quads * 6) return;
            index = new int[Math.Max(quads * 2, 1024) * 6];
            for (int i = 0, v = 0; i < index.Length; i += 6, v += 4)
            {
                index[i] = v; index[i + 1] = v + 1; index[i + 2] = v + 2;
                index[i + 3] = v; index[i + 4] = v + 2; index[i + 5] = v + 3;
            }
        }

        static V2 Px(float x, float y) => new V2(Mathf.Round(O.x + x * K), Mathf.Round(O.y + y * K));

        static void Vert(Buf b, int i, float x, float y, Color c, float u, float v) => b.V[i] = new VertexPositionColorTexture(new Vector3(x, y, 0), c, new Vector2(u, v));

        public static void Quad4(V2 a, V2 b, V2 c, V2 d, C32 ca, C32 cb, C32 cc, C32 cd)
        {
            int i = shapes.Quad(atlas, false);
            float u = 4f / aw, v = 4f / ah;
            Vert(shapes, i, a.x, a.y, ca.Premultiplied, u, v); Vert(shapes, i + 1, b.x, b.y, cb.Premultiplied, u, v);
            Vert(shapes, i + 2, c.x, c.y, cc.Premultiplied, u, v); Vert(shapes, i + 3, d.x, d.y, cd.Premultiplied, u, v);
        }

        public static void Rect(float x, float y, float w, float h, C32 c) => Quad4(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), c, c, c, c);
        public static void GradV(float x, float y, float w, float h, C32 t, C32 b) => Quad4(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), t, t, b, b);
        public static void GradH(float x, float y, float w, float h, C32 l, C32 r) => Quad4(Px(x, y), Px(x + w, y), Px(x + w, y + h), Px(x, y + h), l, r, r, l);

        public static void Frame(float x, float y, float w, float h, C32 c)
        {
            Rect(x, y, w, 1, c); Rect(x, y + h - 1, w, 1, c);
            Rect(x, y + 1, 1, h - 2, c); Rect(x + w - 1, y + 1, 1, h - 2, c);
        }

        static V2 At(float x, float y) => new V2(O.x + x * K, O.y + y * K);

        public static void Line(float x0, float y0, float x1, float y1, C32 c, float w = 1) => Line(x0, y0, x1, y1, c, c, w);
        public static void Line(float x0, float y0, float x1, float y1, C32 c0, C32 c1, float w = 1)
        {
            float dx = x1 - x0, dy = y1 - y0, l = Mathf.Sqrt(dx * dx + dy * dy);
            if (l < 0.01f) return;
            float nx = -dy / l * w * 0.5f, ny = dx / l * w * 0.5f;
            Quad4(At(x0 + nx, y0 + ny), At(x1 + nx, y1 + ny), At(x1 - nx, y1 - ny), At(x0 - nx, y0 - ny), c0, c1, c1, c0);
        }

        public static void Tri(V2 a, V2 b, V2 c, C32 ca, C32 cb, C32 cc) => Quad4(At(a.x, a.y), At(b.x, b.y), At(c.x, c.y), At(c.x, c.y), ca, cb, cc, cc);
        public static void Tri(V2 a, V2 b, V2 c, C32 col) => Tri(a, b, c, col, col, col);

        public static void Circle(float x, float y, float r, C32 c, float w = 1, int seg = 48) => Oval(x, y, r, r, c, w, seg);
        public static void Oval(float x, float y, float rx, float ry, C32 c, float w = 1, int seg = 48)
        {
            float px = x + rx, py = y;
            for (int i = 1; i <= seg; i++)
            {
                float a = i * Mathf.PI * 2 / seg, nx = x + Mathf.Cos(a) * rx, ny = y + Mathf.Sin(a) * ry;
                Line(px, py, nx, ny, c, w);
                px = nx; py = ny;
            }
        }

        public static void Disc(float x, float y, float rx, float ry, C32 mid, C32 edge, int seg = 32)
        {
            V2 o = At(x, y), last = At(x + rx, y);
            for (int i = 1; i <= seg; i++)
            {
                float a = i * Mathf.PI * 2 / seg;
                V2 next = At(x + Mathf.Cos(a) * rx, y + Mathf.Sin(a) * ry);
                Quad4(o, last, next, next, mid, edge, edge, edge);
                last = next;
            }
        }

        public static void Image(float x, float y, float w, float h, int cell, C32 c)
        {
            float u = 1f / Icons.Count;
            Tex(icons, x, y, w, h, u * cell, 0, u * (cell + 1), 1, c, true);
        }

        public static void Sprite(Texture2D t, Rectangle src, float x, float y, float w, float h, C32 c)
            => Tex(t, x, y, w, h, src.X / (float)t.Width, src.Y / (float)t.Height, src.Right / (float)t.Width, src.Bottom / (float)t.Height, c, false);

        static void Tex(Texture2D t, float x, float y, float w, float h, float u0, float v0, float u1, float v1, C32 c, bool smooth)
        {
            int i = shapes.Quad(t, smooth);
            V2 a = Px(x, y), b = Px(x + w, y + h);
            var k = c.Premultiplied;
            Vert(shapes, i, a.x, a.y, k, u0, v0); Vert(shapes, i + 1, b.x, a.y, k, u1, v0);
            Vert(shapes, i + 2, b.x, b.y, k, u1, v1); Vert(shapes, i + 3, a.x, b.y, k, u0, v1);
        }

        static int SizeOf(int size)
        {
            float want = size * K; int best = sizes[0];
            foreach (int s in sizes) if (Mathf.Abs(s - want) < Mathf.Abs(best - want)) best = s;
            return best;
        }

        static Glyph Get(char ch, int px, bool bold)
        {
            int key = px << 16 | (bold ? 1 << 30 : 0);
            return glyphs.TryGetValue(ch | key, out var g) ? g : glyphs['?' | key];
        }

        public static float Width(string s, int size = 11, bool bold = false)
        {
            int px = SizeOf(size), w = 0;
            foreach (char ch in s) w += Get(ch, px, bold).Adv;
            return w / K;
        }

        public static float Text(float x, float y, string s, C32 c, int size = 11, bool bold = false, int align = 0, bool shadow = false)
        {
            float w = align == 0 ? 0 : Width(s, size, bold);
            if (align == 1) x -= Mathf.Round(w / 2); else if (align == 2) x -= w;
            var p = Px(x, y);
            if (shadow)
            {
                var b = new C32(0, 0, 0, (byte)(c.a * 0.8f));
                Run(p + new V2(1, 1), s, b, size, bold); Run(p + new V2(-1, 1), s, b, size, bold);
                Run(p + new V2(1, -1), s, b, size, bold); Run(p + new V2(-1, -1), s, b, size, bold);
            }
            Run(p, s, c, size, bold);
            return w;
        }

        static void Run(V2 p, string s, C32 c, int size, bool bold)
        {
            int px = SizeOf(size);
            var k = c.Premultiplied;
            p.y += px;
            foreach (char ch in s)
            {
                var g = Get(ch, px, bold);
                if (g.W > 0)
                {
                    int i = tb.Quad(atlas, false);
                    float x0 = p.x + g.L, y0 = p.y + g.T, u0 = g.X / (float)aw, v0 = g.Y / (float)ah, u1 = (g.X + g.W) / (float)aw, v1 = (g.Y + g.H) / (float)ah;
                    Vert(tb, i, x0, y0, k, u0, v0); Vert(tb, i + 1, x0 + g.W, y0, k, u1, v0);
                    Vert(tb, i + 2, x0 + g.W, y0 + g.H, k, u1, v1); Vert(tb, i + 3, x0, y0 + g.H, k, u0, v1);
                }
                p.x += g.Adv;
            }
        }
    }
}
