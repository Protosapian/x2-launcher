using System.Collections.Generic;
using System.Linq;
using HarmonyLib;
using UnityEngine;

namespace PeopleSense
{
    // Remembers how a person was joined together, so torn off and blown up limbs can be put back.
    public static class Parts
    {
        class Plan
        {
            public LimbBehaviour L, To;
            public Vector2 Anchor, Other;
            public float Min, Max, Tough, Regen;
            public bool Limits;
            public ConnectedNodeBehaviour[] Nodes;
            public CirculationBehaviour Source;
            public Renderer[] Shown;
            public Collider2D[] Solid;
        }

        static readonly Dictionary<PersonBehaviour, List<Plan>> plans = new Dictionary<PersonBehaviour, List<Plan>>();
        static readonly AccessTools.FieldRef<LimbBehaviour, GoreStringBehaviour> gore = AccessTools.FieldRefAccess<LimbBehaviour, GoreStringBehaviour>("goreString");

        public static void Reset() => plans.Clear();

        public static void Learn(PersonBehaviour p)
        {
            if (plans.ContainsKey(p)) return;
            foreach (var dead in plans.Keys.Where(k => !k).ToArray()) plans.Remove(dead);
            var list = new List<Plan>();
            foreach (var l in p.Limbs)
            {
                if (!l || !l.NodeBehaviour) continue;
                var n = new Plan
                {
                    L = l, Tough = l.BreakingThreshold, Regen = l.RegenerationSpeed, Nodes = l.NodeBehaviour.Connections.ToArray(), Source = l.CirculationBehaviour.Source,
                    Shown = l.GetComponentsInChildren<Renderer>().Where(r => r.enabled).ToArray(), Solid = l.GetComponentsInChildren<Collider2D>().Where(c => c.enabled).ToArray()
                };
                var j = l.Joint;
                if (l.HasJoint && j && j.connectedBody && j.connectedBody.TryGetComponent(out n.To))
                {
                    n.Anchor = j.anchor; n.Other = j.connectedAnchor; n.Limits = j.useLimits;
                    n.Min = l.OriginalJointLimits.x; n.Max = l.OriginalJointLimits.y;
                }
                list.Add(n);
            }
            plans[p] = list;
        }

        static bool Whole(Plan n) => !n.L.PhysicalBehaviour.isDisintegrated && (!n.To || n.L.HasJoint && n.L.Joint && (n.L.BreakingThreshold > 0 || n.Tough <= 0));

        public static bool Broken(PersonBehaviour p) => plans.TryGetValue(p, out var list) && list.Any(n => n.L && !Whole(n));

        public static int Fix(PersonBehaviour p, HashSet<LimbBehaviour> only = null)
        {
            if (!plans.TryGetValue(p, out var list)) return 0;
            int count = 0;
            foreach (var n in list)
            {
                if (!n.L || !n.L.PhysicalBehaviour.isDisintegrated || only != null && !only.Contains(n.L)) continue;
                Undust(p, n);
                count++;
            }
            var done = new HashSet<LimbBehaviour>(list.Where(n => n.L && !n.To).Select(n => n.L));
            var moved = new HashSet<LimbBehaviour>();
            for (bool more = true; more;)
            {
                more = false;
                foreach (var n in list)
                {
                    if (!n.L || !n.To || done.Contains(n.L) || !done.Contains(n.To)) continue;
                    done.Add(n.L);
                    more = true;
                    if (Whole(n) && moved.Contains(n.To)) { Follow(n, n.L.Joint.jointAngle); moved.Add(n.L); }
                    if (Whole(n) || n.L.PhysicalBehaviour.isDisintegrated || n.To.PhysicalBehaviour.isDisintegrated || only != null && !only.Contains(n.L)) continue;
                    Join(n);
                    moved.Add(n.L);
                    count++;
                }
            }
            return count;
        }

        static void Undust(PersonBehaviour p, Plan n)
        {
            var b = n.L.PhysicalBehaviour;
            b.isDisintegrated = false;
            n.L.HasJoint = false;
            n.L.BreakingThreshold = n.Tough;
            foreach (var r in n.Shown) if (r) r.enabled = true;
            foreach (var c in n.Solid) if (c) c.enabled = true;
            b.rigidbody.simulated = true;
            n.L.gameObject.SetActive(true);
            foreach (var g in n.L.DestroyWith) if (g) Object.Destroy(g);
            n.L.DestroyWith.Clear();
            n.L.CurrentlyShattered = 0;
            if (!Game.Things.Contains(b)) Game.Things.Add(b);
            Game.G.PhysicalObjectsInWorldByTransform[b.transform] = b;
            var count = p.GetComponentInParent<DisintegrationCounterBehaviour>();
            if (count) count.DisintegrationCount = Mathf.Max(0, count.DisintegrationCount - 1);
            foreach (var o in p.Limbs) if (o && o != n.L && o.Collider && n.L.Collider) Physics2D.IgnoreCollision(o.Collider, n.L.Collider);
        }

        static void Follow(Plan n, float angle)
        {
            var t = n.L.transform; var to = n.To.transform; var r = n.L.PhysicalBehaviour.rigidbody; var o = n.To.PhysicalBehaviour.rigidbody;
            t.rotation = Quaternion.Euler(0, 0, to.eulerAngles.z - angle);
            t.position += to.TransformPoint(n.Other) - t.TransformPoint(n.Anchor);
            r.rotation = t.eulerAngles.z;
            r.position = t.position;
            r.velocity = o.velocity;
            r.angularVelocity = o.angularVelocity;
            Physics2D.SyncTransforms();
        }

        static void Join(Plan n)
        {
            var l = n.L; var to = n.To;
            var a = l.PhysicalBehaviour.rigidbody; var b = to.PhysicalBehaviour.rigidbody;
            var g = gore(l);
            if (g) g.DestroyJoint();
            if (l.Joint) Object.Destroy(l.Joint);

            // A hinge takes the angle its two bodies have right now as its zero.
            Follow(n, 0);
            var j = l.gameObject.AddComponent<HingeJoint2D>();
            j.autoConfigureConnectedAnchor = false;
            j.connectedBody = b;
            j.anchor = n.Anchor;
            j.connectedAnchor = n.Other;
            j.enableCollision = false;
            j.limits = new JointAngleLimits2D { min = n.Min, max = n.Max };
            j.useLimits = n.Limits;
            j.breakForce = j.breakTorque = float.PositiveInfinity;

            l.Joint = j;
            l.HasJoint = true;
            l.IsDismembered = false;
            l.BreakingThreshold = n.Tough;
            l.RegenerationSpeed = n.Regen;
            l.SetupJoint();
            Link(l, to);
            var c = l.CirculationBehaviour;
            c.IsDisconnected = false;
            c.BleedingRate = to.CirculationBehaviour.BleedingRate = 0;
            c.Source = n.Source;
            l.SkinMaterialHandler.ClearAllDamage();
        }

        static void Link(LimbBehaviour a, LimbBehaviour b)
        {
            Node(a, b); Node(b, a);
            if (!a.ConnectedLimbs.Contains(b)) a.ConnectedLimbs.Add(b);
            if (!b.ConnectedLimbs.Contains(a)) b.ConnectedLimbs.Add(a);
        }

        static void Node(LimbBehaviour a, LimbBehaviour b)
        {
            var was = plans[a.Person].First(n => n.L == a).Nodes;
            for (int i = 0; i < was.Length; i++) if (was[i] == b.NodeBehaviour) a.NodeBehaviour.Connections[i] = was[i];
        }
    }
}
