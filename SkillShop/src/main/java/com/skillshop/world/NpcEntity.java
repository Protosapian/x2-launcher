package com.skillshop.world;

import net.minecraft.entity.passive.EntityVillager;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.util.DamageSource;
import net.minecraft.world.World;

public class NpcEntity extends EntityVillager {
    private Npc npc;

    public NpcEntity(World world) {
        super(world);
    }

    void setup(Npc type) {
        npc = type;
        tasks.taskEntries.clear();
        targetTasks.taskEntries.clear();
        setProfession(type.profession);
        setCustomNameTag(type.label());
        setAlwaysRenderNameTag(true);
        enablePersistence();
    }

    @Override
    public void onLivingUpdate() {
        super.onLivingUpdate();
        EntityPlayer player = worldObj.isRemote ? null : worldObj.getClosestPlayerToEntity(this, 10);
        if (player != null) {
            float yaw = (float) Math.toDegrees(Math.atan2(player.posZ - posZ, player.posX - posX)) - 90;
            rotationYaw = renderYawOffset = yaw;
            setRotationYawHead(yaw);
        }
    }

    @Override
    public void moveEntityWithHeading(float strafe, float forward) {}

    @Override
    public boolean canBePushed() {
        return false;
    }

    @Override
    public boolean interact(EntityPlayer player) {
        if (player instanceof EntityPlayerMP && npc != null) {
            Realm.talk((EntityPlayerMP) player, npc);
        }
        return true;
    }

    @Override
    public boolean attackEntityFrom(DamageSource source, float amount) {
        if (source.getEntity() instanceof EntityPlayer && !worldObj.isRemote) {
            interact((EntityPlayer) source.getEntity());
        }
        return false;
    }

    @Override
    protected String getLivingSound() {
        return null;
    }

    // Merchants are placed fresh each session, so none are ever saved with a chunk.
    @Override
    public boolean writeToNBTOptional(NBTTagCompound tag) {
        return false;
    }
}
