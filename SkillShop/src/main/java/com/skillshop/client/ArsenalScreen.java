package com.skillshop.client;

import com.skillshop.SkillShop;
import com.skillshop.Ware;
import com.skillshop.net.BuyMessage;
import java.util.List;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;

class ArsenalScreen extends Menu {
    private static final String[] TABS = {"Blades", "Heavy", "Ranged", "Mining", "Field", "Gadgets"}, GRADES = {"Standard", "Ascended", "Mythic"};
    private static final String[][] FAMILIES = {{"Greatswords", "Katanas", "Daggers", "Twinblades"}, {"Battleaxes", "Spears", "Flails", "War scythes"}, {"Bows", "Staffs", "Javelins", "Tomes", "Chakrams"},
        {"Hammers", "Multitools", "Pickaxes", "Drills"}, {"Sickles", "Choppers", "Felling axes", "Watering cans", "Reapers"}, {"Gadgets", "Veinpicks", "Blast rods"}};
    private static final int PER_ROW = 12;
    private static int tab, grade;

    ArsenalScreen() {
        super(Page.ARSENAL);
    }

    @Override
    void content() {
        tab = choices(TABS, tab, X, Y, 272);
        grade = choices(GRADES, grade, X + 276, Y, 180);
        int y = Y + 28;
        for (String family : FAMILIES[tab]) {
            int column = 0, cell = grade == 0 ? 32 : 38;
            for (Ware ware : Ware.ALL) {
                if (!ware.family().equals(family) || (ware.step() < 0 ? 0 : ware.step() < Ware.MYTHIC ? 1 : 2) != grade) {
                    continue;
                }
                if (column == 0) {
                    text(family, X, y + 18, TEXT);
                } else if (column % PER_ROW == 0) {
                    y += 48;
                }
                ware(ware, X + 72 + column++ % PER_ROW * cell, y, cell - 2);
            }
            y += column > 0 ? 48 : 0;
        }
    }

    private void ware(Ware ware, int x, int y, int w) {
        boolean hover = over(x, y, w, 44), leveled = Math.max(1, hud.data.levels[ware.base().skill.ordinal()]) >= ware.level();
        box(x, y, w, 44, hover ? HOVER : CARD);
        stripe(x + w / 2 - 7, y + 29, 14, 1, ware.base().rarity.color);
        icon(new ItemStack((Item) ware), x + w / 2 - 12, y + 4, 1.5F);
        center(String.valueOf(ware.level()), x + w / 2, y + 32, leveled ? OPEN : LOCKED);
        if (hover) {
            List<String> lines = ware.lore();
            lines.add(0, ware.base().rarity.chat + ware.title());
            lines.add("");
            lines.add((hud.data.coins >= ware.price() ? EnumChatFormatting.GREEN : EnumChatFormatting.RED) + String.format("%,d coins", ware.price()));
            lines.add(leveled ? EnumChatFormatting.YELLOW + "Click to buy" : EnumChatFormatting.RED + "Needs " + ware.base().skill.title + " level " + ware.level());
            tip(lines);
        }
        if (pressed(x, y, w, 44) && leveled && hud.data.coins >= ware.price()) {
            SkillShop.NET.sendToServer(new BuyMessage(ware));
        }
    }
}
