package com.skillshop;

import java.util.ArrayList;
import java.util.List;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.item.ItemAxe;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Takes far more of a tree than the axe of its tier. */
public final class Feller extends ItemAxe implements Ware, GearItems.Holder {
    private static final String[] NAMES = {"Bark Biter", "Copper Feller", "Frostgrain Axe", "Thicketcleaver", "Emberwood Feller", "Redwood Reaver", "Sunbough Feller", "Deepwood Feller", "Titan Feller",
        "Cometwood Axe", "Duskwood Feller", "Godforge Feller"};

    private final Gear base;
    private final String title;
    private final int ascended;

    private Feller(Gear base, int ascended, String title) {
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
            new Feller(Gear.at(Skill.FORAGING, tier), -1, NAMES[tier]);
        }
        for (int step = 0; step < ASCENDED.length; step++) {
            new Feller(Gear.at(Ware.ascendedBase(step), 3), step, ASCENDED[step] + " Feller");
        }
    }

    /** Logs per swing. */
    int logs() {
        return ascended < 0 ? 6 + base.tier() * 6 : 78 + ascended * 4;
    }

    @Override
    public Gear base() {
        return base;
    }

    @Override
    public Gear gear() {
        return base;
    }

    @Override
    public String family() {
        return "Felling axes";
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
        lines.add(EnumChatFormatting.GRAY + "Logs per Swing: " + EnumChatFormatting.GREEN + logs());
        lines.add("");
        lines.add(EnumChatFormatting.GOLD + "Perk: Timber");
        Gear.wrap(lines, "Brings down a whole stretch of the tree at once. Sneak for one log.");
        lines.add("");
        lines.add(base.rarity.chat + "" + EnumChatFormatting.BOLD + base.rarity.name() + " FELLING AXE");
        return lines;
    }
}
