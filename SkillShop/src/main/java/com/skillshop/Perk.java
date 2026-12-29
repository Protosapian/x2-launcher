package com.skillshop;

public enum Perk {
    VEIN("Vein Miner", "Mining an ore breaks the connected vein."),
    SMELT("Molten Touch", "Drops come out already smelted."),
    AREA("Wide Swing", "Breaks a 3x3 area. Sneak for one block."),
    HUGE_AREA("Earthmover", "Breaks a 5x5 area. Sneak for one block."),
    TREE("Treefeller", "Chops the whole tree. Sneak for one log."),
    HARVEST("Reaper", "Right-click ripe crops to harvest and replant a %dx%d area."),
    FROST("Frostbite", "Hits slow enemies for 3 seconds."),
    LIFESTEAL("Bloodthirst", "Heals you for 10% of the damage you deal."),
    TUNNEL("Tunnel Bore", "Bores a 3x3 tunnel 5 blocks deep. Sneak for one block."),
    MEGA_TUNNEL("Devour Stone", "Bores a 5x5 tunnel 5 blocks deep. Sneak for one block."),
    ERASER("Eraser", "Rubs out a 5x5 tunnel 6 blocks deep. Sneak for one block."),
    LIGHTSPEED("Lightspeed", "Vaporises a 7x7 tunnel 4 blocks deep. Sneak for one block."),
    TELEKINESIS("Telekinesis", "Drops go straight into your inventory."),
    STARBLESSED("Starblessed", "+20% skill XP while using this tool."),
    DUPLICATION("Duplication Glitch", "20% chance to triple your drops."),
    DOUBLE_TAP("Double Tap Glitch", "20% chance to deal triple damage."),
    SHARD_HUNGER("Ancient Hunger", "Relic shards drop 3x as often."),
    MASTERPIECE("Masterpiece", "1.4x skill XP, 3x relic shards and a 20% chance to triple your drops."),
    SPECTRUM("Full Spectrum", "1.6x skill XP, 5x relic shards and a 40% chance to triple your drops."),
    HELLBORE("Hellbore", "Melts a 7x7 tunnel 4 blocks deep. Drops come out smelted. Sneak for one block."),
    STORMBORE("Stormbore", "Blasts a 7x7 tunnel 5 blocks deep. Sneak for one block."),
    TIMEBORE("Timebore", "Erases a 7x7 tunnel 6 blocks deep. Sneak for one block."),
    VOIDBORE("Voidbore", "Deletes a 7x7 tunnel 7 blocks deep. Sneak for one block."),
    GENESIS_BORE("Worldbore", "Unmakes a 9x9 tunnel 5 blocks deep. Sneak for one block."),
    HELLFIRE("Hellfire", "1.8x skill XP, 6x relic shards and a 45% chance to triple your drops."),
    EYE_OF_THE_STORM("Eye of the Storm", "2x skill XP, 7x relic shards and a 50% chance to triple your drops."),
    TIME_WARP("Time Warp", "2.2x skill XP, 8x relic shards and a 55% chance to triple your drops."),
    EVENT_HORIZON("Event Horizon", "2.4x skill XP, 10x relic shards and a 60% chance to triple your drops."),
    CREATION("Creation", "2.7x skill XP, 12x relic shards and a 70% chance to triple your drops."),
    COLOSSAL_BORE("Colossal Bore", "Devours a 9x9 tunnel 6 blocks deep. Sneak for one block."),
    STARBORE("Starbore", "Burns a 9x9 tunnel 7 blocks deep. Sneak for one block."),
    INFINITY_BORE("Infinity Bore", "Erases an 11x11 tunnel 6 blocks deep. Sneak for one block."),
    DRAGONHEART("Dragonheart", "3x skill XP, 14x relic shards and a 72% chance to triple your drops."),
    SPECTRAL("Spectral", "3.2x skill XP, 16x relic shards and a 74% chance to triple your drops."),
    COSMIC("Cosmic", "3.4x skill XP, 18x relic shards and a 76% chance to triple your drops."),
    VIRULENCE("Virulence", "3.6x skill XP, 20x relic shards and a 78% chance to triple your drops."),
    SUNFIRE("Sunfire", "3.8x skill XP, 22x relic shards and a 80% chance to triple your drops."),
    MOONTIDE("Moontide", "4x skill XP, 24x relic shards and a 82% chance to triple your drops."),
    RADIANCE("Radiance", "4.3x skill XP, 26x relic shards and a 84% chance to triple your drops."),
    TRANSCENDENCE("Transcendence", "4.6x skill XP, 28x relic shards and a 86% chance to triple your drops."),
    ENTROPY("Entropy", "5x skill XP, 30x relic shards and a 90% chance to triple your drops."),
    INFINITE("Infinite", "6x skill XP, 40x relic shards and always triples your drops."),
    OVERDRIVE("Overdrive", "Gain Haste III for 15 seconds.", 60),
    SHOCKWAVE("Shockwave", "Hits every mob within 5 blocks and knocks them back.", 40),
    BLINK("Blink", "Teleport 8 blocks in the direction you look.", 35),
    BLIZZARD("Blizzard", "Freezes every monster within 10 blocks for 5 seconds and hits them.", 60),
    STORM("Stormcall", "Strikes up to 6 nearby monsters with lightning.", 70),
    CATACLYSM("Cataclysm", "Teleport 8 blocks, then blast everything around you.", 90),
    STARFALL("Starfall", "Calls a meteor onto the spot you are looking at, up to 30 blocks away.", 100),
    FRACTURE("Fracture", "Slashes up to 8 monsters within 12 blocks three times each.", 120),
    SOULREND("Soulrend", "Drags in every monster within 14 blocks, crushes them and heals 1 heart for each.", 140),
    FINAL_STROKE("Final Stroke", "Draws a line 40 blocks long that cuts through every monster on it.", 160),
    REFRACTION("Refraction", "Fires a beam of light into every monster within 24 blocks. Each hit heals 1 heart.", 200),
    ERUPTION("Eruption", "Erupts fire under every monster within 16 blocks and sets them alight.", 220),
    THUNDERSTORM("Thunderstorm", "Lightning chains through up to 12 monsters within 20 blocks.", 260),
    TIME_STOP("Time Stop", "Freezes every monster within 20 blocks for 6 seconds, then hits them all at once.", 300),
    BLACK_HOLE("Black Hole", "Pulls every monster within 20 blocks into one point and crushes them.", 340),
    BIG_BANG("Big Bang", "Obliterates every monster within 30 blocks and fully heals you.", 400),
    DRAGON_BREATH("Dragon Breath", "Breathes a cone of dragonfire 20 blocks ahead, burning every monster in it.", 440),
    SOUL_STORM("Soul Storm", "Spirits hunt up to 20 monsters within 24 blocks and drain their life into you.", 480),
    STARBURST("Starburst", "Detonates a star above you that rains damage on every monster within 28 blocks.", 520),
    PLAGUE("Plague", "Poisons and withers every monster within 24 blocks and hits them hard.", 560),
    SOLAR_FLARE("Solar Flare", "Burns every monster within 32 blocks with sunlight from the sky.", 600),
    ECLIPSE("Eclipse", "Blinds every monster within 32 blocks and strikes them from the shadows.", 640),
    CRYSTAL_STORM("Crystal Storm", "Fires crystal shards into every monster within 32 blocks, five hits each.", 680),
    ASCENSION("Ascension", "Lifts you into the sky, shields you, then smites every monster within 32 blocks.", 720),
    CHAOS_RIFT("Chaos Rift", "Tears open a rift that blasts, burns, freezes and launches every monster within 36 blocks.", 760),
    REALITY_BREAK("Reality Break", "Shatters reality: every monster within 48 blocks is struck down and erased. Fully heals you and grants godlike power.", 800);

    public final String title;
    public final String text;
    public final int mana;

    Perk(String title, String text) {
        this(title, text, 0);
    }

    Perk(String title, String text, int mana) {
        this.title = title;
        this.text = text;
        this.mana = mana;
    }
}
