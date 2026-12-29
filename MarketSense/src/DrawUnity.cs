using System;
using System.Collections.Generic;
using Il2CppInterop.Runtime.InteropTypes.Arrays;
using UnityEngine;

namespace MarketSense
{
    public static partial class Draw
    {
        static readonly Dictionary<int, Glyph> cache = new Dictionary<int, Glyph>();
        static Texture2D icons;
        static Transform root;
        static RectTransform block;
        static int used;

        class Layer { public CanvasRenderer R; public Mesh M; public bool On; }
        static readonly List<Layer> layers = new List<Layer>();
        static readonly Il2CppStructArray<Vector3> pos = new Il2CppStructArray<Vector3>(Buf.Max * 4);
        static readonly Il2CppStructArray<Color32> tint = new Il2CppStructArray<Color32>(Buf.Max * 4);
        static readonly Il2CppStructArray<Vector2> uv = new Il2CppStructArray<Vector2>(Buf.Max * 4);
        static Il2CppStructArray<int> index;

        

        public static void Init()
        {
            Letters.Init();
            icons = new Texture2D(Icons.Count * Icons.Size, Icons.Size, TextureFormat.RGBA32, false) { hideFlags = HideFlags.HideAndDontSave, wrapMode = TextureWrapMode.Clamp };
            icons.SetPixels32(Icons.Build());
            icons.Apply();
            index = new Il2CppStructArray<int>(Buf.Max * 6);
            for (int i = 0, v = 0; i < index.Length; i += 6, v += 4) { index[i] = v; index[i + 1] = v + 1; index[i + 2] = v + 2; index[i + 3] = v; index[i + 4] = v + 2; index[i + 5] = v + 3; }

            var o = new GameObject("MarketSense overlay") { hideFlags = HideFlags.HideAndDontSave };
            UnityEngine.Object.DontDestroyOnLoad(o);
            var c = o.AddComponent<Canvas>();
            c.renderMode = RenderMode.ScreenSpaceOverlay;
            c.sortingOrder = 32000;
            root = o.transform;

            // Stops clicks on our menu from also pressing the game's buttons behind it.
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
            if (!cache.TryGetValue(key, out var g)) cache[key] = g = Letters.Make(ch, px, bold);
            return g;
        }

        public static void Frame()
        {
            for (int i = used; i < layers.Count; i++) if (layers[i].On) { layers[i].R.Clear(); layers[i].On = false; }
            used = 0;
            if (Letters.Full) { cache.Clear(); Letters.Clear(); }
        }

        public static void Begin()
        {
            Shapes.Clear(); Texts.Clear();
            O = Vector2.zero; K = 1; Layered = true;
        }

        public static void End()
        {
            Letters.Upload();
            Flush(Shapes);
            Flush(Texts);
        }

        static unsafe void Flush(Buf b)
        {
            var P = (Vector3*)IntPtr.Add(pos.Pointer, 4 * IntPtr.Size);
            var C = (Color32*)IntPtr.Add(tint.Pointer, 4 * IntPtr.Size);
            var U = (Vector2*)IntPtr.Add(uv.Pointer, 4 * IntPtr.Size);
            for (int i = 0; i < b.Batches.Count; i++)
            {
                int t = b.Batches[i].Key, from = b.Batches[i].Value * 4, n = (i + 1 < b.Batches.Count ? b.Batches[i + 1].Value : b.N) * 4 - from;
                for (int k = 0; k < n; k++) { P[k] = new Vector3(b.P[from + k].x, -b.P[from + k].y); C[k] = b.C[from + k]; U[k] = b.U[from + k]; }
                Put(t == Shape ? Texture2D.whiteTexture : t == Icon ? icons : Letters.Tex, n);
            }
        }

        static void Put(Texture t, int n)
        {
            if (used == layers.Count)
            {
                var o = new GameObject("layer") { hideFlags = HideFlags.HideAndDontSave };
                var rt = o.AddComponent<RectTransform>();
                rt.SetParent(root, false);
                rt.anchorMin = rt.anchorMax = new Vector2(0, 1);
                rt.pivot = new Vector2(0, 1);
                rt.anchoredPosition = rt.sizeDelta = Vector2.zero;
                var l0 = new Layer { R = o.AddComponent<CanvasRenderer>(), M = new Mesh { hideFlags = HideFlags.HideAndDontSave } };
                l0.R.cullTransparentMesh = false;
                l0.M.MarkDynamic();
                layers.Add(l0);
            }
            var l = layers[used++];
            l.M.Clear();
            l.M.SetVertices(pos, 0, n); l.M.SetColors(tint, 0, n); l.M.SetUVs(0, uv, 0, n);
            l.M.SetTriangles(index, 0, n / 4 * 6, 0);
            l.R.SetMaterial(Canvas.GetDefaultCanvasMaterial(), t);
            l.R.SetMesh(l.M);
            l.On = true;
        }
    }
}
