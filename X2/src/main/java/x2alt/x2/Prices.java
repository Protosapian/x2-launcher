package x2alt.x2;

import com.google.gson.Gson;
import com.google.gson.reflect.TypeToken;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.UncheckedIOException;
import java.lang.reflect.Type;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import net.minecraft.core.component.DataComponents;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.world.item.Item;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.component.BundleContents;
import net.minecraft.world.item.component.ItemContainerContents;
import net.minecraft.world.item.enchantment.ItemEnchantments;

public final class Prices {
	private static final double PER_ENCHANT_LEVEL = 25;

	public record Table(Map<String, Double> sell, Map<String, Long> buy) {}

	public record Category(String name, String icon, String about, List<String> items) {}

	private static final Table TABLE = read("prices.json", Table.class);
	public static final List<Category> CATEGORIES = read("shop.json", new TypeToken<List<Category>>() {}.getType());

	private static <T> T read(String file, Type type) {
		try (var in = new InputStreamReader(Prices.class.getResourceAsStream("/x2/" + file), StandardCharsets.UTF_8)) {
			return new Gson().fromJson(in, type);
		} catch (IOException e) {
			throw new UncheckedIOException(e);
		}
	}

	public static long buy(String item) {
		return TABLE.buy.get(item);
	}

	public static Map<String, Long> forSale() {
		return TABLE.buy;
	}

	/** Worth of the whole stack, or -1 when any part of it can't be sold. */
	public static double worth(ItemStack stack) {
		SpawnerType spawner = SpawnerType.of(stack);
		if (spawner != null) return spawner.price / 2.0 * stack.getCount();
		double each = one(stack.getItem());
		if (each < 0) return -1;
		if (stack.isDamageableItem()) each *= 1 - (double) stack.getDamageValue() / stack.getMaxDamage();
		each += enchants(stack.getEnchantments());
		each += enchants(stack.getOrDefault(DataComponents.STORED_ENCHANTMENTS, ItemEnchantments.EMPTY));

		var inside = stack.getOrDefault(DataComponents.CONTAINER, ItemContainerContents.EMPTY).nonEmptyItemCopyStream().toList();
		var bundled = stack.getOrDefault(DataComponents.BUNDLE_CONTENTS, BundleContents.EMPTY).itemCopies().toList();
		for (var contents : List.of(inside, bundled)) {
			for (ItemStack content : contents) {
				double worth = worth(content);
				if (worth < 0) return -1;
				each += worth;
			}
		}
		return each * stack.getCount();
	}

	public static double one(Item item) {
		var id = BuiltInRegistries.ITEM.getKey(item);
		return id.getNamespace().equals("minecraft") ? TABLE.sell.getOrDefault(id.getPath(), -1.0) : -1;
	}

	private static double enchants(ItemEnchantments enchantments) {
		return enchantments.entrySet().stream().mapToInt(e -> e.getIntValue()).sum() * PER_ENCHANT_LEVEL;
	}

	public static String exact(double money) {
		return money == Math.floor(money) ? String.format(Locale.ROOT, "$%,.0f", money) : String.format(Locale.ROOT, "$%,.2f", money);
	}

	public static String compact(double money) {
		if (money < 1000) return exact(money);
		String[] units = {"K", "M", "B", "T"};
		int unit = -1;
		while (money >= 1000 && unit < units.length - 1) {
			money /= 1000;
			unit++;
		}
		// Round down so the sidebar never shows more than you have.
		String text = String.format(Locale.ROOT, "%.2f", Math.floor(money * 100) / 100);
		return "$" + text.replaceAll("\\.?0+$", "") + units[unit];
	}
}
