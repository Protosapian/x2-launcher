using System.Collections.Generic;
using HarmonyLib;
using UnityEngine;

namespace RavenSense
{
    public class Part { public Transform T; public Vector3 C, Half; public float Mul, MinMul; public bool ByHeight; }

    public class Rec { public float T; public Vector3 At; public readonly Vector3[] Hits = new Vector3[4], Bones = new Vector3[15]; }

    public class Info
    {
        public Actor A;
        public Part Head, Body;
        public Transform[] Bones;
        public bool Visible, White, Prio, BodyOnly;
        public string Name;
        public readonly List<Rec> Past = new List<Rec>();
        public Material[] Original, Rims;
        public Renderer RimOn;
    }

    public static class Game
    {
        public const int Solid = 1 | 1 << 12;
        public static readonly Dictionary<Actor, Info> Infos = new Dictionary<Actor, Info>();
        public static readonly List<Info> Enemies = new List<Info>(), Mates = new List<Info>();
        public static Actor Me;
        public static FpsActorController Ctl;
        public static Camera Cam;
        public static Matrix4x4 VP;
        public static bool Ready, Alive;
        static int rr;

        public static readonly HumanBodyBones[] BoneIds =
        {
            HumanBodyBones.Head, HumanBodyBones.Spine, HumanBodyBones.Hips,
            HumanBodyBones.LeftUpperArm, HumanBodyBones.LeftLowerArm, HumanBodyBones.LeftHand,
            HumanBodyBones.RightUpperArm, HumanBodyBones.RightLowerArm, HumanBodyBones.RightHand,
            HumanBodyBones.LeftUpperLeg, HumanBodyBones.LeftLowerLeg, HumanBodyBones.LeftFoot,
            HumanBodyBones.RightUpperLeg, HumanBodyBones.RightLowerLeg, HumanBodyBones.RightFoot
        };
        public static readonly int[] Links = { 0, 1, 1, 2, 1, 3, 3, 4, 4, 5, 1, 6, 6, 7, 7, 8, 2, 9, 9, 10, 10, 11, 2, 12, 12, 13, 13, 14 };

        static Info Make(Actor a)
        {
            var i = new Info { A = a, Bones = new Transform[BoneIds.Length], Name = a.name };
            for (int b = 0; b < BoneIds.Length; b++) i.Bones[b] = a.ragdoll.HumanBoneTransformAnimated(BoneIds[b]);
            foreach (var c in a.ragdoll.animatedColliders)
            {
                var h = c.GetComponent<Hitbox>();
                if (h == null) continue;
                var p = new Part { T = c.transform, Mul = h.multiplier, MinMul = h.minMultiplier, ByHeight = h.heightBasedMultiplier };
                if (c is BoxCollider bx) { p.C = bx.center; p.Half = bx.size / 2; }
                else if (c is SphereCollider sp) { p.C = sp.center; p.Half = Vector3.one * sp.radius; }
                else if (c is CapsuleCollider cc) { p.C = cc.center; p.Half = Vector3.one * cc.radius; }
                bool head = i.Bones[0] != null && c.transform.IsChildOf(i.Bones[0]);
                if (head) { if (i.Head == null || p.Mul > i.Head.Mul) i.Head = p; }
                else if (i.Body == null || p.Half.sqrMagnitude > i.Body.Half.sqrMagnitude) i.Body = p;
            }
            return i;
        }

        public static Info Get(Actor a)
        {
            if (!Infos.TryGetValue(a, out var i)) Infos[a] = i = Make(a);
            return i;
        }

        public static void Tick()
        {
            Enemies.Clear(); Mates.Clear();
            Me = LocalPlayer.actor;
            Ctl = LocalPlayer.controller;
            var am = ActorManager.instance;
            Ready = am != null && am.actors != null && Me != null && Ctl != null && GameManager.instance.ingame && !GameManager.IsSpectating();
            if (!Ready) { if (Infos.Count > 0) Infos.Clear(); Alive = false; return; }
            Alive = !Me.dead;
            foreach (var a in am.actors)
            {
                if (a == null || a == Me || a.dead || a.isDeactivated) continue;
                (a.team == Me.team ? Mates : Enemies).Add(Get(a));
            }
            Cam = Ctl.GetActiveCamera();
            Vector3 eye = Cam.transform.position;
            if (S.Back.V) foreach (var e in Enemies) Remember(e);
            for (int n = Mathf.Min(8, Enemies.Count); n > 0; n--)
            {
                var e = Enemies[rr++ % Enemies.Count];
                e.Visible = Clear(eye, HeadPos(e), e.A) || Clear(eye, Point(e, 1), e.A);
            }
        }

        static void Remember(Info i)
        {
            var p = i.Past; float now = Time.time; Vector3 at = i.A.Position();
            if (i.A.IsSeated() || i.A.fallenOver) { p.Clear(); return; }
            if (p.Count > 0)
            {
                var last = p[p.Count - 1];
                if (now - last.T < 0.045f) return;
                // A long gap or a jump means the bot died and came back somewhere else.
                if (now - last.T > 0.5f || (at - last.At).sqrMagnitude > 25) p.Clear();
            }
            Rec r = null;
            while (p.Count > 0 && now - p[0].T > S.BackMs.V / 1000 + 0.05f) { r = p[0]; p.RemoveAt(0); }
            r = r ?? new Rec();
            r.T = now; r.At = at;
            for (int h = 0; h < 4; h++) r.Hits[h] = Point(i, h);
            for (int b = 0; b < 15; b++) r.Bones[b] = i.Bones[b] != null ? i.Bones[b].position : r.Hits[1];
            p.Add(r);
        }

        public static bool Usable(Rec r) => Time.time - r.T <= S.BackMs.V / 1000;

        public static Vector3 HeadPos(Info i) => i.Head != null ? i.Head.T.TransformPoint(i.Head.C) : i.A.CenterPosition() + Vector3.up * 0.6f;

        // The torso box runs along its local x axis with the shoulders at the low end.
        public static Vector3 Point(Info i, int hit)
        {
            if (hit == 0) return HeadPos(i);
            if (i.Body == null) return i.A.CenterPosition();
            float f = hit == 1 ? -0.55f : hit == 2 ? -0.05f : 0.6f;
            return i.Body.T.TransformPoint(i.Body.C + new Vector3(i.Body.Half.x * f, 0, 0));
        }

        public static float Radius(Info i, int hit)
        {
            var p = hit == 0 ? i.Head : i.Body;
            return p == null ? 0.2f : Mathf.Min(p.Half.y, p.Half.z) * Mathf.Abs(p.T.lossyScale.y);
        }

        public static float Mul(Info i, int hit)
        {
            var p = hit == 0 ? i.Head : i.Body;
            if (p == null) return 1;
            if (!p.ByHeight) return p.Mul;
            float x = p.T.InverseTransformPoint(Point(i, hit)).x;
            return Mathf.Lerp(p.MinMul, p.Mul, Mathf.Clamp01(0.95f - x));
        }

        public static bool Clear(Vector3 from, Vector3 to, Actor target)
        {
            if (!Physics.Linecast(from, to, out var hit, Solid)) return true;
            if (hit.collider.gameObject.layer != 12) return false;
            var v = hit.collider.GetComponentInParent<Vehicle>();
            return v != null && (target != null && target.IsSeated() && target.seat.vehicle == v || Me.IsSeated() && Me.seat.vehicle == v);
        }

        public static void Matrices() { VP = Cam.projectionMatrix * Cam.worldToCameraMatrix; }

        public static bool W2S(Vector3 w, out Vector2 s)
        {
            Vector4 c = VP * new Vector4(w.x, w.y, w.z, 1);
            if (c.w < 0.05f) { s = default; return false; }
            s = new Vector2((c.x / c.w * 0.5f + 0.5f) * Screen.width, (0.5f - c.y / c.w * 0.5f) * Screen.height);
            return true;
        }

        public static Weapon Gun => Me.activeWeapon == null ? null : Me.activeWeapon.GetActiveSubWeapon();
        public static bool CanAct => Alive && !Me.fallenOver && !Ctl.IsCursorFree() && Time.timeScale > 0;
    }
}
