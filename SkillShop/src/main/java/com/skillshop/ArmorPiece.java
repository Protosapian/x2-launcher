package com.skillshop;

import net.minecraft.entity.Entity;
import net.minecraft.item.ItemArmor;
import net.minecraft.item.ItemStack;

public class ArmorPiece extends ItemArmor {

    public final Armor set;

    ArmorPiece(Armor set, ArmorMaterial material, int piece) {
        super(material, 0, piece);
        this.set = set;
        setMaxDamage(0);
        setUnlocalizedName(SkillShop.MODID + "." + set.name().toLowerCase() + "_" + Armor.PIECES[piece].toLowerCase());
    }

    @Override
    public boolean hasEffect(ItemStack stack) {
        return set.relic != null || set.ordinal() % 2 == 1 || super.hasEffect(stack);
    }

    @Override
    public String getArmorTexture(ItemStack stack, Entity entity, int slot, String type) {
        return "skillshop:textures/models/armor/" + set.name().toLowerCase() + "_layer_" + (slot == 2 ? 2 : 1) + ".png";
    }
}
