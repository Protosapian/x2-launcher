package com.skillshop;

import java.util.HashMap;
import java.util.Map;
import net.minecraft.block.Block;
import net.minecraft.block.BlockCocoa;
import net.minecraft.block.BlockCrops;
import net.minecraft.block.BlockLog;
import net.minecraft.block.BlockNetherWart;
import net.minecraft.block.state.IBlockState;
import net.minecraft.init.Blocks;
import net.minecraft.item.ItemBlock;
import net.minecraft.item.ItemStack;
import net.minecraftforge.oredict.OreDictionary;

public final class Xp {
    public static final class Reward {
        public final Skill skill;
        public final int xp;

        Reward(Skill skill, int xp) {
            this.skill = skill;
            this.xp = xp;
        }
    }

    private static final Map<Block, Reward> BLOCKS = new HashMap<Block, Reward>();

    private Xp() {}

    private static void put(Skill skill, int xp, Block... blocks) {
        for (Block block : blocks) {
            BLOCKS.put(block, new Reward(skill, xp));
        }
    }

    public static void init() {
        put(Skill.MINING, 1, Blocks.stone, Blocks.cobblestone, Blocks.netherrack, Blocks.sandstone, Blocks.red_sandstone,
                Blocks.hardened_clay, Blocks.stained_hardened_clay, Blocks.ice, Blocks.packed_ice);
        put(Skill.MINING, 2, Blocks.end_stone, Blocks.mossy_cobblestone, Blocks.prismarine);
        put(Skill.MINING, 5, Blocks.glowstone);
        put(Skill.MINING, 8, Blocks.coal_ore, Blocks.quartz_ore);
        put(Skill.MINING, 12, Blocks.iron_ore, Blocks.redstone_ore, Blocks.lit_redstone_ore);
        put(Skill.MINING, 15, Blocks.obsidian);
        put(Skill.MINING, 20, Blocks.gold_ore, Blocks.lapis_ore);
        put(Skill.MINING, 50, Blocks.diamond_ore);
        put(Skill.MINING, 60, Blocks.emerald_ore);

        put(Skill.DIGGING, 2, Blocks.dirt, Blocks.grass, Blocks.sand, Blocks.gravel, Blocks.soul_sand, Blocks.snow);
        put(Skill.DIGGING, 5, Blocks.clay, Blocks.mycelium);

        put(Skill.FARMING, 4, Blocks.melon_block, Blocks.pumpkin);
        put(Skill.FARMING, 2, Blocks.reeds, Blocks.cactus);

        for (String name : OreDictionary.getOreNames()) {
            if (!name.startsWith("ore")) {
                continue;
            }
            for (ItemStack ore : OreDictionary.getOres(name)) {
                if (ore.getItem() instanceof ItemBlock) {
                    Block block = ((ItemBlock) ore.getItem()).getBlock();
                    if (!BLOCKS.containsKey(block)) {
                        put(Skill.MINING, 15, block);
                    }
                }
            }
        }
    }

    public static Reward forBlock(Block block) {
        return block instanceof BlockLog ? new Reward(Skill.FORAGING, 6) : BLOCKS.get(block);
    }

    public static int ripeCropXp(IBlockState state) {
        Block block = state.getBlock();
        if (block instanceof BlockCrops) {
            return state.getValue(BlockCrops.AGE) >= 7 ? 5 : 0;
        }
        if (block instanceof BlockNetherWart) {
            return state.getValue(BlockNetherWart.AGE) >= 3 ? 6 : 0;
        }
        if (block instanceof BlockCocoa) {
            return state.getValue(BlockCocoa.AGE) >= 2 ? 5 : 0;
        }
        return 0;
    }
}
