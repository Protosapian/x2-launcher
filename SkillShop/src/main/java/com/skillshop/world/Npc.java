package com.skillshop.world;

import net.minecraft.util.EnumChatFormatting;

/** Merchants in the plaza. The tab is the Skill Shop page each one opens. */
public enum Npc {
    WEAPONS("Brannoc", "Weapons & Tools", 1, 3, "Steel, drills, axes. If it has an edge, I sell it."),
    ARSENAL("Sable", "Arsenal", Npc.ARSENAL_TAB, 3, "Bows, daggers, hammers, gadgets. Anything that is not a boring sword."),
    ARMOR("Isolde", "Armor", 3, 1, "You'll want something thicker than that shirt."),
    RELICS("Orin the Grey", "Relics", 2, 2, "Bring me shards and I will bring you wonders."),
    SELL("Tamsin", "Buys Anything", 5, 0, "Empty those pockets, I pay in coin."),
    GEAR("Hask", "Buys Armor & Weapons", 14, 3, "Old blade? Dented helm? I pay a quarter of what it cost."),
    GEMSMITH("Marlow", "Reforges Gems", 15, 1, "A rough stone is a promise. Let me keep it."),
    VAULT("Goldwin", "Vaults", 8, 1, "Nothing has ever gone missing from my vaults."),
    TRAINER("Master Ryke", "Skill Trainer", 7, 4, "Coin buys lessons. Sweat is on the house."),
    KITS("Pell", "Loadouts", 9, 0, "Swap your whole kit in one breath."),
    PETS("Juniper", "Pet Keeper", 19, 0, "Feed them, walk them, and they will fight for you."),
    GUIDE("Wren", "Guide & Quests", -1, 2, "");

    public static final int ARSENAL_TAB = 10;

    public final String title;
    public final String role;
    public final int tab;
    public final int profession;
    public final String line;

    Npc(String title, String role, int tab, int profession, String line) {
        this.title = title;
        this.role = role;
        this.tab = tab;
        this.profession = profession;
        this.line = line;
    }

    String label() {
        return EnumChatFormatting.YELLOW + title + EnumChatFormatting.GRAY + " - " + EnumChatFormatting.AQUA + role;
    }
}
