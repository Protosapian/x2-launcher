package com.skillshop.client;

import com.skillshop.net.ActionMessage;
import com.skillshop.SkillShop;
import com.skillshop.world.MapWorldType;
import java.io.IOException;
import java.util.Arrays;
import java.util.EnumSet;
import java.util.List;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiScreen;
import net.minecraft.client.gui.ScaledResolution;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.client.renderer.RenderHelper;
import net.minecraft.init.Blocks;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.util.EnumChatFormatting;
import org.lwjgl.input.Keyboard;
import org.lwjgl.input.Mouse;

/**
 * Shared window for every page. It ignores the game's GUI scale and fills the screen at a whole pixel size, so pages always have the same room.
 * Pages draw and react in one pass: a widget returns true in the frame after it was clicked.
 */
abstract class Menu extends GuiScreen {
    /** The order is the page number merchants send. */
    enum Page {
        SKILLS("Skills", "Your levels and what the next one brings", Items.experience_bottle),
        SHOP("Shop", "Tools and swords for every skill", Items.iron_pickaxe),
        RELICS("Relics", "Endgame tools, bought with coins and shards", Items.nether_star),
        ARMOR("Armor", "Wear a full set for its bonus", Items.diamond_chestplate),
        STATS("Stats", "Everything that counts right now", Items.paper),
        SELL("Sell", "Click a stack to sell it", Items.gold_ingot),
        HOMES("Homes", "Save a place and come back any time", Items.bed),
        TRAINING("Training", "Trade coins for skill XP", Items.book),
        VAULTS("Vaults", "54 slots each, kept forever", Item.getItemFromBlock(Blocks.chest)),
        LOADOUTS("Loadouts", "Trade your whole inventory and armor with a saved set", Items.iron_chestplate),
        ARSENAL("Arsenal", "Bows, blades, hammers, drills and gadgets", Items.bow),
        MAP("Map", "Scroll to zoom, drag to move, click an area to travel", Items.map),
        PROFILES("Profiles", "Separate skills, coins, items and quests. The Home Isle is shared", Items.name_tag),
        SANDBOX("Sandbox", "Spawn, set or toggle anything", Items.command_block_minecart),
        GEAR("Sell gear", "A quarter of the shop price for armor, tools and weapons", Items.golden_chestplate),
        REFORGE("Reforge", "Each gem can be reforged up to 3 times to sell for more", Item.getItemFromBlock(Blocks.anvil)),
        MASTERY("Mastery", "Permanent upgrades for Dust and Pollen", Items.nether_star),
        CONTRACTS("Contracts", "Four jobs at a time, two for each trade", Items.writable_book),
        COLLECTIONS("Collections", "Everything you gathered, with a reward for each tier", Items.painting),
        PETS("Pets", "Companions that follow you, grow with you and lend a hand", Items.lead),
        TREASURY("Treasury", "Ranks and endless upgrades for the very rich", Item.getItemFromBlock(Blocks.gold_block)),
        FORGE("Forge", "The strongest weapons and the god drill", Item.getItemFromBlock(Blocks.anvil));

        final String title;
        final String text;
        final ItemStack icon;

        Page(String title, String text, Item icon) {
            this.title = title;
            this.text = text;
            this.icon = new ItemStack(icon);
        }
    }

    /** The first page of a group stands for it on the rail. */
    private static final Page[][] GROUPS = {{Page.SKILLS, Page.MASTERY, Page.CONTRACTS, Page.COLLECTIONS, Page.PETS, Page.STATS}, {Page.SHOP, Page.ARSENAL, Page.ARMOR, Page.RELICS, Page.TRAINING, Page.TREASURY, Page.FORGE},
        {Page.SELL, Page.GEAR, Page.REFORGE}, {Page.VAULTS, Page.LOADOUTS}, {Page.MAP, Page.HOMES}, {Page.PROFILES, Page.SANDBOX}};
    private static final String[] GROUP_NAMES = {"Skills", "Shop", "Sell", "Storage", "Travel", "More"};
    private static final EnumSet<Page> REALM_ONLY = EnumSet.of(Page.TREASURY, Page.MAP, Page.PROFILES, Page.MASTERY, Page.CONTRACTS, Page.COLLECTIONS);
    private static final int WIDTH = 540, HEIGHT = 332, RAIL = 52, PANEL_X = 60, PANEL_Y = 38, RAIL_Y = 48, RAIL_H = 45;
    /** Content area. */
    static final int X = 72, Y = 51, W = 456, H = 266;
    static final int GOLD = 0xFFC24D, LOCKED = 0xE06060, OPEN = 0x62D07A, GREEN = 0xFF2F8350, RED = 0xFF9A3B40, AMBER = 0xFF8A6420, VIOLET = 0xFF6A4596;
    static int BACK, SIDEBAR, CARD, HOVER, WELL, LINE, ACTIVE, EDGE, ACCENT, SLATE, BLUE, TEXT, MUTED, FAINT;
    private static Theme theme;

    static {
        wear(Theme.values()[SkillShop.config.get("client", "theme", 0, "Menu colors").getInt() % Theme.values().length]);
    }

    private static void wear(Theme next) {
        theme = next;
        BACK = next.back;
        SIDEBAR = next.side;
        CARD = next.card;
        HOVER = next.hover;
        WELL = next.well;
        LINE = next.line;
        ACTIVE = next.active;
        EDGE = next.edge;
        ACCENT = next.accent;
        SLATE = next.slate;
        BLUE = next.blue;
        TEXT = next.text;
        MUTED = next.muted;
        FAINT = next.faint;
    }

    static Hud hud;
    static RealmHud realm;

    final Page page;
    int left, top, mx, my;
    private boolean clicked;
    private List<String> tooltip;

    Menu(Page page) {
        this.page = page;
    }

    static void open(Page page) {
        Minecraft.getMinecraft().displayGuiScreen(page == Page.ARSENAL ? new ArsenalScreen() : page == Page.MAP ? new MapScreen() : page == Page.PROFILES ? new ProfileScreen()
                : page == Page.SANDBOX ? new SandboxScreen() : page == Page.REFORGE ? new ReforgeScreen()
                : page == Page.MASTERY || page == Page.CONTRACTS || page == Page.COLLECTIONS ? new FieldScreen(page) : page == Page.PETS ? new PetScreen() : page == Page.TREASURY ? new TreasuryScreen() : page == Page.FORGE ? new ForgeScreen() : new SkillScreen(page));
        if (page == Page.PROFILES) {
            SkillShop.NET.sendToServer(new ActionMessage(ActionMessage.Action.PROFILES, 0));
        }
    }

    abstract void content();

    @Override
    public void initGui() {
        float unit = unit();
        width = (int) Math.ceil(mc.displayWidth / unit);
        height = (int) Math.ceil(mc.displayHeight / unit);
        left = (width - WIDTH) / 2;
        top = (height - HEIGHT) / 2;
    }

    float unit() {
        float fit = Math.min(mc.displayWidth / (WIDTH + 8F), mc.displayHeight / (HEIGHT + 4F));
        return fit >= 2 ? (int) fit : fit;
    }

    @Override
    public boolean doesGuiPauseGame() {
        return false;
    }

    @Override
    public void drawScreen(int mouseX, int mouseY, float partialTicks) {
        float unit = unit(), scale = unit / new ScaledResolution(mc).getScaleFactor();
        mx = (int) (Mouse.getX() / unit) - left;
        my = (int) ((mc.displayHeight - Mouse.getY() - 1) / unit) - top;
        tooltip = null;
        Shape.pixel = 1 / unit;
        GlStateManager.pushMatrix();
        GlStateManager.scale(scale, scale, 1);
        drawGradientRect(0, 0, width, height, 0x90000000, 0xC0000000 | BACK & 0xFFFFFF);
        GlStateManager.pushMatrix();
        GlStateManager.translate(left, top, 0);
        Page next = rail();
        if (next == null) {
            next = tabs();
        }
        if (next != null) {
            GlStateManager.popMatrix();
            GlStateManager.popMatrix();
            clicked = false;
            open(next);
            return;
        }
        panel(PANEL_X, PANEL_Y, WIDTH - PANEL_X, HEIGHT - PANEL_Y, 20);
        content();
        GlStateManager.popMatrix();
        if (tooltip != null) {
            bubble(tooltip);
        }
        GlStateManager.popMatrix();
        clicked = false;
    }

    private static void panel(int x, int y, int w, int h, int r) {
        Shape.round(x - 2, y, w + 4, h + 4, r + 2, 0x30000000);
        Shape.round(x, y, w, h, r, EDGE, LINE);
        Shape.round(x + 1, y + 1, w - 2, h - 2, r - 1, SIDEBAR, BACK);
    }

    static boolean sandbox() {
        return realm.data.sandbox;
    }

    private boolean shown(Page other) {
        return (MapWorldType.is(mc.theWorld) || !REALM_ONLY.contains(other)) && (other != Page.SANDBOX || sandbox());
    }

    private Page rail() {
        panel(0, 0, RAIL, 30, 15);
        for (Theme choice : Theme.values()) {
            int x = 7 + choice.ordinal() * 10;
            boolean hover = over(x - 1, 9, 10, 12);
            Shape.round(x, 11, 8, 8, 4, choice == theme || hover ? TEXT | 0xFF000000 : LINE);
            Shape.round(x + 1, 12, 6, 6, 3, choice.accent);
            if (hover) {
                tip(Arrays.asList(choice.title, EnumChatFormatting.GRAY + "Click to use this theme"));
            }
            if (pressed(x - 1, 9, 10, 12)) {
                wear(choice);
                SkillShop.config.get("client", "theme", 0, "Menu colors").set(choice.ordinal());
                SkillShop.config.save();
            }
        }
        panel(0, PANEL_Y, RAIL, HEIGHT - PANEL_Y, RAIL / 2);
        for (int i = 0; i < GROUPS.length; i++) {
            int y = RAIL_Y + i * RAIL_H;
            boolean here = Arrays.asList(GROUPS[i]).contains(page), hover = over(4, y, RAIL - 8, RAIL_H);
            Page first = shown(GROUPS[i][0]) ? GROUPS[i][0] : GROUPS[i][1];
            if (here || hover) {
                Shape.round(RAIL / 2 - 14, y + 1, 28, 28, 14, here ? ACCENT : HOVER);
                Shape.round(RAIL / 2 - 13, y + 2, 26, 26, 13, here ? ACTIVE : HOVER);
            }
            icon(first.icon, RAIL / 2 - 8, y + 7, 1);
            center(GROUP_NAMES[i], RAIL / 2, y + 32, here ? ACCENT : hover ? TEXT : MUTED);
            if (pressed(4, y, RAIL - 8, RAIL_H) && !here) {
                return first;
            }
        }
        return null;
    }

    private Page tabs() {
        // Longer amounts would run into the tabs.
        String coins = hud.data.coins < 10000000 ? String.format("%,d", hud.data.coins) : brief(hud.data.coins);
        int pill = fontRendererObj.getStringWidth(coins) + 34;
        panel(WIDTH - pill, 0, pill, 30, 15);
        icon(new ItemStack(Items.gold_nugget), WIDTH - pill + 7, 6, 1);
        text(coins, WIDTH - pill + 25, 11, GOLD);
        if (over(WIDTH - pill, 0, pill, 30)) {
            tip(Arrays.asList(EnumChatFormatting.GOLD + String.format("%,d coins", hud.data.coins)));
        }
        int x = PANEL_X;
        for (Page[] group : GROUPS) {
            if (!Arrays.asList(group).contains(page)) {
                continue;
            }
            for (Page other : group) {
                if (!shown(other)) {
                    continue;
                }
                int w = fontRendererObj.getStringWidth(other.title) + 18;
                boolean hover = over(x, 4, w, 22);
                Shape.round(x, 4, w, 22, 11, other == page ? ACCENT : hover ? HOVER : 0xE0000000 | SIDEBAR & 0xFFFFFF);
                if (other == page) {
                    Shape.round(x + 1, 5, w - 2, 20, 10, ACTIVE);
                }
                center(other.title, x + w / 2, 11, other == page ? TEXT : hover ? TEXT : MUTED);
                if (hover && other != page) {
                    tip(Arrays.asList(EnumChatFormatting.GRAY + other.text));
                }
                if (pressed(x, 4, w, 22) && other != page) {
                    return other;
                }
                x += w + 4;
            }
        }
        return null;
    }

    private void bubble(List<String> lines) {
        int w = 0, h = lines.size() * 10 + (lines.size() > 1 ? 2 : 0);
        for (String line : lines) {
            w = Math.max(w, fontRendererObj.getStringWidth(line));
        }
        int x = mx + left + 12, y = Math.max(8, Math.min(my + top + (my < PANEL_Y ? 20 : -8), height - h - 8));
        x = x + w + 8 > width ? Math.max(8, mx + left - w - 14) : x;
        GlStateManager.disableDepth();
        Shape.round(x - 8, y - 7, w + 16, h + 13, 9, ACCENT, EDGE);
        Shape.round(x - 7, y - 6, w + 14, h + 11, 8, 0xFF000000 | WELL, 0xFF000000 | BACK);
        for (int i = 0; i < lines.size(); i++) {
            fontRendererObj.drawStringWithShadow(lines.get(i), x, y + i * 10 + (i > 0 ? 2 : 0), 0xFFFFFF);
        }
    }

    static void box(int x, int y, int w, int h, int color) {
        Shape.round(x, y, w, h, Math.min(9, Math.min(w, h) / 3F), color);
    }

    /** Thin marker with round ends. */
    static void stripe(int x, int y, int w, int h, int color) {
        Shape.round(x, y, w, h, h, color);
    }

    void text(String text, int x, int y, int color) {
        fontRendererObj.drawStringWithShadow(text, x, y, color);
    }

    void right(String text, int x, int y, int color) {
        fontRendererObj.drawStringWithShadow(text, x - fontRendererObj.getStringWidth(text), y, color);
    }

    void center(String text, int x, int y, int color) {
        fontRendererObj.drawStringWithShadow(text, x - fontRendererObj.getStringWidth(text) / 2, y, color);
    }

    void big(String text, int x, int y, float scale, int color) {
        GlStateManager.pushMatrix();
        GlStateManager.translate(x, y, 0);
        GlStateManager.scale(scale, scale, 1);
        fontRendererObj.drawStringWithShadow(text, 0, 0, color);
        GlStateManager.popMatrix();
    }

    void icon(ItemStack stack, int x, int y, float scale) {
        GlStateManager.pushMatrix();
        GlStateManager.translate(x, y, 0);
        GlStateManager.scale(scale, scale, 1);
        // The enchantment glint paints a full square unless depth testing holds it to the item.
        GlStateManager.enableDepth();
        RenderHelper.enableGUIStandardItemLighting();
        itemRender.renderItemAndEffectIntoGUI(stack, 0, 0);
        RenderHelper.disableStandardItemLighting();
        GlStateManager.disableLighting();
        GlStateManager.disableDepth();
        GlStateManager.popMatrix();
        GlStateManager.color(1, 1, 1, 1);
    }

    static void bar(int x, int y, int w, int h, float part, int color) {
        Shape.round(x, y, w, h, h, LINE);
        if (part > 0) {
            Shape.round(x, y, Math.max(h, w * Math.min(1, part)), h, h, color);
        }
    }

    boolean over(int x, int y, int w, int h) {
        return mx >= x && mx < x + w && my >= y && my < y + h;
    }

    /** True once per click inside the area. */
    boolean pressed(int x, int y, int w, int h) {
        if (!clicked || !over(x, y, w, h)) {
            return false;
        }
        clicked = false;
        click();
        return true;
    }

    private void click() {
        mc.thePlayer.playSound("random.click", 0.4F, 1);
    }

    boolean button(String label, int x, int y, int w, int h, int color, boolean enabled) {
        boolean hover = enabled && over(x, y, w, h);
        int face = !enabled ? WELL : hover ? lighter(color) : color;
        Shape.round(x, y, w, h, 12, enabled ? lighter(face) : face, face);
        center(fontRendererObj.trimStringToWidth(label, w - 4), x + w / 2, y + (h - 8) / 2, enabled ? 0xFFFFFF : FAINT);
        return enabled && pressed(x, y, w, h);
    }

    static int lighter(int color) {
        return 0xFF000000 | Math.min(255, (color >> 16 & 255) + 28) << 16 | Math.min(255, (color >> 8 & 255) + 28) << 8 | Math.min(255, (color & 255) + 28);
    }

    /** One row of equally wide choices across the page. Returns the chosen one. */
    int choices(String[] labels, int chosen, int x, int y, int w) {
        Shape.round(x, y, w, 20, 10, WELL);
        int result = chosen;
        for (int i = 0; i < labels.length; i++) {
            int from = x + w * i / labels.length, size = x + w * (i + 1) / labels.length - from;
            if (i == chosen) {
                Shape.round(from + 2, y + 2, size - 4, 16, 8, ACTIVE);
            }
            center(labels[i], from + size / 2, y + 6, i == chosen ? ACCENT : over(from, y, size, 20) ? TEXT : MUTED);
            if (pressed(from, y, size, 20)) {
                result = i;
            }
        }
        return result;
    }

    int pager(int page, int pages) {
        int y = Y + H - 18;
        center("Page " + (page + 1) + " of " + pages, X + W / 2, y + 5, MUTED);
        if (button("Previous", X, y, 80, 18, SLATE, page > 0)) {
            return page - 1;
        }
        return button("Next", X + W - 80, y, 80, 18, SLATE, page < pages - 1) ? page + 1 : page;
    }

    void tip(List<String> lines) {
        tooltip = lines;
    }

    static String brief(long value) {
        return value >= 1000000000000L ? String.format("%.1fT", value / 1.0E12).replace(".0T", "T") : value >= 1000000000 ? String.format("%.1fB", value / 1000000000.0).replace(".0B", "B") : value >= 1000000 ? String.format("%.1fM", value / 1000000.0).replace(".0M", "M")
                : value >= 10000 ? value / 1000 + "k" : String.format("%,d", value);
    }

    @Override
    protected void mouseClicked(int mouseX, int mouseY, int button) throws IOException {
        clicked = button == 0;
    }

    @Override
    protected void keyTyped(char typed, int key) throws IOException {
        if (key == Keyboard.KEY_E || key == Keyboard.KEY_K) {
            mc.displayGuiScreen(null);
            return;
        }
        super.keyTyped(typed, key);
    }
}
