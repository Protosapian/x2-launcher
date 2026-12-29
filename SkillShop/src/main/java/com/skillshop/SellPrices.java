package com.skillshop;

import java.util.HashMap;
import java.util.Map;
import net.minecraft.block.Block;
import net.minecraft.enchantment.EnchantmentHelper;
import net.minecraft.init.Blocks;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.ItemArmor;
import net.minecraft.item.ItemStack;

/** Coins per item. Items without a price here sell for {@link #OTHER}. Anything the shop also sells must stay below its shop price. */
public final class SellPrices {
    private static final Map<Item, Double> PRICES = new HashMap<Item, Double>();

    private static final double OTHER = 0.5;

    private SellPrices() {}

    private static void put(Block block, double price) {
        PRICES.put(Item.getItemFromBlock(block), price);
    }

    private static void put(Item item, double price) {
        PRICES.put(item, price);
    }

    public static void init() {
        put(Blocks.cobblestone, 0.05);
        put(Blocks.stone, 0.08);
        put(Blocks.netherrack, 0.03);
        put(Blocks.dirt, 0.03);
        put(Blocks.sand, 0.05);
        put(Blocks.sandstone, 0.2);
        put(Blocks.red_sandstone, 0.2);
        put(Blocks.gravel, 0.05);
        put(Blocks.glass, 0.1);
        put(Blocks.obsidian, 1.0);
        put(Blocks.iron_ore, 1.0);
        put(Blocks.gold_ore, 2.0);
        put(Blocks.log, 0.8);
        put(Blocks.log2, 0.8);
        put(Blocks.pumpkin, 1.0);
        put(Blocks.cactus, 0.4);
        put(Blocks.wool, 1.0);
        put(Items.clay_ball, 0.2);
        put(Items.flint, 0.3);
        put(Items.coal, 0.5);
        put(Items.iron_ingot, 1.5);
        put(Items.gold_ingot, 3.0);
        put(Items.redstone, 0.3);
        put(Items.quartz, 0.5);
        put(Items.diamond, 10.0);
        put(Items.emerald, 12.0);
        put(Items.glowstone_dust, 0.3);
        put(Items.wheat, 0.5);
        put(Items.wheat_seeds, 0.05);
        put(Items.carrot, 0.4);
        put(Items.potato, 0.4);
        put(Items.nether_wart, 0.5);
        put(Items.melon, 0.1);
        put(Items.reeds, 0.4);
        put(Items.fish, 3.0);
        put(Items.rotten_flesh, 0.5);
        put(Items.bone, 1.0);
        put(Items.string, 1.0);
        put(Items.spider_eye, 1.0);
        put(Items.gunpowder, 2.0);
        put(Items.ender_pearl, 5.0);
        put(Items.blaze_rod, 8.0);
        put(Items.slime_ball, 2.0);
        put(Items.ghast_tear, 20.0);
        put(Items.magma_cream, 4.0);
        put(Items.leather, 2.0);
        put(Items.feather, 0.5);
        put(Items.egg, 0.2);
        put(Items.beef, 1.0);
        put(Items.porkchop, 1.0);
        put(Items.chicken, 1.0);
        put(Items.mutton, 1.0);
        put(Items.rabbit, 1.0);
        put(Items.cooked_beef, 1.5);
        put(Items.cooked_porkchop, 1.5);
        put(Items.cooked_chicken, 1.5);
        put(Items.cooked_mutton, 1.5);
        put(Items.cooked_rabbit, 1.5);
        put(Blocks.planks, 0.2);
        put(Items.stick, 0.05);
        put(Blocks.mossy_cobblestone, 0.2);
        put(Blocks.stained_hardened_clay, 0.3);
        put(Blocks.prismarine, 1.0);
        put(Blocks.coal_ore, 0.5);
        put(Blocks.lapis_ore, 2.0);
        put(Blocks.redstone_ore, 1.2);
        put(Blocks.diamond_ore, 10.0);
        put(Blocks.emerald_ore, 12.0);
        put(Blocks.melon_block, 0.9);
        put(Blocks.hay_block, 4.5);
        put(Blocks.coal_block, 4.5);
        put(Blocks.lapis_block, 3.6);
        put(Blocks.redstone_block, 2.7);
        put(Blocks.iron_block, 13.5);
        put(Blocks.gold_block, 27.0);
        put(Blocks.diamond_block, 90.0);
        put(Blocks.emerald_block, 108.0);
        put(Items.dye, 0.4);
        put(Items.nether_star, 5000.0);
    }

    public static double of(ItemStack stack) {
        if (stack == null || stack.getItem().isDamageable() || stack.getItem() instanceof ItemArmor || Gear.of(stack) != null || Ware.of(stack) != null
                || stack.getItem() == Items.written_book) {
            return 0;
        }
        Gem gem = Gem.of(stack);
        if (gem != null) {
            return gem.worth(Gem.grade(stack));
        }
        Double price = PRICES.get(stack.getItem());
        return price == null ? OTHER : price;
    }

    /** What Hask pays for one tool, weapon or piece of armor. Zero for anything else. */
    public static int gear(ItemStack stack) {
        if (stack == null) {
            return 0;
        }
        Gear gear = Gear.of(stack);
        Ware ware = Ware.of(stack);
        if (ware != null) {
            return Math.max(1, ware.price() / 4);
        }
        if (gear != null) {
            return Math.max(1, gear.price / 4);
        }
        if (stack.getItem() instanceof ArmorPiece) {
            ArmorPiece piece = (ArmorPiece) stack.getItem();
            return Math.max(1, piece.set.price(piece.armorType) / 4);
        }
        if (!stack.getItem().isDamageable() && !(stack.getItem() instanceof ItemArmor)) {
            return 0;
        }
        int power = 0;
        for (int level : EnchantmentHelper.getEnchantments(stack).values()) {
            power += level;
        }
        return 5 + 4 * power * power;
    }

    /** True for gear worn or carried by monsters, which is safe to sell in bulk. */
    public static boolean loot(ItemStack stack) {
        return gear(stack) > 0 && Gear.of(stack) == null && Ware.of(stack) == null && !(stack.getItem() instanceof ArmorPiece);
    }

    public static int total(ItemStack... stacks) {
        double total = 0;
        for (ItemStack stack : stacks) {
            if (stack != null) {
                total += of(stack) * stack.stackSize;
            }
        }
        return total == 0 ? 0 : Math.max(1, (int) (total + 1.0E-6));
    }
}
