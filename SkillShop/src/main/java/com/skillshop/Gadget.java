package com.skillshop;

import com.skillshop.net.SellMessage;
import com.skillshop.world.Field;
import com.skillshop.world.MapWorldType;
import com.skillshop.world.Mining;
import com.skillshop.world.Realm;
import com.skillshop.world.RealmEvents;
import com.skillshop.world.Zone;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.block.state.IBlockState;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.entity.EntityLiving;
import net.minecraft.entity.effect.EntityLightningBolt;
import net.minecraft.entity.monster.IMob;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.init.Blocks;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.network.play.server.S2APacketParticles;
import net.minecraft.network.play.server.S2CPacketSpawnGlobalEntity;
import net.minecraft.potion.Potion;
import net.minecraft.potion.PotionEffect;
import net.minecraft.util.BlockPos;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumParticleTypes;
import net.minecraft.util.Vec3;
import net.minecraft.world.World;
import net.minecraftforge.fml.common.registry.GameRegistry;

public final class Gadget extends Item implements Ware {
    private static final String READY_TAG = "skillshop_gadget_ready";

    private static final Potion[] CURSES = {Potion.poison, Potion.wither, Potion.moveSlowdown, Potion.weakness, Potion.blindness, Potion.confusion, Potion.hunger, Potion.digSlowdown};

    private enum Kind {
        LEAPING_FEATHER("Leaping Feather", 1, 10, "Launches you high into the air. The landing is soft."),
        NIGHT_EYE("Night Eye", 1, 10, "See in the dark for 10 minutes."),
        GRAPPLING_HOOK("Grappling Hook", 2, 5, "Pulls you to the block you are looking at, up to 40 blocks away."),
        RECALL_COMPASS("Recall Compass", 2, 0, "Takes you straight back to Highmoor."),
        MINERS_CLOCK("Miner's Clock", 3, 40, "Mine 60% faster for 30 seconds."),
        WINDTEAR("Windtear", 3, 30, "Run much faster and jump higher for 30 seconds."),
        BLINK_PEARL("Blink Pearl", 4, 20, "Teleports you 12 blocks in the direction you look. Never used up."),
        MENDING_STAR("Mending Star", 5, 60, "Heals 40% of your health."),
        FURY_POWDER("Fury Powder", 4, 50, "Hit much harder with melee weapons for 30 seconds."),
        WARD_SHARD("Ward Shard", 5, 50, "Take 40% less damage for 30 seconds."),
        FROST_ORB("Frost Orb", 5, 45, "Freezes every monster within 12 blocks for 6 seconds."),
        MERCHANTS_COIN("Merchant's Coin", 3, 0, "Sells everything in your inventory that isn't a tool, weapon or armor."),
        CLEANSING_BELL("Cleansing Bell", 2, 20, "Clears poison, slowness, blindness and every other curse."),
        MANA_FLASK("Mana Flask", 3, 0, 1200, "Gives back 40% of your mana. Refills in a minute."),
        TREAT_POUCH("Treat Pouch", 3, 0, 1200, "Feeds the pet at your side a tenth of a level. Refills in a minute."),
        DOWSING_ROD("Dowsing Rod", 4, 30, "Points to the most valuable ore or gem within 16 blocks."),
        STORM_BOTTLE("Storm Bottle", 6, 70, "Lightning strikes every monster within 10 blocks. Stronger with your Combat level."),
        WAR_HORN("War Horn", 7, 80, "Everyone within 16 blocks hits harder, runs faster and heals for 20 seconds.");

        private final String title;
        private final int tier;
        private final int mana;
        private final int cooldown;
        private final String text;

        Kind(String title, int tier, int mana, String text) {
            this(title, tier, mana, 10, text);
        }

        Kind(String title, int tier, int mana, int cooldown, String text) {
            this.cooldown = cooldown;
            this.title = title;
            this.tier = tier;
            this.mana = mana;
            this.text = text;
        }
    }

    private final Kind kind;

    private Gadget(Kind kind) {
        this.kind = kind;
        setMaxStackSize(1);
        setCreativeTab(CreativeTabs.tabTools);
        setUnlocalizedName(SkillShop.MODID + "." + kind.name().toLowerCase());
    }

    public static void register() {
        for (Kind kind : Kind.values()) {
            Gadget gadget = new Gadget(kind);
            GameRegistry.registerItem(gadget, kind.name().toLowerCase());
            ALL.add(gadget);
        }
    }

    @Override
    public Gear base() {
        return Gear.at(Skill.MINING, kind.tier);
    }

    @Override
    public String family() {
        return "Gadgets";
    }

    @Override
    public String title() {
        return kind.title;
    }

    @Override
    public String getItemStackDisplayName(ItemStack stack) {
        return kind.title;
    }

    @Override
    public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer user) {
        long now = world.getTotalWorldTime(), ready = user.getEntityData().getLong(kind.cooldown > 10 ? READY_TAG + kind : READY_TAG);
        if (world.isRemote || now < ready && ready - now <= kind.cooldown) {
            if (!world.isRemote && kind.cooldown > 10) {
                RealmEvents.hint(user, EnumChatFormatting.RED + "Ready in " + (ready - now + 19) / 20 + " seconds.");
            }
            return stack;
        }
        EntityPlayerMP player = (EntityPlayerMP) user;
        Vec3 look = player.getLookVec(), hook = Weapon.reach(player, 40).subtract(player.getPositionEyes(1));
        if (kind == Kind.GRAPPLING_HOOK && hook.lengthVector() > 39.9 || kind == Kind.RECALL_COMPASS && !MapWorldType.is(world)) {
            return stack;
        }
        Pet pet = Pet.active(Field.of(player));
        if (kind == Kind.TREAT_POUCH && pet == null) {
            RealmEvents.hint(player, EnumChatFormatting.RED + "You have no pet at your side.");
            return stack;
        }
        player.getEntityData().setLong(kind.cooldown > 10 ? READY_TAG + kind : READY_TAG, now + kind.cooldown);
        if (!player.capabilities.isCreativeMode && kind.mana > 0 && !SkillData.spendMana(player, kind.mana)) {
            world.playSoundAtEntity(player, "note.bass", 0.6F, 0.6F);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.RED + "Not enough mana! " + kind.title + " costs " + kind.mana + "."));
            return stack;
        }
        switch (kind) {
            case LEAPING_FEATHER:
                push(player, look.xCoord * 0.8, 1.5, look.zCoord * 0.8);
                break;
            case GRAPPLING_HOOK:
                push(player, hook.xCoord * 0.13, 0.45 + hook.yCoord * 0.07, hook.zCoord * 0.13);
                world.playSoundAtEntity(player, "random.bow", 0.6F, 0.7F);
                break;
            case NIGHT_EYE:
                player.addPotionEffect(new PotionEffect(Potion.nightVision.id, 12000, 0, true, false));
                break;
            case RECALL_COMPASS:
                Realm.warp(player, Zone.HUB);
                return stack;
            case MINERS_CLOCK:
                player.addPotionEffect(new PotionEffect(Potion.digSpeed.id, 600, 2));
                break;
            case WINDTEAR:
                player.addPotionEffect(new PotionEffect(Potion.moveSpeed.id, 600, 2));
                player.addPotionEffect(new PotionEffect(Potion.jump.id, 600, 1));
                break;
            case BLINK_PEARL:
                double distance = 12;
                while (distance > 0 && !world.getCollidingBoundingBoxes(player, player.getEntityBoundingBox().offset(look.xCoord * distance, look.yCoord * distance, look.zCoord * distance)).isEmpty()) {
                    distance--;
                }
                player.playerNetServerHandler.setPlayerLocation(player.posX + look.xCoord * distance, player.posY + look.yCoord * distance, player.posZ + look.zCoord * distance, player.rotationYaw, player.rotationPitch);
                player.fallDistance = 0;
                world.playSoundAtEntity(player, "mob.endermen.portal", 0.6F, 1.3F);
                return stack;
            case FURY_POWDER:
                player.addPotionEffect(new PotionEffect(Potion.damageBoost.id, 600, 0));
                break;
            case WARD_SHARD:
                player.addPotionEffect(new PotionEffect(Potion.resistance.id, 600, 1));
                break;
            case FROST_ORB:
                for (EntityLiving monster : world.getEntitiesWithinAABB(EntityLiving.class, player.getEntityBoundingBox().expand(12, 6, 12))) {
                    if (monster instanceof IMob) {
                        monster.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 120, 9));
                        monster.addPotionEffect(new PotionEffect(Potion.weakness.id, 120, 3));
                    }
                }
                break;
            case CLEANSING_BELL:
                for (Potion curse : CURSES) {
                    player.removePotionEffect(curse.id);
                }
                world.playSoundAtEntity(player, "note.pling", 1, 1.7F);
                return stack;
            case MANA_FLASK:
                SkillData.restoreMana(player, 0.4F);
                break;
            case TREAT_POUCH:
                pet.gain(player, Math.max(1, pet.xpToNext(pet.level(Field.of(player))) / 10));
                world.playSoundAtEntity(player, "random.eat", 0.6F, 1.2F);
                return stack;
            case DOWSING_ROD:
                dowse(player);
                break;
            case STORM_BOTTLE:
                int level = SkillData.level(player, Skill.COMBAT);
                for (EntityLiving monster : world.getEntitiesWithinAABB(EntityLiving.class, player.getEntityBoundingBox().expand(10, 6, 10))) {
                    if (monster instanceof IMob) {
                        // Built below the world so its constructor finds no loaded area to set fire in.
                        EntityLightningBolt bolt = new EntityLightningBolt(world, monster.posX, -64, monster.posZ);
                        bolt.setPosition(monster.posX, monster.posY, monster.posZ);
                        player.mcServer.getConfigurationManager().sendToAllNear(monster.posX, monster.posY, monster.posZ, 64, player.dimension, new S2CPacketSpawnGlobalEntity(bolt));
                        monster.attackEntityFrom(Abilities.source(player), 20 + level * level / 4F);
                    }
                }
                break;
            case WAR_HORN:
                for (EntityPlayer ally : world.getEntitiesWithinAABB(EntityPlayer.class, player.getEntityBoundingBox().expand(16, 8, 16))) {
                    ally.addPotionEffect(new PotionEffect(Potion.damageBoost.id, 400, 0));
                    ally.addPotionEffect(new PotionEffect(Potion.moveSpeed.id, 400, 1));
                    ally.addPotionEffect(new PotionEffect(Potion.regeneration.id, 400, 1));
                }
                world.playSoundAtEntity(player, "mob.wither.spawn", 0.4F, 1.6F);
                return stack;
            case MERCHANTS_COIN:
                SellMessage.sell(player, SellMessage.ALL);
                return stack;
            default:
                player.heal(player.getMaxHealth() * 0.4F);
        }
        world.playSoundAtEntity(player, "random.orb", 0.5F, 1.6F);
        return stack;
    }

    private static void dowse(EntityPlayerMP player) {
        BlockPos best = null;
        double worth = 0;
        for (BlockPos pos : BlockPos.getAllInBox(player.getPosition().add(-16, -16, -16), player.getPosition().add(16, 16, 16))) {
            IBlockState state = player.worldObj.getBlockState(pos);
            Gem gem = Gem.of(state);
            Xp.Reward reward = Mining.isOre(state.getBlock()) ? Xp.forBlock(state.getBlock()) : null;
            double value = gem != null ? 1000 + gem.price : reward != null && state.getBlock() != Blocks.stone && state.getBlock() != Blocks.cobblestone ? reward.xp : 0;
            if (value > worth || value == worth && best != null && player.getDistanceSqToCenter(pos) < player.getDistanceSqToCenter(best)) {
                worth = value;
                best = pos;
            }
        }
        if (best == null) {
            RealmEvents.hint(player, EnumChatFormatting.GRAY + "The rod stays still. There is nothing here.");
            return;
        }
        IBlockState state = player.worldObj.getBlockState(best);
        Gem gem = Gem.of(state);
        RealmEvents.hint(player, EnumChatFormatting.GOLD + (gem == null ? state.getBlock().getLocalizedName() : gem.title) + EnumChatFormatting.GRAY + ", "
                + (int) Math.sqrt(player.getDistanceSqToCenter(best)) + " blocks away");
        Vec3 from = player.getPositionEyes(1).addVector(0, -0.4, 0), path = new Vec3(best).addVector(0.5, 0.5, 0.5).subtract(from);
        for (double d = 1; d < path.lengthVector(); d += 0.4) {
            Vec3 at = from.addVector(path.xCoord * d / path.lengthVector(), path.yCoord * d / path.lengthVector(), path.zCoord * d / path.lengthVector());
            player.playerNetServerHandler.sendPacket(new S2APacketParticles(EnumParticleTypes.FLAME, true, (float) at.xCoord, (float) at.yCoord, (float) at.zCoord, 0, 0, 0, 0, 1));
        }
    }

    private static void push(EntityPlayerMP player, double x, double y, double z) {
        player.motionX = x;
        player.motionY = y;
        player.motionZ = z;
        player.velocityChanged = true;
        player.fallDistance = -40;
    }

    @Override
    public List<String> lore() {
        List<String> lines = new ArrayList<String>();
        lines.add(EnumChatFormatting.GOLD + "Ability:" + EnumChatFormatting.YELLOW + EnumChatFormatting.BOLD + " RIGHT CLICK");
        Gear.wrap(lines, kind.text);
        if (kind.mana > 0) {
            lines.add(EnumChatFormatting.DARK_GRAY + "Mana Cost: " + EnumChatFormatting.DARK_AQUA + kind.mana);
        }
        lines.add("");
        lines.add(base().rarity.chat + "" + EnumChatFormatting.BOLD + base().rarity.name() + " GADGET");
        return lines;
    }
}
