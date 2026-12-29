using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Terraria;
using Terraria.DataStructures;
using Terraria.GameInput;
using Terraria.Graphics;
using Terraria.Graphics.Light;
using Terraria.ID;
using Terraria.ModLoader;

namespace TerraSense
{
    class Calm : Terraria.Graphics.Effects.CustomSky { public override void Activate(Vector2 p, params object[] a) { } public override void Deactivate(params object[] a) { } public override void Draw(SpriteBatch s, float a, float b) { } public override bool IsActive() => false; public override void Reset() { } public override void Update(GameTime t) { } }

    public class Test : ModSystem
    {
        static bool done; static int ok, bad;
        static StreamWriter log;
        static void Say(string s) { log.WriteLine(s); log.Flush(); }
        static void Is(string n, bool v, object extra = null) { if (v) ok++; else bad++; Say((v ? "ok   " : "FAIL ") + n + (extra == null ? "" : "   [" + extra + "]")); }
        static Player P => Main.player[0];
        static readonly List<string> logs = new List<string>();

        static void Set(Check c, bool v) { c.V = v; if (c.B != null) c.B.Active = v; }
        static void Off() { foreach (var o in Opts.All) o.Reset(); foreach (var b in Opts.Binds) b.B.Active = false; Me.Target = null; }

        static void Step(int n = 1, bool world = false)
        {
            for (int i = 0; i < n; i++)
            {
                Rules.Tick();
                P.fallStart = P.fallStart2 = (int)(P.position.Y / 16);
                P.Update(0);
                if (S.AimHeld.V) Me.AimStart();
                for (int k = 0; k < 1000; k++) if (Main.projectile[k].active) Main.projectile[k].Update(k);
                Me.AimStop();
                if (world) { for (int k = 0; k < 200; k++) if (Main.npc[k].active) Main.npc[k].UpdateNPC(k); }
                Acts.World(); Fx.Tick();
            }
        }

        static void Fresh()
        {
            var p = new Player { name = "test", active = true, whoAmI = 0 };
            Main.player[0] = p;
            p.ConsumedLifeCrystals = 15; p.ConsumedManaCrystals = 9; p.statLife = 400; p.statMana = 200;
            p.position = new Vector2(Main.spawnTileX * 16, Main.spawnTileY * 16 - 42);
            p.fallStart = p.fallStart2 = (int)(p.position.Y / 16);
            foreach (var n in Main.npc) n.active = false;
            foreach (var q in Main.projectile) q.active = false;
            foreach (var i in Main.item) i.TurnToAir();
            Main.screenPosition = p.Center - new Vector2(960, 540);
            Off(); Step(3);
        }

        static NPC Mob(int type, Vector2 at) { int k = NPC.NewNPC(new EntitySource_Misc("t"), (int)at.X, (int)at.Y, type); var n = Main.npc[k]; n.Center = at; return n; }

        static void Run(string n, Action a) { try { Fresh(); a(); } catch (Exception e) { Is(n, false, e.ToString().Replace("\n", " | ")[..Math.Min(900, e.ToString().Length)]); } }

        public override void Load() { Main.OnTickForThirdPartySoftwareOnly += Go; On_CombatText.NewText_Rectangle_Color_string_bool_bool += (o, r, c, t, d, e) => 100; On_PopupText.NewText_PopupTextContext_Item_int_bool_bool += (o, a, b, c, d, e) => -1; On_PopupText.NewText_AdvancedPopupRequest_Vector2 += (o, a, b) => -1; On_WorldGen.SaveAndQuit += (o, a) => { }; On_WorldGen.saveToonWhilePlaying += o => { }; On_WorldGen.saveAndPlay += o => { }; Terraria.GameContent.Achievements.On_AchievementsHelper.HandleRunning += (o, a) => { }; Terraria.GameContent.Achievements.On_AchievementsHelper.HandleMining += o => { }; Terraria.GameContent.Achievements.On_AchievementsHelper.HandleSpecialEvent += (o, a, b) => { }; Terraria.GameContent.Achievements.On_AchievementsHelper.HandleOnEquip += (o, a, b, c) => { }; On_Player.KillMe += (o, p, r, d, h, v) => { deaths.Add(r.GetDeathText("p") + " " + d + new System.Diagnostics.StackTrace().ToString().Split('\n')[3].Trim()); o(p, r, d, h, v); }; On_Netplay.UpdateConnectedClients += o => { }; On_Lighting.AddLight_int_int_float_float_float += (o, a, b, c, d, e) => { }; On_Player.UpdateBiomes += (o, p) => { }; }
        static readonly List<string> deaths = new List<string>();
        static void Go()
        {
            if (done) return;
            done = true;
            log = new StreamWriter("/tmp/test.log");
            S.Log = s => logs.Add(s);
            var scr = new SpriteViewMatrix(null); scr.SetViewportOverride(new Viewport(0, 0, 1920, 1080));
            Main.GameViewMatrix = scr;
            Main.screenWidth = 1920; Main.screenHeight = 1080;
            Terraria.Graphics.Effects.SkyManager.Instance["Slime"] = new Calm();
            Main.hasFocus = true; Rules.Server = false; Main.netMode = 0; Main.myPlayer = 0; Main.gameMenu = false;
            var fails = new List<string>();

            Run("rules", () =>
            {
                Is("on in singleplayer", Rules.On); Is("mod player there", P.GetModPlayer<Me>() != null, P.whoAmI + " " + Main.myPlayer + " " + Main.netMode + " dead " + P.dead + " life " + P.statLife + " srv " + Rules.Server + " pos " + P.position + " mp " + P.ModPlayers.Length);
                Main.netMode = 1; Rules.Tick(); Is("off on someone else's server", !Rules.On);
                typeof(Main).GetField("tServer", BindingFlags.NonPublic | BindingFlags.Static).SetValue(null, new System.Diagnostics.Process());
                Rules.Tick(); Is("on when hosting", Rules.On);
                P.hostile = true; Rules.Tick(); Is("off in pvp", !Rules.On); P.hostile = false;
                typeof(Main).GetField("tServer", BindingFlags.NonPublic | BindingFlags.Static).SetValue(null, null);
                Main.netMode = 0; Rules.Tick();
            });
            Main.netMode = 0;

            Run("god", () =>
            {
                P.Hurt(PlayerDeathReason.LegacyDefault(), 150, 1); int hurt = P.statLife; Is("hurts without god", hurt < 400, hurt);
                P.immuneTime = 0; P.immune = false; Set(S.God, true); P.statLife = 400;
                P.Hurt(PlayerDeathReason.LegacyDefault(), 5000, 1); Is("god blocks damage", P.statLife == 400 && !P.dead, P.statLife);
                P.KillMe(PlayerDeathReason.LegacyDefault(), 9999, 0); Is("god blocks death", !P.dead);
                P.AddBuff(BuffID.OnFire, 600); P.lifeRegen = 0; Step(200); Is("god survives fire", P.statLife == P.statLifeMax2, P.statLife);
            });

            Run("debuffs", () => { Set(S.NoDebuff, true); Step(); P.AddBuff(BuffID.Frozen, 600); P.AddBuff(BuffID.Poisoned, 600); P.AddBuff(BuffID.Ironskin, 600); Step(2); Is("no debuffs", !P.HasBuff(BuffID.Frozen) && !P.HasBuff(BuffID.Poisoned) && P.HasBuff(BuffID.Ironskin), string.Join(",", P.buffType.Where(b => b > 0)) + " immune " + P.buffImmune[BuffID.Frozen] + P.buffImmune[BuffID.Poisoned] + S.NoDebuff.V + P.dead); });

            Run("fly", () =>
            {
                P.position = new Vector2(Main.spawnTileX * 16, (float)(Main.worldSurface + 60) * 16); Step();
                Set(S.Fly, true); Step(); var a = P.position;
                PlayerInput.Triggers.Current.Right = true; Step(40); PlayerInput.Triggers.Current.Right = false;
                Is("fly right through rock", Math.Abs(P.position.X - a.X - 560) < 1 && Math.Abs(P.position.Y - a.Y) < 1, P.position - a);
                a = P.position; PlayerInput.Triggers.Current.Up = true; Step(20); PlayerInput.Triggers.Current.Up = false;
                Is("fly up", Math.Abs(a.Y - P.position.Y - 280) < 1, P.position - a);
                a = P.position; Step(30); Is("hover still", P.position == a);
                a = P.position + new Vector2(800, -300); Acts.Tp(a); var at = P.position; Step(5); Is("teleport while flying sticks", P.position == at, P.position - at);
            });

            Run("speed", () =>
            {
                float Walk() { var a = P.position; Tunnel(); a = P.position; PlayerInput.Triggers.Current.Right = true; Step(90); PlayerInput.Triggers.Current.Right = false; return P.position.X - a.X; }
                float w = Walk(); Set(S.Speed, true); S.SpeedV.V = 300; float f = Walk(); Is("speed", f > w * 2, w + " to " + f);
                Off(); Tunnel(); float J() { float top = 0; Step(5); float y = P.position.Y; PlayerInput.Triggers.Current.Jump = true; for (int i = 0; i < 60; i++) { Step(); top = Math.Max(top, y - P.position.Y); } PlayerInput.Triggers.Current.Jump = false; Step(60); return top; }
                float j = J(); Set(S.Jump, true); S.JumpV.V = 200; float k = J(); Is("jump height", k > j * 1.5f, j + " to " + k);
                Off(); Set(S.Grav, true); S.GravV.V = 20; k = J(); Is("gravity", k > j * 1.2f, j + " to " + k);
            });

            Run("reach", () => { Set(S.Reach, true); Set(S.Mine, true); Step(); Is("reach", Player.tileRangeX == 45, Player.tileRangeX); Is("pick speed", P.pickSpeed < 0.3f, P.pickSpeed); });

            Run("aim", () =>
            {
                Tunnel();
                P.inventory[0].SetDefaults(ItemID.Megashark); P.inventory[54].SetDefaults(ItemID.MusketBall); P.inventory[54].stack = 999; P.selectedItem = 0;
                var n = Mob(NPCID.Zombie, P.Center + new Vector2(420, -20)); n.lifeMax = n.life = 100000;
                PlayerInput.MouseX = 300; PlayerInput.MouseY = 900; Main.mouseX = 300; Main.mouseY = 900;
                Main.screenPosition = P.Center - new Vector2(960, 540);
                Set(S.Aim, true); Set(S.AimAuto, true); S.AimFov.V = 2000; Set(S.Ammo, true);
                Projectile shot = null;
                for (int i = 0; i < 40 && shot == null; i++) { Rules.Tick(); P.Update(0); shot = Main.projectile.FirstOrDefault(q => q.active && q.friendly); }
                Is("auto fire shoots", shot != null, Me.Target?.TypeName);
                if (shot != null) { float dot = Vector2.Dot(Vector2.Normalize(shot.velocity), Vector2.Normalize(n.Center - P.Center)); Is("shot goes to the target, not the mouse", dot > 0.98f, dot); }
                Is("mouse is put back", Main.mouseX == 300 && Main.mouseY == 900, Main.mouseX + "," + Main.mouseY);
                Step(60); Is("shots hit", n.life < 100000, n.life + " tgt " + Me.Target?.TypeName + " mi " + P.mouseInterface + " inv " + Main.playerInventory + " anim " + P.itemAnimation + " time " + P.itemTime + " dead " + P.dead + " use " + P.controlUseItem + " held " + P.HeldItem.Name + " pos " + (n.Center - P.Center) + " npcact " + n.active + " shots " + Main.projectile.Count(q => q.active) + " noItems " + P.noItems + P.CCed);
                Is("endless ammo", P.inventory[54].stack == 999, P.inventory[54].stack);
                Set(S.OneHit, true); Step(60); Is("one hit kill", !n.active || n.life <= 0, n.life);
                int count(float rate) { foreach (var q in Main.projectile) q.active = false; Set(S.Rapid, rate != 100); S.RapidV.V = rate; Set(S.OneHit, false); var m = Mob(NPCID.Zombie, P.Center + new Vector2(420, -20)); m.life = m.lifeMax = 9999999; int c = 0; var seen = new HashSet<int>(); for (int i = 0; i < 120; i++) { m.Center = P.Center + new Vector2(420, -20); Step(); foreach (var q in Main.projectile) if (q.active && q.friendly && seen.Add(q.identity)) c++; } m.active = false; return c; }
                int slow = count(100), fast = count(300); Is("attack speed", fast > slow * 1.8f, slow + " to " + fast);
            });

            Run("wall check", () =>
            {
                P.position = new Vector2(Main.spawnTileX * 16, (float)(Main.worldSurface + 60) * 16);
                Tunnel(); P.inventory[0].SetDefaults(ItemID.Megashark);
                Mob(NPCID.Zombie, P.Center + new Vector2(0, 500)); Set(S.Aim, true); S.AimFov.V = 2000; Main.screenPosition = P.Center - new Vector2(960, 540); Step();
                Is("walls block the aimbot", Me.Target == null); S.AimWall.V = false; Step(); Is("unless turned off", Me.Target != null);
            });

            Run("homing", () =>
            {
                Tunnel(); var n = Mob(NPCID.Zombie, P.Center + new Vector2(300, 0)); n.life = n.lifeMax = 5000;
                Set(S.Homing, true); S.HomingV.V = 30; S.HomingR.V = 60;
                int k = Projectile.NewProjectile(new EntitySource_Misc("t"), P.Center, new Vector2(8, -5), ProjectileID.Bullet, 20, 1, 0);
                Set(S.ShotWall, true); int k2 = Projectile.NewProjectile(new EntitySource_Misc("t"), P.Center, new Vector2(8, 0), ProjectileID.Bullet, 20, 1, 0);
                Is("shots through walls", !Main.projectile[k2].tileCollide && Main.projectile[k].tileCollide); Main.projectile[k2].active = false;
                for (int i = 0; i < 60 && n.life == 5000; i++) Main.projectile[k].Update(k);
                Is("homing shot hits", n.life < 5000, n.life);
            });

            Run("aura", () =>
            {
                Tunnel(); var n = Mob(NPCID.Zombie, P.Center + new Vector2(100, 0)); var far = Mob(NPCID.Zombie, P.Center + new Vector2(2000, 0)); var guide = Mob(NPCID.Guide, P.Center + new Vector2(60, 0));
                n.life = n.lifeMax = 5000; int g = guide.life; Set(S.Aura, true); Step(60);
                Is("aura hits near enemies only", n.life < 5000 && far.life == far.lifeMax && guide.life == g, n.life);
                Acts.Do("kill"); Is("kill all", !n.active && !far.active && guide.active);
            });

            Run("items", () =>
            {
                Acts.Items(); Is("item list", S.ItemRows.Count > 5000, S.ItemRows.Count);
                fails.Clear();
                foreach (int id in S.ItemRows.ToArray())
                    try { for (int i = 0; i < 59; i++) P.inventory[i].TurnToAir(); foreach (var i in Main.item) if (i.active) i.TurnToAir(); Acts.Give(id, 1);
                        if (!P.inventory.Any(i => i.type == id && i.stack > 0) && !Main.item.Any(i => i.active && i.type == id)) fails.Add(Lang.GetItemNameValue(id) + " missing"); }
                    catch (Exception e) { fails.Add(id + " " + e.GetType().Name + " " + e.TargetSite); }
                Is("every item can be given", fails.Count == 0, fails.Count + ": " + string.Join(", ", fails.Take(12)));
                foreach (int t in new[] { ItemID.Zenith, ItemID.SDMG, ItemID.LastPrism, ItemID.Terrarian, ItemID.AnkhShield, ItemID.SolarFlarePickaxe, ItemID.StardustDragonStaff, ItemID.RainbowWhip })
                { var i = new Item(t); Acts.Forge(i); Is("forge " + i.Name, i.prefix > 0, Lang.prefix[i.prefix].Value + " dmg " + i.damage); }
                for (int c = 1; c <= 10; c++) { S.ItemCat.V = c; Acts.Items(); Is("category " + S.ItemCat.Items[c], c == 10 || S.ItemRows.Count > 20, S.ItemRows.Count + " " + string.Join(", ", S.ItemRows.Take(4).Select(Lang.GetItemNameValue))); }
                S.ItemCat.V = 0; S.ItemFind.V = "zen"; Acts.Items(); Is("search", S.ItemRows.Contains(ItemID.Zenith) && S.ItemRows.Count < 60, S.ItemRows.Count);
                S.ItemFind.V = "";
                for (int k = 1; k <= 6; k++) { for (int i = 0; i < 59; i++) P.inventory[i].TurnToAir(); Acts.Do("kit" + k); Is("kit " + k, P.inventory.Count(i => !i.IsAir) > (k == 6 ? 0 : 8), P.inventory.Count(i => !i.IsAir)); }
                Acts.Do("stacks"); Acts.Do("forge"); P.selectedItem = 0; Acts.Do("dupe"); Acts.Do("heal");
            });

            Run("mobs", () =>
            {
                Acts.Mobs(); Is("creature list", S.MobRows.Count > 400, S.MobRows.Count);
                fails.Clear(); int came = 0; Main.dayTime = false;
                foreach (int id in S.MobRows.ToArray())
                    try { foreach (var n in Main.npc) n.active = false; S.MobG.Pick(id, false); if (Main.npc.Any(n => n.active)) came++; else fails.Add(Lang.GetNPCNameValue(id)); }
                    catch (Exception e) { fails.Add(id + " " + e.GetType().Name + " " + e.TargetSite); }
                Is("no nameless creatures", !S.MobRows.Any(i => ((string)typeof(Acts).GetMethod("Name", BindingFlags.NonPublic | BindingFlags.Static).Invoke(null, new object[] { i })).StartsWith("NPCName.")));
                Is("creatures spawn", fails.Count == 0, came + " spawned, not: " + string.Join(", ", fails.Take(12)));
                for (int c = 1; c <= 4; c++) { S.MobCat.V = c; Acts.Mobs(); Is("kind " + S.MobCat.Items[c], S.MobRows.Count > 10, S.MobRows.Count + " " + string.Join(", ", S.MobRows.Take(5).Select(i => Lang.GetNPCNameValue(i)))); }
                Acts.Buffs(); Is("buff list", S.BuffRows.Count > 200, S.BuffRows.Count);
                S.BuffG.Pick(BuffID.Ironskin, false); Is("buff added", P.HasBuff(BuffID.Ironskin)); S.BuffG.Pick(BuffID.Ironskin, true); Is("buff removed", !P.HasBuff(BuffID.Ironskin));
                Set(S.Frozen, true); foreach (var n in Main.npc) n.active = false; var z = Mob(NPCID.Zombie, P.Center + new Vector2(0, -200)); var a = z.position; Step(20, true); Is("freeze enemies", Vector2.Distance(z.position, a) < 1, z.position - a);
            });

            Run("esp", () =>
            { S.WOreCol.V = false;
                P.position = new Vector2(Main.spawnTileX * 16, (float)(Main.rockLayer + 50) * 16); S.WRange.V = 250; Set(S.World, true); S.WHerb.V = true;
                Esp.Clear(); var w = System.Diagnostics.Stopwatch.StartNew(); Esp.Scan(); double ms = w.Elapsed.TotalMilliseconds; Esp.Clear(); w.Restart(); Esp.Scan(); ms = w.Elapsed.TotalMilliseconds;
                Is("world scan", Esp.Found > 20, Esp.Found + " things in " + ms.ToString("0.0") + " ms at the largest range");
                Say(string.Join("; ", Esp.FoundNames.GroupBy(s => s.Split(':')[0]).Select(g => g.Key + " x" + g.Count())));
                Say(string.Join("; ", Esp.FoundNames.Where(s => s.Split(':')[2] != "").Take(8)));
                S.WRange.V = 100; Esp.Clear(); w.Restart(); Esp.Scan(); Say("default range " + w.Elapsed.TotalMilliseconds.ToString("0.0") + " ms");
            });

            Run("veins", () =>
            {
                Point? ore = null;
                for (int x = 200; x < Main.maxTilesX - 200 && ore == null; x++) for (int y = (int)Main.rockLayer; y < Main.maxTilesY - 250; y++) if (Main.tile[x, y].HasTile && TileID.Sets.Ore[Main.tile[x, y].TileType] && Around(x, y) >= 8) { ore = new Point(x, y); break; }
                var o = ore.Value; int type = Main.tile[o.X, o.Y].TileType, before = Around(o.X, o.Y);
                P.Center = new Vector2(o.X * 16 + 8, o.Y * 16 - 24); Clear(o.X - 2, o.Y - 4, 5, 4);
                P.inventory[0].SetDefaults(ItemID.CopperPickaxe); P.selectedItem = 0; Set(S.Vein, true); Set(S.Pick, true); Step();
                Me.Digging = true; P.PickTile(o.X, o.Y, 1000); Me.Digging = false; Step(60);
                Is("whole vein mined", Around(o.X, o.Y) <= 1 && !Main.tile[o.X, o.Y].HasTile, before + " to " + Around(o.X, o.Y));
                Is("pick power put back", P.inventory[0].pick == 35, P.inventory[0].pick);
                int Around(int x, int y) { int c = 0, t = Main.tile[x, y].HasTile ? Main.tile[x, y].TileType : -1; if (ore != null) t = Main.tile[ore.Value.X, ore.Value.Y].TileType; for (int i = -3; i <= 3; i++) for (int j = -3; j <= 3; j++) if (Main.tile[x + i, y + j].HasTile && TileID.Sets.Ore[Main.tile[x + i, y + j].TileType]) c++; return c; }
            });

            Run("teleports", () =>
            {
                foreach (var w in new[] { "spawn", "bed", "death", "dungeon", "hell", "left", "right", "temple", "shimmer", "bulb", "heart", "chest" })
                {
                    P.position = new Vector2(Main.spawnTileX * 16, Main.spawnTileY * 16 - 42); var a = P.position; logs.Clear(); Acts.Do("tp " + w);
                    bool stuck = Collision.SolidCollision(P.position, P.width, P.height);
                    Is("teleport " + w, logs.Count > 0 || !stuck, "tile " + (int)(P.Center.X / 16) + "," + (int)(P.Center.Y / 16) + (stuck ? " in a wall" : "") + " " + string.Join(" ", logs));
                }
            });

            Run("world", () =>
            {
                foreach (float h in new[] { 0, 4.5f, 12, 19.5f, 23 }) { S.Hour.V = h; Acts.Do("time"); double real = Main.dayTime ? 4.5 + Main.time / 3600 : 19.5 + Main.time / 3600; Is("time " + h, Math.Abs(real % 24 - h) < 0.01, real % 24); }
                bool[] up() => new[] { Main.bloodMoon, Main.eclipse, Main.invasionType == 1, Main.invasionType == 2, Main.invasionType == 3, Main.invasionType == 4, Main.pumpkinMoon, Main.snowMoon, Main.slimeRain, Main.raining, Terraria.GameContent.Events.Sandstorm.Happening, Terraria.GameContent.Events.BirthdayParty.PartyIsUp, Terraria.GameContent.Events.LanternNight.LanternsUp };
                for (int k = 0; k < 13; k++) { S.EventL.Sel = k; try { Acts.Do("event"); Is("start " + S.EventL.Items()[k], up()[k], Main.invasionType + " " + Main.invasionSize + " " + P.ConsumedLifeCrystals + P.active + string.Join("/", logs.TakeLast(2))); Acts.Do("noevent"); Is("stop " + S.EventL.Items()[k], !up()[k]); } catch (Exception e) { Is("event " + k, false, e.Message + e.StackTrace[..200]); } }
                double r = 1, t = 1, e2 = 1; Set(S.TimeStop, true); Set(S.Grow, true); ModContent.GetInstance<Sys>().ModifyTimeRate(ref r, ref t, ref e2); Is("freeze time and growth", r == 0 && t == 10);
            });

            Run("light", () =>
            {
                int x = Main.spawnTileX, y = (int)Main.rockLayer + 80; new TileLightScanner().GetTileLight(x, y, out var c); Set(S.Bright, true); new TileLightScanner().GetTileLight(x, y, out var d); Is("fullbright", d.X >= 0.8f, c.X + " to " + d.X);
            });

            Run("craft", () =>
            {
                P.inventory[0].SetDefaults(ItemID.IronBar); P.inventory[0].stack = 99; P.inventory[1].SetDefaults(ItemID.Wood); P.inventory[1].stack = 999;
                Recipe.FindRecipes(); int a = Main.numAvailableRecipes; S.Craft.V = true; Recipe.FindRecipes(); Is("craft without stations", Main.numAvailableRecipes > a + 10, a + " to " + Main.numAvailableRecipes);
            });

            Run("fishing", () =>
            {
                Tunnel(); int gx = (int)P.Center.X / 16, gy = (int)P.Bottom.Y / 16;
                for (int i = 6; i < 40; i++) for (int j = 0; j < 12; j++) { var t = Main.tile[gx + i, gy + j]; t.HasTile = false; t.LiquidAmount = 255; t.LiquidType = LiquidID.Water; }
                P.inventory[0].SetDefaults(ItemID.GoldenFishingRod); P.inventory[1].SetDefaults(ItemID.MasterBait); P.inventory[1].stack = 500; P.selectedItem = 0;
                Main.screenPosition = P.Center - new Vector2(960, 540); PlayerInput.MouseX = Main.mouseX = 1250; PlayerInput.MouseY = Main.mouseY = 500; P.direction = 1;
                Set(S.AutoFish, true); S.FastFish.V = true; Set(S.NoUse, true); int casts = 0; bool had = false;
                for (int i = 0; i < 1800; i++) { Main.mouseX = 1250; Main.mouseY = 500; Step(); bool now = Main.projectile.Any(q => q.active && q.bobber); if (now && !had) casts++; had = now; }
                int fish = P.inventory.Skip(2).Where(i => !i.IsAir).Sum(i => i.stack);
                Is("auto fish catches in 30 seconds", fish > 2, fish + " catches, " + casts + " casts: " + string.Join(", ", P.inventory.Skip(2).Where(i => !i.IsAir).Select(i => i.Name).Take(8)));
            });

            Run("info", () => { Set(S.Stats, true); typeof(Sys).GetMethod("Info", BindingFlags.NonPublic | BindingFlags.Static).Invoke(null, null); Is("info panel", Hud.Info.Count == 7, string.Join(", ", Hud.Info.Select(i => i.Key + " " + i.Value))); });

            Run("presets", () =>
            {
                Set(S.God, true); S.FlyV.V = 33; S.EBossC.Load("11223344"); var a = Opts.Export(); Opts.SaveFile("t1"); Off(); Is("reset", !S.God.V); Is("load", Opts.LoadFile("t1") && Opts.Export() == a && S.God.V && S.FlyV.V == 33);
                Opts.Import("garbage\nplayer.movement.fly_speed=abc\n"); Is("bad preset survives", S.FlyV.V == 14);
                Is("no two settings share a name", Opts.All.GroupBy(o => o.Id).All(g => g.Count() == 1), string.Join(",", Opts.All.GroupBy(o => o.Id).Where(g => g.Count() > 1).Select(g => g.Key)));
            });

            Say("deaths: " + string.Join(" ; ", deaths.Take(6)));
            Say("RESULT " + ok + " ok, " + bad + " failed");
            log.Close();
            Environment.Exit(0);
        }

        static void Clear(int x, int y, int w, int h) { for (int i = x; i < x + w; i++) for (int j = y; j < y + h; j++) Main.tile[i, j].ClearEverything(); }
        static void Tunnel()
        {
            int x = Main.spawnTileX, y = (int)Main.worldSurface + 60;
            Clear(x - 40, y - 60, 260, 60);
            for (int i = x - 40; i < x + 220; i++) { var t = Main.tile[i, y]; t.ClearEverything(); t.HasTile = true; t.TileType = TileID.Stone; }
            P.position = new Vector2(x * 16, y * 16 - 42); P.velocity = Vector2.Zero; P.fallStart = P.fallStart2 = y;
            Main.screenPosition = P.Center - new Vector2(960, 540);
        }
    }
}
