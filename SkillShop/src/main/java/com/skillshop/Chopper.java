package com.skillshop;

import java.util.ArrayList;
import java.util.List;
import net.minecraft.block.Block;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.init.Blocks;
import net.minecraft.item.ItemAxe;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Clears melons, pumpkins and hay bales, which hoes cannot cut. */
public final class Chopper extends ItemAxe implements Ware, GearItems.Holder {
    private static final String[] NAMES = {"Rind Splitter", "Copper Chopper", "Frostrind Chopper", "Vinecutter", "Ember Chopper", "Crimson Chopper", "Sunrind Chopper", "Deepvine Chopper", "Titan Chopper",
        "Gourdfall", "Lanternbane", "Godforge Chopper"};

    private final Gear base;
    private final String title;
    private final int ascended;

    private Chopper(Gear base, int ascended, String title) {
        super(base.material);
        this.base = base;
        this.title = title;
        this.ascended = ascended;
        setMaxDamage(0);
        setCreativeTab(CreativeTabs.tabTools);
        setUnlocalizedName(SkillShop.MODID + "." + Ware.id(title));
        GameRegistry.registerItem(this, Ware.id(title));
        Ware.ALL.add(this);
    }

    static void register() {
        for (int tier = 0; tier < NAMES.length; tier++) {
            new Chopper(Gear.at(Skill.FARMING, tier), -1, NAMES[tier]);
        }
        for (int step = 0; step < ASCENDED.length; step++) {
            new Chopper(Gear.at(Ware.ascendedBase(step), 1), step, ASCENDED[step] + " Chopper");
        }
    }

    public static boolean cuts(Block block) {
        return block == Blocks.melon_block || block == Blocks.pumpkin || block == Blocks.hay_block;
    }

    int reach() {
        return ascended < 0 ? 1 + base.tier() / 2 : 7 + ascended / 4;
    }

    @Override
    public float getStrVsBlock(ItemStack stack, Block block) {
        return cuts(block) ? efficiencyOnProperMaterial : super.getStrVsBlock(stack, block);
    }

    @Override
    public Gear gear() {
        return base;
    }

    @Override
    public Gear base() {
        return base;
    }

    @Override
    public String family() {
        return "Choppers";
    }

    @Override
    public int step() {
        return ascended;
    }

    @Override
    public int level() {
        return ascended < 0 ? base.level : ASCENDED_LEVELS[ascended];
    }

    @Override
    public int price() {
        return ascended < 0 ? base.price : ASCENDED_PRICES[ascended];
    }

    @Override
    public String title() {
        return title;
    }

    @Override
    public String getItemStackDisplayName(ItemStack stack) {
        return title;
    }

    @Override
    public boolean hasEffect(ItemStack stack) {
        return ascended >= 0 || base.tier() == NAMES.length - 1 || super.hasEffect(stack);
    }

    @Override
    public List<String> lore() {
        List<String> lines = new ArrayList<String>();
        lines.add(EnumChatFormatting.GRAY + "Reach: " + EnumChatFormatting.GREEN + reach() + (reach() == 1 ? " block" : " blocks"));
        lines.add("");
        lines.add(EnumChatFormatting.GOLD + "Perk: Clean Sweep");
        Gear.wrap(lines, "Breaking a melon, pumpkin or hay bale takes every other one in reach. Sneak for one.");
        lines.add("");
        lines.add(base.rarity.chat + "" + EnumChatFormatting.BOLD + base.rarity.name() + " CHOPPER");
        return lines;
    }
}
