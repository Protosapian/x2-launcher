using System;
using HarmonyLib;
using UnityEngine;
using UnityStandardAssets.Characters.FirstPerson;

namespace RavenSense
{
    static class F
    {
        public static readonly AccessTools.FieldRef<Weapon, float> LastFired = AccessTools.FieldRefAccess<Weapon, float>("lastFiredTimestamp");
        public static readonly AccessTools.FieldRef<Weapon, bool> SingleFired = AccessTools.FieldRefAccess<Weapon, bool>("hasFiredSingleRoundThisTrigger");
        public static readonly AccessTools.FieldRef<Weapon, float> Followup = AccessTools.FieldRefAccess<Weapon, float>("followupSpreadMagnitude");
        public static readonly AccessTools.FieldRef<Weapon, System.Collections.Generic.List<Renderer>> Renderers = AccessTools.FieldRefAccess<Weapon, System.Collections.Generic.List<Renderer>>("renderers");
        public static readonly AccessTools.FieldRef<Projectile, int> HitMask = AccessTools.FieldRefAccess<Projectile, int>("hitMask");
        public static readonly AccessTools.FieldRef<Actor, ActorIk> Ik = AccessTools.FieldRefAccess<Actor, ActorIk>("ik");
        public static readonly AccessTools.FieldRef<FirstPersonController, float> Gravity = AccessTools.FieldRefAccess<FirstPersonController, float>("m_GravityMultiplier");
        public static readonly AccessTools.FieldRef<PlayerFpParent, float> NormalFov = AccessTools.FieldRefAccess<PlayerFpParent, float>("normalFov");
        public static readonly AccessTools.FieldRef<PlayerFpParent, float> ZoomFov = AccessTools.FieldRefAccess<PlayerFpParent, float>("zoomFov");
    }

    [HarmonyPatch(typeof(Weapon), "SpawnProjectile")]
    static class PSpawn
    {
        static readonly System.Collections.Generic.Dictionary<Projectile, Vehicle.ArmorRating> armored = new System.Collections.Generic.Dictionary<Projectile, Vehicle.ArmorRating>();
        public static void Reset() => armored.Clear();
        struct State { public bool Mine, Hit; public float Spread, Follow; public Vector3 Dir; }

        static void Prefix(Weapon __instance, ref Vector3 direction, Vector3 muzzlePosition, out State __state)
        {
            __state = default;
            var u = __instance.user;
            if (u == null || Game.Me == null) return;
            if (u != Game.Me)
            {
                if (S.Dodge.V && S.Aa.On && u.controller is AiActorController ai && ai.target == Game.Me && UnityEngine.Random.value * 100 < S.DodgePct.V)
                {
                    float side = (UnityEngine.Random.value < 0.5f ? -1 : 1) * UnityEngine.Random.Range(1.3f, 2.4f);
                    float dist = Mathf.Max(3, Vector3.Distance(muzzlePosition, Game.Me.CenterPosition()));
                    direction = (direction.normalized + Vector3.Cross(Vector3.up, direction).normalized * (side / dist)).normalized;
                }
                return;
            }
            var c = __instance.configuration;
            __state = new State { Mine = true, Spread = c.spread, Follow = F.Followup(__instance), Hit = Aim.Redirect(__instance, ref direction, muzzlePosition) };
            __state.Dir = direction;
            c.spread *= Aim.SpreadScale;
            F.Followup(__instance) *= Aim.SpreadScale;
        }

        static void Postfix(Weapon __instance, Vector3 muzzlePosition, Projectile __result, State __state)
        {
            // Bullets are reused, so one that was ours goes back to normal before anyone else fires it.
            if (__result != null && armored.TryGetValue(__result, out var normal)) { __result.armorDamage = normal; armored.Remove(__result); }
            if (!__state.Mine) return;
            __instance.configuration.spread = __state.Spread;
            F.Followup(__instance) = __state.Follow;
            if (__result == null) return;
            if (S.VehAp.V && Aim.Usable(__instance) && Aim.Bullets(__instance)) { armored[__result] = __result.armorDamage; __result.armorDamage = Vehicle.ArmorRating.AntiTank; }
            Aim.BackHit(__instance, __result, muzzlePosition, __state.Dir);
            bool wall = __state.Hit && S.RageWall.On;
            if (wall) F.HitMask(__result) &= Hitbox.ALL_HITBOX_LAYER_MASK;
            if (__state.Hit) Aim.Fired(__instance, muzzlePosition);
            if (!(__instance is ThrowableWeapon) && !(__instance is MeleeWeapon)) Fx.Shot(muzzlePosition, __result.transform.forward, wall ? (Vector3?)Aim.Point : null);
            Motion.LastShot = Time.time;
        }
    }

    [HarmonyPatch(typeof(Weapon), "Shoot")]
    static class PShoot
    {
        static bool second;
        public static bool Again;
        static void Prefix(Weapon __instance)
        {
            if (S.InfAmmo.V && __instance.user != null && __instance.user == Game.Me && __instance.ammo > 0) __instance.ammo = __instance.configuration.ammo + 1;
        }
        static void Postfix(Weapon __instance, bool __result)
        {
            if (!__result || __instance.user == null || __instance.user != Game.Me || __instance is MeleeWeapon || __instance is ThrowableWeapon) return;
            if (S.Rapid.On) F.LastFired(__instance) -= __instance.configuration.cooldown * (1 - 100 / S.RapidMul.V);
            if (!S.Dt.On) return;
            second = !second;
            if (!second) return;
            F.LastFired(__instance) = -999;
            Again = true;
        }
    }

    // Fire marks a semi-auto trigger as used after Shoot returns, so the second shot has to be freed here.
    [HarmonyPatch(typeof(Weapon), nameof(Weapon.Fire))]
    static class PTrigger
    {
        static void Postfix(Weapon __instance)
        {
            if (__instance.user == null || __instance.user != Game.Me) return;
            if (S.FullAuto.V && !(__instance is ThrowableWeapon)) F.SingleFired(__instance) = false;
            if (!PShoot.Again) return;
            PShoot.Again = false;
            F.SingleFired(__instance) = false;
        }
    }

    [HarmonyPatch(typeof(Weapon), nameof(Weapon.Reload))]
    static class PReload
    {
        static void Postfix(Weapon __instance)
        {
            if (!S.InstReload.V || __instance.user == null || __instance.user != Game.Me || !__instance.reloading) return;
            if (__instance.configuration.advancedReload)
            {
                int need = __instance.configuration.ammo - __instance.ammo;
                if (!__instance.HasInfiniteSpareAmmo()) { need = Mathf.Min(need, __instance.spareAmmo); __instance.spareAmmo -= need; }
                __instance.ammo += need;
            }
            __instance.ReloadDone();
        }
    }

    [HarmonyPatch(typeof(FpsActorController), nameof(FpsActorController.ApplyRecoil))]
    static class PRecoil
    {
        static bool Prefix(ref Vector3 impulse)
        {
            float m = S.NoRecoil.V ? S.Recoil.V / 100 : S.Rcs.V ? 1 - S.RcsPct.V / 100 : 1;
            impulse *= m;
            return m > 0.001f;
        }
    }

    [HarmonyPatch(typeof(FpsActorController), nameof(FpsActorController.WantsToFire))]
    static class PFire
    {
        static void Postfix(ref bool __result) => __result |= Aim.WantFire || Aim.TrigFire;
    }

    [HarmonyPatch(typeof(FpsActorController), nameof(FpsActorController.Aiming))]
    static class PAim
    {
        static void Postfix(ref bool __result) => __result |= Aim.WantScope;
    }

    [HarmonyPatch(typeof(FpsActorController), nameof(FpsActorController.IsCursorFree))]
    static class PCursor
    {
        static void Postfix(ref bool __result) => __result |= Menu.Open;
    }

    [HarmonyPatch(typeof(FpsActorController), nameof(FpsActorController.ScopeBlackout))]
    static class PBlackout { static bool Prefix() => !S.NoScope.V; }

    [HarmonyPatch(typeof(SteelInput), nameof(SteelInput.GetButton))]
    static class PBtn { static bool Prefix(ref bool __result) => !Menu.Typing || (__result = false); }

    [HarmonyPatch(typeof(SteelInput), nameof(SteelInput.GetButtonDown))]
    static class PBtnDown { static bool Prefix(ref bool __result) => !Menu.Typing || (__result = false); }

    [HarmonyPatch(typeof(SteelInput), nameof(SteelInput.GetAxis))]
    static class PAxis
    {
        static bool Prefix(ref float __result)
        {
            if (!Menu.Typing) return true;
            __result = 0;
            return false;
        }
    }

    [HarmonyPatch(typeof(PlayerFpParent), nameof(PlayerFpParent.ApplyScreenshake))]
    static class PShake { static bool Prefix() => !S.NoShake.V; }

    [HarmonyPatch(typeof(PlayerFpParent), nameof(PlayerFpParent.KickCamera))]
    static class PKick { static bool Prefix() => !S.NoShake.V; }

    [HarmonyPatch(typeof(Actor), "UpdateFacing")]
    static class PFacing { static void Postfix(Actor __instance) { if (__instance == Game.Me) AntiAim.Apply(true); } }

    [HarmonyPatch(typeof(Actor), "DealFallDamage")]
    static class PFall { static bool Prefix(Actor __instance) => !(S.NoFall.V && __instance == Game.Me); }

    [HarmonyPatch(typeof(FirstPersonController), nameof(FirstPersonController.SetInput))]
    static class PInput
    {
        static void Prefix(FirstPersonController __instance, ref float horizontal, ref float vertical, ref bool jump)
        {
            Motion.PeekBack(__instance, ref horizontal, ref vertical);
            jump = Motion.Jump(__instance, horizontal, vertical, jump);
        }
    }

    [HarmonyPatch(typeof(FirstPersonController), "FixedUpdate")]
    static class PMove { static bool Prefix(FirstPersonController __instance) => !Motion.FlyStep(__instance); }

    [HarmonyPatch(typeof(Actor), nameof(Actor.PlayJumpAnimation))]
    static class PJumpAnim { static bool Prefix(Actor __instance) => !(S.NoJumpAnim.V && __instance == Game.Me); }

    [HarmonyPatch(typeof(Actor), "UpdateMovement")]
    static class PLegs { static void Postfix(Actor __instance) { if (S.Legs.V != 0 && __instance == Game.Me) Motion.Legs(__instance); } }

    [HarmonyPatch(typeof(Actor), nameof(Actor.Damage))]
    static class PHurt
    {
        static bool Prefix(Actor __instance, ref DamageInfo info)
        {
            if (Game.Me == null || info.sourceActor != Game.Me) return true;
            if (__instance == Game.Me) return !Cheats.Exploding;
            if (S.Dmg.On) info.healthDamage *= S.DmgMul.V / 100;
            return true;
        }
    }

    [HarmonyPatch(typeof(Vehicle), nameof(Vehicle.Damage))]
    static class PHurtVehicle
    {
        static bool Prefix(Vehicle __instance, ref DamageInfo info)
        {
            if (Game.Me == null) return true;
            if (S.VehGod.V && Game.Me.IsSeated() && Game.Me.seat.vehicle == __instance) return false;
            if (S.Dmg.On && info.sourceActor == Game.Me) info.healthDamage *= S.DmgMul.V / 100;
            return true;
        }
    }

    [HarmonyPatch(typeof(Projectile), "Hit")]
    static class PBoom
    {
        static void Postfix(Projectile __instance, RaycastHit hitInfo)
        {
            if (S.Boom.On && __instance.firedByPlayer && !(__instance is ExplodingProjectile) && !(__instance is GrenadeProjectile)) Cheats.Explode(hitInfo.point, __instance.sourceWeapon);
        }
    }

    [HarmonyPatch(typeof(ActorManager), nameof(ActorManager.ActorsCanSeeEachOther))]
    static class PSee { static void Postfix(Actor a, Actor b, ref bool __result) { if (__result && S.Hidden.On && Game.Me != null && (a == Game.Me || b == Game.Me)) __result = false; } }

    [HarmonyPatch(typeof(IngameUI), nameof(IngameUI.OnDamageDealt))]
    static class PDamage { static void Postfix(DamageInfo info, HitInfo hit) => Fx.Damaged(info, hit); }

    [HarmonyPatch(typeof(GrenadeProjectile), nameof(GrenadeProjectile.StartTravelling))]
    static class PNade { static void Postfix(GrenadeProjectile __instance) => Esp.Nades.Add(__instance); }

    [HarmonyPatch(typeof(GrenadeProjectile), "Explode")]
    static class PSmoke
    {
        static void Postfix(GrenadeProjectile __instance)
        {
            if (!S.NoSmoke.V || __instance.explosionConfiguration.damage > 5) return;
            foreach (var r in __instance.GetComponentsInChildren<ParticleSystemRenderer>(true)) r.enabled = false;
        }
    }
}
