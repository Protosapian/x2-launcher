package x2alt.x2.mixin;

import java.util.function.BiConsumer;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.level.Explosion;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockBehaviour;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import x2alt.x2.Spawners;

@Mixin(BlockBehaviour.class)
abstract class BlockBehaviourMixin {
	@Inject(method = "onExplosionHit", at = @At("HEAD"), cancellable = true)
	private void x2$keepSpawner(BlockState state, ServerLevel level, BlockPos pos, Explosion explosion, BiConsumer<ItemStack, BlockPos> onHit, CallbackInfo ci) {
		if (!state.is(Blocks.SPAWNER)) return;
		var block = level.getBlockEntity(pos);
		if (block != null && block.hasAttached(Spawners.DATA)) ci.cancel();
	}
}
