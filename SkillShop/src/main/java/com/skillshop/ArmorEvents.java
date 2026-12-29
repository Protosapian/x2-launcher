package com.skillshop;

import java.awt.Color;
import com.skillshop.world.Rank;
import com.skillshop.world.Treasury;
import java.util.ArrayList;
import java.util.Collections;
import java.util.EnumSet;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.WeakHashMap;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.SharedMonsterAttributes;
import net.minecraft.entity.ai.attributes.AttributeModifier;
import net.minecraft.entity.ai.attributes.IAttributeInstance;
import net.minecraft.entity.effect.EntityLightningBolt;
import net.minecraft.entity.monster.IMob;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.network.play.server.S2CPacketSpawnGlobalEntity;
import net.minecraft.potion.Potion;
import net.minecraft.potion.PotionEffect;
import net.minecraft.server.MinecraftServer;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.DamageSource;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EntityDamageSource;
import net.minecraft.util.EnumParticleTypes;
import net.minecraft.world.WorldServer;
import net.minecraftforge.event.entity.living.LivingAttackEvent;
import net.minecraftforge.event.entity.living.LivingDeathEvent;
import net.minecraftforge.event.entity.living.LivingFallEvent;
import net.minecraftforge.event.entity.living.LivingHurtEvent;
import net.minecraftforge.event.entity.player.ItemTooltipEvent;
import net.minecraftforge.fml.common.eventhandler.EventPriority;
import net.minecraftforge.fml.common.eventhandler.SubscribeEvent;
import net.minecraftforge.fml.common.gameevent.TickEvent;

public class ArmorEvents {
    private static final UUID HEALTH = UUID.fromString("6c1fd9e2-51b5-4d0c-9d53-0f4a7be3c8a1");
    private static final UUID KNOCKBACK = UUID.fromString("a3b0c0de-7f57-4d5e-8f38-5a4c62d1e90b");
    private static final UUID TREASURY = UUID.fromString("b8f4e6c0-7a15-4f2d-8d3b-61c9e20f7a54");
    private static final UUID PET = UUID.fromString("5f0c7a92-1d64-4b3e-9c08-e2b7d4a6f135"), COLOSSUS = UUID.fromString("0d6e2f41-93b8-4c7a-b5e1-2a8f7c94d316");
    private static final int REVIVE_COOLDOWN = 20 * 120;
    private static final int REWIND_COOLDOWN = 20 * 90;
    private static final Set<Armor> FLIGHT = EnumSet.of(Armor.SKETCHBOUND, Armor.PRISMATIC, Armor.STORMLORD, Armor.CHRONOS, Armor.VOIDBORN, Armor.GENESIS,
            Armor.DRAGONSCALE, Armor.SPECTRE, Armor.COSMOS, Armor.VENOMWEAVE, Armor.SOLARIS, Armor.MOONWALKER, Armor.CRYSTALLINE, Armor.ETHER,
            Armor.CHAOSBRINGER, Armor.INFINITY, Armor.MOTHERLODE, Armor.EVERGREEN);
    private static final Set<Armor> IMMUNE = EnumSet.of(Armor.GENESIS, Armor.ETHER, Armor.CHAOSBRINGER, Armor.INFINITY);
    private static final Potion[] CHAOS_BUFFS = {Potion.moveSpeed, Potion.digSpeed, Potion.damageBoost, Potion.jump, Potion.regeneration,
            Potion.resistance, Potion.fireResistance, Potion.waterBreathing, Potion.nightVision, Potion.absorption, Potion.healthBoost};

    public static final String AURA = "skillshop_aura";

    static {
        FLIGHT.addAll(Armor.MYTHIC);
        IMMUNE.addAll(Armor.MYTHIC);
    }

    private final Set<EntityPlayer> flying = Collections.newSetFromMap(new WeakHashMap<EntityPlayer, Boolean>());
    private final Map<UUID, Integer> revivedAt = new HashMap<UUID, Integer>();
    private int ticks;

    @SubscribeEvent
    public void onServerTick(TickEvent.ServerTickEvent event) {
        if (event.phase != TickEvent.Phase.END || ++ticks % 10 != 0) {
            return;
        }
        for (EntityPlayerMP player : MinecraftServer.getServer().getConfigurationManager().getPlayerList()) {
            apply(player);
            Pet.tend(player);
        }
    }

    private void apply(EntityPlayerMP player) {
        Armor set = Armor.fullSet(player);
        modify(player.getEntityAttribute(SharedMonsterAttributes.maxHealth), HEALTH, Armor.stats(player).health, 0);
        modify(player.getEntityAttribute(SharedMonsterAttributes.maxHealth), COLOSSUS, set == Armor.TITAN ? 0.2 : 0, 2);
        modify(player.getEntityAttribute(SharedMonsterAttributes.maxHealth), PET, Pet.bonus(player, Pet.Boost.HEALTH) / 100, 2);
        modify(player.getEntityAttribute(SharedMonsterAttributes.maxHealth), TREASURY, Treasury.VIGOR.share(player), 2);
        modify(player.getEntityAttribute(SharedMonsterAttributes.movementSpeed), TREASURY, Treasury.STRIDE.share(player), 2);
        Rank.show(player);
        modify(player.getEntityAttribute(SharedMonsterAttributes.knockbackResistance), KNOCKBACK, set == Armor.BRASSGUARD || set == Armor.TITAN ? 1 : 0, 0);
        if (player.getHealth() > player.getMaxHealth()) {
            player.setHealth(player.getMaxHealth());
        }

        boolean fly = FLIGHT.contains(set);
        if (fly && !player.capabilities.allowFlying) {
            flying.add(player);
            player.capabilities.allowFlying = true;
            player.sendPlayerAbilities();
        } else if (!fly && flying.remove(player) && !player.capabilities.isCreativeMode && !player.isSpectator()) {
            player.capabilities.allowFlying = false;
            player.capabilities.isFlying = false;
            player.fallDistance = 0;
            player.sendPlayerAbilities();
        }

        if (set == null) {
            return;
        }
        switch (set) {
            case COBALT:
                effect(player, Potion.waterBreathing, 0);
                break;
            case JADE_WARDEN:
                if (ticks % 40 == 0) {
                    player.heal(1);
                }
                break;
            case GEOLOGIST:
                effect(player, Potion.digSpeed, 0);
                effect(player, Potion.nightVision, 0);
                break;
            case DEEPCORE:
                effect(player, Potion.nightVision, 0);
                break;
            case WORLDHEART:
                effect(player, Potion.moveSpeed, 1);
                effect(player, Potion.digSpeed, 1);
                break;
            case MOTHERLODE:
                effect(player, Potion.digSpeed, 1);
                break;
            case ORCHARDIST:
            case CROPKING:
                effect(player, Potion.moveSpeed, 1);
                break;
            case EVERGREEN:
                player.heal(2);
                break;
            case PRISMATIC:
                player.heal(2);
                break;
            case EMBERWEAVE:
                effect(player, Potion.fireResistance, 0);
                player.extinguish();
                break;
            case SUNFORGED:
                effect(player, Potion.moveSpeed, 1);
                effect(player, Potion.nightVision, 0);
                break;
            case STARGAZER:
                effect(player, Potion.jump, 2);
                break;
            case QUASAR:
                if (ticks % 200 == 0) {
                    pulse(player);
                }
                break;
            case SINGULARITY:
                if (ticks % 20 == 0) {
                    gravityWell(player);
                }
                break;
            case GODFORGE:
                effect(player, Potion.damageBoost, 1);
                effect(player, Potion.resistance, 1);
                effect(player, Potion.fireResistance, 0);
                player.extinguish();
                break;
            case HELLKNIGHT:
                effect(player, Potion.fireResistance, 0);
                player.extinguish();
                break;
            case STORMLORD:
                effect(player, Potion.moveSpeed, 2);
                break;
            case GENESIS:
                effect(player, Potion.regeneration, 1);
                if (player.getFoodStats().needFood()) {
                    player.getFoodStats().addStats(20, 20F);
                }
                break;
            case DRAGONSCALE:
                effect(player, Potion.fireResistance, 0);
                player.extinguish();
                break;
            case SPECTRE:
                effect(player, Potion.invisibility, 0);
                break;
            case COSMOS:
                if (ticks % 100 == 0) {
                    crush(player);
                }
                break;
            case VENOMWEAVE:
                player.removePotionEffect(Potion.poison.id);
                player.removePotionEffect(Potion.wither.id);
                if (ticks % 20 == 0) {
                    for (EntityLivingBase target : monsters(player, 10)) {
                        target.addPotionEffect(new PotionEffect(Potion.poison.id, 60, 2));
                        target.addPotionEffect(new PotionEffect(Potion.wither.id, 60, 1));
                    }
                }
                break;
            case SOLARIS:
                effect(player, Potion.damageBoost, 2);
                effect(player, Potion.regeneration, 1);
                if (ticks % 20 == 0) {
                    for (EntityLivingBase target : monsters(player, 8)) {
                        target.setFire(4);
                    }
                }
                break;
            case MOONWALKER:
                effect(player, Potion.moveSpeed, 2);
                effect(player, Potion.jump, 2);
                effect(player, Potion.nightVision, 0);
                break;
            case CRYSTALLINE:
                effect(player, Potion.resistance, 2);
                break;
            case ETHER:
                effect(player, Potion.regeneration, 1);
                break;
            case CHAOSBRINGER:
                if (ticks % 200 == 0) {
                    Potion buff = CHAOS_BUFFS[player.getRNG().nextInt(CHAOS_BUFFS.length)];
                    player.addPotionEffect(new PotionEffect(buff.id, 300, player.getRNG().nextInt(3)));
                }
                break;
            case SPOREPLATE:
            case THUNDERGUARD:
            case FROSTCROWN:
            case BONEWARDEN:
            case SERPENTSCALE:
            case HEARTBOUND:
            case SERAPHIM:
            case WORLDSHELL:
                if (ticks % 20 == 0) {
                    aura(player, set);
                }
            case INFINITY:
                effect(player, Potion.damageBoost, 4);
                effect(player, Potion.moveSpeed, 2);
                effect(player, Potion.digSpeed, 4);
                effect(player, Potion.regeneration, 2);
                effect(player, Potion.nightVision, 0);
                if (player.getFoodStats().needFood()) {
                    player.getFoodStats().addStats(20, 20F);
                }
                if (set == Armor.INFINITY) {
                    infinityAura(player);
                }
                break;
            default:
                break;
        }
    }

    private static void pulse(EntityPlayerMP player) {
        int hits = 0;
        for (EntityLivingBase target : player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(8, 8, 8))) {
            if (target instanceof IMob && target.getDistanceSqToEntity(player) <= 64 && target.attackEntityFrom(DamageSource.causePlayerDamage(player), 12)) {
                target.knockBack(player, 1.5F, player.posX - target.posX, player.posZ - target.posZ);
                hits++;
            }
        }
        if (hits > 0) {
            ((WorldServer) player.worldObj).spawnParticle(EnumParticleTypes.EXPLOSION_HUGE, player.posX, player.posY + 1, player.posZ, 1, 0, 0, 0, 0.0);
            player.worldObj.playSoundAtEntity(player, "random.explode", 1.0F, 1.4F);
        }
    }

    private static void gravityWell(EntityPlayerMP player) {
        for (EntityLivingBase target : player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(10, 10, 10))) {
            double dx = player.posX - target.posX;
            double dz = player.posZ - target.posZ;
            double distance = Math.sqrt(dx * dx + dz * dz);
            if (target instanceof IMob && distance > 2 && target.getDistanceSqToEntity(player) <= 100) {
                target.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 30, 1));
                target.addVelocity(dx / distance * 0.3, 0, dz / distance * 0.3);
            }
        }
    }

    private static List<EntityLivingBase> monsters(EntityPlayerMP player, double radius) {
        List<EntityLivingBase> found = new ArrayList<EntityLivingBase>();
        for (EntityLivingBase target : player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, player.getEntityBoundingBox().expand(radius, radius, radius))) {
            if (target instanceof IMob && target.getDistanceSqToEntity(player) <= radius * radius) {
                found.add(target);
            }
        }
        return found;
    }

    private static void crush(EntityPlayerMP player) {
        List<EntityLivingBase> targets = monsters(player, 12);
        for (EntityLivingBase target : targets) {
            double dx = player.posX - target.posX;
            double dz = player.posZ - target.posZ;
            double distance = Math.max(1, Math.sqrt(dx * dx + dz * dz));
            target.addVelocity(dx / distance * 1.2, 0.3, dz / distance * 1.2);
            target.attackEntityFrom(DamageSource.causePlayerDamage(player), 30);
        }
        if (!targets.isEmpty()) {
            ((WorldServer) player.worldObj).spawnParticle(EnumParticleTypes.PORTAL, player.posX, player.posY + 1, player.posZ, 120, 3, 1, 3, 1.0);
            player.worldObj.playSoundAtEntity(player, "mob.endermen.portal", 1.0F, 0.5F);
        }
    }

    private static void aura(EntityPlayerMP player, Armor set) {
        WorldServer world = (WorldServer) player.worldObj;
        EnumParticleTypes[] looks = {EnumParticleTypes.VILLAGER_HAPPY, EnumParticleTypes.FIREWORKS_SPARK, EnumParticleTypes.SNOW_SHOVEL, EnumParticleTypes.SMOKE_NORMAL,
            EnumParticleTypes.SLIME, EnumParticleTypes.REDSTONE, EnumParticleTypes.FLAME, EnumParticleTypes.PORTAL};
        EnumParticleTypes look = looks[set.ordinal() - Armor.SPOREPLATE.ordinal()];
        for (int i = 0; i < 16; i++) {
            double angle = Math.PI * 2 * i / 16;
            world.spawnParticle(look, player.posX + Math.cos(angle) * 1.6, player.posY + 0.2, player.posZ + Math.sin(angle) * 1.6, 1, 0.05, 0.05, 0.05, 0.0);
        }
        for (EntityLivingBase target : monsters(player, 10)) {
            double x = target.motionX, y = target.motionY, z = target.motionZ;
            // The aura must neither push monsters away nor use up the moment in which a real hit counts.
            target.hurtResistantTime = 0;
            target.attackEntityFrom(new EntityDamageSource(AURA, player).setDamageBypassesArmor(), 1);
            target.hurtResistantTime = 0;
            target.motionX = x;
            target.motionY = y;
            target.motionZ = z;
            world.spawnParticle(look, target.posX, target.posY + target.height / 2, target.posZ, 8, 0.3, 0.5, 0.3, 0.02);
        }
    }

    private void infinityAura(EntityPlayerMP player) {
        WorldServer world = (WorldServer) player.worldObj;
        for (int i = 0; i < 16; i++) {
            double angle = Math.PI * 2 * i / 16 + ticks * 0.05;
            // A count of 0 makes the client read the offsets as the dust colour.
            int rgb = Color.HSBtoRGB(i / 16F + ticks * 0.01F, 1, 1);
            world.spawnParticle(EnumParticleTypes.REDSTONE, player.posX + Math.cos(angle) * 1.5, player.posY + 1 + Math.sin(angle * 2) * 0.5,
                    player.posZ + Math.sin(angle) * 1.5, 0, Math.max(0.01, (rgb >> 16 & 255) / 255.0), (rgb >> 8 & 255) / 255.0, (rgb & 255) / 255.0, 1.0);
        }
        if (ticks % 20 != 0) {
            return;
        }
        for (EntityLivingBase target : monsters(player, 12)) {
            if (target.attackEntityFrom(DamageSource.causePlayerDamage(player), 200)) {
                world.spawnParticle(EnumParticleTypes.SPELL_WITCH, target.posX, target.posY + target.height / 2, target.posZ, 20, 0.3, 0.5, 0.3, 0.1);
            }
        }
    }

    private static void modify(IAttributeInstance attribute, UUID id, double amount, int operation) {
        AttributeModifier current = attribute.getModifier(id);
        if (current != null && current.getAmount() == amount || current == null && amount == 0) {
            return;
        }
        if (current != null) {
            attribute.removeModifier(current);
        }
        if (amount != 0) {
            attribute.applyModifier(new AttributeModifier(id, "Skill Shop armor", amount, operation).setSaved(false));
        }
    }

    private static void effect(EntityPlayerMP player, Potion potion, int amplifier) {
        // Night vision flickers under 10 seconds, so effects are topped up well before that.
        PotionEffect active = player.getActivePotionEffect(potion);
        if (active == null || active.getAmplifier() <= amplifier && active.getDuration() < 220) {
            player.addPotionEffect(new PotionEffect(potion.id, 260, amplifier, true, false));
        }
    }

    @SubscribeEvent(priority = EventPriority.HIGH)
    public void onAttack(LivingAttackEvent event) {
        if (event.entityLiving instanceof EntityPlayerMP && event.source != DamageSource.outOfWorld
                && IMMUNE.contains(Armor.fullSet((EntityPlayer) event.entityLiving))) {
            event.setCanceled(true);
        }
    }

    @SubscribeEvent(priority = EventPriority.LOW)
    public void onHurt(LivingHurtEvent event) {
        Armor set = event.entityLiving instanceof EntityPlayerMP ? Armor.fullSet((EntityPlayer) event.entityLiving) : null;
        // Rolled here because Forge posts LivingAttackEvent more than once per hit on a player.
        if (event.source.getEntity() != null && (set == Armor.CORRUPTED && event.entityLiving.getRNG().nextInt(4) == 0
                || set == Armor.VOIDBORN && event.entityLiving.getRNG().nextInt(5) < 2
                || set == Armor.SPECTRE && event.entityLiving.getRNG().nextInt(2) == 0
                || set == Armor.MOONWALKER && event.entityLiving.getRNG().nextInt(20) < 9)) {
            event.setCanceled(true);
            event.entityLiving.worldObj.playSoundAtEntity(event.entityLiving, "mob.endermen.portal", 0.4F, 2.0F);
            return;
        }
        if (event.source.getEntity() instanceof EntityLivingBase && event.source.getEntity() != event.entityLiving) {
            EntityLivingBase attacker = (EntityLivingBase) event.source.getEntity();
            if (set == Armor.GLACIAL) {
                attacker.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 80, 4));
            } else if (set == Armor.HELLKNIGHT) {
                attacker.setFire(5);
            } else if (set == Armor.DRAGONSCALE) {
                attacker.setFire(5);
                attacker.attackEntityFrom(DamageSource.causePlayerDamage((EntityPlayer) event.entityLiving), 15);
            } else if (set == Armor.CRYSTALLINE && (event.source.damageType.equals("mob") || event.source.damageType.equals("player"))) {
                attacker.attackEntityFrom(DamageSource.causeThornsDamage(event.entityLiving), event.ammount / 2);
            } else if (set == Armor.STORMLORD) {
                EntityPlayerMP player = (EntityPlayerMP) event.entityLiving;
                // Built below the world so its constructor finds no loaded area to set fire in.
                EntityLightningBolt bolt = new EntityLightningBolt(player.worldObj, attacker.posX, -64, attacker.posZ);
                bolt.setPosition(attacker.posX, attacker.posY, attacker.posZ);
                player.mcServer.getConfigurationManager().sendToAllNear(attacker.posX, attacker.posY, attacker.posZ, 64, player.dimension,
                        new S2CPacketSpawnGlobalEntity(bolt));
                attacker.attackEntityFrom(DamageSource.causePlayerDamage(player), 10);
            }
        }
        if (event.entityLiving instanceof EntityPlayerMP && !event.source.isDamageAbsolute() && !event.source.isUnblockable()) {
            event.ammount *= 100F / (100 + Armor.stats((EntityPlayer) event.entityLiving).defense) * (1 - Pet.bonus((EntityPlayer) event.entityLiving, Pet.Boost.TOUGHNESS) / 100) * (1 - Treasury.PLATING.share((EntityPlayer) event.entityLiving));
        }
        if (event.source.getEntity() instanceof EntityPlayerMP && !(event.entityLiving instanceof EntityPlayer)) {
            EntityPlayer player = (EntityPlayer) event.source.getEntity();
            event.ammount *= (1 + Armor.stats(player).strength / 100F) * (1 + Pet.bonus(player, Pet.Boost.DAMAGE) / 100) * (1 + Pet.strike(player)) * (1 + Treasury.MIGHT.share(player));
            if (Armor.fullSet(player) == Armor.CRIMSON_VANGUARD && player.getHealth() < player.getMaxHealth() / 2) {
                event.ammount *= 1.25F;
            }
            // Explosion-flagged so the blast's own damage can't chain into more blasts.
            if (Armor.fullSet(player) == Armor.CHAOSBRINGER && event.entityLiving instanceof IMob && !event.source.isExplosion()
                    && event.source.getSourceOfDamage() == player && player.getRNG().nextInt(4) == 0) {
                EntityLivingBase hit = event.entityLiving;
                ((WorldServer) player.worldObj).spawnParticle(EnumParticleTypes.EXPLOSION_LARGE, hit.posX, hit.posY + 1, hit.posZ, 3, 0.5, 0.5, 0.5, 0.0);
                player.worldObj.playSoundEffect(hit.posX, hit.posY, hit.posZ, "random.explode", 1.0F, 1.0F);
                for (EntityLivingBase target : player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, hit.getEntityBoundingBox().expand(4, 4, 4))) {
                    if (target != hit && target instanceof IMob && target.getDistanceSqToEntity(hit) <= 16) {
                        target.attackEntityFrom(DamageSource.causePlayerDamage(player).setExplosion(), 40);
                    }
                }
            }
        }
    }

    @SubscribeEvent
    public void onFall(LivingFallEvent event) {
        if (event.entityLiving instanceof EntityPlayer) {
            Armor set = Armor.fullSet((EntityPlayer) event.entityLiving);
            if (set == Armor.STARGAZER || FLIGHT.contains(set)) {
                event.setCanceled(true);
            }
        }
    }

    @SubscribeEvent(priority = EventPriority.HIGHEST)
    public void onDeath(LivingDeathEvent event) {
        if (!(event.entityLiving instanceof EntityPlayerMP) || event.source.canHarmInCreative()) {
            return;
        }
        EntityPlayerMP player = (EntityPlayerMP) event.entityLiving;
        Armor set = Armor.fullSet(player);
        Integer last = revivedAt.get(player.getUniqueID());
        int now = MinecraftServer.getServer().getTickCounter();
        int cooldown = set == Armor.CHRONOS ? REWIND_COOLDOWN : REVIVE_COOLDOWN;
        // The map outlives a singleplayer world, so a tick counter that went backwards means a new server.
        if (set != Armor.DREADFLESH && set != Armor.CHRONOS || last != null && now >= last && now - last < cooldown) {
            return;
        }
        revivedAt.put(player.getUniqueID(), now);
        event.setCanceled(true);
        if (set == Armor.CHRONOS) {
            player.setHealth(player.getMaxHealth());
            player.extinguish();
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.YELLOW + "" + EnumChatFormatting.BOLD + "Time rewinds."));
            player.worldObj.playSoundAtEntity(player, "mob.endermen.portal", 1.0F, 0.5F);
            return;
        }
        player.setHealth(player.getMaxHealth() / 2);
        player.addPotionEffect(new PotionEffect(Potion.resistance.id, 60, 4));
        player.addChatMessage(new ChatComponentText(EnumChatFormatting.DARK_RED + "" + EnumChatFormatting.BOLD + "Your flesh refuses to die."));
        player.worldObj.playSoundAtEntity(player, "mob.wither.hurt", 1.0F, 0.6F);
    }

    @SubscribeEvent
    public void onTooltip(ItemTooltipEvent event) {
        if (event.itemStack.getItem() instanceof ArmorPiece) {
            ArmorPiece item = (ArmorPiece) event.itemStack.getItem();
            Events.replaceTooltip(event, item.set.rarity, item.set.lore(item.armorType), true);
        }
    }
}
