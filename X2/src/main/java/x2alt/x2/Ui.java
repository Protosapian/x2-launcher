package x2alt.x2;

import java.util.LinkedHashSet;
import java.util.List;
import java.util.function.Function;
import net.minecraft.ChatFormatting;
import net.minecraft.core.Holder;
import net.minecraft.core.component.DataComponents;
import net.minecraft.nbt.CompoundTag;
import net.minecraft.network.chat.Component;
import net.minecraft.network.protocol.game.ClientboundSoundPacket;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvent;
import net.minecraft.sounds.SoundSource;
import net.minecraft.world.SimpleContainer;
import net.minecraft.world.SimpleMenuProvider;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.inventory.ChestMenu;
import net.minecraft.world.inventory.ContainerInput;
import net.minecraft.world.inventory.MenuType;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.component.CustomData;
import net.minecraft.world.item.component.ItemLore;
import net.minecraft.world.item.component.TooltipDisplay;

/** A plain chest screen whose slots are buttons. */
public abstract class Ui extends ChestMenu {
	public static final String BUTTON = "x2_button";
	private static final List<MenuType<ChestMenu>> SIZES = List.of(
		MenuType.GENERIC_9x1, MenuType.GENERIC_9x2, MenuType.GENERIC_9x3, MenuType.GENERIC_9x4, MenuType.GENERIC_9x5, MenuType.GENERIC_9x6);

	public record Opening(int id, ServerPlayer player) {}

	protected final ServerPlayer player;
	protected final SimpleContainer box;
	protected final int size;

	protected Ui(Opening opening, int rows) {
		super(SIZES.get(rows - 1), opening.id, opening.player.getInventory(), new SimpleContainer(rows * 9), rows);
		this.player = opening.player;
		this.box = (SimpleContainer) getContainer();
		this.size = rows * 9;
	}

	public static void open(ServerPlayer player, Component title, Function<Opening, Ui> menu) {
		// Skips the close packet that openMenu would send, which would jump the mouse back to the middle.
		if (player.containerMenu != player.inventoryMenu) player.doCloseContainer();
		player.openMenu(new SimpleMenuProvider((id, inventory, p) -> {
			Ui ui = menu.apply(new Opening(id, player));
			ui.draw();
			return ui;
		}, title));
	}

	protected abstract void draw();

	protected abstract void click(int slot);

	@Override
	public void clicked(int slot, int button, ContainerInput input, Player player) {
		if (slot < 0 || slot >= size || input != ContainerInput.PICKUP && input != ContainerInput.QUICK_MOVE) return;
		click(slot);
	}

	protected final void clickItems(int slot, int button, ContainerInput input, Player player) {
		super.clicked(slot, button, input, player);
	}

	@Override
	public ItemStack quickMoveStack(Player player, int slot) {
		return ItemStack.EMPTY;
	}

	protected void fill(int from, int to) {
		ItemStack pane = button("gray_stained_glass_pane", Component.empty());
		pane.set(DataComponents.TOOLTIP_DISPLAY, new TooltipDisplay(false, true, new LinkedHashSet<>()));
		for (int i = from; i < to; i++) box.setItem(i, pane.copy());
	}

	public static Component line(String text, ChatFormatting color) {
		return Component.literal(text).withStyle(style -> style.withItalic(false).withColor(color));
	}

	public static ItemStack button(String item, Component name, Component... lore) {
		return button(new ItemStack(SpawnerType.item(item)), name, lore);
	}

	public static ItemStack button(ItemStack stack, Component name, Component... lore) {
		CompoundTag tag = new CompoundTag();
		tag.putBoolean(BUTTON, true);
		stack.set(DataComponents.CUSTOM_DATA, CustomData.of(tag));
		stack.set(DataComponents.ITEM_NAME, name);
		stack.set(DataComponents.LORE, new ItemLore(List.of(lore)));
		return stack;
	}

	public static void sound(ServerPlayer player, Holder<SoundEvent> sound, float pitch) {
		player.connection.send(new ClientboundSoundPacket(sound, SoundSource.PLAYERS, player.getX(), player.getY(), player.getZ(), 0.6F, pitch, 0));
	}

	public static int room(ServerPlayer player, ItemStack wanted) {
		int room = 0;
		for (ItemStack held : player.getInventory().getNonEquipmentItems()) {
			if (held.isEmpty()) room += wanted.getMaxStackSize();
			else if (ItemStack.isSameItemSameComponents(held, wanted)) room += held.getMaxStackSize() - held.getCount();
		}
		return room;
	}

}
