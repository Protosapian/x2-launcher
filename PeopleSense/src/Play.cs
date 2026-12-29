using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace PeopleSense
{
    public static class Play
    {
        public static PersonBehaviour Me;
        static bool was, jump, sat, fired;
        static float side, up, face, punchT;
        static PhysicalBehaviour follow;

        public static bool Active => Me && Me.IsAlive();
        public static Vector2 Eyes => Game.Part(Me, LimbBehaviour.BodyPart.Head).transform.position;

        public static void Reset() { Me = null; follow = null; was = false; S.Play.B.Toggled = false; }

        public static void Toggle()
        {
            if (Me) { S.Play.B.Toggled = false; return; }
            S.Play.B.Toggled = true;
            Take(Game.Near(Game.Cam.transform.position, 200));
        }

        static void Take(PersonBehaviour p)
        {
            was = true;
            if (!p) { Hud.Log("No person close enough"); S.Play.B.Toggled = false; was = false; return; }
            Me = p;
            sat = false;
            Me.OverridePoseIndex = -1;
            face = Mathf.Sign(Me.transform.lossyScale.x);
            if (Me.IsAlive()) Hud.Log("Playing as " + Name(p));
            else Hud.Log("They're dead, bring them back first");
        }

        public static string Name(PersonBehaviour p) => p.transform.root.name.Replace("(Clone)", "");

        static void Drop()
        {
            if (follow) Game.G.CameraControlBehaviour.CurrentlyFollowing.Remove(follow);
            if (Me) { Me.DesiredWalkingDirection = 0; if (sat) Me.OverridePoseIndex = -1; }
            Me = null; follow = null; was = false;
        }

        public static void Tick()
        {
            bool on = S.Play.V && S.Play.B.Toggled || S.Play.V && S.Play.B.Mode != BindMode.Toggle && S.Play.On;
            if (on && !was) Take(Game.Near(Game.Mouse, 3));
            else if (!on && was || was && !Me) { Drop(); S.Play.B.Toggled = false; }
            if (!Me) return;

            var torso = Game.Part(Me, LimbBehaviour.BodyPart.Torso);
            if (follow != torso?.PhysicalBehaviour || !S.PlayCam.V)
            {
                if (follow) Game.G.CameraControlBehaviour.CurrentlyFollowing.Remove(follow);
                follow = null;
            }
            if (S.PlayCam.V && torso)
            {
                follow = torso.PhysicalBehaviour;
                var list = Game.G.CameraControlBehaviour.CurrentlyFollowing;
                if (!list.Contains(follow)) list.Add(follow);
            }

            side = up = 0;
            if (Menu.Busy || !Active || Game.G.GetPausedMenu()) return;
            side = (In.Key(KeyCode.D) ? 1 : 0) - (In.Key(KeyCode.A) ? 1 : 0);
            up = (In.Key(KeyCode.W) || In.Key(KeyCode.Space) ? 1 : 0) - (In.Key(KeyCode.S) ? 1 : 0);
            jump |= In.KeyDown(KeyCode.Space) || In.KeyDown(KeyCode.W);
            if (In.KeyDown(KeyCode.E)) Hands.Toggle(Me);

            bool sit = In.Key(KeyCode.S) && !S.PlayFly.On;
            if (sit != sat) { Me.OverridePoseIndex = sit ? 7 : -1; sat = sit; }

            bool fire = In.Down && !Menu.Mouse && !Game.G.UILock;
            if (fire && !fired) { if (!Hands.Use(Me)) Punch(); }
            else if (fire) Hands.Keep(Me);
            fired = fire;
        }

        static void Punch()
        {
            punchT = Time.time;
            Vector2 at = Game.Part(Me, LimbBehaviour.BodyPart.Torso).transform.position, dir = (Game.Mouse - at).normalized;
            var root = Me.transform.root;
            foreach (var h in Hands.Of(Me)) h.PhysicalBehaviour.rigidbody.velocity += dir * 25;
            foreach (var o in Game.Things.ToArray())
            {
                if (!Game.Loose(o) && !Clock.Held(o) || o.transform.root == root) continue;
                Vector2 c = o.GetClosestPointTo(at + dir);
                if (Vector2.Distance(c, at + dir) > 0.9f) continue;
                float k = S.PlayJmp.V;
                Clock.Push(o, dir * k * 1.6f + Vector2.up * k * 0.4f);
                if (Game.Is(o, out var l)) { l.SkinMaterialHandler.AddDamagePoint(DamageType.Blunt, c, 25); l.Damage(k * 1.5f); }
                else o.BroadcastMessage("Break", dir * k, SendMessageOptions.DontRequireReceiver);
            }
            CameraShakeBehaviour.main.Shake(3, at);
        }

        public static void Fixed()
        {
            if (!Active) { jump = false; return; }
            bool fly = S.PlayFly.On, floor = Me.IsTouchingFloor, awake = Me.Consciousness > 0.5f;
            float spd = S.PlaySpd.V;
            if (awake)
            {
                if (S.PlayAim.V)
                {
                    float want = Game.Mouse.x >= Game.Part(Me, LimbBehaviour.BodyPart.Torso).transform.position.x ? 1 : -1;
                    if (want != Mathf.Sign(face)) Flip(want);
                }
                Me.DesiredWalkingDirection = side == 0 || fly ? 0 : side * Mathf.Sign(face) * 4;
                foreach (var l in Me.Limbs)
                {
                    if (!l.On()) continue;
                    var r = l.PhysicalBehaviour.rigidbody;
                    var v = r.velocity;
                    if (fly) v = Vector2.Lerp(v, new Vector2(side, up) * spd * 2, 0.2f) - Physics2D.gravity * r.gravityScale * Time.fixedDeltaTime;
                    else
                    {
                        if (side != 0) v.x = Mathf.Lerp(v.x, side * spd, floor ? 0.3f : 0.08f);
                        else if (floor) v.x = Mathf.Lerp(v.x, 0, 0.12f);
                        if (jump && (floor || S.PlayAir.V)) v.y = S.PlayJmp.V;
                    }
                    r.velocity = v;
                }
                if (!sat) Hands.Upright(Me, 0.25f);
                if (S.PlayAim.V && Time.time - punchT > 0.15f && !Menu.Mouse) Hands.Aim(Me, Game.Mouse);
            }
            // The game writes the longest ragdoll flight to the player's Steam stats.
            Game.AirTime(Me) = 0;
            jump = false;
        }

        static void Flip(float to)
        {
            face = to;
            Vector3 mid = Game.Part(Me, LimbBehaviour.BodyPart.Torso).transform.position;
            var roots = new HashSet<Transform> { Me.transform.root };
            foreach (var h in Hands.Of(Me)) if (h.GripBehaviour.CurrentlyHolding) roots.Add(h.GripBehaviour.CurrentlyHolding.transform.root);
            var vel = roots.SelectMany(r => r.GetComponentsInChildren<Rigidbody2D>()).Select(r => (r, r.velocity)).ToArray();
            foreach (var r in roots) r.gameObject.BroadcastMessage("OnPreFlip", mid, SendMessageOptions.DontRequireReceiver);
            var o = new GameObject();
            o.transform.position = mid;
            foreach (var r in roots) r.SetParent(o.transform);
            o.transform.localScale = new Vector3(-1, 1, 1);
            foreach (var r in roots) r.SetParent(null, true);
            foreach (var r in roots) r.gameObject.BroadcastMessage("OnFlip", mid, SendMessageOptions.DontRequireReceiver);
            Object.Destroy(o);
            Physics2D.SyncTransforms();
            foreach (var (r, v) in vel) r.velocity = v;
        }
    }
}
