package com.skillshop.net;

import com.skillshop.Gem;
import com.skillshop.SkillData;
import io.netty.buffer.ByteBuf;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.item.ItemStack;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

/** Raises one stack of gems, or every stack, by one grade. */
public class ReforgeMessage implements IMessage {
    public static final int ALL = -1;

    private int slot;

    public ReforgeMessage() {}

    public ReforgeMessage(int slot) {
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

    private static void reforge(EntityPlayerMP player, int slot) {
        ItemStack[] items = player.inventory.mainInventory;
        boolean done = false;
        for (int i = 0; i < items.length && !player.isDead; i++) {
            int cost = slot == ALL || slot == i ? Gem.reforgeCost(items[i]) : 0;
            if (cost > 0 && SkillData.coins(player) >= cost) {
                SkillData.setCoins(player, SkillData.coins(player) - cost);
                items[i].setItemDamage(Gem.grade(items[i]) + 1);
                done = true;
            }
        }
        if (done) {
            player.inventoryContainer.detectAndSendChanges();
            player.worldObj.playSoundAtEntity(player, "random.anvil_use", 0.4F, 1.4F);
        }
    }

    public static class Handler implements IMessageHandler<ReforgeMessage, IMessage> {
        @Override
        public IMessage onMessage(ReforgeMessage message, MessageContext ctx) {
            EntityPlayerMP player = ctx.getServerHandler().playerEntity;
            player.getServerForPlayer().addScheduledTask(() -> reforge(player, message.slot));
            return null;
        }
    }
}
