package com.skillshop.world;

import com.skillshop.SkillData;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumParticleTypes;

/** Bought in order. A rank shows in front of the player's name, adds coins to everything they earn and leaves a trail. */
public enum Rank {
    BARON("Baron", EnumChatFormatting.GREEN, 1000000000L, EnumParticleTypes.VILLAGER_HAPPY),
    VISCOUNT("Viscount", EnumChatFormatting.DARK_GREEN, 5000000000L, EnumParticleTypes.VILLAGER_HAPPY),
    COUNT("Count", EnumChatFormatting.AQUA, 20000000000L, EnumParticleTypes.CRIT_MAGIC),
    DUKE("Duke", EnumChatFormatting.BLUE, 75000000000L, EnumParticleTypes.CRIT_MAGIC),
    PRINCE("Royal", EnumChatFormatting.LIGHT_PURPLE, 250000000000L, EnumParticleTypes.SPELL_WITCH),
    KING("Crowned", EnumChatFormatting.GOLD, 1000000000000L, EnumParticleTypes.FLAME),
    EMPEROR("Imperial", EnumChatFormatting.RED, 5000000000000L, EnumParticleTypes.DRIP_LAVA),
    ETERNAL("Eternal", EnumChatFormatting.DARK_PURPLE, 25000000000000L, EnumParticleTypes.PORTAL);

    public static final Rank[] ALL = values();
    public static final String TAG = "rank";
    public static final int COINS_PER_RANK = 25;

    public final String title;
    public final EnumChatFormatting chat;
    public final long price;
    private final EnumParticleTypes trail;

    Rank(String title, EnumChatFormatting chat, long price, EnumParticleTypes trail) {
        this.title = title;
        this.chat = chat;
        this.price = price;
        this.trail = trail;
    }

    /** Number of ranks bought. */
    public static int level(EntityPlayer player) {
        return Field.of(player).getInteger(TAG);
    }

    static float bonus(EntityPlayer player) {
        return level(player) * COINS_PER_RANK / 100F;
    }

    public static String prefix(EntityPlayer player) {
        int level = level(player);
        return level == 0 ? "" : ALL[level - 1].chat + "[" + ALL[level - 1].title + "] " + EnumChatFormatting.RESET;
    }

    public static void show(EntityPlayerMP player) {
        int level = level(player);
        if (level > 0 && MapWorldType.is(player.worldObj) && Math.hypot(player.posX - player.prevPosX, player.posZ - player.prevPosZ) + Math.abs(player.motionX) + Math.abs(player.motionZ) > 0.01) {
            player.getServerForPlayer().spawnParticle(ALL[level - 1].trail, player.posX, player.posY + 0.1, player.posZ, 2 + level / 2, 0.25, 0.05, 0.25, 0.02);
        }
    }

    public static void buy(EntityPlayerMP player) {
        int level = level(player);
        if (level < ALL.length && SkillData.coins(player) >= ALL[level].price) {
            SkillData.setCoins(player, SkillData.coins(player) - ALL[level].price);
            Field.of(player).setInteger(TAG, level + 1);
            player.refreshDisplayName();
            player.mcServer.getConfigurationManager().sendChatMsg(new ChatComponentText(ALL[level].chat + "" + EnumChatFormatting.BOLD + "NEW RANK " + EnumChatFormatting.RESET + player.getDisplayNameString()));
            player.worldObj.playSoundAtEntity(player, "mob.enderdragon.growl", 0.5F, 1.6F);
            Realm.sync(player);
        }
    }
}
