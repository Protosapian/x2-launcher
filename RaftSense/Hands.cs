using System.Collections.Generic;
using HarmonyLib;
using UnityEngine;
using UnityEngine.Rendering;

namespace RaftSense
{
    // The shaders the game ships can't do rim light or fake reflections, so the shading is worked out here per vertex
    // and drawn over the original with one premultiplied pass.
    public static class Hands
    {
        class Part
        {
            public Renderer R;
            public Mesh Source, Out;
            public bool Arm, Fallback, Main, Told;
            public Vector3[] V, N;
        }

        const int MaxVerts = 20000;
        static readonly List<Part> parts = new List<Part>();
        static readonly Dictionary<Renderer, Part> known = new Dictionary<Renderer, Part>();
        static readonly Dictionary<Mesh, Mesh> readable = new Dictionary<Mesh, Mesh>();
        static readonly List<Vector3> v = new List<Vector3>(), n = new List<Vector3>();
        static readonly List<Color> col = new List<Color>();
        static readonly List<Renderer> found = new List<Renderer>();
        static CommandBuffer buf, bufMain;
        static Camera cam, camMain;
        public static System.Action<string> Note = m => { };
        static Material over;
        static readonly List<Material> flats = new List<Material>();
        static float scan;
        static readonly AccessTools.FieldRef<CharacterModelModifications, SkinnedMeshRenderer> arm = AccessTools.FieldRefAccess<CharacterModelModifications, SkinnedMeshRenderer>("armMesh");
        static readonly AccessTools.FieldRef<CharacterModelModifications, GameObject> suit = AccessTools.FieldRefAccess<CharacterModelModifications, GameObject>("armMeshHazmat");

        public static void Init()
        {
            buf = new CommandBuffer { name = "RaftSense hands" };
            bufMain = new CommandBuffer { name = "RaftSense hands main" };
            over = Fx.Mat(1, 10, 4, 2);
            over.SetFloat("_ZBias", -2);
        }

        static void Scan()
        {
            parts.Clear();
            var model = Game.Me.currentModel;
            int layer = LayerMasks.MASK_HandCamera.value;
            Game.Me.GetComponentsInChildren(false, found);
            foreach (var r in found)
            {
                if (!(r is SkinnedMeshRenderer || r is MeshRenderer)) continue;
                bool held = Game.Me.rightHandParent != null && r.transform.IsChildOf(Game.Me.rightHandParent) || Game.Me.leftHandParent != null && r.transform.IsChildOf(Game.Me.leftHandParent);
                if (r.gameObject.layer != layer && !held) continue;
                if (!known.TryGetValue(r, out var p))
                    known[r] = p = new Part { R = r, Arm = r == arm(model) || suit(model) != null && r.transform.IsChildOf(suit(model).transform) };
                p.Main = (cam.cullingMask & 1 << r.gameObject.layer) == 0;
                parts.Add(p);
            }
            if (known.Count > 400) { foreach (var p in known.Values) if (p.Out != null) Object.Destroy(p.Out); known.Clear(); parts.Clear(); scan = 0; }
        }

        // Most item models are uploaded without a CPU copy, so read them back from the graphics card once.
        static Mesh Readable(Mesh m)
        {
            if (m.isReadable) return m;
            if (readable.TryGetValue(m, out var c)) return c;
            readable[m] = null;
            c = new Mesh { hideFlags = HideFlags.HideAndDontSave, indexFormat = m.indexFormat };
            using (var b = m.GetVertexBuffer(0))
            {
                if (b == null || m.vertexBufferCount > 1) return null;
                var d = new byte[b.stride * b.count];
                b.GetData(d);
                c.SetVertexBufferParams(m.vertexCount, m.GetVertexAttributes());
                c.SetVertexBufferData(d, 0, 0, d.Length);
            }
            using (var b = m.GetIndexBuffer())
            {
                if (b == null) return null;
                var d = new byte[b.stride * b.count];
                b.GetData(d);
                c.SetIndexBufferParams(b.count, m.indexFormat);
                c.SetIndexBufferData(d, 0, 0, d.Length);
            }
            c.subMeshCount = m.subMeshCount;
            for (int i = 0; i < m.subMeshCount; i++) c.SetSubMesh(i, m.GetSubMesh(i), MeshUpdateFlags.DontRecalculateBounds);
            c.RecalculateNormals();
            c.RecalculateBounds();
            // A readback that failed quietly comes back as zeros, and the size gives it away.
            if ((c.bounds.size - m.bounds.size).magnitude > m.bounds.size.magnitude * 0.2f + 1e-4f) return null;
            return readable[m] = c;
        }

        static void Load(Part p, Mesh from)
        {
            from.GetVertices(v); from.GetNormals(n);
            if (n.Count != v.Count) { from.RecalculateNormals(); from.GetNormals(n); }
            p.V = v.ToArray(); p.N = n.ToArray();
            if (p.Out == null) { p.Out = new Mesh { hideFlags = HideFlags.HideAndDontSave, indexFormat = IndexFormat.UInt32 }; p.Out.MarkDynamic(); }
            p.Out.Clear();
            p.Out.SetVertices(v);
            var all = new List<int>(); var one = new List<int>();
            for (int i = 0; i < from.subMeshCount; i++) if (from.GetTopology(i) == MeshTopology.Triangles) { from.GetTriangles(one, i); all.AddRange(one); }
            p.Out.SetTriangles(all, 0, false);
            p.Out.bounds = new Bounds(Vector3.zero, Vector3.one * 1000);
        }

        static Mesh baked;

        static bool Prepare(Part p, out Matrix4x4 x)
        {
            x = p.R.localToWorldMatrix;
            if (p.R is SkinnedMeshRenderer s)
            {
                if (s.sharedMesh == null || s.sharedMesh.vertexCount > MaxVerts) return false;
                if (baked == null) baked = new Mesh { hideFlags = HideFlags.HideAndDontSave };
                s.BakeMesh(baked);
                if (baked.vertexCount == 0) return false;
                x = Matrix4x4.TRS(s.transform.position, s.transform.rotation, Vector3.one);
                if (p.Out == null || p.Source != s.sharedMesh) { p.Source = s.sharedMesh; Load(p, baked); return true; }
                baked.GetVertices(v); baked.GetNormals(n);
                if (n.Count != v.Count) return false;
                v.CopyTo(p.V); n.CopyTo(p.N);
                p.Out.SetVertices(v);
                return true;
            }
            var f = p.R.GetComponent<MeshFilter>();
            if (f == null || f.sharedMesh == null || f.sharedMesh.vertexCount > MaxVerts) return false;
            if (p.Source == f.sharedMesh && p.Out != null) return true;
            var m = Readable(f.sharedMesh);
            if (m == null || m.vertexCount == 0) return false;
            p.Source = f.sharedMesh;
            Load(p, m);
            return true;
        }

        static void Shade(Part p, Matrix4x4 x, int mode, Color a, Color b)
        {
            float t = Time.time * S.HandSpeed.V / 100, dark = S.HandDark.V / 100, g = S.HandGlow.V / 100, sharp = S.HandRim.V;
            var view = (p.Main ? camMain : cam).transform.worldToLocalMatrix * x;
            col.Clear();
            for (int i = 0; i < p.V.Length; i++)
            {
                Vector3 q = view.MultiplyPoint3x4(p.V[i]), m = view.MultiplyVector(p.N[i]).normalized;
                Vector3 look = -q.normalized;
                float f = 1 - Mathf.Clamp01(Mathf.Abs(Vector3.Dot(m, look))), rim = Mathf.Pow(f, sharp);
                Color c; float cover = dark;
                switch (mode)
                {
                    case 0: c = a * (a.a * (0.75f + 0.25f * m.y)); cover = a.a; break;
                    case 1: c = a * (0.12f * g) + Color.Lerp(a, b, f) * (rim * g * 1.5f); break;
                    case 2: float k = 0.35f + 0.65f * Mathf.Pow(Mathf.Sin(t * 2.5f), 2); c = Color.Lerp(b, a, k) * ((0.15f + rim * 1.4f) * g * k); break;
                    case 3: c = Fx.Rainbow(q.y * 1.3f + q.x * 0.6f + t * 0.3f) * ((0.22f + rim * 1.2f) * g); break;
                    case 4:
                        Vector3 r = Vector3.Reflect(q.normalized, m);
                        float band = Mathf.Pow(0.5f + 0.5f * Mathf.Sin(r.y * 9 + r.x * 3 + t * 0.8f), 3), sky = Mathf.SmoothStep(0, 1, r.y * 1.4f + 0.45f), spark = Mathf.Pow(Mathf.Clamp01(Vector3.Dot(r, new Vector3(0.4f, 0.75f, 0.5f).normalized)), 26);
                        c = Color.Lerp(a * 0.12f, Color.Lerp(a, Color.white, 0.35f), sky) * (0.45f + band * 0.55f) + b * (rim * 0.7f * g) + Color.white * (spark * 1.4f);
                        cover = Mathf.Max(dark, 0.92f);
                        break;
                    case 5: c = Color.Lerp(a, b, 0.5f + 0.5f * Mathf.Sin(q.y * 7 + q.z * 5 + t * 1.6f)) * ((0.28f + rim * 1.1f) * g); break;
                    default:
                        float w = Mathf.Sin(q.x * 11 + t * 0.5f) * Mathf.Sin(q.y * 13 - t * 0.4f) * Mathf.Sin(q.z * 9 + t * 0.3f);
                        float h = Mathf.Sin(i * 12.9898f) * 43758.547f; h -= Mathf.Floor(h);
                        float star = h > 0.94f ? Mathf.Pow(0.5f + 0.5f * Mathf.Sin(t * 3 + h * 900), 4) : 0;
                        c = Color.Lerp(a * 0.25f, b * 0.8f, 0.5f + 0.5f * w) * (0.45f * g) + a * (rim * g) + Color.white * star;
                        cover = Mathf.Max(dark, 0.85f);
                        break;
                }
                c.a = cover;
                col.Add(c);
            }
            p.Out.SetColors(col);
        }

        public static void Draw()
        {
            var c = Game.Me.HandCamera;
            if (c == null) return;
            if (cam != c)
            {
                if (cam != null) cam.RemoveCommandBuffer(CameraEvent.AfterForwardAlpha, buf);
                cam = c;
                cam.AddCommandBuffer(CameraEvent.AfterForwardAlpha, buf);
            }
            if (camMain != Game.Me.Camera)
            {
                if (camMain != null) camMain.RemoveCommandBuffer(CameraEvent.AfterForwardAlpha, bufMain);
                camMain = Game.Me.Camera;
                camMain.AddCommandBuffer(CameraEvent.AfterForwardAlpha, bufMain);
            }
            buf.Clear(); bufMain.Clear();
            if (!S.HandCham.V && !S.ItemCham.V || Game.Third || !Game.Alive) return;
            if (Time.unscaledTime > scan) { scan = Time.unscaledTime + 0.4f; Scan(); }
            int used = 0;
            foreach (var p in parts)
            {
                if (p.R == null || !p.R.enabled || !p.R.gameObject.activeInHierarchy || !(p.Arm ? S.HandCham.V : S.ItemCham.V)) continue;
                int mode = p.Arm ? S.HandM.V : S.ItemM.V;
                Color a = p.Arm ? S.HandC.C : S.ItemC.C, b = p.Arm ? S.HandC2.C : S.ItemC2.C;
                var to = p.Main ? bufMain : buf;
                Matrix4x4 x = default;
                bool shaded = !p.Fallback && Prepare(p, out x);
                if (!p.Told) { p.Told = true; Note($"Hand part {p.R.name}, {p.R.GetType().Name}, layer {LayerMask.LayerToName(p.R.gameObject.layer)}, arm {p.Arm}, shaded {shaded}, main camera {p.Main}, vertices {(p.Out != null ? p.Out.vertexCount : 0)}"); }
                if (shaded)
                {
                    Shade(p, x, mode, a, b);
                    to.DrawMesh(p.Out, x, over, 0, 0);
                    continue;
                }
                p.Fallback = true;
                if (used == flats.Count) flats.Add(new Material(over) { hideFlags = HideFlags.HideAndDontSave });
                var mat = flats[used++];
                float k = mode == 2 ? 0.35f + 0.65f * Mathf.Pow(Mathf.Sin(Time.time * 2.5f), 2) : 1;
                Color flat = mode == 3 ? Fx.Rainbow(Time.time * 0.3f) : a;
                mat.SetColor("_Color", new Color(flat.r * 0.6f * k, flat.g * 0.6f * k, flat.b * 0.6f * k, 0.6f));
                var sm = p.R is SkinnedMeshRenderer s ? s.sharedMesh : p.R.GetComponent<MeshFilter>()?.sharedMesh;
                if (sm != null) for (int i = 0; i < sm.subMeshCount; i++) to.DrawRenderer(p.R, mat, i, 0);
            }
        }

        public static void Reset() { parts.Clear(); known.Clear(); buf?.Clear(); bufMain?.Clear(); }
    }
}
