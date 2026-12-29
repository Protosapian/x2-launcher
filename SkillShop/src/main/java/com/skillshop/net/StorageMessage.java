package com.skillshop.net;

import com.skillshop.Storage;
import io.netty.buffer.ByteBuf;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

public class StorageMessage implements IMessage {
    private boolean vault;
    private int number;

    public StorageMessage() {}

    public StorageMessage(boolean vault, int number) {
        this.vault = vault;
        this.number = number;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        vault = buf.readBoolean();
        number = buf.readByte();
    }

    @Override
    public void toBytes(ByteBuf buf) {
        buf.writeBoolean(vault);
        buf.writeByte(number);
    }

    public static class Handler implements IMessageHandler<StorageMessage, IMessage> {
        @Override
        public IMessage onMessage(final StorageMessage message, MessageContext ctx) {
            final EntityPlayerMP player = ctx.getServerHandler().playerEntity;
            player.getServerForPlayer().addScheduledTask(new Runnable() {
                @Override
                public void run() {
                    if (player.isDead || message.number < 1 || message.number > (message.vault ? Storage.VAULTS : Storage.LOADOUTS)) {
                        return;
                    }
                    if (message.vault) {
                        Storage.openVault(player, message.number);
                    } else {
                        Storage.swapLoadout(player, message.number);
                    }
                }
            });
            return null;
        }
    }
}
