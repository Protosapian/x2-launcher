using System.Linq;
using HarmonyLib;
using Microsoft.Xna.Framework;
using StardewValley;
using StardewValley.Locations;
using StardewValley.Monsters;
using StardewValley.Tools;
using SObject = StardewValley.Object;

namespace StardewSense
{
    public static class Patches
    {
        static bool Me(Farmer f) => Cheats.Ok && f == Game1.player;

        [HarmonyPatch(typeof(Farmer), nameof(Farmer.takeDamage))]
        static class NoDamage { static bool Prefix(Farmer __instance) => !(S.God.V && Me(__instance)); }

        [HarmonyPatch(typeof(Farmer), nameof(Farmer.getMovementSpeed))]
        static class Speed { static void Postfix(Farmer __instance, ref float __result) { if (S.Speed.On && !Game1.eventUp && Me(__instance)) __result *= S.SpeedMul.V / 100; } }

        [HarmonyPatch(typeof(Farmer), nameof(Farmer.GetAppliedMagneticRadius))]
        static class Magnet { static void Postfix(Farmer __instance, ref int __result) { if (S.Magnet.V && Me(__instance)) __result = System.Math.Max(__result, (int)S.MagnetR.V * 64); } }

        [HarmonyPatch(typeof(Farmer), nameof(Farmer.reduceActiveItemByOne))]
        static class KeepItem { static bool Prefix(Farmer __instance) => !(S.InfItems.V && Me(__instance)); }

        [HarmonyPatch(typeof(Farmer), nameof(Farmer.gainExperience))]
        static class Xp { static void Prefix(Farmer __instance, ref int howMuch) { if (S.Xp.V && !Cheats.RawXp && Me(__instance)) howMuch *= (int)S.XpMul.V; } }

        [HarmonyPatch(typeof(GameLocation), nameof(GameLocation.damageMonster), typeof(Rectangle), typeof(int), typeof(int), typeof(bool), typeof(float), typeof(int), typeof(float), typeof(float), typeof(bool), typeof(Farmer), typeof(bool))]
        static class Damage
        {
            static void Prefix(ref int minDamage, ref int maxDamage, Farmer who)
            {
                if (!Me(who)) return;
                if (S.OneHit.V) minDamage = maxDamage = 99999;
                else if (S.Dmg.V) { minDamage = (int)(minDamage * S.DmgMul.V / 100); maxDamage = (int)(maxDamage * S.DmgMul.V / 100); }
            }
        }

        [HarmonyPatch(typeof(SObject), nameof(SObject.sellToStorePrice))]
        static class Sell { static void Postfix(ref int __result) { if (S.Sell.V && Cheats.Ok) __result = (int)System.Math.Min(__result * (long)S.SellMul.V, 10000000); } }

        [HarmonyPatch(typeof(Crop), nameof(Crop.IsInSeason), typeof(GameLocation))]
        static class Season { static void Postfix(ref bool __result) { if (S.AnySeason.V && Cheats.Ok) __result = true; } }

        [HarmonyPatch(typeof(GameLocation), nameof(GameLocation.SeedsIgnoreSeasonsHere))]
        static class Seeds { static void Postfix(ref bool __result) { if (S.AnySeason.V && Cheats.Ok) __result = true; } }

        [HarmonyPatch(typeof(NPC), nameof(NPC.getGiftTasteForThisItem))]
        static class Gifts { static void Postfix(ref int __result) { if (S.GiftLove.V && Cheats.Ok && __result != NPC.gift_taste_stardroptea) __result = NPC.gift_taste_love; } }

        [HarmonyPatch(typeof(FishingRod), "doDoneFishing")]
        static class Bait { static void Prefix(ref bool consumeBaitAndTackle) { if (S.InfBait.V && Cheats.Ok) consumeBaitAndTackle = false; } }

        [HarmonyPatch(typeof(FishingRod), nameof(FishingRod.pullFishFromWater))]
        static class Count { static void Prefix(bool fromFishPond, bool isBossFish, ref int numCaught) { if (S.FishN.V > 1 && !fromFishPond && !isBossFish && Cheats.Ok) numCaught = (int)S.FishN.V; } }

        [HarmonyPatch]
        static class Pick
        {
            static System.Collections.Generic.IEnumerable<System.Reflection.MethodBase> TargetMethods() =>
                typeof(GameLocation).Assembly.GetTypes().Where(t => typeof(GameLocation).IsAssignableFrom(t)).Select(t => AccessTools.DeclaredMethod(t, nameof(GameLocation.getFish))).Where(m => m != null);

            // Depth -1 is a fish pond, which has to give its own fish.
            static void Postfix(ref Item __result, Farmer who, int waterDepth)
            {
                if (S.ForceFish.V && waterDepth >= 0 && Me(who) && Cheats.PickedFish is string id) __result = ItemRegistry.Create(id);
            }
        }

        [HarmonyPatch(typeof(GameRunner), "Draw")]
        static class Overlay { static void Postfix() => Mod.Render(); }
    }
}
