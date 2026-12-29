using System;
using System.Collections.Generic;
using System.Linq;
using Microsoft.Xna.Framework;
using StardewModdingAPI;
using StardewValley;
using StardewValley.Characters;
using StardewValley.GameData.Tools;
using StardewValley.Locations;
using StardewValley.Menus;
using StardewValley.Monsters;
using StardewValley.Objects;
using StardewValley.TerrainFeatures;
using StardewValley.Tools;
using SObject = StardewValley.Object;

namespace StardewSense
{
    public static class Cheats
    {
        // On someone else's farm every cheat is off, so nobody can wreck a friend's save.
        public static bool Ok => Context.IsWorldReady && Context.IsMainPlayer;
        static bool Ready { get { if (!Ok) Hud.Log(Context.IsWorldReady ? "Only the farm's host can use this" : "Load a save first", new Rgb(1, 0.4f, 0.4f)); return Ok; } }
        static Farmer P => Game1.player;
        public static IInputHelper Input;

        static int lastMoney = -1, lastInterval;
        static bool noclip, zoomed, blinked, laddered;
        static float oldZoom, carry;

        public static void Say(string format, int count) { if (count >= 0) Hud.Log(string.Format(format, count)); }

        public static void Loaded()
        {
            lastMoney = -1; lastInterval = 0; carry = 0; noclip = zoomed = false;
            people = null; places = null; items = null; fish = null;
        }

        public static void BeforeTick()
        {
            if (Ok) Fishing.BeforeTick();
        }

        public static void Tick(uint t)
        {
            if (Context.IsWorldReady) Zoom();
            if (!Ok) return;

            if (S.God.V) P.health = P.maxHealth;
            if (S.Energy.V) { P.Stamina = P.MaxStamina; P.exhausted.Value = false; }
            if (S.Luck.V) P.team.sharedDailyLuck.Value = 0.1;
            if (S.Water.V && P.CurrentTool is WateringCan can) can.WaterLeft = can.waterCanMax;

            if (S.Noclip.On && !Game1.eventUp) P.ignoreCollisions = noclip = true;
            else if (noclip) { noclip = false; P.ignoreCollisions = false; }

            if (S.CashLock.V && lastMoney > P.Money) P.addUnearnedMoney(lastMoney - P.Money);
            lastMoney = P.Money;

            Clock();
            Fishing.Tick();

            if (S.Blink.On && !blinked && Context.IsPlayerFree) P.Position = Input.GetCursorPosition().Tile * 64;
            blinked = S.Blink.On;
            if (S.Ladder.On && !laddered && Context.IsPlayerFree) DropLadder();
            laddered = S.Ladder.On;

            if (S.Aura.On && t % 15 == 0) KillAura();
            if (S.AutoHarvest.On && t % 10 == 0 && Context.IsPlayerFree) Harvest();
            if (t % 30 == 0)
            {
                if (S.Instant.On) GrowCrops();
                if (S.AutoWater.V) WaterAll();
                if (S.Trees.V || S.Fruit.V) GrowTrees(S.Trees.V, S.Fruit.V);
                if (S.Machines.On) FinishMachines();
            }
            if (t % 60 != 0) return;
            if (S.Build.V) foreach (var l in Places()) foreach (var b in l.buildings) if (b.daysOfConstructionLeft.Value > 0 || b.daysUntilUpgrade.Value > 0) b.FinishConstruction();
            if (S.AutoPet.V || S.Happy.V || S.FastGrow.V) TendAnimals();
            if (S.GiftInf.V) foreach (var f in P.friendshipData.Values) { f.GiftsToday = 0; f.GiftsThisWeek = 0; }
        }

        static void Zoom()
        {
            if (S.Zoom.On)
            {
                if (!zoomed) { zoomed = true; oldZoom = Game1.options.desiredBaseZoomLevel; }
                Game1.options.desiredBaseZoomLevel = S.ZoomPct.V / 100;
            }
            else if (zoomed) { zoomed = false; Game1.options.desiredBaseZoomLevel = oldZoom; }
        }

        static void Clock()
        {
            if (S.Freeze.On) Game1.gameTimeInterval = 0;
            else if (S.Pace.V && Game1.gameTimeInterval > lastInterval)
            {
                carry += (Game1.gameTimeInterval - lastInterval) * S.PaceMul.V / 100;
                Game1.gameTimeInterval = lastInterval + (int)carry;
                carry -= (int)carry;
            }
            lastInterval = Game1.gameTimeInterval;
        }

        static List<GameLocation> Places()
        {
            var all = new List<GameLocation>();
            Utility.ForEachLocation(l => { all.Add(l); return true; });
            return all;
        }

        static IEnumerable<HoeDirt> Soil(GameLocation l) =>
            l.terrainFeatures.Values.OfType<HoeDirt>().Concat(l.objects.Values.OfType<IndoorPot>().Select(p => p.hoeDirt.Value)).ToList();

        public static int GrowCrops()
        {
            if (!Ready) return -1;
            int n = 0;
            foreach (var l in Places())
                foreach (var dirt in Soil(l))
                {
                    var c = dirt.crop;
                    if (c == null || c.dead.Value || c.forageCrop.Value || dirt.readyForHarvest() || l.IsOutdoors && !c.IsInSeason(l)) continue;
                    c.growCompletely();
                    // Wild seeds and tea saplings only turn into the real thing during the overnight update.
                    if (c.isWildSeedCrop() || c.replaceWithObjectOnFullGrown.Value != null) c.newDay(1);
                    n++;
                }
            return n;
        }

        public static int WaterAll()
        {
            if (!Ready) return -1;
            int n = 0;
            foreach (var l in Places())
                foreach (var dirt in Soil(l))
                    if (dirt.state.Value == 0) { dirt.state.Value = 1; n++; }
            return n;
        }

        static void Harvest()
        {
            if (P.isInventoryFull()) return;
            foreach (var dirt in Soil(P.currentLocation))
            {
                if (!dirt.readyForHarvest() || Vector2.Distance(dirt.Tile, P.Tile) > S.HarvestR.V) continue;
                if (dirt.crop.harvest((int)dirt.Tile.X, (int)dirt.Tile.Y, dirt, null, true)) dirt.destroyCrop(false);
            }
        }

        public static int GrowTrees(bool wild, bool fruit)
        {
            if (!Ready) return -1;
            int n = 0;
            foreach (var l in Places())
                foreach (var f in l.terrainFeatures.Values.ToList())
                {
                    if (wild && f is Tree t && t.growthStage.Value < 5 && !t.stump.Value) { t.growthStage.Value = 5; n++; }
                    if (!fruit || f is not FruitTree ft || ft.stump.Value) continue;
                    if (ft.growthStage.Value < 4) { ft.daysUntilMature.Value = 0; ft.growthStage.Value = 4; n++; }
                    while (ft.fruit.Count < 3 && ft.TryAddFruit()) { }
                }
            return n;
        }

        public static int FinishMachines()
        {
            if (!Ready) return -1;
            int n = 0;
            foreach (var l in Places())
                foreach (var o in l.objects.Values.ToList())
                {
                    if (o.heldObject.Value == null || o.readyForHarvest.Value || o is IndoorPot or CrabPot) continue;
                    if (o is Cask cask)
                    {
                        if (cask.heldObject.Value.Quality >= 4) continue;
                        cask.daysToMature.Value = 0;
                        cask.heldObject.Value.Quality = 4;
                        cask.MinutesUntilReady = 1;
                    }
                    if (o.MinutesUntilReady <= 0) continue;
                    o.minutesElapsed(o.MinutesUntilReady);
                    if (!o.readyForHarvest.Value) { o.MinutesUntilReady = 0; o.readyForHarvest.Value = true; }
                    n++;
                }
            return n;
        }

        public static void FillSilos()
        {
            if (!Ready) return;
            foreach (var l in Places()) if (l.GetHayCapacity() > l.piecesOfHay.Value) l.piecesOfHay.Value = l.GetHayCapacity();
            Hud.Log("Silos are full");
        }

        public static int CleanUp()
        {
            if (!Ready) return -1;
            var l = P.currentLocation;
            int n = 0;
            foreach (var (tile, o) in l.objects.Pairs.ToList())
                if (S.Clean.Has(0) && o.IsWeeds() || S.Clean.Has(1) && o.IsBreakableStone() || S.Clean.Has(2) && o.IsTwig()) { l.objects.Remove(tile); n++; }
            if (S.Clean.Has(3))
                foreach (var c in l.resourceClumps.Where(c => c is not GiantCrop).ToList()) { l.resourceClumps.Remove(c); n++; }
            if (S.Clean.Has(4))
                foreach (var (tile, f) in l.terrainFeatures.Pairs.ToList()) if (f is Tree { tapped.Value: false }) { l.terrainFeatures.Remove(tile); n++; }
            return n;
        }

        static void TendAnimals()
        {
            foreach (var l in Places())
                foreach (var a in l.animals.Values.ToList())
                {
                    if (S.AutoPet.V && !a.wasPet.Value)
                    {
                        a.wasPet.Value = true;
                        a.friendshipTowardFarmer.Value = Math.Min(1000, a.friendshipTowardFarmer.Value + 15);
                        a.happiness.Value = 255;
                        P.gainExperience(0, 5);
                    }
                    if (S.Happy.V) { a.fullness.Value = 255; a.happiness.Value = 255; }
                    if (S.FastGrow.V && a.isBaby()) a.growFully();
                }
        }

        public static void MaxAnimals()
        {
            if (!Ready) return;
            foreach (var l in Places()) foreach (var a in l.animals.Values) a.friendshipTowardFarmer.Value = 1000;
            Hud.Log("Every animal loves you");
        }

        public static void MaxPets()
        {
            if (!Ready) return;
            foreach (var l in Places()) foreach (var pet in l.characters.OfType<Pet>()) pet.friendshipTowardFarmer.Value = Pet.maxFriendship;
            Hud.Log("Your pets love you");
        }

        static List<NPC> people;
        static List<NPC> People => people ??= Utility.getAllVillagers().Where(n => n.CanSocialize).GroupBy(n => n.Name).Select(g => g.First()).OrderBy(n => n.displayName).ToList();
        public static IList<string> PeopleRows()
        {
            if (!Context.IsWorldReady) return Array.Empty<string>();
            return People.Select(n => $"{n.displayName} ({P.getFriendshipHeartLevelForNPC(n.Name)})").ToList();
        }

        static void Befriend(NPC n)
        {
            if (!P.friendshipData.TryGetValue(n.Name, out var f)) P.friendshipData.Add(n.Name, f = new Friendship());
            f.Points = Math.Min((int)S.Hearts.V, Utility.GetMaximumHeartsForCharacter(n)) * 250;
        }

        public static void SetHearts()
        {
            if (!Ready || S.People.Sel < 0 || S.People.Sel >= People.Count) return;
            var n = People[S.People.Sel];
            Befriend(n);
            Hud.Log($"{n.displayName} is at {P.getFriendshipHeartLevelForNPC(n.Name)} hearts");
        }

        public static void SetAllHearts()
        {
            if (!Ready) return;
            foreach (var n in People) Befriend(n);
            Hud.Log("Hearts set for everyone");
        }

        public static void Heal() { if (Ready) { P.health = P.maxHealth; P.Stamina = P.MaxStamina; } }

        public static void Backpack()
        {
            if (!Ready) return;
            while (P.MaxItems < 36) P.increaseBackpackSize(12);
            Hud.Log("Backpack is 36 slots");
        }

        static void KillAura()
        {
            int r = (int)S.AuraR.V * 64;
            var spot = P.StandingPixel;
            var w = P.CurrentTool as MeleeWeapon;
            // The last argument says it's a projectile, which skips the game's line of sight check.
            P.currentLocation.damageMonster(new Rectangle(spot.X - r, spot.Y - r, r * 2, r * 2), w?.minDamage.Value ?? 15, w?.maxDamage.Value ?? 25, false, P, true);
        }

        public static bool RawXp;
        public static void LevelUp(int skill, int levels)
        {
            if (!Ready) return;
            int target = Math.Min(10, P.GetUnmodifiedSkillLevel(skill) + levels);
            RawXp = true;
            P.gainExperience(skill, Farmer.getBaseExperienceForLevel(target) - P.experiencePoints[skill]);
            RawXp = false;
            Hud.Log($"{S.Skill.Items[skill]} is level {P.GetUnmodifiedSkillLevel(skill)}");
        }

        public static void LearnCrafting()
        {
            if (!Ready) return;
            foreach (string k in CraftingRecipe.craftingRecipes.Keys) P.craftingRecipes.TryAdd(k, 0);
            Hud.Log("Learned every crafting recipe");
        }

        public static void LearnCooking()
        {
            if (!Ready) return;
            foreach (string k in CraftingRecipe.cookingRecipes.Keys) P.cookingRecipes.TryAdd(k, 0);
            Hud.Log("Learned every cooking recipe");
        }

        public static void UpgradeTool()
        {
            if (!Ready) return;
            var old = P.CurrentTool;
            string next = old == null || old is MeleeWeapon ? null : Game1.toolData.FirstOrDefault(t => t.Value.ClassName == old.GetToolData()?.ClassName && t.Value.UpgradeLevel == old.UpgradeLevel + 1).Key;
            if (next == null) { Hud.Log("Hold a tool that can still be upgraded"); return; }
            var tool = ItemRegistry.Create<Tool>("(T)" + next);
            tool.UpgradeFrom(old);
            P.Items[P.CurrentToolIndex] = tool;
            Hud.Log("Upgraded to " + tool.DisplayName);
        }

        public static void FinishTool()
        {
            if (!Ready) return;
            if (P.toolBeingUpgraded.Value == null) { Hud.Log("Clint isn't working on anything"); return; }
            P.daysLeftForToolUpgrade.Value = 0;
            Hud.Log("Pick up your tool from Clint");
        }

        public static void AddMoney(int n)
        {
            if (!Ready) return;
            P.addUnearnedMoney(Math.Min(n, 2000000000 - P.Money));
            Hud.Log($"You have {P.Money:N0}g");
        }

        public static void SetMoney()
        {
            if (!Ready) return;
            if (!int.TryParse(S.CashText.V.Replace(",", ""), out int n) || n < 0) { Hud.Log("Type a number first"); return; }
            P.addUnearnedMoney(n - P.Money);
            lastMoney = n;
            Hud.Log($"You have {P.Money:N0}g");
        }

        public static void AddGems() { if (Ready) { P.QiGems += (int)S.Gems.V; Hud.Log($"You have {P.QiGems} Qi gems"); } }
        public static void AddCoins() { if (Ready) { P.clubCoins += (int)S.Coins.V; Hud.Log($"You have {P.clubCoins} casino coins"); } }
        public static void AddWalnuts()
        {
            if (!Ready) return;
            Game1.netWorldState.Value.GoldenWalnuts += (int)S.Nuts.V;
            Hud.Log($"You have {Game1.netWorldState.Value.GoldenWalnuts} golden walnuts");
        }

        public static void SetTime()
        {
            if (!Ready) return;
            Game1.timeOfDay = (int)S.Hour.V * 100;
            Game1.gameTimeInterval = lastInterval = 0;
        }

        public static readonly string[] WeatherNames = { "Sunny", "Rain", "Storm", "Snow", "Wind", "Green rain" };
        static readonly string[] weatherIds = { "Sun", "Rain", "Storm", "Snow", "Wind", "GreenRain" };
        public static void SetWeather(bool tomorrow)
        {
            if (!Ready) return;
            var w = Game1.netWorldState.Value.GetWeatherForLocation("Default");
            if (tomorrow)
            {
                w.WeatherForTomorrow = Game1.weatherForTomorrow = weatherIds[S.Tomorrow.V];
                Hud.Log("Tomorrow: " + WeatherNames[S.Tomorrow.V]);
                return;
            }
            int k = S.Today.V;
            w.Weather = weatherIds[k];
            Game1.isRaining = w.IsRaining = k is 1 or 2 or 5;
            Game1.isLightning = w.IsLightning = k == 2;
            Game1.isSnowing = w.IsSnowing = k == 3;
            Game1.isDebrisWeather = w.IsDebrisWeather = k == 4;
            Game1.isGreenRain = w.IsGreenRain = k == 5;
            if (k == 4) Game1.populateDebrisWeatherArray(); else Game1.debrisWeather.Clear();
            Game1.updateWeatherIcon();
        }

        static List<GameLocation> places;
        static List<GameLocation> Spots => places ??= Game1.locations.Where(l => l.Map != null && !l.Name.StartsWith("Cellar") && !l.Name.StartsWith("fishingGame") && l.Name != "Temp").OrderBy(l => l.DisplayName).ToList();
        public static IList<string> PlaceRows() => Context.IsWorldReady ? Spots.Select(l => l.DisplayName).ToList() : Array.Empty<string>();

        public static void Warp()
        {
            if (!Ready || S.Places.Sel < 0 || S.Places.Sel >= Spots.Count || !CanWarp()) return;
            var l = Spots[S.Places.Sel];
            int x = -1, y = -1;
            Utility.getDefaultWarpLocation(l.Name, ref x, ref y);
            if (x < 0)
            {
                // Most small rooms have no arrival tile listed, so arrive next to the way out.
                var w = l.warps.FirstOrDefault();
                (x, y) = w == null ? (l.Map.Layers[0].LayerWidth / 2, l.Map.Layers[0].LayerHeight / 2) : (Math.Clamp(w.X, 1, l.Map.Layers[0].LayerWidth - 2), Math.Clamp(w.Y - 1, 1, l.Map.Layers[0].LayerHeight - 2));
            }
            Game1.warpFarmer(l.NameOrUniqueName, x, y, 2);
        }

        static bool CanWarp()
        {
            if (Context.IsPlayerFree) return true;
            Hud.Log("Finish what you're doing first");
            return false;
        }

        public static void WarpHome() { if (Ready && CanWarp()) Game1.warpHome(); }
        public static void WarpMine() { if (Ready && CanWarp()) Game1.enterMine((int)S.Floor.V); }

        static void DropLadder()
        {
            if (P.currentLocation is not MineShaft mine) { Hud.Log("Ladders only work in the mines"); return; }
            var spot = Utility.getAdjacentTileLocationsArray(P.Tile).Where(t => mine.CanItemBePlacedHere(t)).Select(t => (Vector2?)t).FirstOrDefault();
            if (spot is Vector2 v) mine.createLadderDown((int)v.X, (int)v.Y);
            else Hud.Log("No room for a ladder here");
        }

        public static readonly string[] KindNames = { "Everything", "Objects", "Craftables", "Weapons", "Tools", "Rings and boots", "Clothes and hats", "Furniture", "Trinkets", "Walls and floors" };
        static readonly string[][] kinds = { null, new[] { "(O)" }, new[] { "(BC)" }, new[] { "(W)" }, new[] { "(T)" }, new[] { "(B)" }, new[] { "(S)", "(P)", "(H)", "(M)" }, new[] { "(F)" }, new[] { "(TR)" }, new[] { "(WP)", "(FL)" } };
        static List<(string Id, string Name)> items;
        static List<(string Id, string Name)> shown = new();
        static string[] shownRows = Array.Empty<string>();
        static string shownFor;

        public static IList<string> ItemRows()
        {
            if (!Context.IsWorldReady) return Array.Empty<string>();
            string want = S.ItemKind.V + S.ItemFind.V;
            if (items != null && want == shownFor) return shownRows;
            items ??= ItemRegistry.ItemTypes.SelectMany(d => d.GetAllIds().Select(id => ItemRegistry.GetData(d.Identifier + id)))
                .Where(d => d != null && !d.IsErrorItem && !string.IsNullOrWhiteSpace(d.DisplayName) && d.DisplayName != "???").Select(d => (d.QualifiedItemId, d.DisplayName)).OrderBy(d => d.DisplayName.TrimStart('\'')).ToList();
            var kind = kinds[S.ItemKind.V];
            shown = items.Where(i => i.Name.Contains(S.ItemFind.V, StringComparison.CurrentCultureIgnoreCase) && (kind == null || kind.Any(k => i.Id.StartsWith(k)) || S.ItemKind.V == 5 && ItemRegistry.GetData(i.Id).ObjectType == "Ring")).ToList();
            shownRows = shown.Select(i => i.Name).ToArray();
            shownFor = want;
            S.ItemList.Sel = 0; S.ItemList.Scroll = 0;
            return shownRows;
        }

        static void Hand(Item item)
        {
            string name = item.DisplayName; int n = item.Stack;
            var left = P.addItemToInventory(item);
            if (left != null) Game1.createItemDebris(left, P.getStandingPosition(), P.FacingDirection, P.currentLocation);
            Hud.Log(n > 1 ? $"Got {n} {name}" : "Got " + name);
        }

        public static void GiveItem()
        {
            if (!Ready || S.ItemList.Sel < 0 || S.ItemList.Sel >= shown.Count) return;
            string id = shown[S.ItemList.Sel].Id;
            var item = ItemRegistry.Create(id, 1, new[] { 0, 1, 2, 4 }[S.ItemQ.V]);
            item.Stack = Math.Min((int)S.ItemN.V, item.maximumStackSize());
            Hand(item);
        }

        public static void CopyHeld()
        {
            if (!Ready) return;
            if (P.CurrentItem == null) { Hud.Log("Hold something first"); return; }
            var copy = P.CurrentItem.getOne();
            copy.Stack = P.CurrentItem.Stack;
            Hand(copy);
        }

        static List<(string Id, string Name)> fish;
        static List<(string Id, string Name)> fishShown = new();
        static string[] fishRows = Array.Empty<string>();
        static string fishFor;
        public static IList<string> FishRows()
        {
            if (!Context.IsWorldReady) return Array.Empty<string>();
            if (fish != null && fishFor == S.FishFind.V) return fishRows;
            fish ??= DataLoader.Fish(Game1.content).Where(f => f.Value.Split('/')[1] != "trap").Select(f => ItemRegistry.GetData("(O)" + f.Key)).Where(d => d != null).Select(d => (d.QualifiedItemId, d.DisplayName)).OrderBy(d => d.DisplayName.TrimStart('\'')).ToList();
            fishShown = fish.Where(f => f.Name.Contains(S.FishFind.V, StringComparison.CurrentCultureIgnoreCase)).ToList();
            fishRows = fishShown.Select(f => f.Name).ToArray();
            fishFor = S.FishFind.V;
            S.FishList.Sel = 0; S.FishList.Scroll = 0;
            return fishRows;
        }
        public static string PickedFish { get { FishRows(); return S.FishList.Sel >= 0 && S.FishList.Sel < fishShown.Count ? fishShown[S.FishList.Sel].Id : null; } }
    }

    public static class Fishing
    {
        static BobberBar seen;
        static int wait;

        public static void BeforeTick()
        {
            if (Game1.player.CurrentTool is not FishingRod rod) return;
            if (rod.isTimingCast && (S.MaxCast.V || S.Cast.On)) { rod.castingPower = 1; rod.castingTimerSpeed = Math.Abs(rod.castingTimerSpeed); }
            if (S.FastBite.V && rod.isFishing && rod.timeUntilFishingBite > 0) rod.fishingBiteAccumulator = rod.timeUntilFishingBite + 1;
        }

        public static void Tick()
        {
            var p = Game1.player;
            if (wait > 0) wait--;

            if (Game1.activeClickableMenu is BobberBar bar) Minigame(bar); else seen = null;
            if (S.Loot.V && Game1.activeClickableMenu is ItemGrabMenu { source: ItemGrabMenu.source_fishingChest } chest) TakeAll(chest);

            if (p.CurrentTool is not FishingRod rod) return;
            if (S.Hook.V && rod.isFishing && rod.isNibbling && !rod.hit && !rod.isReeling && !rod.pullingOutOfWater)
                rod.DoFunction(p.currentLocation, (int)rod.bobber.X, (int)rod.bobber.Y, 1, p);
            if (S.Collect.V && rod.fishCaught && p.UsingTool) { rod.doneHoldingFish(p); wait = 20; }
            // doneHoldingFish recasts on its own if the mouse is held, which would fight with auto cast.
            if (S.Cast.On && wait == 0 && Context.IsPlayerFree && p.CanMove && !p.UsingTool && !rod.inUse() && p.Stamina > 10 && FacingWater(p))
            {
                rod.recastTimerMs = 0;
                p.BeginUsingTool();
                wait = 90;
            }
        }

        static bool FacingWater(Farmer p)
        {
            if (!p.currentLocation.canFishHere()) return false;
            var step = p.FacingDirection switch { 0 => new Point(0, -1), 1 => new Point(1, 0), 2 => new Point(0, 1), _ => new Point(-1, 0) };
            for (int i = 2; i <= 7; i++) if (p.currentLocation.isTileFishable(p.TilePoint.X + step.X * i, p.TilePoint.Y + step.Y * i)) return true;
            return false;
        }

        static void Minigame(BobberBar bar)
        {
            if (seen != bar)
            {
                seen = bar;
                if (S.Chest.V) { bar.treasure = true; bar.goldenTreasure |= S.Golden.V; if (Game1.player.CurrentTool is FishingRod rod) rod.goldenTreasure = bar.goldenTreasure; }
            }
            if (S.FishQ.V > 0) bar.fishQuality = new[] { 0, 1, 2, 4 }[S.FishQ.V];
            if (S.Catch.V == 0 || bar.fadeOut) return;
            if (S.Catch.V == 2)
            {
                bar.treasureCaught = bar.treasure;
                bar.distanceFromCatching = 1;
                return;
            }
            if (bar.treasure && !bar.treasureCaught && bar.treasureAppearTimer <= 0) bar.treasurePosition = bar.bobberPosition;
            bar.bobberBarPos = Math.Clamp(bar.bobberPosition + 30 - bar.bobberBarHeight / 2f, 0, 568 - bar.bobberBarHeight);
            bar.bobberBarSpeed = 0;
        }

        static void TakeAll(ItemGrabMenu menu)
        {
            var loot = menu.ItemsToGrabMenu.actualInventory;
            for (int i = loot.Count - 1; i >= 0; i--)
                if (loot[i] != null && Game1.player.addItemToInventoryBool(loot[i])) loot.RemoveAt(i);
            if (loot.All(i => i == null)) menu.exitThisMenu(false);
        }
    }
}
