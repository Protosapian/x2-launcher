package com.skillshop.world;

import com.skillshop.Gem;
import com.skillshop.SellPrices;
import com.skillshop.Skill;
import net.minecraft.init.Blocks;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;

/** Lifetime totals per resource. Each tier pays out once and adds skill XP for good. */
public enum Collection {
    COBBLESTONE("Cobblestone", Skill.MINING, 1, 1, Item.getItemFromBlock(Blocks.cobblestone), "stone", "cobblestone", "mossy_cobblestone"),
    COAL("Coal", Skill.MINING, 1, 0.5, Items.coal, "coal_ore"),
    IRON("Iron", Skill.MINING, 3, 0.5, Items.iron_ingot, "iron_ore"),
    LAPIS("Lapis", Skill.MINING, 6, 0.5, Item.getItemFromBlock(Blocks.lapis_ore), "lapis_ore"),
    GOLD("Gold", Skill.MINING, 6, 0.5, Items.gold_ingot, "gold_ore"),
    REDSTONE("Redstone", Skill.MINING, 12, 0.5, Items.redstone, "redstone_ore"),
    DIAMOND("Diamond", Skill.MINING, 17, 0.5, Items.diamond, "diamond_ore"),
    PRISMARINE("Prismarine", Skill.MINING, 22, 0.5, Item.getItemFromBlock(Blocks.prismarine), "prismarine"),
    EMERALD("Emerald", Skill.MINING, 28, 0.5, Items.emerald, "emerald_ore"),
    OBSIDIAN("Obsidian", Skill.MINING, 35, 0.4, Item.getItemFromBlock(Blocks.obsidian), "obsidian"),
    AMBER(Gem.AMBER, 1),
    TOPAZ(Gem.TOPAZ, 4),
    AMETHYST(Gem.AMETHYST, 5),
    JADE(Gem.JADE, 8),
    SAPPHIRE(Gem.SAPPHIRE, 12),
    RUBY(Gem.RUBY, 18),
    AQUAMARINE(Gem.AQUAMARINE, 24),
    OPAL(Gem.OPAL, 32),
    ROSE_QUARTZ(Gem.ROSE_QUARTZ, 45),
    ONYX(Gem.ONYX, 72),
    ZIRCON(Gem.ZIRCON, 78),
    TANZANITE(Gem.TANZANITE, 88),
    ALEXANDRITE(Gem.ALEXANDRITE, 98),
    BLACK_OPAL(Gem.BLACK_OPAL, 130),
    PAINITE(Gem.PAINITE, 160),
    MUSGRAVITE(Gem.MUSGRAVITE, 200),
    PERIDOT(Gem.PERIDOT, 255),
    GARNET(Gem.GARNET, 340),
    MORGANITE(Gem.MORGANITE, 440),
    KUNZITE(Gem.KUNZITE, 500),
    BENITOITE(Gem.BENITOITE, 500),
    GRANDIDIERITE(Gem.GRANDIDIERITE, 500),
    RED_BERYL(Gem.RED_BERYL, 600),
    PARAIBA(Gem.PARAIBA, 650),
    SUNSTONE(Gem.SUNSTONE, 750),
    TAAFFEITE(Gem.TAAFFEITE, 800),
    IOLITE(Gem.IOLITE, 900),
    STAR_DIAMOND(Gem.STAR_DIAMOND, 1000),
    PROTO_CRYSTAL(Gem.PROTO_CRYSTAL, 1000),
    WHEAT("Wheat", Skill.FARMING, 1, 4, Items.wheat, "wheat"),
    CARROT("Carrot", Skill.FARMING, 1, 4, Items.carrot, "carrots"),
    POTATO("Potato", Skill.FARMING, 3, 4, Items.potato, "potatoes"),
    MELON("Melon", Skill.FARMING, 4, 0.5, Items.melon, "melon_block"),
    PUMPKIN("Pumpkin", Skill.FARMING, 6, 0.5, Item.getItemFromBlock(Blocks.pumpkin), "pumpkin"),
    NETHER_WART("Nether Wart", Skill.FARMING, 10, 3, Items.nether_wart, "nether_wart"),
    HAY("Hay", Skill.FARMING, 12, 0.3, Item.getItemFromBlock(Blocks.hay_block), "hay_block");

    public static final Collection[] ALL = values();
    private static final int[] GOALS = {50, 250, 1000, 2500, 5000, 10000, 25000, 50000, 100000};
    public static final int TIERS = GOALS.length;

    public final String title;
    public final Skill skill;
    /** Contracts only ask for it from this skill level on. */
    public final int level;
    final double scale;
    private final Item icon;
    private final Gem gem;
    private final String[] blocks;

    Collection(String title, Skill skill, int level, double scale, Item icon, String... blocks) {
        this.title = title;
        this.skill = skill;
        this.level = level;
        this.scale = scale;
        this.icon = icon;
        this.gem = null;
        this.blocks = blocks;
    }

    Collection(Gem gem, int level) {
        title = gem.title;
        skill = Skill.MINING;
        this.level = level;
        scale = gem == Gem.PROTO_CRYSTAL ? 0.02 : 0.3;
        icon = null;
        this.gem = gem;
        blocks = new String[] {gem.id()};
    }

    static Collection of(String block) {
        for (Collection collection : ALL) {
            for (String name : collection.blocks) {
                if (name.equals(block)) {
                    return collection;
                }
            }
        }
        return null;
    }

    public ItemStack stack() {
        return new ItemStack(gem == null ? icon : gem.item);
    }

    double worth() {
        return SellPrices.of(stack());
    }

    public int goal(int tier) {
        return (int) Math.max(1, GOALS[tier] * scale);
    }

    public int tier(int count) {
        int tier = 0;
        while (tier < TIERS && count >= goal(tier)) {
            tier++;
        }
        return tier;
    }

    public int coins(int tier) {
        return (int) Math.min(50000000, 100 * (tier + 1) * (tier + 1) + goal(tier) * worth() / 4);
    }

    /** Dust or Pollen. */
    public int tokens(int tier) {
        return 40 * (tier + 1) * (tier + 1);
    }
}
