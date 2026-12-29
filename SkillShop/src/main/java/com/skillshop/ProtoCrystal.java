package com.skillshop;

import net.minecraft.block.Block;
import net.minecraft.block.material.Material;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.util.EnumWorldBlockLayer;
import net.minecraftforge.fml.common.registry.GameRegistry;
import net.minecraftforge.fml.relauncher.Side;
import net.minecraftforge.fml.relauncher.SideOnly;

/** The crystal cluster found on Proto's Island. */
public final class ProtoCrystal extends Block {
    public static Block block;

    private ProtoCrystal() {
        super(Material.glass);
        setHardness(0.3F);
        setLightLevel(0.87F);
        setStepSound(soundTypeGlass);
        setBlockBounds(0.15F, 0, 0.15F, 0.85F, 1, 0.85F);
        setUnlocalizedName(SkillShop.MODID + ".proto_crystal_block");
        setCreativeTab(CreativeTabs.tabDecorations);
    }

    static void register() {
        block = GameRegistry.registerBlock(new ProtoCrystal(), "proto_crystal_block");
    }

    @Override
    public boolean isOpaqueCube() {
        return false;
    }

    @Override
    public boolean isFullCube() {
        return false;
    }

    @Override
    @SideOnly(Side.CLIENT)
    public EnumWorldBlockLayer getBlockLayer() {
        return EnumWorldBlockLayer.CUTOUT;
    }
}
