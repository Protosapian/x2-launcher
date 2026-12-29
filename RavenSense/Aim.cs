using System.Collections.Generic;
using HarmonyLib;
using UnityEngine;

namespace RavenSense
{
    public static class Aim
    {
        public static Info Target;
        public static Vehicle VTarget;
        public static Vector3 Point;
        public static Rec Old;
        public static int BackAge;
        public static int Hit;
        public static bool WantFire, WantScope, TrigFire;
        static float foundAt, lockStart, legitSeen, trigSince, burstUntil;
        static Info lastTarget, legit;
        static Weapon statsFor;
        static Projectile proj;
        public static readonly string[] HitNames = { "head", "chest", "stomach", "legs" };

        class Shot { public Info I; public float Due, Hp; }
        static readonly List<Shot> shots = new List<Shot>();

        public static bool Usable(Weapon w) =>
            w != null && !(w is MeleeWeapon) && !(w is ThrowableWeapon) && !(w is ToggleableItem) && !(w is Mortar) && !w.isBomb && w.configuration.projectilePrefab != null && w.projectileSpeed > 1;

        static void Stats(Weapon w)
        {
            if (statsFor == w) return;
            statsFor = w;
            proj = w.configuration.projectilePrefab.GetComponent<Projectile>();
        }

        public static Vector3 Lead(Weapon w, Vector3 from, Vector3 at, Vector3 vel)
        {
            float t = (at - from).magnitude / w.projectileSpeed;
            Vector3 p = at;
            for (int i = 0; i < 3; i++)
            {
                p = at + vel * t - w.projectileGravity * (0.5f * t * t);
                t = (p - from).magnitude / w.projectileSpeed;
            }
            return p;
        }

        static float SpreadMul => S.NoSpread.V ? S.Spread.V / 100 : S.Assist.V ? 1 - S.AssistPct.V / 100 : 1;
        public static float SpreadOf(Weapon w) => w.GetCurrentSpreadMagnitude() * SpreadMul;
        public static float SpreadScale => SpreadMul;

        // Spread is a uniform ball added to a unit direction, so the share inside a disc of ratio r is 1-(1-r^2)^1.5.
        public static float HitChance(Weapon w, float radius, float dist)
        {
            float s = SpreadOf(w);
            if (s < 1e-5f) return 1;
            float r = radius / dist / s;
            return r >= 1 ? 1 : 1 - Mathf.Pow(1 - r * r, 1.5f);
        }

        static float Damage(Weapon w, Info i, int hit, float dist)
        {
            Stats(w);
            if (proj == null) return 0;
            float drop = proj.configuration.damageDropOff == null || proj.configuration.damageDropOff.length == 0 ? 1 : proj.configuration.damageDropOff.Evaluate(dist / proj.configuration.dropoffEnd);
            return proj.configuration.damage * drop * Game.Mul(i, hit) * w.configuration.projectilesPerShot;
        }

        static readonly List<KeyValuePair<float, Info>> cand = new List<KeyValuePair<float, Info>>();
        static readonly int[] order = new int[4];

        public static void Tick()
        {
            Land();
            Target = null; VTarget = null; Old = null; WantFire = WantScope = TrigFire = false;
            Hud.TargetName = "";
            Misses();
            if (!Game.CanAct) return;
            var w = Game.Gun;
            if (!Usable(w)) return;
            if (S.Rage.On) Rage(w);
            if (Target == null && VTarget == null) { lastTarget = null; if (S.Legit.On && !S.Rage.On) Legit(w); else legit = null; }
            if (S.Trig.On && !WantFire) Trigger(w);
        }

        static void Rage(Weapon w)
        {
            Vector3 eye = Game.Me.IsSeated() && w is MountedWeapon ? w.CurrentMuzzle().position : Game.Ctl.WeaponParent().position, fwd = Game.Ctl.fpCamera.transform.forward;
            cand.Clear();
            foreach (var i in Game.Enemies)
            {
                if (i.White || i.A.isInvulnerable || !Can(i, w)) continue;
                Vector3 d = i.A.CenterPosition() - eye;
                float dist = d.magnitude;
                if (dist > S.RageDist.V) continue;
                float ang = Vector3.Angle(fwd, d);
                if (ang > S.RageFov.V) continue;
                float score = S.RageSel.V == 0 ? dist : S.RageSel.V == 1 ? ang : S.RageSel.V == 2 ? -Damage(w, i, 1, dist) : i.A.health;
                cand.Add(new KeyValuePair<float, Info>(i.Prio ? score - 1e5f : score, i));
            }
            cand.Sort((a, b) => a.Key.CompareTo(b.Key));
            bool wall = S.RageWall.On;
            int tests = 0;
            foreach (var kv in cand)
            {
                if (tests >= 24) break;
                var i = kv.Value;
                bool body = S.Baim.On || i.BodyOnly;
                float bd = Vector3.Distance(eye, i.A.CenterPosition());
                if (!body && S.BaimLethal.V && (S.RageHit.V & 2) != 0) body = Damage(w, i, 1, bd) >= i.A.health;
                int n = 0, pref = body ? 1 : S.RagePref.V;
                order[n++] = pref;
                for (int h = 0; h < 4; h++) if (h != pref) order[n++] = h;
                for (int o = 0; o < 4; o++)
                {
                    int h = order[o];
                    if (h == 0 && body || !S.RageHit.Has(h) && !(body && h == 1)) continue;
                    float dmg = Damage(w, i, h, bd);
                    if (dmg < Mathf.Min(S.RageDmg.V, i.A.health)) continue;
                    Vector3 c = Game.Point(i, h);
                    float r = Game.Radius(i, h);
                    bool ok = wall; tests++;
                    float shrink = 1;
                    if (!ok) ok = Game.Clear(eye, c, i.A);
                    if (!ok && S.RageMp.Has(h))
                    {
                        Vector3 side = Vector3.Cross(Vector3.up, c - eye).normalized * (r * S.RageMpScale.V / 100);
                        shrink = 1 - S.RageMpScale.V / 100;
                        foreach (var q in new[] { c + side, c - side, c + Vector3.up * side.magnitude })
                        {
                            tests++;
                            if (!Game.Clear(eye, q, i.A)) continue;
                            c = q; ok = true; break;
                        }
                    }
                    if (!ok) continue;
                    Target = i; Point = c; Hit = h;
                    Hud.TargetName = i.Name;
                    WantScope = S.RageScope.V;
                    if (i != lastTarget) { lastTarget = i; foundAt = Time.time; }
                    if (S.RageHc.V > 0 && HitChance(w, r * Mathf.Max(shrink, 0.15f), bd) * 100 < S.RageHc.V) return;
                    if (S.Delay.V && Time.time - foundAt < S.DelayMs.V / 1000) return;
                    if (!S.RageSilent.V) Turn(Lead(w, eye, c, i.A.Velocity()), 1);
                    WantFire = S.RageFire.V && Ready(w);
                    return;
                }
                if (S.Back.On && Bullets(w) && Past(w, i, eye, body, bd, ref tests)) return;
            }
            if (S.RageVeh.V) Vehicles(w, eye, fwd);
        }

        // Armored seats shrug off normal hits, so a rocket goes for the hull and a bullet only counts when it may pass through.
        static bool Can(Info i, Weapon w) => i.A.IsSeated() && i.A.seat.enclosed ? S.VehOcc.V && Bullets(w) : i.A.CanBeDamagedBy(w);

        public static bool Bullets(Weapon w) { Stats(w); return proj != null && !(proj is ExplodingProjectile) && !(proj is GrenadeProjectile); }

        static bool Past(Weapon w, Info i, Vector3 eye, bool body, float bd, ref int tests)
        {
            for (int n = i.Past.Count - 1; n >= 0; n--)
            {
                var r = i.Past[n];
                if (!Game.Usable(r) || (r.At - i.A.Position()).sqrMagnitude < 0.09f) continue;
                for (int o = 0; o < 4; o++)
                {
                    int h = order[o];
                    if (h == 0 && body || !S.RageHit.Has(h) && !(body && h == 1)) continue;
                    if (Damage(w, i, h, bd) < Mathf.Min(S.RageDmg.V, i.A.health)) continue;
                    if (++tests > 24) return false;
                    if (!Game.Clear(eye, r.Hits[h], i.A)) continue;
                    Target = i; Point = r.Hits[h]; Hit = h; Old = r;
                    Hud.TargetName = i.Name;
                    WantScope = S.RageScope.V;
                    if (i != lastTarget) { lastTarget = i; foundAt = Time.time; }
                    if (S.RageHc.V > 0 && HitChance(w, Game.Radius(i, h), bd) * 100 < S.RageHc.V) return true;
                    if (S.Delay.V && Time.time - foundAt < S.DelayMs.V / 1000) return true;
                    if (!S.RageSilent.V) Turn(Lead(w, eye, Point, Vector3.zero), 1);
                    WantFire = S.RageFire.V && Ready(w);
                    return true;
                }
            }
            return false;
        }

        class Late { public Info I; public int Hit, Age; public bool In; public float Due, Dmg; public Vector3 P, Dir; public Projectile Pr; public Weapon W; }
        static readonly List<Late> late = new List<Late>();

        // Nothing is standing at an old position any more, so the bullet can't hit it by itself: the damage is dealt when it would arrive.
        public static void BackHit(Weapon w, Projectile p, Vector3 muzzle, Vector3 aimed)
        {
            if (!Usable(w) || !Bullets(w)) return;
            Vector3 dir = p.transform.forward;
            if (S.VehOcc.V && Inside(w, muzzle, dir, aimed) || !S.Back.On) return;
            Info who = null; Rec rec = null; int part = 0;
            if (Old != null)
            {
                float off = Vector3.Angle(dir, aimed) * Mathf.Deg2Rad * Vector3.Distance(muzzle, Point);
                if (off <= Game.Radius(Target, Hit) * 1.1f) { who = Target; rec = Old; part = Hit; }
            }
            else if (Target == null && VTarget == null)
            {
                if (Physics.Raycast(muzzle, dir, out var now, 800, Game.Solid | Hitbox.ALL_HITBOX_LAYER_MASK) && Hitbox.IsHitboxLayer(now.collider.gameObject.layer)) return;
                float best = 1e9f;
                foreach (var i in Game.Enemies)
                {
                    if (i.White || !Can(i, w)) continue;
                    foreach (var r in i.Past)
                    {
                        if (!Game.Usable(r)) continue;
                        for (int h = 0; h < 4; h++)
                        {
                            Vector3 d = r.Hits[h] - muzzle;
                            float along = Vector3.Dot(d, dir);
                            if (along < 0 || along >= best || Vector3.Cross(dir, d).magnitude > Game.Radius(i, h) * 1.1f || !Game.Clear(muzzle, r.Hits[h], i.A)) continue;
                            best = along; who = i; rec = r; part = h;
                        }
                    }
                }
            }
            if (who == null) return;
            float dist = Vector3.Distance(muzzle, rec.Hits[part]);
            late.Add(new Late { I = who, Hit = part, Age = Mathf.RoundToInt((Time.time - rec.T) * 1000), Due = Time.time + dist / w.projectileSpeed, P = rec.Hits[part], Dir = dir, Pr = proj, W = w, Dmg = Damage(w, who, part, dist) / w.configuration.projectilesPerShot });
        }

        static bool Inside(Weapon w, Vector3 muzzle, Vector3 dir, Vector3 aimed)
        {
            Info who = null; int part = 1;
            if (Target != null)
            {
                if (!Target.A.IsSeated() || !Physics.Linecast(muzzle, Point, out var h, Game.Solid) || h.collider.GetComponentInParent<Vehicle>() != Target.A.seat.vehicle) return false;
                if (Vector3.Angle(dir, aimed) * Mathf.Deg2Rad * Vector3.Distance(muzzle, Point) > Game.Radius(Target, Hit) * 1.2f) return false;
                who = Target; part = Hit;
            }
            else
            {
                if (VTarget != null || !Physics.Raycast(muzzle, dir, out var h, 800, Game.Solid)) return false;
                var v = h.collider.GetComponentInParent<Vehicle>();
                if (v == null) return false;
                foreach (var i in Game.Enemies)
                {
                    if (i.White || !i.A.IsSeated() || i.A.seat.vehicle != v) continue;
                    for (int k = 0; k < 3 && who == null; k++)
                        if (Vector3.Cross(dir, Game.Point(i, k) - muzzle).magnitude < Game.Radius(i, k) * 1.2f) { who = i; part = k; }
                }
                if (who == null) return false;
            }
            Vector3 at = Game.Point(who, part);
            float dist = Vector3.Distance(muzzle, at);
            late.Add(new Late { I = who, Hit = part, In = true, Due = Time.time + dist / w.projectileSpeed, P = at, Dir = dir, Pr = proj, W = w, Dmg = Damage(w, who, part, dist) / w.configuration.projectilesPerShot });
            return true;
        }

        static void Land()
        {
            for (int k = late.Count - 1; k >= 0; k--)
            {
                var l = late[k];
                if (Time.time < l.Due) continue;
                late.RemoveAt(k);
                if (l.I.A == null || l.I.A.dead || Game.Me == null) continue;
                if (l.In) l.P = Game.Point(l.I, l.Hit);
                BackAge = l.Age;
                l.I.A.Damage(new DamageInfo(DamageInfo.DamageSourceType.Projectile, Game.Me, l.W)
                {
                    healthDamage = l.Dmg, balanceDamage = l.Pr.configuration.balanceDamage, isPiercing = l.In || l.Pr.configuration.piercing,
                    isCriticalHit = Game.Mul(l.I, l.Hit) > 1.01f, point = l.P, direction = l.Dir, impactForce = l.Pr.configuration.impactForce * l.Dir
                });
                BackAge = 0;
            }
        }

        // Semi-auto guns only fire again after the trigger is let go, so the fire request pulses with CanFire.
        static bool Ready(Weapon w) => w.configuration.useChargeTime ? w.HasLoadedAmmo() && !w.CoolingDown() : w.CanFire();

        public static bool Hostile(Vehicle v)
        {
            foreach (var s in v.seats) if (s.occupant != null) return s.occupant.team != Game.Me.team;
            return false;
        }

        static void Vehicles(Weapon w, Vector3 eye, Vector3 fwd)
        {
            float best = S.RageFov.V;
            foreach (var v in ActorManager.instance.vehicles)
            {
                if (v == null || v.dead || !Hostile(v) || !v.IsDamagedByRating(w.projectileArmorRating) && !(S.VehAp.V && Bullets(w))) continue;
                Vector3 c = v.targetLockPoint != null ? v.targetLockPoint.position : v.GetWorldCenterOfMass();
                float a = Vector3.Angle(fwd, c - eye);
                if (a >= best || (c - eye).magnitude > S.RageDist.V) continue;
                if (Physics.Linecast(eye, c, out var h, Game.Solid) && h.collider.GetComponentInParent<Vehicle>() != v) continue;
                best = a; VTarget = v; Point = c;
            }
            if (VTarget == null) return;
            Hud.TargetName = VTarget.name;
            if (!S.RageSilent.V) Turn(Lead(w, eye, Point, VTarget.Velocity()), 1);
            WantFire = S.RageFire.V && Ready(w);
        }

        static void Legit(Weapon w)
        {
            Vector3 eye = Game.Ctl.fpCamera.transform.position, fwd = Game.Ctl.fpCamera.transform.forward;
            float best = S.LegFov.V; Info pick = null; Vector3 at = default;
            foreach (var i in Game.Enemies)
            {
                if (i.White || !Can(i, w)) continue;
                if (Vector3.Angle(fwd, i.A.CenterPosition() - eye) > S.LegFov.V + 15) continue;
                for (int h = 0; h < 4; h++)
                {
                    if (!S.LegHit.Has(h)) continue;
                    Vector3 p = Game.Point(i, h);
                    if (S.LegLead.V) p = Lead(w, eye, p, i.A.Velocity());
                    float a = Vector3.Angle(fwd, p - eye);
                    if (a >= best || !Game.Clear(eye, Game.Point(i, h), i.A)) continue;
                    best = a; pick = i; at = p;
                }
            }
            if (pick != legit) { legit = pick; legitSeen = lockStart = Time.time; }
            if (pick == null || Time.time - legitSeen < S.LegReact.V / 1000) return;
            if (S.LegLock.V > 0 && Time.time - lockStart > S.LegLock.V / 1000) return;
            float sp = Input.GetMouseButton(0) ? S.LegSpeedAtk.V : S.LegSpeed.V;
            Turn(at, 1 - Mathf.Exp(-sp * 0.45f * Time.deltaTime));
        }

        static void Trigger(Weapon w)
        {
            bool on = Time.time < burstUntil;
            if (!on)
            {
                Transform m = w.CurrentMuzzle();
                Vector3 from = m.position, dir = m.forward;
                foreach (var i in Game.Enemies)
                {
                    if (i.White || !Can(i, w) || Vector3.Angle(dir, i.A.CenterPosition() - from) > 20) continue;
                    for (int h = 0; h < 4 && !on; h++)
                    {
                        if (!S.TrigHit.Has(h)) continue;
                        Vector3 p = Game.Point(i, h); float d = (p - from).magnitude, r = Game.Radius(i, h);
                        Vector3 to = Lead(w, from, p, i.A.Velocity()) - from;
                        if (Vector3.Cross(dir, to).magnitude > r * 1.2f || Vector3.Dot(dir, to) < 0) continue;
                        if (HitChance(w, r, d) * 100 < S.TrigHc.V || !Game.Clear(from, p, i.A)) continue;
                        on = true;
                    }
                    if (on) break;
                }
                if (!on) { trigSince = Time.time; return; }
                if (Time.time - trigSince < S.TrigReact.V / 1000) return;
                burstUntil = Time.time + S.TrigBurst.V / 1000;
            }
            TrigFire = Ready(w);
        }

        static void Turn(Vector3 at, float amount)
        {
            var fps = Game.Ctl.controller;
            Transform cam = fps.cameraParent;
            Vector3 d = at - Game.Ctl.fpCamera.transform.position;
            if (cam.parent != null) d = cam.parent.InverseTransformDirection(d);
            Vector3 want = Quaternion.LookRotation(d).eulerAngles, cur = cam.localEulerAngles;
            fps.m_MouseLook.ApplyScriptedRotation(new Vector2(Mathf.DeltaAngle(cur.y, want.y), -Mathf.DeltaAngle(cur.x, want.x)) * amount);
        }

        public static bool Redirect(Weapon w, ref Vector3 dir, Vector3 muzzle)
        {
            if (!Usable(w)) return false;
            if (!S.Rage.On || Target == null && VTarget == null)
            {
                // The gun is held away from the crosshair while running, so shots taken then follow the camera instead.
                if (!S.FireAir.V || Game.Me.IsSeated() || !Game.Ctl.IsSprinting()) return false;
                Transform c = Game.Ctl.fpCamera.transform;
                Vector3 at = Physics.Raycast(c.position + c.forward * 0.5f, c.forward, out var h, 800, Game.Solid | Hitbox.ALL_HITBOX_LAYER_MASK) ? h.point : c.position + c.forward * 800;
                dir = (at - muzzle).normalized;
                return false;
            }
            Vector3 v = Old != null ? Vector3.zero : Target != null ? Target.A.Velocity() : VTarget.Velocity();
            dir = (Lead(w, muzzle, Point, v) - muzzle).normalized;
            return Target != null;
        }

        public static void Fired(Weapon w, Vector3 muzzle)
        {
            if (Target == null || !S.RageLog.V) return;
            float eta = Vector3.Distance(muzzle, Point) / w.projectileSpeed;
            shots.Add(new Shot { I = Target, Due = Time.time + eta + 0.25f, Hp = Target.A.health });
        }

        static void Misses()
        {
            for (int k = shots.Count - 1; k >= 0; k--)
            {
                if (Time.time < shots[k].Due) continue;
                var s = shots[k];
                shots.RemoveAt(k);
                if (s.I.A == null || s.I.A.dead || s.I.A.health < s.Hp) continue;
                Hud.Log("Missed shot at " + s.I.Name + " due to " + (SpreadScale > 0.01f ? "spread" : "movement"), new Color(1, 0.4f, 0.4f));
            }
        }
        public static void Reset() { shots.Clear(); late.Clear(); lastTarget = legit = null; statsFor = null; }
    }
}
