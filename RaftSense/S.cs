using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace RaftSense
{
    // Static initializers run top to bottom, so this order is also the order of the menu.
    public static class S
    {
        static readonly string[] ChamModes = { "Flat", "Glow", "Pulse", "Rainbow" };
        static readonly string[] HandModes = { "Flat", "Glow", "Pulse", "Rainbow", "Chrome", "Gradient", "Galaxy" };

        static readonly Tab tVis = Opts.Tab("Visuals", 3);
        static readonly Group g1 = tVis.Group("Loot ESP", 0, 0.58f);
        public static readonly Check Loot = g1.Check("Enabled", true).Key(BindMode.AlwaysOn);
        public static readonly Check LDebris = g1.Check("Floating debris", true).Color(out LDebrisC, "9FD0FFFF");
        public static readonly Check LBarrel = g1.Check("Barrels and crates", true).Color(out LBarrelC, "FFB03CFF");
        public static readonly Check LIsland = g1.Check("Island loot", true).Color(out LIslandC, "95E06CFF");
        public static readonly Check LQuest = g1.Check("Quest items and notes", true).Color(out LQuestC, "FF5CE1FF");
        public static readonly Check LTreasure = g1.Check("Buried treasure", true).Color(out LTreasureC, "FFE14DFF");
        public static readonly Check LTree = g1.Check("Trees").Color(out LTreeC, "5FBF6EFF");
        public static Col LDebrisC, LBarrelC, LIslandC, LQuestC, LTreasureC, LTreeC;
        public static readonly Check LIcon = g1.Check("Item icons", true);
        public static readonly Slider LIconS = g1.Slider("Icon size", 22, 12, 48, "px").When(() => LIcon.V);
        public static readonly Check LName = g1.Check("Names", true);
        public static readonly Check LDist = g1.Check("Distance", true);
        public static readonly Check LStack = g1.Check("Group nearby loot", true);
        public static readonly Slider LRange = g1.Slider("Range", 120, 10, 500, "m", 5);
        public static readonly Slider LRangeI = g1.Slider("Island range", 60, 10, 400, "m", 5);

        static readonly Group g2 = tVis.Group("World ESP", 0, 0.42f);
        public static readonly Check Isl = g2.Check("Islands", true).Color(out IslC, "7FE3C4FF");
        public static readonly Slider IslR = g2.Slider("Island distance", 600, 100, 2000, "m", 50).When(() => Isl.V);
        public static readonly Check RaftMark = g2.Check("Raft marker", true).Color(out RaftMarkC, "FFFFFFFF");
        public static readonly Check Hurt = g2.Check("Damaged raft pieces", true).Color(out HurtC, "FF5050FF");
        public static readonly Check Crew = g2.Check("Crew", true).Color(out CrewC, "6CB6FFFF");
        public static readonly Check Station = g2.Check("Cooking timers").Color(out StationC, "FFC27AFF");
        public static Col IslC, RaftMarkC, HurtC, CrewC, StationC;

        static readonly Group g3 = tVis.Group("Animal ESP", 1, 0.46f);
        public static readonly Check Esp = g3.Check("Enabled", true).Key(BindMode.AlwaysOn);
        public static readonly Check EShark = g3.Check("Sharks", true).Color(out ESharkC, "FF3B4EFF");
        public static readonly Check EHostile = g3.Check("Hostile", true).Color(out EHostileC, "FF8A3CFF");
        public static readonly Check EPassive = g3.Check("Friendly", true).Color(out EPassiveC, "9BE36AFF");
        public static Col ESharkC, EHostileC, EPassiveC;
        public static readonly Check EspBox = g3.Check("Bounding box", true);
        public static readonly Combo EspBoxStyle = g3.Combo("Box style", 1, "Full", "Corners", "Filled").When(() => EspBox.V);
        public static readonly Check EspHp = g3.Check("Health bar", true);
        public static readonly Check EspName = g3.Check("Name", true).Color(out EspNameC, "FFFFFFFF");
        public static Col EspNameC;
        public static readonly Check EspDst = g3.Check("Distance", true);
        public static readonly Check EspFlags = g3.Check("Flags", true);
        public static readonly Check EspSnap = g3.Check("Snaplines");
        public static readonly Check EspOof = g3.Check("Out of view arrows", true);
        public static readonly Slider EspOofR = g3.Slider("Arrow distance", 220, 60, 450, "px", 10).When(() => EspOof.V);
        public static readonly Slider EspRange = g3.Slider("Range", 250, 20, 800, "m", 10);

        static readonly Group g4 = tVis.Group("View", 1, 0.54f);
        public static readonly Check Fov = g4.Check("Field of view").Key(BindMode.AlwaysOn);
        public static readonly Slider FovV = g4.Slider("FOV", 90, 30, 140, "°").When(() => Fov.V);
        public static readonly Check HandFov = g4.Check("Viewmodel FOV", true);
        public static readonly Slider HandFovV = g4.Slider("Hands FOV", 68, 30, 130, "°").When(() => HandFov.V);
        public static readonly Check HandPos = g4.Check("Viewmodel position");
        public static readonly Slider HandX = g4.Slider("Hands X", 0, -0.5f, 0.5f, "", 0.01f).When(() => HandPos.V);
        public static readonly Slider HandY = g4.Slider("Hands Y", 0, -0.5f, 0.5f, "", 0.01f).When(() => HandPos.V);
        public static readonly Slider HandZ = g4.Slider("Hands Z", 0, -0.5f, 0.5f, "", 0.01f).When(() => HandPos.V);
        public static readonly Check Third = g4.Check("Third person", true).Key(BindMode.Toggle, KeyCode.Mouse4);
        public static readonly Check Zoom = g4.Check("Zoom", true).Key(BindMode.Hold, KeyCode.Mouse3);
        public static readonly Slider ZoomV = g4.Slider("Zoom FOV", 20, 5, 50, "°").When(() => Zoom.V);
        public static readonly Check NoFog = g4.Check("Remove fog");
        public static readonly Check ClearWater = g4.Check("Clear underwater view", true);
        public static readonly Check Bright = g4.Check("Fullbright").Key(BindMode.AlwaysOn);
        public static readonly Slider BrightV = g4.Slider("Brightness", 80, 10, 200, "%", 5).When(() => Bright.V);
        public static readonly Check NoBob = g4.Check("Remove head bob");
        public static readonly Check NoPost = g4.Check("Remove post effects");

        static readonly Tab tMod = Opts.Tab("Models", 6);
        static readonly Group g5 = tMod.Group("Hands", 0, 0.62f);
        public static readonly Check HandCham = g5.Check("Hand chams", true).Color(out HandC, "7A5CFFFF").Color(out HandC2, "FF4FD8FF", "second");
        public static readonly Combo HandM = g5.Combo("Hand style", 1, HandModes).When(() => HandCham.V);
        public static readonly Check ItemCham = g5.Check("Held item chams", true).Color(out ItemC, "39D0FFFF").Color(out ItemC2, "7A5CFFFF", "second");
        public static readonly Combo ItemM = g5.Combo("Item style", 5, HandModes).When(() => ItemCham.V);
        public static Col HandC, HandC2, ItemC, ItemC2;
        public static readonly Slider HandDark = g5.Slider("Darken the original", 75, 0, 100, "%", 5);
        public static readonly Slider HandGlow = g5.Slider("Glow", 130, 20, 300, "%", 5);
        public static readonly Slider HandRim = g5.Slider("Edge sharpness", 2.4f, 0.6f, 6, "", 0.2f);
        public static readonly Slider HandSpeed = g5.Slider("Animation speed", 100, 0, 400, "%", 10);

        static readonly Group g6 = tMod.Group("You and your crew", 0, 0.38f);
        public static readonly Check SelfCham = g6.Check("Your model in third person", true).Color(out SelfC, "7A5CFFB0");
        public static readonly Combo SelfM = g6.Combo("Your style", 1, ChamModes).When(() => SelfCham.V);
        public static readonly Check CrewCham = g6.Check("Crew").Color(out CrewChamC, "4F9DFFA0");
        public static readonly Check CrewWall = g6.Check("Crew through walls").Color(out CrewWallC, "4F9DFF70");
        public static Col SelfC, CrewChamC, CrewWallC;

        static readonly Group g7 = tMod.Group("Animals", 1, 0.5f);
        public static readonly Check AniCham = g7.Check("Visible", true).Color(out AniC, "FF3B5EA0");
        public static readonly Combo AniM = g7.Combo("Visible style", 1, ChamModes).When(() => AniCham.V);
        public static readonly Check AniWall = g7.Check("Through walls and water", true).Color(out AniWallC, "FFB03C90");
        public static readonly Combo AniWallM = g7.Combo("Hidden style", 0, ChamModes).When(() => AniWall.V);
        public static Col AniC, AniWallC;
        public static readonly Check AniKind = g7.Check("Use the ESP colors", true);
        public static readonly Slider AniRange = g7.Slider("Animal range", 150, 20, 500, "m", 10);

        static readonly Group g8 = tMod.Group("Loot", 1, 0.5f);
        public static readonly Check LootCham = g8.Check("Loot chams", true).Color(out LootC, "FFFFFF90");
        public static readonly Combo LootM = g8.Combo("Loot style", 2, ChamModes).When(() => LootCham.V);
        public static readonly Check LootWall = g8.Check("Loot through walls").Color(out LootWallC, "FFFFFF60");
        public static Col LootC, LootWallC;
        public static readonly Check LootKind = g8.Check("Use the loot colors", true);
        public static readonly Slider LootRange = g8.Slider("Loot range", 45, 5, 200, "m", 5);

        static readonly Tab tFx = Opts.Tab("Effects", 4);
        static readonly Group g9 = tFx.Group("Player", 0, 0.5f);
        public static readonly Slider Glow = g9.Slider("Effect glow", 100, 20, 250, "%", 5);
        public static readonly Check Trail = g9.Check("Trail").Color(out TrailC, "7A5CFFFF");
        public static readonly Check Hat = g9.Check("China hat").Color(out HatC, "FF4FD8FF");
        public static readonly Check Halo = g9.Check("Halo").Color(out HaloC, "FFE14DFF");
        public static readonly Check Wings = g9.Check("Wings").Color(out WingsC, "39D0FFFF");
        public static readonly Check Aura = g9.Check("Aura").Color(out AuraC, "7A5CFFFF");
        public static readonly Check After = g9.Check("Afterimages").Color(out AfterC, "FF4FD8FF");
        public static readonly Check JumpC = g9.Check("Jump circles", true).Color(out JumpCol, "39D0FFFF");
        public static Col TrailC, HatC, HaloC, WingsC, AuraC, AfterC, JumpCol;

        static readonly Group g10 = tFx.Group("Hits and pickups", 0, 0.5f);
        public static readonly Check HitMark = g10.Check("Hit marker", true).Color(out HitMarkC, "FFFFFFFF");
        public static readonly Combo HitSnd = g10.Combo("Hit sound", 2, "Off", "Click", "Bell", "Pop");
        public static readonly Check DmgNum = g10.Check("Damage numbers", true).Color(out DmgNumC, "FFFFFFFF");
        public static readonly Check HitFx = g10.Check("Hit sparks", true).Color(out HitFxC, "FF4FD8FF");
        public static readonly Combo KillFx = g10.Combo("Kill effect", 4, "Off", "Lightning", "Soul", "Shockwave", "All");
        public static readonly Check KillBan = g10.Check("Kill banner", true).Color(out KillBanC, "7A5CFFFF");
        public static readonly Check PickFx = g10.Check("Pickup beams", true).Color(out PickFxC, "39D0FFFF");
        public static Col HitMarkC, DmgNumC, HitFxC, KillBanC, PickFxC;

        static readonly Group g11 = tFx.Group("World", 1, 0.66f);
        public static readonly Check Beams = g11.Check("Loot light beams", true);
        public static readonly Combo BeamsF = g11.Multi("Beams on", 22, "Debris", "Barrels", "Quest items", "Island loot", "Treasure").When(() => Beams.V);
        public static readonly Slider BeamsH = g11.Slider("Beam height", 14, 3, 60, "m").When(() => Beams.V);
        public static readonly Check Neon = g11.Check("Neon raft outline", true).Color(out NeonC, "7A5CFFFF").Color(out NeonC2, "39D0FFFF", "second");
        public static readonly Combo NeonM = g11.Combo("Neon style", 1, "Solid", "Chase", "Rainbow", "Breathe").When(() => Neon.V);
        public static readonly Combo Weather = g11.Combo("Particles", 0, "Off", "Snow", "Fireflies", "Stars", "Rain");
        public static readonly Slider WeatherN = g11.Slider("Particle count", 220, 40, 700, "", 20).When(() => Weather.V > 0);
        public static readonly Check WeatherCol = g11.Check("Custom particle color").Color(out WeatherC, "7A5CFFFF").When(() => Weather.V > 0);
        public static readonly Check Night = g11.Check("World tint").Color(out NightC, "7A5CFFFF");
        public static readonly Slider NightAmt = g11.Slider("Darkness", 40, 0, 95, "%", 5).When(() => Night.V);
        public static readonly Check Sky = g11.Check("Sky color").Color(out SkyC, "1A1030FF");
        public static readonly Check FogOn = g11.Check("Custom fog").Color(out FogC, "3A2470FF");
        public static readonly Slider FogDist = g11.Slider("Fog distance", 150, 20, 800, "m", 10).When(() => FogOn.V);
        public static readonly Check Sea = g11.Check("Water color").Color(out SeaC, "1B0F5CFF").Color(out SeaDeepC, "6C2BFFFF", "deep");
        public static Col NeonC, NeonC2, WeatherC, NightC, SkyC, FogC, SeaC, SeaDeepC;

        static readonly Group g12 = tFx.Group("Screen", 1, 0.34f);
        public static readonly Check Water = g12.Check("Watermark", true);
        public static readonly Check KeyList = g12.Check("Hotkey list", true);
        public static readonly Check Indic = g12.Check("Indicators", true);
        public static readonly Check Stats = g12.Check("Raft info panel", true);
        public static readonly Check Logs = g12.Check("Event log", true);

        static readonly Tab tAuto = Opts.Tab("Automation", 1);
        static readonly Group g13 = tAuto.Group("Collecting", 0, 0.6f);
        public static readonly Check Coll = g13.Check("Auto collect floating loot").Key(BindMode.AlwaysOn);
        public static readonly Combo CollM = g13.Combo("Collect style", 0, "Magnet", "Instant").When(() => Coll.V);
        public static readonly Combo CollF = g13.Multi("Collect", 7, "Debris", "Barrels", "Everything else").When(() => Coll.V);
        public static readonly Slider CollR = g13.Slider("Collect range", 40, 3, 200, "m").When(() => Coll.V);
        public static readonly Slider CollV = g13.Slider("Magnet speed", 14, 2, 60, "m/s").When(() => Coll.V && CollM.V == 0);
        public static readonly Check IslC2 = g13.Check("Auto collect island loot").Key(BindMode.AlwaysOn);
        public static readonly Slider IslCR = g13.Slider("Island collect range", 12, 2, 150, "m").When(() => IslC2.V);
        public static readonly Check IslQ = g13.Check("Quest items and notes too", true).When(() => IslC2.V);
        public static readonly Check Chop = g13.Check("Auto chop trees").Key(BindMode.AlwaysOn);
        public static readonly Slider ChopR = g13.Slider("Chop range", 8, 2, 60, "m").When(() => Chop.V);
        public static readonly Check Dig = g13.Check("Auto dig treasure").Key(BindMode.AlwaysOn);
        public static readonly Slider DigR = g13.Slider("Dig range", 10, 2, 150, "m").When(() => Dig.V);
        public static readonly Check Nets = g13.Check("Empty collection nets").Key(BindMode.AlwaysOn);
        public static readonly Slider Rate = g13.Slider("Pickups per second", 12, 1, 60);
        public static readonly Check Full = g13.Check("Stop when the bag is full", true);

        static readonly Group g14 = tAuto.Group("Hook and fishing", 0, 0.4f);
        public static readonly Check HookFast = g14.Check("Instant hook gathering");
        public static readonly Check HookPull = g14.Check("Fast hook reel");
        public static readonly Slider HookMul = g14.Slider("Reel speed", 300, 100, 1500, "%", 50).When(() => HookPull.V);
        public static readonly Check Fish = g14.Check("Auto fish").Key(BindMode.AlwaysOn);
        public static readonly Slider FishF = g14.Slider("Cast power", 60, 10, 100, "%", 5).When(() => Fish.V);
        public static readonly Check Bite = g14.Check("Instant bite");
        static readonly Note nf = g14.Note("Hold a rod and look at the water.");

        static readonly Group g15 = tAuto.Group("Cooking and water", 1, 0.55f);
        public static readonly Check Cook = g15.Check("Auto cook, smelt and purify").Key(BindMode.AlwaysOn);
        public static readonly Combo CookF = g15.Multi("Stations", 7, "Grills", "Smelters", "Purifiers").When(() => Cook.V);
        public static readonly Combo CookD = g15.Multi("Do", 7, "Fill", "Fuel", "Collect").When(() => Cook.V);
        public static readonly Slider CookKeep = g15.Slider("Keep in the bag", 0, 0, 20).When(() => Cook.V);
        public static readonly Check InstCook = g15.Check("Instant cooking");
        public static readonly Check FreeFuel = g15.Check("Endless station fuel");
        public static readonly Check Eat = g15.Check("Auto eat").Key(BindMode.AlwaysOn);
        public static readonly Slider EatAt = g15.Slider("Eat below", 50, 5, 95, "%", 5).When(() => Eat.V);
        public static readonly Check EatRaw = g15.Check("Raw food is ok").When(() => Eat.V);
        public static readonly Check Drink = g15.Check("Auto drink").Key(BindMode.AlwaysOn);
        public static readonly Slider DrinkAt = g15.Slider("Drink below", 50, 5, 95, "%", 5).When(() => Drink.V);
        public static readonly Check Bottles = g15.Check("Refill bottles and cups");
        public static readonly Check Tanks = g15.Check("Endless tanks");

        static readonly Group g16 = tAuto.Group("Farm and raft", 1, 0.45f);
        public static readonly Check Crop = g16.Check("Water crops").Key(BindMode.AlwaysOn);
        public static readonly Check Harv = g16.Check("Harvest crops").Key(BindMode.AlwaysOn);
        public static readonly Check Plant = g16.Check("Replant from the bag").Key(BindMode.AlwaysOn);
        public static readonly Check Grow = g16.Check("Instant grow");
        public static readonly Check Feed = g16.Check("Keep animals fed");
        public static readonly Check Milk = g16.Check("Collect wool, milk and eggs").Key(BindMode.AlwaysOn);
        public static readonly Check Honey = g16.Check("Collect honey and nests").Key(BindMode.AlwaysOn);
        public static readonly Check Fix = g16.Check("Auto repair the raft").Key(BindMode.AlwaysOn);
        public static readonly Check Batt = g16.Check("Endless batteries");

        static readonly Tab tMe = Opts.Tab("Player", 7);
        static readonly Group g17 = tMe.Group("Survival", 0, 0.5f);
        public static readonly Check God = g17.Check("God mode").Key(BindMode.AlwaysOn);
        public static readonly Check NoHunger = g17.Check("No hunger");
        public static readonly Check NoThirst = g17.Check("No thirst");
        public static readonly Check Oxy = g17.Check("Endless oxygen");
        public static readonly Check NoFall = g17.Check("No fall damage");
        public static readonly Button HealB = g17.Button("Fill everything", () => Do("heal"));
        public static readonly Check Dura = g17.Check("Tools never break");
        public static readonly Check FreeCraft = g17.Check("Free crafting and building");
        public static readonly Check AllCraft = g17.Check("Every recipe unlocked");

        static readonly Group g18 = tMe.Group("Combat", 0, 0.5f);
        public static readonly Check Dmg = g18.Check("Damage multiplier").Key(BindMode.AlwaysOn);
        public static readonly Slider DmgMul = g18.Slider("Damage", 5, 2, 50, "x").When(() => Dmg.V);
        public static readonly Check OneHit = g18.Check("One hit kill").Key(BindMode.AlwaysOn);
        public static readonly Check Killa = g18.Check("Kill aura").Key(BindMode.Toggle);
        public static readonly Slider KillaR = g18.Slider("Aura range", 8, 2, 60, "m").When(() => Killa.V);
        public static readonly Slider KillaD = g18.Slider("Aura damage", 25, 1, 200).When(() => Killa.V);
        public static readonly Check Freeze = g18.Check("Freeze animals").Key(BindMode.AlwaysOn);
        public static readonly Check NoShark = g18.Check("Sharks leave the raft alone");
        public static readonly Button KillB = g18.Button("Kill everything hostile", () => Do("kill"));

        static readonly Group g19 = tMe.Group("Movement", 1, 1f);
        public static readonly Check Speed = g19.Check("Speed").Key(BindMode.AlwaysOn);
        public static readonly Slider SpeedV = g19.Slider("Walk and run speed", 180, 50, 1000, "%", 10).When(() => Speed.V);
        public static readonly Check Swim = g19.Check("Swim speed").Key(BindMode.AlwaysOn);
        public static readonly Slider SwimV = g19.Slider("Swimming speed", 250, 50, 1500, "%", 10).When(() => Swim.V);
        public static readonly Check Jump = g19.Check("Jump height").Key(BindMode.AlwaysOn);
        public static readonly Slider JumpV = g19.Slider("Jump power", 150, 50, 500, "%", 10).When(() => Jump.V);
        public static readonly Check Grav = g19.Check("Gravity").Key(BindMode.AlwaysOn);
        public static readonly Slider GravV = g19.Slider("Gravity amount", 50, 5, 200, "%", 5).When(() => Grav.V);
        public static readonly Check InfJump = g19.Check("Infinite jump").Key(BindMode.AlwaysOn);
        public static readonly Check Walk = g19.Check("Walk on water").Key(BindMode.AlwaysOn);
        public static readonly Check Fly = g19.Check("Fly", true).Key(BindMode.Toggle, KeyCode.F6);
        public static readonly Slider FlyV = g19.Slider("Fly speed", 12, 2, 80, "m/s").When(() => Fly.V);
        public static readonly Check Clip = g19.Check("Fly through walls", true).When(() => Fly.V);
        public static readonly Check Reach = g19.Check("Long reach");
        public static readonly Slider ReachV = g19.Slider("Reach", 8, 3, 40, "m").When(() => Reach.V);
        public static readonly Check TpAim = g19.Check("Teleport to crosshair", true).Key(BindMode.Hold);
        public static readonly Check TpRaft = g19.Check("Teleport to raft", true).Key(BindMode.Hold, KeyCode.F7);
        public static readonly Button TpRaftB = g19.Button("Go to raft", () => Do("raft"));
        public static readonly Button TpIsl = g19.Button("Go to nearest island", () => Do("island"));
        public static readonly Button TpTre = g19.Button("Go to nearest treasure", () => Do("treasure"));

        static readonly Tab tRaft = Opts.Tab("Raft", 9);
        static readonly Group g20 = tRaft.Group("Raft control", 0, 0.52f);
        public static readonly Check RSpeed = g20.Check("Raft speed").Key(BindMode.AlwaysOn);
        public static readonly Slider RSpeedV = g20.Slider("Drift speed", 300, 0, 1500, "%", 25).When(() => RSpeed.V);
        public static readonly Check Steer = g20.Check("Steer with arrow keys").Key(BindMode.AlwaysOn);
        public static readonly Slider SteerV = g20.Slider("Steering power", 8, 1, 40).When(() => Steer.V);
        public static readonly Check Anchor = g20.Check("Hold the raft still").Key(BindMode.Toggle);
        public static readonly Check Tough = g20.Check("Raft can't be damaged");
        public static readonly Button FixB = g20.Button("Repair everything", () => Do("repair"));
        public static readonly Check Fuel = g20.Check("Endless engine fuel");
        public static readonly Check More = g20.Check("More floating loot");
        public static readonly Slider MoreV = g20.Slider("Loot amount", 4, 2, 20, "x").When(() => More.V);

        static readonly Group g21 = tRaft.Group("Islands", 0, 0.48f);
        static readonly ChunkPointType[] points = { ChunkPointType.Landmark_Small, ChunkPointType.Landmark_Big, ChunkPointType.Landmark_Pilot, ChunkPointType.Landmark_Boat, ChunkPointType.Landmark_FloatingRaft, ChunkPointType.Landmark_RadioTower, ChunkPointType.Landmark_Vasagatan, ChunkPointType.Landmark_Balboa, ChunkPointType.Landmark_CaravanIsland, ChunkPointType.Landmark_Tangaroa, ChunkPointType.Landmark_VarunaPoint, ChunkPointType.Landmark_Temperance, ChunkPointType.Landmark_Utopia };
        public static ChunkPointType Point => points[IslT.V];
        public static readonly Combo IslT = g21.Combo("Island", 1, "Small island", "Big island", "Plane crash", "Shipwreck", "Floating raft", "Radio tower", "Vasagatan", "Balboa", "Caravan Town", "Tangaroa", "Varuna Point", "Temperance", "Utopia");
        public static readonly Slider IslD = g21.Slider("Distance ahead", 200, 50, 600, "m", 10);
        public static readonly Button IslB = g21.Button("Spawn island ahead", () => Do("spawnisland"));
        public static readonly Button TreB = g21.Button("Reveal all treasure", () => Do("reveal"));
        public static readonly Button NoteB = g21.Button("Unlock all notes", () => Do("notes"));
        public static readonly Button CharB = g21.Button("Unlock all characters", () => Do("chars"));

        static readonly Group g22 = tRaft.Group("Time and weather", 1, 0.45f);
        public static readonly Slider Hour = g22.Slider("Hour", 12, 0, 23.5f, "h", 0.5f);
        public static readonly Button HourB = g22.Button("Set time", () => Do("time"));
        public static readonly Check HourF = g22.Check("Freeze at this hour");
        public static readonly Combo WeaT = g22.Combo("Weather", 1, "Default", "Calm", "Fog", "Big waves", "Rain", "Snow", "Snow storm");
        public static readonly Button WeaB = g22.Button("Set weather", () => Do("weather"));
        public static readonly Check WeaF = g22.Check("Keep this weather");

        static readonly Group g23 = tRaft.Group("Spawn animals", 1, 0.55f);
        public static readonly AI_NetworkBehaviourType[] Beasts = { AI_NetworkBehaviourType.Llama, AI_NetworkBehaviourType.Goat, AI_NetworkBehaviourType.Chicken, AI_NetworkBehaviourType.Shark, AI_NetworkBehaviourType.Boar, AI_NetworkBehaviourType.Bear, AI_NetworkBehaviourType.PolarBear, AI_NetworkBehaviourType.Hyena, AI_NetworkBehaviourType.Rat, AI_NetworkBehaviourType.StoneBird, AI_NetworkBehaviourType.PufferFish, AI_NetworkBehaviourType.AnglerFish, AI_NetworkBehaviourType.BugSwarm_Bee, AI_NetworkBehaviourType.Dolphin, AI_NetworkBehaviourType.Whale, AI_NetworkBehaviourType.Turtle, AI_NetworkBehaviourType.Stingray, AI_NetworkBehaviourType.BirdPack, AI_NetworkBehaviourType.Puffin };
        static readonly string[] beastNames = { "Llama", "Goat", "Chicken", "Shark", "Warthog", "Bear", "Polar bear", "Hyena", "Lurker", "Screecher", "Poison puffer", "Angler fish", "Bee swarm", "Dolphin", "Whale", "Turtle", "Stingray", "Bird flock", "Puffin" };
        public static readonly ListBox BeastL = g23.List("Animals", 9, () => beastNames);
        public static readonly Button BeastB = g23.Button("Spawn", () => Do("beast"));
        public static readonly Button TameB = g23.Button("Tame nearby animals", () => Do("tame"));

        static readonly Tab tItem = Opts.Tab("Items", 10);
        static readonly Group g24 = tItem.Group("Item giver", 0, 1f);
        public static readonly TextBox Find = g24.Text("search");
        public static readonly List<string> ItemRows = new List<string>();
        public static readonly ListBox ItemL = g24.List("Items", 20, () => ItemRows);
        public static readonly Slider Amount = g24.Slider("Amount", 20, 1, 200);
        public static readonly Button GiveB = g24.Button("Give", () => Do("give"));
        static readonly Group g25 = tItem.Group("Your bag", 1, 0.5f);
        public static readonly Button MaxB = g25.Button("Repair and refill all items", () => Do("fixitems"));
        public static readonly Button StackB = g25.Button("Max every stack", () => Do("stacks"));
        public static readonly Button DupB = g25.Button("Copy the held item", () => Do("dupe"));
        public static readonly Button LearnB = g25.Button("Learn every recipe", () => Do("learn"));
        static readonly Group g26 = tItem.Group("Quick kits", 1, 0.5f);
        public static readonly Button K1 = g26.Button("Building materials", () => Do("kit1"));
        public static readonly Button K2 = g26.Button("Metals and electronics", () => Do("kit2"));
        public static readonly Button K3 = g26.Button("Titanium tools", () => Do("kit3"));
        public static readonly Button K4 = g26.Button("Food and water", () => Do("kit4"));
        public static readonly Button K5 = g26.Button("Diving gear", () => Do("kit5"));

        static readonly Tab tCfg = Opts.Tab("Config", 8);
        static readonly Group g27 = tCfg.Group("Presets", 0, 1f);
        static string[] files = new string[0];
        public static void Refresh() => files = Opts.Files();
        public static readonly ListBox CfgList = g27.List("configs", 14, () => files);
        public static readonly TextBox CfgName = g27.Text("name");
        static string CfgTarget => CfgName.V.Trim() != "" ? CfgName.V.Trim() : CfgList.Sel < files.Length ? files[CfgList.Sel] : "default";
        public static Action<string> Log = s => { };
        public static Action<string> Do = s => { };
        public static readonly Button CfgLoad = g27.Button("Load", () => Log(Opts.LoadFile(CfgTarget) ? "Loaded " + CfgTarget : "No config called " + CfgTarget));
        public static readonly Button CfgSave = g27.Button("Save", () => { var n = CfgTarget; Opts.SaveFile(n); Refresh(); Log("Saved " + n); });
        public static readonly Button CfgDel = g27.Button("Delete", () => { var n = CfgTarget; Opts.DeleteFile(n); Refresh(); Log("Deleted " + n); });
        public static readonly Button CfgReset = g27.Button("Reset", Opts.ResetAll);
        static readonly Group g28 = tCfg.Group("Menu", 1, 0.5f);
        public static readonly Check MenuKey = g28.Check("Menu key", true).Key(BindMode.Toggle, KeyCode.Insert);
        public static readonly Check MenuCol = g28.Check("Menu color", true).Color(out Accent, "95B806FF");
        public static Col Accent;
        public static readonly Combo Dpi = g28.Combo("Menu size", 0, "100%", "125%", "150%", "175%", "200%");
        public static readonly Check LockMenu = g28.Check("Lock menu position");
        static readonly Group g29 = tCfg.Group("Share", 1, 0.5f);
        public static readonly Button CfgExp = g29.Button("Export to clipboard", () => { GUIUtility.systemCopyBuffer = Opts.Export(); Log("Copied config"); });
        public static readonly Button CfgImp = g29.Button("Import from clipboard", () => { Opts.Import(GUIUtility.systemCopyBuffer ?? ""); Log("Imported config"); });
        static readonly Note n1 = g29.Note("The preset called default loads");
        static readonly Note n2 = g29.Note("by itself when the game starts.");

        public static float Px => 1 + Dpi.V * 0.25f;
    }
}
