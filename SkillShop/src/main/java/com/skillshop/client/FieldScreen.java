package com.skillshop.client;

import com.skillshop.Skill;
import com.skillshop.SkillShop;
import com.skillshop.net.ActionMessage;
import com.skillshop.net.ActionMessage.Action;
import com.skillshop.world.Collection;
import com.skillshop.world.Field;
import com.skillshop.world.Mastery;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.init.Blocks;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.util.EnumChatFormatting;

/** Mastery, contracts and collections. */
class FieldScreen extends Menu {
    private static final String[] TRADES = {"Mining", "Farming"};
    private static final int COLUMNS = 8;
    private static int trade;

    FieldScreen(Page page) {
        super(page);
    }

    @Override
    void content() {
        NBTTagCompound field = realm.data.field;
        if (page == Page.CONTRACTS) {
            contracts(field);
            return;
        }
        trade = choices(TRADES, trade, X, Y, 300);
        Skill skill = trade == 0 ? Skill.MINING : Skill.FARMING;
        tokens(field, skill, Y);
        if (page == Page.MASTERY) {
            mastery(field, skill);
        } else {
            collections(field, skill);
        }
    }

    private void tokens(NBTTagCompound field, Skill skill, int y) {
        String amount = String.format("%,d %s", Field.tokens(field, skill), Field.token(skill));
        int w = fontRendererObj.getStringWidth(amount) + 30;
        Shape.round(X + W - w, y, w, 20, 10, CARD);
        icon(new ItemStack(skill == Skill.MINING ? Items.glowstone_dust : Item.getItemFromBlock(Blocks.double_plant)), X + W - w + 5, y + 2, 1);
        text(amount, X + W - w + 23, y + 6, skill.color);
    }

    private void mastery(NBTTagCompound field, Skill skill) {
        int slot = 0;
        for (Mastery mastery : Mastery.ALL) {
            if (mastery.skill != skill) {
                continue;
            }
            int x = X + slot % 2 * 232, y = Y + 30 + slot / 2 * 80, level = field.getInteger(mastery.name()), cost = mastery.cost(level);
            boolean done = level >= mastery.max;
            box(x, y, 224, 74, CARD);
            Shape.round(x + 12, y + 13, 48, 48, 24, WELL);
            Shape.ring(x + 36, y + 37, 27, 4, level / (float) mastery.max, LINE, skill.color);
            icon(new ItemStack(mastery.icon), x + 24, y + 25, 1.5F);
            text(mastery.title, x + 74, y + 10, TEXT);
            right(level + "/" + mastery.max, x + 214, y + 10, done ? OPEN : MUTED);
            int row = 0;
            for (String line : fontRendererObj.listFormattedStringToWidth(mastery.text(done ? level : level + 1), 140)) {
                text(line, x + 74, y + 23 + row++ * 10, MUTED);
            }
            if (button(done ? "Mastered" : String.format("%,d %s", cost, Field.token(skill)), x + 74, y + 48, 140, 18, GREEN, !done && Field.tokens(field, skill) >= cost)) {
                SkillShop.NET.sendToServer(new ActionMessage(Action.MASTERY, mastery.ordinal()));
            }
            slot++;
        }
    }

    private void contracts(NBTTagCompound field) {
        for (int column = 0; column < 2; column++) {
            Skill skill = column == 0 ? Skill.MINING : Skill.FARMING;
            text(skill.title, X + column * 232 + 4, Y + 6, skill.color);
            String amount = String.format("%,d %s", Field.tokens(field, skill), Field.token(skill));
            right(amount, X + column * 232 + 220, Y + 6, TEXT);
        }
        for (int slot = 0; slot < Field.CONTRACTS; slot++) {
            Field.Contract contract = Field.contractAt(field, slot);
            if (contract == null) {
                continue;
            }
            Skill skill = contract.collection.skill;
            int x = X + slot / 2 * 232, y = Y + 22 + slot % 2 * 122;
            box(x, y, 224, 116, CARD);
            Shape.round(x + 12, y + 12, 44, 44, 22, WELL);
            icon(contract.collection.stack(), x + 22, y + 22, 1.5F);
            text((skill == Skill.MINING ? "Mine " : "Harvest ") + contract.collection.title, x + 66, y + 14, TEXT);
            text(String.format("%,d / %,d", contract.progress, contract.goal), x + 66, y + 27, MUTED);
            bar(x + 66, y + 42, 146, 6, contract.progress / (float) contract.goal, skill.color);
            icon(new ItemStack(Items.gold_nugget), x + 12, y + 64, 1);
            text(brief(contract.coins) + " coins", x + 30, y + 68, GOLD);
            icon(new ItemStack(skill == Skill.MINING ? Items.glowstone_dust : Item.getItemFromBlock(Blocks.double_plant)), x + 112, y + 64, 1);
            text(String.format("%,d %s", contract.tokens, Field.token(skill)), x + 130, y + 68, skill.color);
            if (button("Swap for " + Field.SWAP_COST + " " + Field.token(skill), x + 12, y + 88, 200, 18, SLATE, Field.tokens(field, skill) >= Field.SWAP_COST)) {
                SkillShop.NET.sendToServer(new ActionMessage(Action.SWAP_CONTRACT, slot));
            }
        }
    }

    private void collections(NBTTagCompound field, Skill skill) {
        int slot = 0;
        for (Collection collection : Collection.ALL) {
            if (collection.skill != skill) {
                continue;
            }
            int x = X + slot % COLUMNS * 57, y = Y + 27 + slot / COLUMNS * 47, count = field.getInteger(collection.name()), tier = collection.tier(count);
            boolean hover = over(x, y, 54, 44), done = tier == Collection.TIERS;
            float part = done ? 1 : count / (float) collection.goal(tier);
            box(x, y, 54, 44, hover ? HOVER : CARD);
            Shape.ring(x + 27, y + 16, 13, 3, part, LINE, done ? 0xFF000000 | GOLD : skill.color);
            icon(collection.stack(), x + 19, y + 8, 1);
            center("Tier " + tier, x + 27, y + 33, count > 0 ? TEXT : FAINT);
            if (hover) {
                List<String> lines = new ArrayList<String>();
                lines.add(collection.title);
                lines.add(EnumChatFormatting.GRAY + String.format("Gathered: %,d", count));
                if (done) {
                    lines.add(EnumChatFormatting.GOLD + "Every tier reached");
                } else {
                    lines.add(EnumChatFormatting.GRAY + String.format("Tier %d at %,d", tier + 1, collection.goal(tier)));
                    lines.add(EnumChatFormatting.GOLD + String.format("+%,d coins", collection.coins(tier)));
                    lines.add(EnumChatFormatting.AQUA + String.format("+%,d %s", collection.tokens(tier), Field.token(skill)));
                    lines.add(EnumChatFormatting.GREEN + (skill == Skill.MINING ? "+0.5% Mining XP for good" : "+2% Farming XP for good"));
                }
                tip(lines);
            }
            slot++;
        }
    }
}
