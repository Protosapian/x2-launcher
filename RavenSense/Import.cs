using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using UnityEngine;

namespace RavenSense
{
    public class ModelMat { public string Name; public Color C = Color.white, Glow = Color.black; public byte[] Png, GlowPng; public bool Cut, Blend, Two; public float Metal, Smooth = 0.3f; }
    public class ModelNode { public string Name; public int Parent = -1; public Vector3 P, S = Vector3.one; public Quaternion R = Quaternion.identity; public Vector3 WP; public Quaternion WR; public float WS; }
    public class ModelPart { public int Mat; public List<int> Tris = new List<int>(); }

    // Reads .glb, .gltf, .vrm and .obj into Unity's left-handed space, everything as one skinned mesh.
    public class Model
    {
        public string Name;
        public readonly List<ModelNode> Nodes = new List<ModelNode>();
        public readonly List<Vector3> V = new List<Vector3>(), N = new List<Vector3>();
        public readonly List<Vector2> UV = new List<Vector2>();
        public readonly List<BoneWeight> W = new List<BoneWeight>();
        public readonly List<int> Bones = new List<int>();
        public readonly List<Matrix4x4> Binds = new List<Matrix4x4>();
        public readonly List<ModelPart> Parts = new List<ModelPart>();
        public readonly List<ModelMat> Mats = new List<ModelMat>();
        public bool HasNormals = true;

        public bool Rigged;
        public readonly Dictionary<string, int> Map = new Dictionary<string, int>();
        public Quaternion Align = Quaternion.identity;
        public Vector3 Min, Max;

        public static Vector3 Rot(Quaternion q, Vector3 v) => q * v;
        public static Quaternion Inv(Quaternion q) => new Quaternion(-q.x, -q.y, -q.z, q.w);
        public static Quaternion Norm(Quaternion q)
        {
            float l = Mathf.Sqrt(q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w);
            return l < 1e-8f ? Quaternion.identity : new Quaternion(q.x / l, q.y / l, q.z / l, q.w / l);
        }

        public static Quaternion Between(Vector3 a, Vector3 b)
        {
            a = a.normalized; b = b.normalized;
            float d = Vector3.Dot(a, b);
            if (d < -0.9999f)
            {
                Vector3 x = Vector3.Cross(Mathf.Abs(a.x) < 0.8f ? Vector3.right : Vector3.up, a).normalized;
                return new Quaternion(x.x, x.y, x.z, 0);
            }
            Vector3 c = Vector3.Cross(a, b);
            return Norm(new Quaternion(c.x, c.y, c.z, 1 + d));
        }

        public static Quaternion Basis(Vector3 x, Vector3 y, Vector3 z)
        {
            float t = x.x + y.y + z.z;
            if (t > 0) { float s = Mathf.Sqrt(t + 1) * 2; return Norm(new Quaternion((y.z - z.y) / s, (z.x - x.z) / s, (x.y - y.x) / s, s / 4)); }
            if (x.x > y.y && x.x > z.z) { float s = Mathf.Sqrt(1 + x.x - y.y - z.z) * 2; return Norm(new Quaternion(s / 4, (y.x + x.y) / s, (z.x + x.z) / s, (y.z - z.y) / s)); }
            if (y.y > z.z) { float s = Mathf.Sqrt(1 + y.y - x.x - z.z) * 2; return Norm(new Quaternion((y.x + x.y) / s, s / 4, (z.y + y.z) / s, (z.x - x.z) / s)); }
            { float s = Mathf.Sqrt(1 + z.z - x.x - y.y) * 2; return Norm(new Quaternion((z.x + x.z) / s, (z.y + y.z) / s, s / 4, (x.y - y.x) / s)); }
        }

        public static Model Load(string file)
        {
            var m = new Model { Name = Path.GetFileName(file) };
            string dir = Path.GetDirectoryName(file), ext = Path.GetExtension(file).ToLowerInvariant();
            if (ext == ".obj") m.Obj(file, dir);
            else m.Gltf(File.ReadAllBytes(file), dir);
            if (m.V.Count == 0) throw new Exception("there is no mesh in this file");
            m.Rest();
            return m;
        }

        static object At(object o, string k) => o is Dictionary<string, object> d && d.TryGetValue(k, out var v) ? v : null;
        static object At(object o, params string[] k) { foreach (var x in k) o = At(o, x); return o; }
        static List<object> Arr(object o, string k) => At(o, k) as List<object> ?? new List<object>();
        static int Int(object o, string k, int def = -1) => At(o, k) is double d ? (int)d : def;
        static float F(object o, float def = 0) => o is double d ? (float)d : def;
        static float[] Fs(object o) => (o as List<object>)?.Select(x => F(x)).ToArray();

        object json; byte[] bin; readonly Dictionary<int, byte[]> buffers = new Dictionary<int, byte[]>(); string folder;

        byte[] Uri(string uri)
        {
            if (uri.StartsWith("data:")) return Convert.FromBase64String(uri.Substring(uri.IndexOf(',') + 1));
            string p = Path.GetFullPath(Path.Combine(folder, System.Uri.UnescapeDataString(uri)));
            // Only files that sit next to the model, so a downloaded model can't point at anything else on the disk.
            if (!p.StartsWith(Path.GetFullPath(folder).TrimEnd('\\', '/') + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase)) throw new Exception("it points at a file outside its own folder");
            if (!File.Exists(p)) throw new Exception("missing file " + uri + ", put it next to the model");
            return File.ReadAllBytes(p);
        }

        byte[] Buffer(int i)
        {
            if (buffers.TryGetValue(i, out var b)) return b;
            return buffers[i] = At(Arr(json, "buffers")[i], "uri") is string u ? Uri(u) : bin;
        }

        float[] Read(int acc, out int n)
        {
            var a = Arr(json, "accessors")[acc];
            int count = Int(a, "count"), type = Int(a, "componentType");
            n = (string)At(a, "type") switch { "SCALAR" => 1, "VEC2" => 2, "VEC3" => 3, "VEC4" => 4, "MAT4" => 16, _ => throw new Exception("unknown accessor type") };
            var r = new float[count * n];
            int view = Int(a, "bufferView");
            if (view < 0) return r;
            var v = Arr(json, "bufferViews")[view];
            var d = Buffer(Int(v, "buffer"));
            int size = type == 5126 || type == 5125 ? 4 : type == 5122 || type == 5123 ? 2 : 1;
            int off = Int(v, "byteOffset", 0) + Int(a, "byteOffset", 0), stride = Int(v, "byteStride", 0);
            if (stride == 0) stride = size * n;
            bool norm = At(a, "normalized") is bool nb && nb;
            for (int i = 0; i < count; i++)
                for (int c = 0; c < n; c++)
                {
                    int p = off + i * stride + c * size;
                    float x = type switch { 5126 => BitConverter.ToSingle(d, p), 5125 => BitConverter.ToUInt32(d, p), 5123 => BitConverter.ToUInt16(d, p), 5122 => BitConverter.ToInt16(d, p), 5121 => d[p], _ => (sbyte)d[p] };
                    if (norm) x = type switch { 5123 => x / 65535, 5122 => Mathf.Max(x / 32767, -1), 5121 => x / 255, 5120 => Mathf.Max(x / 127, -1), _ => x };
                    r[i * n + c] = x;
                }
            return r;
        }

        byte[] ImageOf(object info)
        {
            int t = Int(info, "index");
            if (t < 0) return null;
            int s = Int(Arr(json, "textures")[t], "source");
            if (s < 0) return null;
            var im = Arr(json, "images")[s];
            if (At(im, "uri") is string u) return Uri(u);
            var v = Arr(json, "bufferViews")[Int(im, "bufferView")];
            return Buffer(Int(v, "buffer")).Skip(Int(v, "byteOffset", 0)).Take(Int(v, "byteLength")).ToArray();
        }

        void Gltf(byte[] d, string dir)
        {
            folder = dir;
            if (d.Length > 20 && BitConverter.ToUInt32(d, 0) == 0x46546C67)
            {
                int p = 12;
                while (p + 8 <= d.Length)
                {
                    int len = BitConverter.ToInt32(d, p); uint kind = BitConverter.ToUInt32(d, p + 4);
                    if (len < 0 || p + 8 + len > d.Length) throw new Exception("the file is cut off, download it again");
                    if (kind == 0x4E4F534A) json = new Json(Encoding.UTF8.GetString(d, p + 8, len)).Value();
                    else if (kind == 0x004E4942) { bin = new byte[len]; System.Buffer.BlockCopy(d, p + 8, bin, 0, len); }
                    p += 8 + len;
                }
            }
            else json = new Json(Encoding.UTF8.GetString(d).TrimStart('\uFEFF')).Value();

            foreach (var e in Arr(json, "extensionsRequired"))
                if (e is string x && (x.Contains("draco") || x.Contains("meshopt"))) throw new Exception("it is compressed, export it again without compression");

            foreach (var o in Arr(json, "materials"))
            {
                var pbr = At(o, "pbrMetallicRoughness"); var c = Fs(At(pbr, "baseColorFactor")) ?? new[] { 1f, 1, 1, 1 }; var g = Fs(At(o, "emissiveFactor")) ?? new float[3];
                string mode = At(o, "alphaMode") as string;
                bool mtoon = At(o, "extensions", "VRMC_materials_mtoon") != null;
                Mats.Add(new ModelMat
                {
                    Name = At(o, "name") as string ?? "", C = new Color(Gam(c[0]), Gam(c[1]), Gam(c[2]), c[3]), Glow = new Color(Gam(g[0]), Gam(g[1]), Gam(g[2])),
                    Png = ImageOf(At(pbr, "baseColorTexture")), GlowPng = ImageOf(At(o, "emissiveTexture")), Cut = mode == "MASK", Blend = mode == "BLEND",
                    Two = At(o, "doubleSided") is bool two && two, Smooth = mtoon ? 0 : (1 - F(At(pbr, "roughnessFactor"), 1)) * 0.8f, Metal = mtoon ? 0 : F(At(pbr, "metallicFactor"), 1) * 0.5f
                });
                if (At(pbr, "metallicRoughnessTexture") != null) Mats[Mats.Count - 1].Metal = 0;
            }

            var nodes = Arr(json, "nodes");
            for (int i = 0; i < nodes.Count; i++)
            {
                var o = nodes[i]; var n = new ModelNode { Name = At(o, "name") as string ?? "node" + i };
                var t = Fs(At(o, "translation")); var r = Fs(At(o, "rotation")); var s = Fs(At(o, "scale")); var mx = Fs(At(o, "matrix"));
                if (mx != null)
                {
                    Vector3 x = new Vector3(mx[0], mx[1], mx[2]), y = new Vector3(mx[4], mx[5], mx[6]), z = new Vector3(mx[8], mx[9], mx[10]);
                    n.S = new Vector3(x.magnitude * (Vector3.Dot(Vector3.Cross(x, y), z) < 0 ? -1 : 1), y.magnitude, z.magnitude);
                    r = Q(Basis(x / n.S.x, y / n.S.y, z / n.S.z)); t = new[] { mx[12], mx[13], mx[14] };
                }
                else if (s != null) n.S = new Vector3(s[0], s[1], s[2]);
                if (t != null) n.P = new Vector3(-t[0], t[1], t[2]);
                if (r != null) n.R = Norm(new Quaternion(r[0], -r[1], -r[2], r[3]));
                Nodes.Add(n);
            }
            for (int i = 0; i < nodes.Count; i++) foreach (var c in Arr(nodes[i], "children")) Nodes[(int)(double)c].Parent = i;

            var used = new HashSet<int>();
            void Use(int i) { if (!used.Add(i)) return; foreach (var c in Arr(nodes[i], "children")) Use((int)(double)c); }
            var scenes = Arr(json, "scenes");
            if (scenes.Count > 0) foreach (var r in Arr(scenes[Int(json, "scene", 0)], "nodes")) Use((int)(double)r);
            else for (int i = 0; i < nodes.Count; i++) used.Add(i);

            var skins = new Dictionary<int, int>();
            foreach (int i in used.OrderBy(x => x))
            {
                int mesh = Int(nodes[i], "mesh"), skin = Int(nodes[i], "skin");
                if (mesh < 0) continue;
                int first;
                if (skin >= 0)
                {
                    if (!skins.TryGetValue(skin, out first))
                    {
                        skins[skin] = first = Bones.Count;
                        var sk = Arr(json, "skins")[skin]; var joints = Arr(sk, "joints");
                        int ibm = Int(sk, "inverseBindMatrices"); var b = ibm >= 0 ? Read(ibm, out _) : null;
                        for (int j = 0; j < joints.Count; j++)
                        {
                            Bones.Add((int)(double)joints[j]);
                            var mt = Matrix4x4.identity;
                            if (b != null) for (int c = 0; c < 4; c++) for (int r = 0; r < 4; r++) mt[r, c] = b[j * 16 + c * 4 + r] * ((r == 0) != (c == 0) ? -1 : 1);
                            Binds.Add(mt);
                        }
                    }
                }
                else { first = Bones.Count; Bones.Add(i); Binds.Add(Matrix4x4.identity); }
                foreach (var pr in Arr(Arr(json, "meshes")[mesh], "primitives")) Prim(pr, first, skin >= 0);
            }
        }

        static float Gam(float x) => Mathf.Pow(Mathf.Max(x, 0), 1 / 2.2f);
        static float[] Q(Quaternion q) => new[] { q.x, q.y, q.z, q.w };

        void Prim(object pr, int first, bool skinned)
        {
            if (Int(pr, "mode", 4) != 4) return;
            var at = At(pr, "attributes"); int b = V.Count;
            var p = Read(Int(at, "POSITION"), out _); int n = p.Length / 3;
            var no = Int(at, "NORMAL") >= 0 ? Read(Int(at, "NORMAL"), out _) : null;
            var uv = Int(at, "TEXCOORD_0") >= 0 ? Read(Int(at, "TEXCOORD_0"), out _) : null;
            var jo = skinned && Int(at, "JOINTS_0") >= 0 ? Read(Int(at, "JOINTS_0"), out _) : null;
            var we = skinned && Int(at, "WEIGHTS_0") >= 0 ? Read(Int(at, "WEIGHTS_0"), out _) : null;
            if (no == null) HasNormals = false;
            for (int i = 0; i < n; i++)
            {
                V.Add(new Vector3(-p[i * 3], p[i * 3 + 1], p[i * 3 + 2]));
                N.Add(no == null ? Vector3.up : new Vector3(-no[i * 3], no[i * 3 + 1], no[i * 3 + 2]));
                UV.Add(uv == null ? Vector2.zero : new Vector2(uv[i * 2], 1 - uv[i * 2 + 1]));
                if (jo == null || we == null) { W.Add(new BoneWeight { boneIndex0 = first, weight0 = 1 }); continue; }
                float s = we[i * 4] + we[i * 4 + 1] + we[i * 4 + 2] + we[i * 4 + 3];
                if (s < 1e-5f) { W.Add(new BoneWeight { boneIndex0 = first, weight0 = 1 }); continue; }
                W.Add(new BoneWeight
                {
                    boneIndex0 = first + (int)jo[i * 4], boneIndex1 = first + (int)jo[i * 4 + 1], boneIndex2 = first + (int)jo[i * 4 + 2], boneIndex3 = first + (int)jo[i * 4 + 3],
                    weight0 = we[i * 4] / s, weight1 = we[i * 4 + 1] / s, weight2 = we[i * 4 + 2] / s, weight3 = we[i * 4 + 3] / s
                });
            }
            int ia = Int(pr, "indices"); var ix = ia >= 0 ? Read(ia, out _).Select(x => (int)x).ToArray() : Enumerable.Range(0, n).ToArray();
            var part = PartOf(Int(pr, "material"));
            for (int i = 0; i + 2 < ix.Length; i += 3) { part.Tris.Add(b + ix[i]); part.Tris.Add(b + ix[i + 2]); part.Tris.Add(b + ix[i + 1]); }
        }

        ModelPart PartOf(int mat)
        {
            if (mat < 0) { mat = Mats.FindIndex(x => x.Name == "(none)"); if (mat < 0) { mat = Mats.Count; Mats.Add(new ModelMat { Name = "(none)" }); } }
            var p = Parts.Find(x => x.Mat == mat);
            if (p == null) Parts.Add(p = new ModelPart { Mat = mat });
            return p;
        }

        void Obj(string file, string dir)
        {
            folder = dir;
            var v = new List<Vector3>(); var t = new List<Vector2>(); var n = new List<Vector3>();
            var seen = new Dictionary<string, int>(); int mat = -1;
            Nodes.Add(new ModelNode { Name = "obj" }); Bones.Add(0); Binds.Add(Matrix4x4.identity);
            float P(string s) => float.Parse(s, CultureInfo.InvariantCulture);
            char[] ws = { ' ', '\t' };
            foreach (var raw in File.ReadLines(file))
            {
                var a = raw.Split(ws, StringSplitOptions.RemoveEmptyEntries);
                if (a.Length < 2) continue;
                if (a[0] == "v") v.Add(new Vector3(-P(a[1]), P(a[2]), P(a[3])));
                else if (a[0] == "vt") t.Add(new Vector2(P(a[1]), a.Length > 2 ? P(a[2]) : 0));
                else if (a[0] == "vn") n.Add(new Vector3(-P(a[1]), P(a[2]), P(a[3])));
                else if (a[0] == "mtllib") Mtl(raw.Trim().Substring(6).Trim());
                else if (a[0] == "usemtl") mat = Mats.FindIndex(x => x.Name == raw.Trim().Substring(6).Trim());
                else if (a[0] == "f")
                {
                    var q = new int[a.Length - 1];
                    for (int i = 1; i < a.Length; i++)
                    {
                        if (!seen.TryGetValue(a[i], out q[i - 1]))
                        {
                            var k = a[i].Split('/');
                            int Ix(int w, int count) { if (k.Length <= w || k[w] == "") return -1; int z = int.Parse(k[w]); return z < 0 ? count + z : z - 1; }
                            int iv = Ix(0, v.Count), it = Ix(1, t.Count), im = Ix(2, n.Count);
                            seen[a[i]] = q[i - 1] = V.Count;
                            V.Add(v[iv]); UV.Add(it >= 0 ? t[it] : Vector2.zero); N.Add(im >= 0 ? n[im] : Vector3.up); W.Add(new BoneWeight { weight0 = 1 });
                            if (im < 0) HasNormals = false;
                        }
                    }
                    var part = PartOf(mat);
                    for (int i = 2; i < q.Length; i++) { part.Tris.Add(q[0]); part.Tris.Add(q[i]); part.Tris.Add(q[i - 1]); }
                }
            }
        }

        void Mtl(string name)
        {
            string p = Path.Combine(folder, Path.GetFileName(name));
            if (!File.Exists(p)) return;
            ModelMat m = null;
            foreach (var raw in File.ReadLines(p))
            {
                var a = raw.Trim().Split(new[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
                if (a.Length < 2) continue;
                if (a[0] == "newmtl") Mats.Add(m = new ModelMat { Name = raw.Trim().Substring(6).Trim() });
                else if (m == null) continue;
                else if (a[0] == "Kd") m.C = new Color(float.Parse(a[1], CultureInfo.InvariantCulture), float.Parse(a[2], CultureInfo.InvariantCulture), float.Parse(a[3], CultureInfo.InvariantCulture), m.C.a);
                else if (a[0] == "map_Kd")
                {
                    string f = Path.Combine(folder, Path.GetFileName(raw.Trim().Substring(6).Trim().Replace('\\', '/')));
                    if (File.Exists(f)) { m.Png = File.ReadAllBytes(f); m.C = Color.white; }
                }
            }
        }


        static readonly Dictionary<string, string> names = new Dictionary<string, string>
        {
            { "upperarm", "arm" }, { "uparm", "arm" }, { "arm", "arm" }, { "bicep", "arm" }, { "forearm", "fore" }, { "lowerarm", "fore" }, { "lowarm", "fore" }, { "elbow", "fore" },
            { "hand", "hand" }, { "wrist", "hand" }, { "thigh", "thigh" }, { "upleg", "thigh" }, { "upperleg", "thigh" }, { "upperthigh", "thigh" }, { "shin", "shin" }, { "calf", "shin" }, { "lowerleg", "shin" },
            { "lowleg", "shin" }, { "knee", "shin" }, { "leg", "shin" }, { "foot", "foot" }, { "ankle", "foot" }, { "shoulder", "shoulder" }, { "clavicle", "shoulder" }, { "collar", "shoulder" }, { "collarbone", "shoulder" },
            { "head", "head" }, { "neck", "neck" }, { "spine", "spine" }, { "chest", "spine" }, { "upperchest", "spine" }, { "torso", "spine" }
        };
        static readonly string[] prefixes = { "valvebipedbip", "mixamorig", "jbipc", "jbip", "bip", "def", "org", "rig", "armature", "character", "biped", "b", "cc_base_", "ccbase" };

        static string Part(string name, out char side)
        {
            side = ' ';
            int c = name.LastIndexOfAny(new[] { ':', '|' });
            if (c >= 0) name = name.Substring(c + 1);
            string l = name.ToLowerInvariant();
            if (l.Contains("left")) { side = 'L'; l = l.Replace("left", ""); }
            else if (l.Contains("right")) { side = 'R'; l = l.Replace("right", ""); }
            else
            {
                bool Edge(int i) => i < 0 || i >= l.Length || !char.IsLetter(l[i]);
                for (int i = 0; i < name.Length && side == ' '; i++)
                {
                    if (l[i] != 'l' && l[i] != 'r') continue;
                    bool camelStart = char.IsUpper(name[i]) && Edge(i - 1) && i + 1 < name.Length && char.IsUpper(name[i + 1]);
                    bool camelEnd = char.IsUpper(name[i]) && Edge(i + 1) && i > 0 && char.IsLower(name[i - 1]);
                    if (!(Edge(i - 1) && Edge(i + 1)) && !camelStart && !camelEnd) continue;
                    side = l[i] == 'l' ? 'L' : 'R';
                    l = l.Substring(0, i) + " " + l.Substring(i + 1);
                }
            }
            string s = new string(l.Where(char.IsLetter).ToArray());
            if (names.TryGetValue(s, out var r)) return r;
            foreach (var p in prefixes) if (s.StartsWith(p) && names.TryGetValue(s.Substring(p.Length), out r)) return r;
            return null;
        }

        void Find()
        {
            foreach (var h in Arr(At(json, "extensions", "VRM", "humanoid"), "humanBones"))
                if (At(h, "bone") is string b) Vrm(b, Int(h, "node"));
            if (At(json, "extensions", "VRMC_vrm", "humanoid", "humanBones") is Dictionary<string, object> d)
                foreach (var kv in d) Vrm(kv.Key, Int(kv.Value, "node"));
            if (Map.Count == 0)
            {
                var spine = new List<int>();
                foreach (int i in Enumerable.Range(0, Nodes.Count).OrderBy(Depth))
                {
                    string p = Part(Nodes[i].Name, out char side);
                    if (p == null) continue;
                    if (p == "spine") { spine.Add(i); continue; }
                    bool mid = p == "head" || p == "neck";
                    if (mid != (side == ' ')) continue;
                    string key = mid ? p : p + side;
                    if (!Map.ContainsKey(key)) Map[key] = i;
                }
                // Some rigs name shoulder, arm and elbow "arm", "arm" and "forearm"; the limb order below the hand is what counts.
                foreach (char s in "LR")
                    if (!Map.ContainsKey("arm" + s) && Map.ContainsKey("shoulder" + s) && Map.TryGetValue("fore" + s, out int f) && Nodes[f].Parent == Map["shoulder" + s]) { Map["arm" + s] = Map["shoulder" + s]; Map.Remove("shoulder" + s); }
                if (Map.TryGetValue("thighL", out int a) && Map.TryGetValue("thighR", out int c))
                {
                    var up = new HashSet<int>();
                    for (int n = Nodes[a].Parent; n >= 0; n = Nodes[n].Parent) up.Add(n);
                    int hips = Nodes[c].Parent;
                    while (hips >= 0 && !up.Contains(hips)) hips = Nodes[hips].Parent;
                    if (hips >= 0) Map["hips"] = hips;
                }
                if (Map.TryGetValue("hips", out int hp))
                {
                    spine = spine.Where(i => i != hp && Under(i, hp)).ToList();
                    if (spine.Count > 0) Map["spine"] = spine[0];
                    if (spine.Count > 1) Map["chest"] = spine[spine.Count - 1];
                }
            }
            Rigged = new[] { "hips", "thighL", "thighR", "shinL", "shinR", "footL", "footR", "armL", "armR", "foreL", "foreR", "handL", "handR" }.All(Map.ContainsKey);
        }

        void Vrm(string b, int node)
        {
            if (node < 0) return;
            b = b.ToLowerInvariant();
            string s = b.StartsWith("left") ? "L" : b.StartsWith("right") ? "R" : "", c = s == "L" ? b.Substring(4) : s == "R" ? b.Substring(5) : b;
            string k = c switch { "upperarm" => "arm", "lowerarm" => "fore", "hand" => "hand", "upperleg" => "thigh", "lowerleg" => "shin", "foot" => "foot", "shoulder" => "shoulder", "hips" => "hips", "spine" => "spine", "chest" => "chest", "neck" => "neck", "head" => "head", _ => null };
            if (k != null) Map[k + s] = node;
        }

        int Depth(int i) { int d = 0; for (; Nodes[i].Parent >= 0; i = Nodes[i].Parent) d++; return d; }
        bool Under(int i, int top) { for (; i >= 0; i = Nodes[i].Parent) if (i == top) return true; return false; }

        void Rest()
        {
            foreach (int i in Enumerable.Range(0, Nodes.Count).OrderBy(Depth))
            {
                var n = Nodes[i];
                if (n.Parent < 0) { n.WP = n.P; n.WR = n.R; n.WS = Mathf.Abs(n.S.x); continue; }
                var p = Nodes[n.Parent];
                n.WP = p.WP + p.WR * (n.P * p.WS); n.WR = Norm(p.WR * n.R); n.WS = p.WS * Mathf.Abs(n.S.x);
            }
            Find();
            if (Rigged)
            {
                Vector3 At2(string k) => Nodes[Map[k]].WP;
                Vector3 legs = (At2("thighL") + At2("thighR")) / 2, arms = (At2("armL") + At2("armR")) / 2;
                Vector3 y = (arms - legs).normalized, x = At2("thighR") - At2("thighL");
                x = (x - y * Vector3.Dot(x, y)).normalized;
                // Lean of the resting spine is part of the pose, so an almost upright model keeps world up.
                if (y.y > 0.9f) { y = Vector3.up; x.y = 0; x = x.normalized; }
                Align = Inv(Basis(x, y, Vector3.Cross(x, y)));
            }
            Min = Vector3.one * 1e9f; Max = -Min;
            for (int i = 0; i < V.Count; i++) { Vector3 q = Align * Skin(i, null, null); Min = Vector3.Min(Min, q); Max = Vector3.Max(Max, q); }
        }

        public Vector3 Skin(int v, Vector3[] pos, Quaternion[] rot)
        {
            var w = W[v]; Vector3 r = Vector3.zero;
            void A(int b, float k)
            {
                if (k <= 0) return;
                var n = Nodes[Bones[b]];
                r += k * ((pos == null ? n.WP : pos[Bones[b]]) + (rot == null ? n.WR : rot[Bones[b]]) * (Binds[b].MultiplyPoint3x4(V[v]) * n.WS));
            }
            A(w.boneIndex0, w.weight0); A(w.boneIndex1, w.weight1); A(w.boneIndex2, w.weight2); A(w.boneIndex3, w.weight3);
            return r;
        }


        public static readonly string[] Keys = { "hips", "spine", "chest", "neck", "head", "shoulderL", "armL", "foreL", "handL", "shoulderR", "armR", "foreR", "handR", "thighL", "shinL", "footL", "thighR", "shinR", "footR" };
        public static readonly string[] SoldierBones = { "Bone", "Bone.001", "Bone.002", "Bone.003", "Bone.004", "Shoulder.L", "Arm.L.001", "Arm.L.002", "Arm.L.003", "Shoulder.R", "Arm.R.001", "Arm.R.002", "Arm.R.003", "Leg.L", "Leg.L.001", "Leg.L.002", "Leg.R", "Leg.R.001", "Leg.R.002" };
        static readonly float[] soldier =
        {
            0, -.012f, .6882f, 0, 0, -1, 1, 0, 0,  0, -.012f, .8883f, 0, .0332f, -.9994f, 1, 0, 0,  0, -.0202f, 1.1361f, 0, -.0108f, -.9999f, 1, 0, 0,  0, -.0087f, 1.4313f, 0, .2789f, -.9603f, 1, 0, 0,  0, -.0286f, 1.4996f, 0, 0, -1, 1, 0, 0,
            -.0762f, -.0041f, 1.3992f, .998f, 0, .0627f, 0, 1, 0,  -.1624f, -.0041f, 1.3938f, .711f, .1012f, .6959f, -.0685f, .9949f, -.0747f,  -.3742f, -.0342f, 1.1865f, .481f, .7109f, .5131f, -.8137f, .5799f, -.0406f,  -.4806f, -.1915f, 1.0729f, .381f, .7076f, .595f, -.7821f, -.0966f, .6157f,
            .0762f, -.0041f, 1.3992f, -.998f, 0, .0627f, 0, -1, 0,  .1624f, -.0041f, 1.3938f, -.711f, .1012f, .6959f, -.0685f, -.9949f, .0747f,  .3742f, -.0342f, 1.1865f, -.481f, .7109f, .5131f, -.8137f, -.5799f, .0406f,  .4806f, -.1915f, 1.0729f, -.381f, .7076f, .595f, -.7821f, .0966f, -.6157f,
            -.1096f, -.0189f, .868f, .0011f, .0488f, .9988f, .9925f, -.1221f, .0049f,  -.11f, -.038f, .476f, 0, -.057f, .9984f, .995f, -.1001f, -.0057f,  -.11f, -.0132f, .041f, 0, .9971f, .0765f, -1, 0, 0,
            .1096f, -.0189f, .868f, -.0011f, .0488f, .9988f, .9925f, .1221f, -.0049f,  .11f, -.038f, .476f, 0, -.057f, .9984f, .995f, .1001f, .0057f,  .11f, -.0132f, .041f, 0, .9971f, .0765f, -1, 0, 0
        };
        // Blender's Z-up turned to Y-up.
        static Vector3 Up(float x, float y, float z) => new Vector3(x, z, -y);
        public static Vector3 SrcPos(int k) => Up(soldier[k * 9], soldier[k * 9 + 1], soldier[k * 9 + 2]);
        public static Quaternion SrcRot(int k)
        {
            Vector3 x = Up(soldier[k * 9 + 3], soldier[k * 9 + 4], soldier[k * 9 + 5]).normalized, y = Up(soldier[k * 9 + 6], soldier[k * 9 + 7], soldier[k * 9 + 8]);
            y = (y - x * Vector3.Dot(x, y)).normalized;
            return Basis(x, y, Vector3.Cross(x, y));
        }

        public float Scale;
        public int[] Node;
        public Quaternion[] Fix;
        public Vector3 HipOffset;

        static readonly int[] aim = { -1, -1, -1, -1, -1, 6, 7, 8, -1, 10, 11, 12, -1, 14, 15, -1, 17, 18, -1 };
        static readonly int[] from = { -1, -1, -1, -1, -1, -1, 5, 6, 7, -1, 9, 10, 11, -1, 13, -1, -1, 16, -1 };

        // Node rotation = the soldier bone's rotation times Fix, whatever pose the model was saved in.
        public void Fit()
        {
            Node = Keys.Select(k => Map.TryGetValue(k, out int n) ? n : -1).ToArray();
            Fix = new Quaternion[Keys.Length];
            var turn = new Quaternion[Keys.Length];
            for (int k = 0; k < Keys.Length; k++)
            {
                turn[k] = from[k] >= 0 && Node[from[k]] >= 0 ? turn[from[k]] : Quaternion.identity;
                if (Node[k] < 0) continue;
                if (aim[k] >= 0 && Node[aim[k]] >= 0)
                {
                    Vector3 mine = turn[k] * (Align * (Nodes[Node[aim[k]]].WP - Nodes[Node[k]].WP));
                    turn[k] = Norm(Between(mine, SrcPos(aim[k]) - SrcPos(k)) * turn[k]);
                }
                Fix[k] = Norm(Inv(SrcRot(k)) * turn[k] * Align * Nodes[Node[k]].WR);
            }
            Vector3 mid = Align * ((Nodes[Map["thighL"]].WP + Nodes[Map["thighR"]].WP) / 2);
            Scale = ((SrcPos(13) + SrcPos(16)) / 2).y / Mathf.Max(mid.y - Min.y, 1e-4f);
            HipOffset = Inv(Nodes[Map["hips"]].WR) * (Nodes[Map["hips"]].WP - (Nodes[Map["thighL"]].WP + Nodes[Map["thighR"]].WP) / 2);
        }
    }

    public class Json
    {
        readonly string s; int i;
        public Json(string text) { s = text; }
        void Ws() { while (i < s.Length && s[i] <= ' ') i++; }

        public object Value()
        {
            Ws();
            char c = s[i];
            if (c == '{')
            {
                var d = new Dictionary<string, object>(); i++; Ws();
                if (s[i] == '}') { i++; return d; }
                while (true) { Ws(); string k = Str(); Ws(); i++; d[k] = Value(); Ws(); if (s[i++] == '}') return d; }
            }
            if (c == '[')
            {
                var l = new List<object>(); i++; Ws();
                if (s[i] == ']') { i++; return l; }
                while (true) { l.Add(Value()); Ws(); if (s[i++] == ']') return l; }
            }
            if (c == '"') return Str();
            if (c == 't') { i += 4; return true; }
            if (c == 'f') { i += 5; return false; }
            if (c == 'n') { i += 4; return null; }
            int b = i;
            while (i < s.Length && "+-0123456789.eE".IndexOf(s[i]) >= 0) i++;
            return double.Parse(s.Substring(b, i - b), CultureInfo.InvariantCulture);
        }

        string Str()
        {
            var b = new StringBuilder(); i++;
            while (s[i] != '"')
            {
                if (s[i] != '\\') { b.Append(s[i++]); continue; }
                char e = s[++i]; i++;
                if (e == 'u') { b.Append((char)int.Parse(s.Substring(i, 4), NumberStyles.HexNumber)); i += 4; }
                else b.Append(e == 'n' ? '\n' : e == 't' ? '\t' : e == 'r' ? '\r' : e == 'b' ? '\b' : e == 'f' ? '\f' : e);
            }
            i++;
            return b.ToString();
        }
    }
}
