package com.skillshop.net;

import com.skillshop.SellPrices;
import com.skillshop.SkillData;
import io.netty.buffer.ByteBuf;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.item.ItemStack;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

public class SellMessage implements IMessage {
    public static final int ALL = -1, LOOT = -2, GEAR = 50;

    private int slot;

    public SellMessage() {}

    public SellMessage(int slot) {
        this.slot = slot;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        slot = buf.readByte();
    }

    @Override
    public void toBytes(ByteBuf buf) {
        buf.writeByte(slot);
    }

    public static void sell(EntityPlayerMP player, int slot) {
        ItemStack[] items = player.inventory.mainInventory;
        if (slot == LOOT || slot >= GEAR && slot < GEAR + items.length) {
            int earned = 0;
            for (int i = 0; i < items.length && !player.isDead; i++) {
                if (slot == LOOT ? SellPrices.loot(items[i]) : slot == GEAR + i) {
                    earned += SellPrices.gear(items[i]);
                    items[i] = SellPrices.gear(items[i]) > 0 ? null : items[i];
                }
            }
            player.inventoryContainer.detectAndSendChanges();
            SkillData.addCoins(player, earned);
            player.worldObj.playSoundAtEntity(player, "random.orb", 0.5F, 0.9F);
            return;
        }
        if (player.isDead || slot < ALL || slot >= items.length) {
            return;
        }
        int coins = slot == ALL ? SellPrices.total(items) : SellPrices.total(items[slot]);
        if (coins == 0) {
            return;
        }
        for (int i = 0; i < items.length; i++) {
            if ((slot == ALL || slot == i) && SellPrices.of(items[i]) > 0) {
                items[i] = null;
            }
        }
        player.inventoryContainer.detectAndSendChanges();
        SkillData.addCoins(player, coins);
        player.worldObj.playSoundAtEntity(player, "random.orb", 0.5F, 1.0F);
    }

    public static class Handler implements IMessageHandler<SellMessage, IMessage> {
        @Override
        public IMessage onMessage(final SellMessage message, MessageContext ctx) {
            final EntityPlayerMP player = ctx.getServerHandler().playerEntity;
            player.getServerForPlayer().addScheduledTask(new Runnable() {
                @Override
                public void run() {
                    sell(player, message.slot);
                }
            });
            return null;
        }
    }
}
