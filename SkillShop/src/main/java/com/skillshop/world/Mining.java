package com.skillshop.world;

import com.skillshop.Armor;
import com.skillshop.Gear;
import com.skillshop.Gem;
import com.skillshop.Pet;
import com.skillshop.Skill;
import com.skillshop.SkillData;
import com.skillshop.Tool;
import java.util.HashMap;
import java.util.Map;
import net.minecraft.block.Block;
import net.minecraft.block.BlockLog;
import net.minecraft.block.state.IBlockState;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.init.Blocks;
import net.minecraft.item.ItemAxe;
import net.minecraft.item.ItemPickaxe;
import net.minecraft.item.ItemStack;
import net.minecraft.potion.Potion;
import net.minecraft.util.BlockPos;
import net.minecraft.world.World;

/** Map blocks break after strength * 30 / speed ticks, so even the best drill takes a visible moment. */
public final class Mining {
    private static final int FASTEST_BLOCK = 8, FASTEST_ORE = 11, FASTEST_GEM = 10;
    public static final float INSTANT = 1000000;
    private static final float DRILL_ON_ORE = 1.15F, VEINPICK = 1.2F, HARDNESS = 1.2F;
    /** {strength, lowest pickaxe tier that can break it} */
    private static final Map<Block, int[]> ORES = new HashMap<Block, int[]>();

    static {
        ORES.put(Blocks.stone, new int[] {35, 0});
        ORES.put(Blocks.cobblestone, new int[] {35, 0});
        ORES.put(Blocks.mossy_cobblestone, new int[] {35, 0});
        ORES.put(Blocks.coal_ore, new int[] {60, 0});
        ORES.put(Blocks.iron_ore, new int[] {80, 0});
        ORES.put(Blocks.lapis_ore, new int[] {110, 1});
        ORES.put(Blocks.gold_ore, new int[] {130, 1});
        ORES.put(Blocks.redstone_ore, new int[] {170, 3});
        ORES.put(Blocks.lit_redstone_ore, new int[] {170, 3});
        ORES.put(Blocks.stained_hardened_clay, new int[] {120, 2});
        ORES.put(Blocks.diamond_ore, new int[] {260, 4});
        ORES.put(Blocks.prismarine, new int[] {220, 5});
        ORES.put(Blocks.emerald_ore, new int[] {420, 6});
        ORES.put(Blocks.obsidian, new int[] {900, 7});
    }

    private Mining() {}

    public static boolean isOre(Block block) {
        return ORES.containsKey(block);
    }

    public static boolean breakable(World world, BlockPos pos, IBlockState state) {
        Block block = state.getBlock();
        if (Gem.of(state) != null) {
            return true;
        }
        switch (Zone.island(pos.getX(), pos.getZ())) {
            case HOME:
                return true;
            case MINE:
                // Keeps the island's outer shell and the spiral intact.
                return isOre(block) && Math.hypot(pos.getX() - 300, pos.getZ() - 8) < 66 && pos.getY() > 20 && pos.getY() < 92;
            case WOOD:
            case AUTUMN:
                return block instanceof BlockLog;
            case FARM:
            case ACRES:
            case TERRACE:
                return com.skillshop.Xp.ripeCropXp(state) > 0 || block == Blocks.melon_block || block == Blocks.pumpkin || block == Blocks.hay_block;
            default:
                return false;
        }
    }

    public static int neededTier(Block block) {
        return ORES.containsKey(block) ? ORES.get(block)[1] : 0;
    }

    public static boolean canCut(ItemStack held, Gem gem) {
        return gem == Gem.PROTO_CRYSTAL ? Tool.isAllGems(held) : Tool.isDrill(held) && Tool.drillPower(held) >= gem.tier;
    }

    private static int tier(ItemStack held, Skill skill) {
        Gear gear = Gear.of(held);
        Tool tool = Tool.of(held);
        if (Tool.isAllGems(held)) {
            return gear.tier();
        }
        if (tool != null && tool.kind == Tool.Kind.MULTITOOL) {
            return gear.tier();
        }
        if (gear != null) {
            return gear.skill == skill ? gear.tier() : -1;
        }
        boolean vanilla = held != null && (skill == Skill.MINING ? held.getItem() instanceof ItemPickaxe : held.getItem() instanceof ItemAxe);
        return vanilla ? 0 : -1;
    }

    public static boolean strongEnough(EntityPlayer player, Block block) {
        return tier(player.getHeldItem(), Skill.MINING) >= neededTier(block);
    }

    /** Null leaves vanilla speed alone. */
    public static Float speed(EntityPlayer player, IBlockState state, BlockPos pos) {
        Block block = state.getBlock();
        if (Tool.isAllGems(player.getHeldItem())) {
            // Blocks the map protects must not even start breaking, or they would flicker on screen.
            return breakable(player.worldObj, pos, state) ? INSTANT : 0;
        }
        boolean log = block instanceof BlockLog;
        Gem gem = Zone.island(pos.getX(), pos.getZ()) == Zone.HOME ? null : Gem.of(state);
        if (!log && gem == null && !isOre(block)) {
            return null;
        }
        Skill skill = log ? Skill.FORAGING : Skill.MINING;
        int tier = tier(player.getHeldItem(), skill);
        if (gem != null ? !canCut(player.getHeldItem(), gem) : !log && tier < neededTier(block)) {
            return 0F;
        }
        int strength = gem != null ? gem.strength : log ? 60 : ORES.get(block)[0];
        float speed = 25 + (tier + 1) * 32 + SkillData.level(player, skill) * 0.5F;
        if (!log) {
            speed *= 1 + (float) Mastery.SWIFT_HANDS.value(player) / 100 + Armor.stats(player).miningSpeed / 100F;
            speed *= (1 + Pet.bonus(player, Pet.Boost.MINING_SPEED) / 100) * (1 + Treasury.HASTE.share(player));
        }
        Tool tool = Tool.of(player.getHeldItem());
        if (tool != null) {
            speed *= tool.pace();
        }
        if (player.isPotionActive(Potion.digSpeed)) {
            speed *= 1 + 0.2F * (player.getActivePotionEffect(Potion.digSpeed).getAmplifier() + 1);
        }
        if (gem != null) {
            speed *= Tool.gemSpeed(player.getHeldItem());
        }
        float ticks = Math.max(gem != null ? FASTEST_GEM : block == Blocks.stone || block == Blocks.cobblestone || log ? FASTEST_BLOCK : FASTEST_ORE, strength * HARDNESS * 30 / speed);
        if (tool != null && tool.kind == Tool.Kind.HAMMER) {
            ticks *= 1.8F - Math.max(0, tool.ascended) * 0.03F;
        } else if (tool != null && tool.kind == Tool.Kind.VEINPICK) {
            ticks *= VEINPICK;
        } else if (tool != null && tool.kind == Tool.Kind.PICKAXE && tool.ascended >= 0) {
            ticks *= 0.75F;
        } else if (!log && gem == null && Tool.isDrill(player.getHeldItem())) {
            ticks *= DRILL_ON_ORE;
        }
        boolean harvest = net.minecraftforge.common.ForgeHooks.canHarvestBlock(block, player, player.worldObj, pos);
        return block.getBlockHardness(player.worldObj, pos) * (harvest ? 30 : 100) / ticks;
    }
}
