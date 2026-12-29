package com.skillshop.net;

import com.skillshop.SkillShop;
import io.netty.buffer.ByteBuf;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

/** Opens a Skill Shop tab, sent when a merchant is clicked. */
public class ShowMessage implements IMessage {
    private int tab;

    public ShowMessage() {}

    public ShowMessage(int tab) {
        this.tab = tab;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        tab = buf.readByte();
    }

    @Override
    public void toBytes(ByteBuf buf) {
        buf.writeByte(tab);
    }

    public static class Handler implements IMessageHandler<ShowMessage, IMessage> {
        @Override
        public IMessage onMessage(ShowMessage message, MessageContext ctx) {
            SkillShop.proxy.onShow(message.tab);
            return null;
        }
    }
}
