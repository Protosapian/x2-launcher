package com.skillshop.net;

import com.skillshop.Armor;
import com.skillshop.Gear;
import com.skillshop.Gem;
import com.skillshop.Relic;
import com.skillshop.Skill;
import com.skillshop.SkillData;
import com.skillshop.Supply;
import com.skillshop.Tool;
import com.skillshop.Ware;
import com.skillshop.Weapon;
import io.netty.buffer.ByteBuf;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.entity.player.InventoryPlayer;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

public class BuyMessage implements IMessage {
    private static final int WARE_OFFSET = 20000;
    private static final int ARMOR_OFFSET = 1000;
    private static final int SUPPLY_OFFSET = 2000;

    private static final int TRAINING_OFFSET = 3000;
    private static final int SHARD_OFFSET = 10000;
    public static final int TRAINING_XP = 500;
    /** Must stay above the 0.6 coins per XP that early levels pay back, or training would print money. */
    public static final int TRAINING_PRICE = 500;

    private int product;

    public BuyMessage() {}

    public BuyMessage(Gear gear) {
        product = gear.ordinal();
    }

    public BuyMessage(Ware ware) {
        product = WARE_OFFSET + Ware.ALL.indexOf(ware);
    }

    public BuyMessage(Armor set, int piece) {
        product = ARMOR_OFFSET + set.ordinal() * 4 + piece;
    }

    public static BuyMessage training(Skill skill, int sessions) {
        BuyMessage message = new BuyMessage();
        message.product = TRAINING_OFFSET + skill.ordinal() * 1000 + sessions;
        return message;
    }

    public static BuyMessage shards(Relic relic, boolean sell, int amount) {
        BuyMessage message = new BuyMessage();
        message.product = SHARD_OFFSET + (relic.ordinal() * 2 + (sell ? 1 : 0)) * 100 + amount;
        return message;
    }

    public BuyMessage(Supply supply) {
        product = SUPPLY_OFFSET + supply.ordinal();
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        product = buf.readShort();
    }

    @Override
    public void toBytes(ByteBuf buf) {
        buf.writeShort(product);
    }

    private static void buy(EntityPlayerMP player, int product) {
        if (player.isDead || product < 0) {
            return;
        }
        if (product < Gear.ALL.length) {
            Gear gear = Gear.ALL[product];
            buy(player, gear.stack(), gear.price, gear.skill, gear.level, gear.relic, gear.shards);
        } else if (product >= WARE_OFFSET && product < WARE_OFFSET + Ware.ALL.size()) {
            Ware ware = Ware.ALL.get(product - WARE_OFFSET);
            if (ware == Tool.allGems) {
                craftAllGems(player);
                return;
            }
            if (ware instanceof Weapon && ((Weapon) ware).isForged()) {
                forge(player, (Weapon) ware);
                return;
            }
            buy(player, new ItemStack((Item) ware), ware.price(), ware.base().skill, ware.level(), null, 0);
        } else if (product >= ARMOR_OFFSET && product < ARMOR_OFFSET + Armor.ALL.length * 4) {
            Armor set = Armor.ALL[(product - ARMOR_OFFSET) / 4];
            int piece = (product - ARMOR_OFFSET) % 4;
            buy(player, new ItemStack(set.items[piece]), set.price(piece), set.skill, set.level, set.relic, set.shards(piece));
        } else if (product >= SUPPLY_OFFSET && product < SUPPLY_OFFSET + Supply.ALL.length) {
            Supply supply = Supply.ALL[product - SUPPLY_OFFSET];
            buy(player, supply.stack(), supply.price, Skill.MINING, 1, null, 0);
        } else if (product > SHARD_OFFSET && product < SHARD_OFFSET + Relic.ALL.length * 200 && (product - SHARD_OFFSET) % 100 > 0) {
            Relic relic = Relic.ALL[(product - SHARD_OFFSET) / 200];
            boolean sell = (product - SHARD_OFFSET) / 100 % 2 == 1;
            int amount = (product - SHARD_OFFSET) % 100;
            int owned = SkillData.shards(player, relic);
            long coins = SkillData.coins(player);
            if (sell && owned >= amount) {
                SkillData.setShards(player, relic, owned - amount);
                SkillData.addCoins(player, amount * relic.shardSellPrice());
            } else if (!sell && coins >= (long) amount * relic.shardPrice()) {
                SkillData.setCoins(player, coins - amount * relic.shardPrice());
                SkillData.setShards(player, relic, owned + amount);
            } else {
                return;
            }
            player.worldObj.playSoundAtEntity(player, "random.orb", 0.5F, sell ? 0.8F : 1.4F);
        } else if (product > TRAINING_OFFSET && product < TRAINING_OFFSET + Skill.ALL.length * 1000 && (product - TRAINING_OFFSET) % 1000 <= 100) {
            Skill skill = Skill.ALL[(product - TRAINING_OFFSET) / 1000];
            int sessions = (product - TRAINING_OFFSET) % 1000;
            long coins = SkillData.coins(player);
            if (sessions > 0 && coins >= sessions * TRAINING_PRICE) {
                SkillData.setCoins(player, coins - sessions * TRAINING_PRICE);
                SkillData.addXp(player, skill, sessions * TRAINING_XP, false);
                player.worldObj.playSoundAtEntity(player, "random.orb", 0.5F, 0.8F);
            }
        }
    }

    private static void forge(EntityPlayerMP player, Weapon weapon) {
        long coins = SkillData.coins(player);
        if (coins < Weapon.FORGE_PRICE || !player.inventory.consumeInventoryItem(weapon.source())) {
            return;
        }
        SkillData.setCoins(player, coins - Weapon.FORGE_PRICE);
        player.inventory.addItemStackToInventory(new ItemStack(weapon));
        player.inventoryContainer.detectAndSendChanges();
        player.worldObj.playSoundAtEntity(player, "mob.wither.spawn", 0.6F, 1.5F);
        player.addChatMessage(new ChatComponentText(EnumChatFormatting.GOLD + "" + EnumChatFormatting.BOLD + "You forged the " + weapon.title + "!"));
    }

    private static void craftAllGems(EntityPlayerMP player) {
        InventoryPlayer inventory = player.inventory;
        Item drill = (Item) Tool.secondBest(), gem = Gem.BEST.item;
        if (!inventory.hasItem(drill) || Gem.count(inventory, gem) < Tool.GEMS_NEEDED) {
            return;
        }
        inventory.consumeInventoryItem(drill);
        // Plain gems go first, so reforged ones are only used up when there is nothing else.
        for (int grade = 0, left = Tool.GEMS_NEEDED; grade <= Gem.BEST_GRADE && left > 0; grade++) {
            left -= inventory.clearMatchingItems(gem, grade, left, null);
        }
        inventory.addItemStackToInventory(new ItemStack(Tool.allGems));
        player.inventoryContainer.detectAndSendChanges();
        player.worldObj.playSoundAtEntity(player, "mob.enderdragon.growl", 0.6F, 1.5F);
        player.addChatMessage(new ChatComponentText(EnumChatFormatting.LIGHT_PURPLE + "" + EnumChatFormatting.BOLD + "You forged the Drill of All Gems!"));
    }

    private static void buy(EntityPlayerMP player, ItemStack stack, int price, Skill skill, int level, Relic relic, int shards) {
        long coins = SkillData.coins(player);
        if (coins < price || SkillData.level(player, skill) < level || relic != null && SkillData.shards(player, relic) < shards) {
            return;
        }
        SkillData.setCoins(player, coins - price);
        if (relic != null) {
            SkillData.setShards(player, relic, SkillData.shards(player, relic) - shards);
        }
        if (!player.inventory.addItemStackToInventory(stack)) {
            player.dropPlayerItemWithRandomChoice(stack, false);
        }
        player.inventoryContainer.detectAndSendChanges();
        player.worldObj.playSoundAtEntity(player, "random.orb", 0.5F, 1.4F);
    }

    public static class Handler implements IMessageHandler<BuyMessage, IMessage> {
        @Override
        public IMessage onMessage(final BuyMessage message, MessageContext ctx) {
            final EntityPlayerMP player = ctx.getServerHandler().playerEntity;
            player.getServerForPlayer().addScheduledTask(new Runnable() {
                @Override
                public void run() {
                    buy(player, message.product);
                }
            });
            return null;
        }
    }
}
