package com.skillshop;

import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.util.EnumChatFormatting;

public enum Skill {
    MINING("Mining", EnumChatFormatting.AQUA, 0xFF4FD2E0, Items.iron_pickaxe, "PICKAXE"),
    FARMING("Farming", EnumChatFormatting.YELLOW, 0xFFE8C547, Items.wheat, "HOE"),
    COMBAT("Combat", EnumChatFormatting.RED, 0xFFE0524F, Items.iron_sword, "SWORD"),
    FORAGING("Foraging", EnumChatFormatting.DARK_GREEN, 0xFF5BA84A, Items.iron_axe, "AXE"),
    DIGGING("Digging", EnumChatFormatting.GOLD, 0xFFC98A4B, Items.iron_shovel, "SHOVEL"),
    FISHING("Fishing", EnumChatFormatting.BLUE, 0xFF5B82E8, Items.fishing_rod, "FISHING ROD");

    public static final Skill[] ALL = values();
    public static final int MAX_LEVEL = 1000;

    public final String title;
    public final EnumChatFormatting chat;
    public final int color;
    public final Item icon;
    public final String toolName;

    Skill(String title, EnumChatFormatting chat, int color, Item icon, String toolName) {
        this.title = title;
        this.chat = chat;
        this.color = color;
        this.icon = icon;
        this.toolName = toolName;
    }

    public static int xpToNext(int level) {
        // The old cap was 500. Squares above it would ask for a billion XP in total, so from there each level only adds a fixed step.
        int steep = Math.min(level, 500);
        return 25 * steep + 3 * steep * steep + Math.max(0, Math.min(level, MAX_LEVEL) - 500) * 1500;
    }

    public static int coinsForReaching(int level) {
        return Math.round((60 * level + 3 * level * level) * SkillShop.coinMultiplier);
    }

    public String actionName() {
        switch (this) {
            case MINING:
                return "Blocks mined";
            case FARMING:
                return "Crops harvested";
            case COMBAT:
                return "Mobs killed";
            case FORAGING:
                return "Logs chopped";
            case DIGGING:
                return "Blocks dug";
            default:
                return "Catches";
        }
    }

    public String bonus(int level) {
        switch (this) {
            case COMBAT:
                return "+" + level * 2 + "% damage to mobs";
            case FISHING:
                return "+" + level * 2 + "% Fishing XP";
            default:
                return "+" + level * 2 + " max mana";
        }
    }
}
