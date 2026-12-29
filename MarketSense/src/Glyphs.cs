using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Il2CppInterop.Runtime.InteropTypes.Arrays;
using UnityEngine;

namespace MarketSense
{
    // Unity's OS font functions are stripped out of this game, so Windows itself draws the letters into our own texture.
    public static class Letters
    {
        [StructLayout(LayoutKind.Sequential)] struct Metrics { public uint W, H; public int X, Y; public short IncX, IncY; }
        [StructLayout(LayoutKind.Sequential)] struct Mat { public int A, B, C, D; }
        [DllImport("gdi32", CharSet = CharSet.Unicode)] static extern IntPtr CreateFontW(int h, int w, int esc, int ori, int weight, uint it, uint ul, uint so, uint cs, uint op, uint cp, uint q, uint pf, string face);
        [DllImport("gdi32")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
        [DllImport("gdi32")] static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
        [DllImport("gdi32", CharSet = CharSet.Unicode)] static extern uint GetGlyphOutlineW(IntPtr dc, uint ch, uint fmt, out Metrics m, uint size, byte[] buf, ref Mat mat);

        const uint Metric = 0, Gray = 6, Bad = 0xFFFFFFFF;
        const int Size = 1024;
        static readonly Dictionary<int, IntPtr> fonts = new Dictionary<int, IntPtr>();
        static Il2CppStructArray<Color32> pixels;
        static IntPtr dc;
        static int x = 1, y = 1, row;
        static bool dirty;
        public static Texture2D Tex;
        public static bool Full;

        public static void Init()
        {
            dc = CreateCompatibleDC(IntPtr.Zero);
            pixels = new Il2CppStructArray<Color32>(Size * Size);
            Tex = new Texture2D(Size, Size, TextureFormat.RGBA32, false) { hideFlags = HideFlags.HideAndDontSave, filterMode = FilterMode.Point, wrapMode = TextureWrapMode.Clamp };
            Clear();
        }

        public static void Clear()
        {
            for (int i = 0; i < pixels.Length; i++) pixels[i] = new Color32(255, 255, 255, 0);
            x = y = 1; row = 0; Full = false; dirty = true;
        }

        public static void Upload()
        {
            if (!dirty) return;
            dirty = false;
            Tex.SetPixels32(pixels);
            Tex.Apply(false);
        }

        public static Glyph Make(char ch, int px, bool bold)
        {
            int key = px << 1 | (bold ? 1 : 0);
            if (!fonts.TryGetValue(key, out var f)) fonts[key] = f = CreateFontW(-px, 0, 0, 0, bold ? 700 : 400, 0, 0, 0, 1, 0, 0, 4, 0, "Verdana");
            SelectObject(dc, f);
            var id = new Mat { A = 0x10000, D = 0x10000 };
            uint n = GetGlyphOutlineW(dc, ch, Gray, out var m, 0, null, ref id);
            if (n == Bad && GetGlyphOutlineW(dc, ch, Metric, out m, 0, null, ref id) == Bad) return new Glyph { Adv = px / 2 };
            if (n == Bad || n == 0) return new Glyph { Adv = m.IncX };
            var buf = new byte[n];
            GetGlyphOutlineW(dc, ch, Gray, out m, n, buf, ref id);
            int w = (int)m.W, h = (int)m.H, pitch = (w + 3) & ~3;
            if (x + w + 1 >= Size) { x = 1; y += row + 1; row = 0; }
            if (y + h + 1 >= Size) { Full = true; return new Glyph { Adv = m.IncX }; }
            for (int j = 0; j < h; j++)
                for (int i = 0; i < w; i++)
                    pixels[(y + h - 1 - j) * Size + x + i] = new Color32(255, 255, 255, (byte)Math.Min(255, buf[j * pitch + i] * 4));
            float u0 = (float)x / Size, u1 = (float)(x + w) / Size, v0 = (float)y / Size, v1 = (float)(y + h) / Size;
            var g = new Glyph
            {
                Ok = true, U0 = new Vector2(u0, v1), U1 = new Vector2(u1, v1), U2 = new Vector2(u1, v0), U3 = new Vector2(u0, v0),
                X0 = m.X, X1 = m.X + w, Y1 = m.Y, Y0 = m.Y - h, Adv = m.IncX
            };
            x += w + 1; row = Math.Max(row, h); dirty = true;
            return g;
        }
    }
}
