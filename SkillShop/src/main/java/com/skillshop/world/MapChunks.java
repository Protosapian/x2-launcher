package com.skillshop.world;

import java.util.Collections;
import java.util.List;
import net.minecraft.entity.EnumCreatureType;
import net.minecraft.util.BlockPos;
import net.minecraft.util.IProgressUpdate;
import net.minecraft.world.World;
import net.minecraft.world.biome.BiomeGenBase;
import net.minecraft.world.biome.BiomeGenBase.SpawnListEntry;
import net.minecraft.world.chunk.Chunk;
import net.minecraft.world.chunk.ChunkPrimer;
import net.minecraft.world.chunk.IChunkProvider;
import net.minecraft.world.chunk.storage.ExtendedBlockStorage;

class MapChunks implements IChunkProvider {
    private final World world;

    MapChunks(World world) {
        this.world = world;
    }

    @Override
    public Chunk provideChunk(int chunkX, int chunkZ) {
        ChunkPrimer primer = new ChunkPrimer();
        short[] blocks = MapData.chunk(chunkX, chunkZ);
        if (blocks != null) {
            for (int i = 0; i < blocks.length; i++) {
                if (blocks[i] != 0) {
                    primer.setBlockState(i & 15, i >> 8, i >> 4 & 15, MapData.state(blocks[i]));
                }
            }
        }
        Chunk chunk = new Chunk(world, primer, chunkX, chunkZ);
        byte[] biomes = new byte[256];
        for (int i = 0; i < 256; i++) {
            biomes[i] = (byte) biome(chunkX * 16 + (i & 15), chunkZ * 16 + (i >> 4)).biomeID;
        }
        chunk.setBiomeArray(biomes);
        chunk.generateSkylightMap();
        if (blocks != null) {
            // Vanilla lights new chunks a little per tick, which stalls the first visit and leaves caves and forests black.
            byte[] light = MapData.light(chunkX, chunkZ);
            for (ExtendedBlockStorage section : chunk.getBlockStorageArray()) {
                for (int i = 0; section != null && i < 4096; i++) {
                    int index = (section.getYLocation() << 8) + i, value = index < light.length ? light[index] : 0xF0;
                    section.setExtSkylightValue(i & 15, i >> 8, i >> 4 & 15, value >> 4 & 15);
                    section.setExtBlocklightValue(i & 15, i >> 8, i >> 4 & 15, value & 15);
                }
            }
        }
        chunk.setTerrainPopulated(true);
        chunk.setLightPopulated(true);
        return chunk;
    }

    /** Puts the current map into a chunk that was saved with an older one. */
    static void renew(Chunk chunk) {
        Chunk fresh = new MapChunks(chunk.getWorld()).provideChunk(chunk.xPosition, chunk.zPosition);
        chunk.setStorageArrays(fresh.getBlockStorageArray());
        chunk.setBiomeArray(fresh.getBiomeArray());
        chunk.setHeightMap(fresh.getHeightMap());
        chunk.setChunkModified();
    }

    private static BiomeGenBase biome(int x, int z) {
        switch (Zone.island(x, z)) {
            case FROST:
            case GLACIER:
                return BiomeGenBase.icePlains;
            case GRAVE:
            case WEB:
            case FEN:
                return BiomeGenBase.swampland;
            case CINDER:
            case BONE:
            case BLOOD:
            case DUNES:
                return BiomeGenBase.desert;
            case VOID:
            case STAR:
            case MAW:
                return BiomeGenBase.sky;
            case WOOD:
                return BiomeGenBase.forest;
            case TEMPLE:
                return BiomeGenBase.jungle;
            case MUSH:
                return BiomeGenBase.mushroomIsland;
            default:
                return BiomeGenBase.plains;
        }
    }

    @Override
    public Chunk provideChunk(BlockPos pos) {
        return provideChunk(pos.getX() >> 4, pos.getZ() >> 4);
    }

    @Override
    public boolean chunkExists(int x, int z) {
        return true;
    }

    @Override
    public void populate(IChunkProvider provider, int x, int z) {}

    @Override
    public boolean populateChunk(IChunkProvider provider, Chunk chunk, int x, int z) {
        return false;
    }

    @Override
    public boolean saveChunks(boolean all, IProgressUpdate progress) {
        return true;
    }

    @Override
    public boolean unloadQueuedChunks() {
        return false;
    }

    @Override
    public boolean canSave() {
        return true;
    }

    @Override
    public String makeString() {
        return "SkyRealm";
    }

    @Override
    public List<SpawnListEntry> getPossibleCreatures(EnumCreatureType type, BlockPos pos) {
        return Collections.emptyList();
    }

    @Override
    public BlockPos getStrongholdGen(World world, String name, BlockPos pos) {
        return null;
    }

    @Override
    public int getLoadedChunkCount() {
        return 0;
    }

    @Override
    public void recreateStructures(Chunk chunk, int x, int z) {}

    @Override
    public void saveExtraData() {}
}
