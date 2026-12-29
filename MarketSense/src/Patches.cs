using HarmonyLib;

namespace MarketSense
{
    [HarmonyPatch(typeof(MoneyManager), nameof(MoneyManager.MoneyTransition))]
    static class MoneyPatch
    {
        static bool Prefix(ref float __0, MoneyManager.TransitionType __1)
        {
            if (Cash.Mine || !Game.Ready || !Game.Host) return true;
            if (__0 < 0 && S.Free.On) return false;
            if (__0 > 0 && __1 == MoneyManager.TransitionType.CHECKOUT_INCOME) __0 *= S.Income.V / 100;
            return true;
        }
    }

    [HarmonyPatch(typeof(MoneyManager), nameof(MoneyManager.HasMoney))]
    static class HasMoneyPatch
    {
        static void Postfix(ref bool __result) { if (S.Free.On && Game.Ready && Game.Host) __result = true; }
    }

    [HarmonyPatch(typeof(PriceEvaluationManager), nameof(PriceEvaluationManager.PurchaseChance))]
    static class PricePatch
    {
        static void Postfix(ref float __result) { if (S.Always.On && Game.Host) __result = PriceEvaluationManager.PurchaseChanceForLoss; }
    }

    [HarmonyPatch(typeof(CustomerManager), nameof(CustomerManager.CanSpawnShoplifter))]
    static class ThiefPatch
    {
        static void Postfix(ref bool __result) { if (S.NoThief.On && Game.Host) __result = false; }
    }
}
