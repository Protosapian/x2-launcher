package x2alt.x2;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerTickEvents;
import net.fabricmc.fabric.api.networking.v1.ServerPlayConnectionEvents;
import net.minecraft.ChatFormatting;
import net.minecraft.network.chat.Component;
import net.minecraft.network.chat.numbers.BlankFormat;
import net.minecraft.network.protocol.game.ClientboundSetDisplayObjectivePacket;
import net.minecraft.network.protocol.game.ClientboundSetObjectivePacket;
import net.minecraft.network.protocol.game.ClientboundSetScorePacket;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.stats.Stats;
import net.minecraft.world.scores.DisplaySlot;
import net.minecraft.world.scores.Objective;
import net.minecraft.world.scores.Scoreboard;
import net.minecraft.world.scores.criteria.ObjectiveCriteria;

/** Sent as packets only, so the world's own scoreboard is never touched. */
public final class Sidebar {
	private static final Objective OBJECTIVE = new Objective(new Scoreboard(), "x2", ObjectiveCriteria.DUMMY,
		Component.literal("X2").withStyle(ChatFormatting.AQUA, ChatFormatting.BOLD), ObjectiveCriteria.RenderType.INTEGER, false, BlankFormat.INSTANCE);
	private static final Map<UUID, List<Component>> SHOWN = new HashMap<>();

	public static void register() {
		ServerPlayConnectionEvents.DISCONNECT.register((connection, server) -> SHOWN.remove(connection.player.getUUID()));
		ServerTickEvents.END_SERVER_TICK.register(server -> {
			if (server.getTickCount() % 10 == 0) server.getPlayerList().getPlayers().forEach(Sidebar::update);
		});
	}

	private static void update(ServerPlayer player) {
		boolean wanted = !Money.sidebarHidden(player) && player.level().getScoreboard().getDisplayObjective(DisplaySlot.SIDEBAR) == null;
		List<Component> shown = SHOWN.get(player.getUUID());
		if (!wanted) {
			if (shown != null) {
				player.connection.send(new ClientboundSetObjectivePacket(OBJECTIVE, ClientboundSetObjectivePacket.METHOD_REMOVE));
				SHOWN.remove(player.getUUID());
			}
			return;
		}
		if (shown == null) {
			player.connection.send(new ClientboundSetObjectivePacket(OBJECTIVE, ClientboundSetObjectivePacket.METHOD_ADD));
			player.connection.send(new ClientboundSetDisplayObjectivePacket(DisplaySlot.SIDEBAR, OBJECTIVE));
		}
		int minutes = player.getStats().getValue(Stats.CUSTOM.get(Stats.PLAY_TIME)) / 1200;
		List<Component> lines = List.of(
			row("$ ", "Money ", Prices.compact(Money.get(player)).substring(1), ChatFormatting.GREEN),
			row("🗡 ", "Kills ", String.format("%,d", player.getStats().getValue(Stats.CUSTOM.get(Stats.MOB_KILLS))), ChatFormatting.RED),
			row("☠ ", "Deaths ", String.format("%,d", player.getStats().getValue(Stats.CUSTOM.get(Stats.DEATHS))), ChatFormatting.GOLD),
			row("⌚ ", "Playtime ", minutes < 60 ? minutes + "m" : minutes / 60 + "h " + minutes % 60 + "m", ChatFormatting.YELLOW));
		for (int i = 0; i < lines.size(); i++) {
			if (shown != null && shown.get(i).equals(lines.get(i))) continue;
			player.connection.send(new ClientboundSetScorePacket("x2_" + i, OBJECTIVE.getName(), lines.size() - i, Optional.of(lines.get(i)), Optional.empty()));
		}
		SHOWN.put(player.getUUID(), lines);
	}

	private static Component row(String icon, String name, String value, ChatFormatting color) {
		return Component.literal(icon).withStyle(color).append(Component.literal(name).withStyle(ChatFormatting.WHITE)).append(value);
	}
}
