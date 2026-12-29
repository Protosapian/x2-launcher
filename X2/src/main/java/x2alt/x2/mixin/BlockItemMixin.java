package x2alt.x2.mixin;

import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.BlockItem;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.entity.SpawnerBlockEntity;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;
import x2alt.x2.SpawnerType;
import x2alt.x2.Spawners;

@Mixin(BlockItem.class)
abstract class BlockItemMixin {
	@Inject(method = "updateCustomBlockEntityTag(Lnet/minecraft/world/level/Level;Lnet/minecraft/world/entity/player/Player;Lnet/minecraft/core/BlockPos;Lnet/minecraft/world/item/ItemStack;)Z", at = @At("HEAD"))
	private static void x2$placeSpawner(Level level, Player player, BlockPos pos, ItemStack stack, CallbackInfoReturnable<Boolean> cir) {
		SpawnerType type = SpawnerType.of(stack);
		if (type != null && !level.isClientSide() && level.getBlockEntity(pos) instanceof SpawnerBlockEntity block) Spawners.placed(block, type);
	}
}
