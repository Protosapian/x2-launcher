package x2alt.x2;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import net.minecraft.ChatFormatting;
import net.minecraft.core.Holder;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.world.item.ItemStack;

public final class ShopMenus {
	public record Offer(ItemStack item, long price) {}

	public static void openShop(ServerPlayer player) {
		Ui.open(player, Component.literal("Shop"), Home::new);
	}

	public static void search(ServerPlayer player, String query) {
		String wanted = query.toLowerCase(Locale.ROOT).trim();
		List<Offer> found = new ArrayList<>();
		for (SpawnerType type : SpawnerType.values()) {
			if (type.title().getString().toLowerCase(Locale.ROOT).contains(wanted)) found.add(new Offer(type.stack(1), type.price));
		}
		for (String id : Prices.forSale().keySet()) {
			Offer offer = offer(id);
			if (id.replace('_', ' ').contains(wanted) || offer.item.getHoverName().getString().toLowerCase(Locale.ROOT).contains(wanted)) found.add(offer);
		}
		if (found.isEmpty()) {
			player.sendSystemMessage(Component.literal("The shop has no \"" + query + "\".").withStyle(ChatFormatting.RED));
			return;
		}
		openList(player, "Shop: " + query, found, 0);
	}

	private static Offer offer(String id) {
		return new Offer(new ItemStack(SpawnerType.item(id)), Prices.buy(id));
	}

	private static void openList(ServerPlayer player, String title, List<Offer> offers, int page) {
		Ui.open(player, Component.literal(title), o -> new Listing(o, title, offers, page));
	}

	private static final class Home extends Ui {
		private static final int[] SLOTS = {10, 11, 12, 13, 14, 15, 16, 19, 20, 21, 22, 23, 24, 25};

		Home(Opening opening) {
			super(opening, 4);
		}

		@Override
		protected void draw() {
			fill(0, size);
			box.setItem(SLOTS[0], button("spawner", line("Spawners", ChatFormatting.GREEN), line("Loot machines you can stack", ChatFormatting.GRAY)));
			for (int i = 0; i < Prices.CATEGORIES.size(); i++) {
				var category = Prices.CATEGORIES.get(i);
				box.setItem(SLOTS[i + 1], button(category.icon(), line(category.name(), ChatFormatting.GREEN), line(category.about(), ChatFormatting.GRAY)));
			}
			box.setItem(SLOTS[13], button("emerald", line("Sell items", ChatFormatting.GOLD), line("Same as /sell", ChatFormatting.GRAY)));
			box.setItem(31, button("gold_ingot", line("Balance: " + Prices.exact(Money.get(player)), ChatFormatting.GREEN)));
		}

		@Override
		protected void click(int slot) {
			int index = Arrays.binarySearch(SLOTS, slot);
			if (index < 0) return;
			sound(player, SoundEvents.UI_BUTTON_CLICK, 1);
			if (index == 0) {
				openList(player, "Shop: Spawners", Arrays.stream(SpawnerType.values()).map(t -> new Offer(t.stack(1), t.price)).toList(), 0);
			} else if (index == 13) {
				SellMenu.open(player);
			} else {
				var category = Prices.CATEGORIES.get(index - 1);
				openList(player, "Shop: " + category.name(), category.items().stream().map(ShopMenus::offer).toList(), 0);
			}
		}
	}

	private static final class Listing extends Ui {
		private final String title;
		private final List<Offer> offers;
		private int page;

		Listing(Opening opening, String title, List<Offer> offers, int page) {
			super(opening, 6);
			this.title = title;
			this.offers = offers;
			this.page = page;
		}

		@Override
		protected void draw() {
			box.clearContent();
			for (int i = 0; i < 45 && page * 45 + i < offers.size(); i++) {
				Offer offer = offers.get(page * 45 + i);
				ItemStack shown = offer.item.copy();
				box.setItem(i, button(shown, shown.getItemName(),
					line("Price: " + Prices.exact(offer.price), ChatFormatting.GREEN), line("Click to buy", ChatFormatting.GRAY)));
			}
			fill(45, 54);
			box.setItem(45, button("oak_door", line("Back", ChatFormatting.RED)));
			box.setItem(49, button("gold_ingot", line("Balance: " + Prices.exact(Money.get(player)), ChatFormatting.GREEN)));
			if (page > 0) box.setItem(48, button("arrow", line("Previous page", ChatFormatting.YELLOW)));
			if ((page + 1) * 45 < offers.size()) box.setItem(50, button("arrow", line("Next page", ChatFormatting.YELLOW)));
		}

		@Override
		protected void click(int slot) {
			int index = page * 45 + slot;
			if (slot < 45 && index < offers.size()) {
				Ui.open(player, Component.literal("Buy"), o -> new Buy(o, offers.get(index), () -> openList(player, title, offers, page)));
			} else if (slot == 45) {
				openShop(player);
			} else if (slot == 48 && page > 0) {
				page--;
				draw();
			} else if (slot == 50 && (page + 1) * 45 < offers.size()) {
				page++;
				draw();
			} else {
				return;
			}
			sound(player, SoundEvents.UI_BUTTON_CLICK, 1);
		}
	}

	private static final class Buy extends Ui {
		private final Offer offer;
		private final Runnable back;
		private final int max;
		private int amount = 1;

		Buy(Opening opening, Offer offer, Runnable back) {
			super(opening, 3);
			this.offer = offer;
			this.back = back;
			this.max = offer.item.getMaxStackSize();
		}

		@Override
		protected void draw() {
			fill(0, size);
			if (max > 1) {
				box.setItem(9, button("red_stained_glass_pane", line("Set to 1", ChatFormatting.RED)));
				box.setItem(10, button("red_stained_glass_pane", line("-10", ChatFormatting.RED)));
				box.setItem(11, button("red_stained_glass_pane", line("-1", ChatFormatting.RED)));
				box.setItem(15, button("lime_stained_glass_pane", line("+1", ChatFormatting.GREEN)));
				box.setItem(16, button("lime_stained_glass_pane", line("+10", ChatFormatting.GREEN)));
				box.setItem(17, button("lime_stained_glass_pane", line("Set to " + max, ChatFormatting.GREEN)));
			}
			long total = offer.price * amount;
			box.setItem(13, button(offer.item.copyWithCount(amount), offer.item.getItemName(),
				line("Price: " + Prices.exact(total), ChatFormatting.GREEN),
				line("Balance: " + Prices.exact(Money.get(player)), ChatFormatting.GRAY)));
			box.setItem(21, button("red_concrete", line("Cancel", ChatFormatting.RED)));
			box.setItem(23, button("lime_concrete", line("Buy " + amount + " for " + Prices.exact(total), ChatFormatting.GREEN)));
		}

		@Override
		protected void click(int slot) {
			switch (slot) {
				case 9 -> amount = 1;
				case 10 -> amount -= 10;
				case 11 -> amount--;
				case 15 -> amount++;
				case 16 -> amount += 10;
				case 17 -> amount = max;
				case 21 -> {
					back.run();
					return;
				}
				case 23 -> {
					buy();
					draw();
					return;
				}
				default -> {
					return;
				}
			}
			amount = Math.clamp(amount, 1, max);
			sound(player, SoundEvents.UI_BUTTON_CLICK, 1);
			draw();
		}

		private void buy() {
			long total = offer.price * amount;
			String problem = Money.get(player) < total ? "You need " + Prices.exact(total - Money.get(player)) + " more."
				: Ui.room(player, offer.item) < amount ? "Your inventory is full." : null;
			if (problem != null) {
				player.sendSystemMessage(Component.literal(problem).withStyle(ChatFormatting.RED));
				sound(player, Holder.direct(SoundEvents.VILLAGER_NO), 1);
				return;
			}
			Money.add(player, -total);
			player.getInventory().add(offer.item.copyWithCount(amount));
			player.sendSystemMessage(Component.literal("Bought " + amount + "x ").append(offer.item.getItemName())
				.append(" for " + Prices.exact(total)).withStyle(ChatFormatting.GREEN));
			sound(player, Holder.direct(SoundEvents.EXPERIENCE_ORB_PICKUP), 1);
		}
	}
}
