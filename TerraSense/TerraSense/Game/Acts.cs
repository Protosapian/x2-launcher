using System;
using System.Collections.Generic;
using System.Linq;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Terraria;
using Terraria.Audio;
using Terraria.DataStructures;
using Terraria.GameContent;
using Terraria.GameContent.Events;
using Terraria.GameContent.UI;
using Terraria.ID;
using Terraria.ModLoader;

namespace TerraSense
{
    public static class Acts
    {
        static string itemKey, mobKey, buffKey;
        static readonly Queue<Point> vein = new Queue<Point>();
        static int veinType, reveal = -1;
        static bool breaking, crafted;

        static Player P => Main.LocalPlayer;
        static readonly IEntitySource from = new EntitySource_Misc("TerraSense");

        public static void Lists()
        {
            S.ItemG.Icon = ItemIcon; S.MobG.Icon = MobIcon;
            S.BuffG.Icon = id => TextureAssets.Buff[id].Value is Texture2D t ? (t, t.Bounds) : null;
            S.ItemG.Tip = id =>
            {
                var i = ContentSamples.ItemsByType[id];
                var l = new List<string> { i.Name };
                if (i.damage > 0) l.Add(i.damage + " damage");
                if (i.defense > 0) l.Add(i.defense + " defense");
                if (i.pick > 0) l.Add(i.pick + "% pickaxe power");
                if (i.ModItem != null) l.Add("From " + i.ModItem.Mod.DisplayNameClean);
                l.Add("ID " + id);
                return l.ToArray();
            };
            S.MobG.Tip = id =>
            {
                var n = ContentSamples.NpcsByNetId[id];
                var l = new List<string> { Name(id), n.lifeMax + " health" };
                if (n.damage > 0) l.Add(n.damage + " damage");
                if (n.ModNPC != null) l.Add("From " + n.ModNPC.Mod.DisplayNameClean);
                return l.ToArray();
            };
            S.BuffG.Tip = id => new[] { Lang.GetBuffName(id), Main.debuff[id] ? "Debuff" : "Buff" };
            S.ItemG.Pick = (id, full) => { if (Ready()) Give(id, full ? 0 : (int)S.ItemN.V); };
            S.MobG.Pick = (id, _) => { if (Ready() && SoloOnly()) Spawn(id); };
            S.BuffG.Pick = (id, off) => { if (Ready()) { if (off) P.ClearBuff(id); else P.AddBuff(id, (int)S.BuffT.V * 3600); } };
        }

        static bool Ready()
        {
            if (Rules.On) return true;
            Hud.Log("Only works in singleplayer or a world you host, with PvP off");
            return false;
        }

        static bool SoloOnly()
        {
            if (Rules.Solo) return true;
            Hud.Log("That one is singleplayer only");
            return false;
        }

        static (Texture2D, Rectangle)? ItemIcon(int id)
        {
            Main.GetItemDrawFrame(id, out var t, out var f);
            return t == null ? null : (t, f);
        }

        static (Texture2D, Rectangle)? MobIcon(int id)
        {
            Main.instance.LoadNPC(id);
            var t = TextureAssets.Npc[id].Value;
            return t == null ? null : (t, new Rectangle(0, 0, t.Width, t.Height / Math.Max(1, Main.npcFrameCount[id])));
        }

        static string Name(int id) => Lang.GetNPCNameValue(id) is var s && s.StartsWith("NPCName.") ? Esp.Nice(NPCID.Search.GetName(id)) : s;

        public static void Tick()
        {
            if (S.Craft.V != crafted) { crafted = S.Craft.V; if (Rules.On) Recipe.FindRecipes(); }
            if (!Menu.Open) return;
            string k = S.ItemFind.V + S.ItemCat.V + "," + S.ItemSort.V;
            if (k != itemKey) { itemKey = k; Items(); }
            k = S.MobFind.V + S.MobCat.V;
            if (k != mobKey) { mobKey = k; Mobs(); }
            if (S.BuffFind.V != buffKey) { buffKey = S.BuffFind.V; Buffs(); }
        }

        static bool Has(string name, string find) => find == "" || name.Contains(find, StringComparison.OrdinalIgnoreCase);

        public static void Items()
        {
            string find = S.ItemFind.V.Trim();
            bool Fits(Item i) => S.ItemCat.V switch
            {
                1 => i.damage > 0 && i.ammo == AmmoID.None && i.pick + i.axe + i.hammer == 0 && !i.accessory,
                2 => i.pick + i.axe + i.hammer + i.fishingPole > 0 || i.shoot > 0 && Main.projHook[i.shoot],
                3 => i.headSlot >= 0 || i.bodySlot >= 0 || i.legSlot >= 0,
                4 => i.accessory,
                5 => i.createTile >= 0 || i.createWall >= 0,
                6 => i.consumable && i.useStyle > 0 && (i.buffType > 0 || i.healLife > 0 || i.healMana > 0 || i.potion),
                7 => i.ammo != AmmoID.None,
                8 => i.mountType >= 0 || i.buffType > 0 && (Main.vanityPet[i.buffType] || Main.lightPet[i.buffType]),
                9 => i.material,
                10 => i.ModItem != null,
                _ => true
            };
            var all = ContentSamples.ItemsByType.Values.Where(i => i.type > 0 && i.Name != "" && !ItemID.Sets.Deprecated[i.type] && Has(i.Name, find) && Fits(i));
            all = S.ItemSort.V switch
            {
                1 => all.OrderBy(i => i.Name, StringComparer.OrdinalIgnoreCase),
                2 => all.OrderByDescending(i => i.rare).ThenBy(i => i.type),
                3 => all.OrderByDescending(i => i.value).ThenBy(i => i.type),
                _ => all.OrderBy(i => i.type)
            };
            S.ItemRows.Clear();
            S.ItemRows.AddRange(all.Select(i => i.type));
            S.ItemG.Scroll = 0;
        }

        public static void Mobs()
        {
            string find = S.MobFind.V.Trim();
            bool Fits(NPC n)
            {
                bool boss = n.boss || NPCID.Sets.ShouldBeCountedAsBoss[n.type], calm = n.lifeMax <= 5 && n.damage == 0 || NPCID.Sets.CountsAsCritter[n.type];
                return S.MobCat.V switch { 1 => boss, 2 => !boss && !n.townNPC && !calm && !n.friendly, 3 => n.townNPC, 4 => calm, 5 => n.ModNPC != null, _ => true };
            }
            S.MobRows.Clear();
            S.MobRows.AddRange(ContentSamples.NpcsByNetId.Values.Where(n => n.netID > 0 && n.netID == n.type && Name(n.type) != "" && Has(Name(n.type), find) && Fits(n)).Select(n => n.type).OrderBy(t => t));
            S.MobG.Scroll = 0;
        }

        public static void Buffs()
        {
            string find = S.BuffFind.V.Trim();
            S.BuffRows.Clear();
            for (int i = 1; i < BuffLoader.BuffCount; i++)
                if (Lang.GetBuffName(i) is { Length: > 0 } n && Has(n, find) && !Main.vanityPet[i] && !Main.lightPet[i]) S.BuffRows.Add(i);
            S.BuffG.Scroll = 0;
        }

        static readonly int[] best = { PrefixID.Legendary, PrefixID.Unreal, PrefixID.Mythical, PrefixID.Legendary2, PrefixID.Menacing, PrefixID.Godly, PrefixID.Demonic, PrefixID.Light };
        public static bool Forge(Item i)
        {
            if (i.IsAir || !i.CanHavePrefixes()) return false;
            foreach (int p in best) if (i.CanRollPrefix(p) && i.CanApplyPrefix(p)) return i.prefix == p || Reroll(i, p);
            return false;
        }
        static bool Reroll(Item i, int p) { i.ResetPrefix(); return i.Prefix(p); }

        public static void Give(int id, int n)
        {
            int max = ContentSamples.ItemsByType[id].maxStack;
            if (n <= 0) n = max;
            // Gear that doesn't stack would bury the player under hundreds of drops.
            if (max == 1) n = Math.Min(n, 20);
            for (int left = n; left > 0;)
            {
                var i = new Item();
                i.SetDefaults(id);
                i.stack = Math.Min(left, max);
                left -= i.stack;
                if (S.ItemBest.V) Forge(i);
                var rest = P.GetItem(P.whoAmI, i, GetItemSettings.InventoryEntityToPlayerInventorySettings);
                if (rest.stack > 0) P.QuickSpawnItem(from, rest, rest.stack);
            }
            Hud.Log("Got " + (n > 1 ? n + " " : "") + Lang.GetItemNameValue(id));
        }

        static void Spawn(int id)
        {
            var kind = ContentSamples.NpcsByNetId[id];
            for (int k = 0; k < (int)S.MobN.V; k++)
            {
                if (kind.boss || NPCID.Sets.ShouldBeCountedAsBoss[id]) 
                {
                    int before = NPC.CountNPCS(id);
                    NPC.SpawnOnPlayer(P.whoAmI, id);
                    // Golem and Duke Fishron only come through their altar and the ocean.
                    if (NPC.CountNPCS(id) == before) NPC.NewNPC(from, (int)P.Center.X, (int)P.Center.Y - 400, id);
                    continue;
                }
                int side = (k % 2 == 0 ? 1 : -1) * (160 + k / 2 * 40);
                NPC.NewNPC(from, (int)P.Center.X + side, (int)P.Bottom.Y - 16, id);
            }
            Hud.Log("Spawned " + Name(id));
        }

        public static void Vein(int x, int y, int type)
        {
            if (breaking) return;
            veinType = type;
            var seen = new HashSet<Point> { new Point(x, y) };
            var open = new Queue<Point>(seen);
            while (open.Count > 0 && seen.Count < 500)
            {
                var p = open.Dequeue();
                for (int i = -1; i <= 1; i++)
                    for (int j = -1; j <= 1; j++)
                    {
                        var q = new Point(p.X + i, p.Y + j);
                        if (!WorldGen.InWorld(q.X, q.Y, 10) || !Main.tile[q.X, q.Y].HasTile || Main.tile[q.X, q.Y].TileType != type || !seen.Add(q)) continue;
                        open.Enqueue(q); vein.Enqueue(q);
                    }
            }
        }

        public static void Clear() { vein.Clear(); reveal = -1; }

        public static void World()
        {
            breaking = true;
            for (int i = 0; i < 10 && vein.Count > 0; i++)
            {
                var q = vein.Dequeue();
                if (!Main.tile[q.X, q.Y].HasTile || Main.tile[q.X, q.Y].TileType != veinType) continue;
                WorldGen.KillTile(q.X, q.Y);
                if (Main.netMode == NetmodeID.MultiplayerClient) NetMessage.SendData(MessageID.TileManipulation, -1, -1, null, 0, q.X, q.Y);
            }
            breaking = false;
            if (reveal < 0) return;
            // Spread over a few seconds, since a large world is 20 million blocks.
            for (int i = 0; i < 40 && reveal < Main.maxTilesX; i++, reveal++)
                for (int y = 0; y < Main.maxTilesY; y++)
                    if (WorldGen.InWorld(reveal, y)) Main.Map.Update(reveal, y, 255);
            if (reveal < Main.maxTilesX) return;
            reveal = -1;
            Main.refreshMap = true;
            Hud.Log("The whole map is revealed");
        }

        public static void Tp(Vector2 at)
        {
            at = Vector2.Clamp(at, new Vector2(700), new Vector2(Main.maxTilesX, Main.maxTilesY) * 16 - new Vector2(700));
            at -= new Vector2(P.width / 2f, P.height / 2f);
            P.RemoveAllGrapplingHooks();
            P.Teleport(at, TeleportationStyleID.RodOfDiscord);
            P.velocity = Vector2.Zero;
            P.fallStart = (int)(P.position.Y / 16);
            Me.Moved();
            if (Main.netMode == NetmodeID.MultiplayerClient) NetMessage.SendData(MessageID.TeleportEntity, -1, -1, null, 0, P.whoAmI, at.X, at.Y, TeleportationStyleID.RodOfDiscord);
        }

        static bool Solid(int x, int y) => Main.tile[x, y].HasUnactuatedTile && Main.tileSolid[Main.tile[x, y].TileType];

        // First spot at or below y where the player fits with something to stand on.
        static bool Land(int x, int y, int until, out Vector2 at)
        {
            for (int ty = Math.Max(y, 45); ty < Math.Min(until, Main.maxTilesY - 45); ty++)
            {
                bool room = true;
                for (int i = 0; i < 2 && room; i++) for (int j = 1; j <= 3 && room; j++) room = !Solid(x + i, ty - j) && Main.tile[x + i, ty - j].LiquidAmount == 0;
                if (!room || !Solid(x, ty) && !Solid(x + 1, ty) && Main.tile[x, ty].LiquidAmount == 0) continue;
                at = new Vector2(x * 16 + 16, ty * 16 - 24);
                return true;
            }
            at = default;
            return false;
        }

        static void Near(Func<int, int, bool> want, string name)
        {
            Point? hit = null; float far = float.MaxValue; var me = P.Center / 16;
            for (int x = 45; x < Main.maxTilesX - 45; x++)
                for (int y = 45; y < Main.maxTilesY - 45; y++)
                    if (want(x, y))
                    {
                        float d = Vector2.DistanceSquared(me, new Vector2(x, y));
                        if (d < far) { far = d; hit = new Point(x, y); }
                    }
            if (hit is Point p) Tp(new Vector2(p.X * 16 + 16, p.Y * 16)); else Hud.Log("No " + name + " in this world right now");
        }
        static bool Is(int x, int y, int type) => Main.tile[x, y].HasTile && Main.tile[x, y].TileType == type;

        static void Go(string where)
        {
            switch (where)
            {
                case "spawn": Tp(new Vector2(Main.spawnTileX * 16 + 8, Main.spawnTileY * 16 - 24)); break;
                case "bed":
                    if (P.SpawnX < 0) Hud.Log("You haven't set a bed yet"); else Tp(new Vector2(P.SpawnX * 16 + 8, P.SpawnY * 16 - 24));
                    break;
                case "death":
                    if (!P.showLastDeath) Hud.Log("You haven't died here yet"); else Tp(P.lastDeathPostion);
                    break;
                case "dungeon": Tp(new Vector2(Main.dungeonX * 16 + 8, Main.dungeonY * 16 - 40)); break;
                case "hell":
                    for (int k = 0; k < 400; k++)
                        if (Land(Main.maxTilesX / 2 + (k % 2 == 0 ? k : -k) * 2, Main.UnderworldLayer + 25, Main.maxTilesY - 60, out var h) && Main.tile[(int)h.X / 16, (int)h.Y / 16 + 2].LiquidAmount == 0) { Tp(h); return; }
                    Hud.Log("No safe spot down there");
                    break;
                case "left":
                case "right":
                    if (Land(where == "left" ? 250 : Main.maxTilesX - 250, 50, (int)Main.worldSurface + 100, out var o)) Tp(o); else Hud.Log("Couldn't find the beach");
                    break;
                case "temple": Near((x, y) => Is(x, y, TileID.LihzahrdAltar), "temple altar"); break;
                case "shimmer": Near((x, y) => Main.tile[x, y].LiquidAmount > 200 && Main.tile[x, y].LiquidType == LiquidID.Shimmer && Main.tile[x, y - 1].LiquidAmount == 0, "shimmer"); break;
                case "bulb": Near((x, y) => Is(x, y, TileID.PlanteraBulb), "Plantera bulb"); break;
                case "heart": Near((x, y) => Is(x, y, TileID.Heart), "life crystal"); break;
                case "chest": Near((x, y) => Main.tile[x, y].HasTile && TileID.Sets.BasicChest[Main.tile[x, y].TileType], "chest"); break;
            }
        }

        static readonly int[][] kits =
        {
            new int[] { ItemID.Zenith, ItemID.SolarFlareHelmet, ItemID.SolarFlareBreastplate, ItemID.SolarFlareLeggings, ItemID.FireGauntlet, ItemID.CelestialShell, ItemID.WarriorEmblem, ItemID.AnkhShield, ItemID.TerrasparkBoots, ItemID.WingsSolar },
            new int[] { ItemID.SDMG, ItemID.Phantasm, ItemID.VortexHelmet, ItemID.VortexBreastplate, ItemID.VortexLeggings, ItemID.SniperScope, ItemID.RangerEmblem, ItemID.AnkhShield, ItemID.TerrasparkBoots, ItemID.WingsVortex, ItemID.EndlessMusketPouch, ItemID.EndlessQuiver, ItemID.MoonlordBullet, ItemID.MoonlordArrow },
            new int[] { ItemID.LastPrism, ItemID.LunarFlareBook, ItemID.NebulaHelmet, ItemID.NebulaBreastplate, ItemID.NebulaLeggings, ItemID.CelestialEmblem, ItemID.ManaFlower, ItemID.AnkhShield, ItemID.TerrasparkBoots, ItemID.WingsNebula },
            new int[] { ItemID.EmpressBlade, ItemID.StardustDragonStaff, ItemID.RainbowWhip, ItemID.StardustHelmet, ItemID.StardustBreastplate, ItemID.StardustLeggings, ItemID.PapyrusScarab, ItemID.SummonerEmblem, ItemID.TerrasparkBoots, ItemID.WingsStardust },
            new int[] { ItemID.SolarFlarePickaxe, ItemID.LunarHamaxeSolar, ItemID.HandOfCreation, ItemID.WireKite, ItemID.MagicMirror, ItemID.Torch, ItemID.Wood, ItemID.StoneBlock, ItemID.GrayBrick, ItemID.Glass, ItemID.Rope, ItemID.WoodPlatform, ItemID.Wire },
        };

        public static void Do(string what)
        {
            if (!Ready()) return;
            if (what.StartsWith("tp ")) { Go(what.Substring(3)); return; }
            if (what is "time" or "event" or "noevent" && !SoloOnly()) return;
            switch (what)
            {
                case "heal": P.statLife = P.statLifeMax2; P.statMana = P.statManaMax2; break;
                case "kill":
                    int dead = 0;
                    foreach (var n in Main.ActiveNPCs) if (n.CanBeChasedBy()) { n.StrikeInstantKill(); dead++; }
                    Hud.Log("Killed " + dead);
                    break;
                case "reveal": if (reveal < 0) { reveal = 0; Hud.Log("Revealing the map..."); } break;
                case "stacks":
                    foreach (var i in P.inventory) if (!i.IsAir && i.maxStack > 1) i.stack = i.maxStack;
                    break;
                case "forge":
                    int done = 0;
                    foreach (var i in P.inventory.Concat(P.armor)) if (Forge(i)) done++;
                    Hud.Log("Best modifier on " + done + " items");
                    break;
                case "dupe":
                    if (P.HeldItem.IsAir) { Hud.Log("Hold something first"); break; }
                    P.QuickSpawnItem(from, P.HeldItem.Clone(), P.HeldItem.stack);
                    break;
                case "kit6": Give(ItemID.PlatinumCoin, 100); break;
                case "time":
                    double h = S.Hour.V;
                    bool day = h >= 4.5 && h < 19.5;
                    Main.SkipToTime((int)((day ? h - 4.5 : h >= 19.5 ? h - 19.5 : h + 4.5) * 3600), day);
                    break;
                case "event": Start(S.EventL.Sel); break;
                case "noevent":
                    Main.bloodMoon = Main.eclipse = false;
                    Main.invasionType = 0; Main.invasionSize = 0; Main.invasionDelay = 0;
                    Main.stopMoonEvent(); Main.StopRain(); Main.StopSlimeRain(); Sandstorm.StopSandstorm();
                    BirthdayParty.ManualParty = BirthdayParty.GenuineParty = false;
                    LanternNight.ManualLanterns = LanternNight.GenuineLanterns = false;
                    Hud.Log("Every event is over");
                    break;
                default:
                    if (what.StartsWith("kit"))
                        foreach (int id in kits[what[3] - '1']) Give(id, ContentSamples.ItemsByType[id].maxStack > 1 ? 999 : 1);
                    break;
            }
        }

        static void Start(int k)
        {
            void Night() { if (Main.dayTime) Main.SkipToTime(0, false); }
            switch (k)
            {
                case 0: Night(); Main.bloodMoon = true; break;
                case 1: Main.SkipToTime(0, true); Main.eclipse = true; break;
                case 2: case 3: case 4: case 5:
                    if (Main.invasionType != 0) { Hud.Log("An invasion is already on"); return; }
                    int hearts = P.ConsumedLifeCrystals;
                    // The game refuses to send an army at someone with fewer than 200 health.
                    P.ConsumedLifeCrystals = Math.Max(5, hearts);
                    Main.invasionDelay = 0;
                    Main.StartInvasion(new[] { InvasionID.GoblinArmy, InvasionID.SnowLegion, InvasionID.PirateInvasion, InvasionID.MartianMadness }[k - 2]);
                    P.ConsumedLifeCrystals = hearts;
                    break;
                case 6: Night(); Main.startPumpkinMoon(); break;
                case 7: Night(); Main.startSnowMoon(); break;
                case 8: Main.StopRain(); Main.StartSlimeRain(); break;
                case 9: Main.StartRain(); break;
                case 10: Sandstorm.StartSandstorm(); break;
                case 11: BirthdayParty.ManualParty = true; break;
                case 12: Night(); LanternNight.ManualLanterns = true; break;
            }
            SoundEngine.PlaySound(SoundID.Roar);
            Hud.Log(S.EventL.Items()[k] + " started");
        }
    }
}
