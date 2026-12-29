package com.skillshop.client;

import com.skillshop.Gem;
import com.skillshop.SkillShop;
import com.skillshop.Tool;
import com.skillshop.Ware;
import com.skillshop.Weapon;
import com.skillshop.net.BuyMessage;
import java.util.List;
import net.minecraft.entity.player.InventoryPlayer;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;

class ForgeScreen extends Menu {
    private static final String[] USES = {"Best against one target", "Best against bosses", "Best against crowds"};

    ForgeScreen() {
        super(Page.FORGE);
    }

    @Override
    void content() {
        InventoryPlayer inventory = mc.thePlayer.inventory;
        for (int i = 0; i < Weapon.FORGED.length; i++) {
            Weapon weapon = Weapon.FORGED[i];
            boolean owned = inventory.hasItem(weapon.source()), rich = hud.data.coins >= Weapon.FORGE_PRICE;
            card(weapon, USES[i], Y + i * 62, weapon.source(), owned, new ItemStack(Items.gold_nugget), brief(Weapon.FORGE_PRICE) + " coins", rich);
        }
        int gems = Gem.count(inventory, Gem.BEST.item);
        card(Tool.allGems, "Breaks blocks instantly", Y + 186, Tool.secondBest(), inventory.hasItem((Item) Tool.secondBest()),
                new ItemStack(Gem.BEST.item), gems + " / " + Tool.GEMS_NEEDED + " " + Gem.BEST.title, gems >= Tool.GEMS_NEEDED);
        center("Rend decides how much of a strong monster's health one hit can take.", X + W / 2, Y + 252, MUTED);
    }

    private void card(Ware ware, String use, int y, Ware source, boolean owned, ItemStack price, String cost, boolean paid) {
        ItemStack stack = new ItemStack((Item) ware);
        box(X, y, W, 56, over(X, y, W, 56) ? HOVER : CARD);
        icon(stack, X + 12, y + 12, 2);
        text(stack.getDisplayName(), X + 56, y + 16, TEXT);
        text(use, X + 56, y + 30, MUTED);
        icon(new ItemStack((Item) source), X + 206, y + 8, 1);
        text(source.title(), X + 228, y + 12, owned ? OPEN : LOCKED);
        icon(price, X + 206, y + 30, 1);
        text(cost, X + 228, y + 34, paid ? OPEN : LOCKED);
        if (over(X, y, 200, 56)) {
            List<String> lines = ware.lore();
            lines.add(0, stack.getDisplayName());
            tip(lines);
        }
        if (button("Forge", X + W - 84, y + 16, 72, 24, AMBER, owned && paid)) {
            SkillShop.NET.sendToServer(new BuyMessage(ware));
        }
    }
}
