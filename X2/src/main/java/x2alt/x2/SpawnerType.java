package x2alt.x2;

import java.util.List;
import java.util.Locale;
import net.minecraft.ChatFormatting;
import net.minecraft.core.component.DataComponents;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.nbt.CompoundTag;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;
import net.minecraft.world.item.component.CustomData;
import net.minecraft.world.item.component.ItemLore;
import org.jspecify.annotations.Nullable;

public enum SpawnerType {
	ZOMBIE(2_500, 5, drop("rotten_flesh", 0, 2)),
	ZOMBIFIED_PIGLIN(4_000, 5, drop("gold_nugget", 1, 3), drop("rotten_flesh", 0, 1)),
	SPIDER(6_000, 5, drop("string", 0, 2), drop("spider_eye", 0, 1)),
	MAGMA_CUBE(6_000, 4, drop("magma_cream", 0, 1)),
	ENDERMAN(7_500, 5, drop("ender_pearl", 0, 1)),
	PIG(8_000, 2, drop("porkchop", 1, 3)),
	SKELETON(9_000, 5, drop("bone", 0, 2), drop("arrow", 0, 2)),
	CREEPER(10_000, 5, drop("gunpowder", 0, 2)),
	BLAZE(12_000, 10, drop("blaze_rod", 0, 1)),
	COW(14_000, 2, drop("beef", 1, 3), drop("leather", 0, 2)),
	IRON_GOLEM(40_000, 0, drop("iron_ingot", 3, 5), drop("poppy", 0, 2));

	private static final String KEY = "x2_spawner";

	public record Drop(String item, int min, int max) {}

	public final long price;
	public final int xp;
	public final List<Drop> drops;

	SpawnerType(long price, int xp, Drop... drops) {
		this.price = price;
		this.xp = xp;
		this.drops = List.of(drops);
	}

	private static Drop drop(String item, int min, int max) {
		return new Drop(item, min, max);
	}

	public String id() {
		return name().toLowerCase(Locale.ROOT);
	}

	public EntityType<?> entity() {
		return BuiltInRegistries.ENTITY_TYPE.getValue(Identifier.withDefaultNamespace(id()));
	}

	public Component title() {
		return Component.translatable(entity().getDescriptionId()).append(" Spawner");
	}

	public ItemStack stack(int count) {
		ItemStack stack = new ItemStack(Items.SPAWNER, count);
		CompoundTag tag = new CompoundTag();
		tag.putString(KEY, id());
		stack.set(DataComponents.CUSTOM_DATA, CustomData.of(tag));
		stack.set(DataComponents.ITEM_NAME, title().copy().withStyle(ChatFormatting.YELLOW));
		stack.set(DataComponents.ITEM_MODEL, Identifier.fromNamespaceAndPath("x2", id() + "_spawner"));
		stack.set(DataComponents.LORE, new ItemLore(List.of(
			Ui.line("Makes loot and XP, never mobs", ChatFormatting.GRAY),
			Ui.line("Sneak + right-click a placed one to stack", ChatFormatting.GRAY))));
		return stack;
	}

	public static @Nullable SpawnerType of(ItemStack stack) {
		CustomData data = stack.get(DataComponents.CUSTOM_DATA);
		return data == null || !stack.is(Items.SPAWNER) ? null : byId(data.copyTag().getStringOr(KEY, ""));
	}

	public static @Nullable SpawnerType byId(String id) {
		for (SpawnerType type : values()) {
			if (type.id().equals(id)) return type;
		}
		return null;
	}

	public static Item item(String id) {
		return BuiltInRegistries.ITEM.getValue(Identifier.withDefaultNamespace(id));
	}
}
