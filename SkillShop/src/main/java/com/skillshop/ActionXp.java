package com.skillshop;

import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import java.util.WeakHashMap;
import net.minecraft.block.BlockLeaves;
import net.minecraft.entity.Entity;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.passive.EntityAnimal;
import net.minecraft.entity.passive.EntityCow;
import net.minecraft.entity.passive.EntitySheep;
import net.minecraft.entity.passive.EntitySquid;
import net.minecraft.entity.passive.EntityTameable;
import net.minecraft.entity.monster.EntityGuardian;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.init.Blocks;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.util.BlockPos;
import net.minecraftforge.common.MinecraftForge;
import net.minecraftforge.event.entity.living.LivingDeathEvent;
import net.minecraftforge.event.entity.player.EntityInteractEvent;
import net.minecraftforge.event.world.BlockEvent;
import net.minecraftforge.fml.common.eventhandler.EventPriority;
import net.minecraftforge.fml.common.eventhandler.SubscribeEvent;
import net.minecraftforge.fml.common.gameevent.TickEvent;

public final class ActionXp {
    private static final int MILK_COOLDOWN = 1200;

    // Events.onBreak drops the PlacedBlocks entry before the drops event fires, so it is read here first.
    private final Set<BlockPos> naturalGravel = new HashSet<BlockPos>();
    private final Map<Entity, Long> lastMilked = new WeakHashMap<Entity, Long>();

    private ActionXp() {}

    public static void register() {
        MinecraftForge.EVENT_BUS.register(new ActionXp());
    }

    @SubscribeEvent(priority = EventPriority.HIGHEST)
    public void onBreak(BlockEvent.BreakEvent event) {
        if (event.world.isRemote || event.getPlayer() == null) {
            return;
        }
        if (event.state.getBlock() == Blocks.gravel && !PlacedBlocks.get(event.world).contains(event.pos)) {
            naturalGravel.add(event.pos);
        }
        // Leaves placed by a player always have DECAYABLE false, so no PlacedBlocks tracking is needed.
        if (event.state.getBlock() instanceof BlockLeaves && event.state.getValue(BlockLeaves.DECAYABLE)) {
            SkillData.earn(event.getPlayer(), Skill.FORAGING, 1);
        }
    }

    // Runs before Events.onDrops, whose Telekinesis perk can empty the drop list.
    @SubscribeEvent(priority = EventPriority.HIGHEST)
    public void onDrops(BlockEvent.HarvestDropsEvent event) {
        if (event.world.isRemote || event.harvester == null) {
            return;
        }
        if (event.state.getBlock() == Blocks.gravel) {
            if (naturalGravel.remove(event.pos) && contains(event.drops, Items.flint)) {
                SkillData.earn(event.harvester, Skill.DIGGING, 6);
            }
        } else if (event.state.getBlock() instanceof BlockLeaves && event.state.getValue(BlockLeaves.DECAYABLE)
                && (contains(event.drops, Item.getItemFromBlock(Blocks.sapling)) || contains(event.drops, Items.apple))) {
            SkillData.earn(event.harvester, Skill.FORAGING, 3);
        }
    }

    private static boolean contains(Iterable<ItemStack> drops, Item item) {
        for (ItemStack drop : drops) {
            if (drop != null && drop.getItem() == item) {
                return true;
            }
        }
        return false;
    }

    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onInteract(EntityInteractEvent event) {
        EntityPlayer player = event.entityPlayer;
        ItemStack held = player.getHeldItem();
        if (player.worldObj.isRemote || held == null || !(event.target instanceof EntityAnimal)) {
            return;
        }
        EntityAnimal animal = (EntityAnimal) event.target;
        if (animal.isChild()) {
            return;
        }
        if (animal.isBreedingItem(held) && !animal.isInLove() && animal.getGrowingAge() == 0
                && !(animal instanceof EntityTameable && !((EntityTameable) animal).isTamed())) {
            SkillData.earn(player, Skill.FARMING, 8);
        } else if (animal instanceof EntitySheep && held.getItem() == Items.shears && !((EntitySheep) animal).getSheared()) {
            SkillData.earn(player, Skill.FARMING, 4);
        } else if (animal instanceof EntityCow && held.getItem() == Items.bucket) {
            long now = animal.worldObj.getTotalWorldTime();
            Long last = lastMilked.get(animal);
            // Milking never changes the cow, so a stack of buckets would otherwise be free XP.
            if (last == null || now - last >= MILK_COOLDOWN) {
                lastMilked.put(animal, now);
                SkillData.earn(player, Skill.FARMING, 3);
            }
        }
    }

    @SubscribeEvent
    public void onDeath(LivingDeathEvent event) {
        EntityLivingBase victim = event.entityLiving;
        if (victim.worldObj.isRemote || !(event.source.getEntity() instanceof EntityPlayer)) {
            return;
        }
        EntityPlayer player = (EntityPlayer) event.source.getEntity();
        if (victim instanceof EntitySquid) {
            SkillData.earn(player, Skill.FISHING, 10);
        } else if (victim instanceof EntityGuardian) {
            SkillData.earn(player, Skill.FISHING, ((EntityGuardian) victim).isElder() ? 150 : 40);
        }
    }

    @SubscribeEvent
    public void onServerTick(TickEvent.ServerTickEvent event) {
        naturalGravel.clear();
    }
}
