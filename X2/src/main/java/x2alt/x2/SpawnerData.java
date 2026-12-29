package x2alt.x2;

import com.mojang.serialization.Codec;
import com.mojang.serialization.codecs.RecordCodecBuilder;
import java.util.LinkedHashMap;
import java.util.Map;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.util.RandomSource;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.ItemStack;

public final class SpawnerData {
	public static final int CYCLE_TICKS = 5 * 20;
	public static final int MAX_STACK = 10_000;
	private static final int PAGE = 45;
	private static final int XP_PER_SPAWNER = 1000;
	private static final int MAX_ROLLS = 256;

	public static final Codec<SpawnerData> CODEC = RecordCodecBuilder.create(i -> i.group(
		Codec.STRING.xmap(SpawnerType::byId, SpawnerType::id).fieldOf("type").forGetter(d -> d.type),
		Codec.INT.fieldOf("stack").forGetter(d -> d.stack),
		Codec.INT.fieldOf("timer").forGetter(d -> d.timer),
		Codec.INT.fieldOf("xp").forGetter(d -> d.xp),
		Codec.unboundedMap(BuiltInRegistries.ITEM.byNameCodec(), Codec.LONG).fieldOf("loot").forGetter(d -> d.loot)
	).apply(i, SpawnerData::new));

	public final SpawnerType type;
	public int stack;
	public int timer;
	public int xp;
	public final Map<Item, Long> loot;

	private SpawnerData(SpawnerType type, int stack, int timer, int xp, Map<Item, Long> loot) {
		this.type = type;
		this.stack = stack;
		this.timer = timer;
		this.xp = xp;
		this.loot = new LinkedHashMap<>(loot);
	}

	public SpawnerData(SpawnerType type) {
		this(type, 1, CYCLE_TICKS, 0, Map.of());
	}

	public long slots() {
		return (long) PAGE * stack;
	}

	public long usedSlots() {
		return loot.entrySet().stream().mapToLong(e -> slotsFor(e.getKey(), e.getValue())).sum();
	}

	private static long slotsFor(Item item, long count) {
		return Math.ceilDiv(count, (long) item.getDefaultMaxStackSize());
	}

	public int maxXp() {
		return XP_PER_SPAWNER * stack;
	}

	public double worth() {
		return loot.entrySet().stream().mapToDouble(e -> Prices.one(e.getKey()) * e.getValue()).sum();
	}

	public void produce(RandomSource random) {
		// Big stacks roll a sample and scale it up, so 10,000 spawners cost the same as 100.
		int rolled = Math.min(stack, MAX_ROLLS);
		int mobs = 0;
		for (int i = 0; i < rolled; i++) mobs += random.nextInt(1, 5);
		double scale = (double) stack / rolled;

		for (SpawnerType.Drop drop : type.drops) {
			long count = 0;
			for (int i = 0; i < mobs; i++) count += random.nextInt(drop.min(), drop.max() + 1);
			add(SpawnerType.item(drop.item()), Math.round(count * scale));
		}
		xp = (int) Math.min(Math.max(xp, maxXp()), xp + Math.round((double) mobs * type.xp * scale));
	}

	private void add(Item item, long count) {
		long held = loot.getOrDefault(item, 0L);
		long free = Math.max(0, slots() - usedSlots()) + slotsFor(item, held);
		long total = Math.min(held + count, Math.max(held, free * item.getDefaultMaxStackSize()));
		if (total > 0) loot.put(item, total);
	}

	public ItemStack stackAt(long slot) {
		for (var entry : loot.entrySet()) {
			long used = slotsFor(entry.getKey(), entry.getValue());
			if (slot < used) {
				int max = entry.getKey().getDefaultMaxStackSize();
				return new ItemStack(entry.getKey(), (int) Math.min(max, entry.getValue() - slot * max));
			}
			slot -= used;
		}
		return ItemStack.EMPTY;
	}

	public void take(Item item, int count) {
		loot.computeIfPresent(item, (i, held) -> held > count ? held - count : null);
	}
}
