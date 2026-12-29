package x2alt.x2.test;

import net.fabricmc.fabric.api.client.gametest.v1.world.TestWorldSave;
import java.util.function.Consumer;
import java.util.function.Function;
import net.fabricmc.fabric.api.client.gametest.v1.FabricClientGameTest;
import net.fabricmc.fabric.api.client.gametest.v1.context.*;
import net.minecraft.client.gui.screens.inventory.ContainerScreen;
import net.minecraft.core.BlockPos;
import net.minecraft.core.component.DataComponents;
import net.minecraft.server.level.*;
import net.minecraft.world.inventory.ContainerInput;
import net.minecraft.world.item.*;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.entity.SpawnerBlockEntity;
import net.minecraft.network.chat.Component;
import x2alt.x2.*;

public class X2Test implements FabricClientGameTest {
	ClientGameTestContext c;
	TestServerContext s;
	int fails;

	void check(String name, Object want, Object got) {
		boolean ok = want.equals(got);
		if (!ok) fails++;
		System.out.println((ok ? "X2PASS " : "X2FAIL ") + name + " want=" + want + " got=" + got);
	}
	<T> T srv(Function<ServerPlayer, T> f) { return s.computeOnServer(sv -> f.apply(sv.getPlayerList().getPlayers().get(0))); }
	void run(Consumer<ServerPlayer> f) { srv(p -> { f.accept(p); return 0; }); c.waitTicks(4); }
	void cmd(String t) { c.runOnClient(m -> m.player.connection.sendCommand(t)); c.waitTicks(6); }
	void slot(int i, ContainerInput in) { c.runOnClient(m -> m.gameMode.handleContainerInput(m.player.containerMenu.containerId, i, 0, in, m.player)); c.waitTicks(6); }
	void slot(int i) { slot(i, ContainerInput.PICKUP); }
	void close() { c.runOnClient(m -> { if (m.player.containerMenu != m.player.inventoryMenu) m.player.closeContainer(); }); c.waitTicks(6); }
	long bal() { return srv(Money::get); }
	int count(Item i) { return srv(p -> p.getInventory().countItem(i)); }
	void hover(int slot) {
		double[] at = c.computeOnClient(m -> {
			int rows = (m.player.containerMenu.slots.size() - 36) / 9;
			double k = m.getWindow().getGuiScale();
			var sl = m.player.containerMenu.slots.get(slot);
			return new double[]{(m.getWindow().getGuiScaledWidth() / 2 - 88 + sl.x + 8) * k, (m.getWindow().getGuiScaledHeight() / 2 - (114 + rows * 18) / 2 + sl.y + 8) * k};
		});
		c.getInput().setCursorPos(at[0], at[1]);
		c.waitTicks(3);
	}
	void shot(String n) { c.waitTicks(3); c.takeScreenshot(n); }
	SpawnerData data(BlockPos b) { return srv(p -> p.level().getBlockEntity(b) instanceof SpawnerBlockEntity e ? e.getAttached(Spawners.DATA) : null); }
	void use(BlockPos b) { c.getInput().lookAt(b); c.waitTicks(3); c.getInput().pressKey(o -> o.keyUse); c.waitTicks(6); }

	public void runTest(ClientGameTestContext ctx) {
		c = ctx;
		TestWorldSave save;
		BlockPos[] pos = new BlockPos[1];
		try (var w = c.worldBuilder().create()) {
			s = w.getServer();
			c.getInput().resizeWindow(1280, 800);
			c.waitTicks(40);
			run(p -> { p.setGameMode(net.minecraft.world.level.GameType.SURVIVAL); p.setHealth(20); });
			check("start balance", 0L, bal());

			run(p -> { for (var it : new ItemStack[]{new ItemStack(Items.DIAMOND, 10), new ItemStack(Items.COBBLESTONE, 64), new ItemStack(Items.BEDROCK, 3), new ItemStack(Items.DIAMOND_SWORD)}) p.getInventory().add(it); });
			cmd("sell");
			slot(54 + 27, ContainerInput.QUICK_MOVE); slot(54 + 28, ContainerInput.QUICK_MOVE); slot(54 + 29, ContainerInput.QUICK_MOVE);
			hover(49); shot("sell");
			slot(50); slot(50, ContainerInput.QUICK_MOVE);
			close();
			check("sell gui", 1200L + 64, bal());
			check("unsellable returned", 3, count(Items.BEDROCK));
			check("no diamonds left", 0, count(Items.DIAMOND));
			check("pane not stolen", 0, count(SpawnerType.item("gray_stained_glass_pane")));

			run(p -> p.getInventory().add(new ItemStack(Items.COBBLESTONE, 30)));
			cmd("sell all");
			check("sell all", 1264L + 30, bal());
			check("sword kept", 1, count(Items.DIAMOND_SWORD));

			run(p -> { ItemStack box = new ItemStack(Items.SHULKER_BOX);
				box.set(DataComponents.CONTAINER, net.minecraft.world.item.component.ItemContainerContents.fromItems(java.util.List.of(new ItemStack(Items.DIAMOND, 2))));
				check("shulker counts contents", 740.0 - 0, Math.floor(Prices.worth(box)) - Math.floor(Prices.worth(new ItemStack(Items.SHULKER_BOX))) + 500);
				box.set(DataComponents.CONTAINER, net.minecraft.world.item.component.ItemContainerContents.fromItems(java.util.List.of(new ItemStack(Items.BEDROCK))));
				check("shulker with unsellable refused", -1.0, Prices.worth(box)); });

			run(p -> Money.set(p, 5000)); cmd("shop"); hover(10); shot("shop");
			slot(10); hover(6); shot("shop-spawners");
			slot(45); slot(14); shot("shop-food"); slot(0); slot(17); hover(23); shot("buy");
			long before = bal(); slot(23);
			check("bought steak", 64, count(Items.COOKED_BEEF));
			check("charged", before - 64 * Prices.buy("cooked_beef"), bal());
			run(p -> Money.set(p, 10)); slot(23);
			check("too poor", 64, count(Items.COOKED_BEEF)); check("not charged", 10L, bal());
			close();
			cmd("shop diamond"); shot("search"); close();
			c.runOnClient(m -> m.player.connection.sendCommand("eco give 100000")); c.waitTicks(5);

			run(p -> { p.getInventory().clearContent(); Money.set(p, 100_000); });
			cmd("shop"); slot(11); hover(0); shot("shop-end"); slot(0); slot(23);
			check("bought elytra", 1, count(Items.ELYTRA)); check("elytra cost", 90_000L, bal()); run(p -> Money.set(p, 9_999));
			slot(23); check("no elytra at 9,999", 1, count(Items.ELYTRA)); close(); check("elytra sells for less", 3000.0, srv(p -> Prices.worth(new ItemStack(Items.ELYTRA))));
			run(p -> { p.getInventory().clearContent(); Money.set(p, 200_000); });
			cmd("shop skeleton spawner"); slot(0); slot(15); slot(15); slot(23); close();
			check("bought spawners", 3, count(Items.SPAWNER)); check("spawner cost", 200_000L - 27_000, bal());
			shot("sidebar");

			pos[0] = srv(p -> p.blockPosition().offset(0, 0, 2));
			BlockPos b = pos[0];
			use(b.below());
			check("placed", 1, data(b) == null ? -1 : data(b).stack);
			c.getInput().holdShift(); use(b); c.getInput().releaseShift(); c.waitTicks(3);
			check("stacked", 3, data(b).stack); check("hand empty", 0, count(Items.SPAWNER));
			run(p -> data(b));
			srv(p -> { ((SpawnerBlockEntity) p.level().getBlockEntity(b)).getAttached(Spawners.DATA).timer = 5; return 0; });
			c.waitTicks(20);
			check("made loot", true, data(b).loot.size() > 0 && data(b).xp >= 15);
			long[] seen = {srv(p -> (long) p.level().getServer().getTickCount()), data(b).xp, data(b).timer};
			s.waitFor(sv -> ((SpawnerBlockEntity) sv.getPlayerList().getPlayers().get(0).level().getBlockEntity(b)).getAttached(Spawners.DATA).xp > seen[1], 400);
			check("next loot within 5s", true, srv(p -> p.level().getServer().getTickCount()) - seen[0] <= 105 && seen[2] <= 100 && seen[2] > 50);
			check("no mobs", 0, srv(p -> p.level().getEntitiesOfClass(net.minecraft.world.entity.monster.Monster.class, p.getBoundingBox().inflate(20)).size()));
			c.getInput().lookAt(b); shot("spawner-block");
			use(b); hover(13); shot("spawner-menu");
			srv(p -> { var d = ((SpawnerBlockEntity) p.level().getBlockEntity(b)).getAttached(Spawners.DATA); for (int i = 0; i < 60; i++) d.produce(p.getRandom()); return 0; });
			slot(11); c.waitTicks(25); hover(0); shot("spawner-loot");
			int bones = data(b).loot.get(Items.BONE).intValue();
			slot(0);
			check("took a stack", 64, count(Items.BONE)); check("removed from spawner", bones - 64, data(b).loot.get(Items.BONE).intValue());
			long bb = bal(); double worth = data(b).worth(); slot(49);
			check("sold loot", bb + (long) worth, bal()); check("empty", 0, data(b).loot.size());
			slot(50); check("xp taken", 0, data(b).xp); check("got xp", true, srv(p -> p.totalExperience) > 100);
			close();

			run(p -> { p.getInventory().clearContent(); p.getInventory().setSelectedItem(new ItemStack(Items.DIAMOND_PICKAXE)); });
			run(p -> p.gameMode.destroyBlock(b)); c.waitTicks(30);
			check("mined one without silk", 2, data(b).stack); check("got it back", 1, count(Items.SPAWNER));
			run(p -> p.getAbilities().invulnerable = true); run(p -> p.level().explode(null, b.getX() + .5, b.getY() + 1.5, b.getZ() + .5, 4, Level.ExplosionInteraction.TNT));
			check("survives tnt", true, data(b) != null);
			run(p -> { p.setHealth(20); p.level().setBlockAndUpdate(b.above(3), Blocks.SPAWNER.defaultBlockState()); ((SpawnerBlockEntity) p.level().getBlockEntity(b.above(3))).setEntityId(net.minecraft.world.entity.EntityTypes.ZOMBIE, p.getRandom()); });
			run(p -> { p.getInventory().clearContent(); p.gameMode.destroyBlock(b.above(3)); }); c.waitTicks(4);
			check("natural mined", true, srv(p -> p.level().getEntitiesOfClass(net.minecraft.world.entity.item.ItemEntity.class, p.getBoundingBox().inflate(12)).stream().anyMatch(e -> SpawnerType.of(e.getItem()) == SpawnerType.ZOMBIE) || p.getInventory().getNonEquipmentItems().stream().anyMatch(i -> SpawnerType.of(i) == SpawnerType.ZOMBIE)));

			srv(p -> { var d = new SpawnerData(SpawnerType.CREEPER); d.stack = 10000; long t = System.nanoTime(); for (int i = 0; i < 100; i++) d.produce(p.getRandom()); System.out.println("X2TIME per cycle us " + (System.nanoTime() - t) / 100_000);
				System.out.println("X2BIG " + d.loot + " xp " + d.xp + " slots " + d.usedSlots() + "/" + d.slots());
				var e = new SpawnerData(SpawnerType.PIG); for (int i = 0; i < 5000; i++) e.produce(p.getRandom()); check("cap", 45L, e.usedSlots()); check("xp cap", 1000, e.xp); return 0; });

			run(p -> { p.getInventory().clearContent(); Money.set(p, 5000); p.getInventory().add(new ItemStack(Items.DIAMOND, 1)); });
			cmd("sell"); slot(54 + 27, ContainerInput.QUICK_MOVE);
			save = w.getWorldSave();
		}
		try (var w = save.open()) {
			s = w.getServer(); c.waitTicks(20);
			check("money saved, open sell menu paid on quit", 5120L, bal());
			check("diamond not duped", 0, count(Items.DIAMOND));
			check("spawner saved", 2, data(pos[0]) == null ? -1 : data(pos[0]).stack);
		}
		System.out.println("X2DONE fails=" + fails);
		if (fails > 0) throw new AssertionError(fails + " failed");
	}
}
