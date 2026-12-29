package com.skillshop;

import com.skillshop.net.SyncMessage;
import com.skillshop.world.Field;
import com.skillshop.world.Treasury;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import java.util.WeakHashMap;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.network.play.server.S02PacketChat;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraftforge.common.util.FakePlayer;

public final class SkillData {
    /** Set while a swing breaks extra blocks: shards roll once per swing, or wide cuts would hand out dozens. */
    static boolean extraBlocks;

    private static final Set<EntityPlayerMP> UNSENT = new HashSet<EntityPlayerMP>();
    private static final Map<EntityPlayer, Integer> MANA = new WeakHashMap<EntityPlayer, Integer>();

    private SkillData() {}

    public static NBTTagCompound tag(EntityPlayer player) {
        // Forge only carries this sub-tag over to the new player entity on respawn.
        NBTTagCompound entity = player.getEntityData();
        if (!entity.hasKey(EntityPlayer.PERSISTED_NBT_TAG)) {
            entity.setTag(EntityPlayer.PERSISTED_NBT_TAG, new NBTTagCompound());
        }
        NBTTagCompound persisted = entity.getCompoundTag(EntityPlayer.PERSISTED_NBT_TAG);
        if (!persisted.hasKey(SkillShop.MODID)) {
            persisted.setTag(SkillShop.MODID, new NBTTagCompound());
        }
        return persisted.getCompoundTag(SkillShop.MODID);
    }

    public static int level(EntityPlayer player, Skill skill) {
        return Math.max(1, tag(player).getInteger(skill.name() + "_level"));
    }

    public static int xp(EntityPlayer player, Skill skill) {
        return tag(player).getInteger(skill.name() + "_xp");
    }

    public static long coins(EntityPlayer player) {
        return tag(player).getLong("coins");
    }

    public static int fortune(EntityPlayer player, Skill skill) {
        Gear gear = Gear.of(player.getHeldItem());
        return level(player, skill) * 2 + (gear != null && gear.skill == skill ? gear.fortune : 0);
    }

    public static MiningSize miningSize(EntityPlayer player) {
        return MiningSize.ALL[tag(player).getInteger("mining_size") % MiningSize.ALL.length];
    }

    public static void cycleMiningSize(EntityPlayerMP player) {
        tag(player).setInteger("mining_size", (miningSize(player).ordinal() + 1) % MiningSize.ALL.length);
        // Type 2 shows above the hotbar instead of in chat.
        player.playerNetServerHandler.sendPacket(new S02PacketChat(
                new ChatComponentText(EnumChatFormatting.GOLD + "Mining size: " + EnumChatFormatting.WHITE + miningSize(player).title), (byte) 2));
    }

    /** Swaps in another save. Pass an empty tag to start over. */
    public static void replace(EntityPlayerMP player, NBTTagCompound data) {
        tag(player);
        player.getEntityData().getCompoundTag(EntityPlayer.PERSISTED_NBT_TAG).setTag(SkillShop.MODID, data);
        MANA.remove(player);
    }

    public static int maxMana(EntityPlayer player) {
        int total = 0;
        for (Skill skill : Skill.ALL) {
            total += level(player, skill);
        }
        return (int) ((100 + (total - Skill.ALL.length) * 2 + Armor.stats(player).mana) * (1 + Pet.bonus(player, Pet.Boost.MANA) / 100) * (1 + Treasury.MIND.share(player)));
    }

    public static int mana(EntityPlayer player) {
        Integer mana = MANA.get(player);
        int max = maxMana(player);
        return mana == null ? max : Math.min(mana, max);
    }

    public static boolean spendMana(EntityPlayerMP player, int cost) {
        Armor set = Armor.fullSet(player);
        if (set == Armor.ABYSSAL) {
            cost = cost * 7 / 10;
        } else if (set == Armor.PRISMATIC) {
            cost /= 2;
        } else if (set == Armor.GENESIS) {
            cost /= 4;
        } else if (set == Armor.ETHER) {
            cost /= 8;
        } else if (set == Armor.INFINITY || Armor.MYTHIC.contains(set)) {
            cost = 0;
        }
        if (tag(player).getBoolean("free_mana")) {
            cost = 0;
        }
        int mana = mana(player);
        if (mana < cost) {
            return false;
        }
        MANA.put(player, mana - cost);
        sync(player);
        return true;
    }

    static void restoreMana(EntityPlayerMP player, float share) {
        MANA.put(player, Math.min(maxMana(player), mana(player) + (int) (maxMana(player) * share)));
        sync(player);
    }

    public static void regenMana(EntityPlayerMP player) {
        int mana = mana(player);
        int max = maxMana(player);
        if (mana < max) {
            MANA.put(player, Math.min(max, mana + Math.max(2, max / 25)));
            sync(player);
        }
    }

    public static void setCoins(EntityPlayerMP player, long coins) {
        tag(player).setLong("coins", Math.max(0, coins));
        sync(player);
    }

    public static void earn(EntityPlayer player, Skill skill, int baseXp) {
        earn(player, skill, baseXp, 1);
    }

    /** @param actions how much this adds to the lifetime total, such as mobs killed */
    public static void earn(EntityPlayer player, Skill skill, int baseXp, int actions) {
        if (!(player instanceof EntityPlayerMP) || player instanceof FakePlayer || player.capabilities.isCreativeMode) {
            return;
        }
        tag(player).setInteger(skill.name() + "_actions", tag(player).getInteger(skill.name() + "_actions") + actions);
        Gear gear = Gear.of(player.getHeldItem());
        float xp = baseXp * (skill == Skill.FARMING ? 0.35F : 0.7F) * SkillShop.xpMultiplier;
        if (gear != null && gear.skill == skill) {
            xp *= gear.xpMultiplier();
        }
        xp *= 1 + Armor.stats(player).wisdom / 100F + Field.xpBonus(player, skill);
        xp *= 1 + Pet.xpBonus(player, skill);
        if (!extraBlocks) {
            rollShards((EntityPlayerMP) player, skill, gear, baseXp);
        }
        addXp((EntityPlayerMP) player, skill, Math.max(1, Math.round(xp)));
        Pet.train((EntityPlayerMP) player, skill, Math.max(1, Math.round(xp)));
    }

    private static void rollShards(EntityPlayerMP player, Skill skill, Gear gear, int baseXp) {
        int boost = 4;
        for (Skill other : Skill.ALL) {
            if (level(player, other) < 50) {
                boost = 1;
            }
        }
        float luck = Math.min(baseXp, 40) * boost * (1 + Treasury.PROSPECT.share(player)) * SkillShop.shardMultiplier * (gear != null && gear.skill == skill ? gear.shardMultiplier() : 1);
        for (Relic relic : Relic.ALL) {
            if (level(player, skill) >= relic.dropLevel && player.getRNG().nextFloat() * relic.xpPerShard < luck) {
                dropShard(player, relic);
            }
        }
    }

    /** isSinglePlayer stays true after Open to LAN, so guests are told apart by name. */
    public static boolean sandboxAllowed(EntityPlayerMP player) {
        return player.getName().equals(player.mcServer.getServerOwner()) || player.canCommandSenderUseCommand(2, "");
    }

    /** The game resets these on every login, respawn and mode change. */
    public static void applySandbox(EntityPlayerMP player) {
        boolean creative = player.capabilities.isCreativeMode || player.isSpectator();
        player.capabilities.disableDamage = creative || tag(player).getBoolean("god");
        player.capabilities.allowFlying = creative || tag(player).getBoolean("fly");
        player.capabilities.isFlying &= player.capabilities.allowFlying;
        player.sendPlayerAbilities();
    }

    public static void dropShard(EntityPlayerMP player, Relic relic) {
        tag(player).setInteger("shards_found", tag(player).getInteger("shards_found") + 1);
        setShards(player, relic, shards(player, relic) + 1);
        player.mcServer.getConfigurationManager().sendChatMsg(new ChatComponentText(
                EnumChatFormatting.GOLD + "" + EnumChatFormatting.BOLD + "INSANE DROP! " + EnumChatFormatting.RESET + player.getName()
                        + EnumChatFormatting.GRAY + " found " + relic.chat + EnumChatFormatting.BOLD + relic.shard));
        player.worldObj.playSoundAtEntity(player, "fireworks.largeBlast", 1.0F, 1.0F);
        player.worldObj.playSoundAtEntity(player, "random.levelup", 1.0F, 0.5F);
    }

    public static int shards(EntityPlayer player, Relic relic) {
        return tag(player).getInteger(relic.name() + "_shards");
    }

    public static void setShards(EntityPlayerMP player, Relic relic, int amount) {
        tag(player).setInteger(relic.name() + "_shards", Math.max(0, amount));
        sync(player);
    }

    public static void addXp(EntityPlayerMP player, Skill skill, int amount) {
        addXp(player, skill, amount, true);
    }

    /** @param paid false for bought XP, which would otherwise pay back more coins than it cost */
    public static void addXp(EntityPlayerMP player, Skill skill, int amount, boolean paid) {
        NBTTagCompound tag = tag(player);
        amount = paid ? Math.round(amount * (1 + Treasury.WISDOM.share(player))) : amount;
        int oldLevel = level(player, skill);
        int level = oldLevel;
        int xp = xp(player, skill) + amount;
        int reward = 0;
        while (level < Skill.MAX_LEVEL && xp >= Skill.xpToNext(level)) {
            xp -= Skill.xpToNext(level);
            level++;
            reward += paid ? Skill.coinsForReaching(level) : 0;
        }
        // Past the cap, XP keeps paying out so relics stay affordable.
        if (level >= Skill.MAX_LEVEL && xp >= Skill.xpToNext(level)) {
            int times = xp / Skill.xpToNext(level);
            xp %= Skill.xpToNext(level);
            if (paid) {
                long bonus = (long) times * Skill.coinsForReaching(level);
                reward(tag, bonus);
                // Strong gear reaches this on every kill, so it goes above the hotbar instead of filling the chat.
                player.playerNetServerHandler.sendPacket(new S02PacketChat(new ChatComponentText(
                        skill.chat + skill.title + " mastery! " + EnumChatFormatting.GOLD + String.format("+%,d coins", bonus)), (byte) 2));
            }
        }
        tag.setInteger(skill.name() + "_level", level);
        tag.setInteger(skill.name() + "_xp", xp);
        if (level > oldLevel) {
            reward(tag, reward);
            player.addChatMessage(new ChatComponentText(
                    skill.chat + "" + EnumChatFormatting.BOLD + skill.title + " level " + level + "! "
                            + (paid ? EnumChatFormatting.GOLD + String.format("+%,d coins ", reward) : "") + EnumChatFormatting.GRAY + skill.bonus(level)));
            player.worldObj.playSoundAtEntity(player, "random.levelup", 0.75F, 1.0F);
        }
        sync(player);
    }

    public static void addCoins(EntityPlayerMP player, long coins) {
        reward(tag(player), coins);
        sync(player);
    }

    private static void reward(NBTTagCompound tag, long coins) {
        tag.setLong("coins", tag.getLong("coins") + coins);
        tag.setLong("coins_earned", tag.getLong("coins_earned") + coins);
    }

    /** Wide tools change many values in one tick, so the client is told once at the end of it. */
    public static void sync(EntityPlayerMP player) {
        UNSENT.add(player);
    }

    static void flush() {
        for (EntityPlayerMP player : UNSENT) {
            send(player);
        }
        UNSENT.clear();
    }

    private static void send(EntityPlayerMP player) {
        int[] levels = new int[Skill.ALL.length];
        int[] xp = new int[Skill.ALL.length];
        for (Skill skill : Skill.ALL) {
            levels[skill.ordinal()] = level(player, skill);
            xp[skill.ordinal()] = xp(player, skill);
        }
        int[] actions = new int[Skill.ALL.length];
        for (Skill skill : Skill.ALL) {
            actions[skill.ordinal()] = tag(player).getInteger(skill.name() + "_actions");
        }
        int[][] homes = new int[Homes.COUNT][];
        for (int i = 0; i < homes.length; i++) {
            homes[i] = Homes.summary(player, i);
        }
        int[] shards = new int[Relic.ALL.length];
        for (Relic relic : Relic.ALL) {
            shards[relic.ordinal()] = shards(player, relic);
        }
        SkillShop.NET.sendTo(new SyncMessage(levels, xp, coins(player), mana(player), maxMana(player), shards, actions,
                tag(player).getLong("coins_earned"), tag(player).getInteger("shards_found"), homes), player);
    }
}
