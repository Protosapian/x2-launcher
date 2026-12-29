package com.skillshop.world;

import com.skillshop.GemBlock;
import com.skillshop.ProtoCrystal;
import java.io.BufferedReader;
import java.io.ByteArrayInputStream;
import java.io.DataInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.zip.InflaterInputStream;
import net.minecraft.block.Block;
import net.minecraft.block.state.IBlockState;
import net.minecraft.init.Blocks;
import net.minecraft.util.BlockPos;
import org.apache.commons.io.IOUtils;

/** The prebuilt map. Chunks stay deflated in memory and only recently used ones are kept unpacked. */
public final class MapData {
    public static final int HEIGHT = 168;
    private static final int CHUNKS_X = 89, CHUNKS_Z = 96, HALF = 32, HEADER = CHUNKS_X * CHUNKS_Z * 4, PROTO_CRYSTAL = 255, GEM = 254;

    private static final Map<Integer, short[]> UNPACKED = new LinkedHashMap<Integer, short[]>(64, 0.75F, true) {
        @Override
        protected boolean removeEldestEntry(Map.Entry<Integer, short[]> eldest) {
            return size() > 96;
        }
    };
    private static final Map<String, List<BlockPos>> SPOTS = new LinkedHashMap<String, List<BlockPos>>();
    private static ByteBuffer packed;

    private MapData() {}

    public static void load() {
        try (InputStream map = MapData.class.getResourceAsStream("/assets/skillshop/map.bin");
                BufferedReader spots = new BufferedReader(new InputStreamReader(MapData.class.getResourceAsStream("/assets/skillshop/spawns.txt"), "UTF-8"))) {
            packed = ByteBuffer.wrap(IOUtils.toByteArray(map));
            for (String line = spots.readLine(); line != null; line = spots.readLine()) {
                String[] part = line.split(" ");
                List<BlockPos> list = SPOTS.get(part[0]);
                if (list == null) {
                    SPOTS.put(part[0], list = new ArrayList<BlockPos>());
                }
                list.add(new BlockPos(Integer.parseInt(part[1]), Integer.parseInt(part[2]), Integer.parseInt(part[3])));
            }
        } catch (IOException e) {
            throw new RuntimeException("The Skill Shop map is missing from the jar", e);
        }
    }

    public static List<BlockPos> spots(String name) {
        return SPOTS.get(name);
    }

    /** Null where the map is empty sky. Indexed y, z, x. */
    static synchronized short[] chunk(int chunkX, int chunkZ) {
        int cx = chunkX + HALF, cz = chunkZ + HALF;
        if (cx < 0 || cz < 0 || cx >= CHUNKS_X || cz >= CHUNKS_Z) {
            return null;
        }
        int index = cx * CHUNKS_Z + cz;
        int offset = packed.getInt(index * 4);
        if (offset == 0) {
            return null;
        }
        short[] blocks = UNPACKED.get(index);
        if (blocks == null) {
            blocks = new short[16 * 16 * HEIGHT];
            byte[] raw = inflate(HEADER + offset - 1, blocks.length * 2);
            ByteBuffer.wrap(raw).asShortBuffer().get(blocks);
            UNPACKED.put(index, blocks);
        }
        return blocks;
    }

    /** Sky light in the high four bits, block light in the low four, in the same order as the blocks. */
    static byte[] light(int chunkX, int chunkZ) {
        int start = HEADER + packed.getInt(((chunkX + HALF) * CHUNKS_Z + chunkZ + HALF) * 4) - 1;
        return inflate(start + 4 + packed.getInt(start), 16 * 16 * HEIGHT);
    }

    private static byte[] inflate(int start, int size) {
        byte[] raw = new byte[size];
        try (DataInputStream in = new DataInputStream(new InflaterInputStream(new ByteArrayInputStream(packed.array(), start + 4, packed.getInt(start))))) {
            in.readFully(raw);
        } catch (IOException e) {
            throw new RuntimeException("The Skill Shop map is damaged", e);
        }
        return raw;
    }

    @SuppressWarnings("deprecation")
    static IBlockState state(int packedState) {
        int id = packedState >> 4 & 0xFF;
        // Forge picks the real number of a modded block per world.
        return id == GEM ? GemBlock.block.getStateFromMeta(packedState & 15) : id == PROTO_CRYSTAL ? ProtoCrystal.block.getDefaultState() : Block.getBlockById(id).getStateFromMeta(packedState & 15);
    }

    public static IBlockState original(BlockPos pos) {
        short[] blocks = pos.getY() < 0 || pos.getY() >= HEIGHT ? null : chunk(pos.getX() >> 4, pos.getZ() >> 4);
        return blocks == null ? Blocks.air.getDefaultState() : state(blocks[pos.getY() << 8 | (pos.getZ() & 15) << 4 | pos.getX() & 15]);
    }
}
