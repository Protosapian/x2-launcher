using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace BoxSense
{
    public static class Spawner
    {
        // These only exist as part of something else and break the game when put down by hand.
        static readonly HashSet<string> never = new HashSet<string> { "living_house", "living_plants", "printer", "god_finger" };
        static readonly List<string>[] all = { new List<string>(), new List<string>(), new List<string>() };
        static readonly List<string> ids = new List<string>();
        static string seen;
        static bool was;
        static float next;

        static void Fill()
        {
            all[0].AddRange(AssetManager.actor_library.list.Where(a => !a.isTemplateAsset() && !a.is_boat && !never.Contains(a.id)).Select(a => a.id));
            all[1].AddRange(AssetManager.buildings.list.Where(b => !b.isTemplateAsset()).Select(b => b.id));
            all[2].AddRange(AssetManager.drops.list.Where(d => !d.isTemplateAsset()).Select(d => d.id));
            foreach (var l in all) l.Sort();
        }

        public static void Tick()
        {
            if (all[0].Count == 0) Fill();
            string want = S.SpK.V + S.Find.V;
            if (want != seen)
            {
                seen = want;
                ids.Clear();
                ids.AddRange(all[S.SpK.V].Where(i => W.Nice(i).ToLowerInvariant().Contains(S.Find.V.Trim().ToLowerInvariant())));
                S.Rows.Clear();
                S.Rows.AddRange(ids.Select(W.Nice));
                S.ItemL.Sel = 0; S.ItemL.Scroll = 0;
            }
            bool on = S.SpawnK.On;
            if (on && W.Cursor is WorldTile t && (!was || S.Keep.V && Time.unscaledTime >= next))
            {
                next = Time.unscaledTime + 1 / S.KeepV.V;
                At(t, !was);
            }
            was = on;
        }

        public static void Middle() { if (W.Middle is WorldTile t) At(t, true); }

        static void At(WorldTile c, bool say)
        {
            if (ids.Count == 0) return;
            string pick = ids[Mathf.Min(S.ItemL.Sel, ids.Count - 1)];
            int n = 0;
            for (int i = 0; i < S.Num.V; i++)
            {
                string id = S.Rand.V ? ids[Random.Range(0, ids.Count)] : pick;
                var o = i == 0 ? Vector2.zero : Random.insideUnitCircle * S.Spread.V;
                var t = W.M.GetTile(c.x + Mathf.RoundToInt(o.x), c.y + Mathf.RoundToInt(o.y));
                if (t == null) continue;
                if (!W.Owned(id)) { if (!S.Rand.V) { W.Need(id, W.Nice(id)); return; } continue; }
                if (S.SpK.V == 0 ? Unit(id, t) : S.SpK.V == 1 ? House(id, t) : W.M.drop_manager.spawn(t, id, 15) != null) n++;
            }
            if (say) Hud.Log(n == 0 ? "Couldn't put that here" : $"Spawned {n} {(S.Rand.V ? "random things" : W.Nice(pick))}");
        }

        static bool Unit(string id, WorldTile t)
        {
            if (W.M.units.Count >= S.Cap.V) { Hud.Log("Unit limit reached, raise it under Spawn"); return false; }
            if (id == "crabzilla")
            {
                ((SpawnEffect)EffectsLibrary.spawn("fx_spawn_big", t)).setEvent("crabzilla", t);
                return true;
            }
            var a = W.M.units.spawnNewUnit(id, t, false, true, 6, null, true, S.Adult.V);
            if (a == null) return false;
            if (t.zone.city is City city && a.isSapient() && !city.isNeutral() && city.isPossibleToJoin(a)) a.joinCity(city);
            if (S.SpGod.V) a.data.addFlag(W.GodFlag);
            if (S.SpFav.V && !a.isFavorite()) a.switchFavorite();
            if (S.SpMark.V) W.Marked.Add(a.getID());
            if (S.SpMax.V) Units.Max(a);
            return true;
        }

        static bool House(string id, WorldTile t)
        {
            var asset = AssetManager.buildings.get(id);
            if (asset.city_building && !t.zone.hasCity()) { Hud.Log("That one has to go inside a town"); return false; }
            return W.M.buildings.addBuilding(asset, t, true) != null;
        }

        public static void Reset() => was = false;
    }
}
