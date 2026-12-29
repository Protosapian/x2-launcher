package com.skillshop;

public enum WeaponType {
    BOW("Bows", "SHORTBOW", "Bow", 0.8F, 10, "Rapid Fire", "Hold right click to keep firing. Never runs out of arrows.", 0),
    BATTLEAXE("Battleaxes", "BATTLEAXE", "Waraxe", 1.35F, -10, "Ground Slam", "Hits also cleave monsters next to the target. Right click slams the ground and hits everything within 5 blocks.", 30),
    DAGGER("Daggers", "DAGGER", "Dagger", 0.75F, 25, "Shadowstep", "Deals double damage from behind. Right click jumps behind the monster you are looking at.", 20),
    SPEAR("Spears", "SPEAR", "Spear", 1.05F, 0, "Lunge", "Hits pierce every monster in a line behind the target. Right click lunges forward.", 12),
    STAFF("Staffs", "STAFF", "Staff", 1.2F, 5, "Arcane Bolt", "Right click fires a bolt that reaches 28 blocks.", 6),
    GREATSWORD("Greatswords", "GREATSWORD", "Greatsword", 1.25F, 0, "Crescent", "Every third hit in a row lands for 2.5x damage. Right click cuts through everything within 9 blocks in front of you.", 25),
    TWINBLADES("Twinblades", "TWINBLADES", "Twinblades", 0.7F, 20, "Whirl", "Each hit in a row hurts 8% more, up to 80%. Right click spins and cuts everything within 4 blocks twice.", 18),
    JAVELIN("Javelins", "JAVELIN", "Javelin", 1.0F, 5, "Impale", "Right click throws it for 2.5x damage. It bursts and hits everything within 3 blocks of the target too.", 9),
    TOME("Tomes", "TOME", "Tome", 1.1F, 0, "Starfall", "Right click calls stars down on the spot you look at, up to 24 blocks away. Hits everything within 4 blocks.", 16),
    FLAIL("Flails", "FLAIL", "Flail", 1.15F, 0, "Drag", "Hits stagger monsters and slow them. Right click hits everything within 7 blocks and drags it to you.", 22),
    WARSCYTHE("War scythes", "WAR SCYTHE", "Warscythe", 1.1F, 10, "Reap", "Hits also cut everything next to the target. Right click sweeps a full circle of 6 blocks and heals you for every monster it hits.", 24),
    CHAKRAM("Chakrams", "CHAKRAM", "Chakram", 0.95F, 15, "Ricochet", "Right click throws a disc that jumps between up to 6 monsters, starting with the one you look at within 24 blocks.", 10),
    KATANA("Katanas", "KATANA", "Katana", 0.95F, 25, "Quickdraw", "Critical hits come often. Right click dashes forward and cuts everything on the way for 2x damage.", 16);

    public static final WeaponType[] ALL = values();

    public final String family;
    public final String title;
    public final String ascended;
    public final float power;
    public final int crit;
    public final String ability;
    public final String text;
    public final int mana;

    WeaponType(String family, String title, String ascended, float power, int crit, String ability, String text, int mana) {
        this.family = family;
        this.title = title;
        this.ascended = ascended;
        this.power = power;
        this.crit = crit;
        this.ability = ability;
        this.text = text;
        this.mana = mana;
    }
}
