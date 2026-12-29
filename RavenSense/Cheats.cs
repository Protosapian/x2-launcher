using UnityEngine;

namespace RavenSense
{
    public static class Cheats
    {
        public static bool Exploding;
        static bool tele;
        static float auraT;
        static ExplodingProjectile.ExplosionConfiguration boom;

        public static void Tick()
        {
            var me = Game.Me;
            bool t = S.Tele.On && Game.Alive && !me.IsSeated() && !me.fallenOver;
            if (t && !tele)
            {
                Transform c = Game.Ctl.fpCamera.transform;
                if (Physics.Raycast(c.position, c.forward, out var h, 2000, Game.Solid))
                {
                    Game.Ctl.SetPositionAndRotation(h.point + h.normal * 0.6f + Vector3.up * 0.1f, Quaternion.Euler(0, c.eulerAngles.y, 0));
                    Physics.SyncTransforms();
                }
            }
            tele = t;
            if (!Game.Alive) return;

            if (S.Heal.V && me.health < me.maxHealth) me.health = Mathf.Min(me.maxHealth, me.health + S.HealN.V * Time.deltaTime);
            var g = Game.Gun;
            if (S.NoHeat.V && g != null) { g.heat = 0; g.isOverheating = false; }

            if (!S.KillAura.On || me.fallenOver || Time.time - auraT < 0.3f) return;
            Vector3 at = me.CenterPosition();
            Info near = null; float best = S.KillAuraR.V;
            foreach (var e in Game.Enemies)
            {
                float d = Vector3.Distance(e.A.CenterPosition(), at);
                if (d >= best || e.White || e.A.isInvulnerable || !Game.Clear(at, e.A.CenterPosition(), e.A)) continue;
                best = d; near = e;
            }
            if (near == null) return;
            auraT = Time.time;
            Vector3 p = near.A.CenterPosition(), dir = (p - at).normalized;
            Fx.Link(at, p);
            near.A.Damage(new DamageInfo(DamageInfo.DamageSourceType.Melee, me, null) { healthDamage = 60, balanceDamage = 60, isPiercing = true, point = p, direction = dir, impactForce = dir * 100 });
        }

        public static void Fixed()
        {
            if (!S.VehBoost.On || !Game.Alive || !Game.Me.IsSeated()) return;
            var v = Game.Me.seat.vehicle;
            if (v.rigidbody != null) v.rigidbody.AddForce(v.transform.forward * S.VehBoostN.V, ForceMode.Acceleration);
        }

        public static void Explode(Vector3 p, Weapon w)
        {
            if (Exploding || Game.Me == null) return;
            if (boom == null)
            {
                var line = AnimationCurve.Linear(0, 1, 1, 0);
                boom = new ExplodingProjectile.ExplosionConfiguration { damage = 160, balanceDamage = 200, force = 400, damageFalloff = line, balanceFalloff = line };
            }
            boom.damageRange = S.BoomR.V; boom.balanceRange = S.BoomR.V * 1.3f;
            Exploding = true;
            try { ActorManager.Explode(Game.Me, w, p, boom, Vehicle.ArmorRating.AntiTank, true); }
            finally { Exploding = false; }
            Fx.Boom(p, S.BoomR.V);
        }

        public static void KillAll()
        {
            if (!Game.Ready) return;
            foreach (var e in Game.Enemies.ToArray())
                if (!e.White) e.A.Kill(new DamageInfo(DamageInfo.DamageSourceType.Scripted, Game.Me, null) { healthDamage = 1000, point = e.A.CenterPosition(), direction = Vector3.up, impactForce = Vector3.up * 200 });
        }
    }
}
