using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace BoxSense
{
    public static class Sky
    {
        static WorldTimeScaleAsset mine, before;
        static readonly List<string> ages = new List<string>();
        static readonly KeyValuePair<Check, DebugOption>[] flags =
        {
            new KeyValuePair<Check, DebugOption>(S.FBuild, DebugOption.CityFastConstruction),
            new KeyValuePair<Check, DebugOption>(S.FUp, DebugOption.CityFastUpgrades),
            new KeyValuePair<Check, DebugOption>(S.FPop, DebugOption.CityFastPopGrowth),
            new KeyValuePair<Check, DebugOption>(S.FZone, DebugOption.CityFastZonesGrowth),
            new KeyValuePair<Check, DebugOption>(S.FRes, DebugOption.CityInfiniteResources),
            new KeyValuePair<Check, DebugOption>(S.FHouse, DebugOption.CityUnlimitedHouses),
        };
        static readonly bool[] set = new bool[6];
        static float slow;
        static bool cap;

        public static bool Changed => mine != null && Config.time_scale_asset == mine;
        public static string Text => (S.Slow.On ? S.SlowV : S.SpdV).Text;

        public static void Tick()
        {
            if (ages.Count == 0)
            {
                ages.AddRange(AssetManager.era_library.list.Select(a => a.id));
                S.Ages.AddRange(ages.Select(a => W.Nice(a.StartsWith("age_") ? a.Substring(4) : a)));
            }

            bool on = S.Slow.On || S.Spd.On && W.Need("clock", "Time speed");
            if (on)
            {
                if (mine == null) mine = new WorldTimeScaleAsset { id = "boxsense", path_icon = AssetManager.time_scales.get("x5").path_icon, locale_key = AssetManager.time_scales.get("x5").locale_key };
                float v = S.Slow.On ? S.SlowV.V : S.SpdV.V;
                // The game's own fastest setting is 20 per tick; past that it breaks movement, so go up in ticks.
                mine.ticks = Mathf.CeilToInt(v / 20);
                mine.multiplier = v / mine.ticks;
                mine.conway_ticks = Mathf.Clamp(Mathf.RoundToInt(v), 1, 40);
                if (Config.time_scale_asset != mine) { before = Config.time_scale_asset; Config.setWorldSpeed(mine, false); }
            }
            else if (Changed) Config.setWorldSpeed(before ?? AssetManager.time_scales.get("x1"), false);

            for (int i = 0; i < flags.Length; i++)
                if (flags[i].Key.V != set[i]) DebugConfig.setOption(flags[i].Value, set[i] = flags[i].Key.V);

            if (S.KCap.On && !cap) Take();
            cap = S.KCap.On;

            if (Time.unscaledTime < slow) return;
            slow = Time.unscaledTime + 1;
            if (S.AgeK.V && S.AgeL.Sel < ages.Count && World.world_era != null && World.world_era.id != ages[S.AgeL.Sel]) Age(false);
            if (S.KPeaceA.V && W.M.wars.Any(w => !w.hasEnded())) W.M.wars.stopAllWars();
        }

        public static void Age(bool say)
        {
            if (S.AgeL.Sel >= ages.Count) return;
            W.M.era_manager.setCurrentAge(AssetManager.era_library.get(ages[S.AgeL.Sel]));
            if (say) Hud.Log("Now it's the age of " + S.Ages[S.AgeL.Sel]);
        }

        static Kingdom Best(City c)
        {
            var marked = W.Marked.Select(i => W.M.units.get(i)).FirstOrDefault(a => a != null && a.isAlive() && a.isKingdomCiv())?.kingdom;
            return marked ?? W.M.kingdoms.Where(k => k.isAlive() && k.isCiv() && k != c.kingdom).OrderByDescending(k => k.countCities()).FirstOrDefault();
        }

        static void Take()
        {
            if (!(W.Cursor?.zone.city is City c)) { Hud.Log("No town at the cursor"); return; }
            var to = Best(c);
            if (to == null || to == c.kingdom) { Hud.Log("No other kingdom to give it to"); return; }
            c.joinAnotherKingdom(to, true);
            Hud.Log($"{c.name} now belongs to {to.name}");
        }

        public static void War()
        {
            var all = W.M.kingdoms.Where(k => k.isAlive() && k.isCiv() && k.countCities() > 0).ToList();
            var type = AssetManager.war_types_library.get("normal");
            int n = 0;
            for (int i = 0; i < all.Count; i++)
                for (int j = i + 1; j < all.Count && n < 60; j++)
                    if (!W.M.wars.isInWarWith(all[i], all[j])) { W.M.wars.newWar(all[i], all[j], type); n++; }
            Hud.Log(n == 0 ? "No kingdoms left to fight" : $"Started {n} wars");
        }

        public static void Peace() { W.M.wars.stopAllWars(); Hud.Log("Every war is over"); }

        public static void Resources()
        {
            int n = 0;
            foreach (var c in W.M.cities.Where(c => c.isAlive()).ToList())
            {
                foreach (var r in AssetManager.resources.list.Where(r => !r.isTemplateAsset())) c.addResourcesToRandomStockpile(r.id, 999);
                n++;
            }
            Hud.Log($"Filled up {n} towns");
        }

        public static bool Improve(Building b)
        {
            if (!b.isAlive() || b.isRuin()) return false;
            if (b.isUnderConstruction()) { b.completeConstruction(); b.initAnimationData(); return true; }
            return b.upgradeBuilding();
        }

        static List<Building> Houses => W.M.buildings.getSimpleList().Where(b => b.isAlive()).ToList();
        public static void Finish() { int n = Houses.Where(b => b.isUnderConstruction()).Count(Improve); Hud.Log($"Finished {n} buildings"); }
        public static void Upgrade() { int n = Houses.Where(b => b.asset.city_building && !b.isUnderConstruction()).Count(Improve); Hud.Log($"Upgraded {n} buildings"); }
        public static void Ruins()
        {
            var r = Houses.Where(b => b.isRuin()).ToList();
            foreach (var b in r) b.startDestroyBuilding();
            Hud.Log($"Removed {r.Count} ruins");
        }

        public static void Fires()
        {
            foreach (var t in W.M.tiles_list) if (t.isOnFire()) t.stopFire();
            foreach (var a in W.Alive()) if (a.hasStatus("burning")) a.finishStatusEffect("burning");
            Hud.Log("Put out every fire");
        }

        public static void Cull(bool animals)
        {
            var l = W.Alive().Where(a => !a.isKingdomCiv() && !a.asset.is_boat && !a.asset.civ && !a.isFavorite() && a.isAnimal() == animals).ToList();
            foreach (var a in l) Units.Kill(a);
            Hud.Log($"Killed {l.Count} {(animals ? "animals" : "monsters")}");
        }
    }
}
