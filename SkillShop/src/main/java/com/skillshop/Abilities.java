package com.skillshop;

import java.util.List;

import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.boss.IBossDisplayData;
import net.minecraft.entity.effect.EntityLightningBolt;
import net.minecraft.entity.monster.IMob;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.network.play.server.S2CPacketSpawnGlobalEntity;
import net.minecraft.potion.Potion;
import net.minecraft.potion.PotionEffect;
import net.minecraft.util.AxisAlignedBB;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.DamageSource;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumParticleTypes;
import net.minecraft.util.EntityDamageSource;
import net.minecraft.util.MovingObjectPosition;
import net.minecraft.util.Vec3;
import net.minecraft.world.WorldServer;

final class Abilities {
    static final String DAMAGE_TYPE = "skillshop.ability";

    private Abilities() {}

    static void use(EntityPlayerMP player, Gear gear) {
        Perk ability = gear.ability();
        if (ability == null) {
            return;
        }
        if (!player.capabilities.isCreativeMode && !SkillData.spendMana(player, ability.mana)) {
            player.worldObj.playSoundAtEntity(player, "note.bass", 0.6F, 0.6F);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.RED + "Not enough mana! " + ability.title + " costs " + ability.mana + "."));
            return;
        }
        float power = (gear.damage + 4) * (1 + gear.strength / 100F);
        switch (ability) {
            case OVERDRIVE:
                player.addPotionEffect(new PotionEffect(Potion.digSpeed.id, 300, 2));
                player.worldObj.playSoundAtEntity(player, "random.anvil_use", 0.5F, 1.8F);
                break;
            case SHOCKWAVE:
                blast(player, power * 0.8F, 5);
                break;
            case BLINK:
                blink(player);
                break;
            case BLIZZARD:
                blizzard(player, power * 0.7F);
                break;
            case STORM:
                storm(player, power);
                break;
            case CATACLYSM:
                blink(player);
                blast(player, power, 6);
                break;
            case STARFALL:
                starfall(player, power);
                break;
            case FRACTURE:
                fracture(player, power);
                break;
            case SOULREND:
                soulrend(player, power);
                break;
            case REFRACTION:
                refraction(player, power);
                break;
            case FINAL_STROKE:
                finalStroke(player, power);
                break;
            case ERUPTION:
                eruption(player, power);
                break;
            case THUNDERSTORM:
                thunderstorm(player, power);
                break;
            case TIME_STOP:
                timeStop(player, power);
                break;
            case BLACK_HOLE:
                blackHole(player, power);
                break;
            case BIG_BANG:
                bigBang(player, power);
                break;
            case DRAGON_BREATH:
                dragonBreath(player, power);
                break;
            case SOUL_STORM:
                soulStorm(player, power);
                break;
            case STARBURST:
                starburst(player, power);
                break;
            case PLAGUE:
                plague(player, power);
                break;
            case SOLAR_FLARE:
                solarFlare(player, power);
                break;
            case ECLIPSE:
                eclipse(player, power);
                break;
            case CRYSTAL_STORM:
                crystalStorm(player, power);
                break;
            case ASCENSION:
                ascension(player, power);
                break;
            case CHAOS_RIFT:
                chaosRift(player, power);
                break;
            case REALITY_BREAK:
                realityBreak(player, power);
                break;
            default:
                break;
        }
    }

    static DamageSource source(EntityPlayerMP player) {
        return new EntityDamageSource(DAMAGE_TYPE, player).setMagicDamage().setDamageBypassesArmor();
    }

    static void blast(EntityPlayerMP player, float damage, double radius) {
        AxisAlignedBB box = player.getEntityBoundingBox().expand(radius, 3, radius);
        for (EntityLivingBase target : player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, box)) {
            if (target != player && target instanceof IMob && target.attackEntityFrom(source(player), damage)) {
                target.knockBack(player, 1, player.posX - target.posX, player.posZ - target.posZ);
            }
        }
        ((WorldServer) player.worldObj).spawnParticle(EnumParticleTypes.EXPLOSION_LARGE, player.posX, player.posY + 1, player.posZ, 12, radius / 3, 0.4, radius / 3, 0);
        player.worldObj.playSoundAtEntity(player, "random.explode", 0.7F, 1.3F);
    }

    private static void blizzard(EntityPlayerMP player, float damage) {
        AxisAlignedBB box = player.getEntityBoundingBox().expand(10, 4, 10);
        for (EntityLivingBase target : player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, box)) {
            if (target != player && target instanceof IMob) {
                target.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 100, 6));
                target.addPotionEffect(new PotionEffect(Potion.weakness.id, 100, 2));
                target.attackEntityFrom(source(player), damage);
                ((WorldServer) player.worldObj).spawnParticle(EnumParticleTypes.SNOW_SHOVEL, target.posX, target.posY + 1, target.posZ, 25, 0.4, 0.6, 0.4, 0.05);
            }
        }
        ((WorldServer) player.worldObj).spawnParticle(EnumParticleTypes.SNOWBALL, player.posX, player.posY + 1, player.posZ, 80, 5.0, 1.0, 5.0, 0.0);
        player.worldObj.playSoundAtEntity(player, "dig.glass", 1.0F, 0.6F);
    }

    private static void blink(EntityPlayerMP player) {
        Vec3 look = player.getLookVec();
        AxisAlignedBB box = player.getEntityBoundingBox();
        double reached = 0;
        for (double step = 0.25; step <= 8; step += 0.25) {
            if (!player.worldObj.getCollidingBoundingBoxes(player, box.offset(look.xCoord * step, look.yCoord * step, look.zCoord * step)).isEmpty()) {
                // Looking slightly down while standing on the ground should still carry you forward.
                if (look.yCoord < 0 && look.yCoord > -0.5) {
                    look = new Vec3(look.xCoord, 0, look.zCoord);
                    step -= 0.25;
                    continue;
                }
                break;
            }
            reached = step;
        }
        player.setPositionAndUpdate(player.posX + look.xCoord * reached, player.posY + look.yCoord * reached, player.posZ + look.zCoord * reached);
        player.fallDistance = 0;
        player.worldObj.playSoundAtEntity(player, "mob.endermen.portal", 0.8F, 1.0F);
    }

    private static void starfall(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        Vec3 eyes = new Vec3(player.posX, player.posY + player.getEyeHeight(), player.posZ);
        Vec3 look = player.getLookVec();
        Vec3 end = eyes.addVector(look.xCoord * 30, look.yCoord * 30, look.zCoord * 30);
        MovingObjectPosition hit = world.rayTraceBlocks(eyes, end);
        Vec3 spot = hit == null ? end : hit.hitVec;
        AxisAlignedBB box = new AxisAlignedBB(spot.xCoord - 6, spot.yCoord - 4, spot.zCoord - 6, spot.xCoord + 6, spot.yCoord + 4, spot.zCoord + 6);
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, box)) {
            if (target instanceof IMob) {
                target.attackEntityFrom(source(player), damage * 1.5F);
            }
        }
        for (int i = 0; i < 24; i++) {
            world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, spot.xCoord + i * 0.25, spot.yCoord + i * 0.8, spot.zCoord + i * 0.15, 6, 0.3, 0.3, 0.3, 0.02);
        }
        world.spawnParticle(EnumParticleTypes.EXPLOSION_HUGE, true, spot.xCoord, spot.yCoord + 1, spot.zCoord, 3, 1.5, 0.5, 1.5, 0);
        world.spawnParticle(EnumParticleTypes.SPELL_WITCH, true, spot.xCoord, spot.yCoord + 1, spot.zCoord, 120, 3, 1, 3, 0.1);
        world.playSoundEffect(spot.xCoord, spot.yCoord, spot.zCoord, "random.explode", 3.0F, 0.6F);
    }

    private static void fracture(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        int hits = 0;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(12, 6, 12))) {
            if (hits == 8 || !(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            hits++;
            for (int i = 0; i < 3; i++) {
                target.hurtResistantTime = 0;
                target.attackEntityFrom(source(player), damage * 0.7F);
                world.spawnParticle(EnumParticleTypes.CRIT_MAGIC, target.posX, target.posY + 1, target.posZ, 15, 0.5, 0.8, 0.5, 0.3);
            }
            world.spawnParticle(EnumParticleTypes.PORTAL, target.posX, target.posY + 1, target.posZ, 30, 0.4, 0.8, 0.4, 0.6);
        }
        world.playSoundAtEntity(player, "mob.endermen.portal", 1.0F, 0.5F);
        world.playSoundAtEntity(player, "random.break", 1.0F, 0.6F);
    }

    private static void soulrend(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(14, 7, 14))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            world.spawnParticle(EnumParticleTypes.SPELL_MOB, target.posX, target.posY + 1, target.posZ, 25, 0.4, 0.8, 0.4, 0);
            if (!(target instanceof IBossDisplayData)) {
                Vec3 look = player.getLookVec();
                target.setPositionAndUpdate(player.posX + look.xCoord * 1.5, player.posY, player.posZ + look.zCoord * 1.5);
            }
            target.attackEntityFrom(source(player), damage * 1.5F);
            player.heal(2);
        }
        world.spawnParticle(EnumParticleTypes.SMOKE_LARGE, player.posX, player.posY + 0.5, player.posZ, 60, 2, 0.5, 2, 0.02);
        world.playSoundAtEntity(player, "mob.wither.spawn", 0.5F, 1.4F);
    }

    private static void refraction(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        Vec3 from = new Vec3(player.posX, player.posY + 1.2, player.posZ);
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(24, 16, 24))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            Vec3 line = new Vec3(target.posX - from.xCoord, target.posY + target.height / 2 - from.yCoord, target.posZ - from.zCoord);
            double length = line.lengthVector();
            for (double d = 1; d < length; d += 0.5) {
                double f = d / length;
                world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, from.xCoord + line.xCoord * f, from.yCoord + line.yCoord * f, from.zCoord + line.zCoord * f, 1, 0.0, 0.0, 0.0, 0.0);
            }
            target.attackEntityFrom(source(player), damage * 2.5F);
            player.heal(2);
        }
        world.playSoundAtEntity(player, "random.orb", 1.0F, 0.5F);
        world.playSoundAtEntity(player, "fireworks.twinkle", 1.0F, 1.4F);
    }

    private static void finalStroke(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        Vec3 look = player.getLookVec();
        double eyeY = player.posY + player.getEyeHeight();
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(40, 40, 40))) {
            Vec3 to = new Vec3(target.posX - player.posX, target.posY + target.height / 2 - eyeY, target.posZ - player.posZ);
            double along = to.dotProduct(look);
            double offLine = Math.sqrt(Math.max(0, to.dotProduct(to) - along * along));
            if (target instanceof IMob && along > 0 && along <= 40 && offLine < 1.5 + target.width / 2) {
                target.attackEntityFrom(source(player), damage * 2);
            }
        }
        for (double d = 1.5; d < 40; d += 0.4) {
            world.spawnParticle(EnumParticleTypes.SMOKE_LARGE, true, player.posX + look.xCoord * d, eyeY - 0.3 + look.yCoord * d, player.posZ + look.zCoord * d, 2, 0.05, 0.05, 0.05, 0);
        }
        world.playSoundAtEntity(player, "mob.enderdragon.wings", 1.0F, 1.6F);
    }

    // Built below the world so the constructor finds no loaded area to set fire in, then moved; the packet alone shows it.
    private static EntityLightningBolt bolt(EntityPlayerMP player, EntityLivingBase at) {
        EntityLightningBolt bolt = new EntityLightningBolt(player.worldObj, at.posX, -64, at.posZ);
        bolt.setPosition(at.posX, at.posY, at.posZ);
        return bolt;
    }

    private static void storm(EntityPlayerMP player, float damage) {
        int hits = 0;
        for (EntityLivingBase target : player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(10, 5, 10))) {
            if (hits < 6 && target instanceof IMob && target.attackEntityFrom(source(player), damage)) {
                hits++;
                player.mcServer.getConfigurationManager().sendToAllNear(target.posX, target.posY, target.posZ, 64, player.dimension,
                        new S2CPacketSpawnGlobalEntity(bolt(player, target)));
            }
        }
        player.worldObj.playSoundAtEntity(player, "ambient.weather.thunder", 1.0F, 1.2F);
    }

    private static void eruption(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        // Particles only: real fire blocks would burn the surrounding terrain.
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(16, 8, 16))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            world.spawnParticle(EnumParticleTypes.FLAME, true, target.posX, target.posY + 0.2, target.posZ, 40, 0.3, 1.2, 0.3, 0.08);
            world.spawnParticle(EnumParticleTypes.LAVA, true, target.posX, target.posY, target.posZ, 12, 0.4, 0.2, 0.4, 0);
            target.attackEntityFrom(source(player), damage * 2.8F);
            target.setFire(8);
        }
        world.playSoundAtEntity(player, "mob.ghast.fireball", 1.0F, 0.6F);
        world.playSoundAtEntity(player, "random.explode", 0.8F, 0.7F);
    }

    private static void thunderstorm(EntityPlayerMP player, float damage) {
        List<EntityLivingBase> targets = player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(20, 10, 20));
        EntityLivingBase from = player;
        for (int hits = 0; hits < 12; hits++) {
            EntityLivingBase next = null;
            for (EntityLivingBase target : targets) {
                if (target instanceof IMob && target.getHealth() > 0 && (next == null || from.getDistanceSqToEntity(target) < from.getDistanceSqToEntity(next))) {
                    next = target;
                }
            }
            if (next == null) {
                break;
            }
            targets.remove(next);
            next.attackEntityFrom(source(player), damage * 3);
            player.mcServer.getConfigurationManager().sendToAllNear(next.posX, next.posY, next.posZ, 64, player.dimension,
                    new S2CPacketSpawnGlobalEntity(bolt(player, next)));
            from = next;
        }
        player.worldObj.playSoundAtEntity(player, "ambient.weather.thunder", 1.0F, 0.8F);
    }

    private static void timeStop(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(20, 10, 20))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            target.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 120, 127));
            target.addPotionEffect(new PotionEffect(Potion.weakness.id, 120, 4));
            target.addPotionEffect(new PotionEffect(Potion.digSlowdown.id, 120, 4));
            target.attackEntityFrom(source(player), damage * 3.2F);
            world.spawnParticle(EnumParticleTypes.SPELL_INSTANT, true, target.posX, target.posY + 1, target.posZ, 20, 0.4, 0.8, 0.4, 0);
        }
        world.spawnParticle(EnumParticleTypes.ENCHANTMENT_TABLE, true, player.posX, player.posY + 1, player.posZ, 200, 6, 2, 6, 0.5);
        world.playSoundAtEntity(player, "random.orb", 1.0F, 0.3F);
        world.playSoundAtEntity(player, "portal.trigger", 0.6F, 2.0F);
    }

    private static void blackHole(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        Vec3 look = player.getLookVec();
        double x = player.posX + look.xCoord * 6, y = player.posY, z = player.posZ + look.zCoord * 6;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(20, 10, 20))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            if (!(target instanceof IBossDisplayData)) {
                target.setPositionAndUpdate(x, y, z);
            }
            target.attackEntityFrom(source(player), damage * 4);
        }
        world.spawnParticle(EnumParticleTypes.PORTAL, true, x, y + 1, z, 300, 1.5, 1.5, 1.5, 2.0);
        world.spawnParticle(EnumParticleTypes.SMOKE_LARGE, true, x, y + 1, z, 60, 0.6, 0.6, 0.6, 0.02);
        world.playSoundEffect(x, y, z, "mob.endermen.portal", 1.5F, 0.4F);
        world.playSoundEffect(x, y, z, "mob.wither.death", 0.6F, 1.8F);
    }

    private static void bigBang(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(30, 15, 30))) {
            if (target instanceof IMob && target.getHealth() > 0) {
                target.attackEntityFrom(source(player), damage * 6);
            }
        }
        player.setHealth(player.getMaxHealth());
        world.spawnParticle(EnumParticleTypes.EXPLOSION_HUGE, true, player.posX, player.posY + 1, player.posZ, 30, 10.0, 3.0, 10.0, 0.0);
        world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, player.posX, player.posY + 1, player.posZ, 300, 8, 4, 8, 0.5);
        world.playSoundAtEntity(player, "random.explode", 4.0F, 0.5F);
        world.playSoundAtEntity(player, "mob.enderdragon.growl", 1.0F, 0.6F);
    }

    private static void dragonBreath(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        Vec3 look = player.getLookVec();
        double eyeY = player.posY + player.getEyeHeight();
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(20, 20, 20))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            Vec3 to = new Vec3(target.posX - player.posX, target.posY + target.height / 2 - eyeY, target.posZ - player.posZ);
            double distance = to.lengthVector();
            if (distance <= 20 && to.dotProduct(look) >= distance * 0.8) {
                target.attackEntityFrom(source(player), damage * 6.5F);
                target.setFire(10);
                world.spawnParticle(EnumParticleTypes.FLAME, true, target.posX, target.posY + 1, target.posZ, 30, 0.4, 0.8, 0.4, 0.05);
            }
        }
        for (double d = 1.5; d < 20; d += 0.5) {
            double spread = d * 0.3;
            double x = player.posX + look.xCoord * d, y = eyeY - 0.3 + look.yCoord * d, z = player.posZ + look.zCoord * d;
            world.spawnParticle(EnumParticleTypes.FLAME, true, x, y, z, 6, spread, spread, spread, 0.02);
            world.spawnParticle(EnumParticleTypes.SPELL_WITCH, true, x, y, z, 4, spread, spread, spread, 0);
            world.spawnParticle(EnumParticleTypes.PORTAL, true, x, y, z, 4, spread, spread, spread, 0.3);
        }
        world.playSoundAtEntity(player, "mob.enderdragon.growl", 1.0F, 1.0F);
        world.playSoundAtEntity(player, "mob.ghast.fireball", 1.0F, 0.5F);
    }

    private static void soulStorm(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        Vec3 from = new Vec3(player.posX, player.posY + 1.2, player.posZ);
        int hits = 0;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(24, 12, 24))) {
            if (hits == 20 || !(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            hits++;
            Vec3 line = new Vec3(target.posX - from.xCoord, target.posY + target.height / 2 - from.yCoord, target.posZ - from.zCoord);
            double length = line.lengthVector();
            for (double d = 1; d < length; d += 0.6) {
                double f = d / length;
                world.spawnParticle(EnumParticleTypes.SPELL_MOB, true, from.xCoord + line.xCoord * f, from.yCoord + line.yCoord * f, from.zCoord + line.zCoord * f, 1, 0.0, 0.0, 0.0, 0.0);
            }
            world.spawnParticle(EnumParticleTypes.SMOKE_LARGE, true, target.posX, target.posY + 1, target.posZ, 15, 0.4, 0.8, 0.4, 0.02);
            target.attackEntityFrom(source(player), damage * 7);
            player.heal(3);
        }
        world.spawnParticle(EnumParticleTypes.HEART, true, player.posX, player.posY + 2, player.posZ, 10, 0.6, 0.4, 0.6, 0);
        world.playSoundAtEntity(player, "mob.wither.idle", 0.8F, 1.6F);
        world.playSoundAtEntity(player, "mob.ghast.moan", 0.8F, 0.6F);
    }

    private static void starburst(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        double starY = player.posY + 14;
        world.spawnParticle(EnumParticleTypes.EXPLOSION_HUGE, true, player.posX, starY, player.posZ, 6, 2.0, 1.0, 2.0, 0.0);
        world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, player.posX, starY, player.posZ, 300, 6, 3, 6, 0.4);
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(28, 14, 28))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, target.posX, target.posY + 3, target.posZ, 25, 0.2, 2.0, 0.2, 0.05);
            world.spawnParticle(EnumParticleTypes.CRIT_MAGIC, true, target.posX, target.posY + 1, target.posZ, 20, 0.4, 0.8, 0.4, 0.3);
            target.attackEntityFrom(source(player), damage * 7.5F);
        }
        world.playSoundEffect(player.posX, starY, player.posZ, "fireworks.largeBlast_far", 4.0F, 0.6F);
        world.playSoundEffect(player.posX, starY, player.posZ, "random.explode", 3.0F, 0.8F);
    }

    private static void plague(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(24, 12, 24))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            target.addPotionEffect(new PotionEffect(Potion.poison.id, 200, 3));
            target.addPotionEffect(new PotionEffect(Potion.wither.id, 200, 3));
            target.attackEntityFrom(source(player), damage * 8);
            world.spawnParticle(EnumParticleTypes.SPELL_MOB, true, target.posX, target.posY + 1, target.posZ, 30, 0.4, 0.8, 0.4, 0);
            world.spawnParticle(EnumParticleTypes.SLIME, true, target.posX, target.posY + 0.5, target.posZ, 15, 0.4, 0.4, 0.4, 0);
        }
        world.spawnParticle(EnumParticleTypes.SPELL_MOB_AMBIENT, true, player.posX, player.posY + 1, player.posZ, 250, 10.0, 2.0, 10.0, 0.0);
        world.playSoundAtEntity(player, "mob.wither.shoot", 1.0F, 0.5F);
        world.playSoundAtEntity(player, "mob.spider.say", 1.0F, 0.5F);
    }

    private static void solarFlare(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(32, 16, 32))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            for (double h = 0; h < 20; h += 0.5) {
                world.spawnParticle(EnumParticleTypes.FLAME, true, target.posX, target.posY + h, target.posZ, 2, 0.1, 0.1, 0.1, 0);
                world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, target.posX, target.posY + h, target.posZ, 1, 0.05, 0.05, 0.05, 0);
            }
            world.spawnParticle(EnumParticleTypes.LAVA, true, target.posX, target.posY, target.posZ, 10, 0.4, 0.2, 0.4, 0);
            target.attackEntityFrom(source(player), damage * 8.5F);
            target.setFire(12);
        }
        world.playSoundAtEntity(player, "fire.ignite", 1.5F, 0.5F);
        world.playSoundAtEntity(player, "mob.blaze.death", 1.0F, 0.6F);
    }

    private static void eclipse(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(32, 16, 32))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            target.addPotionEffect(new PotionEffect(Potion.blindness.id, 200, 0));
            target.attackEntityFrom(source(player), damage * 9);
            world.spawnParticle(EnumParticleTypes.SMOKE_LARGE, true, target.posX, target.posY + 1, target.posZ, 30, 0.5, 0.9, 0.5, 0.02);
            world.spawnParticle(EnumParticleTypes.SPELL_WITCH, true, target.posX, target.posY + 1, target.posZ, 15, 0.4, 0.8, 0.4, 0);
        }
        world.spawnParticle(EnumParticleTypes.SMOKE_LARGE, true, player.posX, player.posY + 1, player.posZ, 250, 12, 3, 12, 0.01);
        world.playSoundAtEntity(player, "mob.endermen.stare", 1.0F, 0.5F);
        world.playSoundAtEntity(player, "mob.wither.death", 0.5F, 0.6F);
    }

    private static void crystalStorm(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(32, 16, 32))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            for (int i = 0; i < 5; i++) {
                target.hurtResistantTime = 0;
                target.attackEntityFrom(source(player), damage * 2);
                world.spawnParticle(EnumParticleTypes.CRIT_MAGIC, true, target.posX, target.posY + 1, target.posZ, 12, 0.5, 0.8, 0.5, 0.4);
            }
            world.spawnParticle(EnumParticleTypes.SNOW_SHOVEL, true, target.posX, target.posY + 1, target.posZ, 20, 0.4, 0.8, 0.4, 0.1);
        }
        world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, player.posX, player.posY + 2, player.posZ, 150, 4, 2, 4, 0.6);
        world.playSoundAtEntity(player, "dig.glass", 1.5F, 0.8F);
        world.playSoundAtEntity(player, "random.glass", 1.5F, 0.6F);
    }

    private static void ascension(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        player.motionY = 1.6;
        player.velocityChanged = true;
        player.addPotionEffect(new PotionEffect(Potion.resistance.id, 200, 3));
        player.addPotionEffect(new PotionEffect(Potion.regeneration.id, 200, 2));
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(32, 16, 32))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, target.posX, target.posY + 4, target.posZ, 30, 0.2, 3.0, 0.2, 0.02);
            world.spawnParticle(EnumParticleTypes.SPELL_INSTANT, true, target.posX, target.posY + 1, target.posZ, 20, 0.4, 0.8, 0.4, 0);
            target.attackEntityFrom(source(player), damage * 10.5F);
        }
        world.spawnParticle(EnumParticleTypes.CLOUD, true, player.posX, player.posY, player.posZ, 80, 1.5, 0.3, 1.5, 0.1);
        world.spawnParticle(EnumParticleTypes.ENCHANTMENT_TABLE, true, player.posX, player.posY + 1, player.posZ, 150, 1, 3, 1, 1.0);
        world.playSoundAtEntity(player, "mob.enderdragon.wings", 1.5F, 0.8F);
        world.playSoundAtEntity(player, "random.levelup", 1.0F, 0.6F);
    }

    private static void chaosRift(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(36, 18, 36))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            switch (world.rand.nextInt(4)) {
                case 0:
                    world.spawnParticle(EnumParticleTypes.EXPLOSION_LARGE, true, target.posX, target.posY + 1, target.posZ, 3, 0.5, 0.5, 0.5, 0);
                    target.knockBack(player, 2, player.posX - target.posX, player.posZ - target.posZ);
                    break;
                case 1:
                    world.spawnParticle(EnumParticleTypes.FLAME, true, target.posX, target.posY + 0.5, target.posZ, 30, 0.4, 1.0, 0.4, 0.05);
                    target.setFire(10);
                    break;
                case 2:
                    world.spawnParticle(EnumParticleTypes.SNOW_SHOVEL, true, target.posX, target.posY + 1, target.posZ, 25, 0.4, 0.8, 0.4, 0.05);
                    target.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 160, 6));
                    break;
                default:
                    world.spawnParticle(EnumParticleTypes.CLOUD, true, target.posX, target.posY, target.posZ, 20, 0.4, 0.2, 0.4, 0.05);
                    if (!(target instanceof IBossDisplayData)) {
                        target.motionY = 1.4;
                        target.velocityChanged = true;
                    }
                    break;
            }
            world.spawnParticle(EnumParticleTypes.PORTAL, true, target.posX, target.posY + 1, target.posZ, 30, 0.4, 0.8, 0.4, 0.8);
            target.attackEntityFrom(source(player), damage * 11);
        }
        world.spawnParticle(EnumParticleTypes.PORTAL, true, player.posX, player.posY + 1, player.posZ, 300, 3, 2, 3, 2.0);
        world.spawnParticle(EnumParticleTypes.SPELL_WITCH, true, player.posX, player.posY + 1, player.posZ, 100, 3, 2, 3, 0.2);
        world.playSoundAtEntity(player, "mob.endermen.portal", 1.5F, 0.3F);
        world.playSoundAtEntity(player, "random.explode", 1.5F, 0.6F);
    }

    private static void realityBreak(EntityPlayerMP player, float damage) {
        WorldServer world = (WorldServer) player.worldObj;
        for (EntityLivingBase target : world.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(48, 24, 48))) {
            if (!(target instanceof IMob) || target.getHealth() <= 0) {
                continue;
            }
            player.mcServer.getConfigurationManager().sendToAllNear(target.posX, target.posY, target.posZ, 64, player.dimension,
                    new S2CPacketSpawnGlobalEntity(bolt(player, target)));
            world.spawnParticle(EnumParticleTypes.EXPLOSION_LARGE, true, target.posX, target.posY + 1, target.posZ, 2, 0.5, 0.5, 0.5, 0);
            world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, target.posX, target.posY + 1, target.posZ, 20, 0.4, 0.8, 0.4, 0.3);
            target.attackEntityFrom(source(player), damage * 12);
        }
        player.setHealth(player.getMaxHealth());
        player.addPotionEffect(new PotionEffect(Potion.damageBoost.id, 600, 2));
        player.addPotionEffect(new PotionEffect(Potion.resistance.id, 600, 2));
        player.addPotionEffect(new PotionEffect(Potion.moveSpeed.id, 600, 1));
        player.addPotionEffect(new PotionEffect(Potion.regeneration.id, 600, 2));
        player.addPotionEffect(new PotionEffect(Potion.absorption.id, 600, 3));
        world.spawnParticle(EnumParticleTypes.EXPLOSION_HUGE, true, player.posX, player.posY + 1, player.posZ, 50, 16.0, 5.0, 16.0, 0.0);
        world.spawnParticle(EnumParticleTypes.FIREWORKS_SPARK, true, player.posX, player.posY + 2, player.posZ, 600, 14, 6, 14, 0.6);
        world.spawnParticle(EnumParticleTypes.PORTAL, true, player.posX, player.posY + 1, player.posZ, 400, 8, 3, 8, 2.0);
        world.spawnParticle(EnumParticleTypes.SPELL_WITCH, true, player.posX, player.posY + 1, player.posZ, 200, 10, 4, 10, 0.3);
        world.playSoundAtEntity(player, "mob.enderdragon.growl", 4.0F, 0.5F);
        world.playSoundAtEntity(player, "random.explode", 4.0F, 0.4F);
        world.playSoundAtEntity(player, "ambient.weather.thunder", 4.0F, 0.6F);
    }
}
