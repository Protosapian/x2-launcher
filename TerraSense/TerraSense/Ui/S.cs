using System;
using System.Collections.Generic;
using Microsoft.Xna.Framework.Input;

namespace TerraSense
{
    public static class S
    {
        public static Action<string> Log = s => { };
        public static Action<string> Do = s => { };
        public static Func<string> Paste = () => "";
        public static Action<string> Copy = s => { };

        static readonly Tab tAim = Opts.Tab("Aimbot", 0);
        static readonly Group a1 = tAim.Group("Aimbot", 0, 0.62f);
        public static readonly Check Aim = a1.Check("Enabled").Key(BindMode.AlwaysOn);
        public static readonly Combo AimM = a1.Combo("Target", 0, "Closest to cursor", "Closest to you", "Lowest health", "Bosses first");
        public static readonly Slider AimFov = a1.Slider("Field of view", 400, 40, 2000, "px", 20).Named(2000, "Whole screen");
        public static readonly Check AimRing = a1.Check("Draw field of view", true).Tint(out AimRingC, "FFFFFF50");
        public static readonly Check AimMark = a1.Check("Mark the target", true).Tint(out AimMarkC, "FF3B5EFF");
        public static Col AimRingC, AimMarkC;
        public static readonly Check AimWall = a1.Check("Only what you can hit", true);
        public static readonly Check AimLead = a1.Check("Predict movement", true);
        public static readonly Check AimDrop = a1.Check("Correct arrow drop", true);
        public static readonly Check AimMelee = a1.Check("Melee weapons too", true);
        public static readonly Check AimHeld = a1.Check("Held beams and minions too", true);
        public static readonly Check AimAuto = a1.Check("Auto fire").Key(BindMode.AlwaysOn);

        static readonly Group a2 = tAim.Group("Shots", 0, 0.38f);
        public static readonly Check Homing = a2.Check("Homing shots").Key(BindMode.AlwaysOn);
        public static readonly Slider HomingV = a2.Slider("Homing strength", 12, 2, 60, "%").When(() => Homing.V);
        public static readonly Slider HomingR = a2.Slider("Homing range", 40, 5, 150, " tiles").When(() => Homing.V);
        public static readonly Check ShotWall = a2.Check("Shots go through walls").Key(BindMode.AlwaysOn);
        public static readonly Check ShotPierce = a2.Check("Shots go through enemies").Key(BindMode.AlwaysOn);
        public static readonly Check ShotSpeed = a2.Check("Shot speed").Key(BindMode.AlwaysOn);
        public static readonly Slider ShotSpeedV = a2.Slider("Speed of shots", 150, 25, 500, "%", 5).When(() => ShotSpeed.V);

        static readonly Group a3 = tAim.Group("Weapon", 1, 0.6f);
        public static readonly Check Dmg = a3.Check("Damage multiplier").Key(BindMode.AlwaysOn);
        public static readonly Slider DmgV = a3.Slider("Damage", 5, 2, 100, "x").When(() => Dmg.V);
        public static readonly Check OneHit = a3.Check("One hit kill").Key(BindMode.AlwaysOn);
        public static readonly Check Crit = a3.Check("Always crit").Key(BindMode.AlwaysOn);
        public static readonly Check Rapid = a3.Check("Attack speed").Key(BindMode.AlwaysOn);
        public static readonly Slider RapidV = a3.Slider("Speed", 200, 50, 1000, "%", 10).When(() => Rapid.V);
        public static readonly Check Swing = a3.Check("Auto swing everything");
        public static readonly Check Size = a3.Check("Melee size");
        public static readonly Slider SizeV = a3.Slider("Weapon size", 200, 50, 600, "%", 10).When(() => Size.V);
        public static readonly Check Knock = a3.Check("Knockback");
        public static readonly Slider KnockV = a3.Slider("Knockback power", 300, 0, 2000, "%", 50).When(() => Knock.V);
        public static readonly Check Ammo = a3.Check("Endless ammo");
        public static readonly Check Mana = a3.Check("Endless mana");
        public static readonly Check Minions = a3.Check("Extra minions and sentries");
        public static readonly Slider MinionsV = a3.Slider("Extra slots", 5, 1, 50).When(() => Minions.V);

        static readonly Group a4 = tAim.Group("Kill aura", 1, 0.4f);
        public static readonly Check Aura = a4.Check("Kill aura").Key(BindMode.Toggle);
        public static readonly Slider AuraR = a4.Slider("Aura range", 20, 3, 100, " tiles");
        public static readonly Slider AuraD = a4.Slider("Aura damage", 50, 1, 5000, "", 10);
        public static readonly Slider AuraN = a4.Slider("Hits per second", 6, 1, 30);
        public static readonly Check AuraRing = a4.Check("Draw the range", true).Tint(out AuraRingC, "FF3B5E90");
        public static Col AuraRingC;
        public static readonly Button KillB = a4.Button("Kill everything hostile", () => Do("kill"));

        static readonly Tab tVis = Opts.Tab("Visuals", 3);
        static readonly Group v1 = tVis.Group("Creature ESP", 0, 0.62f);
        public static readonly Check Esp = v1.Check("Enabled", true).Key(BindMode.AlwaysOn);
        public static readonly Check EBoss = v1.Check("Bosses", true).Tint(out EBossC, "FF3BD4FF");
        public static readonly Check EEnemy = v1.Check("Enemies", true).Tint(out EEnemyC, "FF3B4EFF");
        public static readonly Check ERare = v1.Check("Rare creatures", true).Tint(out ERareC, "FFD23CFF");
        public static readonly Check ETown = v1.Check("Town NPCs").Tint(out ETownC, "6FE36AFF");
        public static readonly Check ECrit = v1.Check("Critters").Tint(out ECritC, "8FD8FFFF");
        public static readonly Check EFriend = v1.Check("Friends in your world", true).Tint(out EFriendC, "4F9DFFFF");
        public static Col EBossC, EEnemyC, ERareC, ETownC, ECritC, EFriendC;
        public static readonly Check EspBox = v1.Check("Bounding box", true);
        public static readonly Combo EspBoxStyle = v1.Combo("Box style", 1, "Full", "Corners", "Filled").When(() => EspBox.V);
        public static readonly Check EspHp = v1.Check("Health bar", true);
        public static readonly Check EspName = v1.Check("Name", true).Tint(out EspNameC, "FFFFFFFF");
        public static Col EspNameC;
        public static readonly Check EspDst = v1.Check("Distance", true);
        public static readonly Check EspFlags = v1.Check("Flags", true);
        public static readonly Check EspSnap = v1.Check("Snaplines");
        public static readonly Check EspOof = v1.Check("Out of view arrows", true);
        public static readonly Slider EspOofR = v1.Slider("Arrow distance", 220, 60, 500, "px", 10).When(() => EspOof.V);
        public static readonly Slider EspRange = v1.Slider("Range", 200, 20, 400, " tiles", 10);

        static readonly Group v2 = tVis.Group("Items and shots", 0, 0.38f);
        public static readonly Check EItem = v2.Check("Dropped items", true);
        public static readonly Combo EItemMin = v2.Combo("Lowest rarity", 0, "Everything", "Blue", "Green", "Orange", "Pink").When(() => EItem.V);
        public static readonly Check EProj = v2.Check("Enemy shots", true).Tint(out EProjC, "FF8A3CFF");
        public static readonly Check EProjLine = v2.Check("Where shots will go", true).When(() => EProj.V);
        public static Col EProjC;

        static readonly Group v3 = tVis.Group("World ESP", 1, 0.55f);
        public static readonly Check World = v3.Check("Enabled", true).Key(BindMode.AlwaysOn);
        public static readonly Check WOre = v3.Check("Ores", true).Tint(out WOreC, "FFB03CFF");
        public static readonly Check WOreCol = v3.Check("Use the ore's own color", true).When(() => WOre.V);
        public static readonly Check WGem = v3.Check("Gems", true).Tint(out WGemC, "C86BFFFF");
        public static readonly Check WChest = v3.Check("Chests", true).Tint(out WChestC, "FFE14DFF");
        public static readonly Check WChestIn = v3.Check("Best thing inside", true).When(() => WChest.V);
        public static readonly Check WTreas = v3.Check("Crystals, fruit and altars", true).Tint(out WTreasC, "FF4F8BFF");
        public static readonly Check WHerb = v3.Check("Herbs and plants").Tint(out WHerbC, "7BE36AFF");
        public static readonly Check WTrap = v3.Check("Traps", true).Tint(out WTrapC, "FF3B3BFF");
        public static Col WOreC, WGemC, WChestC, WTreasC, WHerbC, WTrapC;
        public static readonly Check WNames = v3.Check("Names", true);
        public static readonly Check WFill = v3.Check("Fill blocks", true);
        public static readonly Check WArrow = v3.Check("Point to things off screen", true);
        public static readonly Slider WRange = v3.Slider("Search range", 100, 30, 250, " tiles", 10);

        static readonly Group v4 = tVis.Group("View", 1, 0.45f);
        public static readonly Check Bright = v4.Check("Fullbright").Key(BindMode.AlwaysOn);
        public static readonly Slider BrightV = v4.Slider("Brightness", 80, 10, 100, "%", 5).When(() => Bright.V);
        public static readonly Check Free = v4.Check("Free camera").Key(BindMode.Toggle);
        public static readonly Slider FreeV = v4.Slider("Camera speed", 14, 2, 60).When(() => Free.V);
        public static readonly Check NoBlind = v4.Check("Remove blindness and darkness", true);
        public static readonly Check Spelunk = v4.Check("Treasure glow");
        public static readonly Check Danger = v4.Check("Danger glow");
        public static readonly Check MapTp = v4.Check("Right click the map to teleport", true);
        public static readonly Button Reveal = v4.Button("Reveal the whole map", () => Do("reveal"));

        static readonly Tab tFx = Opts.Tab("Looks", 4);
        static readonly string[] Styles = { "Flat", "Glow", "Rainbow", "Pulse", "Outline only" };
        static readonly Group l1 = tFx.Group("Chams", 0, 0.55f);
        public static readonly Check ChamMe = l1.Check("You", true).Tint(out ChamMeC, "7A5CFFFF");
        public static readonly Combo ChamMeM = l1.Combo("Your style", 4, Styles).When(() => ChamMe.V);
        public static readonly Check ChamItem = l1.Check("Held item", true).Tint(out ChamItemC, "39D0FFFF");
        public static readonly Combo ChamItemM = l1.Combo("Item style", 1, Styles).When(() => ChamItem.V);
        public static readonly Check ChamNpc = l1.Check("Enemies", true).Tint(out ChamNpcC, "FF3B5EFF");
        public static readonly Combo ChamNpcM = l1.Combo("Enemy style", 4, Styles).When(() => ChamNpc.V);
        public static readonly Check ChamNpcOwn = l1.Check("Use the ESP colors", true).When(() => ChamNpc.V);
        public static readonly Check ChamTown = l1.Check("Town NPCs and critters");
        public static Col ChamMeC, ChamItemC, ChamNpcC;
        public static readonly Slider ChamW = l1.Slider("Outline width", 2, 1, 6, "px");

        static readonly Group l2 = tFx.Group("On you", 0, 0.45f);
        public static readonly Check Trail = l2.Check("Trail", true).Tint(out TrailC, "7A5CFFFF");
        public static readonly Check Hat = l2.Check("China hat").Tint(out HatC, "FF4FD8FF");
        public static readonly Check Halo = l2.Check("Halo").Tint(out HaloC, "FFE14DFF");
        public static readonly Check Ring = l2.Check("Aura").Tint(out RingC, "7A5CFFFF");
        public static readonly Check After = l2.Check("Afterimages");
        public static readonly Check JumpC = l2.Check("Jump circles", true).Tint(out JumpCol, "39D0FFFF");
        public static Col TrailC, HatC, HaloC, RingC, JumpCol;

        static readonly Group l3 = tFx.Group("Hits", 1, 0.36f);
        public static readonly Check HitMark = l3.Check("Hit marker", true).Tint(out HitMarkC, "FFFFFFFF");
        public static readonly Combo HitSnd = l3.Combo("Hit sound", 2, "Off", "Click", "Bell", "Coin", "Pop");
        public static readonly Combo KillFx = l3.Combo("Kill effect", 3, "Off", "Lightning", "Shockwave", "Both");
        public static readonly Check KillFxOwn = l3.Check("Kill effect color", true).Tint(out KillFxC, "39D0FFFF").When(() => KillFx.V > 0);
        public static readonly Check KillBan = l3.Check("Kill banner", true).Tint(out KillBanC, "7A5CFFFF");
        public static Col HitMarkC, KillFxC, KillBanC;

        static readonly Group l4 = tFx.Group("World", 1, 0.34f);
        public static readonly Combo Weather = l4.Combo("Particles", 0, "Off", "Snow", "Fireflies", "Stars");
        public static readonly Slider WeatherN = l4.Slider("Particle count", 160, 20, 600, "", 20).When(() => Weather.V > 0);
        public static readonly Check WeatherOwn = l4.Check("Custom particle color").Tint(out WeatherC, "7A5CFFFF").When(() => Weather.V > 0);
        public static readonly Check Tinted = l4.Check("World color").Tint(out TintC, "8A5CFFFF");
        public static readonly Check Sky = l4.Check("Sky color").Tint(out SkyC, "2A1650FF");
        public static Col WeatherC, TintC, SkyC;

        static readonly Group l5 = tFx.Group("Screen", 1, 0.3f);
        public static readonly Check Water = l5.Check("Watermark", true);
        public static readonly Check KeyList = l5.Check("Hotkey list", true);
        public static readonly Check Indic = l5.Check("Indicators", true);
        public static readonly Check Stats = l5.Check("Info panel");
        public static readonly Check Logs = l5.Check("Event log", true);

        static readonly Tab tMe = Opts.Tab("Player", 7);
        static readonly Group p1 = tMe.Group("Survival", 0, 0.55f);
        public static readonly Check God = p1.Check("God mode").Key(BindMode.AlwaysOn);
        public static readonly Check NoDebuff = p1.Check("No debuffs");
        public static readonly Check NoSick = p1.Check("No potion cooldown");
        public static readonly Check Breath = p1.Check("Endless breath");
        public static readonly Check Lava = p1.Check("Lava and fire proof");
        public static readonly Check NoFall = p1.Check("No fall damage");
        public static readonly Check NoKnock = p1.Check("No knockback");
        public static readonly Check Regen = p1.Check("Fast regeneration");
        public static readonly Slider RegenV = p1.Slider("Health per second", 40, 5, 500, "", 5).When(() => Regen.V);
        public static readonly Check Def = p1.Check("Extra defense");
        public static readonly Slider DefV = p1.Slider("Defense", 100, 10, 1000, "", 10).When(() => Def.V);
        public static readonly Button HealB = p1.Button("Fill health and mana", () => Do("heal"));

        static readonly Group p2 = tMe.Group("Automation", 0, 0.45f);
        public static readonly Check AutoHeal = p2.Check("Auto heal potion").Key(BindMode.AlwaysOn);
        public static readonly Slider AutoHealV = p2.Slider("Heal below", 40, 5, 95, "%", 5).When(() => AutoHeal.V);
        public static readonly Check AutoBuff = p2.Check("Auto use buff potions").Key(BindMode.AlwaysOn);
        public static readonly Check AutoFish = p2.Check("Auto fish").Key(BindMode.AlwaysOn);
        public static readonly Check FastFish = p2.Check("Instant bites");
        public static readonly Check FishPow = p2.Check("Fishing power");
        public static readonly Slider FishPowV = p2.Slider("Extra power", 100, 10, 500, "", 10).When(() => FishPow.V);
        public static readonly Check Magnet = p2.Check("Item magnet").Key(BindMode.AlwaysOn);
        public static readonly Slider MagnetV = p2.Slider("Magnet range", 40, 5, 200, " tiles", 5).When(() => Magnet.V);

        static readonly Group p3 = tMe.Group("Movement", 1, 0.58f);
        public static readonly Check Fly = p3.Check("Fly through walls", true).Key(BindMode.Toggle, Keys.F6);
        public static readonly Slider FlyV = p3.Slider("Fly speed", 14, 2, 80, "", 1).When(() => Fly.V);
        public static readonly Check Speed = p3.Check("Speed").Key(BindMode.AlwaysOn);
        public static readonly Slider SpeedV = p3.Slider("Run speed", 200, 50, 1000, "%", 10).When(() => Speed.V);
        public static readonly Check Jump = p3.Check("Jump height").Key(BindMode.AlwaysOn);
        public static readonly Slider JumpV = p3.Slider("Jump power", 150, 50, 500, "%", 10).When(() => Jump.V);
        public static readonly Check Grav = p3.Check("Gravity").Key(BindMode.AlwaysOn);
        public static readonly Slider GravV = p3.Slider("Gravity amount", 50, 5, 200, "%", 5).When(() => Grav.V);
        public static readonly Check InfJump = p3.Check("Infinite jump").Key(BindMode.AlwaysOn);
        public static readonly Check InfWing = p3.Check("Endless wings and rockets");
        public static readonly Check WalkW = p3.Check("Walk on water and lava").Key(BindMode.AlwaysOn);
        public static readonly Check TpAim = p3.Check("Teleport to cursor", true).Key(BindMode.Hold, In.M5);

        static readonly Group p4 = tMe.Group("Building", 1, 0.42f);
        public static readonly Check Mine = p4.Check("Mining speed").Key(BindMode.AlwaysOn);
        public static readonly Slider MineV = p4.Slider("Pick speed", 400, 100, 2000, "%", 50).When(() => Mine.V);
        public static readonly Check Pick = p4.Check("Mine anything").Key(BindMode.AlwaysOn);
        public static readonly Check Vein = p4.Check("Mine whole veins").Key(BindMode.AlwaysOn);
        public static readonly Check Place = p4.Check("Fast placing");
        public static readonly Check Reach = p4.Check("Long reach");
        public static readonly Slider ReachV = p4.Slider("Extra reach", 40, 5, 100, " tiles", 5).When(() => Reach.V);
        public static readonly Check NoUse = p4.Check("Blocks and items never run out");
        public static readonly Check Craft = p4.Check("Craft without stations");

        static readonly Tab tItem = Opts.Tab("Items", 10);
        static readonly Group i1 = tItem.Group("Item spawner", 0, 1);
        public static readonly TextBox ItemFind = i1.Text("Search items");
        public static readonly Combo ItemCat = i1.Combo("Category", 0, "Everything", "Weapons", "Tools", "Armor", "Accessories", "Blocks", "Potions and food", "Ammo", "Pets and mounts", "Materials", "From mods");
        public static readonly List<int> ItemRows = new List<int>();
        public static readonly Grid ItemG = i1.Grid("Items", 11, () => ItemRows);
        static readonly Note i1n = i1.Note("Left click gives the amount, right click a full stack.");
        static readonly Group i2 = tItem.Group("Settings", 1, 0.3f);
        public static readonly Slider ItemN = i2.Slider("Amount", 1, 1, 999);
        public static readonly Combo ItemSort = i2.Combo("Sort by", 0, "Game order", "Name", "Rarity", "Price");
        public static readonly Check ItemBest = i2.Check("Best modifier", true);
        static readonly Group i3 = tItem.Group("Your bag", 1, 0.26f);
        public static readonly Button StackB = i3.Button("Max every stack", () => Do("stacks"));
        public static readonly Button ForgeB = i3.Button("Best modifiers", () => Do("forge"));
        public static readonly Button DupB = i3.Button("Copy held item", () => Do("dupe"));
        static readonly Group i4 = tItem.Group("Quick kits", 1, 0.44f);
        public static readonly Button K1 = i4.Button("Melee", () => Do("kit1"));
        public static readonly Button K2 = i4.Button("Ranged", () => Do("kit2"));
        public static readonly Button K3 = i4.Button("Magic", () => Do("kit3"));
        public static readonly Button K4 = i4.Button("Summoner", () => Do("kit4"));
        public static readonly Button K5 = i4.Button("Builder", () => Do("kit5"));
        public static readonly Button K6 = i4.Button("Money", () => Do("kit6"));

        static readonly Tab tMob = Opts.Tab("Creatures", 1);
        static readonly Group m1 = tMob.Group("Creature spawner", 0, 1);
        public static readonly TextBox MobFind = m1.Text("Search creatures");
        public static readonly Combo MobCat = m1.Combo("Kind", 0, "Everything", "Bosses", "Enemies", "Town NPCs", "Critters", "From mods");
        public static readonly List<int> MobRows = new List<int>();
        public static readonly Grid MobG = m1.Grid("Creatures", 11, () => MobRows);
        static readonly Note m1n = m1.Note("Click to spawn. Only in singleplayer.");
        static readonly Group m2 = tMob.Group("Spawning", 1, 0.4f);
        public static readonly Slider MobN = m2.Slider("How many", 1, 1, 50);
        public static readonly Check MobRate = m2.Check("Enemy spawn rate").Key(BindMode.AlwaysOn);
        public static readonly Slider MobRateV = m2.Slider("Spawn rate", 0, 0, 2000, "%", 50).Named(0, "No enemies").When(() => MobRate.V);
        public static readonly Check Frozen = m2.Check("Freeze enemies").Key(BindMode.AlwaysOn);
        static readonly Group m3 = tMob.Group("Buffs", 1, 0.6f);
        public static readonly TextBox BuffFind = m3.Text("Search buffs");
        public static readonly List<int> BuffRows = new List<int>();
        public static readonly Grid BuffG = m3.Grid("Buffs", 5, () => BuffRows);
        public static readonly Slider BuffT = m3.Slider("Minutes", 30, 1, 600);
        static readonly Note m3n = m3.Note("Right click removes it.");

        static readonly Tab tWorld = Opts.Tab("World", 11);
        static readonly Group w1 = tWorld.Group("Time", 0, 0.5f);
        public static readonly Slider Hour = w1.Slider("Hour", 12, 0, 23.5f, "h", 0.5f);
        public static readonly Button HourB = w1.Button("Set time", () => Do("time"));
        public static readonly Check TimeStop = w1.Check("Freeze time").Key(BindMode.AlwaysOn);
        public static readonly Check TimeFast = w1.Check("Time speed").Key(BindMode.AlwaysOn);
        public static readonly Slider TimeV = w1.Slider("Speed", 10, 2, 100, "x").When(() => TimeFast.V);
        public static readonly Check Grow = w1.Check("Fast plant growth").Key(BindMode.AlwaysOn);
        public static readonly Slider GrowV = w1.Slider("Growth speed", 10, 2, 60, "x").When(() => Grow.V);
        static readonly Note w1n = w1.Note("This tab is singleplayer only,");
        static readonly Note w1m = w1.Note("apart from teleports.");

        static readonly Group w2 = tWorld.Group("Events", 0, 0.5f);
        static readonly string[] events = { "Blood moon", "Solar eclipse", "Goblin army", "Frost legion", "Pirates", "Martians", "Pumpkin moon", "Frost moon", "Slime rain", "Rain", "Sandstorm", "Party", "Lantern night" };
        public static readonly ListBox EventL = w2.List("Events", 9, () => events);
        public static readonly Button EventB = w2.Button("Start", () => Do("event"));
        public static readonly Button EventX = w2.Button("Stop every event", () => Do("noevent"));

        static readonly Group w3 = tWorld.Group("Teleport", 1, 1);
        public static readonly Button T1 = w3.Button("Spawn", () => Do("tp spawn"));
        public static readonly Button T2 = w3.Button("Your bed", () => Do("tp bed"));
        public static readonly Button T3 = w3.Button("Where you last died", () => Do("tp death"));
        public static readonly Button T4 = w3.Button("Dungeon", () => Do("tp dungeon"));
        public static readonly Button T5 = w3.Button("Underworld", () => Do("tp hell"));
        public static readonly Button T6 = w3.Button("Left ocean", () => Do("tp left"));
        public static readonly Button T7 = w3.Button("Right ocean", () => Do("tp right"));
        public static readonly Button T8 = w3.Button("Jungle temple altar", () => Do("tp temple"));
        public static readonly Button T9 = w3.Button("Shimmer", () => Do("tp shimmer"));
        public static readonly Button T10 = w3.Button("Nearest Plantera bulb", () => Do("tp bulb"));
        public static readonly Button T11 = w3.Button("Nearest life crystal", () => Do("tp heart"));
        public static readonly Button T12 = w3.Button("Nearest chest", () => Do("tp chest"));

        static readonly Tab tCfg = Opts.Tab("Config", 8);
        static readonly Group c1 = tCfg.Group("Presets", 0, 1f);
        static string[] files = new string[0];
        public static void Refresh() => files = Opts.Files();
        public static readonly ListBox CfgList = c1.List("configs", 14, () => files);
        public static readonly TextBox CfgName = c1.Text("Preset name");
        static string CfgTarget => CfgName.V.Trim() != "" ? CfgName.V.Trim() : CfgList.Sel < files.Length ? files[CfgList.Sel] : "default";
        public static readonly Button CfgLoad = c1.Button("Load", () => Log(Opts.LoadFile(CfgTarget) ? "Loaded " + CfgTarget : "No preset called " + CfgTarget));
        public static readonly Button CfgSave = c1.Button("Save", () => { var n = CfgTarget; Opts.SaveFile(n); Refresh(); Log("Saved " + n); });
        public static readonly Button CfgDel = c1.Button("Delete", () => { var n = CfgTarget; Opts.DeleteFile(n); Refresh(); Log("Deleted " + n); });
        public static readonly Button CfgReset = c1.Button("Reset", () => { Opts.ResetAll(); Log("Everything is back to normal"); });
        static readonly Group c2 = tCfg.Group("Menu", 1, 0.5f);
        public static readonly Check MenuKey = c2.Check("Menu key", true).Key(BindMode.Toggle, Keys.Insert);
        public static readonly Check MenuCol = c2.Check("Menu color", true).Tint(out Accent, "95B806FF");
        public static Col Accent;
        public static readonly Combo Dpi = c2.Combo("Menu size", 0, "100%", "125%", "150%", "175%", "200%");
        public static readonly Check LockMenu = c2.Check("Lock menu position");
        static readonly Group c3 = tCfg.Group("Share", 1, 0.5f);
        public static readonly Button CfgExp = c3.Button("Export to clipboard", () => { Copy(Opts.Export()); Log("Copied your settings"); });
        public static readonly Button CfgImp = c3.Button("Import from clipboard", () => { Opts.Import(Paste() ?? ""); Log("Pasted settings"); });
        static readonly Note n1 = c3.Note("The preset called default loads");
        static readonly Note n2 = c3.Note("by itself when the game starts.");

        static S() { tItem.Split = tMob.Split = 0.66f; }

        public static float Px => 1 + Dpi.V * 0.25f;
    }
}
