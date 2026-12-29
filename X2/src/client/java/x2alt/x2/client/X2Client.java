package x2alt.x2.client;

import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.item.v1.ItemTooltipCallback;
import net.minecraft.ChatFormatting;
import net.minecraft.core.component.DataComponents;
import net.minecraft.world.item.component.CustomData;
import x2alt.x2.Prices;
import x2alt.x2.SpawnerType;
import x2alt.x2.Ui;

public class X2Client implements ClientModInitializer {
	@Override
	public void onInitializeClient() {
		ItemTooltipCallback.EVENT.register((stack, context, flag, lines) -> {
			boolean button = stack.getOrDefault(DataComponents.CUSTOM_DATA, CustomData.EMPTY).copyTag().contains(Ui.BUTTON);
			if (button || SpawnerType.of(stack) != null) {
				// Vanilla tells you to use a spawn egg on it, which does nothing here.
				lines.removeIf(line -> line.getString().isBlank() || line.toString().contains("block.minecraft.spawner.desc"));
			}
			if (button) return;
			double worth = Prices.worth(stack);
			if (worth < 0) return;
			String each = stack.getCount() > 1 ? " (" + Prices.exact(worth / stack.getCount()) + " each)" : "";
			lines.add(Ui.line("Worth: " + Prices.exact(worth) + each, ChatFormatting.GREEN));
		});
	}
}
