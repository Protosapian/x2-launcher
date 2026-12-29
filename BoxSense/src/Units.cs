using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace BoxSense
{
    public static class Units
    {
        public static bool Force;
        static readonly string[] good = { "tough", "strong", "fast", "agile", "regeneration", "genius", "eagle_eyed", "battle_reflexes", "arcane_reflexes", "super_health", "immortal", "immune", "poison_immune", "fire_proof", "freeze_proof", "acid_proof", "lucky", "strong_minded", "titan_lungs", "dash", "dodge", "block", "deflect_projectile", "backstep", "attractive", "fertile", "hard_skin" };
        static readonly string[] bad = { "crippled", "eyepatch", "skin_burns", "infected", "mush_spores", "tumor_infection", "plague", "madness", "death_mark", "fragile_health", "weak", "slow", "stupid", "unlucky", "clumsy", "soft_skin", "short_sighted", "infertile", "ugly", "gluttonous" };
        static readonly string[] sick = { "burning", "poisoned", "cough", "ash_fever", "cursed", "starving", "stunned", "frozen", "slowness", "drowning", "confused", "spell_silence", "tantrum", "possessed", "rage" };
        static readonly string[] mods = { "power5", "truth5", "protection5", "speed5", "balance5", "health5", "finesse5", "mastery5", "knowledge5", "sharpness5", "eternal" };
        static readonly string[] weapons = { "sword_adamantine", "axe_adamantine", "hammer_adamantine", "spear_adamantine", "bow_adamantine", "alien_blaster", "shotgun", "flame_sword", "flame_hammer", "ice_hammer" };

        static void Give(Actor a, string trait)
        {
            if (AssetManager.traits.has(trait)) a.addTrait(trait, true);
        }

        static void Gear(Actor a)
        {
            if (!a.canUseItems() || a.equipment == null) return;
            foreach (var id in new[] { weapons[S.Wep.V], "helmet_adamantine", "armor_adamantine", "boots_adamantine", "ring_adamantine", "amulet_adamantine" })
            {
                var asset = AssetManager.items.get(id);
                if (asset == null) continue;
                var item = World.world.items.generateItem(asset, a.kingdom, null, 1, a, 0, true);
                item.data.modifiers.Clear();
                foreach (var m in mods) if (AssetManager.items_modifiers.has(m)) item.addMod(m);
                item.initItem();
                a.equipment.setItem(item, a);
            }
        }

        static void Heal(Actor a)
        {
            foreach (var t in bad.Where(a.hasTrait).ToArray()) a.removeTrait(t);
            foreach (var s in sick.Where(a.hasStatus).ToArray()) a.finishStatusEffect(s);
            a.setMaxHealth(); a.setMaxMana(); a.setMaxStamina(); a.setMaxHappiness();
            a.setNutrition(a.getMaxNutrition());
            a.startColorEffect();
        }

        public static void Max(Actor a)
        {
            if (a.asset.can_level_up) a.data.level = Mathf.Max(a.data.level, 100);
            foreach (var k in new[] { "warfare", "diplomacy", "stewardship", "intelligence" }) a.data[k] = Mathf.Max(a.data[k], 100);
            if (Config.hasPremium)
            {
                foreach (var t in bad.Where(a.hasTrait).ToArray()) a.removeTrait(t);
                foreach (var t in good) Give(a, t);
                Gear(a);
            }
            a.event_full_stats = true;
            a.setNutrition(a.getMaxNutrition());
            a.setStatsDirty();
            a.startColorEffect();
        }

        public static void Kill(Actor a)
        {
            Force = true;
            try { a.getHitFullHealth(AttackType.Divine); if (a.isAlive() && a.hasHealth()) a.dieSimpleNone(); }
            finally { Force = false; }
        }

        public static void Throw(Actor a, Vector2 speed, float up)
        {
            up = Mathf.Max(up, 0.5f);
            a.addForce(speed.x / up, speed.y / up, up, true, true);
        }

        static readonly Dictionary<string, string> premium = new Dictionary<string, string> { ["Best gear"] = null, ["Make giant"] = null, ["Make tiny"] = null, ["Bless"] = null, ["Clone"] = "clone_rain", ["Turn into zombie"] = "zombie_infection", ["Turn into demon"] = "demon", ["Turn into mush"] = "mush_spores" };
        public static bool Can(string act) => !premium.TryGetValue(act, out var p) || (p == null ? W.NeedPremium(act) : W.Need(p, act));

        public static bool Do(string act, Actor a, WorldTile at)
        {
            if (!a.isAlive()) return false;
            switch (act)
            {
                case "Max out": Max(a); break;
                case "Best gear": if (!a.canUseItems()) return false; Gear(a); a.setStatsDirty(); break;
                case "Heal and cure": Heal(a); break;
                case "God mode on": a.data.addFlag(W.GodFlag); a.startColorEffect(); break;
                case "God mode off": a.data.removeFlag(W.GodFlag); break;
                case "Mark": W.Marked.Add(a.getID()); break;
                case "Unmark": W.Marked.Remove(a.getID()); break;
                case "Favorite": if (!a.isFavorite()) a.switchFavorite(); break;
                case "Make king":
                    if (!a.isKingdomCiv() || a.isKing()) return false;
                    if (a.isCityLeader()) a.city.removeLeader();
                    a.kingdom.removeKing(); a.kingdom.setKing(a); break;
                case "Make town leader":
                    if (!a.hasCity() || W.Boss(a)) return false;
                    a.city.removeLeader(); a.city.setLeader(a, true); break;
                case "Make warrior":
                    if (!a.hasCity() || W.Boss(a) || a.equipment == null || a.isBaby()) return false;
                    a.city.makeWarrior(a); break;
                case "Take control":
                    if (!a.canBePossessed()) return false;
                    ControllableUnit.setControllableCreatureAndSelected(a); break;
                case "Bring to cursor":
                    if (at == null || a.isInsideSomething()) return false;
                    a.cancelAllBeh(); a.spawnOn(at); a.dirty_current_tile = true; break;
                case "Shield": return a.addStatusEffect("shield", 120);
                case "Bless": Give(a, "blessed"); break;
                case "Drive mad": Give(a, "madness"); break;
                case "Stun": a.makeStunned(10); break;
                case "Freeze": return a.addStatusEffect("frozen", 20);
                case "Set on fire": return a.addStatusEffect("burning", 20);
                case "Launch into the air": Throw(a, Random.insideUnitCircle * 6, 8); break;
                case "Make giant": Give(a, "giant"); break;
                case "Make tiny": Give(a, "tiny"); break;
                case "Turn into zombie": a.addTrait("infected"); return ActionLibrary.turnIntoZombie(a);
                case "Turn into skeleton": a.addStatusEffect("cursed"); return ActionLibrary.turnIntoSkeleton(a);
                case "Turn into demon": return ActionLibrary.turnIntoDemon(a);
                case "Turn into mush": a.addTrait("mush_spores"); return ActionLibrary.turnIntoMush(a);
                case "Clone": return World.world.units.cloneUnit(a);
                case "Kill": Kill(a); break;
                case "Delete": ActionLibrary.removeUnit(a); break;
            }
            return true;
        }

        static string Act => S.Acts[S.ActL.Sel];

        public static void Group()
        {
            if (!Can(Act)) return;
            if (Act == "Bring to cursor") { Hud.Log("Use the key for that, with the mouse on the map"); return; }
            var all = W.Alive().Where(a => W.Is(a, S.To.V));
            if (Act == "Take control") all = all.Take(1);
            if (Act == "Clone") all = all.Take(500);
            int n = 0;
            foreach (var a in all.ToList()) if (Do(Act, a, null)) n++;
            Hud.Log($"{Act}: {n} unit{(n == 1 ? "" : "s")}");
        }

        static void One(string act)
        {
            var at = W.Cursor;
            if (at == null || !Can(act)) return;
            if (act == "Bring to cursor")
            {
                int n = W.Alive().Where(a => W.Is(a, S.To.V)).Count(a => Do(act, a, at));
                Hud.Log($"Brought {n} here");
                return;
            }
            var u = W.Closest(W.Mouse, 5);
            if (u == null) { Hud.Log("Nobody at the cursor"); return; }
            string name = u.getName();
            Hud.Log(Do(act, u, at) ? act + ": " + name : act + " doesn't work on " + name);
        }

        static string find;
        static readonly List<string> traits = new List<string>();
        public static void Trait(bool add)
        {
            if (!W.NeedPremium("Editing traits") || S.TList.Sel >= traits.Count) return;
            string id = traits[S.TList.Sel];
            int n = 0;
            foreach (var a in W.Alive().Where(a => W.Is(a, S.To.V)))
            {
                if (add ? !a.addTrait(id, true) : !a.hasTrait(id)) continue;
                if (!add) a.removeTrait(id);
                a.setStatsDirty();
                n++;
            }
            Hud.Log($"{(add ? "Gave" : "Took away")} {W.Nice(id)}: {n}");
        }

        static string state;
        static float check;
        static bool act, ctl;
        public static void Tick()
        {
            if (find != S.TFind.V)
            {
                find = S.TFind.V;
                traits.Clear();
                traits.AddRange(AssetManager.traits.list.Select(t => t.id).Where(t => W.Nice(t).Contains(find.Trim().ToLowerInvariant())).OrderBy(t => t));
                S.TRows.Clear();
                S.TRows.AddRange(traits.Select(W.Nice));
                S.TList.Sel = 0;
            }
            if (S.ActK.On && !act) One(Act);
            if (S.CtlK.On && !ctl) One("Take control");
            act = S.ActK.On; ctl = S.CtlK.On;

            if (Time.unscaledTime < check) return;
            check = Time.unscaledTime + 0.5f;
            string now = !S.Stat.On ? "off" : string.Join(" ", S.Who.V, S.SHp.V, S.SDmg.V, S.SSpd.V, S.SAtk.V, S.SArm.V, S.SSize.V, S.Who.V == 2 ? W.Marked.Count : 0);
            if (state != null && state != now) foreach (var a in W.Alive()) a.setStatsDirty();
            state = now;
        }

        public static void Reset() { W.Marked.Clear(); state = null; }
    }
}
