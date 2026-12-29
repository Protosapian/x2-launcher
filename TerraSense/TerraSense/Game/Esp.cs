using System;
using System.Collections.Generic;
using System.Linq;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.GameContent.UI;
using Terraria.ID;
using Terraria.Map;

namespace TerraSense
{
    public enum Kind { None, Boss, Enemy, Rare, Town, Critter }

    public static class Esp
    {
        class Spot
        {
            public readonly List<Point> Tiles = new List<Point>();
            public Rectangle Box;
            public Cf Color;
            public string Name, Extra;
            public bool Whole, Far;
        }

        static List<Spot> spots = new List<Spot>();
        static int wait;

        public static Kind KindOf(NPC n)
        {
            if (!n.active || n.type == NPCID.None || n.hide && n.dontTakeDamage) return Kind.None;
            if (n.boss || NPCID.Sets.ShouldBeCountedAsBoss[n.type] || n.realLife >= 0 && Main.npc[n.realLife].boss) return Kind.Boss;
            if (n.townNPC || NPCID.Sets.ActsLikeTownNPC[n.type]) return Kind.Town;
            if (n.rarity > 0) return Kind.Rare;
            if (n.friendly) return n.lifeMax <= 5 ? Kind.Critter : Kind.Town;
            if (n.lifeMax <= 5 && n.damage == 0 || n.CountsAsACritter) return Kind.Critter;
            return n.damage > 0 || n.lifeMax > 5 ? Kind.Enemy : Kind.None;
        }

        public static Cf ColorOf(Kind k) => k switch
        {
            Kind.Boss => S.EBossC.C, Kind.Enemy => S.EEnemyC.C, Kind.Rare => S.ERareC.C, Kind.Town => S.ETownC.C, _ => S.ECritC.C
        };

        static bool Wanted(Kind k) => k switch
        {
            Kind.Boss => S.EBoss.V, Kind.Enemy => S.EEnemy.V, Kind.Rare => S.ERare.V, Kind.Town => S.ETown.V, Kind.Critter => S.ECrit.V, _ => false
        };

        static string Dist(Vector2 at) => (int)(Vector2.Distance(at, Main.LocalPlayer.Center) / 8) + "ft";

        public static void Render()
        {
            var vp = Main.instance.GraphicsDevice.Viewport;
            float z = View.Zoom;
            var me = Main.LocalPlayer;
            if (S.World.On) Tiles(vp.Width, vp.Height, z);
            if (S.EItem.V) Items(vp.Width, vp.Height);
            if (S.EProj.V) Shots(vp.Width, vp.Height, z);
            if (S.Esp.On)
            {
                foreach (var n in Main.ActiveNPCs)
                {
                    var k = KindOf(n);
                    if (!Wanted(k) || n.Distance(me.Center) > S.EspRange.V * 16) continue;
                    var e = Body(n.position, n.width, n.height, z, ColorOf(k), n.GivenOrTypeName);
                    e.Hp = n.lifeMax > 5 ? n.life / (float)n.lifeMax : -1;
                    if (k == Kind.Boss) e.Flag("BOSS", S.EBossC.C); else if (k == Kind.Rare) e.Flag("RARE", S.ERareC.C);
                    if (n.lifeMax > 5 && k != Kind.Town) e.Flag(n.life + " HP", new C32(150, 220, 120, 255));
                    if (n.damage > 0 && !n.friendly) e.Flag(n.damage + " DMG", new C32(240, 150, 110, 255));
                    if (n.defense > 0 && k != Kind.Town && n.defense < 9999) e.Flag(n.defense + " DEF", new C32(140, 180, 240, 255));
                    if (n == Me.Target) e.Flag("TARGET", S.AimMarkC.C);
                    Show(e, vp.Width, vp.Height, k is Kind.Boss or Kind.Enemy or Kind.Rare);
                }
                if (S.EFriend.V)
                    foreach (var p in Main.ActivePlayers)
                        if (p != me && !p.dead)
                        {
                            var e = Body(p.position, p.width, p.height, z, S.EFriendC.C, p.name);
                            e.Hp = p.statLife / (float)Math.Max(1, p.statLifeMax2);
                            Show(e, vp.Width, vp.Height, true);
                        }
            }
            if (S.Aim.On && S.AimRing.V && S.AimFov.V < 2000) Draw.Circle(In.Mouse.x, In.Mouse.y, S.AimFov.V, S.AimRingC.C, 1, 72);
            if (S.AimMark.V && Me.Target is { active: true } t)
            {
                V2 c = View.At(t.Center); float r = Math.Max(t.width, t.height) * z * 0.5f + 12, a = Hud.Now * 2;
                for (int i = 0; i < 4; i++)
                    for (int j = 0; j < 8; j++)
                    {
                        float a0 = a + i * Mathf.PI / 2 + j * 0.12f, a1 = a0 + 0.12f;
                        Draw.Line(c.x + Mathf.Cos(a0) * r, c.y + Mathf.Sin(a0) * r, c.x + Mathf.Cos(a1) * r, c.y + Mathf.Sin(a1) * r, S.AimMarkC.C, 2);
                    }
            }
        }

        static EspInfo Body(Vector2 pos, float w, float h, float z, Cf c, string name)
        {
            // Both corners go through the camera so flipped gravity still gives an upright box.
            V2 a = View.At(pos), b = View.At(pos + new Vector2(w, h));
            return new EspInfo { X = Math.Min(a.x, b.x) - 2, Y = Math.Min(a.y, b.y) - 2, W = Math.Abs(b.x - a.x) + 4, H = Math.Abs(b.y - a.y) + 4, C = c, Name = name, Far = Dist(pos + new Vector2(w, h) / 2) };
        }

        static void Show(EspInfo e, float W, float H, bool arrow)
        {
            float cx = e.X + e.W / 2, cy = e.Y + e.H / 2;
            if (e.X + e.W > 0 && e.Y + e.H > 0 && e.X < W && e.Y < H)
            {
                Hud.Player(e);
                if (S.EspSnap.V) Draw.Line(W / 2, H / 2, cx, cy, e.C * 0.6f);
            }
            else if (arrow && S.EspOof.V) Point(cx, cy, W, H, S.EspOofR.V, e.C, e.Name + " " + e.Far);
        }

        static void Point(float x, float y, float W, float H, float r, Cf c, string label)
        {
            float a = Mathf.Atan2(y - H / 2, x - W / 2);
            Hud.Arrow(W / 2, H / 2, a, r, c);
            Draw.Text(W / 2 + Mathf.Cos(a) * (r + 30), H / 2 + Mathf.Sin(a) * (r + 24) - 6, label, c, 9, false, 1, true);
        }

        static readonly int[] rarities = { -99, 1, 2, 3, 5 };

        static void Items(float W, float H)
        {
            foreach (var i in Main.ActiveItems)
            {
                if (i.rare < rarities[S.EItemMin.V] && i.rare > ItemRarityID.Expert) continue;
                V2 p = View.At(i.Center);
                if (p.x < -50 || p.y < -20 || p.x > W + 50 || p.y > H + 20) continue;
                var k = ItemRarity.GetColor(i.rare);
                var c = new C32(k.R, k.G, k.B, 255);
                float w = i.width * View.Zoom * 0.5f + 2, h = i.height * View.Zoom * 0.5f + 2;
                Draw.Frame(p.x - w, p.y - h, w * 2, h * 2, new C32(k.R, k.G, k.B, 130));
                Draw.Text(p.x, p.y - h - 14, i.stack > 1 ? i.Name + " x" + i.stack : i.Name, c, 11, false, 1, true);
            }
        }

        static void Shots(float W, float H, float z)
        {
            foreach (var p in Main.ActiveProjectiles)
            {
                if (!p.hostile || p.damage <= 0) continue;
                V2 a = View.At(p.position), b = View.At(p.BottomRight), c = View.At(p.Center);
                if (c.x < -200 || c.y < -200 || c.x > W + 200 || c.y > H + 200) continue;
                Draw.Frame(Math.Min(a.x, b.x) - 1, Math.Min(a.y, b.y) - 1, Math.Abs(b.x - a.x) + 2, Math.Abs(b.y - a.y) + 2, S.EProjC.C);
                if (!S.EProjLine.V || p.velocity.LengthSquared() < 0.1f) continue;
                V2 to = View.At(p.Center + p.velocity * (p.extraUpdates + 1) * 40);
                Draw.Line(c.x, c.y, to.x, to.y, S.EProjC.C, S.EProjC.C * 0f, 2);
            }
        }

        static void Tiles(float W, float H, float z)
        {
            float s = 16 * z;
            foreach (var g in spots)
            {
                V2 a = View.At(new Vector2(g.Box.X, g.Box.Y) * 16), b = View.At(new Vector2(g.Box.Right, g.Box.Bottom) * 16);
                float x = Math.Min(a.x, b.x), y = Math.Min(a.y, b.y), w = Math.Abs(b.x - a.x), h = Math.Abs(b.y - a.y);
                if (x + w < 0 || y + h < 0 || x > W || y > H)
                {
                    if (S.WArrow.V && g.Far) Point(x + w / 2, y + h / 2, W, H, 330, g.Color, g.Name + " " + Dist(new Vector2(g.Box.Center.X, g.Box.Center.Y) * 16));
                    continue;
                }
                if (g.Whole)
                {
                    if (S.WFill.V) Draw.Rect(x, y, w, h, g.Color * 0.25f);
                    Draw.Frame(x, y, w, h, g.Color);
                }
                else
                    foreach (var t in g.Tiles)
                    {
                        V2 p = View.At(new Vector2(t.X, t.Y) * 16), q = View.At(new Vector2(t.X + 1, t.Y + 1) * 16);
                        float px = p.x, py = Math.Min(p.y, q.y);
                        if (px + s < 0 || py + s < 0 || px > W || py > H) continue;
                        if (S.WFill.V) Draw.Rect(px, py, s, s, g.Color * 0.3f);
                        if (!g.Has(t.X, t.Y - 1)) Draw.Rect(px, p.y < q.y ? py : py + s - 1, s, 1, g.Color);
                        if (!g.Has(t.X, t.Y + 1)) Draw.Rect(px, p.y < q.y ? py + s - 1 : py, s, 1, g.Color);
                        if (!g.Has(t.X - 1, t.Y)) Draw.Rect(px, py, 1, s, g.Color);
                        if (!g.Has(t.X + 1, t.Y)) Draw.Rect(px + s - 1, py, 1, s, g.Color);
                    }
                if (!S.WNames.V) continue;
                Draw.Text(x + w / 2, y - 15, g.Name + (g.Whole || g.Tiles.Count < 2 ? "" : " x" + g.Tiles.Count), g.Color, 11, false, 1, true);
                if (g.Extra != null) Draw.Text(x + w / 2, y + h + 1, g.Extra, new C32(235, 235, 235, 255), 9, false, 1, true);
            }
        }

        static bool Has(this Spot g, int x, int y) => g.Box.Contains(x, y) && owner.TryGetValue((x, y), out var o) && o == g;
        static Dictionary<(int, int), Spot> owner = new Dictionary<(int, int), Spot>();

        public static bool IsGem(int t) => t is TileID.Sapphire or TileID.Ruby or TileID.Emerald or TileID.Topaz or TileID.Amethyst or TileID.Diamond or TileID.AmberStoneBlock or TileID.ExposedGems or TileID.Crystals;
        static bool IsTreasure(int t) => t is TileID.Heart or TileID.ManaCrystal or TileID.LifeFruit or TileID.PlanteraBulb or TileID.ShadowOrbs or TileID.DemonAltar or TileID.Larva or TileID.LihzahrdAltar;
        static bool IsTrap(int t) => t is TileID.PressurePlates or TileID.Traps or TileID.Boulder or TileID.LandMine or TileID.Explosives or TileID.GeyserTrap or TileID.BeeHive or TileID.RollingCactus;
        static bool IsHerb(int t) => t is TileID.MatureHerbs or TileID.BloomingHerbs or TileID.DyePlants;

        public static void Clear() { spots.Clear(); owner.Clear(); wait = 0; }

        public static void Scan()
        {
            if (--wait > 0) return;
            wait = 15;
            if (!S.World.On) { if (spots.Count > 0) Clear(); return; }
            var found = new List<Spot>();
            var own = new Dictionary<(int, int), Spot>();
            var mid = (Me.Cam ?? Main.LocalPlayer.Center).ToTileCoordinates();
            int rx = (int)S.WRange.V, ry = rx * 2 / 3;
            int x0 = Math.Max(10, mid.X - rx), x1 = Math.Min(Main.maxTilesX - 10, mid.X + rx), y0 = Math.Max(10, mid.Y - ry), y1 = Math.Min(Main.maxTilesY - 10, mid.Y + ry);
            var stack = new Stack<Point>();
            for (int x = x0; x < x1; x++)
                for (int y = y0; y < y1; y++)
                {
                    var t = Main.tile[x, y];
                    if (!t.HasTile || own.ContainsKey((x, y))) continue;
                    int type = t.TileType;
                    Cf c; bool whole = false, far = false;
                    if (TileID.Sets.Ore[type]) { if (!S.WOre.V) continue; c = S.WOreC.C; }
                    else if (IsGem(type)) { if (!S.WGem.V) continue; c = S.WGemC.C; }
                    else if (TileID.Sets.BasicChest[type] || TileID.Sets.BasicDresser[type]) { if (!S.WChest.V) continue; c = S.WChestC.C; whole = true; far = TileID.Sets.BasicChest[type]; }
                    else if (IsTreasure(type)) { if (!S.WTreas.V) continue; c = S.WTreasC.C; whole = true; far = type != TileID.DemonAltar; }
                    else if (IsHerb(type)) { if (!S.WHerb.V) continue; c = S.WHerbC.C; }
                    else if (IsTrap(type)) { if (!S.WTrap.V) continue; c = S.WTrapC.C; }
                    else continue;

                    var g = new Spot { Color = c, Whole = whole, Far = far, Box = new Rectangle(x, y, 1, 1), Name = NameOf(type, x, y) };
                    if (S.WOreCol.V && TileID.Sets.Ore[type] && ColorAt(type) is Cf mine) g.Color = mine;
                    // Chests touch each other in storage rooms, so furniture goes by its own size and only ore spreads.
                    if (whole)
                    {
                        var data = Terraria.ObjectData.TileObjectData.GetTileData(t);
                        int w = data?.Width ?? 2, h = data?.Height ?? 2;
                        for (int i = x; i < x + w; i++) for (int j = y; j < y + h; j++) own[(i, j)] = g;
                        g.Box = new Rectangle(x, y, w, h);
                        if (S.WChestIn.V && Main.netMode == 0) g.Extra = Inside(x, y);
                    }
                    else
                    {
                        stack.Push(new Point(x, y)); own[(x, y)] = g;
                        while (stack.Count > 0)
                        {
                            var p = stack.Pop();
                            g.Tiles.Add(p);
                            g.Box = Rectangle.Union(g.Box, new Rectangle(p.X, p.Y, 1, 1));
                            for (int i = -1; i <= 1; i++)
                                for (int j = -1; j <= 1; j++)
                                {
                                    int nx = p.X + i, ny = p.Y + j;
                                    if (nx < x0 || ny < y0 || nx >= x1 || ny >= y1 || own.ContainsKey((nx, ny))) continue;
                                    var o = Main.tile[nx, ny];
                                    if (!o.HasTile || o.TileType != type) continue;
                                    own[(nx, ny)] = g;
                                    stack.Push(new Point(nx, ny));
                                }
                        }
                    }
                    found.Add(g);
                }
            // Arrows only go to the few closest, or a big storage room fills the screen with them.
            var center = new Vector2(mid.X, mid.Y);
            foreach (var g in found.Where(g => g.Far).OrderBy(g => Vector2.DistanceSquared(center, g.Box.Center.ToVector2())).Skip(6)) g.Far = false;
            spots = found; owner = own;
        }

        static string Inside(int x, int y)
        {
            int c = Chest.FindChest(x, y);
            if (c < 0) return null;
            Item best = null;
            foreach (var i in Main.chest[c].item)
                if (i != null && !i.IsAir && (best == null || (i.rare, i.value) .CompareTo((best.rare, best.value)) > 0)) best = i;
            return best == null ? "Empty" : best.stack > 1 ? best.Name + " x" + best.stack : best.Name;
        }

        static readonly Dictionary<int, string> names = new Dictionary<int, string>();
        static string NameOf(int type, int x, int y)
        {
            if (TileID.Sets.BasicChest[type])
            {
                int c = Chest.FindChest(x, y);
                if (c >= 0 && !string.IsNullOrEmpty(Main.chest[c].name)) return Main.chest[c].name;
            }
            if (names.TryGetValue(type, out var n)) return n;
            if (MapHelper.tileLookup != null && !Rules.Server) n = Lang.GetMapObjectName(MapHelper.TileToLookup(type, 0));
            if (string.IsNullOrEmpty(n)) n = Nice(type < TileID.Count ? TileID.Search.GetName(type) : Terraria.ModLoader.TileLoader.GetTile(type).Name);
            return names[type] = n;
        }

        public static string Nice(string s) => string.Concat(s.Select((c, i) => i > 0 && char.IsUpper(c) ? " " + char.ToLower(c) : c.ToString()));

        static readonly Dictionary<int, Cf?> tints = new Dictionary<int, Cf?>();
        static Cf? ColorAt(int type)
        {
            if (tints.TryGetValue(type, out var c)) return c;
            if (Rules.Server) return null;
            var t = MapTile.Create((ushort)MapHelper.TileToLookup(type, 0), 255, 0);
            var k = MapHelper.GetMapTileXnaColor(ref t);
            Cf.RGBToHSV(new Cf(k.R / 255f, k.G / 255f, k.B / 255f), out float h, out float s, out float v);
            c = k == Color.Transparent ? null : Cf.HSVToRGB(h, Math.Min(1, s * 1.25f), Math.Max(v, 0.9f));
            return tints[type] = c;
        }

        public static int Found => spots.Count;
        public static IEnumerable<string> FoundNames => spots.Select(g => g.Name + ":" + g.Tiles.Count + ":" + g.Extra);
    }
}
