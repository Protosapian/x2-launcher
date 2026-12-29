package com.skillshop.world;

import net.minecraft.entity.projectile.EntityArrow;
import com.skillshop.Weapon;
import com.skillshop.ArmorEvents;
import com.skillshop.Armor;
import com.skillshop.Chopper;
import com.skillshop.Gear;
import com.skillshop.Gem;
import com.skillshop.Pet;
import com.skillshop.Skill;
import com.skillshop.SkillData;
import com.skillshop.SkillShop;
import com.skillshop.Tool;
import com.skillshop.Xp;
import com.skillshop.net.HitMessage;
import java.util.Iterator;
import net.minecraft.block.Block;
import net.minecraft.block.BlockLog;
import net.minecraft.block.state.IBlockState;
import net.minecraft.entity.EntityLiving;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.init.Blocks;
import net.minecraft.item.ItemStack;
import net.minecraft.network.play.server.S02PacketChat;
import net.minecraft.util.BlockPos;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.DamageSource;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.world.GameRules;
import net.minecraft.world.World;
import net.minecraft.world.WorldServer;
import net.minecraft.world.chunk.Chunk;
import net.minecraftforge.event.entity.EntityJoinWorldEvent;
import net.minecraftforge.event.entity.living.LivingDeathEvent;
import net.minecraftforge.event.entity.living.LivingDropsEvent;
import net.minecraftforge.event.entity.living.LivingFallEvent;
import net.minecraftforge.event.entity.living.LivingHurtEvent;
import net.minecraftforge.event.entity.player.FillBucketEvent;
import net.minecraftforge.event.entity.player.PlayerEvent;
import net.minecraftforge.event.entity.player.PlayerInteractEvent;
import net.minecraftforge.event.world.BlockEvent;
import net.minecraftforge.event.world.ChunkDataEvent;
import net.minecraftforge.event.world.ExplosionEvent;
import net.minecraft.util.ClassInheritanceMultiMap;
import net.minecraftforge.event.world.ChunkEvent;
import java.util.ArrayList;
import net.minecraft.entity.Entity;
import net.minecraftforge.event.world.WorldEvent;
import net.minecraftforge.fml.common.eventhandler.EventPriority;
import net.minecraftforge.fml.common.eventhandler.SubscribeEvent;
import net.minecraftforge.fml.common.gameevent.PlayerEvent.PlayerLoggedInEvent;
import net.minecraftforge.fml.common.gameevent.PlayerEvent.PlayerRespawnEvent;
import net.minecraftforge.fml.common.gameevent.TickEvent;
import net.minecraftforge.fml.relauncher.ReflectionHelper;

public class RealmEvents {
    private static final String MAP_TAG = "skillshop_map", HURT_BY = "skillshop_hurt_by_";
    /** Raise whenever map.bin changes. */
    private static final int MAP_VERSION = 271;

    public static void register() {
        MapData.load();
        Mob.liftHealthCap();
        MapWorldType.instance = new MapWorldType();
        net.minecraftforge.common.MinecraftForge.EVENT_BUS.register(new RealmEvents());
        net.minecraftforge.fml.common.registry.EntityRegistry.registerModEntity(NpcEntity.class, "npc", 0, SkillShop.instance, 64, 3, false);
        net.minecraftforge.fml.common.registry.EntityRegistry.registerModEntity(com.skillshop.PetEntity.class, "pet", 1, SkillShop.instance, 48, 40, false);
    }

    @SubscribeEvent
    public void onName(PlayerEvent.NameFormat event) {
        if (!event.entityPlayer.worldObj.isRemote) {
            event.displayname = Rank.prefix(event.entityPlayer) + event.displayname;
        }
    }

    @SubscribeEvent
    public void onChunkSave(ChunkDataEvent.Save event) {
        if (MapWorldType.is(event.world)) {
            event.getData().setInteger(MAP_TAG, MAP_VERSION);
        }
    }

    /** Areas visited before an update were saved with the old map, open sky included. */
    @SubscribeEvent
    public void onChunkLoad(ChunkDataEvent.Load event) {
        Chunk chunk = event.getChunk();
        if (!event.world.isRemote && MapWorldType.is(event.world) && event.getData().getInteger(MAP_TAG) < MAP_VERSION
                && Math.hypot(chunk.xPosition * 16 + 8 - Zone.HOME.x, chunk.zPosition * 16 + 8 - Zone.HOME.z) > Zone.HOME.radius + 16) {
            MapChunks.renew(chunk);
        }
    }

    public static boolean isHome(BlockPos pos) {
        return Zone.island(pos.getX(), pos.getZ()) == Zone.HOME;
    }

    @SubscribeEvent
    public void onWorldLoad(WorldEvent.Load event) {
        if (event.world.isRemote || !MapWorldType.is(event.world)) {
            return;
        }
        Realm.reset();
        GameRules rules = event.world.getGameRules();
        rules.setOrCreateGameRule("randomTickSpeed", "0");
        rules.setOrCreateGameRule("doFireTick", "false");
        rules.setOrCreateGameRule("mobGriefing", "false");
        rules.setOrCreateGameRule("doMobSpawning", "false");
        rules.setOrCreateGameRule("keepInventory", "true");
    }

    @SubscribeEvent
    public void onSpawnPoint(WorldEvent.CreateSpawnPosition event) {
        if (event.world.getWorldType() == MapWorldType.instance) {
            event.world.getWorldInfo().setSpawn(Zone.HUB.warp());
            event.setCanceled(true);
        }
    }

    @SubscribeEvent
    public void onTick(TickEvent.WorldTickEvent event) {
        if (event.phase == TickEvent.Phase.END && !event.world.isRemote && MapWorldType.is(event.world)) {
            Realm.tick((WorldServer) event.world);
        }
    }

    @SubscribeEvent
    public void onLogin(PlayerLoggedInEvent event) {
        EntityPlayerMP player = (EntityPlayerMP) event.player;
        if (!MapWorldType.is(player.worldObj)) {
            Realm.sync(player);
            return;
        }
        if (Realm.data(player).getLong("zones_seen") == 0) {
            Realm.begin(player);
        }
        Field.fill(player);
        Realm.sync(player);
    }

    @SubscribeEvent
    public void onRespawn(PlayerRespawnEvent event) {
        if (MapWorldType.is(event.player.worldObj)) {
            Realm.warp((EntityPlayerMP) event.player, Zone.HUB);
        }
    }

    /** Cancelling the join below still leaves saved mobs in the chunk's own lists, where they can be hit without being seen. */
    @SubscribeEvent
    public void onChunkLoad(ChunkEvent.Load event) {
        if (event.world.isRemote) {
            return;
        }
        for (ClassInheritanceMultiMap<Entity> layer : event.getChunk().getEntityLists()) {
            for (Entity entity : new ArrayList<Entity>(layer)) {
                if (Mob.of(entity) != null) {
                    layer.remove(entity);
                }
            }
        }
    }

    /** Mobs belong to their spawn spot, so any that were saved with a chunk are dropped when it loads. */
    @SubscribeEvent
    public void onJoin(EntityJoinWorldEvent event) {
        if (!event.world.isRemote && !Realm.spawning && Mob.of(event.entity) != null) {
            event.setCanceled(true);
        }
    }

    @SubscribeEvent(priority = EventPriority.HIGHEST)
    public void onBreak(BlockEvent.BreakEvent event) {
        World world = event.world;
        EntityPlayer player = event.getPlayer();
        if (world.isRemote || !MapWorldType.is(world) || player.capabilities.isCreativeMode || isHome(event.pos)) {
            return;
        }
        Block block = event.state.getBlock();
        Gem gem = Gem.of(event.state);
        if (!Mining.breakable(world, event.pos, event.state) || gem != null && !Mining.canCut(player.getHeldItem(), gem)) {
            event.setCanceled(true);
            return;
        }
        if (Mining.isOre(block) && !Mining.strongEnough(player, block)) {
            event.setCanceled(true);
            return;
        }
        boolean crop = Xp.ripeCropXp(event.state) > 0;
        if (Mining.isOre(block)) {
            boolean ore = block != Blocks.stone && block != Blocks.cobblestone;
            Regrowth.get(world).add(world, event.pos, ore ? 200 : 120, Blocks.bedrock.getDefaultState());
        } else {
            Regrowth.get(world).add(world, event.pos, crop || Chopper.cuts(block) ? Field.regrow(player, crop ? 240 : 500) : gem == Gem.PROTO_CRYSTAL ? 2400 : 500, crop ? block.getDefaultState() : null);
        }
        if (gem != null) {
            Armor set = Armor.fullSet(player);
            SkillData.earn(player, Skill.MINING, gem.xp);
            SkillData.addCoins((EntityPlayerMP) player, (int) (gem.price * (Tool.gemBonus(player.getHeldItem()) + Mastery.GEM_EYE.value(player) / 100 + (set == Armor.GEMGUARD ? 0.25 : set == Armor.WORLDHEART ? 0.75 : 0) + Pet.bonus(player, Pet.Boost.GEM_COINS) / 100 + Treasury.LAPIDARY.share(player) + Rank.bonus(player))));
            Pet.GEODE_SLIME.find((EntityPlayerMP) player, 1);
        } else if (block instanceof BlockLog) {
            Pet.GROVE_OCELOT.find((EntityPlayerMP) player, 1);
        } else if (crop) {
            Pet.TRUFFLE_PIG.find((EntityPlayerMP) player, 1);
        }
        String name = gem != null ? gem.id() : crop ? "crop" : block instanceof BlockLog ? "log" : Block.blockRegistry.getNameForObject(block).getResourcePath().replace("lit_", "");
        Realm.count((EntityPlayerMP) player, null, name, 1);
        Field.gather((EntityPlayerMP) player, crop ? Block.blockRegistry.getNameForObject(block).getResourcePath() : name, 1);
    }

    @SubscribeEvent
    public void onStartMining(PlayerInteractEvent event) {
        if (event.world.isRemote || event.action != PlayerInteractEvent.Action.LEFT_CLICK_BLOCK || !MapWorldType.is(event.world) || event.entityPlayer.capabilities.isCreativeMode) {
            return;
        }
        Block block = event.world.getBlockState(event.pos).getBlock();
        Gem gem = Gem.of(event.world.getBlockState(event.pos));
        if (gem != null && !isHome(event.pos) && !Mining.canCut(event.entityPlayer.getHeldItem(), gem)) {
            hint(event.entityPlayer, EnumChatFormatting.RED + "You need " + (gem == Gem.PROTO_CRYSTAL ? "the " : "at least the ") + gem.drill() + " to cut " + gem.title + ".");
        } else if (Mining.isOre(block) && Mining.breakable(event.world, event.pos, event.world.getBlockState(event.pos)) && !Mining.strongEnough(event.entityPlayer, block)) {
            hint(event.entityPlayer, EnumChatFormatting.RED + "You need at least the " + Gear.at(Skill.MINING, Mining.neededTier(block)).title + " to mine this.");
        }
    }

    /** Field crops cut by a scythe, which never fire a break event. */
    public static void harvested(EntityPlayerMP player, java.util.List<BlockPos> crops) {
        java.util.Map<String, Integer> kinds = new java.util.HashMap<String, Integer>();
        int ticks = Field.regrow(player, 240);
        for (BlockPos pos : crops) {
            Regrowth.get(player.worldObj).add(player.worldObj, pos, ticks, null);
            kinds.merge(Block.blockRegistry.getNameForObject(player.worldObj.getBlockState(pos).getBlock()).getResourcePath(), 1, Integer::sum);
        }
        kinds.forEach((kind, amount) -> Field.gather(player, kind, amount));
        Field.harvest(player);
        Pet.TRUFFLE_PIG.find(player, crops.size());
        Realm.count(player, null, "crop", crops.size());
    }

    public static void hint(EntityPlayer player, String text) {
        ((EntityPlayerMP) player).playerNetServerHandler.sendPacket(new S02PacketChat(new ChatComponentText(text), (byte) 2));
    }

    @SubscribeEvent(priority = EventPriority.HIGHEST)
    public void onGemDrops(BlockEvent.HarvestDropsEvent event) {
        Gem gem = Gem.of(event.state);
        if (gem != null && !event.world.isRemote && MapWorldType.is(event.world) && !isHome(event.pos)) {
            event.drops.clear();
            event.drops.add(new ItemStack(gem.item));
        }
    }

    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onDrops(BlockEvent.HarvestDropsEvent event) {
        if (event.world.isRemote || event.harvester == null || !MapWorldType.is(event.world)) {
            return;
        }
        for (Iterator<ItemStack> it = event.drops.iterator(); it.hasNext();) {
            if (event.harvester.inventory.addItemStackToInventory(it.next())) {
                it.remove();
            }
        }
        if (!event.drops.isEmpty() && !isHome(event.pos)) {
            event.drops.clear();
            hint(event.harvester, EnumChatFormatting.RED + "Your inventory is full!");
        }
    }

    @SubscribeEvent
    public void onPlace(BlockEvent.PlaceEvent event) {
        if (!event.world.isRemote && MapWorldType.is(event.world) && !event.player.capabilities.isCreativeMode && !isHome(event.pos)) {
            event.setCanceled(true);
            hint(event.player, EnumChatFormatting.RED + "You can only build on your Home Isle.");
        }
    }

    @SubscribeEvent
    public void onBucket(FillBucketEvent event) {
        if (MapWorldType.is(event.world) && !event.entityPlayer.capabilities.isCreativeMode && !isHome(event.entityPlayer.getPosition())) {
            event.setCanceled(true);
        }
    }

    @SubscribeEvent
    public void onExplode(ExplosionEvent.Detonate event) {
        if (MapWorldType.is(event.world)) {
            event.getAffectedBlocks().clear();
        }
    }

    /** Runs last so Haste and enchantments cannot bring back instant breaking. */
    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onBreakSpeed(PlayerEvent.BreakSpeed event) {
        World world = event.entityPlayer.worldObj;
        if (event.pos == null || event.pos.getY() < 0 || !MapWorldType.is(world) || event.entityPlayer.capabilities.isCreativeMode) {
            return;
        }
        Float speed = Mining.speed(event.entityPlayer, event.state, event.pos);
        if (speed != null) {
            event.newSpeed = speed;
        }
    }

    @SubscribeEvent
    public void onFall(LivingFallEvent event) {
        World world = event.entity.worldObj;
        if (world.isRemote || !MapWorldType.is(world) || !(event.entity instanceof EntityPlayer)) {
            return;
        }
        BlockPos feet = event.entity.getPosition();
        if (!isHome(feet)) {
            // Jumping on farmland tramples it with no event to stop it, so the field is put back afterwards.
            for (BlockPos pos : BlockPos.getAllInBox(feet.add(-1, -1, -1), feet.add(1, 0, 1))) {
                Block block = MapData.original(pos).getBlock();
                if (block == Blocks.farmland) {
                    Regrowth.get(world).add(world, pos, 5, null);
                    if (world.getBlockState(pos).getBlock() != block) {
                        Regrowth.get(world).add(world, pos.up(), 10, null);
                    }
                }
            }
        }
    }

    @SubscribeEvent(priority = EventPriority.HIGHEST)
    public void onMobAttack(LivingHurtEvent event) {
        Mob mob = event.source.getEntity() == null ? null : Mob.of(event.source.getEntity());
        if (mob != null && event.entityLiving instanceof EntityPlayer) {
            event.ammount = Math.max(1, mob.damage);
        } else if (mob != null) {
            event.setCanceled(true);
        }
    }

    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onHurt(LivingHurtEvent event) {
        EntityLivingBase victim = event.entityLiving;
        Mob mob = Mob.of(victim);
        if (mob != null && event.source.getEntity() instanceof EntityPlayer) {
            EntityPlayer player = (EntityPlayer) event.source.getEntity();
            if (event.source.damageType.equals(ArmorEvents.AURA)) {
                Armor set = Armor.fullSet(player);
                event.ammount = set == null || !mob.isBoss() && mob.level > set.level ? 0 : mob.health * set.aura() / (mob.isBoss() ? 2000F : 100F);
            } else {
                event.ammount = Math.min(event.ammount, mob.hardestHit(Weapon.rend(player, event.source.getSourceOfDamage() instanceof EntityArrow)));
            }
            victim.getEntityData().setBoolean(HURT_BY + event.source.getEntity().getUniqueID(), true);
            // Health is balanced on its own, so the metal a monster wears is only for show and for loot.
            ReflectionHelper.setPrivateValue(DamageSource.class, event.source, true, "field_76374_o", "isUnblockable");
        }
        if (!victim.worldObj.isRemote && event.source.getEntity() instanceof EntityPlayerMP && !event.source.damageType.equals(ArmorEvents.AURA) && !(victim instanceof EntityPlayer)) {
            SkillShop.NET.sendTo(new HitMessage(victim, event.ammount), (EntityPlayerMP) event.source.getEntity());
        }
    }

    @SubscribeEvent
    public void onUpdate(net.minecraftforge.event.entity.living.LivingEvent.LivingUpdateEvent event) {
        if (event.entity.worldObj.isRemote || event.entity.ticksExisted % 4 != 0 || !(event.entity instanceof EntityLiving)) {
            return;
        }
        Mob mob = Mob.of(event.entity);
        if (mob != null) {
            mob.label((EntityLiving) event.entity);
        }
    }

    @SubscribeEvent
    public void onDeath(LivingDeathEvent event) {
        Mob mob = event.entity.worldObj.isRemote ? null : Mob.of(event.entity);
        if (mob != null && event.source.getEntity() instanceof EntityPlayerMP) {
            for (EntityPlayer player : new java.util.ArrayList<EntityPlayer>(event.entity.worldObj.playerEntities)) {
                if (player == event.source.getEntity() || event.entity.getEntityData().getBoolean(HURT_BY + player.getUniqueID())) {
                    Realm.killed((EntityPlayerMP) player, event.entityLiving, mob);
                }
            }
        }
    }

    @SubscribeEvent
    public void onMobDrops(LivingDropsEvent event) {
        Mob mob = Mob.of(event.entity);
        if (mob == null || !(event.source.getEntity() instanceof EntityPlayer)) {
            return;
        }
        if (Realm.data((EntityPlayer) event.source.getEntity()).getBoolean("no_drops")) {
            event.drops.clear();
            return;
        }
        event.drops.forEach(drop -> mob.enchant(drop.getEntityItem(), event.entity.worldObj.rand));
        event.drops.removeIf(drop -> ((EntityPlayer) event.source.getEntity()).inventory.addItemStackToInventory(drop.getEntityItem()));
    }
}
