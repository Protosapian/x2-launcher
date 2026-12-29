package com.skillshop.world;

import com.skillshop.SkillData;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.init.Items;
import net.minecraft.item.Item;

/** Permanent upgrades paid in coins. Each level costs more than the last, so there is always something left to buy. */
public enum Treasury {
    MIGHT("Might", 200, 2, 1000000000L, "+%s%% damage", Items.diamond_sword),
    VIGOR("Vigor", 100, 2, 800000000L, "+%s%% health", Items.golden_apple),
    PLATING("Plating", 50, 1, 1200000000L, "-%s%% damage taken", Items.diamond_chestplate),
    BOUNTY("Bounty", 100, 4, 600000000L, "+%s%% coins from kills", Items.gold_nugget),
    LAPIDARY("Lapidary", 100, 4, 600000000L, "+%s%% coins from gems", Items.emerald),
    CONTACTS("Contacts", 100, 5, 500000000L, "+%s%% quest rewards", Items.writable_book),
    HASTE("Quick Hands", 50, 2, 700000000L, "+%s%% mining speed", Items.golden_pickaxe),
    WISDOM("Wisdom", 100, 2, 900000000L, "+%s%% XP in every skill", Items.experience_bottle),
    HOARD("Hoard", 100, 5, 400000000L, "+%s%% Dust and Pollen", Items.glowstone_dust),
    PROSPECT("Prospect", 100, 2, 750000000L, "+%s%% shard chance", Items.prismarine_shard),
    MIND("Deep Mind", 100, 3, 500000000L, "+%s%% mana", Items.ender_eye),
    STRIDE("Stride", 40, 1, 1500000000L, "+%s%% walking speed", Items.feather);

    public static final Treasury[] ALL = values();
    private static final double GROWTH = 1.12;

    public final String title;
    public final int max;
    private final int percent;
    private final long price;
    private final String text;
    public final Item icon;

    Treasury(String title, int max, int percent, long price, String text, Item icon) {
        this.title = title;
        this.max = max;
        this.percent = percent;
        this.price = price;
        this.text = text;
        this.icon = icon;
    }

    /** Rounded to whole tens of millions so prices stay readable. */
    public long cost(int level) {
        return Math.round(price * Math.pow(GROWTH, level) / 1.0E7) * 10000000;
    }

    public String id() {
        return "treasury_" + name();
    }

    public float share(EntityPlayer player) {
        return Field.of(player).getInteger(id()) * percent / 100F;
    }

    public String text(int level) {
        return String.format(text, level * percent);
    }

    public void buy(EntityPlayerMP player) {
        int level = Field.of(player).getInteger(id());
        if (level < max && SkillData.coins(player) >= cost(level)) {
            SkillData.setCoins(player, SkillData.coins(player) - cost(level));
            Field.of(player).setInteger(id(), level + 1);
            player.worldObj.playSoundAtEntity(player, "random.levelup", 0.6F, 1.5F);
            Realm.sync(player);
        }
    }
}
