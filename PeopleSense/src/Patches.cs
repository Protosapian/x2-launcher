using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using HarmonyLib;
using UnityEngine;

namespace PeopleSense
{
    static class Keys
    {
        static readonly HashSet<string> kept = new HashSet<string> { "pause", "pan", "zoomIn", "zoomOut", "slowmo", "context" };
        public static bool Blocked(string name) => Menu.Busy || Menu.Mouse || Play.Me && !kept.Contains(name);
    }

    [HarmonyPatch(typeof(InputSystem), "Held")] static class P_Held { static bool Prefix(string name, ref bool __result) => !Keys.Blocked(name) || (__result = false); }
    [HarmonyPatch(typeof(InputSystem), "Down")] static class P_Down { static bool Prefix(string name, ref bool __result) => !Keys.Blocked(name) || (__result = false); }
    // Letting go of a drag over the menu still has to reach the game, or it keeps hold of the object.
    [HarmonyPatch(typeof(InputSystem), "Up")] static class P_Up { static bool Prefix(string name, ref bool __result) => name == "drag" || !(Menu.Busy || Play.Me && !(name == "context" || name == "pan")) || (__result = false); }

    [HarmonyPatch]
    static class P_Limb
    {
        static IEnumerable<MethodBase> TargetMethods() => new[] { "Damage", "Shot", "ExitShot", "Slice", "Crush", "BreakBoneInternal", "Stabbed", "WaterImpact", "Wince", "ActOnImpact", "PropagateImpactDamage", "OnEMPHit" }.Select(n => (MethodBase)AccessTools.Method(typeof(LimbBehaviour), n));
        static bool Prefix(LimbBehaviour __instance, MethodBase __originalMethod)
        {
            if (!__instance.Person) return true;
            if (Man.Safe(__instance.Person)) return false;
            return !Man.Tough(__instance.Person) || __originalMethod.Name != "Slice" && __originalMethod.Name != "Crush" && __originalMethod.Name != "BreakBoneInternal";
        }
    }

    [HarmonyPatch]
    static class P_Blood
    {
        static IEnumerable<MethodBase> TargetMethods() => new[] { "Shot", "ExitShot", "Stabbed", "Cut" }.Select(n => (MethodBase)AccessTools.Method(typeof(CirculationBehaviour), n));
        static bool Prefix(CirculationBehaviour __instance) => !__instance.Limb || !__instance.Limb.Person || !Man.Safe(__instance.Limb.Person);
    }

    [HarmonyPatch(typeof(SkinMaterialHandler), "InternalAddDamagePoint")]
    static class P_Mark { static bool Prefix(SkinMaterialHandler __instance) => !__instance.limb || !__instance.limb.Person || !Man.Safe(__instance.limb.Person); }

    [HarmonyPatch(typeof(PersonBehaviour), "AddPain")]
    static class P_Pain { static bool Prefix(PersonBehaviour __instance) => !Man.Safe(__instance) && !(S.Calm.On && Man.For(__instance)); }

    [HarmonyPatch(typeof(LimbBehaviour), "Damage")]
    static class P_Weak { static void Prefix(LimbBehaviour __instance, ref float damage) { if (S.Weak.On && __instance.Person) damage *= 4; } }

    [HarmonyPatch(typeof(LimbBehaviour), "SetJointFragility")]
    static class P_Joint
    {
        static void Postfix(LimbBehaviour __instance)
        {
            if (!__instance.HasJoint || __instance.PhysicalBehaviour.isDisintegrated || !__instance.Person) return;
            if (Man.Tough(__instance.Person)) __instance.Joint.breakForce = __instance.Joint.breakTorque = float.PositiveInfinity;
            else if (S.Weak.On) __instance.Joint.breakForce *= 0.12f;
        }
    }

    [HarmonyPatch(typeof(PhysicalBehaviour), "Disintegrate")]
    static class P_Dust { static bool Prefix(PhysicalBehaviour __instance) => !Game.Ready || !Game.Is(__instance, out var l) || !l.Person || !Man.Safe(l.Person); }

    [HarmonyPatch(typeof(PhysicalBehaviour), "IgniteInternal")]
    static class P_Fire { static bool Prefix(PhysicalBehaviour __instance) => !S.NoFire.On && !(Game.Ready && (S.Cool.On || S.God.On || Play.Me) && Game.Is(__instance, out var l) && l.Person && (Man.Safe(l.Person) || S.Cool.On && Man.For(l.Person))); }

    [HarmonyPatch]
    static class P_Break
    {
        static IEnumerable<MethodBase> TargetMethods() => AccessTools.GetDeclaredMethods(typeof(DestroyableBehaviour)).Where(m => m.Name == "Break");
        static bool Prefix() => !S.Hard.On;
    }

    [HarmonyPatch(typeof(ExplosionCreator), "CreateFragmentationExplosion", typeof(ExplosionCreator.ExplosionParameters))]
    static class P_Boom
    {
        static void Prefix(ref ExplosionCreator.ExplosionParameters ex)
        {
            if (!S.Boom.On) return;
            ex.Range *= S.BoomR.V / 100;
            ex.FragmentForce *= S.BoomF.V / 100;
            ex.FragmentationRayCount = (uint)(ex.FragmentationRayCount * Mathf.Clamp(S.BoomR.V / 100, 0.25f, 4));
        }
    }

    [HarmonyPatch(typeof(CameraShakeBehaviour), "Shake")] static class P_Shake { static bool Prefix() => !S.NoShake.V; }
    [HarmonyPatch(typeof(FirearmBehaviour), "Update")] static class P_Gun { static void Prefix(FirearmBehaviour __instance) => Guns.Update(__instance); }

    [HarmonyPatch(typeof(FirearmBehaviour), "Shoot")]
    static class P_Shoot
    {
        static void Prefix(FirearmBehaviour __instance, out Cartridge __state) => __state = Guns.Swap(__instance);
        static void Finalizer(FirearmBehaviour __instance, Cartridge __state) { if (__state) __instance.Cartridge = __state; }
    }

    // While time is stopped nobody bleeds, burns or drowns.
    [HarmonyPatch(typeof(LimbBehaviour), "ManagedUpdate")] static class P_T1 { static bool Prefix(LimbBehaviour __instance) => !Clock.Stopped || !Clock.Held(__instance.PhysicalBehaviour); }
    [HarmonyPatch(typeof(LimbBehaviour), "ManagedFixedUpdate")] static class P_T2 { static bool Prefix(LimbBehaviour __instance) => !Clock.Stopped || !Clock.Held(__instance.PhysicalBehaviour); }
    [HarmonyPatch(typeof(CirculationBehaviour), "FixedUpdate")] static class P_T3 { static bool Prefix(CirculationBehaviour __instance) => !Clock.Stopped || !__instance.Limb || !Clock.Held(__instance.Limb.PhysicalBehaviour); }
    [HarmonyPatch(typeof(PhysicalBehaviour), "ManagedFixedUpdate")] static class P_T4 { static bool Prefix(PhysicalBehaviour __instance) => !Clock.Stopped || !Clock.Held(__instance); }
    [HarmonyPatch(typeof(PersonBehaviour), "Update")] static class P_T5 { static bool Prefix(PersonBehaviour __instance) => !Clock.Stopped || !Clock.Held(__instance); }
}
