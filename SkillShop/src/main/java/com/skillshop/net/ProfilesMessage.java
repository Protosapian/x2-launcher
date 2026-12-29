package com.skillshop.net;

import com.skillshop.SkillShop;
import io.netty.buffer.ByteBuf;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraftforge.fml.common.network.ByteBufUtils;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

/** Active slot plus the levels, coins and finished quests of every used profile. */
public class ProfilesMessage implements IMessage {
    public NBTTagCompound list = new NBTTagCompound();

    public ProfilesMessage() {}

    public ProfilesMessage(NBTTagCompound list) {
        this.list = list;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        list = ByteBufUtils.readTag(buf);
    }

    @Override
    public void toBytes(ByteBuf buf) {
        ByteBufUtils.writeTag(buf, list);
    }

    public static class Handler implements IMessageHandler<ProfilesMessage, IMessage> {
        @Override
        public IMessage onMessage(ProfilesMessage message, MessageContext ctx) {
            SkillShop.proxy.onProfiles(message);
            return null;
        }
    }
}
