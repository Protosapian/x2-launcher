package com.skillshop;

import java.util.List;
import net.minecraft.block.BlockStainedGlassPane;
import net.minecraft.block.state.IBlockState;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.InventoryPlayer;
import net.minecraft.init.Blocks;
import net.minecraft.item.EnumDyeColor;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Gems grow as stained glass panes, one pane color each. The rarer ones have blocks of their own. */
public enum Gem {
    AMBER("Amber", EnumDyeColor.ORANGE, EnumChatFormatting.GOLD, 0, 90, 10, 15),
    TOPAZ("Topaz", EnumDyeColor.YELLOW, EnumChatFormatting.YELLOW, 1, 130, 16, 30),
    AMETHYST("Amethyst", EnumDyeColor.PURPLE, EnumChatFormatting.DARK_PURPLE, 1, 150, 18, 45),
    JADE("Jade", EnumDyeColor.LIME, EnumChatFormatting.GREEN, 2, 200, 24, 90),
    SAPPHIRE("Sapphire", EnumDyeColor.LIGHT_BLUE, EnumChatFormatting.BLUE, 3, 260, 32, 180),
    RUBY("Ruby", EnumDyeColor.RED, EnumChatFormatting.RED, 4, 380, 44, 350),
    AQUAMARINE("Aquamarine", EnumDyeColor.CYAN, EnumChatFormatting.DARK_AQUA, 5, 460, 56, 700),
    OPAL("Opal", EnumDyeColor.WHITE, EnumChatFormatting.WHITE, 6, 600, 72, 1200),
    ROSE_QUARTZ("Rose Quartz", EnumDyeColor.PINK, EnumChatFormatting.LIGHT_PURPLE, 8, 900, 100, 2200),
    ONYX("Onyx", EnumDyeColor.BLACK, EnumChatFormatting.GRAY, 10, 1400, 140, 4000),
    ZIRCON("Zircon", EnumDyeColor.SILVER, EnumChatFormatting.WHITE, 18, 2100, 170, 4800),
    TANZANITE("Tanzanite", EnumDyeColor.BLUE, EnumChatFormatting.BLUE, 20, 2700, 200, 6000),
    ALEXANDRITE("Alexandrite", EnumDyeColor.GREEN, EnumChatFormatting.DARK_GREEN, 22, 3400, 240, 7500),
    BLACK_OPAL("Black Opal", EnumDyeColor.GRAY, EnumChatFormatting.DARK_AQUA, 25, 4200, 290, 9500),
    PAINITE("Painite", EnumDyeColor.BROWN, EnumChatFormatting.DARK_RED, 28, 5000, 340, 11500),
    MUSGRAVITE("Musgravite", EnumDyeColor.MAGENTA, EnumChatFormatting.LIGHT_PURPLE, 32, 6000, 400, 14000),
    PROTO_CRYSTAL("Proto Crystal", null, EnumChatFormatting.AQUA, 0, 6000, 800, 100000),
    // Everything from here on is a GemBlock, numbered in this order.
    PERIDOT("Peridot", null, EnumChatFormatting.GREEN, 33, 6500, 1000, 17000),
    GARNET("Garnet", null, EnumChatFormatting.DARK_RED, 35, 7000, 1200, 20000),
    MORGANITE("Morganite", null, EnumChatFormatting.GOLD, 37, 7600, 1400, 24000),
    KUNZITE("Kunzite", null, EnumChatFormatting.LIGHT_PURPLE, 39, 8200, 1700, 28000),
    BENITOITE("Benitoite", null, EnumChatFormatting.BLUE, 41, 8800, 2000, 33000),
    GRANDIDIERITE("Grandidierite", null, EnumChatFormatting.DARK_AQUA, 42, 9400, 2300, 38000),
    RED_BERYL("Red Beryl", null, EnumChatFormatting.RED, 44, 10000, 2600, 44000),
    PARAIBA("Paraiba", null, EnumChatFormatting.AQUA, 45, 10800, 3000, 51000),
    SUNSTONE("Sunstone", null, EnumChatFormatting.YELLOW, 47, 11600, 3400, 59000),
    TAAFFEITE("Taaffeite", null, EnumChatFormatting.DARK_PURPLE, 48, 12400, 3900, 68000),
    IOLITE("Iolite", null, EnumChatFormatting.BLUE, 50, 13200, 4400, 78000),
    STAR_DIAMOND("Star Diamond", null, EnumChatFormatting.WHITE, 52, 14000, 5000, 90000);

    public static final Gem[] ALL = values();
    /** The best gem a drill other than the Drill of All Gems can cut. */
    public static final Gem BEST = STAR_DIAMOND;
    /** A gem's item damage counts how often it was reforged. */
    public static final int BEST_GRADE = 3;
    private static final String[] GRADES = {"", "Fine ", "Flawless ", "Perfect "};
    private static final double[] WORTH = {1, 1.3, 1.65, 2.1}, REFORGE_COST = {0.1, 0.15, 0.2};

    public final String title;
    private final EnumDyeColor pane;
    public final EnumChatFormatting chat;
    /** Lowest drill tier that can cut it. */
    public final int tier;
    public final int strength;
    public final int xp;
    public final double price;
    public Item item;

    Gem(String title, EnumDyeColor pane, EnumChatFormatting chat, int tier, int strength, int xp, double price) {
        this.title = title;
        this.pane = pane;
        this.chat = chat;
        this.tier = tier;
        this.strength = strength;
        this.xp = xp;
        this.price = price;
    }

    static void register() {
        for (Gem gem : ALL) {
            gem.item = new Item() {
                @Override
                public String getItemStackDisplayName(ItemStack stack) {
                    return gem.chat + GRADES[grade(stack)] + gem.title;
                }

                @Override
                public void addInformation(ItemStack stack, EntityPlayer player, List<String> lines, boolean advanced) {
                    lines.add(EnumChatFormatting.GRAY + "Sells for " + EnumChatFormatting.GOLD + String.format("%,d coins", (int) gem.worth(grade(stack))));
                    lines.add(EnumChatFormatting.GRAY + "Reforged " + EnumChatFormatting.WHITE + grade(stack) + "/" + BEST_GRADE);
                    lines.add("");
                    lines.add(gem.chat + "" + EnumChatFormatting.BOLD + GRADES[grade(stack)].toUpperCase() + "GEM");
                }

                @Override
                public boolean hasEffect(ItemStack stack) {
                    return grade(stack) == BEST_GRADE;
                }
            }.setHasSubtypes(true).setUnlocalizedName(SkillShop.MODID + "." + gem.id()).setCreativeTab(CreativeTabs.tabMaterials);
            GameRegistry.registerItem(gem.item, gem.id());
        }
    }

    public static int grade(ItemStack stack) {
        return Math.max(0, Math.min(BEST_GRADE, stack.getItemDamage()));
    }

    /** Null for anything that is not a gem. */
    public static Gem of(ItemStack stack) {
        for (Gem gem : ALL) {
            if (stack != null && stack.getItem() == gem.item) {
                return gem;
            }
        }
        return null;
    }

    public static int count(InventoryPlayer inventory, Item gem) {
        int count = 0;
        for (ItemStack stack : inventory.mainInventory) {
            count += stack != null && stack.getItem() == gem ? stack.stackSize : 0;
        }
        return count;
    }

    public double worth(int grade) {
        return Math.floor(price * WORTH[grade]);
    }

    /** Coins to raise a whole stack by one grade, or 0 if it is not a gem or cannot go higher. */
    public static int reforgeCost(ItemStack stack) {
        Gem gem = of(stack);
        return gem == null || grade(stack) == BEST_GRADE ? 0 : (int) Math.ceil(gem.price * REFORGE_COST[grade(stack)]) * stack.stackSize;
    }

    public String id() {
        return name().toLowerCase();
    }

    /** Weakest drill that cuts this gem. */
    public String drill() {
        if (this == PROTO_CRYSTAL) {
            return Tool.allGems.title();
        }
        for (Ware ware : Ware.ALL) {
            if (ware instanceof Tool && ((Tool) ware).kind == Tool.Kind.DRILL && ware != Tool.allGems && Tool.drillPower(new ItemStack((Item) ware)) == tier) {
                return ware.title();
            }
        }
        return tier < Gear.PER_SKILL ? Gear.at(Skill.MINING, tier).title : Gear.at(Relic.ALL[tier - Gear.PER_SKILL], 0).title;
    }

    /** Null for any block that is not a gem. */
    public static Gem of(IBlockState state) {
        if (state.getBlock() == ProtoCrystal.block) {
            return PROTO_CRYSTAL;
        }
        if (state.getBlock() == GemBlock.block) {
            return ALL[PERIDOT.ordinal() + state.getValue(GemBlock.KIND)];
        }
        if (state.getBlock() == Blocks.stained_glass_pane) {
            for (Gem gem : ALL) {
                if (gem.pane != null && gem.pane == state.getValue(BlockStainedGlassPane.COLOR)) {
                    return gem;
                }
            }
        }
        return null;
    }
}
