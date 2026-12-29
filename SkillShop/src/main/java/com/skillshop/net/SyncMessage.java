package com.skillshop.net;

import com.skillshop.Homes;
import com.skillshop.Relic;
import com.skillshop.Skill;
import com.skillshop.SkillShop;
import io.netty.buffer.ByteBuf;
import net.minecraftforge.fml.common.network.simpleimpl.IMessage;
import net.minecraftforge.fml.common.network.simpleimpl.IMessageHandler;
import net.minecraftforge.fml.common.network.simpleimpl.MessageContext;

public class SyncMessage implements IMessage {
    public int[] levels = new int[Skill.ALL.length];
    public int[] xp = new int[Skill.ALL.length];
    public long coins;
    public int mana;
    public int maxMana;
    public int[] shards = new int[Relic.ALL.length];
    public int[] actions = new int[Skill.ALL.length];
    public long coinsEarned;
    public int shardsFound;
    /** See Homes.summary. */
    public int[][] homes = new int[Homes.COUNT][5];

    public SyncMessage() {}

    public SyncMessage(int[] levels, int[] xp, long coins, int mana, int maxMana, int[] shards, int[] actions, long coinsEarned, int shardsFound, int[][] homes) {
        this.levels = levels;
        this.xp = xp;
        this.coins = coins;
        this.mana = mana;
        this.maxMana = maxMana;
        this.shards = shards;
        this.actions = actions;
        this.coinsEarned = coinsEarned;
        this.shardsFound = shardsFound;
        this.homes = homes;
    }

    @Override
    public void fromBytes(ByteBuf buf) {
        for (int i = 0; i < levels.length; i++) {
            levels[i] = buf.readShort();
            xp[i] = buf.readInt();
        }
        coins = buf.readLong();
        mana = buf.readInt();
        maxMana = buf.readInt();
        for (int i = 0; i < shards.length; i++) {
            shards[i] = buf.readInt();
        }
        for (int i = 0; i < actions.length; i++) {
            actions[i] = buf.readInt();
        }
        coinsEarned = buf.readLong();
        shardsFound = buf.readInt();
        for (int[] home : homes) {
            for (int i = 0; i < home.length; i++) {
                home[i] = buf.readInt();
            }
        }
    }

    @Override
    public void toBytes(ByteBuf buf) {
        for (int i = 0; i < levels.length; i++) {
            buf.writeShort(levels[i]);
            buf.writeInt(xp[i]);
        }
        buf.writeLong(coins);
        buf.writeInt(mana);
        buf.writeInt(maxMana);
        for (int count : shards) {
            buf.writeInt(count);
        }
        for (int count : actions) {
            buf.writeInt(count);
        }
        buf.writeLong(coinsEarned);
        buf.writeInt(shardsFound);
        for (int[] home : homes) {
            for (int value : home) {
                buf.writeInt(value);
            }
        }
    }

    public static class Handler implements IMessageHandler<SyncMessage, IMessage> {
        @Override
        public IMessage onMessage(SyncMessage message, MessageContext ctx) {
            SkillShop.proxy.onSync(message);
            return null;
        }
    }
}
