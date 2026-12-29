package com.skillshop.world;

import com.skillshop.Skill;
import com.skillshop.SkillData;
import com.skillshop.SkillShop;
import com.skillshop.net.ProfilesMessage;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.nbt.NBTTagList;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;

/** Separate saves inside one world: skills, coins, items, vaults and quests. The Home Isle itself is shared. */
public final class Profiles {
    public static final int COUNT = 5;
    private static final int COMPOUND = 10;

    private Profiles() {}

    private static NBTTagCompound store(EntityPlayer player) {
        SkillData.tag(player);
        NBTTagCompound persisted = player.getEntityData().getCompoundTag(EntityPlayer.PERSISTED_NBT_TAG);
        if (!persisted.hasKey("skillshop_profiles")) {
            persisted.setTag("skillshop_profiles", new NBTTagCompound());
        }
        return persisted.getCompoundTag("skillshop_profiles");
    }

    public static void play(EntityPlayerMP player, int slot) {
        NBTTagCompound store = store(player);
        int active = store.getInteger("active");
        if (slot < 0 || slot >= COUNT || slot == active || player.isDead || !MapWorldType.is(player.worldObj)) {
            return;
        }
        player.closeScreen();
        NBTTagCompound saved = new NBTTagCompound();
        saved.setTag("data", SkillData.tag(player));
        saved.setTag("inventory", player.inventory.writeToNBT(new NBTTagList()));
        saved.setTag("ender", player.getInventoryEnderChest().saveInventoryToNBT());
        store.setTag("slot_" + active, saved);

        NBTTagCompound next = store.getCompoundTag("slot_" + slot);
        boolean fresh = !next.hasKey("data");
        store.removeTag("slot_" + slot);
        store.setInteger("active", slot);
        SkillData.replace(player, next.getCompoundTag("data"));
        player.inventory.readFromNBT(next.getTagList("inventory", COMPOUND));
        player.getInventoryEnderChest().loadInventoryFromNBT(next.getTagList("ender", COMPOUND));
        player.clearActivePotions();
        if (fresh) {
            Realm.begin(player);
        } else {
            Realm.warp(player, Zone.HUB);
        }
        player.sendContainerToPlayer(player.inventoryContainer);
        player.setHealth(player.getMaxHealth());
        SkillData.applySandbox(player);
        Field.fill(player);
        SkillData.sync(player);
        Realm.sync(player);
        send(player);
        player.addChatMessage(new ChatComponentText(EnumChatFormatting.GREEN + "Now playing profile " + (slot + 1) + "."));
        player.worldObj.playSoundAtEntity(player, "random.levelup", 0.7F, 1.4F);
    }

    public static void delete(EntityPlayerMP player, int slot) {
        if (slot != store(player).getInteger("active")) {
            store(player).removeTag("slot_" + slot);
            send(player);
        }
    }

    public static void send(EntityPlayerMP player) {
        NBTTagCompound store = store(player), list = new NBTTagCompound();
        int active = store.getInteger("active");
        list.setInteger("active", active);
        for (int slot = 0; slot < COUNT; slot++) {
            NBTTagCompound data = slot == active ? SkillData.tag(player) : store.getCompoundTag("slot_" + slot).getCompoundTag("data");
            if (slot != active && data.hasNoTags()) {
                continue;
            }
            NBTTagCompound summary = new NBTTagCompound();
            int[] levels = new int[Skill.ALL.length];
            for (Skill skill : Skill.ALL) {
                levels[skill.ordinal()] = Math.max(1, data.getInteger(skill.name() + "_level"));
            }
            summary.setIntArray("levels", levels);
            summary.setLong("coins", data.getLong("coins"));
            Quest quest = Realm.quest(data);
            summary.setInteger("quests", quest == null ? Quest.ALL.length : quest.ordinal());
            list.setTag("slot_" + slot, summary);
        }
        SkillShop.NET.sendTo(new ProfilesMessage(list), player);
    }
}
