using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace PeopleSense
{
    public static class Power
    {
        class Slot { public Check K; public Combo Kind; public bool Was; public float Next; public List<PhysicalBehaviour> Grab; public List<Vector2> Off; public Vector2 Last; }
        static readonly Slot[] slots =
        {
            new Slot { K = S.Pow, Kind = S.PowK }, new Slot { K = S.Pow2, Kind = S.Pow2K }, new Slot { K = S.Pow3, Kind = S.Pow3K }, new Slot { K = S.Pow4, Kind = S.Pow4K }
        };

        class Bolt { public Vector2[] P; public float T, Life, W; public Color C; }
        class Rock { public Vector2 From, To; public float T, Life, Size; }
        class Ring { public Vector2 At; public float T, Life, R; public Color C; }
        static readonly List<Bolt> bolts = new List<Bolt>();
        static readonly List<Rock> rocks = new List<Rock>();
        static readonly List<Ring> rings = new List<Ring>();
        static readonly List<PhysicalBehaviour> near = new List<PhysicalBehaviour>();

        public static void Reset() { bolts.Clear(); rocks.Clear(); rings.Clear(); foreach (var s in slots) { s.Grab = null; s.Was = false; } }

        static float R => S.PowR.V;
        static float F => S.PowS.V / 100;
        static bool On(Slot s) => s.K.On && !Menu.Busy;
        public static string Active { get { foreach (var s in slots) if (On(s)) return s.Kind.Text; return null; } }

        static bool Wants(PhysicalBehaviour p)
        {
            if (!p || p.isDisintegrated || !p.rigidbody || !p.isActiveAndEnabled || p.rigidbody.bodyType == RigidbodyType2D.Static && !Clock.Held(p)) return false;
            if (S.PowMe.V && Play.Me && (p.transform.root == Play.Me.transform.root || Hands.Of(Play.Me).Any(l => l.GripBehaviour.CurrentlyHolding == p))) return false;
            return S.PowHit.Has(p.CompareTag("Limb") ? 0 : 1);
        }

        static List<PhysicalBehaviour> Around(Vector2 at, float r)
        {
            near.Clear();
            foreach (var p in Game.Things)
                if (p && ((Vector2)p.transform.position - at).sqrMagnitude < (r + 3) * (r + 3) && Wants(p) && (p.GetClosestPointTo(at) - at).sqrMagnitude < r * r) near.Add(p);
            return near;
        }

        static bool Every(Slot s, float gap)
        {
            if (Time.unscaledTime < s.Next) return false;
            s.Next = Time.unscaledTime + gap;
            return true;
        }

        public static void Tick()
        {
            foreach (var s in slots)
            {
                bool on = On(s) && !Game.G.GetPausedMenu();
                if (on) Use(s, !s.Was);
                else if (s.Was) Release(s);
                s.Was = on;
                s.Last = Game.Mouse;
            }
            for (int i = rocks.Count - 1; i >= 0; i--)
                if ((rocks[i].T += Time.deltaTime) >= rocks[i].Life)
                {
                    var k = rocks[i];
                    rocks.RemoveAt(i);
                    Boom(k.To, 14 * k.Size, 14 * k.Size, ExplosionCreator.EffectSize.Large, 0.5f);
                    rings.Add(new Ring { At = k.To, Life = 0.6f, R = 9 * k.Size, C = new Color(1, 0.6f, 0.25f) });
                }
            foreach (var b in bolts) b.T += Time.unscaledDeltaTime;
            foreach (var b in rings) b.T += Time.unscaledDeltaTime;
            bolts.RemoveAll(b => b.T > b.Life);
            rings.RemoveAll(b => b.T > b.Life);
        }

        static void Boom(Vector2 at, float range, float force, ExplosionCreator.EffectSize size, float rip) =>
            ExplosionCreator.CreateExplosionWithWater(WaterBehaviour.IsPointUnderWater(at), new ExplosionCreator.ExplosionParameters(32, at, range, force, true, size, rip));

        static void Use(Slot s, bool first)
        {
            Vector2 at = Game.Mouse;
            switch (s.Kind.V)
            {
                case 0:
                    if (!first) break;
                    s.Grab = Around(at, R).ToList();
                    s.Off = s.Grab.Select(p => (Vector2)p.transform.position - at).ToList();
                    break;
                case 2:
                    if (!Every(s, 0.35f) && !first) break;
                    foreach (var p in Around(at, R))
                    {
                        Vector2 d = (Vector2)p.transform.position - at;
                        Clock.Push(p, (d.normalized + Vector2.up * 0.25f) * 22 * F * (1 - 0.6f * Mathf.Clamp01(d.magnitude / R)));
                    }
                    rings.Add(new Ring { At = at, Life = 0.35f, R = R, C = S.PowC.C });
                    CameraShakeBehaviour.main.Shake(6 * F, at);
                    break;
                case 3:
                    if (first || Every(s, 0.2f)) { s.Next = Time.unscaledTime + 0.2f; Boom(at, R * 2, 6 * F, R < 2 ? ExplosionCreator.EffectSize.Small : R < 8 ? ExplosionCreator.EffectSize.Medium : ExplosionCreator.EffectSize.Large, 0.15f * F); }
                    break;
                case 4: if (Every(s, 0.05f)) Laser(at); break;
                case 5: if (first || Every(s, 0.25f)) { s.Next = Time.unscaledTime + 0.25f; Lightning(at); } break;
                case 6:
                    if (!first && !Every(s, 0.3f)) break;
                    s.Next = Time.unscaledTime + 0.3f;
                    if (rocks.Count < 12) rocks.Add(new Rock { To = at, From = new Vector2(at.x + Random.Range(-1f, 1f) * Game.Cam.orthographicSize, Game.Top + 6), Life = 0.8f, Size = 0.6f + 0.4f * F });
                    break;
                case 7: if (Every(s, 0.1f)) foreach (var p in Around(at, R)) p.Ignite(true); break;
                case 8:
                    if (Every(s, 0.05f))
                        foreach (var p in Around(at, R))
                        {
                            p.Extinguish();
                            p.Temperature = Mathf.MoveTowards(p.Temperature, -120, 25 * F);
                            if (Game.Is(p, out var l)) l.InternalTemperature = Mathf.MoveTowards(l.InternalTemperature, -120, 12 * F);
                        }
                    break;
                case 9:
                    if (Every(s, 0.1f))
                        foreach (var p in Around(at, R).ToList())
                            if (Game.Is(p, out var l)) { bool dead = !l.Person.IsAlive(); Man.Revive(l.Person); if (dead && l.Person.IsAlive()) rings.Add(new Ring { At = p.transform.position, Life = 0.5f, R = 1.5f, C = Color.green }); }
                    break;
                case 10:
                    if (Every(s, 0.1f))
                        foreach (var p in Around(at, R).ToList())
                            if (Game.Is(p, out var l) && l.Person.IsAlive() && !Man.Safe(l.Person))
                            {
                                foreach (var q in l.Person.Limbs) { q.Health = 0; q.CirculationBehaviour.IsPump = false; }
                                l.Person.Braindead = true;
                                rings.Add(new Ring { At = p.transform.position, Life = 0.4f, R = 1.2f, C = new Color(1, 0.15f, 0.2f) });
                            }
                    break;
                case 11:
                    if (Every(s, 0.04f))
                        foreach (var p in Around(at, R).ToList())
                            if (Random.value < 0.35f * F) { rings.Add(new Ring { At = p.transform.position, Life = 0.35f, R = 0.6f, C = new Color(0.75f, 0.65f, 0.5f) }); p.Disintegrate(); }
                    break;
                case 12: Cut(first ? at : s.Last, at); break;
                case 15:
                    foreach (var p in Around(at, Mathf.Min(R, 3)))
                        if (Game.Is(p, out var l)) l.Color = S.PaintC.C; else if (p.spriteRenderer) p.spriteRenderer.color = S.PaintC.C;
                    break;
            }
        }

        static void Release(Slot s)
        {
            s.Grab = null;
        }

        static void Cut(Vector2 a, Vector2 b)
        {
            foreach (var p in Game.Things.ToArray())
            {
                if (!p || !p.CompareTag("Limb") || !Wants(p)) continue;
                foreach (var c in p.colliders)
                {
                    if (!c || !c.OverlapPoint(b) && !Crosses(c, a, b)) continue;
                    if (Game.Is(p, out var l) && !Man.Tough(l.Person)) l.Slice();
                    break;
                }
            }
            if (a != b) bolts.Add(new Bolt { P = new[] { a, b }, Life = 0.25f, W = 3, C = Color.white });
        }

        static bool Crosses(Collider2D c, Vector2 a, Vector2 b)
        {
            int n = Mathf.CeilToInt(Vector2.Distance(a, b) / 0.1f);
            for (int i = 0; i < n && i < 60; i++) if (c.OverlapPoint(Vector2.Lerp(a, b, i / (float)n))) return true;
            return false;
        }

        static void Laser(Vector2 at)
        {
            bool eyes = Play.Active;
            Vector2 from = eyes ? Play.Eyes : new Vector2(at.x, Game.Top + 5), dir = eyes ? (at - from).normalized : Vector2.down;
            Vector2 end = from + dir * 300;
            foreach (var h in Physics2D.RaycastAll(from, dir, 300))
            {
                if (h.collider.isTrigger || eyes && h.transform.root == Play.Me.transform.root) continue;
                bool thing = Game.G.PhysicalObjectsInWorldByTransform.TryGetValue(h.collider.transform, out var p);
                if (!thing || !Wants(p) && p.rigidbody.bodyType == RigidbodyType2D.Static) { end = h.point; break; }
                if (!Wants(p)) continue;
                p.Temperature += 60 * F;
                if (Random.value < 0.25f * F) p.Ignite(true, h.point);
                Clock.Push(p, dir * 0.6f * F);
                if (Game.Is(p, out var l)) { l.SkinMaterialHandler.AddDamagePoint(DamageType.Burn, h.point, 12 * F); l.Damage(2.5f * F); if (F >= 2 && Random.value < 0.03f * F) l.Slice(); }
            }
            bolts.Add(new Bolt { P = new[] { from, end }, Life = 0.09f, W = 5 + 4 * Mathf.Min(F, 3), C = S.PowC.C });
        }

        static void Lightning(Vector2 at)
        {
            Vector2 from = Play.Active ? Play.Eyes : new Vector2(at.x + Random.Range(-4f, 4f), Game.Top + 3);
            int n = 18;
            for (int k = 0; k < 3; k++)
            {
                var pts = new Vector2[n + 1];
                float amp = Vector2.Distance(from, at) * 0.05f;
                for (int i = 0; i <= n; i++) pts[i] = Vector2.Lerp(from, at, i / (float)n) + (i == 0 || i == n ? Vector2.zero : Random.insideUnitCircle * amp);
                bolts.Add(new Bolt { P = pts, Life = 0.18f + k * 0.08f, W = k == 0 ? 4 : 2, C = Color.Lerp(S.PowC.C, Color.white, 0.5f) });
            }
            Boom(at, 4, 4 * F, ExplosionCreator.EffectSize.Small, 0.05f);
            foreach (var p in Around(at, Mathf.Min(R, 2.5f))) { p.Charge += 80 * F; if (Random.value < 0.3f) p.Ignite(); }
        }

        public static void Fixed()
        {
            foreach (var s in slots)
            {
                if (!On(s)) continue;
                Vector2 at = Game.Mouse;
                switch (s.Kind.V)
                {
                    case 0:
                        if (s.Grab == null) break;
                        for (int i = 0; i < s.Grab.Count; i++)
                        {
                            var p = s.Grab[i];
                            if (!Game.Loose(p)) continue;
                            Vector2 d = at + s.Off[i] - p.rigidbody.position;
                            p.rigidbody.velocity = Vector2.ClampMagnitude(d * 9 * F, 60 * F);
                            p.rigidbody.angularVelocity *= 0.9f;
                        }
                        break;
                    case 1:
                        foreach (var p in Around(at, R * 1.5f).ToList())
                        {
                            if (!Game.Loose(p)) continue;
                            Vector2 d = at - p.rigidbody.position;
                            float m = Mathf.Max(d.magnitude, 0.3f);
                            Vector2 n = d / m;
                            p.rigidbody.velocity = p.rigidbody.velocity * 0.96f + (n * 2.2f + new Vector2(-n.y, n.x) * 1.1f) * F * Mathf.Clamp(R / m, 0.6f, 2) - Physics2D.gravity * p.rigidbody.gravityScale * Time.fixedDeltaTime;
                            if (S.PowEat.V && m < 0.7f) p.Disintegrate();
                        }
                        break;
                    case 13: foreach (var p in Around(at, R)) if (Game.Loose(p)) p.rigidbody.velocity += (Vector2.up * 1.2f * F - Physics2D.gravity * p.rigidbody.gravityScale * 0.02f) * (p.rigidbody.velocity.y < 14 * F ? 1 : 0); break;
                    case 14: foreach (var p in Around(at, R)) if (Game.Loose(p)) { float k = Mathf.Clamp01(1 - 0.25f * F); p.rigidbody.velocity = p.rigidbody.velocity * k - Physics2D.gravity * p.rigidbody.gravityScale * Time.fixedDeltaTime * (1 - k); p.rigidbody.angularVelocity *= k; } break;
                }
            }
        }

        static Color A(Color c, float a) { c.a *= a; return c; }

        public static void Render()
        {
            Vector2 m = Game.Screen(Game.Mouse);
            foreach (var s in slots)
            {
                if (!On(s)) continue;
                int k = s.Kind.V;
                if (S.PowRing.V && k != 4 && k != 6 && k != 12)
                {
                    float r = Game.Px(k == 1 ? R * 1.5f : k == 5 ? Mathf.Min(R, 2.5f) : k == 15 ? Mathf.Min(R, 3) : R);
                    Draw.Disc(m.x, m.y, r, A(S.PowC.C, 0), A(S.PowC.C, 0.05f), 48);
                    Draw.Circle(m.x, m.y, r, A(S.PowC.C, 0.9f), 2, 64);
                }
                if (k == 1)
                {
                    float r = Game.Px(0.7f);
                    for (int i = 0; i < 24; i++)
                    {
                        float a = i * 0.262f + Time.unscaledTime * 5, r1 = r * (1.2f + (i * 0.37f + 9 - Time.unscaledTime * 1.7f % 1 + 1) % 1 * 2.6f);
                        var p = m + new Vector2(Mathf.Cos(a), Mathf.Sin(a)) * r1; var q = m + new Vector2(Mathf.Cos(a - 0.35f), Mathf.Sin(a - 0.35f)) * (r1 * 1.12f);
                        Draw.Line(p.x, p.y, q.x, q.y, A(S.PowC.C, 0.8f), 2);
                    }
                    Draw.Disc(m.x, m.y, r * 1.5f, new Color(0, 0, 0, 1), new Color(0, 0, 0, 0.1f), 40);
                    Draw.Circle(m.x, m.y, r, A(Color.Lerp(S.PowC.C, Color.white, 0.4f), 1), 2, 40);
                }
                if (k == 0 && s.Grab != null)
                    foreach (var p in s.Grab.Take(60)) if (p) { var q = Game.Screen(p.transform.position); Draw.Line(m.x, m.y, q.x, q.y, A(S.PowC.C, 0.35f), 1); }
            }
            foreach (var b in bolts)
            {
                float a = 1 - b.T / b.Life;
                for (int i = 1; i < b.P.Length; i++)
                {
                    Vector2 p = Game.Screen(b.P[i - 1]), q = Game.Screen(b.P[i]);
                    Draw.Line(p.x, p.y, q.x, q.y, A(b.C, a * 0.18f), b.W * 5);
                    Draw.Line(p.x, p.y, q.x, q.y, A(b.C, a * 0.5f), b.W * 2);
                    Draw.Line(p.x, p.y, q.x, q.y, A(Color.white, a), b.W * 0.7f);
                }
            }
            foreach (var k in rocks)
            {
                float t = k.T / k.Life, r = Game.Px(0.9f * k.Size);
                Vector2 p = Game.Screen(Vector2.Lerp(k.From, k.To, t * t)), d = (Game.Screen(k.From) - Game.Screen(k.To)).normalized;
                for (int i = 14; i > 0; i--) { var q = p + d * i * r * 0.55f; Draw.Disc(q.x, q.y, r * (1.25f - i * 0.07f), new Color(1, 0.75f - i * 0.035f, 0.2f, 0.32f), new Color(1, 0.25f, 0.05f, 0), 16); }
                Draw.Disc(p.x, p.y, r, new Color(0.25f, 0.16f, 0.12f), new Color(0.75f, 0.3f, 0.1f), 24);
            }
            foreach (var b in rings)
            {
                float t = b.T / b.Life; var p = Game.Screen(b.At);
                Draw.Circle(p.x, p.y, Game.Px(b.R) * Mathf.Sqrt(t), A(b.C, 1 - t), 4 * (1 - t) + 1, 48);
            }
        }
    }
}
