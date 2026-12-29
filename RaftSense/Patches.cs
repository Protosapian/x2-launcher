using System.Reflection;
using HarmonyLib;
using UnityEngine;
using UnityEngine.InputSystem;

namespace RaftSense
{
    static class On { public static bool Host => Game.Ready && Game.Full; }

    [HarmonyPatch(typeof(MyInput), "GetButton")] static class P_Btn { static bool Prefix(ref bool __result) => !Menu.Open || (__result = false); }
    [HarmonyPatch(typeof(MyInput), "GetButtonDown")] static class P_BtnD { static bool Prefix(ref bool __result) => !Menu.Open || (__result = false); }
    [HarmonyPatch(typeof(MyInput), "GetButtonUp")] static class P_BtnU { static bool Prefix(ref bool __result) => !Menu.Open || (__result = false); }
    [HarmonyPatch(typeof(MyInput), "GetAxis")] static class P_Axis { static bool Prefix(ref float __result) { if (!Menu.Open) return true; __result = 0; return false; } }
    [HarmonyPatch(typeof(CustomInputConfig), "WasPressedThisFrame", typeof(InputAction), typeof(string))] static class P_C1 { static bool Prefix(ref bool __result) => !Menu.Open || (__result = false); }
    [HarmonyPatch(typeof(CustomInputConfig), "WasPressedThisFrame", typeof(InputAction), typeof(KeyCode))] static class P_C2 { static bool Prefix(ref bool __result) => !Menu.Open || (__result = false); }
    [HarmonyPatch(typeof(CustomInputConfig), "WasReleasedThisFrame", typeof(InputAction), typeof(string))] static class P_C3 { static bool Prefix(ref bool __result) => !Menu.Open || (__result = false); }
    [HarmonyPatch(typeof(CustomInputConfig), "IsPressed", typeof(InputAction), typeof(string))] static class P_C4 { static bool Prefix(ref bool __result) => !Menu.Open || (__result = false); }
    [HarmonyPatch(typeof(CustomInputConfig), "IsPressed", typeof(InputAction), typeof(KeyCode))] static class P_C5 { static bool Prefix(ref bool __result) => !Menu.Open || (__result = false); }
    [HarmonyPatch(typeof(MouseLook), "Update")] static class P_Look { static bool Prefix() => !Menu.Open; }
    [HarmonyPatch(typeof(ThirdPerson), "Update")] static class P_Look3 { static bool Prefix() => !Menu.Open; }
    [HarmonyPatch(typeof(Hotbar), "HandleHotbarSelection")] static class P_Hot { static bool Prefix() => !Menu.Open; }

    [HarmonyPatch(typeof(PersonController), "Update")]
    static class P_Move
    {
        static bool Prefix(PersonController __instance)
        {
            if (!Game.Ready || __instance != Game.Me.PersonController) return true;
            Cheats.AfterFly(__instance);
            if (!Cheats.Flying) return true;
            Cheats.Fly(__instance);
            return false;
        }
    }

    [HarmonyPatch(typeof(GameModeValueManager), "IsPlayerInvurnerable", MethodType.Getter)]
    static class P_God { static void Postfix(ref bool __result) { if (On.Host && S.God.On) __result = true; } }

    [HarmonyPatch(typeof(PlayerInventory), "RemoveDurabillityFromHotSlot")] static class P_Dur { static bool Prefix(ref bool __result) => !(On.Host && S.Dura.V) || (__result = false); }
    [HarmonyPatch(typeof(PlayerInventory), "RemoveDurabillityFromEquipment")] static class P_DurE { static bool Prefix(ref bool __result) => !(On.Host && S.Dura.V) || (__result = false); }

    [HarmonyPatch(typeof(BuildingUI_CostBox), "MeetsRequirements")] static class P_Cost1 { static void Postfix(ref bool __result) => __result |= On.Host && S.FreeCraft.V; }
    [HarmonyPatch(typeof(CostMultiple), "HasEnoughInInventory")] static class P_Cost2 { static void Postfix(ref bool __result) => __result |= On.Host && S.FreeCraft.V; }
    [HarmonyPatch(typeof(ItemInstance_Recipe), "HasEnoughResourcesToCraft")] static class P_Cost3 { static void Postfix(ref bool __result) => __result |= On.Host && S.FreeCraft.V; }
    [HarmonyPatch(typeof(BlockCreator), "HasEnoughResourcesToBuild", typeof(CostMultiple[]))] static class P_Cost4 { static void Postfix(ref bool __result) => __result |= On.Host && S.FreeCraft.V; }
    [HarmonyPatch(typeof(Inventory), "RemoveCostMultiple")] static class P_Cost5 { static bool Prefix() => !(On.Host && S.FreeCraft.V); }
    [HarmonyPatch(typeof(Inventory), "RemoveCostMultipleIncludeSecondaryInventories")] static class P_Cost6 { static bool Prefix() => !(On.Host && S.FreeCraft.V); }

    [HarmonyPatch(typeof(Network_Host), "DamageEntity")]
    static class P_Dmg
    {
        static void Prefix(Network_Entity entity, ref float damage, EntityType damageInflictorEntityType, out float __state)
        {
            __state = -1;
            if (!Game.Ready || entity == null || entity.entityType == EntityType.Player || damageInflictorEntityType != EntityType.Player) return;
            if (Game.Full && S.Dmg.On) damage *= S.DmgMul.V;
            if (Game.Full && S.OneHit.On) damage = Mathf.Max(damage, 100000);
            if (!entity.IsDead) __state = entity.stat_health.Value;
        }

        static void Postfix(Network_Entity entity, float damage, Vector3 hitPoint, float __state)
        {
            if (__state <= 0) return;
            // Someone else's world applies the damage later, so estimate it there.
            float after = Game.Full ? entity.stat_health.Value : __state - damage;
            Fx.Damaged(entity, Mathf.Min(damage, __state), hitPoint, after <= 0);
        }
    }

    [HarmonyPatch(typeof(AI_StateMachine), "Update")] static class P_Freeze { static bool Prefix() => !(On.Host && S.Freeze.On); }
    [HarmonyPatch(typeof(AI_StateMachine_Shark), "SearchBlockInterval", MethodType.Getter)] static class P_Shark { static void Postfix(ref float __result) { if (On.Host && (S.NoShark.V || S.Tough.V)) __result = float.MaxValue; } }
    [HarmonyPatch(typeof(Block), "Damage")] static class P_Tough { static bool Prefix() => !(On.Host && S.Tough.V); }
    [HarmonyPatch(typeof(Battery), "RemoveBatteryUsesNetworked")] static class P_Batt { static bool Prefix(ref bool __result) { if (!(On.Host && S.Batt.V)) return true; __result = true; return false; } }
}
