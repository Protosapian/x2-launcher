package x2alt.x2.mixin;

import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.entity.SpawnerBlockEntity;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import x2alt.x2.Spawners;

@Mixin(SpawnerBlockEntity.class)
abstract class SpawnerBlockEntityMixin {
	@Inject(method = "serverTick", at = @At("HEAD"), cancellable = true)
	private static void x2$makeLootInsteadOfMobs(Level level, BlockPos pos, BlockState state, SpawnerBlockEntity block, CallbackInfo ci) {
		var data = block.getAttached(Spawners.DATA);
		if (data == null) return;
		Spawners.tick((ServerLevel) level, pos, block, data);
		ci.cancel();
	}
}
