package com.skillshop;

import net.minecraft.util.EnumChatFormatting;

/** Endgame tool sets. Each is bought with coins plus its own shard, which only drops from playing high-level skills. */
public enum Relic {
    FROSTBORN("Frostborn", "Frost Crystal", "Ice", EnumChatFormatting.AQUA, 0xFF8FE3FF, 25, 3000),
    ASTRAL("Astral", "Star Shard", "Shards", EnumChatFormatting.AQUA, 0xFF9A7BFF, 30, 8000),
    GLITCH("Glitch", "Glitch Core", "Cores", EnumChatFormatting.LIGHT_PURPLE, 0xFF2FF7FF, 35, 20000),
    ELDRITCH("Eldritch", "Elder Eye", "Eyes", EnumChatFormatting.DARK_RED, 0xFFB0304E, 40, 50000),
    INKED("Inked", "Living Ink", "Ink", EnumChatFormatting.WHITE, 0xFFF6F1E4, 45, 100000),
    PRISMATIC("Prismatic", "Prism Core", "Prisms", EnumChatFormatting.LIGHT_PURPLE, 0xFFFFB3F4, 50, 200000),
    INFERNAL("Infernal", "Hellfire Ember", "Embers", EnumChatFormatting.GOLD, 0xFFFF6A1E, 55, 250000),
    TEMPEST("Tempest", "Storm Eye", "Eyes", EnumChatFormatting.BLUE, 0xFF4FA8FF, 65, 300000),
    CHRONO("Chrono", "Time Shard", "Shards", EnumChatFormatting.YELLOW, 0xFFFFE066, 75, 400000),
    VOID("Void", "Void Pearl", "Pearls", EnumChatFormatting.DARK_PURPLE, 0xFF7B2FBF, 85, 500000),
    GENESIS("Genesis", "Genesis Seed", "Seeds", EnumChatFormatting.WHITE, 0xFFFFFFFF, 95, 700000),
    DRAGONBORN("Dragonborn", "Dragon Scale", "Scales", EnumChatFormatting.DARK_RED, 0xFFD7263D, 105, 800000),
    PHANTOM("Phantom", "Ectoplasm", "Ecto", EnumChatFormatting.DARK_AQUA, 0xFF7FFFD4, 115, 900000),
    NEBULA("Nebula", "Stardust", "Dust", EnumChatFormatting.LIGHT_PURPLE, 0xFFC77DFF, 125, 1000000),
    TOXIC("Toxic", "Venom Gland", "Glands", EnumChatFormatting.GREEN, 0xFF7CFF4F, 135, 1100000),
    SOLAR("Solar", "Sun Core", "Cores", EnumChatFormatting.YELLOW, 0xFFFFD23F, 145, 1250000),
    LUNAR("Lunar", "Moonstone", "Stones", EnumChatFormatting.GRAY, 0xFFB8C7FF, 155, 1400000),
    CRYSTAL("Crystal", "Diamond Heart", "Hearts", EnumChatFormatting.AQUA, 0xFF6FF7FF, 165, 1600000),
    ETHEREAL("Ethereal", "Ether Wisp", "Wisps", EnumChatFormatting.WHITE, 0xFFE8D8FF, 175, 1800000),
    CHAOS("Chaos", "Chaos Fragment", "Frags", EnumChatFormatting.RED, 0xFFFF2F5E, 185, 2000000),
    INFINITY("Infinity", "Infinity Gem", "Gems", EnumChatFormatting.GOLD, 0xFFFFAA00, 195, 2500000);

    public static final Relic[] ALL = values();

    public final String title;
    public final String shard;
    public final String shortShard;
    public final EnumChatFormatting chat;
    public final int color;
    public final int dropLevel;
    /** Average skill XP earned per shard found. */
    public final int xpPerShard;

    /** Costs as much as the coin price of the relic's tools spread over their shards, so buying shards doubles a tool's price. */
    public int shardPrice() {
        return Gear.at(this, 0).price / Gear.at(this, 0).shards;
    }

    /** A quarter of the buy price, so buying and selling can never make coins. */
    public int shardSellPrice() {
        return shardPrice() / 4;
    }

    Relic(String title, String shard, String shortShard, EnumChatFormatting chat, int color, int dropLevel, int xpPerShard) {
        this.title = title;
        this.shard = shard;
        this.shortShard = shortShard;
        this.chat = chat;
        this.color = color;
        this.dropLevel = dropLevel;
        this.xpPerShard = xpPerShard;
    }
}
