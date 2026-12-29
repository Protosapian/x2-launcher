package com.skillshop.net;

import com.skillshop.SkillData;
import io.netty.buffer.ByteBuf;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

/** Sent when the player presses the mining size key. */
public class SizeMessage implements IMessage {
    @Override
    public void fromBytes(ByteBuf buf) {}

    @Override
    public void toBytes(ByteBuf buf) {}

    public static class Handler implements IMessageHandler<SizeMessage, IMessage> {
        @Override
        public IMessage onMessage(SizeMessage message, MessageContext ctx) {
            final EntityPlayerMP player = ctx.getServerHandler().playerEntity;
            player.getServerForPlayer().addScheduledTask(new Runnable() {
                @Override
                public void run() {
                    SkillData.cycleMiningSize(player);
                }
            });
            return null;
        }
    }
}
