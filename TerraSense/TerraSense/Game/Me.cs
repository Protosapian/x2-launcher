using System;
using System.Collections.Generic;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.DataStructures;
using Terraria.GameContent;
using Terraria.ID;
using Terraria.ModLoader;

namespace TerraSense
{
    public class Me : ModPlayer
    {
        public static bool Digging;
        public static NPC Target;
        public static Vector2? Cam;

        static bool[] bad;
        static int oldPick, oldAxe, oldHammer, auraWait, fishWait, buffWait;
        static Item dug;
        static Vector2 flyAt, flyDir;
        static bool flying, aimed, casting;
        static int mx, my;

        bool Us => Player.whoAmI == Main.myPlayer && !Rules.Server && Rules.On;

        public override void OnEnterWorld()
        {
            Rules.Tick();
            Hud.Log(Rules.On ? "TerraSense is ready, press " + Menu.KeyText(S.MenuKey.B.Key) + " for the menu" : "TerraSense is off here, this isn't your world");
        }

        public static void AimStart()
        {
            if (aimed || Target == null || !Target.active || !S.Aim.On) return;
            var at = AimPoint(Main.LocalPlayer, Target);
            mx = Main.mouseX; my = Main.mouseY;
            aimed = true;
            Main.mouseX = (int)(at.X - Main.screenPosition.X);
            Main.mouseY = Main.LocalPlayer.gravDir < 0 ? (int)(Main.screenPosition.Y + Main.screenHeight - at.Y) : (int)(at.Y - Main.screenPosition.Y);
        }
        public static void AimStop() { if (aimed) { Main.mouseX = mx; Main.mouseY = my; aimed = false; } }
        public static void AimOver() => AimStop();

        static bool Fights(Item i) => !i.IsAir && i.damage > 0 && i.pick == 0 && i.axe == 0 && i.hammer == 0 && i.useStyle > 0 && i.ammo == AmmoID.None && (i.shoot > ProjectileID.None || S.AimMelee.V);

        static Vector2 AimPoint(Player p, NPC n)
        {
            var to = n.Center;
            var item = p.HeldItem;
            if (item.shoot <= ProjectileID.None || item.shootSpeed <= 0) return to;
            float speed = item.shootSpeed; int type = item.shoot;
            if (item.useAmmo > 0 && p.ChooseAmmo(item) is Item ammo) { speed += ammo.shootSpeed; if (ammo.shoot > ProjectileID.None) type = ammo.shoot; }
            speed *= ContentSamples.ProjectilesByType[type].extraUpdates + 1;
            float t = 0;
            if (S.AimLead.V)
                for (int i = 0; i < 4; i++) { t = Math.Min(90, Vector2.Distance(p.Center, to) / speed); to = n.Center + n.velocity * t; }
            if (S.AimDrop.V && item.useAmmo == AmmoID.Arrow)
            {
                t = Vector2.Distance(p.Center, to) / speed;
                float f = Math.Max(0, t - 15);
                to.Y -= 0.05f * f * f;
            }
            return to;
        }

        static NPC Pick(Player p)
        {
            NPC best = null; float score = float.MaxValue;
            var mouse = new Vector2(Terraria.GameInput.PlayerInput.MouseX, Terraria.GameInput.PlayerInput.MouseY);
            foreach (var n in Main.ActiveNPCs)
            {
                if (!n.CanBeChasedBy() || n.Distance(p.Center) > 2400) continue;
                float cursor = Vector2.Distance(View.At(n.Center), mouse);
                if (S.AimFov.V < 2000 && cursor > S.AimFov.V) continue;
                if (S.AimWall.V && !Collision.CanHitLine(p.Center, 1, 1, n.position, n.width, n.height)) continue;
                float v = S.AimM.V switch { 0 => cursor, 1 => n.Distance(p.Center), 2 => n.life, _ => cursor - (n.boss ? 1e6f : 0) };
                if (v < score) { score = v; best = n; }
            }
            return best;
        }

        // The game clears every immunity right after PreUpdateBuffs, so they are set again in the hook that follows.
        public override void PostUpdateBuffs() { if (Us) Immune(); }

        public override void ResetEffects() { if (Us && (S.Lava.V || S.God.On)) Player.lavaImmune = Player.fireWalk = true; }

        public override void PreUpdateBuffs()
        {
            if (!Us) return;
            Immune();
            for (int i = Player.buffType.Length - 1; i >= 0; i--) if (Player.buffTime[i] > 0 && Player.buffImmune[Player.buffType[i]] && Main.debuff[Player.buffType[i]]) Player.DelBuff(i);
            if (S.AutoBuff.On && --buffWait <= 0 && !Player.dead) { buffWait = 120; Player.QuickBuff(); }
        }

        void Immune()
        {
            if (S.NoDebuff.V)
            {
                if (bad == null || bad.Length != Main.debuff.Length)
                {
                    bad = new bool[Main.debuff.Length];
                    for (int i = 0; i < bad.Length; i++) bad[i] = Main.debuff[i] && !BuffID.Sets.NurseCannotRemoveDebuff[i];
                }
                for (int i = 0; i < bad.Length; i++) if (bad[i]) Player.buffImmune[i] = true;
            }
            if (S.NoSick.V) { Player.buffImmune[BuffID.PotionSickness] = true; Player.potionDelay = 0; }
            if (S.NoBlind.V) foreach (int b in new[] { BuffID.Darkness, BuffID.Blackout, BuffID.Obstructed }) Player.buffImmune[b] = true;
            if (S.Lava.V || S.God.On)
            {
                foreach (int b in new[] { BuffID.OnFire, BuffID.OnFire3, BuffID.Burning }) Player.buffImmune[b] = true;
            }
            if (S.Fly.On) Player.buffImmune[BuffID.Suffocation] = true;
        }

        public override void UpdateDead() { if (Us) { Target = null; flying = false; } }

        public override void SetControls()
        {
            if (!Us) return;
            Target = S.Aim.On && !Player.dead && Fights(Player.HeldItem) ? Pick(Player) : null;
            if (S.Aim.On && S.AimAuto.On && Target != null && !Player.mouseInterface && !Menu.Hovered && !Main.playerInventory)
            {
                Player.controlUseItem = true;
                if (Player.itemAnimation == 0) Player.releaseUseItem = true;
            }
            bool free = S.Free.On, fly = S.Fly.On && !Player.dead && !free;
            if (free || fly)
            {
                var d = new Vector2((Player.controlRight ? 1 : 0) - (Player.controlLeft ? 1 : 0), (Player.controlDown ? 1 : 0) - (Player.controlUp || Player.controlJump ? 1 : 0));
                if (d != Vector2.Zero) d.Normalize();
                Player.controlLeft = Player.controlRight = Player.controlUp = Player.controlDown = Player.controlJump = false;
                if (free) Cam = Vector2.Clamp((Cam ?? Player.Center) + d * S.FreeV.V, new Vector2(1600), new Vector2(Main.maxTilesX, Main.maxTilesY) * 16 - new Vector2(1600));
                else
                {
                    if (!flying) flyAt = Player.position;
                    flyDir = d * S.FlyV.V;
                    if (d.X != 0) Player.direction = d.X > 0 ? 1 : -1;
                }
            }
            if (!free) Cam = null;
            flying = fly;
            if (S.TpAim.B.Active && S.TpAim.V && !teleported && !Menu.Hovered) Acts.Tp(View.World(Terraria.GameInput.PlayerInput.MouseX, Terraria.GameInput.PlayerInput.MouseY));
            teleported = S.TpAim.B.Active;
            if (S.AutoFish.On) Fish();
        }
        static bool teleported;

        void Fish()
        {
            if (Player.HeldItem.fishingPole <= 0 || Player.itemAnimation > 0 || Menu.Hovered || Main.playerInventory) { fishWait = 20; casting = false; return; }
            bool any = false, bite = false;
            foreach (var p in Main.ActiveProjectiles)
            {
                if (p.owner != Player.whoAmI || !p.bobber) continue;
                any = true;
                bite |= p.ai[0] == 0 && p.ai[1] < 0 && p.localAI[1] != 0;
            }
            if (any) casting = false;
            if (fishWait > 0) { fishWait--; return; }
            if (!bite && (any || casting && fishWait > 0)) return;
            if (!any && Player.GetFishingConditions().BaitItemType <= 0) return;
            Player.controlUseItem = Player.releaseUseItem = true;
            casting = !any;
            fishWait = any ? 10 : 45;
        }


        public override void PostUpdateMiscEffects()
        {
            if (!Us) return;
            if (S.Def.V) Player.statDefense += (int)S.DefV.V;
            if (S.NoFall.V || S.God.On) Player.noFallDmg = true;
            if (S.NoKnock.V) Player.noKnockback = true;
            if (S.Breath.V || S.God.On) Player.breath = Player.breathMax;
            if (S.Mana.V) Player.statMana = Player.statManaMax2;
            if (S.Minions.V) { Player.maxMinions += (int)S.MinionsV.V; Player.maxTurrets += (int)S.MinionsV.V; }
            if (S.InfWing.V) { Player.wingTime = Player.wingTimeMax; Player.rocketTime = Player.rocketTimeMax; }
            if (S.WalkW.On) { Player.waterWalk = Player.waterWalk2 = true; Player.fireWalk = true; }
            if (S.Spelunk.V) Player.findTreasure = true;
            if (S.Danger.V) Player.dangerSense = true;
            if (S.Mine.On) Player.pickSpeed /= S.MineV.V / 100;
            if (S.Place.V) { Player.tileSpeed *= 0.15f; Player.wallSpeed *= 0.15f; }
            if (S.Reach.V) { Player.tileRangeX += (int)S.ReachV.V; Player.tileRangeY += (int)S.ReachV.V; }
            if (S.InfJump.On && Player.controlJump && Player.releaseJump && Player.velocity.Y != 0 && !Player.mount.Active && Player.jump == 0)
            {
                Player.velocity.Y = -Player.jumpSpeed * Player.gravDir;
                Player.jump = Player.jumpHeight;
                Fx.Jumped(Player.Bottom);
            }
            if (S.AutoHeal.On && !Player.dead && Player.statLife < Player.statLifeMax2 * S.AutoHealV.V / 100) Player.QuickHeal();
        }

        public override void PostUpdateRunSpeeds()
        {
            if (!Us) return;
            if (S.Speed.On)
            {
                float m = S.SpeedV.V / 100;
                Player.maxRunSpeed *= m; Player.accRunSpeed *= m; Player.runAcceleration *= m; Player.runSlowdown *= m;
            }
            if (S.Jump.On) Player.jumpSpeed *= S.JumpV.V / 100;
            if (S.Grav.On) Player.gravity *= S.GravV.V / 100;
        }

        public override void UpdateBadLifeRegen() { if (Us && S.God.On && Player.lifeRegen < 0) Player.lifeRegen = 0; }
        public override void UpdateLifeRegen() { if (Us && S.Regen.V) Player.lifeRegen += (int)S.RegenV.V * 2; }

        public override void PostUpdate()
        {
            if (!Us) return;
            if (S.God.On) Player.statLife = Player.statLifeMax2;
            if (flying)
            {
                if (!Main.hasFocus) flyDir = Vector2.Zero;
                flyAt += flyDir;
                flyAt = Vector2.Clamp(flyAt, new Vector2(700), new Vector2(Main.maxTilesX, Main.maxTilesY) * 16 - new Vector2(700));
                Player.position = flyAt;
                Player.velocity = Vector2.Zero;
                Player.fallStart = (int)(Player.position.Y / 16);
            }
            Aura();
        }

        public static void Moved() => flyAt = Main.LocalPlayer.position;

        void Aura()
        {
            if (!S.Aura.On || Player.dead || --auraWait > 0) return;
            auraWait = (int)(60 / S.AuraN.V);
            foreach (var n in Main.ActiveNPCs)
                if (n.CanBeChasedBy() && n.Distance(Player.Center) < S.AuraR.V * 16)
                {
                    int life = n.life;
                    n.SimpleStrikeNPC((int)S.AuraD.V, n.Center.X > Player.Center.X ? 1 : -1);
                    Fx.Hit(n, life > 0 && (n.life <= 0 || !n.active), false);
                }
        }

        public override bool PreItemCheck()
        {
            if (!Us) return true;
            var i = Player.HeldItem;
            Digging = true;
            if (S.Pick.On && i.pick + i.axe + i.hammer > 0)
            {
                dug = i; oldPick = i.pick; oldAxe = i.axe; oldHammer = i.hammer;
                if (i.pick > 0) i.pick = 1000;
                if (i.axe > 0) i.axe = 1000;
                if (i.hammer > 0) i.hammer = 1000;
            }
            if (Target != null) AimStart();
            return true;
        }

        public override void PostItemCheck()
        {
            if (Player.whoAmI != Main.myPlayer) return;
            Digging = false;
            if (dug != null) { dug.pick = oldPick; dug.axe = oldAxe; dug.hammer = oldHammer; dug = null; }
            AimStop();
        }

        public override bool ImmuneTo(PlayerDeathReason source, int cooldown, bool dodgeable) => Us && S.God.On;
        public override bool PreKill(double damage, int dir, bool pvp, ref bool sound, ref bool dust, ref PlayerDeathReason source)
        {
            if (!Us || !S.God.On) return true;
            Player.statLife = Player.statLifeMax2;
            return false;
        }

        public override float UseSpeedMultiplier(Item item) => Us && S.Rapid.On && item.damage > 0 && item.pick + item.axe + item.hammer == 0 ? S.RapidV.V / 100 : 1;
        public override void ModifyWeaponCrit(Item item, ref float crit) { if (Us && S.Crit.On) crit = 100; }
        public override void ModifyWeaponKnockback(Item item, ref StatModifier k) { if (Us && S.Knock.V) k *= S.KnockV.V / 100; }
        public override void ModifyManaCost(Item item, ref float reduce, ref float mult) { if (Us && S.Mana.V) mult = 0; }
        public override void ModifyShootStats(Item item, ref Vector2 position, ref Vector2 velocity, ref int type, ref int damage, ref float knockback) { if (Us && S.ShotSpeed.On && item.fishingPole == 0) velocity *= S.ShotSpeedV.V / 100; }
        public override void GetFishingLevel(Item rod, Item bait, ref float level) { if (Us && S.FishPow.V) level += S.FishPowV.V / 100; }

        public override void ModifyHitNPC(NPC target, ref NPC.HitModifiers m)
        {
            if (!Us) return;
            if (S.Crit.On) m.SetCrit();
            if (S.Dmg.On) m.FinalDamage *= S.DmgV.V;
            if (S.OneHit.On && !target.friendly) m.SetInstantKill();
        }
        public override void OnHitNPC(NPC target, NPC.HitInfo hit, int damageDone) { if (Us) Fx.Hit(target, target.life <= 0, hit.Crit); }

        public override void ModifyScreenPosition()
        {
            if (Us && Cam is Vector2 c) Main.screenPosition = c - new Vector2(Main.screenWidth, Main.screenHeight) / 2;
        }

        public override void FrameEffects() { if (Us && S.After.V) Player.armorEffectDrawShadow = true; }

        public override void TransformDrawData(ref PlayerDrawSet d)
        {
            if (Main.gameMenu || !Us || d.shadow != 0 || d.headOnlyRender || !S.ChamMe.V && !S.ChamItem.V) return;
            var item = Player.HeldItem.IsAir ? null : TextureAssets.Item[Player.HeldItem.type].Value;
            int shape = ContentSamples.CommonlyUsedContentSamples.ColorOnlyShaderIndex;
            var list = d.DrawDataCache;
            var edge = new List<DrawData>();
            for (int i = 0; i < list.Count; i++)
            {
                var k = list[i];
                if (k.texture == null) continue;
                bool held = k.texture == item;
                if (held ? !S.ChamItem.V : !S.ChamMe.V) continue;
                int style = held ? S.ChamItemM.V : S.ChamMeM.V;
                var c = Hooks.Tint(style, held ? S.ChamItemC.C : S.ChamMeC.C, held ? 3 : 0);
                float w = S.ChamW.V;
                for (int e = 0; e < 4; e++)
                {
                    var o = k;
                    o.shader = shape;
                    o.color = c.Xna(style == 1 ? 0.5f : 0.9f) * (k.color.A / 255f);
                    o.position += new Vector2(e == 0 ? w : e == 1 ? -w : 0, e == 2 ? w : e == 3 ? -w : 0);
                    edge.Add(o);
                }
                if (style == 4) continue;
                if (style == 1) k.color = Color.Lerp(c.Xna(), Color.White, 0.35f) * (k.color.A / 255f);
                else { k.shader = shape; k.color = c.Xna() * (k.color.A / 255f); }
                list[i] = k;
            }
            list.InsertRange(0, edge);
        }
    }

    public static class View
    {
        public static float Zoom => Main.GameViewMatrix.Zoom.X;
        public static Vector2 At(Vector2 world) => Vector2.Transform(world - Main.screenPosition, Main.GameViewMatrix.TransformationMatrix);
        public static Vector2 World(float x, float y) => Vector2.Transform(new Vector2(x, y), Matrix.Invert(Main.GameViewMatrix.TransformationMatrix)) + Main.screenPosition;
    }
}
