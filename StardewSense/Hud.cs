using System;
using System.Collections.Generic;
using System.Linq;
using Microsoft.Xna.Framework;
using StardewModdingAPI;
using StardewValley;
using StardewValley.Locations;
using StardewValley.Monsters;
using StardewValley.Objects;
using StardewValley.TerrainFeatures;

namespace StardewSense
{
    public static class Esp
    {
        struct Mark { public Vector2 At; public string Name; public Col C; }
        static readonly List<Mark> marks = new List<Mark>();

        static readonly Dictionary<string, string> ores = new Dictionary<string, string>
        {
            ["751"] = "Copper", ["849"] = "Copper", ["290"] = "Iron", ["850"] = "Iron", ["764"] = "Gold", ["VolcanoGoldNode"] = "Gold", ["765"] = "Iridium", ["95"] = "Radioactive",
            ["2"] = "Diamond", ["4"] = "Ruby", ["6"] = "Jade", ["8"] = "Amethyst", ["10"] = "Topaz", ["12"] = "Emerald", ["14"] = "Aquamarine", ["44"] = "Gems", ["46"] = "Mystic stone",
            ["75"] = "Geode", ["76"] = "Frozen geode", ["77"] = "Magma geode", ["819"] = "Omni geode", ["843"] = "Cinder", ["844"] = "Cinder", ["816"] = "Bones", ["817"] = "Bones", ["818"] = "Clay", ["25"] = "Mussels",
            ["BasicCoalNode0"] = "Coal", ["BasicCoalNode1"] = "Coal", ["VolcanoCoalNode0"] = "Coal", ["VolcanoCoalNode1"] = "Coal",
            ["CalicoEggStone_0"] = "Calico egg", ["CalicoEggStone_1"] = "Calico egg", ["CalicoEggStone_2"] = "Calico egg"
        };

        public static void Scan()
        {
            marks.Clear();
            var l = Game1.currentLocation;
            if (!S.Esp.On || l == null) return;
            void Add(Vector2 t, string n, Col c) => marks.Add(new Mark { At = t, Name = n, C = c });
            foreach (var (t, o) in l.objects.Pairs)
            {
                if (S.EspForage.V && o.IsSpawnedObject && o.CanBeGrabbed) Add(t, o.DisplayName, S.ForageC);
                else if (S.EspDig.V && o.QualifiedItemId is "(O)590" or "(O)SeedSpot") { if (S.EspDig.V) Add(t, o.ItemId == "590" ? "Artifact spot" : "Seed spot", S.DigC); }
                else if (S.EspMachine.V && o.bigCraftable.Value && o.readyForHarvest.Value) Add(t, o.heldObject.Value?.DisplayName ?? o.DisplayName, S.MachineC);
                else if (o.IsBreakableStone())
                {
                    if (S.EspLadder.V && l is MineShaft mine && HidesLadder(mine, t)) Add(t, "Ladder", S.LadderC);
                    else if (S.EspOre.V && ores.TryGetValue(o.ItemId, out var ore)) Add(t, ore, S.OreC);
                }
            }
            if (S.EspCrop.V)
                foreach (var (t, f) in l.terrainFeatures.Pairs)
                    if (f is HoeDirt d && d.readyForHarvest()) Add(t, ItemRegistry.GetData(d.crop.indexOfHarvest.Value)?.DisplayName ?? "Crop", S.CropC);
            if (S.EspBubble.V && l.fishSplashPoint.Value != Point.Zero) Add(l.fishSplashPoint.Value.ToVector2(), "Bubbles", S.BubbleC);
        }

        // Same seeded roll the game makes in MineShaft.checkStoneForItems when this rock breaks.
        static bool HidesLadder(MineShaft mine, Vector2 t)
        {
            if (mine.ladderHasSpawned || mine.mustKillAllMonstersToAdvance() || !mine.shouldCreateLadderOnThisLevel()) return false;
            var random = Utility.CreateDaySaveRandom((int)t.X * 1000, (int)t.Y, mine.mineLevel);
            random.NextDouble();
            int left = mine.stonesLeftOnThisLevel - 1;
            double chance = 0.02 + 1.0 / Math.Max(1, left) + Game1.player.LuckLevel / 100.0 + Game1.player.DailyLuck / 5;
            if (mine.EnemyCount == 0) chance += 0.04;
            if (Game1.player.hasBuff("dwarfStatue_1")) chance *= 1.25;
            return left == 0 || random.NextDouble() < chance;
        }

        static float zoom;
        static Vec Screen(float x, float y) => new Vec((x - Game1.viewport.X) * zoom, (y - Game1.viewport.Y) * zoom);

        public static void Render(int W, int H)
        {
            if (!S.Esp.On || !Context.IsWorldReady || Game1.eventUp || Game1.activeClickableMenu != null || Game1.currentMinigame != null || Game1.game1.takingMapScreenshot) return;
            zoom = Game1.options.zoomLevel;
            foreach (var m in marks) Box(m.At.X * 64, m.At.Y * 64, 64, 64, m.Name, m.C, -1, W, H);
            var l = Game1.currentLocation;
            foreach (var c in l.characters)
            {
                if (c.IsInvisible) continue;
                var b = c.GetBoundingBox();
                float h = c.Sprite.SpriteHeight * 4 * c.Scale, w = Math.Min(c.Sprite.SpriteWidth * 4 * c.Scale, 96);
                if (c is Monster mob) { if (S.EspMob.V) Box(b.Center.X - w / 2, b.Bottom - h, w, h, mob.displayName, S.MobC, S.EspMobHp.V ? mob.Health / (float)Math.Max(1, mob.MaxHealth) : -1, W, H); }
                else if (S.EspNpc.V && c.IsVillager) Box(b.Center.X - w / 2, b.Bottom - h, w, h, c.displayName, S.NpcC, -1, W, H);
            }
            if (S.EspPet.V)
                foreach (var a in l.animals.Values)
                    if (!a.wasPet.Value) { var b = a.GetBoundingBox(); Box(b.X, b.Y - 16, b.Width, b.Height + 16, a.displayName, S.PetC, -1, W, H); }
        }

        static void Box(float wx, float wy, float ww, float wh, string name, Col col, float hp, int W, int H)
        {
            float dist = (new Vector2(wx + ww / 2, wy + wh / 2) - Game1.player.getStandingPosition()).Length() / 64;
            if (dist > S.EspRange.V) return;
            Vec a = Screen(wx, wy), z = Screen(wx + ww, wy + wh);
            float x = M.Round(a.x), y = M.Round(a.y), w = M.Round(z.x - a.x), h = M.Round(z.y - a.y);
            Rgb c = col.C, black = new Rgb(0, 0, 0, c.a * 0.7f);
            if (S.EspLine.V) Draw.Line(W / 2f, H, x + w / 2, y + h, new Rgb(c.r, c.g, c.b, c.a * 0.6f));
            if (x > W || y > H || x + w < 0 || y + h < 0) return;
            if (S.EspStyle.V == 1)
            {
                float l = M.Max(4, M.Round(w * 0.26f));
                for (int p = 0; p < 2; p++)
                {
                    C32 k = p == 0 ? black : c; float g = p == 0 ? 1 : 0, t = 2 + g * 2;
                    Draw.Rect(x - g, y - g, l + g * 2, t, k); Draw.Rect(x + w - l - g, y - g, l + g * 2, t, k);
                    Draw.Rect(x - g, y + h - 2 - g, l + g * 2, t, k); Draw.Rect(x + w - l - g, y + h - 2 - g, l + g * 2, t, k);
                    Draw.Rect(x - g, y - g, t, l + g * 2, k); Draw.Rect(x + w - 2 - g, y - g, t, l + g * 2, k);
                    Draw.Rect(x - g, y + h - l - g, t, l + g * 2, k); Draw.Rect(x + w - 2 - g, y + h - l - g, t, l + g * 2, k);
                }
            }
            else
            {
                if (S.EspStyle.V == 2) Draw.GradV(x + 1, y + 1, w - 2, h - 2, new Rgb(c.r, c.g, c.b, c.a * 0.05f), new Rgb(c.r, c.g, c.b, c.a * 0.4f));
                Draw.Frame(x - 1, y - 1, w + 2, h + 2, black); Draw.Frame(x + 1, y + 1, w - 2, h - 2, black); Draw.Frame(x, y, w, h, c);
            }
            if (hp >= 0)
            {
                float f = M.Clamp01(hp), bar = M.Round(h * f);
                Rgb k = Rgb.HSVToRGB(f * 0.33f, 0.85f, 0.95f);
                Draw.Rect(x - 7, y - 1, 5, h + 2, black);
                Draw.Rect(x - 6, y + h - bar, 3, bar, k);
            }
            int size = (int)(11 * S.Px);
            if (S.EspName.V) Draw.Text(x + w / 2, y - size - 5, name, c, size, false, 1, true);
            if (S.EspDist.V) Draw.Text(x + w / 2, y + h + 2, M.RoundToInt(dist) + " tiles", new C32(205, 205, 205, 255), size - 2, false, 1, true);
        }
    }

    public static class Hud
    {
        class Line { public string Text; public Rgb C; public float T; }
        static readonly List<Line> lines = new List<Line>();
        public static float Now, Fps;

        public static void Log(string s) => Log(s, S.Accent.C);
        public static void Log(string s, Rgb c)
        {
            lines.Add(new Line { Text = s, C = c, T = Now });
            if (lines.Count > 9) lines.RemoveAt(0);
        }

        static void Panel(float x, float y, float w, float h)
        {
            byte[] e = { 12, 60, 40, 60 };
            for (int i = 0; i < 4; i++) Draw.Frame(x + i, y + i, w - i * 2, h - i * 2, new C32(e[i], e[i], e[i], 255));
            Draw.Rect(x + 4, y + 4, w - 8, h - 8, new C32(16, 16, 16, 255));
            for (int i = 0; i < 3; i++)
            {
                float s = (w - 8) / 3;
                Rgb A(int k) => Rgb.HSVToRGB(M.Repeat(Now * 0.08f + k * 0.16f, 1), 0.65f, 0.9f);
                Draw.GradH(x + 4 + i * s, y + 4, s, 1, A(i), A(i + 1));
            }
        }

        public static void Render(float W, float H)
        {
            Draw.K = S.Px;
            W /= Draw.K; H /= Draw.K;
            C32 grey = new C32(205, 205, 205, 255);
            // The clock, date and money box owns the top right corner, so the watermark sits top left.
            if (S.Mark.V)
            {
                string who = Context.IsWorldReady ? Game1.player.Name : "main menu", rest = $" | {who} | {M.RoundToInt(Fps)} fps | {DateTime.Now:HH:mm}";
                float a = Draw.Width("stardew", 11, true), b = Draw.Width("sense", 11, true);
                Panel(10, 10, a + b + Draw.Width(rest) + 22, 26);
                Draw.Text(21, 16, "stardew", Rgb.white, 11, true);
                Draw.Text(21 + a, 16, "sense", S.Accent.C, 11, true);
                Draw.Text(21 + a + b, 16, rest, grey);
            }
            if (S.Keys.V && Context.IsWorldReady)
            {
                float y = H * 0.38f;
                var on = Opts.Binds.Where(c => c.On && c.B.Mode != BindMode.AlwaysOn && c != S.MenuKey).ToList();
                if (on.Count > 0) { Panel(10, y, 170, 24); Draw.Text(95, y + 6, "hotkeys", grey, 11, true, 1); y += 28; }
                foreach (var c in on)
                {
                    Draw.Text(16, y, c.Label, Rgb.white, 11, false, 0, true);
                    Draw.Text(174, y, "[" + Menu.KeyText(c.B.Key) + "]", new C32(180, 180, 180, 255), 11, false, 2, true);
                    y += 15;
                }
            }
            lines.RemoveAll(l => Now - l.T > 5);
            for (int i = 0; i < lines.Count; i++)
            {
                float t = Now - lines[i].T;
                Rgb c = lines[i].C;
                c.a *= M.Clamp01(5 - t);
                Draw.Text(12 + (1 - M.Clamp01(t * 8)) * -30, 42 + i * 15, lines[i].Text, c, 11, false, 0, true);
            }
            Draw.K = 1;
        }

        public static void Cursor()
        {
            var m = In.Mouse;
            Draw.Tri(m, m + new Vec(0, 17), m + new Vec(12, 12), Rgb.black);
            Draw.Tri(m + new Vec(1, 3), m + new Vec(1, 14.5f), m + new Vec(9.5f, 11), S.Accent.C);
        }
    }
}
