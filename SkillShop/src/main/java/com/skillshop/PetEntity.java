package com.skillshop;

import net.minecraft.block.state.IBlockState;
import net.minecraft.entity.Entity;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.util.AxisAlignedBB;
import net.minecraft.util.BlockPos;
import net.minecraft.util.MathHelper;
import net.minecraft.world.World;

/** Only the client works out where a pet walks, so it moves smoothly and costs the server next to nothing. */
public class PetEntity extends Entity {
    static final byte LUNGE = 4;
    public static final int LUNGE_TICKS = 10;
    private static final int PET = 20, OWNER = 21, LEVEL = 22;
    private static final double SIDE = 2.1, AHEAD = 2.2, SNAP = 14;

    private EntityPlayer owner;
    private boolean walking;
    public float limbSwing, limbSwingAmount, prevLimbSwingAmount;
    public int lunge;

    public PetEntity(World world) {
        super(world);
        noClip = true;
        setSize(0.5F, 0.5F);
    }

    PetEntity(World world, EntityPlayer owner, Pet pet) {
        this(world);
        this.owner = owner;
        dataWatcher.updateObject(PET, pet.ordinal());
        dataWatcher.updateObject(OWNER, owner.getEntityId());
        setPosition(owner.posX, owner.posY, owner.posZ);
    }

    @Override
    protected void entityInit() {
        dataWatcher.addObject(PET, 0);
        dataWatcher.addObject(OWNER, 0);
        dataWatcher.addObject(LEVEL, 1);
    }

    public Pet pet() {
        return Pet.ALL[dataWatcher.getWatchableObjectInt(PET)];
    }

    public int level() {
        return dataWatcher.getWatchableObjectInt(LEVEL);
    }

    void setLevel(int level) {
        dataWatcher.updateObject(LEVEL, level);
    }

    public Entity owner() {
        return worldObj.getEntityByID(dataWatcher.getWatchableObjectInt(OWNER));
    }

    @Override
    public void onUpdate() {
        if (!worldObj.isRemote) {
            // After a teleport the client drops the old chunks with the pet in them, so it has to be spawned again.
            if (owner == null || !owner.isEntityAlive() || owner.worldObj != worldObj || getDistanceSqToEntity(owner) > SNAP * SNAP) {
                setDead();
            } else {
                setPosition(owner.posX, owner.posY, owner.posZ);
            }
            return;
        }
        lunge = Math.max(0, lunge - 1);
        prevLimbSwingAmount = limbSwingAmount;
        Entity player = owner();
        if (player == null) {
            return;
        }
        boolean flies = flies(pet());
        double yaw = Math.toRadians(player.rotationYaw), x = player.posX + Math.cos(yaw) * SIDE - Math.sin(yaw) * AHEAD, z = player.posZ + Math.sin(yaw) * SIDE + Math.cos(yaw) * AHEAD;
        double y = flies ? player.posY + 1.2 + Math.sin(ticksExisted * 0.08) * 0.12 : floor(x, player.posY, z);
        double dx = x - posX, dz = z - posZ, away = Math.hypot(dx, dz);
        if (away > SNAP || Math.abs(y - posY) > SNAP) {
            setPosition(x, y, z);
            lastTickPosX = prevPosX = x;
            lastTickPosY = prevPosY = y;
            lastTickPosZ = prevPosZ = z;
            return;
        }
        walking = away > (walking ? 0.35 : 1.8);
        double step = walking || flies ? Math.min(away, Math.max(flies ? 0 : 0.09, away * 0.16)) : 0;
        if (away > 0.01) {
            setPosition(posX + dx / away * step, posY + (y - posY) * (flies ? 0.18 : 0.45), posZ + dz / away * step);
        }
        prevRotationYaw = rotationYaw;
        float face = step > 0.06 ? (float) Math.toDegrees(Math.atan2(dz, dx)) - 90 : player.rotationYaw;
        rotationYaw += MathHelper.wrapAngleTo180_float(face - rotationYaw) * 0.25F;
        limbSwingAmount += (Math.min(1, (float) step * 4) - limbSwingAmount) * 0.4F;
        limbSwing += limbSwingAmount;
    }

    public static boolean flies(Pet pet) {
        switch (pet) {
            case QUARRY_BAT:
            case GEMSCALE_WYRM:
            case CINDERLING:
            case FALLEN_STARLET:
            case CINDER_DRAGON:
            case HARBOR_SQUID:
                return true;
            default:
                return false;
        }
    }

    /** Top of the ground near the owner's feet, or their own height when they are in the air. */
    private double floor(double x, double feet, double z) {
        for (int y = MathHelper.floor_double(feet + 1); y >= feet - 4; y--) {
            BlockPos pos = new BlockPos(x, y, z);
            IBlockState state = worldObj.getBlockState(pos);
            AxisAlignedBB box = state.getBlock().getCollisionBoundingBox(worldObj, pos, state);
            if (box != null && box.maxY <= feet + 1.3) {
                return box.maxY;
            }
        }
        return feet;
    }

    @Override
    public void handleStatusUpdate(byte id) {
        if (id == LUNGE) {
            lunge = LUNGE_TICKS;
        }
    }

    /** The server only knows roughly where the pet is, and would pull it into its owner. */
    @Override
    public void setPositionAndRotation2(double x, double y, double z, float yaw, float pitch, int steps, boolean teleport) {
        if (owner() == null) {
            setPosition(x, y, z);
        }
    }

    @Override
    public boolean writeToNBTOptional(NBTTagCompound tag) {
        return false;
    }

    @Override
    protected void readEntityFromNBT(NBTTagCompound tag) {}

    @Override
    protected void writeEntityToNBT(NBTTagCompound tag) {}
}
