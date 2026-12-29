package com.skillshop;

import java.util.ArrayList;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.item.ItemArmor.ArmorMaterial;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;
import net.minecraftforge.common.util.EnumHelper;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Armor sets, one per tool tier and relic. Stats are totals for the whole set, split between pieces by weight. */
public enum Armor {
    SCRAPPER("Scrapper", Rarity.COMMON, 100, 1, points(1, 4, 3, 1), 0, 2, 0, 0, 0, null, "Scavenger", "+10% skill XP."),
    BRASSGUARD("Brassguard", Rarity.UNCOMMON, 400, 3, points(2, 5, 4, 2), 10, 4, 0, 0, 5, null, "Sturdy", "Immune to knockback."),
    COBALT("Cobalt", Rarity.RARE, 1200, 6, points(2, 6, 5, 2), 20, 6, 5, 10, 5, null, "Tidebreaker", "Breathe underwater."),
    JADE_WARDEN("Jade Warden", Rarity.RARE, 3000, 10, points(3, 7, 5, 3), 40, 10, 10, 20, 10, null, "Overgrowth", "Slowly regenerates health."),
    EMBERWEAVE("Emberweave", Rarity.EPIC, 7000, 15, points(3, 8, 6, 3), 60, 14, 15, 40, 10, null, "Fireborn", "Immune to fire and lava."),
    CRIMSON_VANGUARD("Crimson Vanguard", Rarity.EPIC, 14000, 20, points(3, 8, 6, 3), 90, 20, 30, 40, 15, null, "Bloodlust", "+25% damage below half health."),
    SUNFORGED("Sunforged", Rarity.LEGENDARY, 25000, 27, points(3, 8, 6, 3), 130, 26, 30, 70, 20, null, "Daybreak", "Speed II and night vision."),
    ABYSSAL("Abyssal", Rarity.MYTHIC, 40000, 35, points(3, 8, 6, 3), 180, 34, 50, 120, 25, null, "Deep Focus", "Abilities cost 30% less mana."),
    GLACIAL("Glacial", Rarity.DIVINE, 45000, 37, points(3, 8, 6, 3), 210, 40, 55, 140, 30, Relic.FROSTBORN, "Permafrost", "Anything that hits you gets frozen."),
    TITAN("Titan", Rarity.ANCIENT, 70000, 42, points(3, 8, 6, 3), 260, 48, 70, 180, 40, null, "Colossus", "Knockback immune and +20% max health."),
    QUASAR("Quasar", Rarity.ANCIENT, 140000, 55, points(3, 8, 6, 3), 340, 62, 100, 240, 50, null, "Pulsar", "Every 10 seconds, blasts nearby monsters."),
    SINGULARITY("Singularity", Rarity.SUPREME, 280000, 70, points(3, 8, 6, 3), 450, 80, 150, 340, 65, null, "Gravity Well", "Monsters near you are slowed and pulled in."),
    GODFORGE("Godforge", Rarity.SUPREME, 550000, 85, points(3, 8, 6, 3), 600, 105, 210, 480, 85, null, "Godforged", "Strength II, Resistance II and fire immunity."),
    STARGAZER("Stargazer", Rarity.DIVINE, 50000, 40, points(3, 8, 6, 3), 240, 44, 60, 160, 35, Relic.ASTRAL, "Low Gravity", "Jump Boost III and no fall damage."),
    CORRUPTED("Corrupted", Rarity.DIVINE, 120000, 45, points(3, 8, 6, 3), 300, 56, 80, 200, 45, Relic.GLITCH, "Packet Loss", "25% chance to ignore any hit."),
    DREADFLESH("Dreadflesh", Rarity.DIVINE, 240000, 50, points(3, 8, 6, 3), 380, 70, 120, 260, 55, Relic.ELDRITCH, "Undying", "Survive a killing blow once every 2 minutes."),
    SKETCHBOUND("Sketchbound", Rarity.DIVINE, 400000, 50, points(3, 8, 6, 3), 500, 90, 160, 400, 80, Relic.INKED, "Off the Page", "Creative flight."),
    PRISMATIC("Prismatic", Rarity.DIVINE, 700000, 50, points(3, 8, 6, 3), 700, 120, 220, 600, 120, Relic.PRISMATIC, "White Light", "Flight, fast healing, half-cost abilities."),
    HELLKNIGHT("Hellknight", Rarity.TRANSCENDENT, 1000000, 55, points(3, 8, 6, 3), 850, 140, 280, 700, 140, Relic.INFERNAL, "Hellwalker", "Fire immunity, and you burn anything that hits you."),
    STORMLORD("Stormlord", Rarity.TRANSCENDENT, 1800000, 65, points(3, 8, 6, 3), 1050, 170, 360, 850, 170, Relic.TEMPEST, "Living Storm", "Flight, Speed III, and lightning strikes what hits you."),
    CHRONOS("Chronos", Rarity.TRANSCENDENT, 3200000, 75, points(3, 8, 6, 3), 1300, 210, 460, 1050, 210, Relic.CHRONO, "Rewind", "Flight, and once every 90 seconds a killing blow rewinds you to full health."),
    VOIDBORN("Voidborn", Rarity.TRANSCENDENT, 6000000, 85, points(3, 8, 6, 3), 1650, 260, 600, 1300, 260, Relic.VOID, "Phase Shift", "Flight, and a 40% chance to ignore any hit."),
    GENESIS("Genesis", Rarity.TRANSCENDENT, 10000000, 95, points(3, 8, 6, 3), 2100, 330, 800, 1700, 330, Relic.GENESIS, "Creator", "Flight, regeneration, no hunger, quarter-cost abilities and immune to nearly all damage."),
    DRAGONSCALE("Dragonscale", Rarity.CELESTIAL, 14000000, 105, points(3, 8, 6, 3), 2520, 396, 960, 2040, 396, Relic.DRAGONBORN, "Dragon's Wrath", "Flight, fire immunity, and anything that hits you is burned for 15 damage."),
    SPECTRE("Spectre", Rarity.CELESTIAL, 18000000, 115, points(3, 8, 6, 3), 3024, 475, 1152, 2448, 475, Relic.PHANTOM, "Ghostwalk", "Flight, invisibility, and a 50% chance to ignore any hit."),
    COSMOS("Cosmos", Rarity.CELESTIAL, 22000000, 125, points(3, 8, 6, 3), 3628, 570, 1382, 2937, 570, Relic.NEBULA, "Gravity Lord", "Flight, no fall damage, and every 5 seconds nearby monsters are pulled in and crushed."),
    VENOMWEAVE("Venomweave", Rarity.CELESTIAL, 28000000, 135, points(3, 8, 6, 3), 4354, 684, 1658, 3525, 684, Relic.TOXIC, "Toxic Aura", "Flight, immunity to poison and wither, and nearby monsters are poisoned and withered."),
    SOLARIS("Solaris", Rarity.CELESTIAL, 35000000, 145, points(3, 8, 6, 3), 5225, 821, 1990, 4230, 821, Relic.SOLAR, "Sunlord", "Flight, Strength III, regeneration, and nearby monsters are set ablaze."),
    MOONWALKER("Moonwalker", Rarity.COSMIC, 45000000, 155, points(3, 8, 6, 3), 6270, 985, 2388, 5076, 985, Relic.LUNAR, "Lunar Grace", "Flight, Speed III, Jump Boost III, night vision and a 45% chance to ignore any hit."),
    CRYSTALLINE("Crystalline", Rarity.COSMIC, 55000000, 165, points(3, 8, 6, 3), 7524, 1182, 2866, 6091, 1182, Relic.CRYSTAL, "Diamond Skin", "Flight, Resistance III, and half of all melee damage is reflected back."),
    ETHER("Ether", Rarity.COSMIC, 70000000, 175, points(3, 8, 6, 3), 9029, 1418, 3439, 7309, 1418, Relic.ETHEREAL, "Ethereal Form", "Flight, regeneration, eighth-cost abilities and immune to nearly all damage."),
    CHAOSBRINGER("Chaosbringer", Rarity.COSMIC, 90000000, 185, points(3, 8, 6, 3), 10835, 1702, 4127, 8771, 1702, Relic.CHAOS, "Anarchy", "Flight, immune to nearly all damage, random buffs, and your hits can explode."),
    INFINITY("Infinity", Rarity.INFINITE, 140000000, 195, points(3, 8, 6, 3), 13002, 2043, 4953, 10525, 2043, Relic.INFINITY, "Infinite", "Flight, immune to all damage, free abilities, Strength V, Speed III, Haste V and an aura that erases monsters."),
    PROSPECTOR("Prospector", Rarity.RARE, 4000, 5, 15, 4, 10, 5, Skill.MINING, 10, "Pay Dirt", "+25% Dust."),
    GEOLOGIST("Geologist", Rarity.EPIC, 20000, 20, 50, 12, 40, 12, Skill.MINING, 20, "Hard Hat", "Haste I and night vision."),
    GEMGUARD("Gemguard", Rarity.LEGENDARY, 120000, 45, 150, 30, 120, 25, Skill.MINING, 35, "Facet Eye", "+25% coins from every gem."),
    DEEPCORE("Deepcore", Rarity.MYTHIC, 1200000, 90, 500, 80, 400, 70, Skill.MINING, 60, "Core Sample", "+60% Dust and night vision."),
    WORLDHEART("Worldheart", Rarity.CELESTIAL, 25000000, 200, 3000, 450, 2000, 400, Skill.MINING, 100, "Heartbeat", "Speed II, Haste II, +75% coins from every gem."),
    MOTHERLODE("Motherlode", Rarity.COSMIC, 150000000, 350, 9000, 1400, 6000, 1300, Skill.MINING, 160, "Rich Vein", "Flight, Haste II, +5 touching blocks per cut."),
    HAYMAKER("Haymaker", Rarity.RARE, 4000, 5, 15, 4, 10, 5, Skill.FARMING, 10, "Early Riser", "+25% Pollen."),
    ORCHARDIST("Orchardist", Rarity.EPIC, 20000, 20, 50, 12, 40, 12, Skill.FARMING, 20, "Light Feet", "Speed II."),
    HARVESTER("Harvester", Rarity.LEGENDARY, 120000, 45, 150, 30, 120, 25, Skill.FARMING, 35, "Long Arms", "Hoes and scythes reach 1 block further."),
    VERDANT("Verdant", Rarity.MYTHIC, 1200000, 90, 500, 80, 400, 70, Skill.FARMING, 60, "Spring Rain", "Crops you cut grow back twice as fast."),
    CROPKING("Cropking", Rarity.CELESTIAL, 25000000, 200, 3000, 450, 2000, 400, Skill.FARMING, 100, "Royal Share", "Speed II and 5 coins for every crop."),
    EVERGREEN("Evergreen", Rarity.COSMIC, 150000000, 350, 9000, 1400, 6000, 1300, Skill.FARMING, 160, "Endless Summer", "Flight, regeneration, +1 hoe and scythe reach."),
    SPOREPLATE("Sporeplate", Rarity.INFINITE, 150000000, 250, points(3, 8, 6, 3), 15000, 2400, 6000, 12000, 2100, null, "Rot", "Everything Infinity armor does. Also poisons nearby monsters up to level 250 for 4% of their health every second."),
    THUNDERGUARD("Thunderguard", Rarity.INFINITE, 250000000, 350, points(3, 8, 6, 3), 18000, 2900, 7500, 14000, 2150, null, "Static", "Everything Infinity armor does. Also shocks nearby monsters up to level 350 for 5% of their health every second."),
    FROSTCROWN("Frostcrown", Rarity.INFINITE, 400000000, 450, points(3, 8, 6, 3), 22000, 3500, 9500, 17000, 2200, null, "Deep Freeze", "Everything Infinity armor does. Also freezes nearby monsters up to level 450 for 6% of their health every second."),
    BONEWARDEN("Bonewarden", Rarity.INFINITE, 600000000, 550, points(3, 8, 6, 3), 27000, 4200, 12000, 20000, 2250, null, "Grave Chill", "Everything Infinity armor does. Also withers nearby monsters up to level 550 for 8% of their health every second."),
    SERPENTSCALE("Serpentscale", Rarity.INFINITE, 850000000, 650, points(3, 8, 6, 3), 33000, 5000, 15000, 24000, 2300, null, "Venom Cloud", "Everything Infinity armor does. Also poisons nearby monsters up to level 650 for 10% of their health every second."),
    HEARTBOUND("Heartbound", Rarity.INFINITE, 1100000000, 750, points(3, 8, 6, 3), 40000, 6000, 19000, 28000, 2350, null, "Blood Tithe", "Everything Infinity armor does. Also drains nearby monsters up to level 750 for 12% of their health every second."),
    SERAPHIM("Seraphim", Rarity.INFINITE, 1400000000, 850, points(3, 8, 6, 3), 48000, 7200, 24000, 33000, 2400, null, "Judgement", "Everything Infinity armor does. Also burns nearby monsters up to level 850 for 15% of their health every second."),
    WORLDSHELL("Worldshell", Rarity.INFINITE, 1750000000, 1000, points(3, 8, 6, 3), 60000, 9000, 30000, 40000, 2450, null, "World Eater", "Everything Infinity armor does. Also devours nearby monsters up to level 1000 for 20% of their health every second.");

    public static final Armor[] ALL = values();
    public static final String[] PIECES = {"Helmet", "Chestplate", "Leggings", "Boots"};
    private static final int[] WEIGHT = {20, 35, 28, 17};
    private static final int[] SHARDS = {1, 2, 2, 1};
    private static final int[] AURA = {4, 5, 6, 8, 10, 12, 15, 20};
    /** The sets past Infinity. */
    public static final Set<Armor> MYTHIC = EnumSet.range(SPOREPLATE, WORLDSHELL);

    public final String title;
    public final Rarity rarity;
    public final int price;
    public final int level;
    public final int[] points;
    public final int defense;
    public final int health;
    public final int strength;
    public final int mana;
    public final int wisdom;
    public final Relic relic;
    public final String bonus;
    public final String bonusText;
    /** The skill that unlocks the set. */
    public final Skill skill;
    /** Mining speed or Farming XP in percent, for sets made for those skills. */
    public final int focus;
    public final ArmorPiece[] items = new ArmorPiece[4];

    Armor(String title, Rarity rarity, int price, int level, int[] points, int defense, int health, int strength, int mana, int wisdom,
            Relic relic, String bonus, String bonusText) {
        this(title, rarity, price, level, points, defense, health, strength, mana, wisdom, relic, Skill.COMBAT, 0, bonus, bonusText);
    }

    Armor(String title, Rarity rarity, int price, int level, int defense, int health, int mana, int wisdom, Skill skill, int focus, String bonus, String bonusText) {
        this(title, rarity, price, level, points(3, 8, 6, 3), defense, health, 0, mana, wisdom, null, skill, focus, bonus, bonusText);
    }

    Armor(String title, Rarity rarity, int price, int level, int[] points, int defense, int health, int strength, int mana, int wisdom,
            Relic relic, Skill skill, int focus, String bonus, String bonusText) {
        this.title = title;
        this.rarity = rarity;
        this.price = Math.round(price * Gear.MARKUP);
        this.skill = skill;
        this.focus = focus;
        this.level = level;
        this.points = points;
        this.defense = defense;
        this.health = health;
        this.strength = strength;
        this.mana = mana;
        this.wisdom = wisdom;
        this.relic = relic;
        this.bonus = bonus;
        this.bonusText = bonusText;
    }

    private static int[] points(int helmet, int chestplate, int leggings, int boots) {
        return new int[] {helmet, chestplate, leggings, boots};
    }

    public static void register() {
        for (Armor set : ALL) {
            String name = set.name().toLowerCase();
            ArmorMaterial material = EnumHelper.addArmorMaterial("SKILLSHOP_" + set.name(), SkillShop.MODID + ":" + name, 1, set.points, 10 + set.ordinal());
            for (int piece = 0; piece < 4; piece++) {
                set.items[piece] = new ArmorPiece(set, material, piece);
                GameRegistry.registerItem(set.items[piece], name + "_" + PIECES[piece].toLowerCase());
            }
        }
    }

    public int rend() {
        return MYTHIC.contains(this) ? level / 2 : 0;
    }

    /** Percent of a nearby monster's health burned every second. */
    public int aura() {
        return MYTHIC.contains(this) ? AURA[ordinal() - SPOREPLATE.ordinal()] : 0;
    }

    public int price(int piece) {
        return (int) ((long) price * WEIGHT[piece] / 100);
    }

    public int shards(int piece) {
        return relic == null ? 0 : SHARDS[piece];
    }

    private static int share(int total, int piece) {
        return Math.round(total * WEIGHT[piece] / 100F);
    }

    /** Null unless all four pieces are from one set. */
    public static Armor fullSet(EntityPlayer player) {
        Armor set = null;
        for (ItemStack stack : player.inventory.armorInventory) {
            if (stack == null || !(stack.getItem() instanceof ArmorPiece)) {
                return null;
            }
            Armor worn = ((ArmorPiece) stack.getItem()).set;
            if (set != null && worn != set) {
                return null;
            }
            set = worn;
        }
        return set;
    }

    public static Stats stats(EntityPlayer player) {
        Stats stats = new Stats();
        for (ItemStack stack : player.inventory.armorInventory) {
            if (stack != null && stack.getItem() instanceof ArmorPiece) {
                ArmorPiece item = (ArmorPiece) stack.getItem();
                stats.defense += share(item.set.defense, item.armorType);
                stats.health += share(item.set.health, item.armorType);
                stats.strength += share(item.set.strength, item.armorType);
                stats.mana += share(item.set.mana, item.armorType);
                stats.wisdom += share(item.set.wisdom, item.armorType);
                stats.miningSpeed += item.set.skill == Skill.MINING ? share(item.set.focus, item.armorType) : 0;
                stats.farmingXp += item.set.skill == Skill.FARMING ? share(item.set.focus, item.armorType) : 0;
            }
        }
        if (fullSet(player) == SCRAPPER) {
            stats.wisdom += 10;
        }
        return stats;
    }

    public static class Stats {
        public int defense;
        public int health;
        public int strength;
        public int mana;
        public int wisdom;
        public int miningSpeed;
        public int farmingXp;
    }

    public List<String> lore(int piece) {
        List<String> lines = new ArrayList<String>();
        line(lines, "Armor", "+" + points[piece], EnumChatFormatting.BLUE);
        line(lines, "Defense", "+" + share(defense, piece), EnumChatFormatting.GREEN);
        line(lines, "Health", "+" + share(health, piece), EnumChatFormatting.RED);
        line(lines, "Strength", "+" + share(strength, piece) + "%", EnumChatFormatting.RED);
        line(lines, "Mana", "+" + share(mana, piece), EnumChatFormatting.AQUA);
        line(lines, "Skill XP", "+" + share(wisdom, piece) + "%", EnumChatFormatting.DARK_AQUA);
        line(lines, skill == Skill.MINING ? "Mining Speed" : "Farming XP", "+" + share(focus, piece) + "%", EnumChatFormatting.YELLOW);
        line(lines, "Rend (full set)", "+" + rend(), EnumChatFormatting.GOLD);
        lines.add("");
        lines.add(EnumChatFormatting.GOLD + "Full Set Bonus: " + bonus);
        Gear.wrap(lines, bonusText);
        lines.add("");
        lines.add(rarity.chat + "" + EnumChatFormatting.BOLD + rarity.name() + " " + PIECES[piece].toUpperCase()
                + (relic == null ? "" : " " + relic.chat + "[" + relic.title + "]"));
        return lines;
    }

    private static void line(List<String> lines, String name, String value, EnumChatFormatting color) {
        if (!value.equals("+0") && !value.equals("+0%")) {
            lines.add(EnumChatFormatting.GRAY + name + ": " + color + value);
        }
    }
}
