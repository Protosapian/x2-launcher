package x2alt.x2;

import net.minecraft.ChatFormatting;
import net.minecraft.core.Holder;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.inventory.ContainerInput;
import net.minecraft.world.inventory.Slot;
import net.minecraft.world.item.ItemStack;

public final class SellMenu extends Ui {
	private static final int SPACE = 45;
	private double shown = -1;

	private SellMenu(Opening opening) {
		super(opening, 6);
	}

	public static void open(ServerPlayer player) {
		Ui.open(player, Component.literal("Sell"), SellMenu::new);
	}

	@Override
	protected void draw() {
		fill(SPACE, size);
	}

	@Override
	public void broadcastChanges() {
		double total = 0;
		for (int i = 0; i < SPACE; i++) total += Math.max(0, Prices.worth(box.getItem(i)));
		if (total != shown) {
			shown = total;
			box.setItem(49, button("lime_concrete", line("Sell for " + Prices.exact(Math.floor(total)), ChatFormatting.GREEN),
				line("Closing this menu also sells", ChatFormatting.GRAY)));
		}
		super.broadcastChanges();
	}

	@Override
	public void clicked(int slot, int button, ContainerInput input, Player player) {
		if (slot >= SPACE && slot < size) {
			if (slot == 49 && input == ContainerInput.PICKUP) this.player.closeContainer();
			return;
		}
		clickItems(slot, button, input, player);
	}

	@Override
	protected void click(int slot) {}

	@Override
	public ItemStack quickMoveStack(Player player, int index) {
		Slot slot = slots.get(index);
		if (!slot.hasItem() || index >= SPACE && index < size) return ItemStack.EMPTY;
		ItemStack stack = slot.getItem();
		ItemStack before = stack.copy();
		boolean moved = index < SPACE ? moveItemStackTo(stack, size, slots.size(), true) : moveItemStackTo(stack, 0, SPACE, false);
		if (!moved) return ItemStack.EMPTY;
		if (stack.isEmpty()) slot.setByPlayer(ItemStack.EMPTY);
		else slot.setChanged();
		return before;
	}

	@Override
	public void removed(Player player) {
		super.removed(player);
		double total = 0;
		for (int i = 0; i < SPACE; i++) total += Math.max(0, Prices.worth(box.getItem(i)));
		int sold = 0;
		boolean refused = false;
		for (int i = 0; i < SPACE; i++) {
			ItemStack stack = box.getItem(i);
			if (stack.isEmpty()) continue;
			if (total >= 1 && Prices.worth(stack) >= 0) {
				sold += stack.getCount();
				box.setItem(i, ItemStack.EMPTY);
			} else {
				refused = true;
			}
		}
		for (int i = SPACE; i < size; i++) box.setItem(i, ItemStack.EMPTY);
		clearContainer(player, box);
		if (sold > 0) pay(this.player, (long) total, sold);
		if (refused) this.player.sendSystemMessage(Component.literal("Some items can't be sold, so you got them back.").withStyle(ChatFormatting.RED));
	}

	public static void pay(ServerPlayer player, long money, long items) {
		Money.add(player, money);
		player.sendSystemMessage(Component.literal("+" + Prices.exact(money)).withStyle(ChatFormatting.GREEN)
			.append(Component.literal(" for " + String.format("%,d", items) + (items == 1 ? " item" : " items")).withStyle(ChatFormatting.GRAY)));
		sound(player, Holder.direct(SoundEvents.EXPERIENCE_ORB_PICKUP), 1);
	}

	public static void sellHand(ServerPlayer player) {
		ItemStack held = player.getMainHandItem();
		double worth = held.isEmpty() ? -1 : Prices.worth(held);
		if (worth < 1) {
			player.sendSystemMessage(Component.literal(held.isEmpty() ? "Hold the item you want to sell." : "That can't be sold.").withStyle(ChatFormatting.RED));
			return;
		}
		int count = held.getCount();
		player.getInventory().setSelectedItem(ItemStack.EMPTY);
		pay(player, (long) worth, count);
	}

	/** Leaves gear, spawners, storage boxes and renamed items alone, so one command can't sell what you use. */
	public static void sellAll(ServerPlayer player) {
		var items = player.getInventory().getNonEquipmentItems();
		double total = 0;
		int sold = 0;
		for (int pass = 0; pass < 2; pass++) {
			for (int i = 0; i < items.size(); i++) {
				ItemStack stack = items.get(i);
				if (stack.isEmpty() || stack.getMaxStackSize() == 1 || SpawnerType.of(stack) != null || stack.getCustomName() != null) continue;
				double worth = Prices.worth(stack);
				if (worth < 0) continue;
				if (pass == 0) {
					total += worth;
				} else if (total >= 1) {
					sold += stack.getCount();
					player.getInventory().setItem(i, ItemStack.EMPTY);
				}
			}
		}
		if (sold > 0) pay(player, (long) total, sold);
		else player.sendSystemMessage(Component.literal("You have nothing to sell.").withStyle(ChatFormatting.RED));
	}
}
