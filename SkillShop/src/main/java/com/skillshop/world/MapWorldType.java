package com.skillshop.world;

import net.minecraft.world.World;
import net.minecraft.world.WorldType;
import net.minecraft.world.biome.BiomeGenBase;
import net.minecraft.world.biome.WorldChunkManager;
import net.minecraft.world.biome.WorldChunkManagerHell;
import net.minecraft.world.chunk.IChunkProvider;

public class MapWorldType extends WorldType {
    public static WorldType instance;

    public MapWorldType() {
        super("skyrealm");
    }

    public static boolean is(World world) {
        return world.getWorldType() == instance && world.provider.getDimensionId() == 0;
    }

    @Override
    public WorldChunkManager getChunkManager(World world) {
        return new WorldChunkManagerHell(BiomeGenBase.plains, 0.5F);
    }

    @Override
    public IChunkProvider getChunkGenerator(World world, String options) {
        return new MapChunks(world);
    }

    @Override
    public double getHorizon(World world) {
        return 0;
    }

    @Override
    public double voidFadeMagnitude() {
        return 1;
    }

    @Override
    public float getCloudHeight() {
        return 190;
    }
}
