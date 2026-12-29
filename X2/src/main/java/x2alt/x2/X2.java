package x2alt.x2;

import net.minecraft.commands.arguments.LongArgument;
import net.minecraft.commands.arguments.StringArgument;
import com.mojang.brigadier.builder.LiteralArgumentBuilder;
import net.fabricmc.api.ModInitializer;
import net.fabricmc.fabric.api.command.v2.CommandRegistrationCallback;
import net.minecraft.ChatFormatting;
import net.minecraft.commands.CommandPermissionLevels;
import net.minecraft.commands.CommandSourceStack;
import net.minecraft.commands.Commands;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.item.ItemStack;

public class X2 implements ModInitializer {
	private interface Action {
		void run(ServerPlayer player);
	}

	@Override
	public void onInitialize() {
		Spawners.register();
		Sidebar.register();
		CommandRegistrationCallback.EVENT.register((dispatcher, context, selection) -> {
			dispatcher.register(command("shop", ShopMenus::openShop)
				.then(Commands.argument("item", StringArgument.greedyString()).executes(c -> {
					ShopMenus.search(c.getSource().getPlayerOrException(), StringArgument.getString(c, "item"));
					return 1;
				})));
			dispatcher.register(command("sell", SellMenu::open).then(command("hand", SellMenu::sellHand)).then(command("all", SellMenu::sellAll)));
			dispatcher.register(command("bal", X2::balance));
			dispatcher.register(command("balance", X2::balance));
			dispatcher.register(command("worth", X2::worth));
			dispatcher.register(command("sidebar", Money::toggleSidebar));
			dispatcher.register(Commands.literal("eco").requires(Commands.hasPermission(CommandPermissionLevels.LEVEL_GAMEMASTERS))
				.then(Commands.literal("give").then(Commands.argument("amount", LongArgument.longArg(1, 1_000_000_000_000L)).executes(c -> {
					ServerPlayer player = c.getSource().getPlayerOrException();
					Money.add(player, LongArgument.getLong(c, "amount"));
					balance(player);
					return 1;
				})))
				.then(Commands.literal("set").then(Commands.argument("amount", LongArgument.longArg(0, 1_000_000_000_000L)).executes(c -> {
					ServerPlayer player = c.getSource().getPlayerOrException();
					Money.set(player, LongArgument.getLong(c, "amount"));
					balance(player);
					return 1;
				}))));
		});
	}

	private static LiteralArgumentBuilder<CommandSourceStack> command(String name, Action action) {
		return Commands.literal(name).executes(c -> {
			action.run(c.getSource().getPlayerOrException());
			return 1;
		});
	}

	private static void balance(ServerPlayer player) {
		player.sendSystemMessage(Component.literal("You have " + Prices.exact(Money.get(player))).withStyle(ChatFormatting.GREEN));
	}

	private static void worth(ServerPlayer player) {
		ItemStack held = player.getMainHandItem();
		double worth = held.isEmpty() ? -1 : Prices.worth(held);
		player.sendSystemMessage(worth < 0
			? Component.literal("That can't be sold.").withStyle(ChatFormatting.RED)
			: Component.literal(held.getCount() + "x ").append(held.getHoverName()).append(" is worth " + Prices.exact(worth)).withStyle(ChatFormatting.GREEN));
	}
}
