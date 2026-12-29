package com.skillshop;

import java.util.ArrayList;
import java.util.List;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Sickles cut one block further than the hoe of their tier. Reapers also bring in more Pollen. */
public final class Scythe extends GearItems.Hoe implements Ware {
    private static final String[] SICKLES = {"Gleaner's Sickle", "Copper Sickle", "Frostcut Sickle", "Briar Sickle", "Kindling Sickle", "Crimson Sickle", "Noonday Sickle", "Fathom Sickle", "Titan Sickle",
        "Harvest Comet", "Duskreaper", "Godforge Sickle"};
    private static final int SCYTHE_SLOT = 1;

    private final String title;
    private final int ascended;

    private Scythe(Gear base, int ascended, String title) {
        super(base, base.material);
        this.ascended = ascended;
        this.title = title;
        setMaxDamage(0);
        setCreativeTab(CreativeTabs.tabTools);
        setUnlocalizedName(SkillShop.MODID + "." + Ware.id(title));
        GameRegistry.registerItem(this, Ware.id(title));
        Ware.ALL.add(this);
    }

    static void registerSickles() {
        for (int tier = 0; tier < SICKLES.length; tier++) {
            new Scythe(Gear.at(Skill.FARMING, tier), -1, SICKLES[tier]);
        }
    }

    static void registerAscended() {
        for (int step = 0; step < ASCENDED.length; step++) {
            new Scythe(Gear.at(Ware.ascendedBase(step), SCYTHE_SLOT), step, ASCENDED[step] + " Reaper");
        }
    }

    /** Share of extra Pollen. */
    public static double pollen(ItemStack held) {
        return held != null && held.getItem() instanceof Scythe ? Math.max(0, ((Scythe) held.getItem()).ascended + 1) * 0.1 : 0;
    }

    @Override
    int radius() {
        return gear().harvestRadius() + (ascended < 0 ? 1 : Math.min(3, ascended / 5));
    }

    @Override
    public Gear base() {
        return gear();
    }

    @Override
    public String family() {
        return ascended < 0 ? "Sickles" : "Reapers";
    }

    @Override
    public int step() {
        return ascended;
    }

    @Override
    public String title() {
        return title;
    }

    @Override
    public int level() {
        return ascended < 0 ? gear().level : ASCENDED_LEVELS[ascended];
    }

    @Override
    public int price() {
        return ascended < 0 ? gear().price * 2 : ASCENDED_PRICES[ascended];
    }

    @Override
    public String getItemStackDisplayName(ItemStack stack) {
        return title;
    }

    @Override
    public boolean hasEffect(ItemStack stack) {
        return ascended >= 5 || title.startsWith("Godforge") || stack.isItemEnchanted();
    }

    @Override
    public List<String> lore() {
        List<String> lines = new ArrayList<String>();
        int size = radius() * 2 + 1;
        lines.add(EnumChatFormatting.GRAY + "Harvest Area: " + EnumChatFormatting.GREEN + size + "x" + size);
        if (ascended >= 0) {
            lines.add(EnumChatFormatting.GRAY + "Pollen: " + EnumChatFormatting.YELLOW + "+" + (ascended + 1) * 10 + "%");
        }
        lines.add("");
        lines.add(EnumChatFormatting.GOLD + "Ability: Harvest" + EnumChatFormatting.YELLOW + EnumChatFormatting.BOLD + " RIGHT CLICK");
        Gear.wrap(lines, "Cuts and replants every ripe crop in reach.");
        lines.add("");
        lines.add(gear().rarity.chat + "" + EnumChatFormatting.BOLD + gear().rarity.name() + (ascended < 0 ? " SICKLE" : " REAPER"));
        return lines;
    }
}
