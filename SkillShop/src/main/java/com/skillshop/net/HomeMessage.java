package com.skillshop.net;

import com.skillshop.Homes;
import io.netty.buffer.ByteBuf;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

public class HomeMessage implements IMessage {
    public enum Action { TELEPORT, SET, DELETE }

    private int action;
    private int slot;

    public HomeMessage() {}

    public HomeMessage(Action action, int slot) {
        this.action = action.ordinal();
        this.slot = slot;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        action = buf.readByte();
        slot = buf.readByte();
    }

    @Override
    public void toBytes(ByteBuf buf) {
        buf.writeByte(action);
        buf.writeByte(slot);
    }

    public static class Handler implements IMessageHandler<HomeMessage, IMessage> {
        @Override
        public IMessage onMessage(final HomeMessage message, MessageContext ctx) {
            final EntityPlayerMP player = ctx.getServerHandler().playerEntity;
            player.getServerForPlayer().addScheduledTask(new Runnable() {
                @Override
                public void run() {
                    if (player.isDead || message.slot < 0 || message.slot >= Homes.COUNT) {
                        return;
                    }
                    if (message.action == Action.TELEPORT.ordinal()) {
                        Homes.teleport(player, message.slot);
                    } else if (message.action == Action.SET.ordinal()) {
                        Homes.set(player, message.slot);
                    } else if (message.action == Action.DELETE.ordinal()) {
                        Homes.delete(player, message.slot);
                    }
                }
            });
            return null;
        }
    }
}
