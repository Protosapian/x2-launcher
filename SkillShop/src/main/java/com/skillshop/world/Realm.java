package com.skillshop.world;

import com.skillshop.Armor;
import com.skillshop.Gear;
import com.skillshop.Pet;
import com.skillshop.SkillData;
import com.skillshop.SkillShop;
import com.skillshop.Weapon;
import com.skillshop.WeaponType;
import com.skillshop.net.RealmMessage;
import com.skillshop.net.ShowMessage;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import net.minecraft.entity.Entity;
import net.minecraft.entity.EntityLiving;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.effect.EntityLightningBolt;
import net.minecraft.network.play.server.S2CPacketSpawnGlobalEntity;
import net.minecraft.entity.item.EntityItem;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.entity.projectile.EntitySmallFireball;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.potion.Potion;
import net.minecraft.potion.PotionEffect;
import net.minecraft.util.BlockPos;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.DamageSource;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumParticleTypes;
import net.minecraft.world.World;
import net.minecraft.world.WorldServer;

/** Everything that runs on a schedule in the map world: mobs, bosses, merchants, zones and quests. */
public final class Realm {
    private static final String FINISHED = "FINISHED_2_7", FINISHED_BEFORE_2_7 = "FINISHED";
    private static final int SPAWN_RANGE = 44, DESPAWN_RANGE = 72, RESPAWN_TICKS = 160, BOSS_RESPAWN_TICKS = 1200;

    private static final class Spot {
        EntityLiving mob;
        long readyAt;
    }

    private static final Map<BlockPos, Spot> SPOTS = new HashMap<BlockPos, Spot>();
    private static final Map<Npc, Entity> NPCS = new HashMap<Npc, Entity>();
    private static final Set<EntityPlayerMP> UNSENT = new HashSet<EntityPlayerMP>();
    static boolean spawning;

    private Realm() {}

    public static void reset() {
        SPOTS.clear();
        NPCS.clear();
    }

    static void tick(WorldServer world) {
        Regrowth.get(world).tick(world);
        long time = world.getTotalWorldTime();
        if (time % 10 == 0) {
            for (Mob mob : Mob.ALL) {
                List<BlockPos> spots = MapData.spots(mob.area);
                if (mob.isBoss()) {
                    tend(world, mob, MapData.spots("BOSS_" + mob.name()).get(0), time, 40, BOSS_RESPAWN_TICKS);
                    continue;
                }
                int share = 0, turn = 0;
                for (Mob other : Mob.ALL) {
                    if (other.area.equals(mob.area) && !other.isBoss()) {
                        turn = other == mob ? share : turn;
                        share++;
                    }
                }
                for (int i = turn; i < spots.size(); i += share) {
                    tend(world, mob, spots.get(i), time, SPAWN_RANGE, RESPAWN_TICKS);
                }
            }
            for (Npc npc : Npc.values()) {
                tendNpc(world, npc);
            }
            for (EntityPlayer player : world.playerEntities) {
                visit((EntityPlayerMP) player);
            }
        }
        if (time % 60 == 0) {
            for (Spot spot : SPOTS.values()) {
                if (spot.mob != null && spot.mob.isEntityAlive() && Mob.of(spot.mob).isBoss()) {
                    bossMove(world, spot.mob, Mob.of(spot.mob));
                }
            }
        }
        // Random ticks are off so the map never changes on its own; this keeps crops growing on the home isle.
        if (world.isBlockLoaded(new BlockPos(Zone.HOME.x, 80, Zone.HOME.z))) {
            for (int i = 0; i < 40; i++) {
                BlockPos pos = new BlockPos(Zone.HOME.x + world.rand.nextInt(61) - 30, 72 + world.rand.nextInt(20), Zone.HOME.z + world.rand.nextInt(61) - 30);
                if (world.isBlockLoaded(pos) && world.getBlockState(pos).getBlock().getTickRandomly()) {
                    world.getBlockState(pos).getBlock().randomTick(world, pos, world.getBlockState(pos), world.rand);
                }
            }
        }
    }

    private static void tend(WorldServer world, Mob type, BlockPos pos, long time, int range, int respawn) {
        Spot spot = SPOTS.get(pos);
        EntityPlayer near = world.getClosestPlayer(pos.getX(), pos.getY(), pos.getZ(), spot != null && spot.mob != null ? DESPAWN_RANGE : range);
        if (spot == null) {
            if (near == null) {
                return;
            }
            SPOTS.put(pos, spot = new Spot());
        }
        if (spot.mob != null) {
            if (!spot.mob.isEntityAlive()) {
                spot.mob = null;
                spot.readyAt = time + respawn;
            } else if (near == null) {
                spot.mob.setDead();
                spot.mob = null;
            } else if (spot.mob.getDistanceSq(pos) > (type.isBoss() ? 40 * 40 : 32 * 32) || spot.mob.posY < pos.getY() - 24) {
                spot.mob.setAttackTarget(null);
                spot.mob.setPositionAndUpdate(pos.getX() + 0.5, pos.getY(), pos.getZ() + 0.5);
            }
        } else if (near != null && time >= spot.readyAt && (type.isBoss() || near.getDistanceSq(pos) > 36) && !near.isSpectator()) {
            spot.mob = spawn(world, type, pos);
        }
    }

    public static EntityLiving spawn(World world, Mob type, BlockPos pos) {
        spawning = true;
        try {
            return type.spawn(world, pos);
        } finally {
            spawning = false;
        }
    }

    private static void tendNpc(WorldServer world, Npc npc) {
        BlockPos pos = MapData.spots("NPC_" + npc.name()).get(0);
        Entity entity = NPCS.get(npc);
        boolean near = world.getClosestPlayer(pos.getX(), pos.getY(), pos.getZ(), 64) != null;
        if (entity != null && (entity.isDead || !near)) {
            entity.setDead();
            NPCS.remove(npc);
        } else if (entity == null && near) {
            NpcEntity villager = new NpcEntity(world);
            villager.setup(npc);
            villager.setLocationAndAngles(pos.getX() + 0.5, pos.getY(), pos.getZ() + 0.5, 0, 0);
            spawning = true;
            world.spawnEntityInWorld(villager);
            spawning = false;
            NPCS.put(npc, villager);
        }
    }

    private static void bossMove(WorldServer world, EntityLiving boss, Mob type) {
        EntityPlayer target = world.getClosestPlayerToEntity(boss, 24);
        if (target == null || target.capabilities.disableDamage) {
            if (target == null && boss.getHealth() < boss.getMaxHealth()) {
                boss.heal(boss.getMaxHealth() / 20);
                type.label(boss);
            }
            return;
        }
        boss.setAttackTarget(target);
        boolean enraged = boss.getHealth() < boss.getMaxHealth() / 2;
        int move = world.rand.nextInt(3);
        if (move == 0) {
            double dx = target.posX - boss.posX, dz = target.posZ - boss.posZ, length = Math.max(1, Math.hypot(dx, dz));
            boss.addVelocity(dx / length * 1.3, 0.5, dz / length * 1.3);
            world.playSoundAtEntity(boss, "mob.enderdragon.growl", 0.6F, 1.4F);
            return;
        }
        if (move == 1) {
            slam(world, boss, type, enraged ? 8 : 6);
            return;
        }
        switch (type) {
            case MORVANE:
                summon(world, boss, Mob.ZOMBIE, enraged ? 4 : 2);
                break;
            case BROOD:
                target.addPotionEffect(new PotionEffect(Potion.poison.id, 80, enraged ? 1 : 0));
                target.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 60, 2));
                summon(world, boss, Mob.CRAWLER, enraged ? 3 : 1);
                break;
            case CINDER_KING:
                for (int i = 0; i < (enraged ? 16 : 10); i++) {
                    double angle = Math.PI * 2 * i / (enraged ? 16 : 10);
                    EntitySmallFireball ball = new EntitySmallFireball(world, boss, Math.cos(angle), 0, Math.sin(angle));
                    ball.setPosition(boss.posX + Math.cos(angle), boss.posY + 1, boss.posZ + Math.sin(angle));
                    world.spawnEntityInWorld(ball);
                }
                world.playSoundAtEntity(boss, "mob.ghast.fireball", 1, 0.7F);
                break;
            case HAG:
                target.addPotionEffect(new PotionEffect(Potion.poison.id, 100, enraged ? 2 : 1));
                target.addPotionEffect(new PotionEffect(Potion.confusion.id, 100, 0));
                summon(world, boss, Mob.LURKER, enraged ? 3 : 2);
                break;
            case KHAMET:
                target.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 80, enraged ? 3 : 1));
                target.addPotionEffect(new PotionEffect(Potion.weakness.id, 80, 1));
                summon(world, boss, Mob.SCARAB, enraged ? 5 : 3);
                break;
            case MATRIARCH:
            case MYCELIA:
            case ITZAMAR:
                target.addPotionEffect(new PotionEffect(Potion.poison.id, 100, enraged ? 2 : 1));
                target.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 60, 1));
                summon(world, boss, type.minion(), enraged ? 4 : 2);
                break;
            case OVERSEER:
            case SERAPHEL:
                for (int i = 0; i < (enraged ? 20 : 12); i++) {
                    double angle = Math.PI * 2 * i / (enraged ? 20 : 12);
                    EntitySmallFireball ball = new EntitySmallFireball(world, boss, Math.cos(angle), 0, Math.sin(angle));
                    ball.setPosition(boss.posX + Math.cos(angle), boss.posY + 1, boss.posZ + Math.sin(angle));
                    world.spawnEntityInWorld(ball);
                }
                world.playSoundAtEntity(boss, "mob.ghast.fireball", 1, 0.7F);
                summon(world, boss, type.minion(), enraged ? 3 : 1);
                break;
            case VOLTARIS:
                EntityLightningBolt bolt = new EntityLightningBolt(world, target.posX, -64, target.posZ);
                bolt.setPosition(target.posX, target.posY, target.posZ);
                ((EntityPlayerMP) target).mcServer.getConfigurationManager().sendToAllNear(target.posX, target.posY, target.posZ, 64, target.dimension, new S2CPacketSpawnGlobalEntity(bolt));
                target.attackEntityFrom(DamageSource.causeMobDamage(boss), type.damage * (enraged ? 1.5F : 1));
                summon(world, boss, type.minion(), enraged ? 3 : 1);
                break;
            case ISOLDE:
                target.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 60, enraged ? 5 : 3));
                target.addPotionEffect(new PotionEffect(Potion.weakness.id, 80, 1));
                world.spawnParticle(EnumParticleTypes.SNOW_SHOVEL, target.posX, target.posY + 1, target.posZ, 120, 1, 1, 1, 0.1);
                world.playSoundAtEntity(target, "dig.glass", 1, 0.6F);
                summon(world, boss, type.minion(), enraged ? 3 : 1);
                break;
            case COLOSSUS:
                slam(world, boss, type, enraged ? 14 : 11);
                summon(world, boss, type.minion(), enraged ? 3 : 1);
                break;
            case HEARTKEEPER:
                target.addPotionEffect(new PotionEffect(Potion.wither.id, 80, enraged ? 2 : 1));
                boss.heal(boss.getMaxHealth() / 40);
                type.label(boss);
                summon(world, boss, type.minion(), enraged ? 4 : 2);
                break;
            case ULGOROTH:
                double pullX = boss.posX - target.posX, pullZ = boss.posZ - target.posZ, reach = Math.max(1, Math.hypot(pullX, pullZ));
                target.addVelocity(pullX / reach * 1.6, 0.35, pullZ / reach * 1.6);
                target.velocityChanged = true;
                target.addPotionEffect(new PotionEffect(Potion.wither.id, 80, enraged ? 2 : 1));
                target.addPotionEffect(new PotionEffect(Potion.blindness.id, 40, 0));
                world.playSoundAtEntity(boss, "mob.wither.spawn", 0.7F, 0.6F);
                summon(world, boss, type.minion(), enraged ? 5 : 3);
                break;
            case ASTRAEON:
                for (int i = 0; i < (enraged ? 24 : 14); i++) {
                    EntitySmallFireball meteor = new EntitySmallFireball(world, boss, 0, -1, 0);
                    meteor.setPosition(target.posX + world.rand.nextGaussian() * 3, target.posY + 12 + world.rand.nextInt(10), target.posZ + world.rand.nextGaussian() * 3);
                    world.spawnEntityInWorld(meteor);
                }
                world.playSoundAtEntity(boss, "fireworks.launch", 1, 0.5F);
                if (enraged) {
                    summon(world, boss, Mob.METEOR, 2);
                }
                break;
            default:
                world.spawnParticle(EnumParticleTypes.PORTAL, boss.posX, boss.posY + 1, boss.posZ, 80, 0.5, 1, 0.5, 0.5);
                boss.setPositionAndUpdate(target.posX - target.getLookVec().xCoord * 2, target.posY, target.posZ - target.getLookVec().zCoord * 2);
                world.playSoundAtEntity(boss, "mob.endermen.portal", 1, 0.6F);
                target.addPotionEffect(new PotionEffect(Potion.blindness.id, 40, 0));
                if (enraged) {
                    summon(world, boss, type.minion() == null ? Mob.RIFT : type.minion(), 2);
                }
        }
    }

    private static void slam(WorldServer world, EntityLiving boss, Mob type, int radius) {
        for (int i = 0; i < 40; i++) {
            double angle = Math.PI * 2 * i / 40;
            world.spawnParticle(EnumParticleTypes.EXPLOSION_NORMAL, boss.posX + Math.cos(angle) * radius, boss.posY + 0.2, boss.posZ + Math.sin(angle) * radius, 2, 0.1, 0.1, 0.1, 0.02);
        }
        world.playSoundAtEntity(boss, "random.explode", 0.8F, 0.7F);
        for (EntityPlayer player : world.playerEntities) {
            if (player.getDistanceSqToEntity(boss) < radius * radius && player.onGround && player.attackEntityFrom(DamageSource.causeMobDamage(boss), type.damage)) {
                player.motionY += 0.6;
                player.velocityChanged = true;
            }
        }
    }

    private static void summon(WorldServer world, EntityLiving boss, Mob type, int count) {
        if (world.getEntitiesWithinAABB(type.type, boss.getEntityBoundingBox().expand(16, 8, 16)).size() > 6) {
            return;
        }
        for (int i = 0; i < count; i++) {
            BlockPos pos = new BlockPos(boss.posX + world.rand.nextInt(7) - 3, boss.posY, boss.posZ + world.rand.nextInt(7) - 3);
            if (world.isAirBlock(pos) && world.isAirBlock(pos.up())) {
                EntityLiving minion = spawn(world, type, pos);
                minion.setAttackTarget(boss.getAttackTarget());
                world.spawnParticle(EnumParticleTypes.SMOKE_LARGE, pos.getX() + 0.5, pos.getY() + 0.5, pos.getZ() + 0.5, 15, 0.3, 0.5, 0.3, 0.02);
            }
        }
    }

    static void begin(EntityPlayerMP player) {
        // No bridge leads to the Home Isle, so fast travel there is open from the start.
        data(player).setLong("zones_seen", 1L << Zone.HOME.ordinal());
        warp(player, Zone.HUB);
        give(player, Gear.SQUIRES_SWORD.stack());
        give(player, Gear.ROOKIE_PICKAXE.stack());
        give(player, Gear.SPLITTER.stack());
    }

    static NBTTagCompound data(EntityPlayer player) {
        return SkillData.tag(player);
    }

    private static void visit(EntityPlayerMP player) {
        Zone zone = Zone.at(player.getPosition());
        NBTTagCompound data = data(player);
        long seen = data.getLong("zones_seen");
        if (zone != Zone.SKY && (seen & 1L << zone.ordinal()) == 0) {
            data.setLong("zones_seen", seen | 1L << zone.ordinal());
            if (zone != Zone.HUB) {
                int coins = 50 + zone.level * 40;
                SkillData.addCoins(player, coins);
                player.addChatMessage(new ChatComponentText(EnumChatFormatting.GOLD + "" + EnumChatFormatting.BOLD + "NEW AREA " + zone.chat + zone.title
                        + EnumChatFormatting.GOLD + " +" + coins + " coins" + (zone.warp() == null ? "" : EnumChatFormatting.GRAY + " Fast travel unlocked, press M.")));
            }
            sync(player);
        }
        if (data.getBoolean("sandbox") != SkillData.sandboxAllowed(player)) {
            sync(player);
        }
        Quest quest = quest(player);
        if (quest != null && quest.zone == zone) {
            progress(player, 1);
        }
        if (player.posY < -8) {
            warp(player, zone == Zone.SKY || zone.warp() == null ? Zone.HUB : zone);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.GRAY + "You fell off the edge."));
        }
    }

    public static Quest quest(EntityPlayer player) {
        return quest(data(player));
    }

    static Quest quest(NBTTagCompound data) {
        String name = data.getString("quest_name");
        int old = data.getInteger("quest");
        return name.equals(FINISHED) ? null : name.equals(FINISHED_BEFORE_2_7) ? Quest.FIRST_IN_2_7 : !name.isEmpty() ? Quest.valueOf(name) : old < Quest.BEFORE_2_0_1.length ? Quest.BEFORE_2_0_1[old] : null;
    }

    static Job job(EntityPlayer player) {
        String name = data(player).getString("job");
        if (name.isEmpty()) {
            name = Job.pick(player, null).name();
            data(player).setString("job", name);
        }
        return Job.valueOf(name);
    }

    /** Counts kills or broken blocks towards the quest and the side job. */
    public static void count(EntityPlayerMP player, Mob mob, String block, int amount) {
        Quest quest = quest(player);
        if (quest != null && (mob != null && quest.mob == mob || block != null && block.equals(quest.block))) {
            progress(player, amount);
        }
        Job job = job(player);
        if (mob != null && job.mob == mob || block != null && block.equals(job.block)) {
            NBTTagCompound data = data(player);
            int now = data.getInteger("job_progress") + amount;
            data.setInteger("job_progress", now);
            if (now >= job.goal) {
                data.setString("job", Job.pick(player, job).name());
                data.setInteger("job_progress", 0);
                long paid = Math.round(job.coins * (1 + Treasury.CONTACTS.share(player) + Rank.bonus(player)));
                SkillData.addCoins(player, paid);
                player.addChatMessage(new ChatComponentText(EnumChatFormatting.AQUA + "" + EnumChatFormatting.BOLD + "SIDE JOB DONE " + EnumChatFormatting.WHITE + job.text
                        + EnumChatFormatting.GOLD + String.format(" +%,d coins", paid)));
                player.worldObj.playSoundAtEntity(player, "random.levelup", 1, 1.6F);
            }
            sync(player);
        }
    }

    static void progress(EntityPlayerMP player, int amount) {
        Quest quest = quest(player);
        NBTTagCompound data = data(player);
        int now = data.getInteger("quest_progress") + amount;
        data.setInteger("quest_progress", now);
        if (now >= quest.goal) {
            data.setString("quest_name", quest.ordinal() + 1 < Quest.ALL.length ? Quest.ALL[quest.ordinal() + 1].name() : FINISHED);
            data.setInteger("quest_progress", 0);
            long paid = Math.round(quest.coins * (1 + Treasury.CONTACTS.share(player) + Rank.bonus(player)));
            SkillData.addCoins(player, paid);
            Quest next = quest(player);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.GREEN + "" + EnumChatFormatting.BOLD + "QUEST COMPLETE " + EnumChatFormatting.WHITE + quest.text
                    + EnumChatFormatting.GOLD + String.format(" +%,d coins", paid)));
            player.addChatMessage(new ChatComponentText(next == null ? EnumChatFormatting.LIGHT_PURPLE + "You have finished every quest."
                    : EnumChatFormatting.YELLOW + "Next: " + EnumChatFormatting.WHITE + next.text));
            player.worldObj.playSoundAtEntity(player, "random.levelup", 1, 1.2F);
        }
        sync(player);
    }

    static void killed(EntityPlayerMP player, EntityLivingBase victim, Mob mob) {
        int coins = Math.max(1, Math.round(mob.coins * (0.85F + player.getRNG().nextFloat() * 0.3F) * (float) (1 + Pet.bonus(player, Pet.Boost.KILL_COINS) / 100 + Treasury.BOUNTY.share(player) + Rank.bonus(player))));
        SkillData.addCoins(player, coins);
        count(player, mob, null, 1);
        if (mob.isBoss()) {
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.GOLD + "" + EnumChatFormatting.BOLD + "BOSS DOWN! " + EnumChatFormatting.RED + mob.title
                    + EnumChatFormatting.GOLD + String.format(" +%,d coins", coins)));
            for (int i = 0; i < 2; i++) {
                SkillData.dropShard(player, mob.relic);
            }
            for (Pet pet : Pet.ALL) {
                if (pet.boss == mob) {
                    pet.find(player, 1);
                }
            }
        }
        if (!data(player).getBoolean("no_drops") && player.getRNG().nextInt(1000) < (mob.isBoss() ? 600 : mob.damage == 0 ? 0 : 12)) {
            ItemStack loot = loot(player, mob);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.LIGHT_PURPLE + "" + EnumChatFormatting.BOLD + "RARE DROP! " + EnumChatFormatting.RESET + loot.getDisplayName()));
            player.worldObj.playSoundAtEntity(player, "random.orb", 1, 0.6F);
            give(player, loot);
        }
    }

    /** Shop gear up to a little above the mob's own level. */
    private static ItemStack loot(EntityPlayerMP player, Mob mob) {
        int best = 0;
        for (int tier = 0; tier < Gear.PER_SKILL; tier++) {
            if (Gear.at(com.skillshop.Skill.COMBAT, tier).level <= mob.level + 3) {
                best = tier;
            }
        }
        if (player.getRNG().nextInt(3) == 0) {
            return new ItemStack(Weapon.ALL[player.getRNG().nextInt(WeaponType.ALL.length) * Weapon.TIERS + best]);
        }
        if (player.getRNG().nextBoolean()) {
            return Gear.at(com.skillshop.Skill.ALL[player.getRNG().nextInt(5)], Math.max(0, best - player.getRNG().nextInt(3))).stack();
        }
        Armor set = Armor.SCRAPPER;
        for (Armor other : Armor.ALL) {
            if (other.relic == null && !Armor.MYTHIC.contains(other) && other.skill == com.skillshop.Skill.COMBAT && other.level <= mob.level + 3) {
                set = other;
            }
        }
        return new ItemStack(set.items[player.getRNG().nextInt(4)]);
    }

    static void give(EntityPlayer player, ItemStack stack) {
        if (!player.inventory.addItemStackToInventory(stack)) {
            player.worldObj.spawnEntityInWorld(new EntityItem(player.worldObj, player.posX, player.posY, player.posZ, stack));
        }
    }

    public static void warp(EntityPlayerMP player, Zone zone) {
        BlockPos pos = zone.warp();
        player.mountEntity(null);
        player.playerNetServerHandler.setPlayerLocation(pos.getX() + 0.5, pos.getY() + 0.1, pos.getZ() + 0.5, zone == Zone.HUB ? 180 : player.rotationYaw, 0);
        player.fallDistance = 0;
        player.motionY = 0;
        player.worldObj.playSoundAtEntity(player, "mob.endermen.portal", 0.6F, 1);
    }

    public static boolean seen(EntityPlayer player, Zone zone) {
        return (data(player).getLong("zones_seen") & 1L << zone.ordinal()) != 0;
    }

    static void talk(EntityPlayerMP player, Npc npc) {
        String name = EnumChatFormatting.YELLOW + "[NPC] " + npc.title + EnumChatFormatting.WHITE + ": ";
        if (npc != Npc.GUIDE) {
            player.addChatMessage(new ChatComponentText(name + npc.line));
            SkillShop.NET.sendTo(new ShowMessage(npc.tab), player);
            return;
        }
        Quest quest = quest(player);
        if (quest == Quest.TALK) {
            player.addChatMessage(new ChatComponentText(name + "Welcome to Highmoor. The islands around us each hold work, coin and trouble."));
            player.addChatMessage(new ChatComponentText(name + "Press M for the map, K for your skills and the shop" + (SkillData.sandboxAllowed(player) ? ", and B for the sandbox menu." : ".")));
            progress(player, 1);
        } else {
            player.addChatMessage(new ChatComponentText(name + (quest == null ? "There is nothing left to teach you." : "Your task: " + quest.text + ".")));
        }
    }

    public static void sync(EntityPlayerMP player) {
        UNSENT.add(player);
    }

    public static void flush() {
        for (EntityPlayerMP player : UNSENT) {
            send(player);
        }
        UNSENT.clear();
    }

    private static void send(EntityPlayerMP player) {
        Quest quest = quest(player);
        NBTTagCompound data = data(player);
        data.setBoolean("sandbox", SkillData.sandboxAllowed(player));
        SkillShop.NET.sendTo(new RealmMessage(quest == null ? Quest.ALL.length : quest.ordinal(), data.getInteger("quest_progress"), data.getLong("zones_seen"),
                job(player).ordinal(), data.getInteger("job_progress"), !data.getBoolean("no_drops"), data.getBoolean("sandbox"), Field.of(player)), player);
    }
}
