package com.skillshop;

import net.minecraft.entity.Entity;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.MathHelper;
import net.minecraft.world.Teleporter;
import net.minecraft.world.WorldServer;
import net.minecraftforge.common.DimensionManager;

public final class Homes {
    public static final int COUNT = 5;

    private Homes() {}

    private static String key(int slot) {
        return "home_" + slot;
    }

    /** Four ints per home: whether it is set, then x, y, z. The fifth is the dimension. */
    public static int[] summary(EntityPlayerMP player, int slot) {
        NBTTagCompound homes = SkillData.tag(player);
        if (!homes.hasKey(key(slot))) {
            return new int[5];
        }
        NBTTagCompound home = homes.getCompoundTag(key(slot));
        return new int[] {1, MathHelper.floor_double(home.getDouble("x")), MathHelper.floor_double(home.getDouble("y")),
            MathHelper.floor_double(home.getDouble("z")), home.getInteger("dim")};
    }

    public static void set(EntityPlayerMP player, int slot) {
        NBTTagCompound home = new NBTTagCompound();
        home.setDouble("x", player.posX);
        home.setDouble("y", player.posY);
        home.setDouble("z", player.posZ);
        home.setFloat("yaw", player.rotationYaw);
        home.setFloat("pitch", player.rotationPitch);
        home.setInteger("dim", player.dimension);
        SkillData.tag(player).setTag(key(slot), home);
        SkillData.sync(player);
        say(player, EnumChatFormatting.GREEN + "Home " + (slot + 1) + " set.");
    }

    public static void delete(EntityPlayerMP player, int slot) {
        SkillData.tag(player).removeTag(key(slot));
        SkillData.sync(player);
    }

    public static void teleport(EntityPlayerMP player, int slot) {
        if (!SkillData.tag(player).hasKey(key(slot))) {
            say(player, EnumChatFormatting.RED + "Home " + (slot + 1) + " isn't set yet.");
            return;
        }
        NBTTagCompound home = SkillData.tag(player).getCompoundTag(key(slot));
        int dimension = home.getInteger("dim");
        if (!DimensionManager.isDimensionRegistered(dimension)) {
            say(player, EnumChatFormatting.RED + "That dimension no longer exists.");
            return;
        }
        player.mountEntity(null);
        if (player.riddenByEntity != null) {
            player.riddenByEntity.mountEntity(null);
        }
        if (player.dimension != dimension) {
            player.mcServer.getConfigurationManager().transferPlayerToDimension(player, dimension, new NoPortal(player.mcServer.worldServerForDimension(dimension)));
            // Changing dimension rebuilds the client player, which forgets flight and XP until told again.
            player.sendPlayerAbilities();
            player.addExperienceLevel(0);
            SkillData.sync(player);
        }
        player.playerNetServerHandler.setPlayerLocation(home.getDouble("x"), home.getDouble("y"), home.getDouble("z"), home.getFloat("yaw"), home.getFloat("pitch"));
        player.fallDistance = 0;
        player.worldObj.playSoundAtEntity(player, "mob.endermen.portal", 0.6F, 1.0F);
    }

    private static void say(EntityPlayerMP player, String text) {
        player.addChatMessage(new ChatComponentText(text));
    }

    private static class NoPortal extends Teleporter {
        NoPortal(WorldServer world) {
            super(world);
        }

        @Override
        public void placeInPortal(Entity entity, float yaw) {}
    }
}
