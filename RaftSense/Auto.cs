using System.Collections.Generic;
using System.Linq;
using HarmonyLib;
using UnityEngine;

namespace RaftSense
{
    public static class Auto
    {
        public static readonly List<Loot> Pulling = new List<Loot>();
        static float budget, stationT, farmT, eatT, chopT, netT, fishT, repairT, gearT;
        static bool casting, full;

        static readonly AccessTools.FieldRef<Throwable, Vector3> force = AccessTools.FieldRefAccess<Throwable, Vector3>("lastThrowForce");
        static readonly AccessTools.FieldRef<Bobber, Interval_Float> wait = AccessTools.FieldRefAccess<Bobber, Interval_Float>("waitTime");
        static readonly System.Reflection.MethodInfo reel = AccessTools.Method(typeof(FishingRod), "PullItemsFromSea");
        static readonly System.Reflection.MethodInfo honey = AccessTools.Method(typeof(BeeHive), "ButtonHarvestYield");
        static readonly Dictionary<Hook, Vector2> hooks = new Dictionary<Hook, Vector2>();
        static readonly Dictionary<Bobber, Vector2> bites = new Dictionary<Bobber, Vector2>();
        static readonly List<Slot> slots = new List<Slot>();
        static FishingRod rod;

        public static void Tick()
        {
            Pulling.Clear();
            if (!Game.Full || !Game.Alive) return;
            float t = Time.time;
            budget = Mathf.Min(budget + S.Rate.V * Time.deltaTime, Mathf.Max(1, S.Rate.V * 0.25f));
            if (S.Coll.On) Float();
            if (S.IslC2.On) Island();
            if (S.Dig.On) Dig();
            if (S.Chop.On && t > chopT) { chopT = t + 0.15f; Chop(); }
            if (S.Nets.On && t > netT) { netT = t + 1; Nets(); }
            if (t > gearT) { gearT = t + 0.5f; Gear(); }
            if (S.Fish.On && rod != null && rod.isActiveAndEnabled) Fish(t);
            if ((S.Cook.On || S.InstCook.V || S.FreeFuel.V || S.Tanks.V) && t > stationT) { stationT = t + 0.4f; Stations(); }
            if (t > eatT) { eatT = t + 0.6f; Meals(); }
            if (t > farmT) { farmT = t + 0.5f; Farm(); Animals(); }
            if (S.Fix.On && t > repairT) { repairT = t + 1; Repair(12); }
        }

        static bool Take(Loot l)
        {
            if (budget < 1 || Time.time < l.NextTry || l.P == null) return false;
            if (S.Full.V && !Game.Room(l.P))
            {
                if (!full) Hud.Log("Bag is full, collecting is paused", new Color(1, 0.6f, 0.3f));
                full = true;
                l.NextTry = Time.time + 2;
                return false;
            }
            full = false; budget--;
            l.NextTry = Time.time + 3;
            Vector3 at = l.T.position;
            if (l.P.pickupItemType == PickupItemType.Default) Game.Me.PickupScript.PickupItem(l.P, true, false);
            else Game.Me.PickupScript.PickupItemByType(l.P, true);
            Fx.Picked(at, S.PickFxC.C);
            return true;
        }

        static void Float()
        {
            float r = S.CollR.V * S.CollR.V;
            Vector3 me = Game.Pos;
            foreach (var l in Game.Loots)
            {
                if (l.K != Kind.Debris && l.K != Kind.Barrel && l.K != Kind.Quest || l.P == null || l.P.networkID == null || l.P.networkID.spawner == null || !l.Usable) continue;
                if (!S.CollF.Has(l.K == Kind.Debris ? 0 : l.K == Kind.Barrel ? 1 : 2)) continue;
                Vector3 d = me - l.T.position; float m = d.sqrMagnitude;
                if (m > r) continue;
                if (S.CollM.V == 1 || m < 9) { Take(l); continue; }
                if (S.Full.V && !Game.Room(l.P)) continue;
                Pulling.Add(l);
                d.y = 0;
                l.T.position += Vector3.ClampMagnitude(d.normalized * S.CollV.V * Time.deltaTime, d.magnitude);
            }
        }

        static void Island()
        {
            float r = S.IslCR.V * S.IslCR.V;
            foreach (var l in Game.Loots)
            {
                if (l.K != Kind.Island && !(l.K == Kind.Quest && S.IslQ.V) || !l.Usable || l.P.pickupItemType == PickupItemType.DomesticAnimal) continue;
                if ((l.T.position - Game.Pos).sqrMagnitude < r) Take(l);
            }
        }

        static void Dig()
        {
            float r = S.DigR.V * S.DigR.V;
            foreach (var l in Game.Loots)
            {
                if (l.K != Kind.Treasure || l.T == null || (l.T.position - Game.Pos).sqrMagnitude > r || Time.time < l.NextTry) continue;
                if (l.Chest.IsBuried)
                {
                    l.NextTry = Time.time + 0.25f;
                    l.Chest.SendNetworkProgressExcevation(1);
                    Fx.Picked(l.T.position + Vector3.up * 0.3f, S.LTreasureC.C);
                }
                else if (l.P != null && l.P.gameObject.activeInHierarchy) Take(l);
            }
        }

        static void Chop()
        {
            Loot best = null; float r = S.ChopR.V * S.ChopR.V;
            foreach (var l in Game.Loots)
            {
                if (l.K != Kind.Tree || !l.Usable || !l.P.canBePickedUp) continue;
                float d = (l.T.position - Game.Pos).sqrMagnitude;
                if (d < r) { r = d; best = l; }
            }
            if (best == null || S.Full.V && !Game.Room(best.P)) return;
            Vector3 at = best.T.position + Vector3.up;
            var m = new Message_AxeHit(Messages.AxeHit, Game.Me, Game.Me.steamID) { treeObjectIndex = (int)best.Tree.PickupNetwork.ObjectIndex, HitPoint = at, HitNormal = Vector3.up };
            best.Tree.Harvest(Game.Bag);
            Game.Send(m);
            Fx.Picked(at, S.LTreeC.C);
        }

        static void Nets()
        {
            foreach (var p in Game.Pieces)
            {
                if (p.B == null || p.Net == null || p.Net.itemCollector == null || p.Net.itemCollector.collectedItems.Count == 0) continue;
                if (S.Full.V && !p.Net.itemCollector.collectedItems.All(i => i == null || Game.Room(i.PickupItem))) continue;
                Game.Me.PickupScript.PickupItemByType(p.Net, true);
                Fx.Picked(p.B.transform.position, S.PickFxC.C);
            }
        }

        static void Gear()
        {
            foreach (var h in Game.Me.GetComponentsInChildren<Hook>(true))
            {
                if (!hooks.TryGetValue(h, out var o)) hooks[h] = o = new Vector2(h.pullSpeed, h.gatherTime);
                h.pullSpeed = o.x * (S.HookPull.V ? S.HookMul.V / 100 : 1);
                h.gatherTime = S.HookFast.V ? 0.02f : o.y;
            }
            rod = Game.Me.GetComponentInChildren<FishingRod>();
            if (rod == null || rod.bobber == null) return;
            var w = wait(rod.bobber);
            if (!bites.TryGetValue(rod.bobber, out var b)) bites[rod.bobber] = b = new Vector2(w.minValue, w.maxValue);
            w.minValue = S.Bite.V ? 0.3f : b.x; w.maxValue = S.Bite.V ? 0.6f : b.y;
        }

        static void Fish(float t)
        {
            var thr = rod.GetComponent<Throwable>();
            if (thr == null || thr.IsLocked || CanvasHelper.ActiveMenu != MenuType.None || Menu.Open) return;
            if (rod.bobber.FishIsOnHook)
            {
                if (S.Full.V && Game.Bag.FindSuitableSlot() == null) return;
                Vector3 at = rod.bobber.transform.position;
                reel.Invoke(rod, null);
                Fx.Picked(at, S.PickFxC.C);
                casting = false; fishT = t + 1.1f;
                return;
            }
            if (!thr.InHand) { casting = false; return; }
            if (t < fishT || !thr.CanThrow) return;
            if (!casting)
            {
                casting = true; fishT = t + 0.6f;
                Game.Me.Animator.anim.SetBool("HookThrow", true);
                rod.rodAnimator.SetBool("HookThrow", true);
                return;
            }
            float k = S.FishF.V / 100; var c = Game.Me.Camera.transform;
            force(thr) = c.forward * (k * thr.throwForceMultiplier.z) + c.right * (k * thr.throwForceMultiplier.x) + Vector3.up * (k * thr.throwForceMultiplier.y);
            if (thr.thrownByAnimationEvent) thr.Action_OnThrow?.Invoke(); else thr.Animation_HookThrow();
            casting = false; fishT = t + 3;
        }

        static void Stations()
        {
            foreach (var p in Game.Pieces)
            {
                if (p.B == null) continue;
                if (S.Tanks.V && p.Tanks != null) foreach (var k in p.Tanks) if (k != null && k.CurrentTankAmount < k.maxCapacity * 0.9f) k.ModifyTankRPC(k.maxCapacity, null);
                var s = p.Stand;
                if (s == null) continue;
                bool pure = s is Block_CookingStand_Purifier, smelt = s is Block_CookingStand_Smelter;
                if (S.FreeFuel.V && s.fuel != null && s.fuel.GetFuelCount() < s.fuel.MaxFuel)
                {
                    int add = s.fuel.MaxFuel - s.fuel.GetFuelCount();
                    s.fuel.AddFuel(add);
                    Game.Send(new Message_CookingStand_IncrementFuel(Messages.CookingStand_IncrementFuel, Game.Net.NetworkIDManager, Game.Me.steamID, s, add));
                }
                if (S.InstCook.V) foreach (var c in s.cookingSlots) if (c != null && c.CurrentItem != null && !c.FakeSlot && !c.IsComplete) c.ForceSetTimer(c.CurrentItem.settings_cookable.CookingTime + 1);
                if (!S.Cook.On || !S.CookF.Has(pure ? 2 : smelt ? 1 : 0)) continue;
                if (S.CookD.Has(2))
                    foreach (var c in s.cookingSlots)
                        if (c != null && c.IsComplete && !c.FakeSlot && c.CurrentItem != null) { if (pure) Pour(s, c); else Collect(s, c); }
                if (S.CookD.Has(1) && !S.FreeFuel.V && s.fuel != null && !s.fuel.HasMaxFuel() && Game.Bag.GetItemCount(s.fuel.fuelItem) > S.CookKeep.V)
                {
                    Game.Send(new Message_CookingStand_IncrementFuel(Messages.CookingStand_IncrementFuel, Game.Net.NetworkIDManager, Game.Me.steamID, s, 1));
                    s.fuel.AddFuel(1);
                    Game.Bag.RemoveItem(s.fuel.fuelItem.UniqueName, 1);
                }
                if (S.CookD.Has(0)) Fill(s);
            }
        }

        static void Collect(Block_CookingStand s, CookingSlot c)
        {
            var r = c.CurrentItem.settings_cookable.CookingResult;
            if (r == null || r.item == null || S.Full.V && !Game.Room(r.item)) return;
            Game.Send(new Message_CookingStand_Collect(Messages.CookingStand_CollectItem, Game.Net.NetworkIDManager, Game.Me.steamID, s, c));
            s.CollectItem(c, Game.Me);
            Fx.Picked(s.transform.position + Vector3.up * 0.5f, S.StationC.C);
        }

        static IEnumerable<Slot> Used()
        {
            slots.Clear();
            foreach (var s in Game.Bag.allSlots) if (s != null && s.active && !s.IsEmpty && s.itemInstance != null && s.itemInstance.Valid) slots.Add(s);
            return slots;
        }

        static void Pour(Block_CookingStand s, CookingSlot c)
        {
            var made = c.CurrentItem.settings_cookable.CookingResult.item.settings_consumeable.FoodType;
            Slot into = Used().FirstOrDefault(x => x.itemInstance.settings_consumeable.FoodForm == FoodForm.Fluid && x.itemInstance.settings_consumeable.FoodType == made && !x.itemInstance.HasMaxUses && x.itemInstance.Amount == 1);
            if (into != null) into.IncrementUses(1);
            else
            {
                Slot empty = slots.FirstOrDefault(x => x.itemInstance.settings_consumeable.FoodForm == FoodForm.Fluid && x.itemInstance.settings_consumeable.FoodType == FoodType.None && x.itemInstance.settings_cookable.CookingResult?.item != null);
                if (empty == null) return;
                var item = empty.itemInstance.settings_cookable.CookingResult.item;
                if (empty.itemInstance.Amount > 1)
                {
                    var spare = Game.Bag.FindSuitableSlot();
                    if (spare == null) return;
                    empty.RemoveItem(1); empty = spare;
                }
                empty.SetItem(item, 1);
                empty.SetUses(1);
                Game.Bag.hotbar.ReselectCurrentSlot();
            }
            Game.Send(new Message_CookingStand_Collect(Messages.CookingStand_CollectItem, Game.Net.NetworkIDManager, Game.Me.steamID, s, c));
            (c.connectedSlot ?? c).ResetSlot();
            Fx.Picked(s.transform.position + Vector3.up * 0.5f, S.StationC.C);
        }

        static void Fill(Block_CookingStand s)
        {
            foreach (var x in Used())
            {
                var item = x.itemInstance.baseItem;
                if (item.settings_cookable == null || item.settings_cookable.CookingSlotsRequired < 1) continue;
                bool salt = item.settings_consumeable.FoodType == FoodType.SaltWater;
                if (!salt && Game.Bag.GetItemCount(item) <= S.CookKeep.V) continue;
                var free = s.GetCookingSlotsForItem(item);
                if (free == null || free.Length == 0) continue;
                Game.Send(new Message_CookingStand_Insert(Messages.CookingStand_InsertItem, Game.Net.NetworkIDManager, Game.Me.steamID, s, item, free));
                free[0].StartCooking(item, free);
                x.IncrementUses(-1);
                return;
            }
        }

        static void Meals()
        {
            if (S.Bottles.V)
                foreach (var x in Used())
                {
                    var i = x.itemInstance;
                    if (i.settings_consumeable.FoodForm != FoodForm.Fluid) continue;
                    if (i.settings_consumeable.FoodType == FoodType.Water && i.settings_consumeable.ThirstYield > 0 && !i.HasMaxUses && i.BaseItemMaxUses > 1) { i.SetUsesToMax(); x.RefreshComponents(); }
                    else if (i.settings_consumeable.FoodType == FoodType.None && i.Amount == 1 && i.settings_cookable.CookingResult?.item != null && i.settings_cookable.CookingResult.item.settings_consumeable.FoodType == FoodType.Water)
                    {
                        x.SetItem(i.settings_cookable.CookingResult.item, 1);
                        x.itemInstance.SetUsesToMax(); x.RefreshComponents();
                        if (x == Game.Held) Game.Bag.hotbar.ReselectCurrentSlot();
                    }
                }
            var st = Game.Me.Stats;
            if (S.Eat.On && st.stat_hunger.Normal.NormalValue * 100 < S.EatAt.V)
                Swallow(Used().Where(x => Is(x, FoodType.Food) && (S.EatRaw.V || !x.itemInstance.settings_consumeable.IsRaw) && x.itemInstance.settings_consumeable.HungerYield > 0).OrderByDescending(x => x.itemInstance.settings_consumeable.HungerYield).FirstOrDefault());
            if (S.Drink.On && st.stat_thirst.Normal.NormalValue * 100 < S.DrinkAt.V)
                Swallow(Used().Where(x => x.itemInstance.settings_consumeable.FoodType != FoodType.SaltWater && x.itemInstance.settings_consumeable.FoodType != FoodType.None && !x.itemInstance.settings_consumeable.IsRaw && x.itemInstance.settings_consumeable.ThirstYield > 0).OrderByDescending(x => x.itemInstance.settings_consumeable.ThirstYield).FirstOrDefault());
        }

        static bool Is(Slot x, FoodType f) => x.itemInstance.settings_consumeable.FoodType == f;

        static void Swallow(Slot x)
        {
            if (x == null) return;
            var item = x.itemInstance.baseItem;
            Game.Me.Stats.Consume(item);
            Game.Send(new Message_Consume(Messages.Consume, Game.Me, item));
            x.IncrementUses(-1);
            if (x == Game.Held) Game.Bag.hotbar.ReselectCurrentSlot();
            Hud.Log("Had some " + item.settings_Inventory.DisplayName);
        }

        static void Farm()
        {
            if (!(S.Crop.On || S.Harv.On || S.Plant.On || S.Grow.V)) return;
            var pm = Game.Me.PlantManager;
            foreach (var plot in PlantManager.allCropplots)
            {
                if (plot == null || !plot.hasBeenPlaced) continue;
                if (S.Crop.On && plot.SlotsNeedWater()) { Game.Send(new Message_WaterCrop(Messages.PlantManager_WaterPlant, pm, plot, false)); pm.WaterCropplot(plot, false); }
                foreach (var g in plot.plantationSlots)
                {
                    var p = g.plant;
                    if (!g.busy || p == null) continue;
                    if (S.Grow.V && !p.FullyGrown()) p.SetGrowTimer(float.MaxValue);
                    if (!S.Harv.On || !p.FullyGrown() || !p.harvestable || !p.playerCanHarvest || S.Full.V && p.pickupComponent != null && !Game.Room(p.pickupComponent)) continue;
                    Vector3 at = p.transform.position;
                    Game.Send(new Message_HarvestPlant(Messages.PlantManager_HarvestPlant, pm, p, true));
                    pm.Harvest(p, true);
                    Fx.Picked(at, S.LIslandC.C);
                    break;
                }
                if (!S.Plant.On || plot.IsFull) continue;
                foreach (var x in Used())
                {
                    var item = x.itemInstance.baseItem;
                    var seed = plot.AcceptsPlantType(item) ? pm.GetPlantByIndex(item.UniqueIndex) : null;
                    if (seed == null) continue;
                    uint id = SaveAndLoad.GetUniqueObjectIndex();
                    if (!pm.PlantSeed(plot, seed, id, false)) break;
                    Game.Send(new Message_PlantSeed(Messages.PlantManager_PlantSeed, pm, plot, seed, false) { plantObjectIndex = id });
                    x.RemoveItem(1);
                    if (x == Game.Held) Game.Bag.hotbar.ReselectCurrentSlot();
                    break;
                }
            }
        }

        static void Animals()
        {
            foreach (var a in Game.Animals)
            {
                if (a.Dead || !(a.B is AI_NetworkBehaviour_Domestic pet) || !pet.IsTamed) continue;
                if (S.Feed.V && pet.HungerTimer < 600) pet.HungerTimer = 600;
                if (!S.Milk.On || !(pet is AI_NetworkBehaviour_Domestic_Resource d) || d.Resource == null || !d.Resource.HasResource || !d.Resource.IsReady) continue;
                var gives = d.Resource.resource.resource;
                if (gives == null || S.Full.V && !Game.Room(gives)) continue;
                if (gives.UniqueName == "Bucket_Milk")
                {
                    if (Game.Bag.GetItemCount("Bucket") == 0) continue;
                    Game.Bag.RemoveItem("Bucket", 1);
                }
                d.Resource.HarvestResource();
                Game.Bag.AddItem(gives.UniqueName, 1);
                Fx.Picked(a.Mid, S.EPassiveC.C);
            }
            if (!S.Honey.On) return;
            foreach (var p in Game.Pieces) if (p.B != null && p.Hive != null && p.Hive.CurrentHoneyLevel != null) honey.Invoke(p.Hive, null);
            foreach (var n in BirdsNest.AllNests)
            {
                if (n == null) continue;
                if (n.HasEgg) { Game.Send(new Message_NetworkBehaviour_SteamID(Messages.BirdsNest_PickupEgg, n, Game.Me.steamID)); n.PickupEgg(Game.Me); }
                if (n.HasFeather) { Game.Send(new Message_NetworkBehaviour_SteamID(Messages.BirdsNest_PickupFeather, n, Game.Me.steamID)); n.PickupFeather(Game.Me); }
            }
        }

        public static int Repair(int max)
        {
            int n = 0;
            foreach (var p in Game.Pieces)
            {
                if (p.B == null || p.B.NormalizedHealth >= 1) continue;
                p.B.Repair(p.B.MaxHealth);
                if (++n >= max) break;
            }
            return n;
        }

        public static void Reset() { Pulling.Clear(); hooks.Clear(); bites.Clear(); rod = null; casting = full = false; stationT = farmT = eatT = chopT = netT = fishT = repairT = gearT = 0; }
    }
}
