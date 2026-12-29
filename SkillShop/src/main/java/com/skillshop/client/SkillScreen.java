package com.skillshop.client;

import com.skillshop.Armor;
import com.skillshop.Gear;
import com.skillshop.Homes;
import com.skillshop.Relic;
import com.skillshop.SellPrices;
import com.skillshop.Skill;
import com.skillshop.SkillShop;
import com.skillshop.Storage;
import com.skillshop.Supply;
import com.skillshop.Weapon;
import com.skillshop.net.BuyMessage;
import com.skillshop.net.HomeMessage;
import com.skillshop.net.SellMessage;
import com.skillshop.net.StorageMessage;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import com.skillshop.world.Mastery;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;

class SkillScreen extends Menu {
    private static final int RELICS = 5, ARMORS = 9;
    private static final int[] SESSIONS = {1, 10, 100};
    private static int relicPage, armorPage, armorSkill, category;
    private static ItemStack[] stock;

    SkillScreen(Page page) {
        super(page);
        if (stock == null) {
            stock = new ItemStack[Gear.ALL.length];
            for (Gear gear : Gear.ALL) {
                stock[gear.ordinal()] = gear.stack();
            }
        }
    }

    private static int level(Skill skill) {
        return Math.max(1, hud.data.levels[skill.ordinal()]);
    }

    private static boolean canBuy(int price, Skill skill, int level, Relic relic, int shards) {
        return hud.data.coins >= price && level(skill) >= level && (relic == null || hud.data.shards[relic.ordinal()] >= shards);
    }

    @Override
    void content() {
        switch (page) {
            case SHOP:
                shop();
                break;
            case RELICS:
                relics();
                break;
            case ARMOR:
                armor();
                break;
            case STATS:
                stats();
                break;
            case SELL:
            case GEAR:
                sell();
                break;
            case HOMES:
                homes();
                break;
            case TRAINING:
                training();
                break;
            case VAULTS:
                for (int i = 0; i < Storage.VAULTS; i++) {
                    int x = X + i % 5 * 93, y = Y + i / 5 * 135;
                    box(x, y, 84, 127, over(x, y, 84, 127) ? HOVER : CARD);
                    icon(page.icon, x + 18, y + 24, 3);
                    center("Vault " + (i + 1), x + 42, y + 94, TEXT);
                    if (pressed(x, y, 84, 127)) {
                        SkillShop.NET.sendToServer(new StorageMessage(true, i + 1));
                    }
                }
                break;
            case LOADOUTS:
                for (int i = 0; i < Storage.LOADOUTS; i++) {
                    int y = Y + i * 54;
                    box(X, y, W, 48, CARD);
                    icon(page.icon, X + 10, y + 8, 2);
                    text("Loadout " + (i + 1), X + 54, y + 14, TEXT);
                    text("Swapping trades everything. Nothing is copied or lost.", X + 54, y + 27, MUTED);
                    if (button("Swap", X + W - 90, y + 12, 78, 24, GREEN, true)) {
                        SkillShop.NET.sendToServer(new StorageMessage(false, i + 1));
                    }
                }
                break;
            default:
                for (Skill skill : Skill.ALL) {
                    int i = skill.ordinal(), x = X + i % 2 * 234, y = Y + i / 2 * 91, level = level(skill), xp = hud.data.xp[i];
                    box(x, y, 222, 83, CARD);
                    Shape.round(x + 14, y + 13, 56, 56, 28, WELL);
                    Shape.ring(x + 42, y + 41, 31, 4, xp / (float) Skill.xpToNext(level), LINE, skill.color);
                    icon(new ItemStack(skill.icon), x + 26, y + 25, 2);
                    big(skill.title, x + 86, y + 11, 1.25F, TEXT);
                    text("Level " + level, x + 86, y + 26, skill.color);
                    text(String.format("%,d / %,d XP", xp, Skill.xpToNext(level)), x + 86, y + 39, MUTED);
                    text(skill.bonus(level), x + 86, y + 52, MUTED);
                    text(level >= Skill.MAX_LEVEL ? "Max level" : "Next: +" + brief(Skill.coinsForReaching(level + 1)) + " coins", x + 86, y + 65, GOLD);
                }
        }
    }

    private void shop() {
        String[] names = new String[Skill.ALL.length + 1];
        for (Skill skill : Skill.ALL) {
            names[skill.ordinal()] = skill.title;
        }
        names[Skill.ALL.length] = "Supplies";
        category = choices(names, category, X, Y, W);
        boolean supplies = category == Skill.ALL.length;
        for (int i = 0; i < (supplies ? Supply.ALL.length : Gear.PER_SKILL); i++) {
            Gear gear = supplies ? null : Gear.at(Skill.ALL[category], i);
            Supply supply = supplies ? Supply.ALL[i] : null;
            ItemStack stack = supplies ? supply.stack() : stock[gear.ordinal()];
            int x = X + i % 6 * 77, y = Y + 28 + i / 6 * 121, price = supplies ? supply.price : gear.price;
            boolean hover = over(x, y, 71, 115), leveled = supplies || level(gear.skill) >= gear.level;
            box(x, y, 71, 115, hover ? HOVER : CARD);
            stripe(x + 23, y + 46, 25, 2, supplies ? 0xFF8B93A7 : gear.rarity.color);
            icon(stack, x + 19, y + 11, 2);
            if (stack.stackSize > 1) {
                right("x" + stack.stackSize, x + 66, y + 36, TEXT);
            }
            List<String> lines = fontRendererObj.listFormattedStringToWidth(EnumChatFormatting.getTextWithoutFormattingCodes(stack.getDisplayName()), 70);
            for (int line = 0; line < Math.min(3, lines.size()); line++) {
                center(lines.get(line), x + 36, y + 52 + line * 10, leveled ? TEXT : MUTED);
            }
            center(price == 0 ? "Free" : brief(price), x + 36, y + 88, hud.data.coins >= price ? GOLD : LOCKED);
            if (!supplies) {
                center("Level " + gear.level, x + 36, y + 100, leveled ? OPEN : LOCKED);
            }
            if (hover) {
                tip(offer(stack, price, supplies ? Skill.MINING : gear.skill, supplies ? 1 : gear.level, null, 0));
            }
            if (pressed(x, y, 71, 115) && hud.data.coins >= price && leveled) {
                SkillShop.NET.sendToServer(supplies ? new BuyMessage(supply) : new BuyMessage(gear));
            }
        }
    }

    private List<String> offer(ItemStack stack, int price, Skill skill, int level, Relic relic, int shards) {
        List<String> lines = stack.getTooltip(mc.thePlayer, false);
        lines.add("");
        int owned = relic == null ? 0 : hud.data.shards[relic.ordinal()];
        long missing = price - hud.data.coins;
        if (level(skill) < level) {
            lines.add(EnumChatFormatting.RED + "Requires " + skill.title + " level " + level);
        }
        if (owned < shards) {
            lines.add(EnumChatFormatting.RED + "Requires " + shards + " " + relic.shard + " (you have " + owned + ")");
            lines.add(EnumChatFormatting.DARK_GRAY + "Rare drop from any skill at level " + relic.dropLevel + "+");
        }
        if (missing > 0) {
            lines.add(EnumChatFormatting.RED + String.format("Need %,d more coins", missing));
        }
        if (canBuy(price, skill, level, relic, shards)) {
            lines.add(EnumChatFormatting.YELLOW + String.format("Click to buy for %,d coins", price) + (relic == null ? "" : " + " + shards + " " + relic.shard));
        }
        return lines;
    }

    private void relics() {
        for (int row = 0; row < RELICS && relicPage * RELICS + row < Relic.ALL.length; row++) {
            Relic relic = Relic.ALL[relicPage * RELICS + row];
            Gear first = Gear.at(relic, 0);
            int y = Y + row * 49, shards = hud.data.shards[relic.ordinal()];
            box(X, y, W, 45, CARD);
            stripe(X + 10, y + 41, 90, 1, relic.color);
            text(relic.chat + relic.title, X + 10, y + 6, TEXT);
            text("Level " + first.level, X + 10, y + 19, level(first.skill) >= first.level ? OPEN : LOCKED);
            text(brief(first.price), X + 74, y + 19, hud.data.coins >= first.price ? GOLD : LOCKED);
            text(shards + " / " + first.shards + " " + relic.shortShard, X + 10, y + 31, shards >= first.shards ? OPEN : LOCKED);
            for (int slot = 0; slot < Gear.PER_RELIC; slot++) {
                Gear gear = Gear.at(relic, slot);
                int x = X + 128 + slot * 45;
                boolean hover = over(x, y + 2, 41, 41), buy = canBuy(gear.price, gear.skill, gear.level, relic, gear.shards);
                box(x, y + 2, 41, 41, buy ? relic.color : hover ? EDGE : LINE);
                box(x + 1, y + 3, 39, 39, hover ? HOVER : WELL);
                icon(stock[gear.ordinal()], x + 4, y + 6, 2);
                if (hover) {
                    tip(offer(stock[gear.ordinal()], gear.price, gear.skill, gear.level, relic, gear.shards));
                }
                if (pressed(x, y + 2, 41, 41) && buy) {
                    SkillShop.NET.sendToServer(new BuyMessage(gear));
                }
            }
            int amount = isShiftKeyDown() ? 10 : 1;
            if (button("Buy shard", X + 364, y + 3, 84, 18, GREEN, hud.data.coins >= (long) relic.shardPrice() * amount)) {
                SkillShop.NET.sendToServer(BuyMessage.shards(relic, false, amount));
            }
            if (button("Sell shard", X + 364, y + 24, 84, 18, AMBER, shards >= amount)) {
                SkillShop.NET.sendToServer(BuyMessage.shards(relic, true, amount));
            }
            if (over(X + 364, y + 3, 84, 39)) {
                tip(Arrays.asList(relic.chat + relic.shard, EnumChatFormatting.GREEN + String.format("Buy: %,d coins each", relic.shardPrice()),
                        EnumChatFormatting.GOLD + String.format("Sell: %,d coins each", relic.shardSellPrice()), EnumChatFormatting.DARK_GRAY + "Shift-click for 10"));
            }
        }
        relicPage = pager(relicPage, (Relic.ALL.length + RELICS - 1) / RELICS);
    }

    private void armor() {
        int chosen = choices(new String[] {"Combat", "Mining", "Farming"}, armorSkill, X, Y, W);
        armorPage = chosen == armorSkill ? armorPage : 0;
        armorSkill = chosen;
        Skill skill = new Skill[] {Skill.COMBAT, Skill.MINING, Skill.FARMING}[armorSkill];
        List<Armor> sets = new ArrayList<Armor>();
        for (Armor set : Armor.ALL) {
            if (set.skill == skill) {
                sets.add(set);
            }
        }
        for (int i = 0; i < ARMORS && armorPage * ARMORS + i < sets.size(); i++) {
            Armor set = sets.get(armorPage * ARMORS + i);
            boolean few = sets.size() <= 6;
            int x = X + (few ? i % 2 * 232 : i % 3 * 155), y = Y + 28 + (few ? i / 2 * 80 : i / 3 * 70), w = few ? 224 : 146;
            box(x, y, w, few ? 74 : 62, CARD);
            if (few) {
                text(set.bonus, x + 146, y + 21, GOLD);
                int row = 0;
                for (String line : fontRendererObj.listFormattedStringToWidth(set.bonusText, 76)) {
                    if (row < 4) {
                        text(line, x + 146, y + 32 + row++ * 10, MUTED);
                    }
                }
            }
            text(set.rarity.chat + set.title, x + 7, y + 6, TEXT);
            right("Lv " + set.level, x + w - 7, y + 6, level(set.skill) >= set.level ? OPEN : LOCKED);
            for (int piece = 0; piece < 4; piece++) {
                int slot = x + 7 + piece * 34;
                ItemStack stack = new ItemStack(set.items[piece]);
                boolean hover = over(slot, y + 20, 30, 32), buy = canBuy(set.price(piece), set.skill, set.level, set.relic, set.shards(piece));
                box(slot, y + 20, 30, 32, buy ? set.rarity.color : hover ? EDGE : LINE);
                box(slot + 1, y + 21, 28, 30, hover ? HOVER : WELL);
                icon(stack, slot + 7, y + 28, 1);
                if (hover) {
                    tip(offer(stack, set.price(piece), set.skill, set.level, set.relic, set.shards(piece)));
                }
                if (pressed(slot, y + 20, 30, 32) && buy) {
                    SkillShop.NET.sendToServer(new BuyMessage(set, piece));
                }
            }
        }
        if (sets.size() > ARMORS) {
            armorPage = pager(armorPage, (sets.size() + ARMORS - 1) / ARMORS);
        }
    }

    private void sell() {
        boolean gear = page == Page.GEAR;
        ItemStack[] items = mc.thePlayer.inventory.mainInventory;
        int all = 0;
        for (int i = 0; i < items.length; i++) {
            // Slots 0-8 are the hotbar, shown last like in the inventory.
            int x = X + 14 + i % 9 * 48, y = Y + (i < 9 ? 3 * 48 + 8 : (i / 9 - 1) * 48), worth = gear ? SellPrices.gear(items[i]) : SellPrices.total(items[i]);
            boolean hover = over(x, y, 44, 44), loot = SellPrices.loot(items[i]);
            all += gear && loot ? worth : 0;
            box(x, y, 44, 44, worth > 0 ? hover ? ACCENT : EDGE : WELL);
            box(x + 1, y + 1, 42, 42, hover ? HOVER : CARD);
            if (items[i] == null) {
                continue;
            }
            icon(items[i], x + 6, y + 5, 2);
            if (items[i].stackSize > 1) {
                right(String.valueOf(items[i].stackSize), x + 41, y + 34, TEXT);
            }
            if (worth == 0) {
                box(x + 1, y + 1, 42, 42, 0xA0000000 | SIDEBAR & 0xFFFFFF);
            }
            if (hover) {
                tip(worth == 0 ? Arrays.asList(items[i].getDisplayName(), EnumChatFormatting.GRAY + (gear ? "Not gear. Use the Sell page" : "Gear sells on the Sell gear page"))
                        : gear && !loot ? Arrays.asList(items[i].getDisplayName(), EnumChatFormatting.GOLD + String.format("Sells for %,d coins", worth), EnumChatFormatting.YELLOW + "Shift-click to sell")
                        : Arrays.asList(items[i].getDisplayName(), EnumChatFormatting.GOLD + String.format("Sells for %,d coins", worth)));
            }
            if (worth > 0 && (!gear || loot || isShiftKeyDown()) && pressed(x, y, 44, 44)) {
                SkillShop.NET.sendToServer(new SellMessage(gear ? SellMessage.GEAR + i : i));
            }
        }
        int total = gear ? all : SellPrices.total(items);
        String label = total == 0 ? gear ? "No monster gear to sell" : "Nothing to sell" : String.format(gear ? "Sell all monster gear for %,d coins" : "Sell everything for %,d coins", total);
        if (button(label, X + 14, Y + 218, 428, 30, GREEN, total > 0)) {
            SkillShop.NET.sendToServer(new SellMessage(gear ? SellMessage.LOOT : SellMessage.ALL));
        }
    }

    private void homes() {
        for (int slot = 0; slot < Homes.COUNT; slot++) {
            int[] home = hud.data.homes[slot];
            boolean set = home[0] == 1;
            int y = Y + slot * 54;
            box(X, y, W, 48, CARD);
            icon(page.icon, X + 10, y + 8, 2);
            text("Home " + (slot + 1), X + 54, y + 14, set ? TEXT : MUTED);
            String world = home[4] == 0 ? "" : home[4] == -1 ? "Nether " : home[4] == 1 ? "End " : "Dimension " + home[4] + " ";
            text(set ? world + home[1] + ", " + home[2] + ", " + home[3] : "Not set", X + 54, y + 27, MUTED);
            if (button("Teleport", X + 210, y + 12, 76, 24, GREEN, set)) {
                SkillShop.NET.sendToServer(new HomeMessage(HomeMessage.Action.TELEPORT, slot));
                mc.displayGuiScreen(null);
            }
            if (button(set ? "Move here" : "Set here", X + 292, y + 12, 76, 24, BLUE, true) && (!set || isShiftKeyDown())) {
                SkillShop.NET.sendToServer(new HomeMessage(HomeMessage.Action.SET, slot));
            }
            if (button("Delete", X + 374, y + 12, 70, 24, RED, set) && isShiftKeyDown()) {
                SkillShop.NET.sendToServer(new HomeMessage(HomeMessage.Action.values()[2], slot));
            }
            if (set && over(X + 292, y + 12, 152, 24)) {
                tip(Arrays.asList(EnumChatFormatting.GRAY + "Shift-click, so you can't lose a home by accident"));
            }
        }
    }

    private void training() {
        for (Skill skill : Skill.ALL) {
            int y = Y + skill.ordinal() * 45;
            box(X, y, W, 40, CARD);
            icon(new ItemStack(skill.icon), X + 6, y + 4, 2);
            text(skill.title, X + 46, y + 9, TEXT);
            right("Level " + level(skill), X + 186, y + 9, skill.color);
            bar(X + 46, y + 24, 140, 6, hud.data.xp[skill.ordinal()] / (float) Skill.xpToNext(level(skill)), skill.color);
            for (int i = 0; i < SESSIONS.length; i++) {
                int x = X + 200 + i * 84, cost = SESSIONS[i] * BuyMessage.TRAINING_PRICE;
                boolean enough = hud.data.coins >= cost;
                box(x, y + 5, 78, 30, !enough ? WELL : over(x, y + 5, 78, 30) ? lighter(SLATE) : SLATE);
                center("+" + brief(SESSIONS[i] * BuyMessage.TRAINING_XP) + " XP", x + 39, y + 10, enough ? OPEN : FAINT);
                center(brief(cost) + " coins", x + 39, y + 22, enough ? GOLD : FAINT);
                if (pressed(x, y + 5, 78, 30) && enough) {
                    SkillShop.NET.sendToServer(BuyMessage.training(skill, SESSIONS[i]));
                }
            }
        }
    }

    private void stats() {
        Armor.Stats armor = Armor.stats(mc.thePlayer);
        Weapon arm = Weapon.of(mc.thePlayer.getHeldItem());
        Gear gear = arm != null ? arm.sword : Gear.of(mc.thePlayer.getHeldItem());
        boolean weapon = gear != null && gear.skill == Skill.COMBAT;
        Armor set = Armor.fullSet(mc.thePlayer);
        for (int i = 0; i < 3; i++) {
            box(X + i * 155, Y, 146, H, CARD);
        }
        text("Combat", X + 8, Y + 8, Skill.COMBAT.color);
        stat(0, 1, "Health", Math.round(mc.thePlayer.getHealth()) + "/" + Math.round(mc.thePlayer.getMaxHealth()), 0xFF6B6B);
        stat(0, 2, "Defense", String.format("%,d", armor.defense), OPEN);
        stat(0, 3, "Damage taken", "-" + (100 - 10000 / (100 + armor.defense)) + "%", OPEN);
        stat(0, 4, "Strength", String.format("+%,d%%", armor.strength + (weapon ? gear.strength : 0)), 0xFF6B6B);
        stat(0, 5, "Mob damage", "+" + level(Skill.COMBAT) * 2 + "%", 0xFF6B6B);
        stat(0, 6, "Crit chance", (arm != null ? arm.critChance : weapon ? gear.critChance : 0) + "%", 0x8C9CFF);
        stat(0, 7, "Crit damage", String.format("+%,d%%", weapon ? gear.critDamage : 0), 0x8C9CFF);
        stat(0, 8, "Mana", hud.data.mana + "/" + hud.data.maxMana, 0x5FE0F0);
        stat(0, 9, "All skill XP", "+" + armor.wisdom + "%", 0x5FC8C8);
        stat(0, 10, "Mining speed", "+" + (armor.miningSpeed + (int) Mastery.SWIFT_HANDS.value(mc.thePlayer)) + "%", Skill.MINING.color);
        text("Full set bonus", X + 8, Y + 180, GOLD);
        int row = 0;
        for (String line : fontRendererObj.listFormattedStringToWidth(set == null ? "Wear all four pieces of one armor set." : set.bonus + ": " + set.bonusText, 130)) {
            text(line, X + 8, Y + 194 + row++ * 11, MUTED);
        }
        text("Lifetime", X + 163, Y + 8, GOLD);
        int levels = 0;
        for (Skill skill : Skill.ALL) {
            levels += level(skill);
            stat(1, 1 + skill.ordinal(), skill.actionName(), String.format("%,d", hud.data.actions[skill.ordinal()]), TEXT);
        }
        stat(1, 8, "Coins earned", brief(hud.data.coinsEarned), GOLD);
        stat(1, 9, "Shards found", String.valueOf(hud.data.shardsFound), 0xE88CF0);
        stat(1, 10, "Total level", levels + "/" + Skill.MAX_LEVEL * Skill.ALL.length, TEXT);
        text("Relic shards", X + 318, Y + 8, 0xB49CFF);
        for (Relic relic : Relic.ALL) {
            text(relic.shard, X + 318, Y + 23 + relic.ordinal() * 11, MUTED);
            right(String.valueOf(hud.data.shards[relic.ordinal()]), X + 448, Y + 23 + relic.ordinal() * 11, relic.color);
        }
    }

    private void stat(int column, int row, String name, String value, int color) {
        text(name, X + column * 155 + 8, Y + 9 + row * 15, MUTED);
        right(value, X + column * 155 + 138, Y + 9 + row * 15, color);
    }
}
