package com.skillshop.world;

import com.skillshop.Skill;
import com.skillshop.SkillData;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.entity.player.EntityPlayer;

/** Endless side jobs, picked from the best paid ones a player can do. A new one starts as soon as the last is done. */
public enum Job {
    CROPS("Harvest ripe crops", Skill.FARMING, 1, null, "crop", 60, 200),
    COWS("Hunt Cows at the farm", Skill.COMBAT, 1, Mob.COW, null, 10, 100),
    UNDEAD("Slay the Restless Dead", Skill.COMBAT, 1, Mob.ZOMBIE, null, 15, 250),
    LOGS("Chop logs", Skill.FORAGING, 1, null, "log", 40, 250),
    COAL("Mine coal", Skill.MINING, 1, null, "coal_ore", 30, 300),
    PUMPKINS("Gather pumpkins", Skill.FARMING, 4, null, "pumpkin", 20, 350),
    BANDITS("Slay Timberwild Bandits", Skill.COMBAT, 4, Mob.BANDIT, null, 15, 500),
    IRON("Mine iron", Skill.MINING, 4, null, "iron_ore", 40, 600),
    TIMBER("Fill a timber order", Skill.FORAGING, 10, null, "log", 150, 1500),
    HARVEST("Bring in a big harvest", Skill.FARMING, 10, null, "crop", 300, 1500),
    GNAWERS("Slay Tunnel Gnawers", Skill.COMBAT, 8, Mob.RAT, null, 25, 1200),
    SPIDERS("Slay Webspinners", Skill.COMBAT, 9, Mob.SPIDER, null, 25, 1500),
    GOLD("Mine gold", Skill.MINING, 6, null, "gold_ore", 40, 1500),
    CRAWLERS("Slay Venom Crawlers", Skill.COMBAT, 12, Mob.CRAWLER, null, 30, 2500),
    REDSTONE("Mine redstone", Skill.MINING, 12, null, "redstone_ore", 50, 3000),
    GUARDS("Slay Deepvein Sentinels", Skill.COMBAT, 18, Mob.GUARD, null, 30, 5000),
    DIAMOND("Mine diamonds", Skill.MINING, 17, null, "diamond_ore", 40, 8000),
    STALKERS("Slay Snow Stalkers", Skill.COMBAT, 24, Mob.STALKER, null, 30, 8000),
    EMERALD("Mine emeralds", Skill.MINING, 28, null, "emerald_ore", 40, 20000),
    WARDENS("Break Crystal Wardens", Skill.COMBAT, 30, Mob.CRYSTAL, null, 30, 20000),
    WISPS("Slay Cinder Wisps", Skill.COMBAT, 42, Mob.WISP, null, 30, 50000),
    KNIGHTS("Slay Ash Knights", Skill.COMBAT, 46, Mob.KNIGHT, null, 40, 90000),
    HERALDS("Slay Void Heralds", Skill.COMBAT, 72, Mob.HERALD, null, 40, 500000),
    AMBER("Cut Amber", Skill.MINING, 1, null, "amber", 30, 700),
    AMETHYST("Cut Amethyst", Skill.MINING, 4, null, "amethyst", 30, 1600),
    SAPPHIRE("Cut Sapphires", Skill.MINING, 10, null, "sapphire", 35, 6000),
    AQUAMARINE("Cut Aquamarine", Skill.MINING, 20, null, "aquamarine", 40, 25000),
    ROSE_QUARTZ("Cut Rose Quartz", Skill.MINING, 42, null, "rose_quartz", 40, 90000),
    ONYX("Cut Onyx", Skill.MINING, 70, null, "onyx", 50, 250000),
    LURKERS("Slay Bog Lurkers", Skill.COMBAT, 33, Mob.LURKER, null, 30, 28000),
    WITCHES("Hunt Fen Witches", Skill.COMBAT, 35, Mob.WITCH, null, 25, 32000),
    RAIDERS("Slay Sunscar Raiders", Skill.COMBAT, 55, Mob.RAIDER, null, 40, 160000),
    ARCHERS("Slay Tomb Archers", Skill.COMBAT, 57, Mob.TOMB, null, 40, 180000),
    HUSKS("Slay Starborn Husks", Skill.COMBAT, 110, Mob.HUSK, null, 40, 2500000),
    COMETS("Slay Comet Archers", Skill.COMBAT, 120, Mob.COMET, null, 40, 3000000),
    ZIRCON("Cut Zircon", Skill.MINING, 55, null, "zircon", 40, 220000),
    TANZANITE("Cut Tanzanite", Skill.MINING, 75, null, "tanzanite", 50, 450000),
    ALEXANDRITE("Cut Alexandrite", Skill.MINING, 95, null, "alexandrite", 50, 700000),
    BLACK_OPAL("Cut Black Opals", Skill.MINING, 125, null, "black_opal", 60, 1200000),
    PAINITE("Cut Painite", Skill.MINING, 155, null, "painite", 60, 1800000),
    MUSGRAVITE("Cut Musgravite", Skill.MINING, 195, null, "musgravite", 60, 3200000),
    LOOTERS("Slay Gem Looters", Skill.COMBAT, 26, Mob.LOOTER, null, 30, 14000),
    SMUGGLERS("Hunt Smugglers", Skill.COMBAT, 28, Mob.SMUGGLER, null, 30, 17000),
    REVENANTS("Break Stone Revenants", Skill.COMBAT, 88, Mob.REVENANT, null, 40, 900000),
    WRAITHS("Shatter Glass Wraiths", Skill.COMBAT, 150, Mob.WRAITH, null, 40, 5000000),
    PERIDOT("Cut Peridot", Skill.MINING, 255, null, "peridot", 60, 4500000),
    GARNET("Cut Garnet", Skill.MINING, 340, null, "garnet", 60, 5500000),
    MORGANITE("Cut Morganite", Skill.MINING, 440, null, "morganite", 60, 7000000),
    KUNZITE("Cut Kunzite", Skill.MINING, 500, null, "kunzite", 60, 8500000),
    BENITOITE("Cut Benitoite", Skill.MINING, 500, null, "benitoite", 60, 10000000),
    GRANDIDIERITE("Cut Grandidierite", Skill.MINING, 500, null, "grandidierite", 60, 12000000),
    RED_BERYL("Cut Red Beryl", Skill.MINING, 600, null, "red_beryl", 60, 15000000),
    PARAIBA("Cut Paraiba", Skill.MINING, 650, null, "paraiba", 60, 18000000),
    SUNSTONE("Cut Sunstone", Skill.MINING, 750, null, "sunstone", 60, 23000000),
    TAAFFEITE("Cut Taaffeite", Skill.MINING, 800, null, "taaffeite", 60, 28000000),
    IOLITE("Cut Iolite", Skill.MINING, 900, null, "iolite", 60, 35000000),
    STAR_DIAMOND("Cut Star Diamonds", Skill.MINING, 1000, null, "star_diamond", 60, 45000000),
    THIEF("Slay Honey Thieves", Skill.COMBAT, 15, Mob.THIEF, null, 40, 11200),
    LEAF_STALKER("Slay Leaf Stalkers", Skill.COMBAT, 12, Mob.LEAF_STALKER, null, 40, 8960),
    ROGUE("Slay Woodland Rogues", Skill.COMBAT, 13, Mob.ROGUE, null, 40, 9600),
    SAILOR("Slay Drowned Sailors", Skill.COMBAT, 65, Mob.SAILOR, null, 40, 304000),
    SIREN("Slay Reef Sirens", Skill.COMBAT, 67, Mob.SIREN, null, 40, 336000),
    FACET("Slay Facet Stalkers", Skill.COMBAT, 160, Mob.FACET, null, 40, 5440000),
    AUTOMATON("Slay Rusted Automatons", Skill.COMBAT, 170, Mob.AUTOMATON, null, 40, 6720000),
    SPORELING("Slay Sporelings", Skill.COMBAT, 240, Mob.SPORELING, null, 40, 12800000),
    THUNDER("Slay Thunder Archers", Skill.COMBAT, 300, Mob.THUNDER, null, 40, 20800000),
    STORMLING("Slay Storm Wisps", Skill.COMBAT, 310, Mob.STORMLING, null, 40, 22400000),
    GLACIAL("Slay Glacial Knights", Skill.COMBAT, 380, Mob.GLACIAL, null, 40, 35200000),
    MARROW("Slay Marrow Raiders", Skill.COMBAT, 460, Mob.MARROW, null, 40, 54400000),
    IDOL("Slay Temple Guardians", Skill.COMBAT, 540, Mob.IDOL, null, 40, 83200000),
    SERPENT("Slay Jungle Fangs", Skill.COMBAT, 545, Mob.SERPENT, null, 40, 80000000),
    BLOODBOUND("Slay Bloodbound", Skill.COMBAT, 640, Mob.BLOODBOUND, null, 40, 121600000),
    ARBITER("Slay Celestial Arbiters", Skill.COMBAT, 760, Mob.ARBITER, null, 40, 176000000),
    SPAWN("Slay Maw Spawns", Skill.COMBAT, 880, Mob.SPAWN, null, 40, 256000000),
    DEVOURER("Slay Hollow Devourers", Skill.COMBAT, 890, Mob.DEVOURER, null, 40, 272000000);

    public static final Job[] ALL = values();
    private static final int CHOICES = 7;

    public final String text;
    private final Skill skill;
    private final int level;
    public final Mob mob;
    public final String block;
    public final int goal;
    public final int coins;

    Job(String text, Skill skill, int level, Mob mob, String block, int goal, int coins) {
        this.text = text;
        this.skill = skill;
        this.level = level;
        this.mob = mob;
        this.block = block;
        this.goal = goal;
        this.coins = coins;
    }

    static Job pick(EntityPlayer player, Job last) {
        List<Job> open = new ArrayList<Job>();
        for (Job job : ALL) {
            if (job != last && Math.max(1, SkillData.level(player, job.skill)) >= job.level) {
                open.add(job);
            }
        }
        open.sort((a, b) -> a.coins - b.coins);
        int from = Math.max(0, open.size() - CHOICES);
        return open.get(from + player.getRNG().nextInt(open.size() - from));
    }
}
