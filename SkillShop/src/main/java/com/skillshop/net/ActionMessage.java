package com.skillshop.net;

import com.skillshop.Pet;
import com.skillshop.Relic;
import com.skillshop.Skill;
import com.skillshop.SkillData;
import com.skillshop.world.Field;
import com.skillshop.world.Mastery;
import com.skillshop.world.Mob;
import com.skillshop.world.Profiles;
import com.skillshop.world.Rank;
import com.skillshop.world.Realm;
import com.skillshop.world.Treasury;
import com.skillshop.world.Zone;
import io.netty.buffer.ByteBuf;
import net.minecraft.entity.Entity;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.item.ItemStack;
import net.minecraft.util.BlockPos;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.DamageSource;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.world.WorldServer;
import net.minecraft.world.WorldSettings;
import net.minecraft.world.storage.WorldInfo;
import net.minecraftforge.fml.common.network.ByteBufUtils;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

/** Fast travel, plus every button in the sandbox menu. */
public class ActionMessage implements IMessage {
    public enum Action {
        TRAVEL, GIVE, SPAWN, GOD, FLY, HEAL, COINS, LEVELS, SHARDS, FREE_MANA, CREATIVE, ZONES, RESTART_QUESTS, TIME, FREEZE_TIME, WEATHER, KILL_MOBS, DROPS, PROFILES, PLAY_PROFILE, DELETE_PROFILE, MASTERY, SWAP_CONTRACT, TOKENS, CALL_PET, BUY_PET, FEED_PET, ALL_PETS, TREASURY, RANK
    }

    private int action;
    private int value;
    private ItemStack stack;

    public ActionMessage() {}

    public ActionMessage(Action action, int value) {
        this.action = action.ordinal();
        this.value = value;
    }

    public ActionMessage(ItemStack stack) {
        action = Action.GIVE.ordinal();
        this.stack = stack;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        action = buf.readByte();
        value = buf.readInt();
        stack = ByteBufUtils.readItemStack(buf);
    }

    @Override
    public void toBytes(ByteBuf buf) {
        buf.writeByte(action);
        buf.writeInt(value);
        ByteBufUtils.writeItemStack(buf, stack);
    }

    private void run(EntityPlayerMP player) {
        if (player.isDead || action < 0 || action >= Action.values().length) {
            return;
        }
        Action what = Action.values()[action];
        if (what == Action.TRAVEL) {
            Zone zone = Zone.ALL[value];
            if (com.skillshop.world.MapWorldType.is(player.worldObj) && zone.warp() != null && Realm.seen(player, zone)) {
                Realm.warp(player, zone);
            }
            return;
        }
        if (what == Action.TREASURY) {
            Treasury.ALL[value].buy(player);
            return;
        }
        if (what == Action.RANK) {
            Rank.buy(player);
            return;
        }
        if (what == Action.MASTERY) {
            Field.upgrade(player, Mastery.ALL[value]);
            return;
        }
        if (what == Action.SWAP_CONTRACT) {
            Field.swap(player, value);
            return;
        }
        if (what == Action.CALL_PET) {
            Pet.ALL[value].call(player);
            return;
        }
        if (what == Action.BUY_PET) {
            Pet.ALL[value].buy(player);
            return;
        }
        if (what == Action.FEED_PET) {
            Pet.ALL[value].feed(player);
            return;
        }
        if (what == Action.PROFILES) {
            Profiles.send(player);
            return;
        }
        if (what == Action.PLAY_PROFILE) {
            Profiles.play(player, value);
            return;
        }
        if (what == Action.DELETE_PROFILE) {
            Profiles.delete(player, value);
            return;
        }
        if (!SkillData.sandboxAllowed(player)) {
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.RED + "The sandbox menu is only for operators here."));
            return;
        }
        WorldServer world = player.getServerForPlayer();
        WorldInfo info = world.getWorldInfo();
        switch (what) {
            case GIVE:
                if (stack != null && !player.inventory.addItemStackToInventory(stack)) {
                    player.dropPlayerItemWithRandomChoice(stack, false);
                }
                player.inventoryContainer.detectAndSendChanges();
                break;
            case SPAWN:
                BlockPos pos = new BlockPos(player.posX + player.getLookVec().xCoord * 5, player.posY + 0.5, player.posZ + player.getLookVec().zCoord * 5);
                while (pos.getY() < 250 && world.getBlockState(pos).getBlock().getMaterial().blocksMovement()) {
                    pos = pos.up();
                }
                Realm.spawn(world, Mob.ALL[value], pos);
                break;
            case GOD:
                SkillData.tag(player).setBoolean("god", !player.capabilities.disableDamage);
                SkillData.applySandbox(player);
                break;
            case FLY:
                SkillData.tag(player).setBoolean("fly", !player.capabilities.allowFlying);
                SkillData.applySandbox(player);
                break;
            case HEAL:
                player.setHealth(player.getMaxHealth());
                player.getFoodStats().addStats(20, 20);
                player.clearActivePotions();
                break;
            case COINS:
                SkillData.setCoins(player, SkillData.coins(player) + value);
                break;
            case LEVELS:
                for (Skill skill : Skill.ALL) {
                    SkillData.tag(player).setInteger(skill.name() + "_level", value);
                    SkillData.tag(player).setInteger(skill.name() + "_xp", 0);
                }
                SkillData.sync(player);
                break;
            case SHARDS:
                for (Relic relic : Relic.ALL) {
                    SkillData.setShards(player, relic, SkillData.shards(player, relic) + value);
                }
                break;
            case TOKENS:
                Field.addTokens(player, Skill.MINING, value);
                Field.addTokens(player, Skill.FARMING, value);
                break;
            case ALL_PETS:
                Pet.grantAll(player);
                break;
            case FREE_MANA:
                SkillData.tag(player).setBoolean("free_mana", !SkillData.tag(player).getBoolean("free_mana"));
                player.addChatMessage(new ChatComponentText(EnumChatFormatting.AQUA + "Unlimited mana " + (SkillData.tag(player).getBoolean("free_mana") ? "on" : "off")));
                break;
            case CREATIVE:
                player.setGameType(player.capabilities.isCreativeMode ? WorldSettings.GameType.SURVIVAL : WorldSettings.GameType.CREATIVE);
                SkillData.applySandbox(player);
                break;
            case ZONES:
                SkillData.tag(player).setLong("zones_seen", (1L << Zone.ALL.length) - 1);
                Realm.sync(player);
                break;
            case DROPS:
                SkillData.tag(player).setBoolean("no_drops", !SkillData.tag(player).getBoolean("no_drops"));
                Realm.sync(player);
                break;
            case RESTART_QUESTS:
                SkillData.tag(player).setString("quest_name", "TALK");
                SkillData.tag(player).setInteger("quest_progress", 0);
                Realm.sync(player);
                break;
            case TIME:
                world.setWorldTime(world.getWorldTime() / 24000 * 24000 + 24000 + value);
                break;
            case FREEZE_TIME:
                world.getGameRules().setOrCreateGameRule("doDaylightCycle", String.valueOf(!world.getGameRules().getBoolean("doDaylightCycle")));
                break;
            case WEATHER:
                info.setCleanWeatherTime(value == 0 ? 1000000 : 0);
                info.setRainTime(value == 0 ? 0 : 12000);
                info.setThunderTime(value == 0 ? 0 : 12000);
                info.setRaining(value > 0);
                info.setThundering(value > 1);
                break;
            case KILL_MOBS:
                for (Entity entity : new java.util.ArrayList<Entity>(world.loadedEntityList)) {
                    if (Mob.of(entity) != null) {
                        entity.attackEntityFrom(DamageSource.outOfWorld, Float.MAX_VALUE);
                    }
                }
                break;
            default:
                break;
        }
    }

    public static class Handler implements IMessageHandler<ActionMessage, IMessage> {
        @Override
        public IMessage onMessage(ActionMessage message, MessageContext ctx) {
            EntityPlayerMP player = ctx.getServerHandler().playerEntity;
            player.getServerForPlayer().addScheduledTask(() -> message.run(player));
            return null;
        }
    }
}
