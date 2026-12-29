using System.Collections.Generic;
using UnityEngine;

namespace EscapistsSense
{
    public static partial class Draw
    {
        static readonly Font[] fonts = new Font[2];
        static readonly Dictionary<int, Glyph> cache = new Dictionary<int, Glyph>();
        static Texture2D icons;
        static bool stale;
        static Transform root;
        static RectTransform block;
        static int used;

        class Layer { public CanvasRenderer R; public Mesh M; public bool On; }
        static readonly List<Layer> layers = new List<Layer>();
        static readonly List<Vector3> pos = new List<Vector3>();
        static readonly List<Color32> tint = new List<Color32>();
        static readonly List<Vector2> uv = new List<Vector2>();
        static readonly List<int> index = new List<int>();

        public static void Init()
        {
            for (int i = 0; i < 2; i++)
            {
                fonts[i] = UnityEngine.Font.CreateDynamicFontFromOSFont("Verdana", 11);
                fonts[i].hideFlags = HideFlags.HideAndDontSave;
            }
            UnityEngine.Font.textureRebuilt += f => { if (f == fonts[0] || f == fonts[1]) stale = true; };
            icons = new Texture2D(Icons.Count * Icons.Size, Icons.Size, TextureFormat.RGBA32, false) { hideFlags = HideFlags.HideAndDontSave, wrapMode = TextureWrapMode.Clamp };
            icons.SetPixels32(Icons.Build());
            icons.Apply();

            var o = new GameObject("EscapistsSense overlay") { hideFlags = HideFlags.HideAndDontSave };
            Object.DontDestroyOnLoad(o);
            var c = o.AddComponent<Canvas>();
            c.renderMode = RenderMode.ScreenSpaceOverlay;
            c.sortingOrder = 32000;
            root = o.transform;

            // Keeps clicks on the menu from reaching the game's own buttons under it.
            o.AddComponent<UnityEngine.UI.GraphicRaycaster>();
            var b = new GameObject("menu area") { hideFlags = HideFlags.HideAndDontSave };
            block = b.AddComponent<RectTransform>();
            block.SetParent(root, false);
            block.anchorMin = block.anchorMax = block.pivot = new Vector2(0, 1);
            b.AddComponent<UnityEngine.UI.Image>().color = Color.clear;
            b.SetActive(false);
        }

        public static void Block(bool on, Rect r)
        {
            if (block.gameObject.activeSelf != on) block.gameObject.SetActive(on);
            if (!on) return;
            block.anchoredPosition = new Vector2(r.x, -r.y);
            block.sizeDelta = r.size;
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

        public static void Frame()
        {
            for (int i = used; i < layers.Count; i++) if (layers[i].On) { layers[i].R.Clear(); layers[i].On = false; }
            used = 0;
        }

        public static void Begin()
        {
            if (stale) { stale = false; cache.Clear(); }
            Shapes.Clear(); Texts.Clear();
            O = Vector2.zero; K = 1; Layered = true;
        }

        public static void End()
        {
            // The atlas moved while this frame was being laid out, so its text coordinates are wrong; skip text once.
            bool skip = stale;
            Flush(Shapes, skip);
            Flush(Texts, skip);
        }

        static void Flush(Buf b, bool skip)
        {
            for (int i = 0; i < b.Batches.Count; i++)
            {
                int t = b.Batches[i].Key, from = b.Batches[i].Value * 4, to = (i + 1 < b.Batches.Count ? b.Batches[i + 1].Value : b.N) * 4;
                if (skip && (t == Font || t == FontBold)) continue;
                pos.Clear(); tint.Clear(); uv.Clear();
                for (int k = from; k < to; k++) { pos.Add(new Vector3(b.P[k].x, -b.P[k].y)); tint.Add(b.C[k]); uv.Add(b.U[k]); }
                Put(t == Shape ? Texture2D.whiteTexture : t == Icon ? icons : fonts[t - 1].material.mainTexture);
            }
        }

        public static void Sprite(Texture t, Rect r, Rect u, float a)
        {
            pos.Clear(); tint.Clear(); uv.Clear();
            pos.Add(new Vector3(r.xMin, -r.yMin)); pos.Add(new Vector3(r.xMax, -r.yMin)); pos.Add(new Vector3(r.xMax, -r.yMax)); pos.Add(new Vector3(r.xMin, -r.yMax));
            uv.Add(new Vector2(u.xMin, u.yMax)); uv.Add(new Vector2(u.xMax, u.yMax)); uv.Add(new Vector2(u.xMax, u.yMin)); uv.Add(new Vector2(u.xMin, u.yMin));
            for (int i = 0; i < 4; i++) tint.Add(new Color(1, 1, 1, a));
            Put(t);
        }

        static void Put(Texture t)
        {
            if (used == layers.Count)
            {
                var o = new GameObject("layer") { hideFlags = HideFlags.HideAndDontSave };
                var rt = o.AddComponent<RectTransform>();
                rt.SetParent(root, false);
                rt.anchorMin = rt.anchorMax = new Vector2(0, 1);
                rt.pivot = new Vector2(0, 1);
                rt.anchoredPosition = rt.sizeDelta = Vector2.zero;
                var n = new Layer { R = o.AddComponent<CanvasRenderer>(), M = new Mesh { hideFlags = HideFlags.HideAndDontSave } };
                n.M.MarkDynamic();
                layers.Add(n);
            }
            var l = layers[used++];
            int count = pos.Count / 4 * 6;
            if (index.Count > count) index.RemoveRange(count, index.Count - count);
            for (int v = index.Count / 6 * 4; index.Count < count; v += 4) { index.Add(v); index.Add(v + 1); index.Add(v + 2); index.Add(v); index.Add(v + 2); index.Add(v + 3); }
            l.M.Clear();
            l.M.SetVertices(pos); l.M.SetColors(tint); l.M.SetUVs(0, uv);
            l.M.SetTriangles(index, 0);
            l.R.SetMaterial(Canvas.GetDefaultCanvasMaterial(), t);
            l.R.SetMesh(l.M);
            l.On = true;
        }
    }
}
