package com.skillshop;

import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.inventory.InventoryBasic;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.nbt.NBTTagList;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;

public class Storage {
    public static final int VAULTS = 10, LOADOUTS = 5, VAULT_SIZE = 54;

    private static ItemStack[] read(EntityPlayer player, String key, int size) {
        ItemStack[] items = new ItemStack[size];
        NBTTagList list = SkillData.tag(player).getTagList(key, 10);
        for (int i = 0; i < list.tagCount(); i++) {
            NBTTagCompound entry = list.getCompoundTagAt(i);
            items[entry.getShort("Slot")] = ItemStack.loadItemStackFromNBT(entry);
        }
        return items;
    }

    private static void write(EntityPlayer player, String key, ItemStack[] items) {
        NBTTagList list = new NBTTagList();
        for (int i = 0; i < items.length; i++) {
            if (items[i] != null) {
                NBTTagCompound entry = items[i].writeToNBT(new NBTTagCompound());
                entry.setShort("Slot", (short) i);
                list.appendTag(entry);
            }
        }
        SkillData.tag(player).setTag(key, list);
    }

    public static void openVault(final EntityPlayerMP player, int vault) {
        final String key = "vault_" + vault;
        ItemStack[] stored = read(player, key, VAULT_SIZE);
        // Saved on every change rather than on close: closing never fires if the player disconnects with it open.
        InventoryBasic inventory = new InventoryBasic("Vault " + vault, true, VAULT_SIZE) {
            @Override
            public void markDirty() {
                super.markDirty();
                ItemStack[] items = new ItemStack[VAULT_SIZE];
                for (int i = 0; i < VAULT_SIZE; i++) {
                    items[i] = getStackInSlot(i);
                }
                write(player, key, items);
            }
        };
        for (int i = 0; i < VAULT_SIZE; i++) {
            inventory.setInventorySlotContents(i, stored[i]);
        }
        player.closeScreen();
        player.displayGUIChest(inventory);
    }

    public static void swapLoadout(EntityPlayerMP player, int loadout) {
        String key = "loadout_" + loadout;
        int main = player.inventory.mainInventory.length;
        ItemStack[] stored = read(player, key, main + 4);
        ItemStack[] current = new ItemStack[main + 4];
        System.arraycopy(player.inventory.mainInventory, 0, current, 0, main);
        System.arraycopy(player.inventory.armorInventory, 0, current, main, 4);
        write(player, key, current);
        System.arraycopy(stored, 0, player.inventory.mainInventory, 0, main);
        System.arraycopy(stored, main, player.inventory.armorInventory, 0, 4);
        player.inventoryContainer.detectAndSendChanges();
        player.addChatMessage(new ChatComponentText(EnumChatFormatting.GREEN + "Swapped to loadout " + loadout + "."));
        player.worldObj.playSoundAtEntity(player, "random.pop", 0.6F, 1.0F);
    }

    public static boolean loadoutEmpty(EntityPlayer player, int loadout) {
        return SkillData.tag(player).getTagList("loadout_" + loadout, 10).tagCount() == 0;
    }
}
