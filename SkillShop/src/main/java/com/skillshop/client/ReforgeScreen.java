package com.skillshop.client;

import com.skillshop.Gem;
import com.skillshop.SkillShop;
import com.skillshop.net.ReforgeMessage;
import java.util.Arrays;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;

class ReforgeScreen extends Menu {
    ReforgeScreen() {
        super(Page.REFORGE);
    }

    @Override
    void content() {
        ItemStack[] items = mc.thePlayer.inventory.mainInventory;
        int total = 0;
        for (int i = 0; i < items.length; i++) {
            // Slots 0-8 are the hotbar, shown last like in the inventory.
            int x = X + 14 + i % 9 * 48, y = Y + (i < 9 ? 3 * 48 + 8 : (i / 9 - 1) * 48), cost = Gem.reforgeCost(items[i]);
            Gem gem = Gem.of(items[i]);
            boolean hover = over(x, y, 44, 44);
            total = (int) Math.min(Integer.MAX_VALUE, (long) total + cost);
            box(x, y, 44, 44, gem == null ? WELL : hover ? ACCENT : EDGE);
            box(x + 1, y + 1, 42, 42, gem == null ? WELL : hover ? HOVER : CARD);
            if (gem == null) {
                continue;
            }
            int grade = Gem.grade(items[i]);
            icon(items[i], x + 10, y + 3, 1.5F);
            for (int pip = 0; pip < Gem.BEST_GRADE; pip++) {
                box(x + 5 + pip * 8, y + 34, 6, 6, pip < grade ? ACCENT : LINE);
            }
            right(String.valueOf(items[i].stackSize), x + 41, y + 33, TEXT);
            if (hover) {
                tip(cost == 0 ? Arrays.asList(items[i].getDisplayName(), EnumChatFormatting.GRAY + "Reforged as far as it goes")
                        : Arrays.asList(items[i].getDisplayName(), EnumChatFormatting.GRAY + "Sells for " + EnumChatFormatting.GOLD + String.format("%,d", (int) gem.worth(grade))
                                + EnumChatFormatting.GRAY + ", then " + EnumChatFormatting.GREEN + String.format("%,d", (int) gem.worth(grade + 1)) + EnumChatFormatting.GRAY + " each",
                                (hud.data.coins >= cost ? EnumChatFormatting.YELLOW : EnumChatFormatting.RED) + String.format("Click to reforge the stack for %,d coins", cost)));
            }
            if (cost > 0 && hud.data.coins >= cost && pressed(x, y, 44, 44)) {
                SkillShop.NET.sendToServer(new ReforgeMessage(i));
            }
        }
        if (button(total == 0 ? "No gems to reforge" : String.format("Reforge every gem once for %,d coins", total), X + 14, Y + 218, 428, 30, GREEN, total > 0 && hud.data.coins >= total)) {
            SkillShop.NET.sendToServer(new ReforgeMessage(ReforgeMessage.ALL));
        }
    }
}
