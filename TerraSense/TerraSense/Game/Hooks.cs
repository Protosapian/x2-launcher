using System;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Terraria;
using Terraria.DataStructures;
using Terraria.Graphics.Light;
using Terraria.Graphics.Shaders;
using Terraria.ID;
using Terraria.ModLoader;

namespace TerraSense
{
    public static class Hooks
    {
        public static Color? Paint;

        // tModLoader takes these off again by itself when the mod unloads.
        public static void Load()
        {
            On_TileLightScanner.GetTileLight += (On_TileLightScanner.orig_GetTileLight orig, TileLightScanner self, int x, int y, out Vector3 c) =>
            {
                orig(self, x, y, out c);
                if (Rules.On && S.Bright.On) c = Vector3.Max(c, new Vector3(S.BrightV.V / 100));
            };
            On_Recipe.PlayerMeetsTileRequirements += (orig, p, r) => Rules.On && S.Craft.V || orig(p, r);
            On_Recipe.PlayerMeetsEnvironmentConditions += (orig, p, r) => Rules.On && S.Craft.V || orig(p, r);
            On_Main.DrawNPCDirect += Npc;
        }

        static void Npc(On_Main.orig_DrawNPCDirect orig, Main self, SpriteBatch b, NPC n, bool behind, Vector2 at)
        {
            if (Main.gameMenu || !Rules.On || n.IsABestiaryIconDummy || Paint != null || Style(n) is not Cf c) { orig(self, b, n, behind, at); return; }
            int style = S.ChamNpcM.V;
            float w = S.ChamW.V;
            c = Tint(style, c, n.whoAmI);
            // The shader keeps only the sprite's shape, so the four shifted copies turn into an outline.
            b.End();
            b.Begin(SpriteSortMode.Immediate, BlendState.AlphaBlend, Main.DefaultSamplerState, DepthStencilState.None, Main.Rasterizer, null, Main.GameViewMatrix.TransformationMatrix);
            GameShaders.Armor.Apply(ContentSamples.CommonlyUsedContentSamples.ColorOnlyShaderIndex, n, null);
            try
            {
                Paint = c.Xna(style == 1 ? 0.5f : 0.9f);
                for (int i = 0; i < 4; i++) orig(self, b, n, behind, at + new Vector2(i == 0 ? w : i == 1 ? -w : 0, i == 2 ? w : i == 3 ? -w : 0));
                if (style is 0 or 2 or 3) { Paint = c.Xna(); orig(self, b, n, behind, at); }
            }
            finally
            {
                Paint = null;
                b.End();
                b.Begin(SpriteSortMode.Deferred, BlendState.AlphaBlend, Main.DefaultSamplerState, DepthStencilState.None, Main.Rasterizer, null, Main.GameViewMatrix.TransformationMatrix);
            }
            if (style is 0 or 2 or 3) return;
            if (style == 1) Paint = Color.Lerp(c.Xna(), Color.White, 0.35f);
            try { orig(self, b, n, behind, at); }
            finally { Paint = null; }
        }

        static Cf? Style(NPC n)
        {
            var k = Esp.KindOf(n);
            if (k == Kind.None) return null;
            bool calm = k is Kind.Town or Kind.Critter;
            if (calm ? !S.ChamTown.V : !S.ChamNpc.V) return null;
            return calm || S.ChamNpcOwn.V ? Esp.ColorOf(k) : S.ChamNpcC.C;
        }

        public static Cf Tint(int style, Cf c, int seed)
        {
            if (style == 2) { var h = Cf.HSVToRGB(Mathf.Repeat(Hud.Now * 0.35f + seed * 0.13f, 1), 0.75f, 1); h.a = c.a; return h; }
            if (style == 3) c.a *= 0.45f + 0.55f * (0.5f + 0.5f * Mathf.Sin(Hud.Now * 5 + seed));
            return c;
        }
    }

    public class Npcs : GlobalNPC
    {
        public override Color? GetAlpha(NPC npc, Color drawColor) => Hooks.Paint;

        public override bool InstancePerEntity => true;
        Vector2? held;

        public override bool PreAI(NPC npc)
        {
            if (!Rules.On || !Rules.Solo || !S.Frozen.On || npc.friendly || npc.townNPC || npc.lifeMax <= 5) { held = null; return true; }
            // Gravity still runs after this, so without holding the spot anything in the air slowly sinks.
            held ??= npc.position;
            npc.position = held.Value;
            npc.velocity = Vector2.Zero;
            return false;
        }

        public override void EditSpawnRate(Player player, ref int spawnRate, ref int maxSpawns)
        {
            if (!Rules.On || !Rules.Solo || !S.MobRate.On) return;
            float m = S.MobRateV.V / 100;
            if (m <= 0) { maxSpawns = 0; return; }
            spawnRate = Math.Max(1, (int)(spawnRate / m));
            maxSpawns = (int)Math.Min(150, maxSpawns * Math.Max(1, m));
        }
    }

    public class Shots : GlobalProjectile
    {
        // Held, thrown and tethered weapons break if something else moves them.
        static bool Free(Projectile p) => p.friendly && p.damage > 0 && !p.minion && !p.sentry && !p.bobber && !p.ownerHitCheck
            && !Main.projPet[p.type] && !ProjectileID.Sets.IsAWhip[p.type] && !ProjectileID.Sets.LightPet[p.type] && Main.LocalPlayer.heldProj != p.whoAmI
            && p.aiStyle is not (ProjAIStyleID.Hook or ProjAIStyleID.Flail or ProjAIStyleID.Drill or ProjAIStyleID.Spear or ProjAIStyleID.Yoyo or ProjAIStyleID.HeldProjectile or ProjAIStyleID.Explosive or ProjAIStyleID.ShortSword or ProjAIStyleID.Boomerang);

        static bool Mine(Projectile p) => !Rules.Server && Rules.On && p.owner == Main.myPlayer && Free(p);

        public override void OnSpawn(Projectile p, IEntitySource source)
        {
            if (!Mine(p)) return;
            if (S.ShotWall.On) p.tileCollide = false;
            if (S.ShotPierce.On && p.penetrate > 0)
            {
                p.penetrate = p.maxPenetrate = -1;
                p.usesLocalNPCImmunity = true;
                p.localNPCHitCooldown = 20;
            }
        }

        public override void PostAI(Projectile p)
        {
            if (Rules.Server || !Rules.On || p.owner != Main.myPlayer) return;
            if (p.bobber) { if (S.FastFish.V && p.ai[0] == 0 && p.ai[1] == 0 && p.wet && p.localAI[1] < 640) p.localAI[1] = 640; return; }
            if (!S.Homing.On || !Free(p) || p.velocity.LengthSquared() < 4) return;
            NPC best = null; float far = S.HomingR.V * 16;
            foreach (var n in Main.ActiveNPCs)
            {
                float d = n.Distance(p.Center);
                if (d >= far || !n.CanBeChasedBy(p) || p.tileCollide && !Collision.CanHitLine(p.Center, 1, 1, n.Center, 1, 1)) continue;
                far = d; best = n;
            }
            if (best == null) return;
            float speed = p.velocity.Length();
            var want = p.DirectionTo(best.Center) * speed;
            var next = Vector2.Lerp(p.velocity, want, S.HomingV.V / 100);
            if (next.LengthSquared() > 0.01f) p.velocity = Vector2.Normalize(next) * speed;
        }
    }

    public class Stuff : GlobalItem
    {
        static bool Us(Player p) => !Rules.Server && Rules.On && p.whoAmI == Main.myPlayer;

        public override void GrabRange(Item item, Player player, ref int grabRange) { if (Us(player) && S.Magnet.On) grabRange += (int)S.MagnetV.V * 16; }
        public override bool ConsumeItem(Item item, Player player) => !(Us(player) && S.NoUse.V);
        public override bool CanConsumeAmmo(Item weapon, Item ammo, Player player) => !(Us(player) && S.Ammo.V);
        public override bool? CanAutoReuseItem(Item item, Player player) => Us(player) && S.Swing.V && item.damage > 0 ? true : null;
        public override void ModifyItemScale(Item item, Player player, ref float scale) { if (Us(player) && S.Size.V) scale *= S.SizeV.V / 100; }
        public override void ModifyPotionDelay(Item item, Player player, ref int baseDelay) { if (Us(player) && S.NoSick.V) baseDelay = 0; }
    }

    public class Veins : GlobalTile
    {
        public override void KillTile(int i, int j, int type, ref bool fail, ref bool effectOnly, ref bool noItem)
        {
            if (!fail && !effectOnly && Me.Digging && S.Vein.On && (TileID.Sets.Ore[type] || Esp.IsGem(type))) Acts.Vein(i, j, type);
        }
    }
}
