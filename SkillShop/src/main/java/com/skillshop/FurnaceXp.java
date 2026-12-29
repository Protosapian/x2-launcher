package com.skillshop;

import java.util.HashMap;
import java.util.Map;
import java.util.WeakHashMap;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.init.Blocks;
import net.minecraft.init.Items;
import net.minecraft.inventory.ContainerFurnace;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraftforge.common.util.FakePlayer;
import net.minecraftforge.fml.common.FMLCommonHandler;
import net.minecraftforge.fml.common.eventhandler.SubscribeEvent;
import net.minecraftforge.fml.common.gameevent.PlayerEvent;
import net.minecraftforge.fml.common.gameevent.TickEvent;
import net.minecraftforge.oredict.OreDictionary;

public final class FurnaceXp {
    private static final int MAX_ITEMS = 64;
    private static final Map<Item, Integer> BLOCK_XP = new HashMap<Item, Integer>();
    private static final Map<EntityPlayer, Pending> PENDING = new WeakHashMap<EntityPlayer, Pending>();

    static {
        BLOCK_XP.put(Item.getItemFromBlock(Blocks.coal_block), 5);
        BLOCK_XP.put(Item.getItemFromBlock(Blocks.redstone_block), 5);
        BLOCK_XP.put(Item.getItemFromBlock(Blocks.lapis_block), 15);
        BLOCK_XP.put(Item.getItemFromBlock(Blocks.iron_block), 40);
        BLOCK_XP.put(Item.getItemFromBlock(Blocks.gold_block), 60);
        BLOCK_XP.put(Item.getItemFromBlock(Blocks.diamond_block), 200);
        BLOCK_XP.put(Item.getItemFromBlock(Blocks.emerald_block), 200);
    }

    private static final class Pending {
        final Skill skill;
        final int xpEach;
        final Item item;
        int count;

        Pending(Skill skill, int xpEach, Item item) {
            this.skill = skill;
            this.xpEach = xpEach;
            this.item = item;
        }
    }

    private FurnaceXp() {}

    public static void register() {
        FMLCommonHandler.instance().bus().register(new FurnaceXp());
    }

    private static boolean counts(EntityPlayer player) {
        return !player.worldObj.isRemote && !(player instanceof FakePlayer) && !player.capabilities.isCreativeMode;
    }

    @SubscribeEvent
    public void onSmelted(PlayerEvent.ItemSmeltedEvent event) {
        EntityPlayer player = event.player;
        ItemStack stack = event.smelting;
        if (!counts(player) || stack == null || stack.stackSize <= 0) {
            return;
        }
        Item item = stack.getItem();
        Skill skill;
        int xp;
        if (item == Items.iron_ingot) {
            skill = Skill.MINING;
            xp = 6;
        } else if (item == Items.gold_ingot) {
            skill = Skill.MINING;
            xp = 10;
        } else if (item == Item.getItemFromBlock(Blocks.glass) || item == Items.brick || item == Item.getItemFromBlock(Blocks.hardened_clay)) {
            skill = Skill.DIGGING;
            xp = 2;
        } else if (item == Items.coal && stack.getMetadata() == 1) {
            skill = Skill.FORAGING;
            xp = 4;
        } else if (item == Items.cooked_fish) {
            skill = Skill.FISHING;
            xp = 5;
        } else if (isModdedIngot(stack)) {
            skill = Skill.MINING;
            xp = 6;
        } else {
            return;
        }
        // Shift-clicking the output fires this event twice: first with a copy of the whole
        // output stack, then with the stack left in the slot. When the inventory only had room
        // for part of it, the second stack is still in the furnace, so its size is taken back off.
        if (player.openContainer instanceof ContainerFurnace && player.openContainer.getSlot(2).getStack() == stack) {
            Pending pending = PENDING.get(player);
            if (pending != null && pending.item == item) {
                pending.count -= stack.stackSize;
            }
            return;
        }
        Pending pending = PENDING.get(player);
        if (pending == null || pending.item != item) {
            flush(player);
            pending = new Pending(skill, xp, item);
            PENDING.put(player, pending);
        }
        pending.count += stack.stackSize;
    }

    private static boolean isModdedIngot(ItemStack stack) {
        for (int id : OreDictionary.getOreIDs(stack)) {
            if (OreDictionary.getOreName(id).startsWith("ingot")) {
                return true;
            }
        }
        return false;
    }

    @SubscribeEvent
    public void onTick(TickEvent.PlayerTickEvent event) {
        if (event.phase == TickEvent.Phase.END && !event.player.worldObj.isRemote) {
            flush(event.player);
        }
    }

    private static void flush(EntityPlayer player) {
        Pending pending = PENDING.remove(player);
        if (pending != null && pending.count > 0) {
            SkillData.earn(player, pending.skill, pending.xpEach * Math.min(pending.count, MAX_ITEMS));
        }
    }

    @SubscribeEvent
    public void onCrafted(PlayerEvent.ItemCraftedEvent event) {
        EntityPlayer player = event.player;
        if (!counts(player) || event.crafting == null) {
            return;
        }
        NBTTagCompound tag = SkillData.tag(player);
        // Breaking a block back into ingots is remembered so that re-crafting it gives nothing.
        for (int i = 0; i < event.craftMatrix.getSizeInventory(); i++) {
            ItemStack ingredient = event.craftMatrix.getStackInSlot(i);
            if (ingredient != null && BLOCK_XP.containsKey(ingredient.getItem())) {
                String key = uncraftedKey(ingredient.getItem());
                tag.setInteger(key, tag.getInteger(key) + 1);
            }
        }
        Item item = event.crafting.getItem();
        Integer xp = BLOCK_XP.get(item);
        if (xp == null) {
            return;
        }
        String key = uncraftedKey(item);
        int uncrafted = tag.getInteger(key);
        if (uncrafted > 0) {
            tag.setInteger(key, uncrafted - 1);
            return;
        }
        // Storage block recipes always make exactly one block, and shift-click fires once per
        // craft with a stack size of 0, so the event's stackSize is not used.
        SkillData.earn(player, Skill.MINING, xp);
    }

    private static String uncraftedKey(Item item) {
        return "uncrafted_" + Item.itemRegistry.getNameForObject(item);
    }
}
