using HarmonyLib;
using UnityEngine;

namespace BoxSense
{
    [HarmonyPatch(typeof(Actor), nameof(Actor.getHit))]
    static class GodHit { static bool Prefix(Actor __instance) => Units.Force || !W.Safe(__instance); }

    [HarmonyPatch(typeof(Actor), nameof(Actor.checkNaturalDeath))]
    static class Age
    {
        static bool Prefix(Actor __instance, ref bool __result) => !(S.Young.On && W.Is(__instance, S.Who.V)) || (__result = false);
    }

    [HarmonyPatch(typeof(Actor), nameof(Actor.updateNutritionDecay))]
    static class Food
    {
        static void Prefix(Actor __instance) { if (S.Fed.On && W.Is(__instance, S.Who.V)) __instance.setNutrition(__instance.getMaxNutrition()); }
    }

    // Runs on the game's worker threads, so it only reads settings.
    [HarmonyPatch(typeof(Actor), nameof(Actor.updateStats))]
    static class Stats
    {
        static void Prefix(Actor __instance, out int __state) =>
            __state = !S.Stat.On || !__instance.isStatsDirty() || !__instance.isAlive() || !W.Is(__instance, S.Who.V) ? -1 : __instance.event_full_stats || __instance.getMaxHealth() > 0 && __instance.getHealth() >= __instance.getMaxHealth() ? int.MaxValue : __instance.getHealth();

        static void Postfix(Actor __instance, int __state)
        {
            if (__state < 0) return;
            var s = __instance.stats;
            s["health"] = Mathf.Min(s["health"] * S.SHp.V, 1e9f);
            s["damage"] = Mathf.Min(s["damage"] * S.SDmg.V, 1e9f);
            s["speed"] *= S.SSpd.V;
            s["attack_speed"] *= S.SAtk.V;
            s["armor"] = Mathf.Min(s["armor"] + S.SArm.V, 95);
            s["scale"] *= S.SSize.V;
            __instance.target_scale = s["scale"];
            // The game just cut health down to the unchanged maximum.
            __instance.setHealth(__state);
        }
    }

    [HarmonyPatch(typeof(Actor), nameof(Actor.switchFavorite))]
    static class Fav { static void Postfix(Actor __instance) { if (S.Stat.On) __instance.setStatsDirty(); } }

    [HarmonyPatch(typeof(HotkeyLibrary), nameof(HotkeyLibrary.checkHotKeyActions))]
    static class Keys { static bool Prefix() => !Menu.Busy && !(Menu.Mouse && Input.mouseScrollDelta.y != 0); }

    [HarmonyPatch(typeof(ActorManager), nameof(ActorManager.calculateVisibleActors))]
    static class Paint
    {
        static void Postfix(ActorManager __instance)
        {
            if (!S.Tint.V && !S.Rainbow.V) return;
            var v = __instance.visible_units; var c = __instance.render_data.colors;
            for (int i = 0; i < v.count; i++)
            {
                var a = v.array[i];
                if (!W.Is(a, S.TintWho.V)) continue;
                var n = S.Rainbow.V ? Color.HSVToRGB(Mathf.Repeat(Time.unscaledTime * 0.3f + a.getID() % 97 * 0.13f, 1), 0.7f, 1) : S.TintC.C;
                n.a = c[i].a;
                c[i] = n;
            }
        }
    }
}
