package com.skillshop;

import com.skillshop.world.MapWorldType;
import com.skillshop.world.Mastery;
import com.skillshop.world.RealmEvents;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.block.Block;
import net.minecraft.block.BlockCrops;
import net.minecraft.block.BlockNetherWart;
import net.minecraft.block.state.IBlockState;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.Item.ToolMaterial;
import net.minecraft.item.ItemAxe;
import net.minecraft.item.ItemHoe;
import net.minecraft.item.ItemPickaxe;
import net.minecraft.item.ItemSpade;
import net.minecraft.item.ItemStack;
import net.minecraft.item.ItemSword;
import net.minecraft.util.BlockPos;
import net.minecraft.util.EnumFacing;
import net.minecraft.world.World;

final class GearItems {
    interface Holder {
        Gear gear();
    }

    /** Wider cuts change so many blocks at once that the frame rate drops. */
    private static final int MAX_RADIUS = 11;

    private GearItems() {}

    static Item create(Gear gear, ToolMaterial material) {
        switch (gear.skill) {
            case MINING:
                return new Pickaxe(gear, material);
            case FARMING:
                return new Hoe(gear, material);
            case COMBAT:
                return new Sword(gear, material);
            case FORAGING:
                return new Axe(gear, material);
            default:
                return new Shovel(gear, material);
        }
    }

    private static ItemStack useAbility(Gear gear, ItemStack stack, World world, EntityPlayer player) {
        if (!world.isRemote && player instanceof EntityPlayerMP) {
            Abilities.use((EntityPlayerMP) player, gear);
        }
        return stack;
    }

    private static class Pickaxe extends ItemPickaxe implements Holder {
        private final Gear gear;

        Pickaxe(Gear gear, ToolMaterial material) {
            super(material);
            this.gear = gear;
        }

        @Override
        public Gear gear() {
            return gear;
        }

        @Override
        public boolean hasEffect(ItemStack stack) {
            return gear.shiny() || super.hasEffect(stack);
        }

        @Override
        public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer player) {
            return useAbility(gear, stack, world, player);
        }
    }

    private static class Axe extends ItemAxe implements Holder {
        private final Gear gear;

        Axe(Gear gear, ToolMaterial material) {
            super(material);
            this.gear = gear;
        }

        @Override
        public Gear gear() {
            return gear;
        }

        @Override
        public boolean hasEffect(ItemStack stack) {
            return gear.shiny() || super.hasEffect(stack);
        }

        @Override
        public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer player) {
            return useAbility(gear, stack, world, player);
        }
    }

    private static class Shovel extends ItemSpade implements Holder {
        private final Gear gear;

        Shovel(Gear gear, ToolMaterial material) {
            super(material);
            this.gear = gear;
        }

        @Override
        public Gear gear() {
            return gear;
        }

        @Override
        public boolean hasEffect(ItemStack stack) {
            return gear.shiny() || super.hasEffect(stack);
        }

        @Override
        public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer player) {
            return useAbility(gear, stack, world, player);
        }
    }

    private static class Sword extends ItemSword implements Holder {
        private final Gear gear;

        Sword(Gear gear, ToolMaterial material) {
            super(material);
            this.gear = gear;
        }

        @Override
        public Gear gear() {
            return gear;
        }

        @Override
        public boolean hasEffect(ItemStack stack) {
            return gear.shiny() || super.hasEffect(stack);
        }

        @Override
        public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer player) {
            return gear.ability() == null ? super.onItemRightClick(stack, world, player) : useAbility(gear, stack, world, player);
        }
    }

    static class Hoe extends ItemHoe implements Holder {
        private final Gear gear;

        Hoe(Gear gear, ToolMaterial material) {
            super(material);
            this.gear = gear;
        }

        @Override
        public Gear gear() {
            return gear;
        }

        int radius() {
            return gear.harvestRadius();
        }

        @Override
        public boolean hasEffect(ItemStack stack) {
            return gear.shiny() || super.hasEffect(stack);
        }

        @Override
        public boolean onItemUse(ItemStack stack, EntityPlayer player, World world, BlockPos pos, EnumFacing side, float hitX, float hitY, float hitZ) {
            if (Xp.ripeCropXp(world.getBlockState(pos)) == 0) {
                return super.onItemUse(stack, player, world, pos, side, hitX, hitY, hitZ);
            }
            if (world.isRemote) {
                return true;
            }
            boolean field = MapWorldType.is(world) && !RealmEvents.isHome(pos);
            int radius = Math.min(MAX_RADIUS, radius() + (int) Mastery.LONG_REACH.value(player) + (Armor.fullSet(player) == Armor.HARVESTER || Armor.fullSet(player) == Armor.EVERGREEN ? 1 : 0)), side2 = (radius * 2 + 1) * (radius * 2 + 1), xp = 0;
            List<ItemStack> harvest = new ArrayList<ItemStack>();
            List<BlockPos> cut = new ArrayList<BlockPos>();
            // Forge records blocks changed by a right click as placed, and the realm would undo the whole harvest.
            world.captureBlockSnapshots = false;
            for (BlockPos target : BlockPos.getAllInBox(pos.add(-radius, 0, -radius), pos.add(radius, 0, radius))) {
                IBlockState state = world.getBlockState(target);
                Block block = state.getBlock();
                int cropXp = Xp.ripeCropXp(state);
                if (cropXp == 0 || !(block instanceof BlockCrops || block instanceof BlockNetherWart) || !player.canPlayerEdit(target, side, stack)) {
                    continue;
                }
                // An unripe BlockCrops reports its seed as the drop; nether wart reports null.
                Item seed = block instanceof BlockNetherWart ? Items.nether_wart : block.getItemDropped(block.getDefaultState(), world.rand, 0);
                List<ItemStack> drops = block.getDrops(world, target, state, 0);
                if (gear.rollTriple(world.rand)) {
                    for (ItemStack drop : drops) {
                        drop.stackSize *= 3;
                    }
                }
                for (ItemStack drop : drops) {
                    if (drop.getItem() == seed) {
                        drop.stackSize--;
                        break;
                    }
                }
                harvest.addAll(drops);
                cut.add(target);
                xp += cropXp;
                // Break particles for every crop of a wide scythe were the main farming lag.
                if (world.rand.nextInt(side2) < 6) {
                    world.playAuxSFX(2001, target, Block.getStateId(state));
                }
                world.setBlockState(target, block.getDefaultState(), 2);
            }
            world.captureBlockSnapshots = true;
            world.playSoundAtEntity(player, "dig.grass", 1, 1);
            Events.deliver((EntityPlayerMP) player, gear, harvest);
            // Vanilla hides inventory changes made during a right click from the client.
            ((EntityPlayerMP) player).sendContainerToPlayer(player.inventoryContainer);
            SkillData.earn(player, Skill.FARMING, xp, cut.size());
            if (field) {
                RealmEvents.harvested((EntityPlayerMP) player, cut);
            }
            return true;
        }
    }
}
