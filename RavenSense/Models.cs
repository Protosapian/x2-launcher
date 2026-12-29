using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using UnityEngine;
using Object = UnityEngine.Object;

namespace RavenSense
{
    public static class Models
    {
        class Loaded { public Model M; public Mesh Skin, Flat; public Material[] Mats; }
        class Rig { public string File; public Loaded L; public GameObject Go; public Transform Root; public Transform[] Nodes, Src; public SkinnedMeshRenderer R; public bool Shown; }
        class Gun { public string File; public GameObject A, B; public MeshRenderer Ra, Rb; public List<Renderer> Hid = new List<Renderer>(); public Renderer Like, LikeB; public Vector3 P, S; public Quaternion Q; }

        public static string Dir;
        public static string[] Files = new string[0];
        public static Action<string> Error = s => { };
        static readonly Dictionary<string, Loaded> cache = new Dictionary<string, Loaded>();
        static readonly Dictionary<Actor, Rig> rigs = new Dictionary<Actor, Rig>();
        static readonly Dictionary<Weapon, Gun> guns = new Dictionary<Weapon, Gun>();
        static readonly List<Actor> gone = new List<Actor>();
        static readonly HashSet<Actor> keep = new HashSet<Actor>();
        const int MaxBots = 12;

        public static void Refresh()
        {
            Files = Directory.GetFiles(Dir, "*.*", SearchOption.AllDirectories)
                .Where(f => new[] { ".glb", ".gltf", ".vrm", ".obj" }.Contains(Path.GetExtension(f).ToLowerInvariant()))
                .Select(f => f.Substring(Dir.Length + 1)).OrderBy(f => f).ToArray();
        }

        public static void Do(int what)
        {
            if (what == 5) { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo { FileName = Dir, UseShellExecute = true }); return; }
            if (what == 4) { S.MdlMe.V = S.MdlFoe.V = S.MdlMate.V = S.MdlGuns.V = ""; Hud.Log("Custom models removed"); return; }
            Refresh();
            if (S.ModelList.Sel >= Files.Length) { Hud.Log("Put a model in the RavenSense models folder first"); return; }
            string f = Files[S.ModelList.Sel];
            cache.Remove(f);
            if (Get(f) == null) return;
            if (what == 0) S.MdlMe.V = f;
            else if (what == 1) S.MdlFoe.V = f;
            else if (what == 2) S.MdlMate.V = f;
            else
            {
                var w = Game.Ready ? Game.Gun : null;
                if (w == null) { Hud.Log("Hold a gun first"); return; }
                foreach (var s in fit) s.Reset();
                Put(Key(w), f);
                Drop(w);
            }
            if (what < 3) Reset();
            Hud.Log("Using " + f);
        }

        static Loaded Get(string file)
        {
            if (string.IsNullOrEmpty(file)) return null;
            if (cache.TryGetValue(file, out var l)) return l;
            try { l = Build(Model.Load(Path.Combine(Dir, file))); }
            catch (Exception e)
            {
                Error(file + ": " + e);
                Hud.Log($"Can't load {file}: {e.Message}", new Color(1, 0.4f, 0.4f));
            }
            return cache[file] = l;
        }

        static Loaded Build(Model m)
        {
            if (m.Rigged) m.Fit();
            var l = new Loaded { M = m, Mats = m.Parts.Select(p => Mat(m.Mats[p.Mat])).ToArray() };
            l.Skin = Make(m, m.V, m.N);
            l.Skin.boneWeights = m.W.ToArray();
            l.Skin.bindposes = m.Binds.ToArray();
            l.Flat = Make(m, Enumerable.Range(0, m.V.Count).Select(i => m.Align * m.Skin(i, null, null)).ToList(), null);
            return l;
        }

        static Mesh Make(Model m, List<Vector3> v, List<Vector3> n)
        {
            var x = new Mesh { name = m.Name, hideFlags = HideFlags.HideAndDontSave, indexFormat = UnityEngine.Rendering.IndexFormat.UInt32 };
            x.SetVertices(v); x.SetUVs(0, m.UV);
            if (n != null && m.HasNormals) x.SetNormals(n);
            x.subMeshCount = m.Parts.Count;
            for (int i = 0; i < m.Parts.Count; i++) x.SetTriangles(m.Parts[i].Tris, i);
            if (n == null || !m.HasNormals) x.RecalculateNormals();
            for (int i = 0; i < m.Parts.Count; i++)
            {
                if (!m.Mats[m.Parts[i].Mat].Two) continue;
                var t = m.Parts[i].Tris; var both = new List<int>(t);
                for (int k = 0; k < t.Count; k += 3) { both.Add(t[k]); both.Add(t[k + 2]); both.Add(t[k + 1]); }
                x.SetTriangles(both, i);
            }
            x.RecalculateBounds();
            return x;
        }

        static Texture2D Tex(byte[] png)
        {
            if (png == null) return null;
            var t = new Texture2D(2, 2, TextureFormat.RGBA32, true) { hideFlags = HideFlags.HideAndDontSave };
            if (ImageConversion.LoadImage(t, png)) return t;
            Hud.Log("One texture isn't PNG or JPG, so it stays plain");
            return null;
        }

        static Material Mat(ModelMat d)
        {
            var sh = Shader.Find(d.Blend ? "Legacy Shaders/Transparent/Diffuse" : d.Cut ? "Legacy Shaders/Transparent/Cutout/Diffuse" : "Standard") ?? Shader.Find("Standard");
            var m = new Material(sh) { hideFlags = HideFlags.HideAndDontSave, color = d.C, mainTexture = Tex(d.Png) };
            m.SetFloat("_Metallic", d.Metal); m.SetFloat("_Glossiness", d.Smooth);
            if (d.Glow.maxColorComponent > 0.01f)
            {
                m.EnableKeyword("_EMISSION");
                m.SetColor("_EmissionColor", d.Glow);
                m.SetTexture("_EmissionMap", Tex(d.GlowPng));
            }
            return m;
        }

        public static SkinnedMeshRenderer Body(Actor a) => rigs.TryGetValue(a, out var r) && r.Shown && r.R != null ? r.R : a.skinnedRenderer;

        static Rig NewRig(Actor a, string file, Loaded l)
        {
            var r = new Rig { File = file, L = l, Go = new GameObject("RavenSense model") };
            r.Root = new GameObject("rig").transform;
            r.Root.SetParent(r.Go.transform, false);
            r.Nodes = l.M.Nodes.Select(n => new GameObject(n.Name).transform).ToArray();
            for (int i = 0; i < r.Nodes.Length; i++)
            {
                var n = l.M.Nodes[i];
                r.Nodes[i].SetParent(n.Parent < 0 ? r.Root : r.Nodes[n.Parent], false);
                r.Nodes[i].localPosition = n.P; r.Nodes[i].localRotation = n.R; r.Nodes[i].localScale = n.S;
            }
            var skin = new GameObject("skin") { layer = a.skinnedRenderer.gameObject.layer };
            skin.transform.SetParent(r.Go.transform, false);
            r.R = skin.AddComponent<SkinnedMeshRenderer>();
            r.R.sharedMesh = l.Skin;
            r.R.bones = l.M.Bones.Select(b => r.Nodes[b]).ToArray();
            r.R.sharedMaterials = l.Mats;
            r.R.updateWhenOffscreen = true;
            var bones = a.skinnedRenderer.bones;
            r.Src = Model.SoldierBones.Select(n => bones.FirstOrDefault(b => b != null && b.name == n)).ToArray();
            return r;
        }

        static void Pose(Actor a, Rig r)
        {
            var m = r.L.M; float size = S.ModelSize.V / 100;
            if (!m.Rigged || r.Src[13] == null || r.Src[16] == null || r.Src[0] == null)
            {
                float s = 1.8f / Mathf.Max(m.Max.y - m.Min.y, Mathf.Max(m.Max.x - m.Min.x, m.Max.z - m.Min.z), 1e-4f) * size;
                r.Root.localScale = Vector3.one * s;
                r.Root.rotation = a.transform.rotation * m.Align;
                r.Root.position = a.Position() - a.transform.rotation * (new Vector3((m.Min.x + m.Max.x) / 2, m.Min.y, (m.Min.z + m.Max.z) / 2) * s);
                return;
            }
            float k = m.Scale * size;
            r.Root.localScale = Vector3.one * k;
            for (int i = 0; i < m.Node.Length; i++)
            {
                if (m.Node[i] < 0 || r.Src[i] == null) continue;
                var n = r.Nodes[m.Node[i]];
                n.rotation = r.Src[i].rotation * m.Fix[i];
                if (i != 0) continue;
                Vector3 legs = (r.Src[13].position + r.Src[16].position) / 2;
                legs.y = Mathf.LerpUnclamped(a.Position().y, legs.y, size);
                n.position = legs + n.rotation * (m.HipOffset * k);
            }
        }

        static void Show(Actor a, Rig r, bool on)
        {
            r.Shown = on;
            if (r.Go != null && r.Go.activeSelf != on) r.Go.SetActive(on);
            if (a == null) return;
            if (a.skinnedRenderer != null) a.skinnedRenderer.forceRenderingOff = on;
            foreach (var x in a.accessoryRenderer) if (x != null) x.forceRenderingOff = on;
        }

        static void One(Actor a, string file, bool on)
        {
            var l = Get(file);
            if (l == null || a.skinnedRenderer == null) return;
            keep.Add(a);
            if (!rigs.TryGetValue(a, out var r) || r.Go == null || r.File != file) { if (r != null) Kill(a, r); rigs[a] = r = NewRig(a, file, l); }
            Show(a, r, on);
            if (on) Pose(a, r);
        }

        static void Kill(Actor a, Rig r) { Show(a, r, false); if (r.Go != null) Object.Destroy(r.Go); rigs.Remove(a); }

        static readonly Comparison<Info> byDistance = (x, y) => (x.A.Position() - from).sqrMagnitude.CompareTo((y.A.Position() - from).sqrMagnitude);
        static Vector3 from;
        static readonly List<Info> near = new List<Info>();

        static void Bots(List<Info> all, string file)
        {
            if (file == "") return;
            near.Clear(); near.AddRange(all);
            from = Game.Cam.transform.position;
            near.Sort(byDistance);
            for (int i = 0; i < near.Count && i < MaxBots; i++)
                if (near[i].A != null) One(near[i].A, file, !near[i].A.fallenOver && !(near[i].A.IsSeated() && near[i].A.seat.enclosed));
        }

        public static void Tick()
        {
            keep.Clear();
            if (S.MdlMe.V != "") One(Game.Me, S.MdlMe.V, Game.Alive && !Game.Me.fallenOver && Game.Ctl.tpCamera.enabled);
            Bots(Game.Enemies, S.MdlFoe.V);
            Bots(Game.Mates, S.MdlMate.V);
            gone.Clear();
            foreach (var a in rigs.Keys) if (!keep.Contains(a)) gone.Add(a);
            foreach (var a in gone) Kill(a, rigs[a]);
            Guns();
        }

        static readonly Slider[] fit = { S.GunSize, S.GunX, S.GunY, S.GunZ, S.GunYaw, S.GunPitch, S.GunRoll };
        static string held = "";
        static string Key(Weapon w) => (w.weaponEntry != null ? w.weaponEntry.name : w.name.Replace("(Clone)", "")).Replace('|', ' ').Replace('\t', ' ');

        static string Entry(string gun) => S.MdlGuns.V.Split('|').FirstOrDefault(e => e.StartsWith(gun + "\t"));
        static void Put(string gun, string file)
        {
            var rest = S.MdlGuns.V.Split('|').Where(e => e != "" && !e.StartsWith(gun + "\t")).ToList();
            rest.Add(gun + "\t" + file + "\t" + string.Join("\t", fit.Select(s => s.Save())));
            S.MdlGuns.V = string.Join("|", rest);
        }

        static void Guns()
        {
            if (S.MdlGuns.V == "" && guns.Count == 0) { held = ""; return; }
            var w = Game.Alive ? Game.Gun : null;
            if (w == null) return;
            string key = Key(w), e = Entry(key);
            if (e == null) { Drop(w); held = ""; return; }
            var a = e.Split('\t');
            if (held != key) { held = key; for (int i = 0; i < fit.Length && i + 2 < a.Length; i++) fit[i].Load(a[i + 2]); }
            else if (Menu.Open) Put(key, a[1]);
            if (!guns.TryGetValue(w, out var g) || g.A == null || g.File != a[1])
            {
                if (g != null) Drop(w);
                var l = Get(a[1]);
                if (l == null || (g = NewGun(w, a[1], l)) == null) return;
                guns[w] = g;
            }
            Fit(g);
            g.Ra.enabled = g.Like != null && g.Like.enabled;
            if (g.Rb != null && g.LikeB != null) { g.Rb.enabled = g.LikeB.enabled; g.Rb.shadowCastingMode = g.LikeB.shadowCastingMode; }
        }

        static GameObject Piece(Loaded l, Transform parent, Renderer like, out MeshRenderer r)
        {
            var go = new GameObject("RavenSense gun") { layer = like.gameObject.layer };
            go.transform.SetParent(parent, false);
            go.AddComponent<MeshFilter>().sharedMesh = l.Flat;
            r = go.AddComponent<MeshRenderer>();
            r.sharedMaterials = l.Mats;
            r.shadowCastingMode = like.shadowCastingMode;
            return go;
        }

        static float Volume(Renderer r) { Vector3 s = r.bounds.size; return s.sqrMagnitude; }
        static bool Solid(Renderer r) => r is MeshRenderer || r is SkinnedMeshRenderer;

        static Gun NewGun(Weapon w, string file, Loaded l)
        {
            Transform mz = w.CurrentMuzzle();
            var scope = w.configuration.scopeAimObject;
            var list = F.Renderers(w).Where(r => r != null && Solid(r) && r != w.arms && r.gameObject.activeInHierarchy && !(scope != null && r.transform.IsChildOf(scope.transform))).ToList();
            if (mz == null || list.Count == 0) return null;
            Vector3 min = Vector3.one * 1e9f, max = -min;
            var toMuzzle = Matrix4x4.TRS(mz.position, mz.rotation, Vector3.one).inverse;
            foreach (var r in list)
            {
                var mesh = r is SkinnedMeshRenderer s ? s.sharedMesh : r.GetComponent<MeshFilter>()?.sharedMesh;
                if (mesh == null) continue;
                var b = mesh.bounds; var x = toMuzzle * r.transform.localToWorldMatrix;
                for (int i = 0; i < 8; i++)
                {
                    Vector3 p = x.MultiplyPoint3x4(b.center + Vector3.Scale(b.extents, new Vector3((i & 1) * 2 - 1, (i & 2) - 1, (i & 4) / 2 - 1)));
                    min = Vector3.Min(min, p); max = Vector3.Max(max, p);
                }
            }
            var g = new Gun { File = file, Like = list.OrderByDescending(Volume).First() };
            var fb = l.Flat.bounds;
            g.Q = fb.size.x > fb.size.z ? Quaternion.Euler(0, -90, 0) : Quaternion.identity;
            g.S = Vector3.one * ((max.z - min.z) / Mathf.Max(fb.size.x, fb.size.z, 1e-5f));
            g.P = (min + max) / 2;
            g.A = Piece(l, mz, g.Like, out g.Ra);
            foreach (var r in list) { r.forceRenderingOff = true; g.Hid.Add(r); }

            if (Game.Me.weaponImposterRenderers == null || !Game.Me.weaponImposterRenderers.TryGetValue(w, out var third)) return g;
            var solid = third.Where(r => r != null && Solid(r)).ToArray();
            if (solid.Length == 0) return g;
            g.LikeB = solid.OrderByDescending(Volume).First();
            var top = g.LikeB.transform;
            while (top.parent != null && top.parent != Game.Ctl.TpWeaponParent()) top = top.parent;
            var hold = top.GetComponentsInChildren<Transform>(true).FirstOrDefault(t => t.name == mz.name);
            if (hold == null)
            {
                // No muzzle in the third person copy, so mirror where it sits relative to a part that both have.
                var twin = list.FirstOrDefault(r => r.name == g.LikeB.name) ?? g.Like;
                hold = new GameObject("RavenSense muzzle").transform;
                hold.SetParent(g.LikeB.transform, false);
                hold.localPosition = twin.transform.InverseTransformPoint(mz.position);
                hold.localRotation = Quaternion.Inverse(twin.transform.rotation) * mz.rotation;
            }
            g.B = Piece(l, hold, g.LikeB, out g.Rb);
            foreach (var r in solid) { r.forceRenderingOff = true; g.Hid.Add(r); }
            return g;
        }

        static void Fit(Gun g)
        {
            var fb = g.Ra.GetComponent<MeshFilter>().sharedMesh.bounds;
            Quaternion q = Quaternion.Euler(S.GunPitch.V, S.GunYaw.V, S.GunRoll.V) * g.Q;
            float s = g.S.x * S.GunSize.V / 100;
            Vector3 p = g.P + new Vector3(S.GunX.V, S.GunY.V, S.GunZ.V) / 100 - q * (fb.center * s);
            Place(g.A.transform, p, q, s);
            if (g.B != null) Place(g.B.transform, p, q, s);
        }

        static void Place(Transform t, Vector3 p, Quaternion q, float s)
        {
            float k = Mathf.Max(Mathf.Abs(t.parent.lossyScale.x), 1e-4f);
            t.localRotation = q; t.localPosition = p / k; t.localScale = Vector3.one * (s / k);
        }

        static void Drop(Weapon w)
        {
            if (!guns.TryGetValue(w, out var g)) return;
            foreach (var r in g.Hid) if (r != null) r.forceRenderingOff = false;
            if (g.A != null) Object.Destroy(g.A);
            if (g.B != null) Object.Destroy(g.B);
            guns.Remove(w);
        }

        public static IEnumerable<Renderer> GunParts(Weapon w) { if (guns.TryGetValue(w, out var g) && g.Ra != null) yield return g.Ra; }

        public static void Reset()
        {
            foreach (var kv in rigs.ToArray()) Kill(kv.Key, kv.Value);
            foreach (var w in guns.Keys.ToArray()) Drop(w);
            held = "";
        }
    }
}
