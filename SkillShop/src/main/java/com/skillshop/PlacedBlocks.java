package com.skillshop;

import java.util.HashSet;
import java.util.Set;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.util.BlockPos;
import net.minecraft.world.World;
import net.minecraft.world.WorldSavedData;

/** Player-placed blocks, remembered so that re-mining them gives no XP. */
public class PlacedBlocks extends WorldSavedData {
    private static final String NAME = SkillShop.MODID + "_placed";

    private final Set<Long> positions = new HashSet<Long>();

    public PlacedBlocks(String name) {
        super(name);
    }

    public static PlacedBlocks get(World world) {
        PlacedBlocks data = (PlacedBlocks) world.getPerWorldStorage().loadData(PlacedBlocks.class, NAME);
        if (data == null) {
            data = new PlacedBlocks(NAME);
            world.getPerWorldStorage().setData(NAME, data);
        }
        return data;
    }

    public void add(BlockPos pos) {
        if (positions.add(pos.toLong())) {
            markDirty();
        }
    }

    public boolean remove(BlockPos pos) {
        boolean removed = positions.remove(pos.toLong());
        if (removed) {
            markDirty();
        }
        return removed;
    }

    public boolean contains(BlockPos pos) {
        return positions.contains(pos.toLong());
    }

    @Override
    public void readFromNBT(NBTTagCompound nbt) {
        int[] packed = nbt.getIntArray("pos");
        for (int i = 0; i < packed.length; i += 2) {
            positions.add((long) packed[i] << 32 | packed[i + 1] & 0xFFFFFFFFL);
        }
    }

    @Override
    public void writeToNBT(NBTTagCompound nbt) {
        // 1.8.9 NBT has no long array.
        int[] packed = new int[positions.size() * 2];
        int i = 0;
        for (long pos : positions) {
            packed[i++] = (int) (pos >> 32);
            packed[i++] = (int) pos;
        }
        nbt.setIntArray("pos", packed);
    }
}
