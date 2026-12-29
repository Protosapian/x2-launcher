package x2alt.x2;

import net.fabricmc.fabric.api.attachment.v1.AttachmentRegistry;
import net.fabricmc.fabric.api.attachment.v1.AttachmentType;
import net.fabricmc.fabric.api.event.player.PlayerBlockBreakEvents;
import net.fabricmc.fabric.api.event.player.UseBlockCallback;
import net.minecraft.ChatFormatting;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Holder;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.InteractionResult;
import net.minecraft.world.entity.EquipmentSlot;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.Items;
import net.minecraft.world.item.SpawnEggItem;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.Block;
import net.minecraft.world.level.block.entity.BlockEntity;
import net.minecraft.world.level.block.entity.SpawnerBlockEntity;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.BlockHitResult;
import org.jspecify.annotations.Nullable;

public final class Spawners {
	public static final double RANGE = 16;
	public static final AttachmentType<SpawnerData> DATA = AttachmentRegistry.createPersistent(Identifier.fromNamespaceAndPath("x2", "spawner"), SpawnerData.CODEC);

	public static void register() {
		UseBlockCallback.EVENT.register(Spawners::use);
		PlayerBlockBreakEvents.BEFORE.register(Spawners::mine);
	}

	public static void placed(SpawnerBlockEntity block, SpawnerType type) {
		block.setAttached(DATA, new SpawnerData(type));
		block.setEntityId(type.entity(), block.getLevel().getRandom());
		block.getLevel().sendBlockUpdated(block.getBlockPos(), block.getBlockState(), block.getBlockState(), Block.UPDATE_ALL);
	}

	public static void tick(ServerLevel level, BlockPos pos, SpawnerBlockEntity block, SpawnerData data) {
		if (!level.hasNearbyAlivePlayer(pos.getX() + 0.5, pos.getY() + 0.5, pos.getZ() + 0.5, RANGE)) return;
		if (--data.timer > 0) return;
		data.timer = SpawnerData.CYCLE_TICKS;
		data.produce(level.getRandom());
		block.setChanged();
	}

	private static InteractionResult use(Player user, Level level, InteractionHand hand, BlockHitResult hit) {
		if (user.isSpectator() || !(level.getBlockEntity(hit.getBlockPos()) instanceof SpawnerBlockEntity block)) return InteractionResult.PASS;
		ItemStack held = user.getItemInHand(hand);
		boolean building = user.isSecondaryUseActive() && !held.isEmpty() && !held.is(Items.SPAWNER) && !(held.getItem() instanceof SpawnEggItem);
		if (building) return InteractionResult.PASS;
		// The client can't tell the two kinds of spawner apart. SUCCESS only skips its guess; the server still decides.
		if (!(user instanceof ServerPlayer player)) return InteractionResult.SUCCESS;

		SpawnerData data = block.getAttached(DATA);
		if (data == null) return InteractionResult.PASS;
		if (SpawnerType.of(held) == data.type) {
			int added = Math.min(player.isSecondaryUseActive() ? held.getCount() : 1, SpawnerData.MAX_STACK - data.stack);
			data.stack += added;
			held.consume(added, player);
			block.setChanged();
			player.sendOverlayMessage(Component.literal(String.format("%,dx ", data.stack)).append(data.type.title()).withStyle(ChatFormatting.GREEN));
			Ui.sound(player, Holder.direct(SoundEvents.EXPERIENCE_ORB_PICKUP), 0.8F);
		} else {
			SpawnerMenus.open(player, block, data);
		}
		return InteractionResult.SUCCESS;
	}

	private static boolean mine(Level level, Player breaker, BlockPos pos, BlockState state, @Nullable BlockEntity entity) {
		if (!(entity instanceof SpawnerBlockEntity block) || !(breaker instanceof ServerPlayer player) || player.isCreative()) return true;
		SpawnerData data = block.getAttached(DATA);
		SpawnerType type = data != null ? data.type : naturalType(block, level);
		if (type == null) return true;

		ItemStack tool = player.getMainHandItem();
		int stack = data == null ? 1 : data.stack;
		int taken = player.isSecondaryUseActive() ? Math.min(64, stack) : 1;
		if (taken == stack && data != null) {
			if (!data.loot.isEmpty()) {
				player.sendOverlayMessage(Component.literal("Sell or take the loot inside first.").withStyle(ChatFormatting.RED));
				return false;
			}
			player.giveExperiencePoints(data.xp);
		}

		if (taken == stack) {
			level.destroyBlock(pos, false, player);
			if (data == null) state.spawnAfterBreak((ServerLevel) level, pos, tool, true, player);
		} else {
			data.stack -= taken;
			block.setChanged();
			player.sendOverlayMessage(Component.literal(String.format("%,dx ", data.stack)).append(type.title()).withStyle(ChatFormatting.GREEN));
		}
		tool.hurtAndBreak(1, player, EquipmentSlot.MAINHAND);
		ItemStack mined = type.stack(taken);
		player.getInventory().add(mined);
		// Not at the spawner: the rest of the stack still fills that block and would throw the item somewhere random.
		if (!mined.isEmpty()) Block.popResource(level, player.blockPosition(), mined);
		return false;
	}

	private static @Nullable SpawnerType naturalType(SpawnerBlockEntity block, Level level) {
		String mob = block.saveCustomOnly(level.registryAccess()).getCompoundOrEmpty("SpawnData").getCompoundOrEmpty("entity").getStringOr("id", "").replace("minecraft:", "");
		return mob.equals("cave_spider") ? SpawnerType.SPIDER : SpawnerType.byId(mob);
	}
}
