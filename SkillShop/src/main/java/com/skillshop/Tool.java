package com.skillshop;

import com.skillshop.world.Mining;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.block.Block;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.item.ItemPickaxe;
import net.minecraft.item.ItemStack;
import net.minecraft.item.ItemTool;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.world.World;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Hammers mine 3x3, multitools replace the pickaxe, axe and shovel, drills cut gems. Each matches the shop item of the same tier. */
public final class Tool extends ItemPickaxe implements Ware, GearItems.Holder {
    public enum Kind {
        HAMMER("Hammers", "Maul", "Heavy Swing", "Breaks 3x3, even inside the realm. Swings slower than a pickaxe. Sneak for one block.",
                "Mason's Hammer", "Copper Mallet", "Frosthammer", "Thornmaul", "Magma Hammer", "Crimson Maul", "Sunbreaker", "Abyssal Maul", "Titan Hammer", "Quasar Maul", "Voidcrusher", "Godforge Hammer"),
        MULTITOOL("Multitools", "Multitool", "All in One", "Works as a pickaxe, axe and shovel.",
                "Tinker's Multitool", "Copper Multitool", "Cobalt Multitool", "Ranger's Multitool", "Ember Multitool", "Crimson Multitool", "Solar Multitool", "Abyssal Multitool", "Titan Multitool", "Quasar Multitool", "Void Multitool", "Godforge Multitool"),
        PICKAXE("Pickaxes", "Pickaxe", "Honed Edge", "Mines ore faster than any drill of the same level. Cannot cut gems.",
                "Dawnsteel Pickaxe", "Abyssal Pickaxe", "Titan Pickaxe", "Comet Pickaxe", "Eventide Pickaxe", "Godforge Pickaxe", "Edenbreaker", "Soulpick", "Stardust Pickaxe", "Sunpiercer", "Moonsplitter", "Geode Pickaxe"),
        DRILL("Drills", "Drill", "Gem Cutter", "Cuts gems. Mines ore a little slower than a pickaxe. Sneak to cut one gem at a time.",
                "Hand Crank Drill", "Copper Drill", "Cobalt Drill", "Thornbit Drill", "Magma Drill", "Crimson Drill"),
        VEINPICK("Veinpicks", "Veinpick", "Follow the Vein", "Also mines touching ore of the same kind. A little slower than a pickaxe. Cannot cut gems. Sneak for one.",
                "Scrap Veinpick", "Copper Veinpick", "Rimevein", "Rootvein", "Cindervein", "Bloodvein", "Sunvein", "Abyssvein", "Titan Veinpick", "Starvein", "Hollowvein", "Godforge Veinpick");

        private final String family;
        private final String ascended;
        private final String perk;
        private final String text;
        private final String[] names;

        Kind(String family, String ascended, String perk, String text, String... names) {
            this.family = family;
            this.ascended = ascended;
            this.perk = perk;
            this.text = text;
            this.names = names;
        }
    }

    /** Crafted from the best gems and the best drill instead of bought. */
    public static Tool allGems;
    public static final int GEMS_NEEDED = 64;

    private static final Relic[] PICKAXE_RELICS = {Relic.GENESIS, Relic.PHANTOM, Relic.NEBULA, Relic.SOLAR, Relic.LUNAR, Relic.CRYSTAL};
    private static final int FIRST_PICKAXE = 6, FIRST_SHATTER = 6, ASCENDED_DRILL = Gear.PER_SKILL + Relic.ALL.length, ALL_GEMS_POWER = 80;

    public final Kind kind;
    /** Place in the ascended row, or -1. */
    public final int ascended;
    private final Gear base;
    private final String title;

    private Tool(Kind kind, Gear base, int ascended, String title) {
        super(((ItemTool) base.item).getToolMaterial());
        this.kind = kind;
        this.base = base;
        this.ascended = ascended;
        this.title = title;
        setMaxDamage(0);
        setCreativeTab(CreativeTabs.tabTools);
        setUnlocalizedName(SkillShop.MODID + "." + Ware.id(title));
        if (kind == Kind.MULTITOOL || isAllGems()) {
            setHarvestLevel("axe", toolMaterial.getHarvestLevel());
            setHarvestLevel("shovel", toolMaterial.getHarvestLevel());
            setHarvestLevel("pickaxe", toolMaterial.getHarvestLevel());
        }
    }

    public static void register() {
        for (Kind kind : Kind.values()) {
            for (int i = 0; i < kind.names.length && kind != Kind.VEINPICK; i++) {
                int tier = kind == Kind.PICKAXE ? i + FIRST_PICKAXE : i;
                new Tool(kind, tier < Gear.PER_SKILL ? Gear.at(Skill.MINING, tier) : Gear.at(PICKAXE_RELICS[tier - Gear.PER_SKILL], 0), -1, kind.names[i]).add();
            }
        }
    }

    public static void registerAscended() {
        for (Kind kind : Kind.values()) {
            for (int step = 0; step < ASCENDED.length && kind != Kind.VEINPICK; step++) {
                new Tool(kind, Gear.at(Ware.ascendedBase(step), 0), step, ASCENDED[step] + " " + kind.ascended).add();
            }
        }
        allGems = new Tool(Kind.DRILL, Gear.at(Ware.ascendedBase(ASCENDED.length), 0), ASCENDED.length, "Drill of All Gems");
        allGems.add();
    }

    static void registerVeinpicks() {
        for (int tier = 0; tier < Kind.VEINPICK.names.length; tier++) {
            new Tool(Kind.VEINPICK, Gear.at(Skill.MINING, tier), -1, Kind.VEINPICK.names[tier]).add();
        }
        for (int step = 0; step < ASCENDED.length; step++) {
            new Tool(Kind.VEINPICK, Gear.at(Ware.ascendedBase(step), 0), step, ASCENDED[step] + " " + Kind.VEINPICK.ascended).add();
        }
    }

    private boolean isAllGems() {
        return ascended == ASCENDED.length;
    }

    public static boolean isAllGems(ItemStack stack) {
        return stack != null && stack.getItem() == allGems;
    }

    /** What the Drill of All Gems is made from, besides the gems. */
    public static Ware secondBest() {
        return ALL.get(ALL.indexOf(allGems) - 1);
    }

    /** Only drills can cut gems. */
    public static boolean isDrill(ItemStack stack) {
        Tool tool = of(stack);
        Gear gear = Gear.of(stack);
        return tool != null ? tool.kind == Kind.DRILL : gear != null && gear.isDrill();
    }

    private void add() {
        GameRegistry.registerItem(this, Ware.id(title));
        ALL.add(this);
    }

    @Override
    public int level() {
        return ascended < 0 ? base.level : isAllGems() ? 1 : ASCENDED_LEVELS[ascended];
    }

    @Override
    public int price() {
        return ascended < 0 ? base.price : ASCENDED_PRICES[Math.min(ascended, ASCENDED_PRICES.length - 1)];
    }

    /** Blocks on each side of the one being mined on the realm map. */
    public int reach() {
        return ascended < 0 ? 1 : 2;
    }

    /** Climbs with every drill upgrade and sets all of its gem bonuses. */
    public static int drillPower(ItemStack stack) {
        Tool tool = of(stack);
        return isAllGems(stack) ? ALL_GEMS_POWER : tool != null && tool.ascended >= 0 ? ASCENDED_DRILL + tool.ascended : Gear.of(stack).tier();
    }

    /** Gem speed as a multiple of the drill's plain speed. */
    public static float gemSpeed(ItemStack stack) {
        return 1 + drillPower(stack) * 0.05F;
    }

    /** Extra coins for every gem cut, as a share of its price. */
    public static float gemBonus(ItemStack stack) {
        return drillPower(stack) * 0.03F;
    }

    static int gemChain(int power) {
        return power / 3;
    }

    static float shatterChance(int power) {
        return power < FIRST_SHATTER ? 0 : power * 0.005F;
    }

    static List<String> drillLore(int power) {
        List<String> lines = new ArrayList<String>();
        if (power < ALL_GEMS_POWER) {
            lines.add(EnumChatFormatting.GRAY + "Gem Speed: " + EnumChatFormatting.GREEN + "+" + power * 5 + "%");
        }
        lines.add(EnumChatFormatting.GRAY + "Gem Coins: " + EnumChatFormatting.GOLD + "+" + power * 3 + "%");
        lines.add(EnumChatFormatting.GRAY + "Gems per Cut: " + EnumChatFormatting.AQUA + (1 + gemChain(power)));
        if (power >= FIRST_SHATTER) {
            lines.add(EnumChatFormatting.GRAY + "Shatter: " + EnumChatFormatting.LIGHT_PURPLE + String.format("%.1f%%", shatterChance(power) * 100) + EnumChatFormatting.DARK_GRAY + " to cut a whole cluster");
        }
        return lines;
    }

    /** Extra touching ores a veinpick or an ascended pickaxe takes with it. */
    int chain() {
        return kind != Kind.VEINPICK ? 3 + ascended : ascended < 0 ? 1 + base.tier() / 2 : 8 + ascended;
    }

    /** Share of extra Dust. */
    public static double dust(ItemStack held) {
        Tool tool = of(held);
        return tool == null ? 0 : (tool.ascended + 1) * 0.1;
    }

    /** Ascended tools share one base, so the set decides how fast they are. */
    public float pace() {
        return 1 + Math.max(0, ascended) * 0.08F;
    }

    public static Tool of(ItemStack stack) {
        return stack != null && stack.getItem() instanceof Tool ? (Tool) stack.getItem() : null;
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
        return isAllGems() ? "God drill" : kind.family;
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
    public String getItemStackDisplayName(ItemStack stack) {
        return isAllGems() ? EnumChatFormatting.LIGHT_PURPLE + title : title;
    }

    @Override
    public boolean hasEffect(ItemStack stack) {
        return !isAllGems() && (title.startsWith("Godforge") || ascended >= 5 || super.hasEffect(stack));
    }

    @Override
    public boolean canHarvestBlock(Block block) {
        return isAllGems() || kind == Kind.MULTITOOL || super.canHarvestBlock(block);
    }

    @Override
    public float getStrVsBlock(ItemStack stack, Block block) {
        return isAllGems() ? Mining.INSTANT : kind == Kind.MULTITOOL ? efficiencyOnProperMaterial : super.getStrVsBlock(stack, block);
    }

    @Override
    public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer player) {
        if (!world.isRemote && base.ability() != null) {
            Abilities.use((EntityPlayerMP) player, base);
        }
        return stack;
    }

    @Override
    public List<String> lore() {
        List<String> lines = new ArrayList<String>();
        if (isAllGems()) {
            lines.add(EnumChatFormatting.GRAY + "Mining Speed: " + EnumChatFormatting.LIGHT_PURPLE + "Instant");
            lines.addAll(drillLore(ALL_GEMS_POWER));
            lines.add("");
            lines.add(EnumChatFormatting.GOLD + "Perk: Nothing Holds");
            Gear.wrap(lines, "Breaks every block in one touch, ores and gems of all kinds included, and takes the blocks around it too. Sneak to break one at a time.");
            lines.add("");
            lines.add(EnumChatFormatting.GOLD + "Perk: Light Step");
            Gear.wrap(lines, "Speed II for as long as you hold it.");
            lines.add("");
            lines.add(EnumChatFormatting.LIGHT_PURPLE + "" + EnumChatFormatting.BOLD + "GOD DRILL");
            return lines;
        }
        lines.add(EnumChatFormatting.GRAY + "Mining Speed: " + EnumChatFormatting.GREEN + "+" + Math.round(base.speed * pace()));
        if (ascended >= 0) {
            lines.add(EnumChatFormatting.GRAY + "Dust: " + EnumChatFormatting.AQUA + "+" + (ascended + 1) * 10 + "%");
        }
        if (kind == Kind.DRILL) {
            lines.addAll(drillLore(ascended < 0 ? base.tier() : ASCENDED_DRILL + ascended));
        }
        if (kind == Kind.VEINPICK) {
            lines.add(EnumChatFormatting.GRAY + "Ores per Swing: " + EnumChatFormatting.AQUA + (1 + chain()));
        }
        lines.add("");
        lines.add(EnumChatFormatting.GOLD + "Perk: " + kind.perk);
        Gear.wrap(lines, ascended < 0 || kind == Kind.MULTITOOL ? kind.text : kind == Kind.HAMMER ? "Breaks 5x5 inside the realm. Sneak for one block."
                : kind == Kind.DRILL || kind == Kind.VEINPICK ? kind.text
                : kind.text + " Also mines up to " + chain() + " touching blocks of the same ore. Sneak for one.");
        if (base.ability() != null) {
            lines.add("");
            lines.add(EnumChatFormatting.GOLD + "Ability: " + base.ability().title + EnumChatFormatting.YELLOW + EnumChatFormatting.BOLD + " RIGHT CLICK");
            Gear.wrap(lines, base.ability().text);
            lines.add(EnumChatFormatting.DARK_GRAY + "Mana Cost: " + EnumChatFormatting.DARK_AQUA + base.ability().mana);
        }
        lines.add("");
        lines.add(base.rarity.chat + "" + EnumChatFormatting.BOLD + base.rarity.name() + " " + kind.name());
        return lines;
    }
}
