using System.Collections.Generic;
using HarmonyLib;
using UnityEngine;
using UnityEngine.Rendering;

namespace RaftSense
{
    public static class Fx
    {
        struct Spark { public Vector3 P, V; public float T, Life, Size; public Color C; }
        class Ring3 { public Vector3 P; public float T, Life, R, W; public Color C; }
        class Bolt { public Vector3 P; public float T; }
        class Ghost { public Mesh M; public Matrix4x4 X; public float T, Life, Rise; public Color C; }
        class Number { public Vector3 P, V; public float T; public string S; public bool Crit; }
        class Pull { public Vector3 A; public float T; public Color C; public int Seed; }

        static readonly List<Spark> sparks = new List<Spark>();
        static readonly List<Ring3> rings = new List<Ring3>();
        static readonly List<Bolt> bolts = new List<Bolt>();
        static readonly List<Ghost> ghosts = new List<Ghost>();
        static readonly List<Number> numbers = new List<Number>();
        static readonly List<Pull> pulls = new List<Pull>();
        static readonly List<KeyValuePair<Vector3, float>> trail = new List<KeyValuePair<Vector3, float>>();
        static readonly Stack<Mesh> pool = new Stack<Mesh>();

        static readonly List<Vector3> vs = new List<Vector3>();
        static readonly List<Color> cs = new List<Color>();
        static readonly List<int> ix = new List<int>();
        static Mesh mesh;
        static CommandBuffer world;
        static Camera worldCam;
        static Material add, front, hidden;
        static Vector3 eye, last;
        static float afterT;
        static bool grounded = true;
        static int seed;
        static AudioSource audio;
        static AudioClip[] clips;
        static readonly Vector3[] edge = new Vector3[4];

        static float G => S.Glow.V / 100;
        static Color Boost(Color c, float m) => new Color(c.r * m * c.a, c.g * m * c.a, c.b * m * c.a, 1);
        public static Color Rainbow(float x) => Color.HSVToRGB(Mathf.Repeat(x, 1), 0.75f, 1);
        static float Rnd(int s) { float v = Mathf.Sin(s * 12.9898f) * 43758.547f; return v - Mathf.Floor(v); }

        public static Material Mat(int src, int dst, int ztest, int cull)
        {
            var m = new Material(Shader.Find("Hidden/Internal-Colored")) { hideFlags = HideFlags.HideAndDontSave };
            m.SetInt("_SrcBlend", src); m.SetInt("_DstBlend", dst); m.SetInt("_ZWrite", 0); m.SetInt("_ZTest", ztest); m.SetInt("_Cull", cull);
            return m;
        }

        public static void Init(GameObject host)
        {
            add = Mat(1, 1, 4, 0);
            front = Mat(5, 10, 4, 2);
            hidden = Mat(5, 10, 5, 2);
            front.SetFloat("_ZBias", -1);
            mesh = new Mesh { indexFormat = IndexFormat.UInt32, hideFlags = HideFlags.HideAndDontSave };
            mesh.MarkDynamic();
            world = new CommandBuffer { name = "RaftSense world" };
            audio = host.AddComponent<AudioSource>();
            audio.spatialBlend = 0;
            audio.bypassEffects = audio.bypassListenerEffects = true;
            clips = new[] { Clip(0.03f, 2600, 160, 0.4f), Clip(0.45f, 1950, 9, 0.35f), Clip(0.09f, 620, 45, 0.6f) };
            WorldShiftManager.OnWorldShift += Shift;
        }

        // The game slides the whole world back to the origin now and then, and cached positions have to follow.
        static void Shift(Vector3 d)
        {
            for (int i = 0; i < sparks.Count; i++) { var s = sparks[i]; s.P -= d; sparks[i] = s; }
            foreach (var r in rings) r.P -= d;
            foreach (var b in bolts) b.P -= d;
            foreach (var n in numbers) n.P -= d;
            foreach (var p in pulls) p.A -= d;
            foreach (var g in ghosts) g.X = Matrix4x4.Translate(-d) * g.X;
            trail.Clear();
        }

        static AudioClip Clip(float len, float hz, float decay, float vol)
        {
            const int rate = 44100;
            var d = new float[(int)(len * rate)];
            for (int i = 0; i < d.Length; i++)
            {
                float t = i / (float)rate, w = 2 * Mathf.PI * hz * t;
                d[i] = (Mathf.Sin(w) + 0.4f * Mathf.Sin(w * 2.76f) + 0.2f * Mathf.Sin(w * 5.4f)) / 1.6f * Mathf.Exp(-t * decay) * vol * Mathf.Clamp01((d.Length - i) / 200f);
            }
            var c = AudioClip.Create("rs", d.Length, 1, rate, false);
            c.SetData(d, 0);
            return c;
        }


        // Additive shapes: bright in the middle and black at the edge, so they glow without a texture.
        static int V(Vector3 p, Color c) { vs.Add(p); cs.Add(c); return vs.Count - 1; }
        static void T3(int a, int b, int c) { ix.Add(a); ix.Add(b); ix.Add(c); }

        public static void Beam(Vector3 a, Vector3 b, float wa, float wb, Color ca, Color cb)
        {
            Vector3 side = Vector3.Cross(b - a, eye - (a + b) * 0.5f).normalized;
            int i = V(a - side * wa, Color.black); V(a, ca); V(a + side * wa, Color.black);
            V(b - side * wb, Color.black); V(b, cb); V(b + side * wb, Color.black);
            T3(i, i + 1, i + 3); T3(i + 1, i + 4, i + 3); T3(i + 1, i + 2, i + 4); T3(i + 2, i + 5, i + 4);
        }

        static void Core(Vector3 a, Vector3 b, float w, Color ca, Color cb)
        {
            Beam(a, b, w, w, ca * 1.3f, cb * 1.3f);
            Beam(a, b, w * 4, w * 4, ca * 0.25f, cb * 0.25f);
        }

        static void Glow(Vector3 p, float r, Color c, int seg = 8)
        {
            Vector3 f = (eye - p).normalized, x = Vector3.Cross(Vector3.up, f).normalized, y = Vector3.Cross(f, x);
            int m = V(p, c);
            for (int i = 0; i < seg; i++) { float a = i * Mathf.PI * 2 / seg; V(p + (x * Mathf.Cos(a) + y * Mathf.Sin(a)) * r, Color.black); }
            for (int i = 0; i < seg; i++) T3(m, m + 1 + i, m + 1 + (i + 1) % seg);
        }

        static void Circle(Vector3 p, Vector3 x, Vector3 y, float r, float w, Color c, int seg = 40, float from = 0, float to = 1)
        {
            Vector3 P(int i) { float a = Mathf.Lerp(from, to, i / (float)seg) * Mathf.PI * 2; return p + (x * Mathf.Cos(a) + y * Mathf.Sin(a)) * r; }
            Vector3 q = P(0);
            for (int i = 1; i <= seg; i++) { Vector3 n = P(i); Core(q, n, w, c, c); q = n; }
        }

        static void Flat(Vector3 p, float r0, float r1, Color c, int seg = 48)
        {
            int m = vs.Count;
            for (int i = 0; i <= seg; i++)
            {
                float a = i * Mathf.PI * 2 / seg; var d = new Vector3(Mathf.Cos(a), 0, Mathf.Sin(a));
                V(p + d * r0, Color.black); V(p + d * r1, c);
            }
            for (int i = 0; i < seg; i++) { int k = m + i * 2; T3(k, k + 1, k + 2); T3(k + 1, k + 3, k + 2); }
        }

        static void Zap(Vector3 a, Vector3 b, float amp, float w, Color ca, Color cb, int s, int n)
        {
            Vector3 d = (b - a).normalized, x = Vector3.Cross(d, Mathf.Abs(d.y) > 0.9f ? Vector3.right : Vector3.up).normalized, y = Vector3.Cross(d, x), q = a;
            for (int i = 1; i <= n; i++)
            {
                float t = i / (float)n, k = i == n ? 0 : amp;
                Vector3 p = Vector3.Lerp(a, b, t) + x * ((Rnd(s + i * 7) - 0.5f) * k) + y * ((Rnd(s + i * 13 + 5) - 0.5f) * k);
                Core(q, p, w, Color.Lerp(ca, cb, t - 1f / n), Color.Lerp(ca, cb, t));
                q = p;
            }
        }


        static void Burst(Vector3 p, Color c, int n, float speed, float life, float size)
        {
            for (int i = 0; i < n && sparks.Count < 500; i++)
                sparks.Add(new Spark { P = p, V = Random.insideUnitSphere * speed + Vector3.up * speed * 0.4f, T = Time.time, Life = life * Random.Range(0.6f, 1.3f), Size = size, C = c });
        }


        public static void Picked(Vector3 at, Color c)
        {
            if (!S.PickFx.V || pulls.Count > 40) return;
            pulls.Add(new Pull { A = at, T = Time.time, C = c, Seed = seed += 31 });
            rings.Add(new Ring3 { P = at, T = Time.time, Life = 0.5f, R = 0.7f, W = 0.014f, C = c });
            Burst(at, c, 6, 2.4f, 0.6f, 0.035f);
        }

        public static void Damaged(Network_Entity e, float damage, Vector3 p, bool dead)
        {
            Hud.HitT = Time.unscaledTime; Hud.HitHead = dead;
            if (S.HitSnd.V > 0) audio.PlayOneShot(clips[S.HitSnd.V - 1], 0.8f);
            if (p == Vector3.zero) p = e.transform.position + Vector3.up * 0.5f;
            if (S.DmgNum.V && damage > 0.4f)
                numbers.Add(new Number { P = p, V = new Vector3(Random.Range(-0.6f, 0.6f), 1.6f, Random.Range(-0.6f, 0.6f)), T = Time.time, S = Mathf.RoundToInt(damage).ToString(), Crit = dead });
            if (S.HitFx.V) { Burst(p, S.HitFxC.C, 16, 4, 0.8f, 0.045f); rings.Add(new Ring3 { P = p, T = Time.time, Life = 0.4f, R = 0.6f, W = 0.015f, C = S.HitFxC.C }); }
            Animal a = Game.Animals.Find(x => x.E == e);
            string name = a != null ? a.Name : "Animal";
            if (S.Logs.V) Hud.Log(dead ? "Killed " + name : $"Hit {name} for {Mathf.RoundToInt(damage)} ({Mathf.CeilToInt(Mathf.Max(0, e.stat_health.Value))} left)");
            if (!dead) return;
            float now = Time.unscaledTime;
            Hud.Streak = now - Hud.KillT < 6 ? Hud.Streak + 1 : 1;
            Hud.KillT = now;
            Hud.BannerText = name.ToUpperInvariant() + " DOWN" + (Hud.Streak > 1 ? "  x" + Hud.Streak : "");
            Vector3 o = e.transform.position;
            bool all = S.KillFx.V == 4;
            if (all || S.KillFx.V == 1) { bolts.Add(new Bolt { P = o, T = Time.time }); Burst(o + Vector3.up, S.HitFxC.C, 30, 6, 1.2f, 0.06f); }
            if ((all || S.KillFx.V == 2) && a != null) Copy(a.Main as SkinnedMeshRenderer, S.HitFxC.C, 2.6f, 1.5f);
            if (all || S.KillFx.V == 3)
                for (int i = 0; i < 3; i++) rings.Add(new Ring3 { P = o + Vector3.up * (0.1f + i * 0.5f), T = Time.time + i * 0.09f, Life = 0.9f, R = 6 - i, W = 0, C = S.HitFxC.C });
        }

        static void Copy(SkinnedMeshRenderer r, Color c, float life, float rise)
        {
            if (r == null || r.sharedMesh == null) return;
            if (ghosts.Count > 24) Drop(0);
            var g = new Ghost { T = Time.time, Life = life, Rise = rise, C = c };
            g.M = pool.Count > 0 ? pool.Pop() : new Mesh { hideFlags = HideFlags.HideAndDontSave };
            r.BakeMesh(g.M);
            g.X = Matrix4x4.TRS(r.transform.position, r.transform.rotation, Vector3.one);
            ghosts.Add(g);
        }

        static void Drop(int i) { pool.Push(ghosts[i].M); ghosts.RemoveAt(i); }

        public static void Tick()
        {
            float t = Time.time, dt = Time.deltaTime;
            rings.RemoveAll(x => t - x.T > x.Life);
            bolts.RemoveAll(x => t - x.T > 0.7f);
            numbers.RemoveAll(x => t - x.T > 1.2f);
            pulls.RemoveAll(x => t - x.T > 0.35f);
            for (int i = ghosts.Count - 1; i >= 0; i--) if (t - ghosts[i].T > ghosts[i].Life) Drop(i);
            for (int i = sparks.Count - 1; i >= 0; i--)
            {
                var s = sparks[i];
                if (t - s.T > s.Life) { sparks[i] = sparks[sparks.Count - 1]; sparks.RemoveAt(sparks.Count - 1); continue; }
                s.V.y -= 7 * dt; s.P += s.V * dt;
                sparks[i] = s;
            }
            foreach (var n in numbers) { n.P += n.V * dt; n.V.y -= 2.2f * dt; }

            trail.RemoveAll(x => t - x.Value > 1.4f);
            if (!Game.Alive) { trail.Clear(); return; }
            Vector3 at = Game.Feet + Vector3.up * 0.1f;
            var pc = Game.Me.PersonController;
            bool now = pc.controller.isGrounded;
            if (grounded && !now && pc.externalVelocity.y > 2 && S.JumpC.V) rings.Add(new Ring3 { P = at, T = t, Life = 1.1f, R = 1.5f, W = 0, C = S.JumpCol.C });
            grounded = now;
            if (S.Trail.V && (trail.Count == 0 || (trail[trail.Count - 1].Key - at).sqrMagnitude > 0.02f))
            {
                if (trail.Count > 0 && (trail[trail.Count - 1].Key - at).sqrMagnitude > 100) trail.Clear();
                trail.Add(new KeyValuePair<Vector3, float>(at, t));
            }
            if (S.After.V && Game.Third && t - afterT > 0.13f && (at - last).sqrMagnitude > 0.1f)
            {
                afterT = t; last = at;
                Copy(Game.Me.currentModel.fullBodyMesh, S.AfterC.C, 0.55f, 0);
            }
        }

        public static void Build(Camera cam)
        {
            eye = cam.transform.position;
            float t = Time.time;
            vs.Clear(); cs.Clear(); ix.Clear();
            nf = nh = 0;
            world.Clear();

            foreach (var r in rings)
            {
                if (t < r.T) continue;
                float k = (t - r.T) / r.Life, e = 1 - (1 - k) * (1 - k) * (1 - k);
                Color c = Boost(r.C, (1 - k) * G);
                if (r.W > 0) Circle(r.P, cam.transform.right, cam.transform.up, r.R * e, r.W, c, 24);
                else { Flat(r.P, r.R * e * 0.55f, r.R * e, c * 0.45f); Circle(r.P, Vector3.right, Vector3.forward, r.R * e, 0.02f, c); }
            }
            foreach (var s in sparks)
            {
                Color c = Boost(s.C, (1 - (t - s.T) / s.Life) * G * 1.4f);
                Beam(s.P, s.P - s.V * 0.03f, s.Size, 0.002f, c, c * 0.2f);
                Glow(s.P, s.Size * 2, c * 0.6f, 6);
            }
            foreach (var b in bolts)
            {
                float k = (t - b.T) / 0.7f;
                Color c = Boost(S.HitFxC.C, (1 - k) * G * 2) + Color.white * ((1 - k) * 0.4f);
                int s = (int)(t * 22) * 57;
                Zap(b.P + Vector3.up * 45, b.P, 2.4f, 0.09f, c, c, s, 22);
                Zap(b.P + Vector3.up * 30 + Vector3.right * 2, b.P, 3.5f, 0.03f, c * 0.6f, c * 0.6f, s + 333, 18);
                Glow(b.P + Vector3.up * 0.3f, 3 * (1 - k * 0.5f), c * 0.35f, 16);
            }
            Vector3 hand = Game.Third ? Game.Pos + Vector3.up * 0.3f : eye + cam.transform.forward * 0.6f - cam.transform.up * 0.35f + cam.transform.right * 0.25f;
            foreach (var p in pulls)
            {
                float k = (t - p.T) / 0.35f;
                Color c = Boost(p.C, (1 - k) * G);
                Zap(Vector3.Lerp(p.A, hand, k * 0.8f), hand, 0.25f, 0.012f, c, c * 0.4f, p.Seed + (int)(t * 25) * 7, 9);
            }
            foreach (var p in Auto.Pulling)
                if (S.PickFx.V && p.T != null) { Color c = Boost(S.PickFxC.C, G * 0.5f); Core(p.T.position + Vector3.up * 0.2f, hand, 0.008f, c, c * 0.25f); }
            for (int i = 1; i < trail.Count; i++)
            {
                float a = 1 - (t - trail[i - 1].Value) / 1.4f, b = 1 - (t - trail[i].Value) / 1.4f;
                Color c0 = Boost(S.TrailC.C, a * a * G * 0.8f), c1 = Boost(S.TrailC.C, b * b * G * 0.8f);
                Core(trail[i - 1].Key, trail[i].Key, 0.03f, c0, c1);
                Vector3 up = Vector3.up * 0.9f;
                int m = V(trail[i - 1].Key, c0 * 0.3f); V(trail[i - 1].Key + up, Color.black); V(trail[i].Key, c1 * 0.3f); V(trail[i].Key + up, Color.black);
                T3(m, m + 1, m + 2); T3(m + 1, m + 3, m + 2);
            }
            if (Game.Alive && Game.Third) Self(t);
            if (S.Neon.V) NeonRaft(t);
            if (S.Beams.V) LootBeams(t);
            Weather(cam, t);

            Chams(t);
            Builder.Hologram(world, add);
            mesh.Clear();
            if (vs.Count > 0)
            {
                mesh.SetVertices(vs); mesh.SetColors(cs); mesh.SetTriangles(ix, 0, false);
                mesh.bounds = new Bounds(Vector3.zero, Vector3.one * 1e6f);
                world.DrawMesh(mesh, Matrix4x4.identity, add);
            }
            if (worldCam != cam)
            {
                if (worldCam != null) worldCam.RemoveCommandBuffer(CameraEvent.AfterForwardAlpha, world);
                worldCam = cam;
                cam.AddCommandBuffer(CameraEvent.AfterForwardAlpha, world);
            }
        }

        static void NeonRaft(float t)
        {
            var b = ComponentManager<RaftBounds>.Value;
            if (b == null || (b.Center - eye).sqrMagnitude > 400 * 400) return;
            Vector3 f = b.ForwardDir, r = b.RightDir; float hx = b.HalfWidth + 0.15f, hz = b.HalfLength + 0.15f;
            Vector3 c = b.Center + Vector3.up * 0.12f;
            edge[0] = c - r * hx + f * hz; edge[1] = c + r * hx + f * hz; edge[2] = c + r * hx - f * hz; edge[3] = c - r * hx - f * hz;
            const int n = 12;
            Color At(float u)
            {
                switch (S.NeonM.V)
                {
                    case 1: return Color.Lerp(S.NeonC.C, S.NeonC2.C, 0.5f + 0.5f * Mathf.Sin((u * 2 - t * 0.5f) * Mathf.PI * 2)) * (0.35f + 0.65f * Mathf.Pow(Mathf.Repeat(u * 2 - t * 0.5f, 1), 2));
                    case 2: return Rainbow(u + t * 0.15f);
                    case 3: return Color.Lerp(S.NeonC.C, S.NeonC2.C, 0.5f + 0.5f * Mathf.Sin(t * 1.4f)) * (0.45f + 0.55f * Mathf.Sin(t * 1.4f) * Mathf.Sin(t * 1.4f));
                    default: return S.NeonC.C;
                }
            }
            for (int e = 0; e < 4; e++)
                for (int i = 0; i < n; i++)
                {
                    float u0 = (e + i / (float)n) / 4, u1 = (e + (i + 1) / (float)n) / 4;
                    Color a = At(u0) * G, z = At(u1 - 1e-4f) * G;
                    Vector3 p = Vector3.Lerp(edge[e], edge[(e + 1) % 4], i / (float)n), q = Vector3.Lerp(edge[e], edge[(e + 1) % 4], (i + 1) / (float)n);
                    Core(p, q, 0.035f, a, z);
                    int m = V(p, a * 0.28f); V(p + Vector3.up * 0.8f, Color.black); V(q, z * 0.28f); V(q + Vector3.up * 0.8f, Color.black);
                    T3(m, m + 1, m + 2); T3(m + 1, m + 3, m + 2);
                }
        }

        static void LootBeams(float t)
        {
            int n = 0;
            foreach (var l in Game.Loots)
            {
                bool on = l.K == Kind.Debris ? S.BeamsF.Has(0) : l.K == Kind.Barrel ? S.BeamsF.Has(1) : l.K == Kind.Quest ? S.BeamsF.Has(2) : l.K == Kind.Island ? S.BeamsF.Has(3) : l.K == Kind.Treasure && S.BeamsF.Has(4);
                if (!on || l.T == null || n > 60) continue;
                Vector3 p = l.T.position;
                float d = (p - eye).magnitude;
                if (d > (l.K == Kind.Debris || l.K == Kind.Barrel ? S.LRange.V : S.LRangeI.V * 3)) continue;
                n++;
                float w = 0.05f + d * 0.0012f, k = 0.75f + 0.25f * Mathf.Sin(t * 2 + p.x);
                Color c = Boost(Esp.LootColor(l.K), G * k);
                Beam(p, p + Vector3.up * S.BeamsH.V, w, w * 0.4f, c, Color.black);
                Beam(p, p + Vector3.up * S.BeamsH.V * 0.6f, w * 5, w * 3, c * 0.22f, Color.black);
                float q = Mathf.Repeat(t * 0.5f + p.z, 1);
                Circle(p + Vector3.up * 0.1f, Vector3.right, Vector3.forward, 0.3f + q * 0.8f, 0.012f, c * (1 - q), 20);
            }
        }

        static void Self(float t)
        {
            Vector3 foot = Game.Feet, head = Game.Me.currentModel.headBone.position + Vector3.up * 0.12f;
            if (S.Hat.V)
            {
                Vector3 b = head + Vector3.up * 0.13f, top = b + Vector3.up * 0.28f; const int n = 32;
                Color c = Boost(S.HatC.C, G * 0.5f);
                int m = V(top, c * 0.7f);
                for (int i = 0; i <= n; i++)
                {
                    float a = i * Mathf.PI * 2 / n + t;
                    V(b + new Vector3(Mathf.Cos(a), 0, Mathf.Sin(a)) * 0.36f, Color.Lerp(c, Rainbow(i / (float)n + t * 0.2f) * G * 0.5f, 0.45f));
                }
                for (int i = 0; i < n; i++) T3(m, m + 1 + i, m + 2 + i);
                Circle(b, Vector3.right, Vector3.forward, 0.36f, 0.006f, c, n);
            }
            if (S.Halo.V)
            {
                Vector3 h = head + Vector3.up * (0.34f + Mathf.Sin(t * 2) * 0.03f);
                var q = Quaternion.Euler(12 * Mathf.Sin(t), 0, 12 * Mathf.Cos(t));
                Circle(h, q * Vector3.right, q * Vector3.forward, 0.19f, 0.016f, Boost(S.HaloC.C, G * 1.3f), 32);
            }
            if (S.Wings.V)
            {
                Quaternion q = Quaternion.Euler(0, Game.Me.transform.eulerAngles.y, 0);
                Vector3 o = head + Vector3.down * 0.45f + q * Vector3.back * 0.2f;
                float flap = Mathf.Sin(t * 3) * 14;
                Color c = Boost(S.WingsC.C, G);
                for (int s = -1; s <= 1; s += 2)
                    for (int f = 0; f < 7; f++)
                    {
                        float a = 62 - f * 17 + flap * (1 - f * 0.1f), l = 1.15f - f * 0.1f;
                        Vector3 d = q * new Vector3(s * Mathf.Cos(a * Mathf.Deg2Rad), Mathf.Sin(a * Mathf.Deg2Rad), -0.35f).normalized, mid = o + d * l * 0.55f + Vector3.up * 0.06f;
                        Beam(o, mid, 0.02f, 0.085f, c * 0.5f, c * 0.8f); Beam(mid, o + d * l, 0.085f, 0.004f, c * 0.8f, c * 0.15f);
                        Beam(o, o + d * l, 0.008f, 0.004f, c * 1.3f, c * 0.5f);
                    }
            }
            if (S.Aura.V)
            {
                Color c = Boost(S.AuraC.C, G * 0.8f);
                for (int i = 0; i < 3; i++)
                {
                    float k = Mathf.Repeat(t * 0.45f + i / 3f, 1), y = k * 1.9f;
                    Circle(foot + Vector3.up * y, Vector3.right, Vector3.forward, 0.42f + 0.2f * Mathf.Sin(k * Mathf.PI), 0.008f, c * Mathf.Sin(k * Mathf.PI), 28);
                }
                for (int i = 0; i < 6; i++)
                {
                    float a = t * 2.4f + i * Mathf.PI / 3;
                    Glow(foot + new Vector3(Mathf.Cos(a) * 0.75f, 0.9f + 0.6f * Mathf.Sin(t * 1.7f + i), Mathf.Sin(a) * 0.75f), 0.07f, c * 1.5f);
                }
            }
        }

        static void Weather(Camera cam, float t)
        {
            int mode = S.Weather.V;
            if (mode == 0) return;
            Color tint = S.WeatherCol.V ? S.WeatherC.C : mode == 2 ? new Color(0.8f, 1, 0.3f) : Color.white;
            const float box = 32; Vector3 c = eye - Vector3.one * box / 2;
            int n = (int)S.WeatherN.V;
            for (int i = 0; i < n; i++)
            {
                float a = Rnd(i * 3 + 1), b = Rnd(i * 3 + 2), d = Rnd(i * 3 + 3);
                Vector3 p = new Vector3(a, b, d) * box;
                if (mode == 1) p += new Vector3(Mathf.Sin(t * 0.7f + i) * 0.8f, -t * (1.1f + a), Mathf.Cos(t * 0.5f + i) * 0.8f);
                else if (mode == 2) p += new Vector3(Mathf.Sin(t * 0.6f + i) * 2, Mathf.Sin(t * 0.9f + i * 2) * 1.2f, Mathf.Cos(t * 0.5f + i * 3) * 2);
                else if (mode == 3) p += Vector3.up * (t * 0.25f);
                else p += new Vector3(-t * 2, -t * (19 + a * 5), 0);
                p = new Vector3(c.x + Mathf.Repeat(p.x - c.x, box), c.y + Mathf.Repeat(p.y - c.y, box), c.z + Mathf.Repeat(p.z - c.z, box));
                Vector3 o = p - eye;
                if (Vector3.Dot(o, cam.transform.forward) < 0.4f) continue;
                float fade = Mathf.Clamp01((box / 2 - o.magnitude) / 5);
                if (fade <= 0) continue;
                if (mode == 4) { Beam(p, p + new Vector3(0.05f, 0.55f, 0), 0.008f, 0.008f, Boost(tint, 0.35f * fade), Color.black); continue; }
                float tw = mode == 1 ? 0.7f : 0.25f + 0.75f * Mathf.Abs(Mathf.Sin(t * (1 + b) + i));
                Glow(p, mode == 1 ? 0.035f : mode == 2 ? 0.07f : 0.05f, Boost(tint, tw * fade * (mode == 1 ? 1 : G * 1.3f)), mode == 3 ? 4 : 6);
            }
        }

        static void Paint(Renderer r, int mode, Color c, bool behind, float t)
        {
            if (r == null || !r.enabled || r.forceRenderingOff || !r.gameObject.activeInHierarchy) return;
            float k = mode == 2 ? 0.45f + 0.55f * Mathf.Sin(t * 5) * Mathf.Sin(t * 5) : 1;
            if (mode == 3) { float a = c.a; c = Rainbow(t * 0.25f + r.bounds.center.x * 0.05f); c.a = a; }
            Color o = mode == 0 ? c : new Color(c.r * G * k, c.g * G * k, c.b * G * k, c.a * (behind ? 0.7f : 0.55f) * k);
            var sm = r is SkinnedMeshRenderer s ? s.sharedMesh : r.TryGetComponent<MeshFilter>(out var f) ? f.sharedMesh : null;
            if (sm == null) return;
            var mat = Tinted(behind ? hidden : front, o);
            for (int i = 0; i < sm.subMeshCount; i++) world.DrawRenderer(r, mat, i, 0);
        }

        // DrawRenderer takes no property block, so every painted renderer gets its own material from a per-frame pool.
        static readonly List<Material> fronts = new List<Material>(), hids = new List<Material>();
        static int nf, nh;
        static Material Tinted(Material m, Color c)
        {
            var l = m == front ? fronts : hids;
            int n = m == front ? nf++ : nh++;
            if (n == l.Count) l.Add(new Material(m) { hideFlags = HideFlags.HideAndDontSave });
            l[n].SetColor("_Color", c);
            return l[n];
        }

        static void Chams(float t)
        {
            if (S.AniCham.V || S.AniWall.V)
                foreach (var a in Game.Animals)
                {
                    if (a.Main == null || a.Dead || (a.Mid - eye).sqrMagnitude > S.AniRange.V * S.AniRange.V) continue;
                    Color v = S.AniC.C, h = S.AniWallC.C;
                    if (S.AniKind.V) { Color k = a.Color; v = new Color(k.r, k.g, k.b, v.a); h = new Color(k.r * 0.8f, k.g * 0.8f, k.b * 0.8f, h.a); }
                    if (S.AniWall.V) Paint(a.Main, S.AniWallM.V, h, true, t);
                    if (S.AniCham.V) Paint(a.Main, S.AniM.V, v, false, t);
                }
            if (S.LootCham.V || S.LootWall.V)
            {
                int n = 0;
                foreach (var l in Game.Loots)
                {
                    if (l.K == Kind.Tree || l.T == null || !Esp.Shown(l.K) || (l.T.position - eye).sqrMagnitude > S.LootRange.V * S.LootRange.V || ++n > 80) continue;
                    Color v = S.LootC.C, h = S.LootWallC.C;
                    if (S.LootKind.V) { Color k = Esp.LootColor(l.K); v = new Color(k.r, k.g, k.b, v.a); h = new Color(k.r, k.g, k.b, h.a); }
                    foreach (var r in l.R)
                    {
                        if (S.LootWall.V) Paint(r, 0, h, true, t);
                        if (S.LootCham.V) Paint(r, S.LootM.V, v, false, t);
                    }
                }
            }
            foreach (var m in Game.Mates)
            {
                if (S.CrewWall.V) Paint(m.currentModel.fullBodyMesh, 0, S.CrewWallC.C, true, t);
                if (S.CrewCham.V) Paint(m.currentModel.fullBodyMesh, 1, S.CrewChamC.C, false, t);
            }
            if (Game.Alive && Game.Third && S.SelfCham.V) Paint(Game.Me.currentModel.fullBodyMesh, S.SelfM.V, S.SelfC.C, false, t);
            foreach (var g in ghosts)
            {
                float k = (t - g.T) / g.Life;
                DrawM(g.M, Matrix4x4.Translate(Vector3.up * (g.Rise * k * k * 2)) * g.X, Boost(g.C, (1 - k) * G * 0.55f));
            }
        }

        static void DrawM(Mesh m, Matrix4x4 x, Color c)
        {
            var k = new MaterialPropertyBlock(); k.SetColor("_Color", c);
            for (int i = 0; i < m.subMeshCount; i++) world.DrawMesh(m, x, add, i, 0, k);
        }

        public static void Numbers()
        {
            float t = Time.time;
            foreach (var n in numbers)
            {
                if (!Game.W2S(n.P, out var s)) continue;
                float k = (t - n.T) / 1.2f, pop = 1 + 0.6f * Mathf.Clamp01(1 - k * 9);
                Color c = n.Crit ? new Color(1, 0.25f, 0.3f) : S.DmgNumC.C;
                c.a *= Mathf.Clamp01((1 - k) * 2.5f);
                Draw.Text(s.x, s.y, n.S, c, Mathf.RoundToInt((n.Crit ? 20 : 15) * pop), true, 1, true);
            }
        }

        public static void Reset()
        {
            sparks.Clear(); rings.Clear(); bolts.Clear(); numbers.Clear(); trail.Clear(); pulls.Clear();
            while (ghosts.Count > 0) Drop(0);
            world?.Clear();
        }
    }
}
