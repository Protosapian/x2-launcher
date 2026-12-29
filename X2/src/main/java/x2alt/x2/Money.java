package x2alt.x2;

import com.mojang.serialization.Codec;
import com.mojang.serialization.codecs.RecordCodecBuilder;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import net.minecraft.core.UUIDUtil;
import net.minecraft.resources.Identifier;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.util.datafix.DataFixTypes;
import net.minecraft.world.level.saveddata.SavedData;
import net.minecraft.world.level.saveddata.SavedDataType;

/** Kept outside the player file: on logout that file is written before an open /sell menu pays out. */
public final class Money extends SavedData {
	private static final Codec<Money> CODEC = RecordCodecBuilder.create(i -> i.group(
		Codec.unboundedMap(UUIDUtil.STRING_CODEC, Codec.LONG).fieldOf("balances").forGetter(m -> m.balances),
		UUIDUtil.STRING_CODEC.listOf().fieldOf("hidden_sidebars").forGetter(m -> List.copyOf(m.hiddenSidebars))
	).apply(i, Money::new));
	private static final SavedDataType<Money> TYPE = new SavedDataType<>(
		Identifier.fromNamespaceAndPath("x2", "money"), () -> new Money(Map.of(), List.of()), CODEC, DataFixTypes.SAVED_DATA_COMMAND_STORAGE);

	private final Map<UUID, Long> balances;
	private final Set<UUID> hiddenSidebars;

	private Money(Map<UUID, Long> balances, List<UUID> hiddenSidebars) {
		this.balances = new HashMap<>(balances);
		this.hiddenSidebars = new HashSet<>(hiddenSidebars);
	}

	private static Money of(ServerPlayer player) {
		return player.level().getServer().getDataStorage().computeIfAbsent(TYPE);
	}

	public static long get(ServerPlayer player) {
		return of(player).balances.getOrDefault(player.getUUID(), 0L);
	}

	public static void set(ServerPlayer player, long amount) {
		Money money = of(player);
		money.balances.put(player.getUUID(), amount);
		money.setDirty();
	}

	public static void add(ServerPlayer player, long amount) {
		set(player, get(player) + amount);
	}

	public static boolean sidebarHidden(ServerPlayer player) {
		return of(player).hiddenSidebars.contains(player.getUUID());
	}

	public static void toggleSidebar(ServerPlayer player) {
		Money money = of(player);
		if (!money.hiddenSidebars.remove(player.getUUID())) money.hiddenSidebars.add(player.getUUID());
		money.setDirty();
	}
}
