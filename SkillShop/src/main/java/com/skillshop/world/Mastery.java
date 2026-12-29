package com.skillshop.world;

import com.skillshop.Skill;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.init.Blocks;
import net.minecraft.init.Items;
import net.minecraft.item.Item;

/** Permanent upgrades. Mining ones cost Dust, farming ones cost Pollen. */
public enum Mastery {
    SWIFT_HANDS("Swift Hands", Skill.MINING, 25, 60, 2, "+%s%% mining speed", Items.golden_pickaxe),
    GEM_EYE("Gem Eye", Skill.MINING, 25, 80, 3, "+%s%% coins from every gem", Items.emerald),
    PAY_DIRT("Pay Dirt", Skill.MINING, 20, 50, 5, "+%s%% Dust", Items.glowstone_dust),
    DEEP_STUDY("Deep Study", Skill.MINING, 25, 50, 2, "+%s%% Mining XP", Items.book),
    STRONGBOX("Strongbox", Skill.MINING, 10, 150, 0.1, "%s%% chance to dig up a box of coins", Item.getItemFromBlock(Blocks.chest)),
    SPLINTER("Splinter", Skill.MINING, 5, 1500, 1, "+%s touching gems and ores per cut", Items.prismarine_shard),
    GREEN_THUMB("Green Thumb", Skill.FARMING, 25, 50, 2, "+%s%% Farming XP", Items.wheat_seeds),
    MARKET_STALL("Market Stall", Skill.FARMING, 25, 60, 0.2, "+%s coins for every crop", Items.gold_nugget),
    FULL_BLOOM("Full Bloom", Skill.FARMING, 20, 50, 5, "+%s%% Pollen", Item.getItemFromBlock(Blocks.red_flower)),
    QUICK_SOIL("Quick Soil", Skill.FARMING, 20, 70, 3, "Crops grow back %s%% sooner", Item.getItemFromBlock(Blocks.dirt)),
    GOLDEN_EAR("Golden Ear", Skill.FARMING, 10, 150, 0.5, "%s%% chance per harvest for a golden ear", Items.golden_carrot),
    LONG_REACH("Long Reach", Skill.FARMING, 2, 4000, 1, "+%s block of reach for hoes and scythes", Items.golden_hoe);

    public static final Mastery[] ALL = values();

    public final String title;
    public final Skill skill;
    public final int max;
    private final int rate;
    private final double step;
    private final String text;
    public final Item icon;

    Mastery(String title, Skill skill, int max, int rate, double step, String text, Item icon) {
        this.title = title;
        this.skill = skill;
        this.max = max;
        this.rate = rate;
        this.step = step;
        this.text = text;
        this.icon = icon;
    }

    public int cost(int level) {
        return rate * (level + 1);
    }

    public int level(EntityPlayer player) {
        return Field.of(player).getInteger(name());
    }

    public double value(EntityPlayer player) {
        return level(player) * step;
    }

    public String text(int level) {
        return String.format(text, step < 1 ? String.format("%.1f", level * step) : String.valueOf((int) (level * step)));
    }
}
