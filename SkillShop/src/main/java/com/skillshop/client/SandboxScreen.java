package com.skillshop.client;

import com.skillshop.Armor;
import com.skillshop.ArmorPiece;
import com.skillshop.Gear;
import com.skillshop.Gem;
import com.skillshop.Skill;
import com.skillshop.SkillShop;
import com.skillshop.Ware;
import com.skillshop.net.ActionMessage;
import com.skillshop.net.ActionMessage.Action;
import com.skillshop.world.Mob;
import com.skillshop.world.Zone;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.client.gui.GuiTextField;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;
import org.lwjgl.input.Keyboard;
import org.lwjgl.input.Mouse;

class SandboxScreen extends Menu {
    private static final int CELL = 26, COLUMNS = 17, ROWS = 8, GRID_Y = Y + 56;
    private static final String[] TABS = {"Items", "Mobs", "Player", "World"};
    private static final String[] FILTERS = {"Weapons", "Tools", "Armor", "Vanilla"};
    private static final int[] COINS = {1000000, 100000000, 2000000000}, LEVELS = {1, 100, 250, 500, 1000}, TIMES = {0, 6000, 12000, 18000};
    private static final String[] TIME_NAMES = {"Sunrise", "Noon", "Sunset", "Midnight"}, WEATHER = {"Clear", "Rain", "Storm"};

    private static final List<List<ItemStack>> STOCK = new ArrayList<List<ItemStack>>();
    private static final int MOB_COLUMNS = 3, MOB_ROWS = 13;
    private static int tab, filter, scroll, mobRow;
    private static String query = "";

    private List<ItemStack> shown = new ArrayList<ItemStack>();
    private GuiTextField search;

    SandboxScreen() {
        super(Page.SANDBOX);
    }

    @Override
    public void initGui() {
        super.initGui();
        Keyboard.enableRepeatEvents(true);
        if (STOCK.isEmpty()) {
            fillStock();
        }
        search = new GuiTextField(0, fontRendererObj, X + 328, Y + 34, 128, 12);
        search.setEnableBackgroundDrawing(false);
        search.setText(query);
        search.setFocused(tab == 0);
        refresh();
    }

    @Override
    public void onGuiClosed() {
        Keyboard.enableRepeatEvents(false);
        query = "";
    }

    private static void fillStock() {
        for (int i = 0; i < FILTERS.length; i++) {
            STOCK.add(new ArrayList<ItemStack>());
        }
        for (Gear gear : Gear.ALL) {
            STOCK.get(gear.skill == Skill.COMBAT ? 0 : 1).add(gear.stack());
        }
        for (Ware ware : Ware.ALL) {
            STOCK.get(ware.base().skill == Skill.COMBAT ? 0 : 1).add(new ItemStack((Item) ware));
        }
        for (Gem gem : Gem.ALL) {
            STOCK.get(1).add(new ItemStack(gem.item));
            STOCK.get(1).add(new ItemStack(gem.item, 1, Gem.BEST_GRADE));
        }
        for (Armor set : Armor.ALL) {
            for (ArmorPiece piece : set.items) {
                STOCK.get(2).add(new ItemStack(piece));
            }
        }
        for (Item item : Item.itemRegistry) {
            if (item != null && item.getCreativeTab() != null && Item.itemRegistry.getNameForObject(item).getResourceDomain().equals("minecraft")) {
                item.getSubItems(item, CreativeTabs.tabAllSearch, STOCK.get(3));
            }
        }
    }

    private void refresh() {
        shown = new ArrayList<ItemStack>();
        // A search looks through everything, not only the open category.
        for (int i = 0; i < STOCK.size(); i++) {
            for (ItemStack stack : STOCK.get(i)) {
                if (query.isEmpty() ? i == filter : EnumChatFormatting.getTextWithoutFormattingCodes(stack.getDisplayName()).toLowerCase().contains(query.toLowerCase())) {
                    shown.add(stack);
                }
            }
        }
        scroll = Math.max(0, Math.min(scroll, maxScroll()));
    }

    private int maxScroll() {
        return Math.max(0, (shown.size() + COLUMNS - 1) / COLUMNS - ROWS);
    }

    private void act(String label, int x, int y, int w, int h, int color, Action action, int value) {
        if (button(label, X + x, Y + y, w, h, color, true)) {
            SkillShop.NET.sendToServer(new ActionMessage(action, value));
        }
    }

    private static String state(String label, boolean on) {
        return label + ": " + (on ? EnumChatFormatting.GREEN + "ON" : EnumChatFormatting.RED + "OFF");
    }

    @Override
    void content() {
        tab = choices(TABS, tab, X, Y, W);
        if (tab == 0) {
            items();
        } else if (tab == 1) {
            for (int i = mobRow * MOB_COLUMNS; i < Math.min(Mob.ALL.length, (mobRow + MOB_ROWS) * MOB_COLUMNS); i++) {
                Mob mob = Mob.ALL[i];
                act(mob.title.split(",")[0], i % MOB_COLUMNS * 149, 28 + (i / MOB_COLUMNS - mobRow) * 18, 143, 15, mob.isBoss() ? RED : SLATE, Action.SPAWN, i);
            }
            track(Y + 28, MOB_ROWS * 18 - 3, MOB_ROWS, mobRow, lastMobRow());
        } else if (tab == 2) {
            text("Abilities", X, Y + 32, MUTED);
            act(state("God mode", mc.thePlayer.capabilities.disableDamage), 0, 44, 225, 22, SLATE, Action.GOD, 0);
            act(state("Flight", mc.thePlayer.capabilities.allowFlying), 231, 44, 225, 22, SLATE, Action.FLY, 0);
            act("Heal", 0, 70, 148, 22, GREEN, Action.HEAL, 0);
            act("Creative / Survival", 154, 70, 148, 22, SLATE, Action.CREATIVE, 0);
            act("Unlimited mana", 308, 70, 148, 22, SLATE, Action.FREE_MANA, 0);
            text("Coins", X, Y + 104, MUTED);
            for (int i = 0; i < COINS.length; i++) {
                act("+" + brief(COINS[i]), i * 154, 116, 148, 22, AMBER, Action.COINS, COINS[i]);
            }
            text("Set every skill to", X, Y + 150, MUTED);
            for (int i = 0; i < LEVELS.length; i++) {
                act("Level " + LEVELS[i], i * 92, 162, 88, 22, BLUE, Action.LEVELS, LEVELS[i]);
            }
            text("Relics and quests", X, Y + 196, MUTED);
            act("+25 shards", 0, 208, 108, 22, VIOLET, Action.SHARDS, 25);
            act("+100k tokens", 116, 208, 108, 22, VIOLET, Action.TOKENS, 100000);
            act("All pets, level 100", 232, 208, 108, 22, VIOLET, Action.ALL_PETS, 0);
            act("Restart quests", 348, 208, 108, 22, RED, Action.RESTART_QUESTS, 0);
        } else {
            text("Time", X, Y + 32, MUTED);
            for (int i = 0; i < TIMES.length; i++) {
                act(TIME_NAMES[i], i * 92, 44, 88, 20, BLUE, Action.TIME, TIMES[i]);
            }
            act("Freeze", 368, 44, 88, 20, SLATE, Action.FREEZE_TIME, 0);
            text("Weather and mobs", X, Y + 74, MUTED);
            for (int i = 0; i < WEATHER.length; i++) {
                act(WEATHER[i], i * 70, 86, 66, 20, SLATE, Action.WEATHER, i);
            }
            act("Kill all mobs", 214, 86, 100, 20, RED, Action.KILL_MOBS, 0);
            act(state("Mob item drops", realm.data.drops), 318, 86, 138, 20, SLATE, Action.DROPS, 0);
            text("Travel to areas you have found", X, Y + 122, MUTED);
            act("Unlock all", 356, 116, 100, 20, GREEN, Action.ZONES, 0);
            int i = 0;
            for (Zone zone : Zone.ALL) {
                if (zone.warp() != null) {
                    act(zone.title, i % 4 * 115, 142 + i / 4 * 15, 111, 13, SLATE, Action.TRAVEL, zone.ordinal());
                    i++;
                }
            }
        }
    }

    private static int lastMobRow() {
        return (Mob.ALL.length + MOB_COLUMNS - 1) / MOB_COLUMNS - MOB_ROWS;
    }

    private void track(int y, int height, int rows, int row, int last) {
        int size = Math.max(16, height * rows / (last + rows));
        Shape.round(X + W - 6, y, 4, height, 2, WELL);
        Shape.round(X + W - 6, y + (height - size) * row / last, 4, size, 2, EDGE);
    }

    private void items() {
        int chosen = choices(FILTERS, query.isEmpty() ? filter : -1, X, Y + 28, 310);
        if (chosen >= 0 && (chosen != filter || !query.isEmpty())) {
            filter = chosen;
            scroll = 0;
            query = "";
            search.setText("");
            refresh();
        }
        Shape.round(X + 318, Y + 28, 138, 20, 10, WELL);
        search.drawTextBox();
        if (query.isEmpty()) {
            text("Search everything", X + 334, Y + 34, FAINT);
        }
        for (int i = 0; i < COLUMNS * ROWS; i++) {
            int index = scroll * COLUMNS + i, x = X + i % COLUMNS * CELL, y = GRID_Y + i / COLUMNS * CELL;
            boolean hover = over(x, y, CELL - 2, CELL - 2);
            box(x, y, CELL - 2, CELL - 2, hover ? HOVER : CARD);
            if (index >= shown.size()) {
                continue;
            }
            ItemStack stack = shown.get(index);
            Gear gear = Gear.of(stack);
            Ware ware = Ware.of(stack);
            int color = gear != null ? gear.rarity.color : ware != null ? ware.base().rarity.color : stack.getItem() instanceof ArmorPiece ? ((ArmorPiece) stack.getItem()).set.rarity.color : 0;
            if (color != 0) {
                stripe(x + 7, y + CELL - 5, CELL - 16, 2, color);
            }
            icon(stack, x + 4, y + 4, 1);
            if (hover) {
                List<String> lines = stack.getTooltip(mc.thePlayer, false);
                lines.add("");
                lines.add(EnumChatFormatting.YELLOW + "Click for one, shift-click for a stack");
                tip(lines);
            }
            if (pressed(x, y, CELL - 2, CELL - 2)) {
                ItemStack taken = stack.copy();
                taken.stackSize = isShiftKeyDown() ? taken.getMaxStackSize() : 1;
                SkillShop.NET.sendToServer(new ActionMessage(taken));
            }
        }
        if (maxScroll() > 0) {
            track(GRID_Y, ROWS * CELL - 2, ROWS, scroll, maxScroll());
        }
    }

    @Override
    protected void mouseClicked(int mouseX, int mouseY, int button) throws IOException {
        super.mouseClicked(mouseX, mouseY, button);
        if (tab == 0) {
            search.mouseClicked(mouseX - left, mouseY - top, button);
        }
    }

    @Override
    protected void keyTyped(char typed, int key) throws IOException {
        if (tab == 0 && search.textboxKeyTyped(typed, key)) {
            query = search.getText().trim();
            scroll = 0;
            refresh();
            return;
        }
        super.keyTyped(typed, key);
    }

    @Override
    public void handleMouseInput() throws IOException {
        super.handleMouseInput();
        int wheel = Mouse.getEventDWheel();
        if (tab == 1) {
            mobRow = Math.max(0, Math.min(lastMobRow(), mobRow - Integer.signum(wheel) * 2));
        } else if (wheel != 0 && tab == 0) {
            scroll = Math.max(0, Math.min(maxScroll(), scroll - Integer.signum(wheel)));
        }
    }
}
