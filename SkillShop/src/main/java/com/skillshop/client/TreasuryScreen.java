package com.skillshop.client;

import com.skillshop.SkillShop;
import com.skillshop.net.ActionMessage;
import com.skillshop.net.ActionMessage.Action;
import com.skillshop.world.Rank;
import com.skillshop.world.Treasury;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.util.EnumChatFormatting;

class TreasuryScreen extends Menu {
    private static final int CARD_W = 148, CARD_H = 50, GRID_Y = Y + 52;

    TreasuryScreen() {
        super(Page.TREASURY);
    }

    @Override
    void content() {
        NBTTagCompound field = realm.data.field;
        rank(field.getInteger(Rank.TAG));
        for (Treasury upgrade : Treasury.ALL) {
            int x = X + upgrade.ordinal() % 3 * 154, y = GRID_Y + upgrade.ordinal() / 3 * 54, level = field.getInteger(upgrade.id());
            boolean done = level >= upgrade.max;
            long cost = upgrade.cost(level);
            box(x, y, CARD_W, CARD_H, CARD);
            icon(new ItemStack(upgrade.icon), x + 8, y + 7, 1);
            text(upgrade.title, x + 30, y + 6, TEXT);
            right(level + "/" + upgrade.max, x + CARD_W - 8, y + 6, done ? OPEN : MUTED);
            text(upgrade.text(level), x + 30, y + 17, MUTED);
            if (button(done ? "Complete" : brief(cost) + " coins", x + 8, y + 30, CARD_W - 16, 15, AMBER, !done && hud.data.coins >= cost)) {
                SkillShop.NET.sendToServer(new ActionMessage(Action.TREASURY, upgrade.ordinal()));
            }
            if (over(x, y, CARD_W, 28) && !done) {
                List<String> lines = new ArrayList<String>();
                lines.add(upgrade.title);
                lines.add(EnumChatFormatting.GRAY + "Next level: " + EnumChatFormatting.GREEN + upgrade.text(level + 1));
                lines.add(EnumChatFormatting.GOLD + String.format("%,d coins", cost));
                tip(lines);
            }
        }
    }

    private void rank(int level) {
        boolean top = level == Rank.ALL.length;
        Rank next = Rank.ALL[Math.min(level, Rank.ALL.length - 1)];
        box(X, Y, W, 46, CARD);
        text(EnumChatFormatting.GRAY + "Rank: " + (level == 0 ? "None" : Rank.ALL[level - 1].chat + Rank.ALL[level - 1].title), X + 14, Y + 9, TEXT);
        text("+" + level * Rank.COINS_PER_RANK + "% coins from kills, gems, quests and jobs", X + 14, Y + 21, MUTED);
        for (int i = 0; i < Rank.ALL.length; i++) {
            Shape.round(X + 14 + i * 22, Y + 34, 18, 5, 2, i < level ? 0xFF000000 | GOLD : WELL);
        }
        if (button(top ? "Highest rank" : "Become " + next.title + " for " + brief(next.price), X + 268, Y + 11, 176, 24, AMBER, !top && hud.data.coins >= next.price)) {
            SkillShop.NET.sendToServer(new ActionMessage(Action.RANK, 0));
        }
    }
}
