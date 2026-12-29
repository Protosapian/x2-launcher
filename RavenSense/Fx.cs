using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace RavenSense
{
    public static class Fx
    {
        class Trace { public Vector3 A, B; public float T; public int Seed; }
        struct Spark { public Vector3 P, V; public float T, Life, Size; public Color C; }
        class Ring3 { public Vector3 P; public float T, Life, R, W; public Color C; }
        class Bolt { public Vector3 P; public float T; }
        class Ghost { public Mesh M; public Matrix4x4 X; public Vector3[] Bones; public float T, Life, Rise; public Color C; }
        class Number { public Vector3 P, V; public float T; public string S; public bool Crit; }
        struct Hurt { public DamageInfo.DamageSourceType Type; public bool Thrown; public Actor A; public float T; public bool Crit; public Vector3 P; }

        static readonly List<Trace> traces = new List<Trace>();
        static readonly List<Spark> sparks = new List<Spark>();
        static readonly List<Ring3> rings = new List<Ring3>();
        static readonly List<Bolt> bolts = new List<Bolt>();
        static readonly List<Ghost> ghosts = new List<Ghost>();
        static readonly List<Number> numbers = new List<Number>();
        static readonly List<Hurt> hurt = new List<Hurt>();
        static readonly List<KeyValuePair<Vector3, float>> trail = new List<KeyValuePair<Vector3, float>>();
        static readonly Stack<Mesh> pool = new Stack<Mesh>();

        static readonly List<Vector3> vs = new List<Vector3>();
        static readonly List<Color> cs = new List<Color>();
        static readonly List<int> ix = new List<int>();
        static Mesh mesh, selfMesh;
        static CommandBuffer world, hands;
        static Camera worldCam, handsCam;
        static Material add, front, hidden;
        static MaterialPropertyBlock mpb;
        static Shader rimShader;
        static Vector3 eye;
        static float afterT;
        static int seed;
        static AudioSource audio;
        static AudioClip[] clips;

        static float G => S.Glow.V / 100;
        static Color Boost(Color c, float m) => new Color(c.r * m * c.a, c.g * m * c.a, c.b * m * c.a, 1);
        static Color Rainbow(float x) => Color.HSVToRGB(Mathf.Repeat(x, 1), 0.75f, 1);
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
            mpb = new MaterialPropertyBlock();
            mesh = new Mesh { indexFormat = IndexFormat.UInt32, hideFlags = HideFlags.HideAndDontSave };
            selfMesh = new Mesh { hideFlags = HideFlags.HideAndDontSave };
            mesh.MarkDynamic(); selfMesh.MarkDynamic();
            world = new CommandBuffer { name = "RavenSense world" };
            hands = new CommandBuffer { name = "RavenSense hands" };
            audio = host.AddComponent<AudioSource>();
            audio.spatialBlend = 0;
            audio.bypassEffects = audio.bypassListenerEffects = true;
            clips = new[] { Clip(0.03f, 2600, 160, 0.4f), Clip(0.45f, 1950, 9, 0.35f), Clip(0.09f, 620, 45, 0.6f) };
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


        public static void Shot(Vector3 from, Vector3 dir, Vector3? through)
        {
            Vector3 to = from + dir * 400;
            bool hit = Physics.Raycast(from + dir * 0.3f, dir, out var h, 400, Game.Solid | Hitbox.ALL_HITBOX_LAYER_MASK);
            if (through != null) to = through.Value;
            else if (hit) to = h.point;
            if (S.Tracer.V)
            {
                if (traces.Count > 60) traces.RemoveAt(0);
                traces.Add(new Trace { A = from + dir * 0.2f, B = to, T = Time.time, Seed = seed += 31 });
            }
            if (!S.Impact.V || !hit && through == null) return;
            rings.Add(new Ring3 { P = to, T = Time.time, Life = 0.7f, R = 0.35f, W = 0.012f, C = S.ImpactC.C });
            Burst(to, S.ImpactC.C, 8, 2.5f, 0.6f, 0.03f);
        }

        static void Burst(Vector3 p, Color c, int n, float speed, float life, float size)
        {
            for (int i = 0; i < n && sparks.Count < 500; i++)
                sparks.Add(new Spark { P = p, V = Random.insideUnitSphere * speed + Vector3.up * speed * 0.4f, T = Time.time, Life = life * Random.Range(0.6f, 1.3f), Size = size, C = c });
        }

        public static void JumpRing(Vector3 p)
        {
            if (S.JumpC.V) rings.Add(new Ring3 { P = p + Vector3.up * 0.06f, T = Time.time, Life = 1.1f, R = 1.5f, W = 0, C = S.JumpCol.C });
        }

        public static void Damaged(DamageInfo info, HitInfo hit)
        {
            if (Game.Me == null || info.sourceActor != Game.Me) return;
            if (hit.actor != null && hit.actor.team == Game.Me.team) return;
            if (hit.actor == null && hit.vehicle == null) return;
            Vector3 p = info.point == Vector3.zero && hit.actor != null ? hit.actor.CenterPosition() : info.point;
            Hud.HitT = Time.unscaledTime; Hud.HitHead = info.isCriticalHit;
            if (S.HitSnd.V > 0) audio.PlayOneShot(clips[S.HitSnd.V - 1], 0.8f);
            if (S.DmgNum.V && info.healthDamage > 0.5f)
                numbers.Add(new Number { P = p, V = new Vector3(Random.Range(-0.6f, 0.6f), 1.6f, Random.Range(-0.6f, 0.6f)), T = Time.time, S = Mathf.RoundToInt(info.healthDamage).ToString(), Crit = info.isCriticalHit });
            if (S.HitFx.V) { Burst(p, S.HitFxC.C, 16, 4, 0.8f, 0.045f); rings.Add(new Ring3 { P = p, T = Time.time, Life = 0.4f, R = 0.6f, W = 0.015f, C = S.HitFxC.C }); }
            if (hit.actor == null) return;
            if (S.ChamShot.V) Copy(hit.actor, S.ChamShotC.C, 1.4f, 0);
            hurt.RemoveAll(x => x.A == hit.actor);
            hurt.Add(new Hurt { Type = info.type, Thrown = info.sourceWeapon is ThrowableWeapon, A = hit.actor, T = Time.time, Crit = info.isCriticalHit, P = p });
            if (S.Logs.V)
                Hud.Log($"Hit {hit.actor.name} in the {(info.isCriticalHit ? "head" : "body")} for {Mathf.RoundToInt(info.healthDamage)} damage ({Mathf.Max(0, Mathf.CeilToInt(hit.actor.health - info.healthDamage))} health remaining){(Aim.BackAge > 0 ? $" [backtrack {Aim.BackAge}ms]" : "")}");
        }

        static void Killed(Actor a, bool crit)
        {
            float now = Time.unscaledTime;
            Hud.Streak = now - Hud.KillT < 6 ? Hud.Streak + 1 : 1;
            Hud.KillT = now;
            Hud.BannerText = (crit ? "HEADSHOT" : "ELIMINATED") + (Hud.Streak > 1 ? "  x" + Hud.Streak : "");
            Vector3 p = a.Position();
            bool all = S.KillFx.V == 4;
            if (all || S.KillFx.V == 1) { bolts.Add(new Bolt { P = p, T = Time.time }); Burst(p + Vector3.up, S.HitFxC.C, 30, 6, 1.2f, 0.06f); }
            if (all || S.KillFx.V == 2) Copy(a, S.HitFxC.C, 2.6f, 1.5f);
            if (all || S.KillFx.V == 3)
                for (int i = 0; i < 3; i++) rings.Add(new Ring3 { P = p + Vector3.up * (0.1f + i * 0.5f), T = Time.time + i * 0.09f, Life = 0.9f, R = 6 - i, W = 0, C = S.HitFxC.C });
        }

        static void Copy(Actor a, Color c, float life, float rise)
        {
            if (ghosts.Count > 24) Drop(0);
            var g = new Ghost { T = Time.time, Life = life, Rise = rise, C = c };
            var r = Models.Body(a);
            if (r != null && r.sharedMesh != null && r.sharedMesh.isReadable)
            {
                g.M = pool.Count > 0 ? pool.Pop() : new Mesh { hideFlags = HideFlags.HideAndDontSave };
                r.BakeMesh(g.M);
                g.X = Matrix4x4.TRS(r.transform.position, r.transform.rotation, Vector3.one);
            }
            else
            {
                var b = Game.Get(a).Bones;
                g.Bones = new Vector3[b.Length];
                for (int i = 0; i < b.Length; i++) g.Bones[i] = b[i] != null ? b[i].position : a.CenterPosition();
            }
            ghosts.Add(g);
        }

        static void Drop(int i) { if (ghosts[i].M != null) pool.Push(ghosts[i].M); ghosts.RemoveAt(i); }

        public static void Tick()
        {
            float t = Time.time, dt = Time.deltaTime;
            for (int i = hurt.Count - 1; i >= 0; i--)
            {
                var h = hurt[i];
                bool dead = h.A == null || h.A.dead;
                if (!dead && t - h.T < 0.3f) continue;
                hurt.RemoveAt(i);
                if (h.A != null && dead) { Killed(h.A, h.Crit); Voice.Kill(h.Crit, h.Type, h.Thrown); }
            }
            traces.RemoveAll(x => t - x.T > S.TracerLife.V);
            rings.RemoveAll(x => t - x.T > x.Life);
            bolts.RemoveAll(x => t - x.T > 0.7f);
            numbers.RemoveAll(x => t - x.T > 1.2f);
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
            Vector3 at = Game.Me.Position() + Vector3.up * 0.1f;
            if (S.Trail.V && (trail.Count == 0 || (trail[trail.Count - 1].Key - at).sqrMagnitude > 0.02f))
            {
                if (trail.Count > 0 && (trail[trail.Count - 1].Key - at).sqrMagnitude > 100) trail.Clear();
                trail.Add(new KeyValuePair<Vector3, float>(at, t));
            }
            if (S.After.V && View.Third && t - afterT > 0.13f && Game.Me.Velocity().sqrMagnitude > 9)
            {
                afterT = t;
                Copy(Game.Me, S.AfterC.C, 0.55f, 0);
            }
        }


        public static void Build(Camera cam)
        {
            eye = cam.transform.position;
            float t = Time.time;
            vs.Clear(); cs.Clear(); ix.Clear();
            nf = nh = 0;
            world.Clear();

            foreach (var x in traces)
            {
                float k = (t - x.T) / S.TracerLife.V, f = (1 - k) * (1 - k) * G;
                Color a = Boost(S.TracerC.C, f), b = Boost(S.TracerC2.C, f);
                float len = Vector3.Distance(x.A, x.B);
                switch (S.TracerM.V)
                {
                    case 0: Core(x.A, x.B, 0.018f, a, b); break;
                    case 1:
                        int s = x.Seed + (int)(t * 18) * 101, n = Mathf.Clamp((int)(len / 1.5f), 4, 40);
                        Zap(x.A, x.B, 0.45f, 0.014f, a, b, s, n);
                        Zap(x.A, x.B, 0.9f, 0.006f, a * 0.5f, b * 0.5f, s + 999, n);
                        break;
                    case 2:
                        {
                            Vector3 d = (x.B - x.A).normalized, sx = Vector3.Cross(d, Vector3.up).normalized, sy = Vector3.Cross(d, sx);
                            Core(x.A, x.B, 0.008f, a, b);
                            float show = Mathf.Min(len, 60); int m = (int)(show * 6);
                            for (int st = 0; st < 2; st++)
                            {
                                Vector3 q = x.A;
                                for (int i = 1; i <= m; i++)
                                {
                                    float u = i / (float)m, an = u * show * 2.4f + st * Mathf.PI + t * 4;
                                    Vector3 p = x.A + d * (u * show) + (sx * Mathf.Cos(an) + sy * Mathf.Sin(an)) * (0.1f + k * 0.12f) * Mathf.Clamp01(u * 8);
                                    Beam(q, p, 0.02f, 0.02f, st == 0 ? a : b, st == 0 ? a : b);
                                    q = p;
                                }
                            }
                            break;
                        }
                    case 3:
                        for (int i = 0; i < 16; i++)
                            Core(Vector3.Lerp(x.A, x.B, i / 16f), Vector3.Lerp(x.A, x.B, (i + 1) / 16f), 0.018f, Rainbow(i / 16f + t * 0.6f) * f, Rainbow((i + 1) / 16f + t * 0.6f) * f);
                        break;
                }
            }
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
            for (int i = 1; i < trail.Count; i++)
            {
                float a = 1 - (t - trail[i - 1].Value) / 1.4f, b = 1 - (t - trail[i].Value) / 1.4f;
                Color c0 = Boost(S.TrailC.C, a * a * G * 0.8f), c1 = Boost(S.TrailC.C, b * b * G * 0.8f);
                Core(trail[i - 1].Key, trail[i].Key, 0.03f, c0, c1);
                Vector3 up = Vector3.up * 0.9f;
                int m = V(trail[i - 1].Key, c0 * 0.3f); V(trail[i - 1].Key + up, Color.black); V(trail[i].Key, c1 * 0.3f); V(trail[i].Key + up, Color.black);
                T3(m, m + 1, m + 2); T3(m + 1, m + 3, m + 2);
            }
            if (Game.Alive && View.Third) Self(t);
            if (S.Marker.V && Aim.Target != null && Aim.Target.A != null) Target(Aim.Target.A, t);
            if (Motion.Peeking) { Color c = Boost(S.PeekC.C, G); Flat(Motion.PeekAt + Vector3.up * 0.05f, 0.1f, 0.55f, c * 0.5f); Circle(Motion.PeekAt + Vector3.up * 0.05f, Vector3.right, Vector3.forward, 0.55f, 0.012f, c); }
            if (Game.Alive && S.EspLos.On && Aim.Target != null)
            {
                Circle(Aim.Point, cam.transform.right, cam.transform.up, 0.09f, 0.006f, Boost(S.EspLosC.C, G), 16);
                Core(Game.Ctl.WeaponParent().position - Vector3.up * 0.15f, Aim.Point, 0.006f, Boost(S.EspLosC.C, 0.2f), Boost(S.EspLosC.C, G));
            }
            Esp.Paths();
            Weather(cam, t);

            Chams(t);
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

        static void Self(float t)
        {
            var me = Game.Get(Game.Me);
            Vector3 foot = Game.Me.Position(), head = Game.HeadPos(me);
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
            if (S.Wings.V && me.Bones[1] != null)
            {
                Quaternion q = Quaternion.Euler(0, Game.Me.transform.eulerAngles.y, 0);
                Vector3 o = me.Bones[1].position + q * new Vector3(0, 0.2f, -0.18f);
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
            if (AntiAim.Active && S.AaLines.V)
            {
                Vector3 p = foot + Vector3.up * 0.05f;
                Core(p, p + Quaternion.Euler(0, AntiAim.FakeYaw, 0) * Vector3.forward * 1.3f, 0.015f, Boost(S.AaLinesC.C, G), Boost(S.AaLinesC.C, G * 0.3f));
                Core(p, p + Quaternion.Euler(0, AntiAim.RealYaw, 0) * Vector3.forward * 1.3f, 0.015f, Boost(S.GhostC.C, G), Boost(S.GhostC.C, G * 0.3f));
                Circle(p, Vector3.right, Vector3.forward, 1.3f, 0.006f, Boost(S.AaLinesC.C, 0.35f));
            }
        }

        static void Target(Actor a, float t)
        {
            Color c = Boost(S.MarkerC.C, G);
            Vector3 p = a.Position();
            float y = 0.1f + 0.85f * (1 + Mathf.Sin(t * 2.5f));
            for (int i = 0; i < 3; i++) Circle(p + Vector3.up * y, Vector3.right, Vector3.forward, 0.62f, 0.014f, c, 14, i / 3f + t * 0.4f, i / 3f + t * 0.4f + 0.22f);
            Circle(p + Vector3.up * (1.8f - y), Vector3.right, Vector3.forward, 0.55f, 0.006f, c * 0.6f, 30);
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

        public static void Boom(Vector3 p, float r)
        {
            rings.Add(new Ring3 { P = p + Vector3.up * 0.1f, T = Time.time, Life = 0.5f, R = r, W = 0, C = S.HitFxC.C });
            Burst(p, S.HitFxC.C, 18, r * 1.6f, 0.7f, 0.06f);
        }

        public static void Link(Vector3 a, Vector3 b) => traces.Add(new Trace { A = a, B = b, T = Time.time, Seed = seed += 31 });

        static void Paint(Renderer r, int mode, Color c, bool behind, CommandBuffer cb, float t)
        {
            if (r == null || !r.enabled || r.forceRenderingOff || !r.gameObject.activeInHierarchy) return;
            float k = mode == 2 ? 0.45f + 0.55f * Mathf.Sin(t * 5) * Mathf.Sin(t * 5) : 1;
            if (mode == 3) { float a = c.a; c = Rainbow(t * 0.25f + r.bounds.center.x * 0.05f); c.a = a; }
            var m = behind ? hidden : front;
            Color o = mode == 0 ? c : new Color(c.r * G * k, c.g * G * k, c.b * G * k, c.a * (behind ? 0.7f : 0.55f) * k);
            var sm = r is SkinnedMeshRenderer s ? s.sharedMesh : r.GetComponent<MeshFilter>()?.sharedMesh;
            if (sm == null) return;
            var mat = Tinted(m, o);
            for (int i = 0; i < sm.subMeshCount; i++) cb.DrawRenderer(r, mat, i, 0);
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
            foreach (var e in Game.Enemies)
            {
                if (e.A == null) continue;
                Rim(e, S.ChamVis.V && S.ChamVisM.V == 4, S.ChamVisC.C);
                if ((e.A.Position() - eye).sqrMagnitude > S.EspDist.V * S.EspDist.V) continue;
                if (S.ChamHid.V) Paint(Models.Body(e.A), S.ChamHidM.V, S.ChamHidC.C, true, world, t);
                if (S.ChamVis.V && S.ChamVisM.V != 4) Paint(Models.Body(e.A), S.ChamVisM.V, S.ChamVisC.C, false, world, t);
            }
            if (S.ChamTeam.V) foreach (var e in Game.Mates) if (e.A != null) Paint(Models.Body(e.A), 1, S.ChamTeamC.C, false, world, t);
            if (Game.Alive)
            {
                var me = Game.Get(Game.Me);
                Rim(me, View.Third && S.ChamLocal.V && S.ChamLocalM.V == 4, S.ChamLocalC.C);
                if (View.Third && S.ChamLocal.V && S.ChamLocalM.V != 4) Paint(Models.Body(Game.Me), S.ChamLocalM.V, S.ChamLocalC.C, false, world, t);
                if (View.Third && AntiAim.Active && S.Ghost.V) RealGhost();
            }
            if (S.Back.On && S.BackShow.V)
                foreach (var e in Game.Enemies)
                {
                    Rec r = null;
                    foreach (var q in e.Past) if (Game.Usable(q)) { r = q; break; }
                    if (r == null || e.A == null || (r.At - e.A.Position()).sqrMagnitude < 0.09f || (r.At - eye).sqrMagnitude > 14400) continue;
                    Color c = Boost(S.BackC.C, G * 0.45f);
                    for (int i = 0; i < Game.Links.Length; i += 2) Beam(r.Bones[Game.Links[i]], r.Bones[Game.Links[i + 1]], 0.09f, 0.09f, c, c);
                    Glow(r.Hits[0], 0.16f, c * 1.4f);
                }
            foreach (var g in ghosts)
            {
                float k = (t - g.T) / g.Life; Color c = Boost(g.C, (1 - k) * G * 0.55f);
                Vector3 up = Vector3.up * (g.Rise * k * k * 2);
                if (g.M != null) { DrawM(g.M, Matrix4x4.Translate(up) * g.X, c); continue; }
                for (int i = 0; i < Game.Links.Length; i += 2) Beam(g.Bones[Game.Links[i]] + up, g.Bones[Game.Links[i + 1]] + up, 0.08f, 0.08f, c, c);
            }
        }

        static void DrawM(Mesh m, Matrix4x4 x, Color c)
        {
            var k = new MaterialPropertyBlock(); k.SetColor("_Color", c);
            for (int i = 0; i < m.subMeshCount; i++) world.DrawMesh(m, x, add, i, 0, k);
        }

        static void RealGhost()
        {
            var r = Models.Body(Game.Me);
            Vector3 p = Game.Me.Position();
            var turn = Matrix4x4.Translate(p) * Matrix4x4.Rotate(Quaternion.Euler(0, AntiAim.RealYaw - AntiAim.FakeYaw, 0)) * Matrix4x4.Translate(-p);
            Color c = Boost(S.GhostC.C, G * 0.35f);
            if (r != null && r.sharedMesh != null && r.sharedMesh.isReadable)
            {
                r.BakeMesh(selfMesh);
                DrawM(selfMesh, turn * Matrix4x4.TRS(r.transform.position, r.transform.rotation, Vector3.one), c);
                return;
            }
            var b = Game.Get(Game.Me).Bones;
            for (int i = 0; i < Game.Links.Length; i += 2)
                if (b[Game.Links[i]] != null && b[Game.Links[i + 1]] != null)
                    Beam(turn.MultiplyPoint3x4(b[Game.Links[i]].position), turn.MultiplyPoint3x4(b[Game.Links[i + 1]].position), 0.08f, 0.08f, c, c);
        }

        static void Rim(Info i, bool on, Color c)
        {
            Renderer r = Models.Body(i.A);
            if (r == null || !on && i.Rims == null) return;
            if (i.RimOn != r) { if (i.RimOn != null && i.Rims != null && i.RimOn.sharedMaterial == i.Rims[0]) i.RimOn.sharedMaterials = i.Original; i.RimOn = r; }
            bool swapped = i.Rims != null && r.sharedMaterial == i.Rims[0];
            if (!on)
            {
                if (swapped) r.sharedMaterials = i.Original;
                foreach (var m in i.Rims) Object.Destroy(m);
                i.Rims = null;
                return;
            }
            if (!swapped)
            {
                if (rimShader == null) rimShader = Shader.Find("Custom/StandardVertexRimlight") ?? Shader.Find("Standard");
                i.Original = r.sharedMaterials;
                if (i.Rims == null || i.Rims.Length != i.Original.Length)
                {
                    i.Rims = new Material[i.Original.Length];
                    for (int k = 0; k < i.Rims.Length; k++)
                    {
                        var m = i.Rims[k] = new Material(rimShader) { hideFlags = HideFlags.HideAndDontSave };
                        m.SetFloat("_Metallic", 1); m.SetFloat("_Glossiness", 0.85f); m.SetFloat("_RimlightExponent", 2);
                    }
                }
                r.sharedMaterials = i.Rims;
            }
            foreach (var m in i.Rims) { m.SetColor("_Color", c * 0.5f); m.SetColor("_RimlightColor", c * G * 1.5f); }
        }

        static Weapon skinned;
        public static void Hands()
        {
            var cam = Game.Ctl.fpViewModelCamera;
            if (handsCam != cam)
            {
                if (handsCam != null) handsCam.RemoveCommandBuffer(CameraEvent.AfterForwardAlpha, hands);
                handsCam = cam;
                cam.AddCommandBuffer(CameraEvent.AfterForwardAlpha, hands);
            }
            hands.Clear();
            var w = Game.Me.activeWeapon;
            var list = w == null ? null : F.Renderers(w);
            if (skinned != null && (skinned != w || !S.Skin.V))
            {
                foreach (var r in F.Renderers(skinned)) if (r != null) r.SetPropertyBlock(null);
                skinned = null;
            }
            if (list == null || !Game.Alive) return;
            var own = w.GetActiveSubWeapon();
            if (S.ChamHands.V) foreach (var r in Models.GunParts(own)) Paint(r, S.ChamHandsM.V, S.ChamHandsC.C, false, hands, Time.time);
            if (S.ChamHands.V) foreach (var r in list) if (r is SkinnedMeshRenderer || r is MeshRenderer) Paint(r, S.ChamHandsM.V, S.ChamHandsC.C, false, hands, Time.time);
            if (!S.Skin.V) return;
            skinned = w;
            float t = Time.time * S.SkinSpeed.V / 100;
            Color c = S.SkinM.V == 1 ? Color.Lerp(S.SkinC.C, S.SkinC2.C, 0.5f + 0.5f * Mathf.Sin(t * 3)) : S.SkinM.V == 2 ? Rainbow(t * 0.5f) : S.SkinC.C;
            mpb.Clear(); mpb.SetColor("_Color", c);
            if (S.SkinM.V == 3) { mpb.SetFloat("_Metallic", 1); mpb.SetFloat("_Glossiness", 0.95f); }
            if (S.SkinM.V == 4) { mpb.SetFloat("_Metallic", 0); mpb.SetFloat("_Glossiness", 0.05f); }
            foreach (var r in list) if (r != null && r != w.arms && !(r is ParticleSystemRenderer)) r.SetPropertyBlock(mpb);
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
            traces.Clear(); sparks.Clear(); rings.Clear(); bolts.Clear(); numbers.Clear(); hurt.Clear(); trail.Clear();
            while (ghosts.Count > 0) Drop(0);
            world?.Clear(); hands?.Clear();
            skinned = null;
        }
    }
}
