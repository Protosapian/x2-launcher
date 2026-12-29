package com.skillshop;

import com.skillshop.world.Mob;
import com.skillshop.world.Realm;
import net.minecraft.util.ChatComponentText;
import net.minecraft.entity.item.EntityItem;
import com.skillshop.world.MapWorldType;
import com.skillshop.world.Mastery;
import com.skillshop.world.RealmEvents;
import com.skillshop.world.Mining;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.EnumMap;
import java.util.HashSet;
import java.util.Iterator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.WeakHashMap;
import net.minecraft.block.Block;
import net.minecraft.block.BlockLog;
import net.minecraft.enchantment.Enchantment;
import net.minecraft.enchantment.EnchantmentHelper;
import net.minecraft.entity.Entity;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.ai.attributes.ServersideAttributeMap;
import net.minecraft.entity.boss.EntityDragon;
import net.minecraft.entity.boss.EntityWither;
import net.minecraft.entity.boss.IBossDisplayData;
import net.minecraft.entity.monster.IMob;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.init.Blocks;
import net.minecraft.item.ItemStack;
import net.minecraft.item.crafting.FurnaceRecipes;
import net.minecraft.network.play.server.S20PacketEntityProperties;
import net.minecraft.potion.Potion;
import net.minecraft.potion.PotionEffect;
import net.minecraft.server.MinecraftServer;
import net.minecraft.stats.StatList;
import net.minecraft.stats.StatisticsFile;
import net.minecraft.util.BlockPos;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumFacing;
import net.minecraft.util.Vec3;
import net.minecraft.world.World;
import net.minecraftforge.common.ForgeHooks;
import net.minecraftforge.common.util.FakePlayer;
import net.minecraftforge.event.entity.living.LivingDeathEvent;
import net.minecraftforge.event.entity.living.LivingHurtEvent;
import net.minecraftforge.event.entity.player.ItemTooltipEvent;
import net.minecraftforge.event.world.BlockEvent;
import net.minecraftforge.fml.common.eventhandler.EventPriority;
import net.minecraftforge.fml.common.eventhandler.SubscribeEvent;
import net.minecraftforge.fml.common.gameevent.PlayerEvent;
import net.minecraftforge.fml.common.gameevent.TickEvent;

public class Events {
    private final Map<EntityPlayer, int[]> fishingStats = new WeakHashMap<EntityPlayer, int[]>();
    private final Set<BlockPos> natural = new HashSet<BlockPos>();
    private int serverTicks;
    private static final Set<UUID> areaBreaking = new HashSet<UUID>();
    // {radius, depth}
    // Collects every drop of one area break so they spawn as a few full stacks instead of one entity per block.
    private static List<ItemStack> gathered;
    private static final Map<Perk, int[]> BORES = new EnumMap<Perk, int[]>(Perk.class);

    static {
        BORES.put(Perk.TUNNEL, new int[] {1, 5});
        BORES.put(Perk.MEGA_TUNNEL, new int[] {2, 5});
        BORES.put(Perk.ERASER, new int[] {2, 6});
        BORES.put(Perk.LIGHTSPEED, new int[] {3, 4});
        BORES.put(Perk.HELLBORE, new int[] {3, 4});
        BORES.put(Perk.STORMBORE, new int[] {3, 5});
        BORES.put(Perk.TIMEBORE, new int[] {3, 6});
        BORES.put(Perk.VOIDBORE, new int[] {3, 7});
        BORES.put(Perk.GENESIS_BORE, new int[] {4, 5});
        BORES.put(Perk.COLOSSAL_BORE, new int[] {4, 6});
        BORES.put(Perk.STARBORE, new int[] {4, 7});
        BORES.put(Perk.INFINITY_BORE, new int[] {5, 6});
    }

    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onPlace(BlockEvent.PlaceEvent event) {
        if (!event.world.isRemote && Xp.forBlock(event.placedBlock.getBlock()) != null) {
            PlacedBlocks.get(event.world).add(event.pos);
        }
    }

    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onBreak(BlockEvent.BreakEvent event) {
        World world = event.world;
        EntityPlayer player = event.getPlayer();
        if (world.isRemote || player == null) {
            return;
        }
        Block block = event.state.getBlock();
        boolean placed = PlacedBlocks.get(world).remove(event.pos);
        if (player.capabilities.isCreativeMode) {
            return;
        }

        int cropXp = Xp.ripeCropXp(event.state);
        Xp.Reward reward = Xp.forBlock(block);
        if (cropXp > 0) {
            natural.add(event.pos);
            SkillData.earn(player, Skill.FARMING, cropXp);
        } else if (reward != null && !placed && ForgeHooks.canHarvestBlock(block, player, world, event.pos)) {
            natural.add(event.pos);
            SkillData.earn(player, reward.skill, reward.xp);
        }

        if (player instanceof EntityPlayerMP && !(player instanceof FakePlayer) && !player.isSneaking() && areaBreaking.add(player.getUniqueID())) {
            try {
                breakArea((EntityPlayerMP) player, world, event.pos, block, placed);
            } finally {
                areaBreaking.remove(player.getUniqueID());
            }
        }
    }

    /** Like {@link #harvest}, for tools that do not start from a broken block. */
    static void blast(EntityPlayerMP player, Gear gear, java.util.Collection<BlockPos> targets) {
        areaBreaking.add(player.getUniqueID());
        try {
            harvest(player, gear, targets);
        } finally {
            areaBreaking.remove(player.getUniqueID());
        }
    }

    private static void breakArea(EntityPlayerMP player, World world, BlockPos origin, Block block, boolean placed) {
        ItemStack held = player.getHeldItem();
        Gear gear = Gear.of(held);
        if (gear == null) {
            return;
        }
        MiningSize size = SkillData.miningSize(player);
        if (size == MiningSize.SINGLE) {
            return;
        }
        Tool tool = Tool.of(held);
        boolean hammer = tool != null && tool.kind == Tool.Kind.HAMMER;
        boolean realm = MapWorldType.is(world);
        boolean gem = realm && block == Blocks.stained_glass_pane && Tool.isDrill(held);
        boolean ore = realm && (tool != null && (tool.kind == Tool.Kind.VEINPICK || tool.ascended >= 0 && tool.kind == Tool.Kind.PICKAXE) || Tool.isAllGems(held)) && Mining.isOre(block) && block != Blocks.stone;
        boolean gourd = held.getItem() instanceof Chopper && Chopper.cuts(block);
        boolean feller = held.getItem() instanceof Feller && block instanceof BlockLog;
        int splinter = (int) Mastery.SPLINTER.value(player) + (Armor.fullSet(player) == Armor.MOTHERLODE ? 5 : 0);
        if (realm && !hammer && !gem && !ore && !gourd && !feller && !(gear.has(Perk.TREE) && block instanceof BlockLog)) {
            return;
        }
        boolean small = size == MiningSize.SMALL;
        Set<BlockPos> targets = new LinkedHashSet<BlockPos>();
        Xp.Reward reward = Xp.forBlock(block);

        if (!realm && gear.has(Perk.VEIN) && !placed && reward != null && reward.skill == Skill.MINING && reward.xp >= 5) {
            addConnected(targets, world, origin, block, 48, -1);
        }
        if (gem) {
            int power = Tool.drillPower(held);
            boolean shatter = world.rand.nextFloat() < Tool.shatterChance(power);
            if (shatter) {
                RealmEvents.hint(player, EnumChatFormatting.LIGHT_PURPLE + "" + EnumChatFormatting.BOLD + "SHATTER!");
                world.playSoundEffect(origin.getX(), origin.getY(), origin.getZ(), "random.levelup", 0.6F, 1.6F);
            }
            if (shatter || Tool.gemChain(power) + splinter > 0) {
                addConnected(targets, world, origin, block, shatter ? 40 : Tool.gemChain(power) + splinter, -1);
            }
        }
        if (ore) {
            addConnected(targets, world, origin, block, tool.chain() + splinter, -1);
        }
        if (gourd) {
            int r = small ? 1 : ((Chopper) held.getItem()).reach();
            for (BlockPos pos : BlockPos.getAllInBox(origin.add(-r, -1, -r), origin.add(r, 1, r))) {
                if (Chopper.cuts(world.getBlockState(pos).getBlock()) && !PlacedBlocks.get(world).contains(pos)) {
                    targets.add(pos);
                }
            }
        }
        if (feller && !placed) {
            addConnected(targets, world, origin, block, ((Feller) held.getItem()).logs() - 1, 0);
        } else if (gear.has(Perk.TREE) && !placed && block instanceof BlockLog) {
            addConnected(targets, world, origin, block, realm ? Math.min(35, gear.treeSize()) : gear.treeSize(), 0);
        }
        if ((hammer || gear.has(Perk.AREA) || gear.has(Perk.HUGE_AREA)) && ForgeHooks.isToolEffective(world, origin, held)) {
            int r = small ? 1 : realm ? tool == null ? 1 : tool.reach() : gear.has(Perk.HUGE_AREA) ? 2 : 1;
            Vec3 look = player.getLookVec();
            double ax = Math.abs(look.xCoord), ay = Math.abs(look.yCoord), az = Math.abs(look.zCoord);
            boolean alongY = ay > ax && ay > az;
            boolean alongX = !alongY && ax > az;
            int dx = alongX ? 0 : r, dy = alongY ? 0 : r, dz = alongY || alongX ? r : 0;
            for (BlockPos pos : BlockPos.getAllInBox(origin.add(-dx, -dy, -dz), origin.add(dx, dy, dz))) {
                if (ForgeHooks.isToolEffective(world, pos, held) && world.getBlockState(pos).getBlock().getBlockHardness(world, pos) >= 0) {
                    targets.add(pos);
                }
            }
        }
        int[] bore = null;
        for (Perk perk : gear.perks) {
            if (BORES.containsKey(perk)) {
                bore = BORES.get(perk);
            }
        }
        if (!realm && bore != null && ForgeHooks.isToolEffective(world, origin, held)) {
            int r = small ? 1 : bore[0];
            Vec3 look = player.getLookVec();
            EnumFacing facing = EnumFacing.getFacingFromVector((float) look.xCoord, (float) look.yCoord, (float) look.zCoord);
            int rx = facing.getFrontOffsetX() == 0 ? r : 0, ry = facing.getFrontOffsetY() == 0 ? r : 0, rz = facing.getFrontOffsetZ() == 0 ? r : 0;
            for (BlockPos pos : BlockPos.getAllInBox(origin.add(-rx, -ry, -rz), origin.offset(facing, small ? 0 : bore[1] - 1).add(rx, ry, rz))) {
                if (ForgeHooks.isToolEffective(world, pos, held) && world.getBlockState(pos).getBlock().getBlockHardness(world, pos) >= 0) {
                    targets.add(pos);
                }
            }
        }
        targets.remove(origin);

        harvest(player, gear, targets);
    }

    /** Breaks a set of blocks in one go. */
    private static void harvest(EntityPlayerMP player, Gear gear, java.util.Collection<BlockPos> targets) {
        gathered = new ArrayList<ItemStack>();
        SkillData.extraBlocks = true;
        for (BlockPos pos : targets) {
            player.theItemInWorldManager.tryHarvestBlock(pos);
        }
        SkillData.extraBlocks = false;
        List<ItemStack> drops = gathered;
        gathered = null;
        deliver(player, gear, drops);
    }

    /** Hands over the drops of a whole area as a few full stacks. */
    static void deliver(EntityPlayerMP player, Gear gear, List<ItemStack> drops) {
        World world = player.worldObj;
        boolean pocket = gear.has(Perk.TELEKINESIS) || MapWorldType.is(world);
        List<ItemStack> merged = new ArrayList<ItemStack>();
        for (ItemStack drop : drops) {
            for (ItemStack into : merged) {
                if (drop.stackSize > 0 && into.stackSize < into.getMaxStackSize() && ItemStack.areItemsEqual(into, drop) && ItemStack.areItemStackTagsEqual(into, drop)) {
                    int moved = Math.min(drop.stackSize, into.getMaxStackSize() - into.stackSize);
                    into.stackSize += moved;
                    drop.stackSize -= moved;
                }
            }
            while (drop.stackSize > 0) {
                merged.add(drop.splitStack(Math.min(drop.stackSize, drop.getMaxStackSize())));
            }
        }
        int sold = 0, earned = 0;
        for (ItemStack stack : merged) {
            if (pocket && player.inventory.addItemStackToInventory(stack)) {
                continue;
            }
            if (pocket && SellPrices.total(stack) > 0) {
                sold += stack.stackSize;
                earned += SellPrices.total(stack);
                continue;
            }
            world.spawnEntityInWorld(new EntityItem(world, player.posX, player.posY, player.posZ, stack));
        }
        if (earned > 0) {
            SkillData.addCoins(player, earned);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.GOLD + String.format("Inventory full: sold %,d items for %,d coins.", sold, earned)));
        }
    }

    private static void addConnected(Set<BlockPos> targets, World world, BlockPos origin, Block block, int limit, int minDy) {
        PlacedBlocks placedBlocks = PlacedBlocks.get(world);
        Set<BlockPos> seen = new HashSet<BlockPos>();
        ArrayDeque<BlockPos> queue = new ArrayDeque<BlockPos>();
        seen.add(origin);
        queue.add(origin);
        while (!queue.isEmpty()) {
            BlockPos current = queue.poll();
            for (BlockPos pos : BlockPos.getAllInBox(current.add(-1, minDy, -1), current.add(1, 1, 1))) {
                if (seen.add(pos) && world.getBlockState(pos).getBlock() == block && !placedBlocks.contains(pos)) {
                    targets.add(pos);
                    queue.add(pos);
                    if (targets.size() >= limit) {
                        return;
                    }
                }
            }
        }
    }

    /** Dropped items save their count as one byte, so oversized stacks would be lost when a chunk unloads. */
    static void splitStacks(List<ItemStack> drops) {
        for (int i = 0; i < drops.size(); i++) {
            ItemStack drop = drops.get(i);
            while (drop.stackSize > drop.getMaxStackSize()) {
                drops.add(drop.splitStack(drop.getMaxStackSize()));
            }
        }
    }

    @SubscribeEvent
    public void onDrops(BlockEvent.HarvestDropsEvent event) {
        if (event.world.isRemote || event.harvester == null) {
            return;
        }
        Gear gear = Gear.of(event.harvester.getHeldItem());
        if (gear != null && (gear.has(Perk.SMELT) || gear.has(Perk.HELLBORE)) && !event.isSilkTouching) {
            for (int i = 0; i < event.drops.size(); i++) {
                ItemStack drop = event.drops.get(i);
                ItemStack smelted = FurnaceRecipes.instance().getSmeltingResult(drop);
                if (smelted != null) {
                    smelted = smelted.copy();
                    smelted.stackSize *= drop.stackSize;
                    event.drops.set(i, smelted);
                }
            }
        }
        Xp.Reward reward = Xp.forBlock(event.state.getBlock());
        // Tripling plain stone and dirt buried players in items and tanked FPS, so filler blocks keep their normal drops.
        boolean filler = reward != null && (reward.skill == Skill.MINING || reward.skill == Skill.DIGGING) && reward.xp < 5;
        if (natural.remove(event.pos) && !filler) {
            if (gear != null && gear.rollTriple(event.world.rand)) {
                for (ItemStack drop : event.drops) {
                    drop.stackSize *= 3;
                }
            }
        }
        if (gathered != null) {
            gathered.addAll(event.drops);
            event.drops.clear();
            return;
        }
        splitStacks(event.drops);
        if (gear != null && gear.has(Perk.TELEKINESIS) && event.dropChance >= 1) {
            for (Iterator<ItemStack> it = event.drops.iterator(); it.hasNext();) {
                if (event.harvester.inventory.addItemStackToInventory(it.next())) {
                    it.remove();
                }
            }
        }
    }

    @SubscribeEvent
    public void onHurt(LivingHurtEvent event) {
        EntityLivingBase victim = event.entityLiving;
        if (victim.worldObj.isRemote || victim instanceof EntityPlayer || !(event.source.getEntity() instanceof EntityPlayer)) {
            return;
        }
        EntityPlayer player = (EntityPlayer) event.source.getEntity();
        event.ammount *= 1 + SkillData.level(player, Skill.COMBAT) * 0.02F;
        Weapon.onHurt(event, player);
        Gear gear = Gear.of(player.getHeldItem());
        if (gear == null || event.source.getSourceOfDamage() != player || event.source.getDamageType().equals(Abilities.DAMAGE_TYPE)) {
            return;
        }
        event.ammount *= 1 + gear.strength / 100F;
        if (player.getRNG().nextInt(100) < gear.critChance) {
            event.ammount *= 1 + gear.critDamage / 100F;
            player.onCriticalHit(victim);
        }
        if (gear.has(Perk.DOUBLE_TAP) && player.getRNG().nextInt(5) == 0) {
            event.ammount *= 3;
        }
        if (gear.has(Perk.FROST)) {
            victim.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 60, 2));
        }
        if (gear.has(Perk.LIFESTEAL)) {
            player.heal(Math.min(event.ammount, victim.getHealth()) * 0.1F);
        }
    }

    /** Runs last, so it sees the final damage. */
    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onFight(LivingHurtEvent event) {
        EntityLivingBase victim = event.entityLiving;
        Entity attacker = event.source.getEntity();
        if (victim.worldObj.isRemote) {
            return;
        }
        if (attacker instanceof EntityPlayer && victim instanceof IMob) {
            Mob mob = Mob.of(victim);
            float dealt = Math.min(event.ammount, victim.getHealth());
            earnFight((EntityPlayer) attacker, mob == null ? dealt / 2 : mob.xp() * dealt / mob.health);
        } else if (victim instanceof EntityPlayer && attacker instanceof IMob) {
            earnFight((EntityPlayer) victim, Math.min(event.ammount, 20));
        }
    }

    private static void earnFight(EntityPlayer player, float xp) {
        if (xp > 0) {
            SkillData.earn(player, Skill.COMBAT, Math.max(1, Math.round(xp)), 0);
        }
    }

    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onDeath(LivingDeathEvent event) {
        EntityLivingBase victim = event.entityLiving;
        if (victim.worldObj.isRemote || victim instanceof EntityPlayer || !(event.source.getEntity() instanceof EntityPlayer)) {
            return;
        }
        EntityPlayer player = (EntityPlayer) event.source.getEntity();
        float xp = victim.getMaxHealth() / 4;
        if (victim instanceof IMob) {
            xp *= 6;
        }
        if (victim instanceof IBossDisplayData) {
            xp *= 5;
        }
        Mob mob = Mob.of(victim);
        if (mob != null) {
            xp = Math.min(xp, mob.xp() * 2.5F);
        }
        SkillData.earn(player, Skill.COMBAT, Math.round(xp));
        if (player instanceof EntityPlayerMP && !(player instanceof FakePlayer)) {
            if (victim instanceof EntityWither) {
                SkillData.dropShard((EntityPlayerMP) player, Relic.GLITCH);
            } else if (victim instanceof EntityDragon) {
                SkillData.dropShard((EntityPlayerMP) player, Relic.ELDRITCH);
            }
        }
    }

    @SubscribeEvent
    public void onTick(TickEvent.PlayerTickEvent event) {
        if (event.phase != TickEvent.Phase.END) {
            return;
        }
        event.player.getFoodStats().addStats(20, 1);
        if (!event.player.worldObj.isRemote && event.player.ticksExisted % 10 == 0 && Tool.isAllGems(event.player.getHeldItem())) {
            event.player.addPotionEffect(new PotionEffect(Potion.moveSpeed.id, 30, 1, true, false));
        }
        for (ItemStack[] stacks : new ItemStack[][] {event.player.inventory.mainInventory, event.player.inventory.armorInventory}) {
            for (ItemStack stack : stacks) {
                if (stack != null && stack.isItemDamaged()) {
                    stack.setItemDamage(0);
                }
            }
        }
        if (!(event.player instanceof EntityPlayerMP)) {
            return;
        }
        // 1.8.9 has no fishing event, so catches are read from the vanilla statistics.
        StatisticsFile stats = ((EntityPlayerMP) event.player).getStatFile();
        int[] now = {stats.readStat(StatList.fishCaughtStat), stats.readStat(StatList.junkFishedStat), stats.readStat(StatList.treasureFishedStat)};
        int[] before = fishingStats.put(event.player, now);
        if (before == null) {
            return;
        }
        int xp = (now[0] - before[0]) * 25 + (now[1] - before[1]) * 10 + (now[2] - before[2]) * 60;
        if (xp > 0) {
            SkillData.earn(event.player, Skill.FISHING, xp * (100 + SkillData.fortune(event.player, Skill.FISHING)) / 100);
        }
    }

    @SubscribeEvent
    public void onServerTick(TickEvent.ServerTickEvent event) {
        natural.clear();
        // Player tick events follow client packets, so a laggy client would regenerate at the wrong rate.
        if (event.phase == TickEvent.Phase.END) {
            SkillData.flush();
            Realm.flush();
        }
        if (event.phase == TickEvent.Phase.END && ++serverTicks % 20 == 0) {
            for (EntityPlayerMP player : MinecraftServer.getServer().getConfigurationManager().getPlayerList()) {
                SkillData.regenMana(player);
            }
        }
    }

    @SubscribeEvent
    public void onTooltip(ItemTooltipEvent event) {
        Gear gear = Gear.of(event.itemStack);
        Ware ware = Ware.of(event.itemStack);
        if (ware != null) {
            replaceTooltip(event, ware.base().rarity, ware.lore(), true);
        } else if (gear != null) {
            replaceTooltip(event, gear.rarity, gear.lore(), gear.skill != Skill.FISHING);
        }
    }

    /** Drops the vanilla attribute lines, keeping any enchantments above the lore. */
    static void replaceTooltip(ItemTooltipEvent event, Rarity rarity, List<String> lore, boolean enchantments) {
        List<String> lines = new ArrayList<String>();
        lines.add(rarity.chat + event.itemStack.getDisplayName());
        if (enchantments) {
            for (Map.Entry<Integer, Integer> enchantment : EnchantmentHelper.getEnchantments(event.itemStack).entrySet()) {
                lines.add(EnumChatFormatting.BLUE + Enchantment.getEnchantmentById(enchantment.getKey()).getTranslatedName(enchantment.getValue()));
            }
        }
        lines.addAll(lore);
        event.toolTip.clear();
        event.toolTip.addAll(lines);
    }

    @SubscribeEvent
    public void onLogin(PlayerEvent.PlayerLoggedInEvent event) {
        SkillData.sync((EntityPlayerMP) event.player);
        SkillData.applySandbox((EntityPlayerMP) event.player);
    }

    @SubscribeEvent
    public void onChangedDimension(PlayerEvent.PlayerChangedDimensionEvent event) {
        // Vanilla never resends attributes here, leaving the client on 20 max health.
        EntityPlayerMP player = (EntityPlayerMP) event.player;
        player.playerNetServerHandler.sendPacket(new S20PacketEntityProperties(
                player.getEntityId(), ((ServersideAttributeMap) player.getAttributeMap()).getWatchedAttributes()));
        SkillData.sync(player);
    }

    @SubscribeEvent
    public void onRespawn(PlayerEvent.PlayerRespawnEvent event) {
        SkillData.sync((EntityPlayerMP) event.player);
        SkillData.applySandbox((EntityPlayerMP) event.player);
    }
}
