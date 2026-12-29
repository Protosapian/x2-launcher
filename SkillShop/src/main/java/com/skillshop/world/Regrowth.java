package com.skillshop.world;

import java.util.HashMap;
import java.util.Iterator;
import java.util.Map;
import net.minecraft.block.state.IBlockState;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.nbt.NBTTagList;
import net.minecraft.nbt.NBTTagLong;
import net.minecraft.util.BlockPos;
import net.minecraft.world.World;
import net.minecraft.world.WorldSavedData;
import net.minecraftforge.common.util.Constants;

/** Broken map blocks waiting to come back. Saved, so quitting mid-regrowth never leaves holes. */
public class Regrowth extends WorldSavedData {
    private static final String NAME = "skillshop_regrowth";

    private final Map<BlockPos, Long> due = new HashMap<BlockPos, Long>();
    private final Map<BlockPos, IBlockState> placeholders = new HashMap<BlockPos, IBlockState>();

    public Regrowth(String name) {
        super(name);
    }

    public static Regrowth get(World world) {
        Regrowth data = (Regrowth) world.getPerWorldStorage().loadData(Regrowth.class, NAME);
        if (data == null) {
            data = new Regrowth(NAME);
            world.getPerWorldStorage().setData(NAME, data);
        }
        return data;
    }

    /** @param placeholder set in place of the broken block on the next tick, or null for air */
    public void add(World world, BlockPos pos, int ticks, IBlockState placeholder) {
        // Blocks that return in the same tick cost the client one chunk redraw instead of one each.
        long at = world.getTotalWorldTime() + ticks;
        due.put(pos, ticks < 40 ? at : (at + 39) / 40 * 40);
        if (placeholder != null) {
            placeholders.put(pos, placeholder);
        }
        markDirty();
    }

    /** Brings back every crop around a spot on the next tick. Returns how many there were. */
    public int water(World world, BlockPos center, int radius) {
        int crops = 0;
        for (Map.Entry<BlockPos, Long> entry : due.entrySet()) {
            BlockPos pos = entry.getKey();
            IBlockState original = MapData.original(pos);
            if (Math.abs(pos.getX() - center.getX()) <= radius && Math.abs(pos.getZ() - center.getZ()) <= radius && Math.abs(pos.getY() - center.getY()) <= 3
                    && (com.skillshop.Xp.ripeCropXp(original) > 0 || com.skillshop.Chopper.cuts(original.getBlock()))) {
                entry.setValue(world.getTotalWorldTime());
                crops++;
            }
        }
        return crops;
    }

    public void tick(World world) {
        for (Map.Entry<BlockPos, IBlockState> entry : placeholders.entrySet()) {
            world.setBlockState(entry.getKey(), entry.getValue(), 2);
        }
        placeholders.clear();
        if (due.isEmpty() || world.getTotalWorldTime() % 5 != 0) {
            return;
        }
        for (Iterator<Map.Entry<BlockPos, Long>> it = due.entrySet().iterator(); it.hasNext();) {
            Map.Entry<BlockPos, Long> entry = it.next();
            if (entry.getValue() <= world.getTotalWorldTime()) {
                world.setBlockState(entry.getKey(), MapData.original(entry.getKey()), 2);
                it.remove();
                markDirty();
            }
        }
    }

    @Override
    public void readFromNBT(NBTTagCompound tag) {
        NBTTagList list = tag.getTagList("blocks", Constants.NBT.TAG_LONG);
        while (list.tagCount() > 0) {
            due.put(BlockPos.fromLong(((NBTTagLong) list.removeTag(0)).getLong()), 0L);
        }
    }

    @Override
    public void writeToNBT(NBTTagCompound tag) {
        NBTTagList list = new NBTTagList();
        for (BlockPos pos : due.keySet()) {
            list.appendTag(new NBTTagLong(pos.toLong()));
        }
        tag.setTag("blocks", list);
    }
}
