using System.Collections.Generic;
using UnityEngine;

namespace RavenSense
{
    public static partial class Draw
    {
        static readonly Font[] fonts = new Font[2];
        static readonly Dictionary<int, Glyph> cache = new Dictionary<int, Glyph>();
        static Material flat, icon;
        static readonly Material[] text = new Material[2];
        static readonly Mesh[] meshes = new Mesh[4];
        static bool stale;

        public static void Init()
        {
            for (int i = 0; i < 2; i++)
            {
                fonts[i] = UnityEngine.Font.CreateDynamicFontFromOSFont("Verdana", 11);
                fonts[i].hideFlags = HideFlags.HideAndDontSave;
                text[i] = new Material(Shader.Find("GUI/Text Shader")) { hideFlags = HideFlags.HideAndDontSave };
            }
            UnityEngine.Font.textureRebuilt += f => { if (f == fonts[0] || f == fonts[1]) stale = true; };
            flat = Fx.Mat(5, 10, 8, 0);
            var tex = new Texture2D(Icons.Count * Icons.Size, Icons.Size, TextureFormat.RGBA32, false) { hideFlags = HideFlags.HideAndDontSave, wrapMode = TextureWrapMode.Clamp };
            tex.SetPixels32(Icons.Build());
            tex.Apply();
            icon = new Material(Shader.Find("GUI/Text Shader")) { hideFlags = HideFlags.HideAndDontSave, mainTexture = tex };
            for (int i = 0; i < 4; i++)
            {
                meshes[i] = new Mesh { hideFlags = HideFlags.HideAndDontSave, indexFormat = UnityEngine.Rendering.IndexFormat.UInt32 };
                meshes[i].MarkDynamic();
            }
        }

        static Glyph GetGlyph(char ch, int px, bool bold)
        {
            int key = ch | px << 16 | (bold ? 1 << 30 : 0);
            if (cache.TryGetValue(key, out var g)) return g;
            var f = fonts[bold ? 1 : 0]; var st = bold ? FontStyle.Bold : FontStyle.Normal;
            f.RequestCharactersInTexture(ch.ToString(), px, st);
            if (f.GetCharacterInfo(ch, out var c, px, st))
                g = new Glyph { Ok = true, U0 = c.uvTopLeft, U1 = c.uvTopRight, U2 = c.uvBottomRight, U3 = c.uvBottomLeft, X0 = c.minX, X1 = c.maxX, Y0 = c.minY, Y1 = c.maxY, Adv = c.advance };
            cache[key] = g;
            return g;
        }

        public static void Begin()
        {
            if (stale) { stale = false; cache.Clear(); }
            Shapes.Clear(); Texts.Clear();
            O = Vector2.zero; K = 1; Layered = true;
        }

        public static void End(int layer)
        {
            // The atlas moved while this frame was being laid out, so its text coordinates are wrong; skip text once.
            bool skip = stale;
            GL.PushMatrix();
            GL.LoadPixelMatrix(0, Screen.width, Screen.height, 0);
            Flush(Shapes, meshes[layer * 2], skip);
            Flush(Texts, meshes[layer * 2 + 1], skip);
            GL.PopMatrix();
        }

        static void Flush(Buf b, Mesh m, bool skip)
        {
            if (b.N == 0) return;
            m.Clear();
            m.SetVertices(b.P, 0, b.N * 4); m.SetColors(b.C, 0, b.N * 4); m.SetUVs(0, b.U, 0, b.N * 4);
            if (index.Length < b.N * 4) { index = new int[Mathf.NextPowerOfTwo(b.N * 4)]; for (int i = 0; i < index.Length; i++) index[i] = i; }
            m.subMeshCount = b.Batches.Count;
            for (int i = 0; i < b.Batches.Count; i++)
            {
                int from = b.Batches[i].Value, to = i + 1 < b.Batches.Count ? b.Batches[i + 1].Value : b.N;
                m.SetIndices(index, from * 4, (to - from) * 4, MeshTopology.Quads, i, false);
            }
            for (int i = 0; i < b.Batches.Count; i++)
            {
                int t = b.Batches[i].Key;
                if (skip && (t == Font || t == FontBold)) continue;
                Material mat = t == Shape ? flat : t == Icon ? icon : text[t - 1];
                if (t == Font || t == FontBold) mat.mainTexture = fonts[t - 1].material.mainTexture;
                mat.SetPass(0);
                Graphics.DrawMeshNow(m, Matrix4x4.identity, i);
            }
        }
        static int[] index = new int[0];
    }
}
