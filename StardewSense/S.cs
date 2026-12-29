using System;
using System.Linq;
using StardewModdingAPI;

namespace StardewSense
{
    // Static initializers run top to bottom, so this order is also the order of the menu.
    public static class S
    {
        static readonly Tab tPlayer = Opts.Tab("Player");
        static readonly Group g1 = tPlayer.Group("Player", 0, 0.62f);
        public static readonly Check God = g1.Check("God mode");
        public static readonly Check Energy = g1.Check("Infinite energy");
        public static readonly Check Speed = g1.Check("Speed").Key(BindMode.AlwaysOn);
        public static readonly Slider SpeedMul = g1.Slider("Speed amount", 200, 50, 800, "%", 25).When(() => Speed.V);
        public static readonly Check Noclip = g1.Check("Walk through walls").Key(BindMode.Toggle, SButton.F6);
        public static readonly Check Magnet = g1.Check("Item magnet");
        public static readonly Slider MagnetR = g1.Slider("Magnet range", 15, 2, 60, " tiles").When(() => Magnet.V);
        public static readonly Check InfItems = g1.Check("Held items never run out");
        public static readonly Check Water = g1.Check("Watering can stays full");
        public static readonly Check Luck = g1.Check("Best luck every day");
        public static readonly Button Heal = g1.Button("Fill health and energy", Cheats.Heal);
        public static readonly Button Bag = g1.Button("Biggest backpack", Cheats.Backpack);

        static readonly Group g2 = tPlayer.Group("Combat", 0, 0.38f);
        public static readonly Check OneHit = g2.Check("One hit kills");
        public static readonly Check Dmg = g2.Check("Damage multiplier").When(() => !OneHit.V);
        public static readonly Slider DmgMul = g2.Slider("Damage", 200, 100, 2000, "%", 50).When(() => Dmg.V && !OneHit.V);
        public static readonly Check Aura = g2.Check("Kill aura").Key(BindMode.AlwaysOn);
        public static readonly Slider AuraR = g2.Slider("Kill aura range", 4, 1, 20, " tiles").When(() => Aura.V);

        static readonly Group g3 = tPlayer.Group("Skills", 1, 0.55f);
        public static readonly Check Xp = g3.Check("XP multiplier");
        public static readonly Slider XpMul = g3.Slider("XP", 3, 2, 50, "x").When(() => Xp.V);
        public static readonly Combo Skill = g3.Combo("Skill", 0, "Farming", "Fishing", "Foraging", "Mining", "Combat");
        public static readonly Button SkillUp = g3.Button("Add one level", () => Cheats.LevelUp(Skill.V, 1));
        public static readonly Button SkillAll = g3.Button("Max every skill", () => { for (int i = 0; i < 5; i++) Cheats.LevelUp(i, 10); });
        static readonly Note n1 = g3.Note("Sleep to pick your professions");

        static readonly Group g4 = tPlayer.Group("Recipes", 1, 0.45f);
        public static readonly Button Craft = g4.Button("Learn all crafting", Cheats.LearnCrafting);
        public static readonly Button Cook = g4.Button("Learn all cooking", Cheats.LearnCooking);
        public static readonly Button ToolUp = g4.Button("Upgrade held tool", Cheats.UpgradeTool);
        public static readonly Button ToolNow = g4.Button("Finish blacksmith job", Cheats.FinishTool);

        static readonly Tab tMoney = Opts.Tab("Money");
        static readonly Group g5 = tMoney.Group("Money", 0, 1f);
        public static readonly Slider Cash = g5.Slider("Amount", 100000, 1000, 1000000, "g", 1000);
        public static readonly Button CashAdd = g5.Button("Add money", () => Cheats.AddMoney((int)Cash.V));
        static readonly Note n2 = g5.Note("Or type an exact amount");
        public static readonly TextBox CashText = g5.Text("Exact money");
        public static readonly Button CashSet = g5.Button("Set money", Cheats.SetMoney);
        public static readonly Check CashLock = g5.Check("Money never goes down");
        public static readonly Check Sell = g5.Check("Sell for more");
        public static readonly Slider SellMul = g5.Slider("Sell price", 2, 2, 50, "x").When(() => Sell.V);

        static readonly Group g6 = tMoney.Group("Other money", 1, 1f);
        public static readonly Slider Gems = g6.Slider("Qi gems", 50, 5, 1000, "", 5);
        public static readonly Button GemsAdd = g6.Button("Add Qi gems", Cheats.AddGems);
        public static readonly Slider Coins = g6.Slider("Casino coins", 5000, 100, 100000, "", 100);
        public static readonly Button CoinsAdd = g6.Button("Add casino coins", Cheats.AddCoins);
        public static readonly Slider Nuts = g6.Slider("Golden walnuts", 10, 1, 130);
        public static readonly Button NutsAdd = g6.Button("Add golden walnuts", Cheats.AddWalnuts);

        static readonly Tab tFarm = Opts.Tab("Farm");
        static readonly Group g7 = tFarm.Group("Crops", 0, 0.62f);
        public static readonly Check Instant = g7.Check("Instant crops").Key(BindMode.AlwaysOn);
        public static readonly Check AutoWater = g7.Check("Auto water");
        public static readonly Check AutoHarvest = g7.Check("Auto harvest").Key(BindMode.AlwaysOn);
        public static readonly Slider HarvestR = g7.Slider("Harvest range", 6, 1, 50, " tiles").When(() => AutoHarvest.V);
        public static readonly Check AnySeason = g7.Check("Crops grow in any season");
        public static readonly Button GrowNow = g7.Button("Grow all crops now", () => Cheats.Say("Grew {0} crops", Cheats.GrowCrops()));
        public static readonly Button WaterNow = g7.Button("Water everything now", () => Cheats.Say("Watered {0} tiles", Cheats.WaterAll()));

        static readonly Group g8 = tFarm.Group("Trees", 0, 0.38f);
        public static readonly Check Trees = g8.Check("Instant trees");
        public static readonly Check Fruit = g8.Check("Instant fruit trees");
        public static readonly Button TreesNow = g8.Button("Grow all trees now", () => Cheats.Say("Grew {0} trees", Cheats.GrowTrees(true, true)));

        static readonly Group g9 = tFarm.Group("Machines and buildings", 1, 0.5f);
        public static readonly Check Machines = g9.Check("Instant machines").Key(BindMode.AlwaysOn);
        public static readonly Check Build = g9.Check("Instant buildings");
        public static readonly Button MachinesNow = g9.Button("Finish machines now", () => Cheats.Say("Finished {0} machines", Cheats.FinishMachines()));
        public static readonly Button HayNow = g9.Button("Fill silos", Cheats.FillSilos);

        static readonly Group g10 = tFarm.Group("Clean up this place", 1, 0.5f);
        public static readonly Combo Clean = g10.Multi("What to clear", 7, "Weeds", "Stones", "Twigs", "Big stumps and rocks", "Trees");
        public static readonly Button CleanNow = g10.Button("Clear it", () => Cheats.Say("Cleared {0} things", Cheats.CleanUp()));

        static readonly Tab tLife = Opts.Tab("Animals and people");
        static readonly Group g11 = tLife.Group("Animals", 0, 1f);
        public static readonly Check AutoPet = g11.Check("Auto pet");
        public static readonly Check Happy = g11.Check("Always fed and happy");
        public static readonly Check FastGrow = g11.Check("Babies grow up right away");
        public static readonly Button AnimalMax = g11.Button("Max animal hearts", Cheats.MaxAnimals);
        public static readonly Button PetMax = g11.Button("Max pet hearts", Cheats.MaxPets);

        static readonly Group g12 = tLife.Group("People", 1, 1f);
        public static readonly ListBox People = g12.List("People", 12, Cheats.PeopleRows);
        public static readonly Slider Hearts = g12.Slider("Hearts", 8, 0, 14);
        public static readonly Button HeartsSet = g12.Button("Set hearts", Cheats.SetHearts);
        public static readonly Button HeartsAll = g12.Button("Set for everyone", Cheats.SetAllHearts);
        public static readonly Check GiftLove = g12.Check("Everyone loves every gift");
        public static readonly Check GiftInf = g12.Check("No gift limit");

        static readonly Tab tFish = Opts.Tab("Fishing");
        static readonly Group g13 = tFish.Group("Auto fishing", 0, 0.55f);
        public static readonly Check Cast = g13.Check("Auto cast").Key(BindMode.AlwaysOn);
        public static readonly Check Hook = g13.Check("Auto hook");
        public static readonly Combo Catch = g13.Combo("Minigame", 0, "Play it myself", "Play it for me", "Skip it");
        public static readonly Check Collect = g13.Check("Auto pick up fish");
        public static readonly Check Loot = g13.Check("Auto take treasure");
        public static readonly Check InfBait = g13.Check("Infinite bait and tackle");
        static readonly Note n3 = g13.Note("Hold a rod and face water");

        static readonly Group g14 = tFish.Group("Catch", 0, 0.45f);
        public static readonly Check FastBite = g14.Check("Instant bite");
        public static readonly Check MaxCast = g14.Check("Always max cast");
        public static readonly Check Chest = g14.Check("Always treasure");
        public static readonly Check Golden = g14.Check("Make it golden").When(() => Chest.V);
        public static readonly Combo FishQ = g14.Combo("Fish quality", 0, "Normal game", "Silver", "Gold", "Iridium");
        public static readonly Slider FishN = g14.Slider("Fish per catch", 1, 1, 20);

        static readonly Group g15 = tFish.Group("Pick the fish", 1, 1f);
        public static readonly Check ForceFish = g15.Check("Always catch this fish");
        public static readonly TextBox FishFind = g15.Text("Search fish");
        public static readonly ListBox FishList = g15.List("Fish", 20, Cheats.FishRows);

        static readonly Tab tWorld = Opts.Tab("World");
        static readonly Group g16 = tWorld.Group("Time", 0, 0.45f);
        public static readonly Check Freeze = g16.Check("Freeze time").Key(BindMode.AlwaysOn);
        public static readonly Check Pace = g16.Check("Change time speed");
        public static readonly Slider PaceMul = g16.Slider("Time speed", 50, 10, 500, "%", 10).When(() => Pace.V);
        public static readonly Slider Hour = g16.Slider("Hour", 6, 6, 25, ":00").Named(24, "midnight").Named(25, "1:00 at night");
        public static readonly Button HourSet = g16.Button("Set time", Cheats.SetTime);

        static readonly Group g17 = tWorld.Group("Weather", 0, 0.55f);
        public static readonly Combo Today = g17.Combo("Weather now", 0, Cheats.WeatherNames);
        public static readonly Button TodaySet = g17.Button("Change it now", () => Cheats.SetWeather(false));
        public static readonly Combo Tomorrow = g17.Combo("Weather tomorrow", 0, Cheats.WeatherNames);
        public static readonly Button TomorrowSet = g17.Button("Set tomorrow", () => Cheats.SetWeather(true));

        static readonly Group g18 = tWorld.Group("Teleport", 1, 0.62f);
        public static readonly Check Blink = g18.Check("Teleport to mouse").Key(BindMode.Hold, SButton.F7);
        public static readonly ListBox Places = g18.List("Places", 11, Cheats.PlaceRows);
        public static readonly Button Go = g18.Button("Go there", Cheats.Warp);
        public static readonly Button Home = g18.Button("Go home", Cheats.WarpHome);

        static readonly Group g19 = tWorld.Group("Mines", 1, 0.38f);
        public static readonly Slider Floor = g19.Slider("Floor", 120, 1, 320).Named(120, "120 (bottom)");
        public static readonly Button FloorGo = g19.Button("Go to floor", Cheats.WarpMine);
        public static readonly Check Ladder = g19.Check("Drop a ladder").Key(BindMode.Hold, SButton.F8);
        static readonly Note n4 = g19.Note("Over 120 is Skull Cavern");

        static readonly Tab tItems = Opts.Tab("Items");
        static readonly Group g20 = tItems.Group("Item spawner", 0, 1f);
        public static readonly TextBox ItemFind = g20.Text("Search");
        public static readonly Combo ItemKind = g20.Combo("Type", 0, Cheats.KindNames);
        public static readonly ListBox ItemList = g20.List("Items", 24, Cheats.ItemRows);

        static readonly Group g21 = tItems.Group("Give", 1, 1f);
        public static readonly Slider ItemN = g21.Slider("Amount", 1, 1, 999);
        public static readonly Combo ItemQ = g21.Combo("Quality", 0, "Normal", "Silver", "Gold", "Iridium");
        public static readonly Button Give = g21.Button("Give item", Cheats.GiveItem);
        public static readonly Button Dupe = g21.Button("Copy held item", Cheats.CopyHeld);

        static readonly Tab tVis = Opts.Tab("Visuals");
        static readonly Group g22 = tVis.Group("ESP", 0, 1f);
        public static readonly Check Esp = g22.Check("Enabled", true).Key(BindMode.AlwaysOn);
        public static readonly Check EspMob = g22.Check("Monsters", true).Color(out MobC, "FF4646FF");
        public static readonly Check EspMobHp = g22.Check("Monster health", true).When(() => EspMob.V);
        public static readonly Check EspNpc = g22.Check("People").Color(out NpcC, "50A0FFFF");
        public static readonly Check EspPet = g22.Check("Animals to pet", true).Color(out PetC, "FF8CC8FF");
        public static readonly Check EspForage = g22.Check("Forage", true).Color(out ForageC, "95E61EFF");
        public static readonly Check EspDig = g22.Check("Dig spots", true).Color(out DigC, "FFB432FF");
        public static readonly Check EspOre = g22.Check("Ores and gems", true).Color(out OreC, "B46EFFFF");
        public static readonly Check EspLadder = g22.Check("Rocks hiding a ladder", true).Color(out LadderC, "32E6E6FF");
        public static readonly Check EspMachine = g22.Check("Finished machines").Color(out MachineC, "FFE650FF");
        public static readonly Check EspCrop = g22.Check("Crops ready").Color(out CropC, "50E678FF");
        public static readonly Check EspBubble = g22.Check("Fishing bubbles", true).Color(out BubbleC, "78C8FFFF");
        public static readonly Combo EspStyle = g22.Combo("Box style", 1, "Full", "Corners", "Filled");
        public static readonly Check EspName = g22.Check("Names", true);
        public static readonly Check EspDist = g22.Check("Distance");
        public static readonly Check EspLine = g22.Check("Lines");
        public static readonly Slider EspRange = g22.Slider("Range", 60, 5, 200, " tiles", 5);
        public static Col MobC, NpcC, PetC, ForageC, DigC, OreC, LadderC, MachineC, CropC, BubbleC;

        static readonly Group g23 = tVis.Group("Screen", 1, 0.5f);
        public static readonly Check Mark = g23.Check("Watermark", true);
        public static readonly Check Keys = g23.Check("Hotkey list", true);
        public static readonly Check Bright = g23.Check("Full bright").Key(BindMode.AlwaysOn);
        public static readonly Check Zoom = g23.Check("Zoom").Key(BindMode.AlwaysOn);
        public static readonly Slider ZoomPct = g23.Slider("Zoom amount", 75, 35, 200, "%", 5).When(() => Zoom.V);

        static readonly Group g24 = tVis.Group("Menu", 1, 0.5f);
        public static readonly Check MenuKey = g24.Check("Menu key").Key(BindMode.Hold, SButton.Insert);
        public static readonly Check MenuCol = g24.Check("Menu color").Color(out Accent, "95B806FF");
        public static Col Accent;
        public static readonly Combo Size = g24.Combo("Menu size", 0, "100%", "125%", "150%", "175%", "200%");
        public static readonly Check LockMenu = g24.Check("Lock menu position");
        public static float Px => 1 + Size.V * 0.25f;

        static readonly Tab tCfg = Opts.Tab("Config");
        static readonly Group g25 = tCfg.Group("Presets", 0, 1f);
        public static readonly ListBox CfgList = g25.List("Configs", 14, () => files);
        public static readonly TextBox CfgName = g25.Text("Name");
        public static readonly Button CfgLoad = g25.Button("Load", () => { if (Picked != null && Opts.LoadFile(Picked)) Hud.Log("Loaded " + Picked); });
        public static readonly Button CfgSave = g25.Button("Save", Save);
        public static readonly Button CfgDel = g25.Button("Delete", () => { if (Picked != null) { Opts.DeleteFile(Picked); Refresh(); } });
        public static readonly Button CfgReset = g25.Button("Reset everything", Opts.ResetAll);

        static readonly Group g26 = tCfg.Group("Info", 1, 1f);
        static readonly Note i1 = g26.Note("Save as \"default\" to load it");
        static readonly Note i2 = g26.Note("every time the game starts.");
        static readonly Note i3 = g26.Note("");
        static readonly Note i4 = g26.Note("Cheats work alone or on a farm");
        static readonly Note i5 = g26.Note("you host. On a friend's farm");
        static readonly Note i6 = g26.Note("only the visuals work.");
        static readonly Note i7 = g26.Note("");
        static readonly Note i8 = g26.Note("Buttons change your save.");
        static readonly Note i9 = g26.Note("Back it up if you care about it.");

        static string[] files = Array.Empty<string>();
        static string Picked => CfgList.Sel >= 0 && CfgList.Sel < files.Length ? files[CfgList.Sel] : null;
        public static void Refresh() => files = Opts.Files();

        static void Save()
        {
            string name = CfgName.V.Trim() is { Length: > 0 } typed ? typed : Picked ?? "default";
            Opts.SaveFile(name);
            Refresh();
            CfgList.Sel = Array.IndexOf(files, name);
            CfgName.V = "";
            Hud.Log("Saved " + name);
        }
    }
}
