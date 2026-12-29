package com.skillshop;

import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumParticleTypes;

public enum Element {
    NONE("", "", EnumChatFormatting.WHITE, EnumParticleTypes.CRIT),
    FROST("Frostbite", "Hits slow monsters to a crawl for 3 seconds.", EnumChatFormatting.AQUA, EnumParticleTypes.SNOW_SHOVEL),
    VENOM("Venom", "Hits poison and weaken monsters for 5 seconds.", EnumChatFormatting.GREEN, EnumParticleTypes.VILLAGER_HAPPY),
    FIRE("Ignite", "Hits burn monsters for 10% extra damage.", EnumChatFormatting.GOLD, EnumParticleTypes.FLAME),
    LIFE("Leech", "Hits heal you for 5% of the damage dealt.", EnumChatFormatting.RED, EnumParticleTypes.REDSTONE),
    STORM("Static", "Hits have a 20% chance to strike lightning for double damage.", EnumChatFormatting.YELLOW, EnumParticleTypes.FIREWORKS_SPARK),
    VOID("Rend", "Hits have a 12% chance to tear through reality for triple damage.", EnumChatFormatting.DARK_PURPLE, EnumParticleTypes.PORTAL);

    public final String title;
    public final String text;
    public final EnumChatFormatting chat;
    public final EnumParticleTypes particle;

    Element(String title, String text, EnumChatFormatting chat, EnumParticleTypes particle) {
        this.title = title;
        this.text = text;
        this.chat = chat;
        this.particle = particle;
    }
}
