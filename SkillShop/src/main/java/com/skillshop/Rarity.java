package com.skillshop;

import net.minecraft.util.EnumChatFormatting;

public enum Rarity {
    COMMON(EnumChatFormatting.WHITE, 0xFFB8B8C0),
    UNCOMMON(EnumChatFormatting.GREEN, 0xFF55D65A),
    RARE(EnumChatFormatting.BLUE, 0xFF5B74F0),
    EPIC(EnumChatFormatting.DARK_PURPLE, 0xFFA63CE0),
    LEGENDARY(EnumChatFormatting.GOLD, 0xFFFFAA1E),
    MYTHIC(EnumChatFormatting.LIGHT_PURPLE, 0xFFFF6BE8),
    DIVINE(EnumChatFormatting.AQUA, 0xFF5CF2FF),
    ANCIENT(EnumChatFormatting.DARK_RED, 0xFFC0392B),
    SUPREME(EnumChatFormatting.YELLOW, 0xFFFFF27A),
    TRANSCENDENT(EnumChatFormatting.RED, 0xFFFF3B6B),
    CELESTIAL(EnumChatFormatting.AQUA, 0xFF7FE8FF),
    COSMIC(EnumChatFormatting.LIGHT_PURPLE, 0xFFD27BFF),
    INFINITE(EnumChatFormatting.GOLD, 0xFFFFD700);

    public final EnumChatFormatting chat;
    public final int color;

    Rarity(EnumChatFormatting chat, int color) {
        this.chat = chat;
        this.color = color;
    }
}
