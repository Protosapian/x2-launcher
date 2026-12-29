using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace PeopleSense
{
    public static class Clock
    {
        struct Held0 { public Vector2 V; public float W; }
        static readonly Dictionary<PhysicalBehaviour, Held0> held = new Dictionary<PhysicalBehaviour, Held0>();
        static readonly HashSet<PhysicalBehaviour> free = new HashSet<PhysicalBehaviour>(), known = new HashSet<PhysicalBehaviour>();
        static readonly List<ParticleSystem> fx = new List<ParticleSystem>();
        public static bool Stopped;
        static bool speed, stepping, stepped, stepWas;
        static float scan;

        public static void Reset() { held.Clear(); free.Clear(); known.Clear(); fx.Clear(); Stopped = speed = stepping = false; S.Stop.B.Toggled = false; Tape.Reset(); }

        public static bool Held(PersonBehaviour p) => Stopped && held.ContainsKey(p.Limbs[0].PhysicalBehaviour);
        public static bool Held(PhysicalBehaviour p) => Stopped && held.ContainsKey(p);

        public static void Tick()
        {
            float v = S.Bullet.On ? S.BulletV.V : S.Spd.On ? S.SpdV.V : -1;
            if (v > 0) { Game.TimeTarget(Game.G) = v / 100; speed = true; }
            else if (speed) { speed = false; Game.TimeTarget(Game.G) = Game.G.SlowMotion ? UserPreferenceManager.Current.SlowMotionSpeed / 100f : 1; }

            bool step = S.StepK.On;
            if (step && !stepWas) Step();
            stepWas = step;

            if (S.Stop.On != Stopped) { if (Stopped) Go(); else Halt(); }
            if (Stopped && Time.unscaledTime > scan) { scan = Time.unscaledTime + 0.1f; Sweep(); }
            Tape.Tick();
        }

        public static void Late()
        {
            if (Tape.Playing) { Time.timeScale = 0; return; }
            if (!stepping) return;
            if (stepped) { stepping = false; Time.timeScale = 0; }
            else Time.timeScale = Mathf.Min(1, Time.fixedDeltaTime * 1.05f / Time.unscaledDeltaTime);
        }

        public static void Fixed() { if (stepping) stepped = true; }

        public static void Step()
        {
            if (!Game.G.Paused) Game.G.TogglePaused();
            stepping = true; stepped = false;
        }

        static void Halt()
        {
            Stopped = true;
            free.Clear(); known.Clear();
            if (S.StopSel.V) foreach (var o in SelectionController.Main.SelectedObjects) if (o) foreach (var q in o.transform.root.GetComponentsInChildren<PhysicalBehaviour>()) free.Add(q);
            foreach (var o in Game.Things) known.Add(o);
            Sweep();
            if (S.StopFx.V)
                foreach (var s in Object.FindObjectsOfType<ParticleSystem>()) if (s.isPlaying && s.transform.root != Game.Cam.transform.root) { s.Pause(false); fx.Add(s); }
            Hud.Log("Time stopped");
        }

        static void Sweep()
        {
            var mine = Play.Me && S.StopMe.V ? Play.Me : null;
            foreach (var o in Game.Things)
            {
                if (!Game.Loose(o) || held.ContainsKey(o) || free.Contains(o)) continue;
                if (S.StopNew.V && !known.Contains(o)) continue;
                if (mine && (o.transform.root == mine.transform.root || Hands.Of(mine).Any(l => l.GripBehaviour.CurrentlyHolding == o))) continue;
                held[o] = new Held0 { V = o.rigidbody.velocity, W = o.rigidbody.angularVelocity };
                FreezeStackController.RequestFreeze(o.rigidbody);
            }
        }

        static void Go()
        {
            Stopped = false;
            foreach (var k in held)
            {
                if (!k.Key || !k.Key.rigidbody) continue;
                FreezeStackController.RequestUnfreeze(k.Key.rigidbody);
                if (k.Key.rigidbody.bodyType != RigidbodyType2D.Dynamic) continue;
                k.Key.rigidbody.velocity = k.Value.V;
                k.Key.rigidbody.angularVelocity = k.Value.W;
            }
            held.Clear();
            foreach (var s in fx) if (s) s.Play(false);
            fx.Clear();
            Hud.Log("Time moves again");
        }

        // Pushing something while time stands still makes it fly off once time moves again.
        public static void Push(PhysicalBehaviour p, Vector2 v)
        {
            if (Stopped && held.TryGetValue(p, out var h)) { h.V += v; held[p] = h; }
            else p.rigidbody.velocity += v;
        }
    }

    public static class Tape
    {
        struct Body { public PhysicalBehaviour P; public Vector3 At; public float Rot, W, Temp, Burn; public Vector2 V; public bool Fire; }
        struct Limb { public LimbBehaviour L; public float Hp, Numb, Bleed, Inner, Flow, Blood, Heat; public int Marks; public byte Holes; public bool Broken, Pump, Lungs, Zombie, Joined; }
        struct Mind { public PersonBehaviour P; public float C, S, Pain, A, O; public bool Dead, Hurt; }
        class Frame { public float T; public readonly List<Body> B = new List<Body>(); public readonly List<Limb> L = new List<Limb>(); public readonly List<Mind> M = new List<Mind>(); }

        const float Gap = 0.04f;
        static readonly List<Frame> tape = new List<Frame>();
        static readonly Stack<Frame> spare = new Stack<Frame>();
        static Frame saved;
        public static bool Playing;
        static float clock, head;
        public static float Length => tape.Count * Gap;
        public static float Left => Playing ? Mathf.Max(0, head - (tape.Count > 0 ? tape[0].T : head)) : Length;

        public static void Reset() { tape.Clear(); spare.Clear(); saved = null; Playing = false; clock = 0; }

        public static void Fixed()
        {
            if (Playing || !S.Rew.V) return;
            clock += Time.fixedDeltaTime;
            if (tape.Count > 0 && clock - tape[tape.Count - 1].T < Gap - 0.001f) return;
            tape.Add(Shoot(spare.Count > 0 ? spare.Pop() : new Frame()));
            while (tape.Count > 1 && clock - tape[0].T > S.RewLen.V) { spare.Push(tape[0]); tape.RemoveAt(0); }
        }

        static Frame Shoot(Frame f)
        {
            f.T = clock;
            f.B.Clear(); f.L.Clear(); f.M.Clear();
            foreach (var p in Game.Things)
            {
                if (!p || p.isDisintegrated || !p.rigidbody || p.rigidbody.bodyType == RigidbodyType2D.Static && !Clock.Held(p)) continue;
                var r = p.rigidbody;
                f.B.Add(new Body { P = p, At = p.transform.position, Rot = p.transform.eulerAngles.z, V = r.velocity, W = r.angularVelocity, Temp = p.Temperature, Burn = p.BurnProgress, Fire = p.OnFire });
            }
            if (!S.RewHp.V) return f;
            foreach (var p in Game.People)
            {
                if (!p) continue;
                f.M.Add(new Mind { P = p, C = p.Consciousness, S = p.ShockLevel, Pain = p.PainLevel, A = p.AdrenalineLevel, O = p.OxygenLevel, Dead = p.Braindead, Hurt = p.BrainDamaged });
                foreach (var l in p.Limbs)
                {
                    if (!l.Alive()) continue;
                    var c = l.CirculationBehaviour;
                    f.L.Add(new Limb { L = l, Hp = l.Health, Numb = l.Numbness, Bleed = c.BleedingRate, Inner = c.InternalBleedingIntensity, Flow = c.BloodFlow, Blood = c.GetAmount(l.GetOriginalBloodType()), Heat = l.InternalTemperature, Marks = l.SkinMaterialHandler.currentDamagePointCount, Holes = c.BleedingPointCount, Broken = l.Broken, Pump = c.IsPump, Lungs = l.LungsPunctured, Zombie = l.IsZombie, Joined = l.HasJoint });
                }
            }
            return f;
        }

        public static void Tick()
        {
            bool want = S.Rew.On && !Menu.Busy;
            if (want && !Playing && tape.Count > 1) { Playing = true; head = clock; }
            if (!Playing) return;
            if (want)
            {
                head -= Time.unscaledDeltaTime * S.RewSpd.V / 100;
                while (tape.Count > 1 && tape[tape.Count - 1].T > head) { spare.Push(tape[tape.Count - 1]); tape.RemoveAt(tape.Count - 1); }
                Put(tape[tape.Count - 1], false);
                return;
            }
            Playing = false;
            var end = tape[tape.Count - 1];
            clock = end.T;
            Finish(end);
            if (S.RewStop.V && !Game.G.Paused) Game.G.TogglePaused();
        }

        static void Finish(Frame f)
        {
            foreach (var m in f.M)
                if (m.P && Parts.Broken(m.P))
                    Parts.Fix(m.P, new HashSet<LimbBehaviour>(f.L.Where(l => l.L && l.L.Person == m.P && (l.Joined || !l.L.HasJoint)).Select(l => l.L)));
            Put(f, true);
            Medical(f);
            if (S.RewDel.V)
            {
                var then = new HashSet<Transform>(f.B.Where(b => b.P).Select(b => b.P.transform.root));
                var kill = new HashSet<Transform>();
                foreach (var p in Game.Things)
                    if (p && p.Deletable && p.rigidbody && p.rigidbody.bodyType == RigidbodyType2D.Dynamic && !p.transform.root.CompareTag("World") && !p.GetComponentInParent<MapConfig>() && !then.Contains(p.transform.root)) kill.Add(p.transform.root);
                foreach (var t in kill) Object.Destroy(t.gameObject);
            }
            Physics2D.SyncTransforms();
        }

        static void Put(Frame f, bool go)
        {
            foreach (var b in f.B)
            {
                if (!b.P || !b.P.rigidbody || b.P.isDisintegrated) continue;
                b.P.transform.SetPositionAndRotation(b.At, Quaternion.Euler(0, 0, b.Rot));
                var r = b.P.rigidbody;
                r.position = b.At; r.rotation = b.Rot;
                if (r.bodyType == RigidbodyType2D.Static) continue;
                r.velocity = go ? b.V : Vector2.zero;
                r.angularVelocity = go ? b.W : 0;
                if (!go) continue;
                b.P.Temperature = b.Temp;
                b.P.BurnProgress = b.Burn;
                if (b.P.OnFire && !b.Fire) b.P.Extinguish();
                else if (!b.P.OnFire && b.Fire) b.P.Ignite(true);
            }
        }

        static void Medical(Frame f)
        {
            foreach (var s in f.L)
            {
                var l = s.L;
                if (!l.Alive()) continue;
                var c = l.CirculationBehaviour;
                l.Health = s.Hp; l.Numbness = s.Numb; l.InternalTemperature = s.Heat; l.LungsPunctured = s.Lungs; l.IsZombie = s.Zombie;
                if (l.Broken && !s.Broken) l.HealBone();
                if (c.BleedingPointCount > s.Holes) c.HealBleeding();
                c.BleedingRate = s.Bleed; c.InternalBleedingIntensity = s.Inner; c.BloodFlow = s.Flow; c.IsPump = s.Pump;
                var b = l.GetOriginalBloodType();
                c.AddLiquid(b, Mathf.Max(0, s.Blood - c.GetAmount(b)));
                var k = l.SkinMaterialHandler;
                if (k.currentDamagePointCount <= s.Marks) continue;
                for (int i = s.Marks; i < k.damagePoints.Length; i++) k.damagePoints[i] = DamagePoint.None;
                k.currentDamagePointCount = s.Marks;
                k.Sync();
            }
            foreach (var m in f.M)
            {
                var p = m.P;
                if (!p) continue;
                p.Consciousness = m.C; p.ShockLevel = m.S; p.PainLevel = m.Pain; p.AdrenalineLevel = m.A; p.OxygenLevel = m.O; p.Braindead = m.Dead; p.BrainDamaged = m.Hurt;
            }
        }

        public static void Mark() { saved = Shoot(new Frame()); Hud.Log("Saved this moment"); }

        public static void Back()
        {
            if (saved == null) { Hud.Log("Save a moment first"); return; }
            Finish(saved);
            Hud.Log("Back to the saved moment");
        }
    }
}
