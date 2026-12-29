package com.skillshop.net;

import com.skillshop.SkillShop;
import io.netty.buffer.ByteBuf;
import net.minecraft.entity.EntityLivingBase;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

/** A floating damage number. */
public class HitMessage implements IMessage {
    public float x;
    public float y;
    public float z;
    public float damage;

    public HitMessage() {}

    public HitMessage(EntityLivingBase victim, float damage) {
        x = (float) victim.posX;
        y = (float) victim.posY + victim.height * 0.8F;
        z = (float) victim.posZ;
        this.damage = damage;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        x = buf.readFloat();
        y = buf.readFloat();
        z = buf.readFloat();
        damage = buf.readFloat();
    }

    @Override
    public void toBytes(ByteBuf buf) {
        buf.writeFloat(x);
        buf.writeFloat(y);
        buf.writeFloat(z);
        buf.writeFloat(damage);
    }

    public static class Handler implements IMessageHandler<HitMessage, IMessage> {
        @Override
        public IMessage onMessage(HitMessage message, MessageContext ctx) {
            SkillShop.proxy.onHit(message);
            return null;
        }
    }
}
