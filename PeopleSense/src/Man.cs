using System.Collections.Generic;
using System.Linq;
using HarmonyLib;
using UnityEngine;

namespace PeopleSense
{
    public static class Man
    {
        static readonly Dictionary<PersonBehaviour, float> died = new Dictionary<PersonBehaviour, float>();
        static readonly Dictionary<LimbBehaviour, float> strength = new Dictionary<LimbBehaviour, float>();
        static readonly Dictionary<LimbBehaviour, Color> skin = new Dictionary<LimbBehaviour, Color>();
        static readonly Dictionary<PersonBehaviour, Color32> blood = new Dictionary<PersonBehaviour, Color32>();
        static Color? oldBlood;
        static float next;
        static bool actWas;

        public static void Reset() { died.Clear(); strength.Clear(); skin.Clear(); blood.Clear(); next = 0; Parts.Reset(); }

        public static bool For(PersonBehaviour p) => S.Who.V == 0 || Game.Picked.Contains(p) == (S.Who.V == 1);
        public static bool Safe(PersonBehaviour p) => S.God.On && For(p) || S.PlayGod.V && Play.Me != null && p == Play.Me;
        public static bool Tough(PersonBehaviour p) => Safe(p) || S.Bones.On && For(p);

        public static void Tick()
        {
            bool act = S.ActK.On && !Menu.Mouse;
            if (act && !actWas) { var p = Game.Near(Game.Mouse, 1.5f); if (p) Act(S.ActL.Sel, new List<PersonBehaviour> { p }); }
            actWas = act;

            if (Time.time < next && next - Time.time < 1) return;
            next = Time.time + 0.1f;
            foreach (var p in Game.People) if (p) Keep(p);
            Paint();
        }

        static void Keep(PersonBehaviour p)
        {
            bool mine = For(p), safe = Safe(p), alive = p.IsAlive();
            Parts.Learn(p);
            if (alive) died.Remove(p);
            else if (!died.ContainsKey(p)) died[p] = Time.time;
            else if (Time.time - died[p] >= S.AutoT.V && S.Auto.On && mine) { died[p] = Time.time; if (Revive(p)) return; }
            if (!alive && S.ADead.V && Time.time - died[p] >= S.ADeadT.V && p != Play.Me) { Object.Destroy(p.transform.root.gameObject); return; }

            if (safe && alive || S.Calm.On && mine && alive)
            {
                p.PainLevel = p.ShockLevel = p.SeizureTime = 0;
                p.Consciousness = 1;
                p.BrainDamaged = false;
            }
            if (safe && alive) p.OxygenLevel = 1;
            foreach (var l in p.Limbs)
            {
                if (!l.Alive()) continue;
                bool on = l.NodeBehaviour.IsConnectedToRoot, cool = safe || S.Cool.On && mine;
                if (safe && on && alive)
                {
                    if (l.Health < l.InitialHealth) l.Health = l.InitialHealth;
                    if (l.Broken) l.HealBone();
                    l.LungsPunctured = false;
                    l.Numbness = 0;
                }
                if (on && (safe && alive || S.Blood.On && mine))
                {
                    var c = l.CirculationBehaviour;
                    if (c.BleedingRate > 0 || c.InternalBleedingIntensity > 0) c.HealBleeding();
                    var b = l.GetOriginalBloodType();
                    float have = c.GetAmount(b);
                    if (have < 0.98f) c.AddLiquid(b, 1 - have);
                    if (alive) { c.IsPump = c.WasInitiallyPumping; if (c.BloodFlow < 0.9f) c.BloodFlow = 1; }
                }
                if (cool)
                {
                    var f = l.PhysicalBehaviour;
                    if (f.OnFire) f.Extinguish();
                    if (f.BurnProgress > 0) f.BurnProgress = 0;
                    if (f.Charge > 0) f.Charge = 0;
                    if (Mathf.Abs(f.Temperature - l.BodyTemperature) > 8) f.Temperature = l.BodyTemperature;
                    if (Mathf.Abs(l.InternalTemperature - l.BodyTemperature) > 3) l.InternalTemperature = l.BodyTemperature;
                }
                bool str = S.Str.On && mine;
                if (str)
                {
                    if (!strength.ContainsKey(l)) strength[l] = l.BaseStrength;
                    l.BaseStrength = strength[l] * S.StrV.V;
                }
                else if (strength.TryGetValue(l, out var s)) { l.BaseStrength = s; strength.Remove(l); }
            }
        }

        static void Paint()
        {
            bool on = S.Tint.V || S.Rainbow.V;
            if (on)
                foreach (var p in Game.People)
                {
                    if (!p) continue;
                    Color c = S.Rainbow.V ? Color.HSVToRGB(Mathf.Repeat(Time.unscaledTime * 0.15f + p.GetInstanceID() * 0.13f, 1), 0.65f, 1) : S.TintC.C;
                    foreach (var l in p.Limbs)
                    {
                        if (!l.Alive()) continue;
                        if (!skin.ContainsKey(l)) skin[l] = l.PhysicalBehaviour.spriteRenderer.color;
                        l.Color = c;
                    }
                }
            else if (skin.Count > 0)
            {
                foreach (var k in skin) if (k.Key) k.Key.Color = k.Value;
                skin.Clear();
            }

            var human = Liquid.GetLiquid("BLOOD");
            if (S.BloodCol.V)
            {
                if (oldBlood == null) oldBlood = human.Color;
                human.Color = S.BloodC.WithA(1);
                Color32 c = S.BloodC.C;
                foreach (var p in Game.People)
                {
                    if (!p || blood.TryGetValue(p, out var had) && had.r == c.r && had.g == c.g && had.b == c.b) continue;
                    blood[p] = c;
                    p.SetBloodColour(c.r, c.g, c.b);
                }
            }
            else if (oldBlood != null)
            {
                Color32 c = oldBlood.Value;
                human.Color = oldBlood.Value;
                foreach (var p in blood.Keys) if (p) p.SetBloodColour(c.r, c.g, c.b);
                oldBlood = null;
                blood.Clear();
            }
        }

        public static void Heal(LimbBehaviour l)
        {
            if (!l.Alive()) return;
            var c = l.CirculationBehaviour; var f = l.PhysicalBehaviour; var p = l.Person;
            if (l.HasBrain) { p.Braindead = p.BrainDamaged = false; p.BrainDamagedTime = p.SeizureTime = 0; }
            l.HealBone();
            l.Health = l.InitialHealth;
            l.Numbness = 0;
            l.LungsPunctured = false;
            l.BruiseCount = 0;
            c.HealBleeding();
            c.GunshotWoundCount = c.StabWoundCount = 0;
            c.IsPump = c.WasInitiallyPumping;
            c.BloodFlow = 1;
            var b = l.GetOriginalBloodType();
            c.AddLiquid(b, Mathf.Max(0, 1 - c.GetAmount(b)));
            f.Extinguish();
            f.BurnProgress = 0;
            f.Charge = 0;
            f.Temperature = l.InternalTemperature = l.BodyTemperature;
            l.SkinMaterialHandler.ClearAllDamage();
            if (l.NodeBehaviour.IsConnectedToRoot) { p.PainLevel = p.ShockLevel = 0; p.Consciousness = p.OxygenLevel = 1; }
        }

        public static bool Revive(PersonBehaviour p)
        {
            Parts.Fix(p);
            foreach (var l in p.Limbs) if (l) l.NodeBehaviour.ResetValue();
            foreach (var l in p.Limbs) if (l) l.NodeBehaviour.RootPropagation();
            foreach (var l in p.Limbs) Heal(l);
            return p.IsAlive();
        }

        static List<PersonBehaviour> Targets()
        {
            switch (S.To.V)
            {
                case 1: return SelectionController.Main.SelectedObjects.Where(o => o).Select(o => o.GetComponentInParent<PersonBehaviour>()).Where(p => p).Distinct().ToList();
                case 2: var one = Game.Near(Game.Mouse, 3); return one ? new List<PersonBehaviour> { one } : new List<PersonBehaviour>();
                case 3: return Game.Picked.ToList();
                default: return Game.People.Where(p => p).ToList();
            }
        }

        public static void Act() => Act(S.ActL.Sel, Targets());

        public static void Act(int what, List<PersonBehaviour> who)
        {
            if (who.Count == 0) { Hud.Log("Nobody to do that to"); return; }
            string name = S.Acts[what];
            int ok = 0;
            foreach (var p in who) if (Do(name, p)) ok++;
            Hud.Log(name + ": " + ok + (ok == 1 ? " person" : " people") + (ok < who.Count ? ", " + (who.Count - ok) + " couldn't" : ""));
        }

        static bool Do(string what, PersonBehaviour p)
        {
            var limbs = p.Limbs.Where(l => l.Alive()).ToArray();
            if (limbs.Length == 0 && what != "Delete") return false;
            var head = limbs.FirstOrDefault(l => l.HasBrain);
            void Pose(int i) { p.DesiredWalkingDirection = 0; p.OverridePoseIndex = i; }
            switch (what)
            {
                case "Heal": foreach (var l in limbs) Heal(l); return true;
                case "Put back together and revive": return Revive(p);
                case "Make immortal":
                    if (limbs[0].IsAndroid) return false;
                    foreach (var l in limbs) { Heal(l); Liquid.GetLiquid(ImmortalitySerum.ID).OnEnterLimb(l); }
                    return true;
                case "Kill":
                    if (Safe(p)) return false;
                    foreach (var l in limbs) { l.Health = 0; l.CirculationBehaviour.IsPump = false; }
                    if (head) p.Braindead = true;
                    return true;
                case "Knock out": p.Consciousness = 0; p.ShockLevel = 1; return true;
                case "Break every bone": if (Tough(p)) return false; foreach (var l in limbs) l.BreakBone(); return true;
                case "Rip apart": if (Tough(p)) return false; foreach (var l in limbs) l.Slice(); return true;
                case "Blow up head": if (!head || Tough(p)) return false; head.Crush(); return true;
                case "Turn into zombie":
                    if (limbs[0].IsAndroid) return false;
                    foreach (var l in limbs) Liquid.GetLiquid("REANIMATION AGENT").OnEnterLimb(l);
                    return true;
                case "Set on fire": foreach (var l in limbs) l.PhysicalBehaviour.Ignite(true); return true;
                case "Put out fire": foreach (var l in limbs) { l.PhysicalBehaviour.Extinguish(); l.PhysicalBehaviour.Temperature = l.BodyTemperature; } return true;
                case "Freeze in place": foreach (var l in limbs) Things.Freeze(l.PhysicalBehaviour); return true;
                case "Unfreeze": foreach (var l in limbs) Things.Unfreeze(l.PhysicalBehaviour); return true;
                case "Turn to ice": foreach (var l in limbs) l.PhysicalBehaviour.Temperature = l.InternalTemperature = -100; return true;
                case "Electrocute": foreach (var l in limbs) l.PhysicalBehaviour.Charge += 60; return true;
                case "Drain the blood": foreach (var l in limbs) l.CirculationBehaviour.Drain(1); return true;
                case "Seizure": p.SeizureTime = 10; return p.IsAlive();
                case "Walk": Pose(6); return p.IsAlive();
                case "Sit": Pose(7); return p.IsAlive();
                case "Cower": Pose(1); return p.IsAlive();
                case "Lie flat": Pose(8); return p.IsAlive();
                case "Stand normally": Pose(-1); return p.IsAlive();
                case "Drop what they hold": foreach (var l in limbs) if (l.GripBehaviour) l.GripBehaviour.DropObject(); return true;
                case "Use what they hold": return Hands.Use(p);
                case "Launch into the air": foreach (var l in limbs) l.PhysicalBehaviour.rigidbody.velocity += new Vector2(Random.Range(-4f, 4f), 40); return true;
                case "Bring to cursor":
                    Vector3 by = (Vector3)Game.Mouse - Game.Part(p, LimbBehaviour.BodyPart.Torso).transform.position;
                    by.z = 0;
                    foreach (var l in limbs) { l.transform.position += by; l.PhysicalBehaviour.rigidbody.velocity = Vector2.zero; }
                    return true;
                case "Make weightless": foreach (var l in limbs) if (!l.PhysicalBehaviour.IsWeightless) l.PhysicalBehaviour.MakeWeightless(); return true;
                case "Normal weight": foreach (var l in limbs) if (l.PhysicalBehaviour.IsWeightless) l.PhysicalBehaviour.MakeWeightful(); return true;
                case "Paint": foreach (var l in limbs) l.Color = S.PaintC.C; return true;
                default: Object.Destroy(p.transform.root.gameObject); return true;
            }
        }

        public static void Pick()
        {
            foreach (var o in SelectionController.Main.SelectedObjects)
            {
                var p = o ? o.GetComponentInParent<PersonBehaviour>() : null;
                if (p) Game.Picked.Add(p);
            }
            Hud.Log(Game.Picked.Count + " picked");
        }
    }

    public static class Hands
    {
        static readonly System.Action<GripBehaviour, PhysicalBehaviour, Vector2> attach = AccessTools.MethodDelegate<System.Action<GripBehaviour, PhysicalBehaviour, Vector2>>(AccessTools.Method(typeof(GripBehaviour), "Attach"));
        static readonly System.Action<GripBehaviour> grab = AccessTools.MethodDelegate<System.Action<GripBehaviour>>(AccessTools.Method(typeof(GripBehaviour), "PickUpNearestObject"));

        public static IEnumerable<LimbBehaviour> Of(PersonBehaviour p) => p.Limbs.Where(l => l.On() && l.GripBehaviour);
        public static bool Holding(PersonBehaviour p) => Of(p).Any(l => l.GripBehaviour.CurrentlyHolding);

        public static bool Use(PersonBehaviour p)
        {
            bool any = false;
            foreach (var l in Of(p))
            {
                var o = l.GripBehaviour.CurrentlyHolding;
                if (!o) continue;
                o.BroadcastMessage("Use", new ActivationPropagation(true, 0, o.gameObject), SendMessageOptions.DontRequireReceiver);
                any = true;
            }
            return any;
        }

        public static void Keep(PersonBehaviour p)
        {
            foreach (var l in Of(p))
            {
                var o = l.GripBehaviour.CurrentlyHolding;
                if (!o) continue;
                var a = new ActivationPropagation(true, 0);
                Utils.Activations.SendContinuous(a, o);
                o.BroadcastMessage("UseContinuous", a, SendMessageOptions.DontRequireReceiver);
            }
        }

        public static void Toggle(PersonBehaviour p)
        {
            bool had = Holding(p);
            foreach (var l in Of(p)) if (had) l.GripBehaviour.DropObject(); else grab(l.GripBehaviour);
        }

        public static bool Give(PersonBehaviour p, GameObject item)
        {
            var hand = Of(p).FirstOrDefault(l => !l.GripBehaviour.CurrentlyHolding);
            var gun = item.GetComponentInChildren<FirearmBehaviour>();
            var o = gun && gun.Phys ? gun.Phys : item.GetComponentsInChildren<PhysicalBehaviour>().OrderByDescending(q => q.HoldingPositions.Length).FirstOrDefault();
            if (!hand || !o) return false;
            Vector2 along = -hand.transform.up;
            float sign = Mathf.Sign(o.transform.lossyScale.x);
            float turn = Mathf.Atan2(along.y * sign, along.x * sign) * Mathf.Rad2Deg - o.transform.eulerAngles.z;
            item.transform.RotateAround(o.transform.position, Vector3.forward, turn);
            Vector2 at = hand.transform.TransformPoint(hand.GripBehaviour.GripPosition);
            var hold = o.HoldingPositions.Length > 0 ? (Vector2)o.HoldingPositions[0] : Vector2.zero;
            item.transform.position += (Vector3)(at - (Vector2)o.transform.TransformPoint(hold));
            attach(hand.GripBehaviour, o, hold);
            return true;
        }

        static float Rate(Rigidbody2D r, float to) => Mathf.Clamp(Mathf.DeltaAngle(r.rotation, to) * 14, -900, 900);

        // Setting the spin alone lets the joints and the gun's weight pull the arm back down, so each piece also gets the speed it has when it swings around its joint.
        // Returns the momentum that put in.
        static Vector2 Swing(Rigidbody2D r, Vector2 pivot, Vector2 pivotVel, float spin)
        {
            Vector2 d = r.worldCenterOfMass - pivot, v = pivotVel + new Vector2(-d.y, d.x) * spin * Mathf.Deg2Rad, put = (v - r.velocity) * r.mass;
            r.angularVelocity = spin;
            r.velocity = v - Physics2D.gravity * r.gravityScale * Time.fixedDeltaTime;
            return put;
        }

        static void Limp(HingeJoint2D j)
        {
            var m = j.motor;
            m.maxMotorTorque = 0;
            j.motor = m;
        }

        // Arms hang along their own "down", so pointing one means turning its up away from the target.
        public static float Aim(PersonBehaviour p, Vector2 at)
        {
            float worst = 0;
            Vector2 put = Vector2.zero;
            foreach (var l in p.Limbs)
            {
                if (!l.On() || !l.GripBehaviour || !l.HasJoint || !l.Joint.connectedBody) continue;
                var rb = l.PhysicalBehaviour.rigidbody;
                var upper = l.Joint.connectedBody;
                if (!upper.TryGetComponent(out LimbBehaviour arm) || !arm.HasJoint || !arm.Joint.connectedBody) continue;
                Vector2 shoulder = arm.transform.TransformPoint(arm.Joint.anchor), elbow = l.transform.TransformPoint(l.Joint.anchor), dir = at - shoulder;
                float to = Mathf.Atan2(-dir.y, -dir.x) * Mathf.Rad2Deg - 90;
                var held = l.GripBehaviour.CurrentlyHolding;
                if (held && held.TryGetComponent(out FirearmBehaviour gun))
                {
                    float off = Vector2.SignedAngle(gun.BarrelDirection, at - (Vector2)held.transform.position);
                    worst = Mathf.Max(worst, Mathf.Abs(off));
                    to = rb.rotation + off;
                }
                Limp(arm.Joint);
                Limp(l.Joint);
                Vector2 vs = arm.Joint.connectedBody.velocity, d = elbow - shoulder;
                float w1 = Rate(upper, to), w2 = Rate(rb, to);
                Vector2 ve = vs + new Vector2(-d.y, d.x) * w1 * Mathf.Deg2Rad;
                put += Swing(upper, shoulder, vs, w1) + Swing(rb, elbow, ve, w2);
                if (held) put += Swing(held.rigidbody, elbow, ve, w2);
            }
            // The rest of the body takes the opposite push, or moving the arms would make people fly off.
            var rest = p.Limbs.Where(l => l.On() && l.RoughClassification != LimbBehaviour.BodyPart.Arms).Select(l => l.PhysicalBehaviour.rigidbody).ToArray();
            float mass = rest.Sum(r => r.mass);
            foreach (var r in rest) r.velocity -= put / mass;
            return worst;
        }

        public static void Upright(PersonBehaviour p, float k)
        {
            foreach (var l in p.Limbs)
                if (l.On() && l.RoughClassification != LimbBehaviour.BodyPart.Arms && l.RoughClassification != LimbBehaviour.BodyPart.Legs)
                {
                    var r = l.PhysicalBehaviour.rigidbody;
                    r.angularVelocity = Mathf.Lerp(r.angularVelocity, Mathf.Clamp(Mathf.DeltaAngle(r.rotation, 0) * 8, -500, 500), k);
                }
        }
    }

    public static class Army
    {
        class Soldier { public PersonBehaviour P; public int Team; public float Next; }
        static readonly List<Soldier> all = new List<Soldier>();
        public static void Reset() => all.Clear();
        public static int Count => all.Count;
        public static void Add(PersonBehaviour p, int team) => all.Add(new Soldier { P = p, Team = team, Next = Time.time + Random.Range(0.8f, 1.6f) });

        public static void Fixed()
        {
            if (all.Count == 0) return;
            all.RemoveAll(s => !s.P || !s.P.IsAlive());
            foreach (var s in all)
            {
                if (Clock.Held(s.P)) continue;
                var me = Game.Part(s.P, LimbBehaviour.BodyPart.Torso);
                Soldier foe = null; float best = 1e9f;
                foreach (var o in all)
                {
                    if (o.Team == s.Team) continue;
                    float d = (o.P.Limbs[0].transform.position - me.transform.position).sqrMagnitude;
                    if (d < best) { best = d; foe = o; }
                }
                if (foe == null || s.P.Consciousness < 0.6f) continue;
                Hands.Upright(s.P, 0.15f);
                float off = Hands.Aim(s.P, Game.Part(foe.P, LimbBehaviour.BodyPart.Torso).transform.position);
                if (Time.time < s.Next || off > 6) continue;
                s.Next = Time.time + Random.Range(0.25f, 0.8f);
                Hands.Use(s.P);
            }
        }
    }
}
