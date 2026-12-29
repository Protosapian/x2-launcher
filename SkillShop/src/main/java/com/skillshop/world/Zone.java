package com.skillshop.world;

import net.minecraft.util.BlockPos;
import net.minecraft.util.EnumChatFormatting;

/** Areas of the map. The mine levels sit inside the mine island and are told apart by height. */
public enum Zone {
    HUB("Highmoor", "The town at the center of everything", EnumChatFormatting.AQUA, 0, 0, 175, 0),
    FARM("Goldenfield Farm", "Harvest crops, they grow back", EnumChatFormatting.YELLOW, -274, 16, 102, 0),
    WOOD("Timberwild", "Chop trees, mind the bandits", EnumChatFormatting.DARK_GREEN, -194, 250, 128, 4),
    MINE("Deepvein Quarry", "Follow the spiral down", EnumChatFormatting.GRAY, 288, 8, 118, 0),
    MINE_MID("Iron Galleries", "Gold, iron and lapis", EnumChatFormatting.GOLD, 288, 8, 0, 8),
    MINE_DEEP("The Deepvein", "Redstone and diamonds", EnumChatFormatting.RED, 288, 8, 0, 18),
    MINE_CRYSTAL("Crystal Hollow", "Emeralds and obsidian", EnumChatFormatting.LIGHT_PURPLE, 288, 8, 0, 30),
    GRAVE("Barrowfield", "The dead do not rest here", EnumChatFormatting.GRAY, -212, -242, 98, 1),
    WEB("Webspire", "Home of the Brood Mother", EnumChatFormatting.WHITE, 194, -266, 98, 9),
    FROST("Frostreach", "Bitter cold, bitter dead", EnumChatFormatting.BLUE, 54, 346, 104, 20),
    CINDER("Cinder Keep", "Throne of the Cinder King", EnumChatFormatting.RED, 294, 300, 118, 40),
    VOID("Hollow Spire", "Only the strongest return", EnumChatFormatting.DARK_PURPLE, 8, -380, 88, 70),
    HOME("Home Isle", "Yours to build on", EnumChatFormatting.GREEN, -400, -400, 46, 0),
    SKY("Open Sky", "", EnumChatFormatting.AQUA, 0, 0, 0, 0),
    // Saves keep discovered areas by position in this list, so new ones go at the end.
    GEMS("Gem Hollow", "Looters camp around the drowned pit", EnumChatFormatting.LIGHT_PURPLE, 413, -177, 72, 25),
    ACRES("Harvest Acres", "Orchards, nether wart and wide fields", EnumChatFormatting.YELLOW, -420, 178, 70, 0),
    FEN("Murkmire Fen", "Something stirs under the willows", EnumChatFormatting.DARK_GREEN, -424, -177, 72, 32),
    DUNES("Sunscar Dunes", "Sand, bones and an old king", EnumChatFormatting.GOLD, 393, -408, 80, 54),
    STAR("Starfall Crater", "Where the sky broke open", EnumChatFormatting.LIGHT_PURPLE, -404, 406, 82, 105),
    GEODE("Sunken Geodes", "A green valley where the stones walk", EnumChatFormatting.DARK_PURPLE, 430, 143, 66, 80),
    PRISM("Prismfall", "Groves of glass and the wraiths in them", EnumChatFormatting.AQUA, -182, -428, 66, 145),
    PROTO("Proto's Island", "The old gems, all in one place", EnumChatFormatting.LIGHT_PURPLE, 713, -12, 182, 0),
    CORAL("Coral Shallows", "Drowned sailors guard the lagoon", EnumChatFormatting.AQUA, 713, -352, 112, 65),
    RIFT("Proto's Rift", "Twelve rare gems around a crack in the world", EnumChatFormatting.LIGHT_PURPLE, 713, 356, 122, 160),
    CLOCK("Clockwork Foundry", "The machines never stopped", EnumChatFormatting.GOLD, -392, 638, 96, 170),
    HIVE("Honeywick Hollow", "Sweet air and angry wings", EnumChatFormatting.YELLOW, -157, 638, 96, 15),
    AUTUMN("Emberleaf Woods", "Chop trees under red leaves", EnumChatFormatting.GOLD, 78, 638, 100, 12),
    TERRACE("Jadewind Terraces", "Stepped fields below the pagoda", EnumChatFormatting.GREEN, 313, 638, 100, 0),
    MUSH("Gloomcap Grotto", "Mushrooms taller than houses", EnumChatFormatting.RED, 548, 638, 98, 240),
    BONE("Titan's Boneyard", "Something huge died here", EnumChatFormatting.GOLD, 783, 638, 98, 460),
    STORM("Stormbreak Peaks", "Lightning strikes the same place twice", EnumChatFormatting.BLUE, -392, 888, 96, 300),
    GLACIER("Glacier Throne", "A frozen court and its queen", EnumChatFormatting.AQUA, -157, 888, 96, 380),
    TEMPLE("Serpent Ziggurat", "The jungle keeps its king", EnumChatFormatting.DARK_GREEN, 78, 888, 100, 540),
    BLOOD("Crimson Abyss", "You can hear it beating", EnumChatFormatting.RED, 313, 888, 96, 640),
    CLOUD("Celestine Court", "Judgement above the clouds", EnumChatFormatting.WHITE, 548, 888, 98, 760),
    MAW("The Black Maw", "Where the World Eater waits", EnumChatFormatting.LIGHT_PURPLE, 783, 888, 100, 880);

    public static final Zone[] ALL = values();

    public final String title;
    public final String subtitle;
    public final EnumChatFormatting chat;
    public final int x;
    public final int z;
    public final int radius;
    public final int level;

    Zone(String title, String subtitle, EnumChatFormatting chat, int x, int z, int radius, int level) {
        this.title = title;
        this.subtitle = subtitle;
        this.chat = chat;
        this.x = x;
        this.z = z;
        this.radius = radius;
        this.level = level;
    }

    public static Zone island(int x, int z) {
        Zone best = SKY;
        double closest = 1;
        for (Zone zone : ALL) {
            double distance = zone.radius == 0 ? 2 : Math.hypot(x - zone.x, z - zone.z) / zone.radius;
            if (distance < closest) {
                closest = distance;
                best = zone;
            }
        }
        return best;
    }

    public static Zone at(BlockPos pos) {
        Zone zone = island(pos.getX(), pos.getZ());
        if (zone != MINE || Math.hypot(pos.getX() - 300, pos.getZ() - 8) > 70) {
            return zone;
        }
        return pos.getY() >= 76 ? MINE : pos.getY() >= 58 ? MINE_MID : pos.getY() >= 40 ? MINE_DEEP : MINE_CRYSTAL;
    }

    /** Null for zones with no warp of their own. */
    public BlockPos warp() {
        return MapData.spots("WARP_" + name()) == null ? null : MapData.spots("WARP_" + name()).get(0);
    }
}
