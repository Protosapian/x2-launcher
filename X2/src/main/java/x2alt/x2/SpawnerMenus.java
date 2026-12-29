package x2alt.x2;

import java.util.List;
import net.minecraft.ChatFormatting;
import net.minecraft.core.Holder;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.block.entity.SpawnerBlockEntity;

public final class SpawnerMenus {
	public static void open(ServerPlayer player, SpawnerBlockEntity block, SpawnerData data) {
		Ui.open(player, title(data), o -> new Home(o, block, data));
	}

	private static Component title(SpawnerData data) {
		return Component.literal(String.format("%,dx ", data.stack)).append(data.type.title());
	}

	private abstract static class SpawnerUi extends Ui {
		protected final SpawnerBlockEntity block;
		protected final SpawnerData data;
		private int age;

		SpawnerUi(Opening opening, int rows, SpawnerBlockEntity block, SpawnerData data) {
			super(opening, rows);
			this.block = block;
			this.data = data;
		}

		@Override
		public boolean stillValid(Player player) {
			return !block.isRemoved() && player.isWithinBlockInteractionRange(block.getBlockPos(), 4);
		}

		@Override
		public void broadcastChanges() {
			if (++age % 20 == 0) draw();
			super.broadcastChanges();
		}

		protected ItemStack sellButton() {
			return button("gold_ingot", line("Sell all loot", ChatFormatting.GOLD),
				line("Worth " + Prices.exact(Math.floor(data.worth())), ChatFormatting.GREEN));
		}

		protected ItemStack xpButton() {
			return button("experience_bottle", line("Collect XP", ChatFormatting.AQUA),
				line(String.format("%,d / %,d XP", data.xp, data.maxXp()), ChatFormatting.GREEN));
		}

		protected boolean sell() {
			long money = (long) data.worth();
			if (money < 1) return false;
			long items = data.loot.values().stream().mapToLong(Long::longValue).sum();
			data.loot.clear();
			block.setChanged();
			SellMenu.pay(player, money, items);
			return true;
		}

		protected boolean collectXp() {
			if (data.xp == 0) return false;
			player.giveExperiencePoints(data.xp);
			data.xp = 0;
			block.setChanged();
			sound(player, Holder.direct(SoundEvents.PLAYER_LEVELUP), 1);
			return true;
		}
	}

	private static final class Home extends SpawnerUi {
		Home(Opening opening, SpawnerBlockEntity block, SpawnerData data) {
			super(opening, 3, block, data);
		}

		@Override
		protected void draw() {
			fill(0, size);
			box.setItem(11, button("chest", line("Loot storage", ChatFormatting.YELLOW),
				line(String.format("%,d / %,d slots", data.usedSlots(), data.slots()), ChatFormatting.GREEN),
				line("Click to open", ChatFormatting.GRAY)));
			boolean near = block.getLevel().hasNearbyAlivePlayer(block.getBlockPos().getX() + 0.5, block.getBlockPos().getY() + 0.5, block.getBlockPos().getZ() + 0.5, Spawners.RANGE);
			box.setItem(13, button(data.type.stack(1), data.type.title().copy().withStyle(ChatFormatting.YELLOW),
				line(String.format("Stack: %,d", data.stack), ChatFormatting.GREEN),
				line(near ? "Next loot in " + Math.ceilDiv(data.timer, 20) + "s" : "Paused, stand closer", ChatFormatting.GREEN),
				line("Loot worth " + Prices.exact(Math.floor(data.worth())), ChatFormatting.GREEN),
				line("Click to sell loot and collect XP", ChatFormatting.GRAY)));
			box.setItem(15, xpButton());
		}

		@Override
		protected void click(int slot) {
			if (slot == 11) {
				sound(player, SoundEvents.UI_BUTTON_CLICK, 1);
				Ui.open(player, title(data), o -> new Storage(o, block, data));
				return;
			}
			if (slot == 13) {
				sell();
				collectXp();
			} else if (slot == 15) {
				collectXp();
			}
			draw();
		}
	}

	private static final class Storage extends SpawnerUi {
		private long page;

		Storage(Opening opening, SpawnerBlockEntity block, SpawnerData data) {
			super(opening, 6, block, data);
		}

		private long pages() {
			return Math.max(1, Math.ceilDiv(data.usedSlots(), 45L));
		}

		@Override
		protected void draw() {
			page = Math.min(page, pages() - 1);
			for (int i = 0; i < 45; i++) box.setItem(i, data.stackAt(page * 45 + i));
			fill(45, 54);
			if (page > 0) box.setItem(45, button("arrow", line("Previous page", ChatFormatting.YELLOW)));
			box.setItem(46, button("oak_door", line("Back", ChatFormatting.RED)));
			box.setItem(48, button("hopper", line("Take all", ChatFormatting.YELLOW), line("Fills your inventory", ChatFormatting.GRAY)));
			box.setItem(49, sellButton());
			box.setItem(50, xpButton());
			box.setItem(52, button("paper", line(String.format("Page %,d of %,d", page + 1, pages()), ChatFormatting.WHITE)));
			if (page + 1 < pages()) box.setItem(53, button("arrow", line("Next page", ChatFormatting.YELLOW)));
		}

		@Override
		protected void click(int slot) {
			if (slot < 45) {
				ItemStack stack = data.stackAt(page * 45 + slot);
				if (!stack.isEmpty()) take(stack.getItem(), stack.getCount());
			} else if (slot == 45 && page > 0) {
				page--;
			} else if (slot == 46) {
				SpawnerMenus.open(player, block, data);
				return;
			} else if (slot == 48) {
				for (var entry : List.copyOf(data.loot.entrySet())) take(entry.getKey(), entry.getValue());
			} else if (slot == 49) {
				sell();
			} else if (slot == 50) {
				collectXp();
			} else if (slot == 53 && page + 1 < pages()) {
				page++;
			}
			draw();
		}

		private void take(Item item, long wanted) {
			int count = (int) Math.min(wanted, room(player, new ItemStack(item)));
			data.take(item, count);
			block.setChanged();
			for (int left = count; left > 0; left -= item.getDefaultMaxStackSize()) {
				player.getInventory().add(new ItemStack(item, Math.min(left, item.getDefaultMaxStackSize())));
			}
		}
	}
}
