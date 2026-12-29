package com.skillshop.net;

import com.skillshop.SkillShop;
import io.netty.buffer.ByteBuf;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraftforge.fml.common.network.ByteBufUtils;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

/** Quest progress and discovered zones. */
public class RealmMessage implements IMessage {
    public int quest;
    public int progress;
    public long zones;
    public int job;
    public int jobProgress;
    public boolean drops;
    public boolean sandbox;
    public NBTTagCompound field = new NBTTagCompound();

    public RealmMessage() {}

    public RealmMessage(int quest, int progress, long zones, int job, int jobProgress, boolean drops, boolean sandbox, NBTTagCompound field) {
        this.quest = quest;
        this.progress = progress;
        this.zones = zones;
        this.job = job;
        this.jobProgress = jobProgress;
        this.drops = drops;
        this.sandbox = sandbox;
        this.field = field;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        quest = buf.readInt();
        progress = buf.readInt();
        zones = buf.readLong();
        job = buf.readInt();
        jobProgress = buf.readInt();
        drops = buf.readBoolean();
        sandbox = buf.readBoolean();
        field = ByteBufUtils.readTag(buf);
    }

    @Override
    public void toBytes(ByteBuf buf) {
        buf.writeInt(quest);
        buf.writeInt(progress);
        buf.writeLong(zones);
        buf.writeInt(job);
        buf.writeInt(jobProgress);
        buf.writeBoolean(drops);
        buf.writeBoolean(sandbox);
        ByteBufUtils.writeTag(buf, field);
    }

    public static class Handler implements IMessageHandler<RealmMessage, IMessage> {
        @Override
        public IMessage onMessage(RealmMessage message, MessageContext ctx) {
            SkillShop.proxy.onRealm(message);
            return null;
        }
    }
}
