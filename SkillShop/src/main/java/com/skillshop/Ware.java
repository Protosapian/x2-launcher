package com.skillshop;

import java.util.ArrayList;
import java.util.List;
import net.minecraft.item.ItemStack;

/** Anything sold in the Arsenal. Its price, level and rarity come from a shop item of the same strength. */
public interface Ware {
    List<Ware> ALL = new ArrayList<Ware>();
    /** The sets that need levels past 200. The second half was added with the islands they are named after. */
    String[] ASCENDED = {"Dawnfire", "Moonfall", "Prism", "Aether", "Discord", "Eternity", "Zenith", "Cataclysm", "Oblivion", "Origin",
        "Cogwork", "Gloomcap", "Stormborn", "Glacial", "Titanbone", "Serpent", "Bloodbark", "Celestial", "Abyssborn", "Worldeater"};
    int MYTHIC = 10;
    int[] ASCENDED_LEVELS = {250, 300, 350, 400, 450, 500, 500, 500, 500, 500, 550, 600, 650, 700, 750, 800, 850, 900, 950, 1000},
            ASCENDED_PRICES = {24000000, 36000000, 54000000, 84000000, 120000000, 180000000, 300000000, 480000000, 780000000, 1200000000,
        1300000000, 1400000000, 1500000000, 1600000000, 1700000000, 1800000000, 1900000000, 2000000000, 2050000000, 2100000000};

    /** The relic whose tools a set is built on. The last few all improve on Infinity. */
    static Relic ascendedBase(int step) {
        return Relic.ALL[Math.min(Relic.ALL.length - 6 + step, Relic.ALL.length - 1)];
    }

    Gear base();

    String title();

    /** The Arsenal row it is sold in. */
    String family();

    /** Place among the ascended sets, or -1. */
    default int step() {
        return -1;
    }

    default boolean ascended() {
        return step() >= 0;
    }

    default int level() {
        return base().level;
    }

    default int price() {
        return base().price;
    }

    List<String> lore();

    static Ware of(ItemStack stack) {
        return stack != null && stack.getItem() instanceof Ware ? (Ware) stack.getItem() : null;
    }

    static String id(String title) {
        return title.toLowerCase().replace("'", "").replace(' ', '_');
    }
}
