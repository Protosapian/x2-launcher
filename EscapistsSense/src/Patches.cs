using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using HarmonyLib;
using UnityEngine;

namespace EscapistsSense
{
    [HarmonyPatch]
    static class P_Buttons
    {
        static IEnumerable<MethodBase> TargetMethods() => typeof(Rewired.Player).GetMethods().Where(m => m.ReturnType == typeof(bool) && !m.IsGenericMethod && (m.Name.StartsWith("GetButton") || m.Name.StartsWith("GetAnyButton") || m.Name.StartsWith("GetNegativeButton"))).Cast<MethodBase>();
        static bool Prefix(ref bool __result) => !(Menu.Busy || Menu.Mouse) || (__result = false);
    }

    [HarmonyPatch]
    static class P_Axes
    {
        static IEnumerable<MethodBase> TargetMethods() => typeof(Rewired.Player).GetMethods().Where(m => m.ReturnType == typeof(float) && (m.Name == "GetAxis" || m.Name == "GetAxisRaw")).Cast<MethodBase>();
        static bool Prefix(ref float __result) { if (!Menu.Busy) return true; __result = 0; return false; }
    }

    [HarmonyPatch(typeof(Character), "TakeDamage")]
    static class P_Damage
    {
        static bool Prefix(Character __instance, ref float damage, Character attacker, ref bool __result)
        {
            if (!Game.Ready) return true;
            if (S.God.On && Game.Mine(__instance)) { __result = true; return false; }
            if (S.Hit.On && attacker && Game.Mine(attacker) && !Game.Mine(__instance)) damage *= S.HitV.V;
            return true;
        }
    }

    [HarmonyPatch(typeof(Character), "BindRPC")]
    static class P_Bind { static bool Prefix(Character __instance) => !(S.God.On && Game.Mine(__instance)); }

    [HarmonyPatch(typeof(CharacterStats), "DecreaseEnergyRPC")]
    static class P_Energy { static bool Prefix(Character ___m_Character) => !(S.Stam.On && Game.Mine(___m_Character)); }

    [HarmonyPatch(typeof(CharacterStats), "DecreaseMoney")]
    static class P_Money { static bool Prefix(Character ___m_Character) => !(S.Free.On && Game.Mine(___m_Character)); }

    [HarmonyPatch(typeof(CharacterStats), "IncreaseHeat")]
    static class P_Heat { static bool Prefix(Character ___m_Character) => !(S.Heat.On && Game.Mine(___m_Character)); }

    [HarmonyPatch(typeof(CharacterStats), "RPC_ModifyHeat")]
    static class P_HeatNet { static bool Prefix(Character ___m_Character, float amount) => amount <= 0 || !(S.Heat.On && Game.Mine(___m_Character)); }

    [HarmonyPatch(typeof(CharacterMovement), "GetMaxSpeed")]
    static class P_Speed { static void Postfix(Character ___m_Character, ref float __result) { if (S.Fast.On && Game.Mine(___m_Character)) __result *= S.FastV.V / 100; } }

    [HarmonyPatch(typeof(CharacterMovement), "Move")]
    static class P_Freeze
    {
        static void Prefix(Character ___m_Character, ref CharacterSpeed speed, ref Vector2 direction)
        {
            if (Game.Ready && Law.Frozen(___m_Character)) { speed = CharacterSpeed.Stand; direction = Vector2.zero; }
        }
    }

    [HarmonyPatch(typeof(DoorManager), "SetUpCharacterKeys")]
    static class P_Keys
    {
        static readonly MethodInfo allow = AccessTools.Method(typeof(DoorManager), "SetDoorAsAllowedForCharacter"), body = AccessTools.Method(typeof(DoorManager), "GetCorrectCharacterCollider");
        static void Postfix(DoorManager __instance, Character character)
        {
            if (!S.Doors.On || !Game.Mine(character)) return;
            var c = body.Invoke(__instance, new object[] { character });
            foreach (var d in World.Doors()) if (!character.IsAllowedThroughDoor(d.Local_DoorID)) allow.Invoke(__instance, new[] { c, d, character, null });
        }
    }

    [HarmonyPatch(typeof(ElectricFence), "ShockCharacter")]
    static class P_Fence { static bool Prefix(Character character, ref bool __result) => !((S.Fence.On || S.God.On) && Game.Mine(character)) || (__result = false); }

    [HarmonyPatch]
    static class P_Quick
    {
        static IEnumerable<MethodBase> TargetMethods() => new[] { typeof(DigFunctionality), typeof(ChipFunctionality), typeof(CutFunctionality), typeof(UnscrewFunctionality), typeof(FillHoleFunctionality), typeof(RepairFunctionality), typeof(BraceTunnelFunctionality), typeof(CoverTileFunctionality) }.Select(t => (MethodBase)AccessTools.Method(t, "StartUsing"));
        static void Prefix(Character ___m_Owner, ref float useTime) { if (S.Quick.On && Game.Mine(___m_Owner)) useTime = Mathf.Min(useTime, 0.05f); }
    }

    // 100 is a full tile.
    [HarmonyPatch(typeof(FloorManager), "DamageTile")]
    static class P_Tile { static void Prefix(Character character, ref float fDamageAmount) { if (S.Dig.On && Game.Mine(character)) fDamageAmount = 100; } }

    [HarmonyPatch(typeof(FloorManager), "DigHole")]
    static class P_Hole { static void Prefix(Character digger, ref float digAmount) { if (S.Dig.On && Game.Mine(digger)) digAmount = 100; } }

    [HarmonyPatch(typeof(Item), "DecreaseHealth")]
    static class P_Wear { static bool Prefix(Item __instance) => !(S.Dur.On && Game.Mine(__instance.GetOwner())); }

    [HarmonyPatch(typeof(CraftManager), "GetIntellectRequiredForRecipe")]
    static class P_Smart { static void Postfix(ref int __result) { if (Game.Ready && S.Smart.On) __result = 0; } }

    [HarmonyPatch(typeof(CraftingMenu), "Update")]
    static class P_Craft
    {
        static void Prefix(int ___m_CurrentClickedRecipeID, ref float ___m_HoldToCraftTime, float ___m_HoldToCraftLength, float ___m_RecipeButtonClickLength)
        {
            if (Game.Ready && S.Craft.On && ___m_CurrentClickedRecipeID != -1 && ___m_HoldToCraftTime >= ___m_RecipeButtonClickLength) ___m_HoldToCraftTime = ___m_HoldToCraftLength + ___m_RecipeButtonClickLength + 0.01f;
        }
    }

    [HarmonyPatch(typeof(AICharacter), "AddEvent")]
    static class P_Event
    {
        static bool Prefix(AICharacter __instance, AIEvent aiEvent)
        {
            if (!Game.Ready || aiEvent == null || aiEvent.m_EventData == null) return true;
            if (S.Tiles.On)
                switch (aiEvent.m_EventData.m_eEventType)
                {
                    case AIEvent.EventType.Item_ContrabandOnFloor:
                    case AIEvent.EventType.Item_ContrabandInContainer:
                    case AIEvent.EventType.Tile_DamagedTile:
                    case AIEvent.EventType.Tile_MissingTile:
                    case AIEvent.EventType.Tile_DugHole:
                    case AIEvent.EventType.Tile_Flooded:
                    case AIEvent.EventType.ItemMissing:
                    case AIEvent.EventType.Bars_Covered:
                        return false;
                }
            return !(S.Blind.On && __instance.m_Character && Game.Law(__instance.m_Character) && (Game.Mine(aiEvent.m_CharacterResponsible) || Game.Mine(aiEvent.m_TargetCharacter)));
        }
    }

    [HarmonyPatch(typeof(CCTVCamera), "IsCharacterMisbehaving")]
    static class P_Cctv { static bool Prefix(Character character, ref bool __result) => !(S.Cams.On && Game.Mine(character)) || (__result = false); }

    [HarmonyPatch(typeof(ContrabandDetector), "DetectContraband")]
    static class P_Scan
    {
        static bool Prefix(Character character, ref bool bHasContraband, ref bool bPouchUsed)
        {
            if (!S.Scan.On || !Game.Mine(character)) return true;
            return bHasContraband = bPouchUsed = false;
        }
    }

    [HarmonyPatch(typeof(GuardTowerManager), "AlertGuardTowerRPC")]
    static class P_Tower { static bool Prefix(Character character) => !(S.Tower.On && Game.Mine(character)); }

    [HarmonyPatch(typeof(PrisonAlertnessManager), "IncrementAlertness_Internal")]
    static class P_Stars { static bool Prefix(int incrementVal) => incrementVal <= 0 || !Game.Ready || !S.Stars.On; }

    [HarmonyPatch(typeof(SolitaryManager), "TriggerLockdown")]
    static class P_Lock { static bool Prefix() => !Game.Ready || !S.NoLock.On; }

    [HarmonyPatch(typeof(SolitaryManager), "SetWantedForSolitary")]
    static class P_Solitary { static bool Prefix(Character character, bool sendToSolitary) => !sendToSolitary || !(S.NoSol.On && Game.Mine(character)); }

    [HarmonyPatch(typeof(CameraManager), "CalculatePcTilesToDisplay")]
    static class P_Zoom { static void Postfix(ref float __result) { if (Game.Ready && S.Zoom.On) __result *= S.ZoomV.V / 100; } }

    [HarmonyPatch(typeof(LightingManager), "GetCurrentAmbientColor")]
    static class P_Lit { static void Postfix(ref Color __result) { if (Game.Ready && S.Lit.On) __result = Color.white; } }

    [HarmonyPatch(typeof(LightingManager), "GetUnderGroundAmbientLightColour")]
    static class P_LitUnder { static void Postfix(ref Color __result) { if (Game.Ready && S.Lit.On) __result = Color.white; } }

    [HarmonyPatch]
    static class P_LitPower
    {
        static IEnumerable<MethodBase> TargetMethods() => new[] { "GetCurrentAmbientIntensity", "GetUnderGroundAmbientLightIntensity" }.Select(n => (MethodBase)AccessTools.Method(typeof(LightingManager), n));
        static void Postfix(ref float __result) { if (Game.Ready && S.Lit.On) __result = S.LitV.V / 100; }
    }

    // Always on: saves carry cheated progress over, so an escape time can't be trusted on a public board later either.
    [HarmonyPatch(typeof(SteamLeaderboards), "PostToLeaderboard", typeof(LevelScript.PRISON_ENUM), typeof(Platform.LeaderboardGameType), typeof(Platform.LeaderboardPostComplete), typeof(int), typeof(int))]
    static class P_Board { static bool Prefix(Platform.LeaderboardPostComplete callback) { callback?.Invoke(false, false); return false; } }
}
