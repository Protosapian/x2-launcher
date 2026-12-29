package com.skillshop;

import net.minecraft.block.Block;
import net.minecraft.block.material.Material;
import net.minecraft.block.properties.PropertyInteger;
import net.minecraft.block.state.BlockState;
import net.minecraft.block.state.IBlockState;
import net.minecraft.util.EnumWorldBlockLayer;
import net.minecraftforge.fml.common.registry.GameRegistry;
import net.minecraftforge.fml.relauncher.Side;
import net.minecraftforge.fml.relauncher.SideOnly;

/** The gems of Proto's Rift. They came after all sixteen glass pane colors were taken. */
public final class GemBlock extends Block {
    private static final int KINDS = 12;
    public static final PropertyInteger KIND = PropertyInteger.create("kind", 0, KINDS - 1);
    public static Block block;

    private GemBlock() {
        super(Material.glass);
        setHardness(0.3F);
        setLightLevel(0.6F);
        setStepSound(soundTypeGlass);
        setUnlocalizedName(SkillShop.MODID + ".gem_block");
    }

    static void register() {
        block = GameRegistry.registerBlock(new GemBlock(), null, "gem_block");
    }

    @Override
    protected BlockState createBlockState() {
        return new BlockState(this, KIND);
    }

    @Override
    public int getMetaFromState(IBlockState state) {
        return state.getValue(KIND);
    }

    @Override
    public IBlockState getStateFromMeta(int meta) {
        return getDefaultState().withProperty(KIND, Math.min(meta, KINDS - 1));
    }

    @Override
    @SideOnly(Side.CLIENT)
    public EnumWorldBlockLayer getBlockLayer() {
        return EnumWorldBlockLayer.CUTOUT;
    }
}
