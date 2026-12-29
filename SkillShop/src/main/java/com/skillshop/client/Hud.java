package com.skillshop.client;

import com.skillshop.Armor;
import com.skillshop.Gear;
import com.skillshop.Skill;
import com.skillshop.Weapon;
import com.skillshop.net.SyncMessage;
import com.skillshop.world.MapWorldType;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.FontRenderer;
import net.minecraft.client.gui.Gui;
import net.minecraft.client.gui.ScaledResolution;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.client.renderer.RenderHelper;
import net.minecraft.init.Items;
import net.minecraft.item.ItemStack;
import net.minecraftforge.client.GuiIngameForge;
import net.minecraftforge.client.event.RenderGameOverlayEvent;
import net.minecraftforge.fml.common.eventhandler.SubscribeEvent;
import net.minecraftforge.fml.common.network.FMLNetworkEvent;

public class Hud extends Gui {
    private static final long SHOW_MS = 3000;
    private static final ItemStack COIN = new ItemStack(Items.gold_nugget);

    SyncMessage data = new SyncMessage();
    private boolean synced;
    private Skill shown;
    private int gained;
    private long shownAt;
    private long coinChange;
    private long coinChangeAt;

    /** The next update belongs to another profile, so its numbers are not gains. */
    void forget() {
        synced = false;
        shown = null;
        coinChange = 0;
    }

    void onSync(SyncMessage next) {
        if (synced && next.coins != data.coins) {
            long now = Minecraft.getSystemTime();
            coinChange = now - coinChangeAt < SHOW_MS ? coinChange + next.coins - data.coins : next.coins - data.coins;
            coinChangeAt = now;
        }
        if (synced) {
            for (Skill skill : Skill.ALL) {
                int i = skill.ordinal();
                int delta = next.xp[i] - data.xp[i];
                for (int level = data.levels[i]; level < next.levels[i]; level++) {
                    delta += Skill.xpToNext(level);
                }
                if (delta > 0) {
                    long now = Minecraft.getSystemTime();
                    gained = skill == shown && now - shownAt < SHOW_MS ? gained + delta : delta;
                    shown = skill;
                    shownAt = now;
                }
            }
        }
        data = next;
        synced = true;
    }

    @SubscribeEvent
    public void onDisconnect(FMLNetworkEvent.ClientDisconnectionFromServerEvent event) {
        synced = false;
        shown = null;
    }

    // Vanilla stacks a row of hearts per 20 max health, which turns huge armor health into a wall of hearts.
    @SubscribeEvent
    public void onHealth(RenderGameOverlayEvent.Pre event) {
        Minecraft mc = Minecraft.getMinecraft();
        if (event.type == RenderGameOverlayEvent.ElementType.FOOD) {
            event.setCanceled(true);
            return;
        }
        if (event.type != RenderGameOverlayEvent.ElementType.HEALTH || mc.thePlayer.getMaxHealth() <= 20) {
            return;
        }
        event.setCanceled(true);
        mc.getTextureManager().bindTexture(icons);
        GlStateManager.enableBlend();
        int left = event.resolution.getScaledWidth() / 2 - 91, top = event.resolution.getScaledHeight() - GuiIngameForge.left_height;
        int halves = (int) Math.ceil(mc.thePlayer.getHealth() / mc.thePlayer.getMaxHealth() * 20);
        for (int i = 0; i < 10; i++) {
            drawTexturedModalRect(left + i * 8, top, 16, 0, 9, 9);
            if (halves > i * 2) {
                drawTexturedModalRect(left + i * 8, top, halves > i * 2 + 1 ? 52 : 61, 0, 9, 9);
            }
        }
        GuiIngameForge.left_height += 10;
        GlStateManager.disableBlend();
    }

    @SubscribeEvent
    public void onOverlay(RenderGameOverlayEvent.Post event) {
        Minecraft mc = Minecraft.getMinecraft();
        if (event.type != RenderGameOverlayEvent.ElementType.ALL) {
            return;
        }
        if (!MapWorldType.is(mc.theWorld)) {
            drawBalance(mc, event.resolution);
        }
        Gear held = Gear.of(mc.thePlayer.getHeldItem());
        if (!mc.thePlayer.capabilities.isCreativeMode && !mc.thePlayer.isSpectator()) {
            String health = Math.round(mc.thePlayer.getHealth()) + "/" + Math.round(mc.thePlayer.getMaxHealth()) + " Health";
            String defense = Armor.stats(mc.thePlayer).defense + " Defense";
            int right = event.resolution.getScaledWidth() / 2 - 98, bottom = event.resolution.getScaledHeight();
            mc.fontRendererObj.drawStringWithShadow(health, right - mc.fontRendererObj.getStringWidth(health), bottom - 20, 0xFF5555);
            mc.fontRendererObj.drawStringWithShadow(defense, right - mc.fontRendererObj.getStringWidth(defense), bottom - 10, 0x55FF55);
            GlStateManager.color(1, 1, 1, 1);
            GlStateManager.enableBlend();
        }
        if (data.mana < data.maxMana || held != null && held.ability() != null || Weapon.of(mc.thePlayer.getHeldItem()) != null) {
            int manaX = event.resolution.getScaledWidth() / 2 + 98, manaY = event.resolution.getScaledHeight() - 18;
            mc.fontRendererObj.drawStringWithShadow(data.mana + "/" + data.maxMana + " Mana", manaX, manaY, 0x55FFFF);
            Shape.pixel = 1F / event.resolution.getScaleFactor();
            Menu.bar(manaX, manaY + 10, 70, 4, data.mana / (float) Math.max(1, data.maxMana), 0xFF35C8E8);
            GlStateManager.color(1, 1, 1, 1);
            GlStateManager.enableBlend();
        }
        if (shown == null || mc.gameSettings.showDebugInfo
                || Minecraft.getSystemTime() - shownAt > SHOW_MS) {
            return;
        }
        FontRenderer font = mc.fontRendererObj;
        int level = data.levels[shown.ordinal()];
        String gain = String.format("+%,d", gained);
        int x = 6, y = 6, width = Math.max(130, 45 + font.getStringWidth(shown.title + " " + level + gain));
        Shape.pixel = 1F / event.resolution.getScaleFactor();
        Shape.round(x, y, width, 26, 13, shown.color);
        Shape.round(x + 1, y + 1, width - 2, 24, 12, 0xFF18181E, 0xFF101014);

        RenderHelper.enableGUIStandardItemLighting();
        mc.getRenderItem().renderItemAndEffectIntoGUI(new ItemStack(shown.icon), x + 5, y + 5);
        RenderHelper.disableStandardItemLighting();
        GlStateManager.disableLighting();

        font.drawStringWithShadow(shown.title + " " + level, x + 25, y + 5, 0xFFFFFF);
        font.drawStringWithShadow(gain, x + width - 11 - font.getStringWidth(gain), y + 5, shown.color);
        drawBar(shown, level, data.xp[shown.ordinal()], x + 25, y + 17, width - 36);
        GlStateManager.color(1, 1, 1, 1);
        GlStateManager.enableBlend();
    }

    private void drawBalance(Minecraft mc, ScaledResolution resolution) {
        // Stays clear of the scoreboard sidebar, which uses the middle of the same edge.
        boolean sidebar = mc.theWorld.getScoreboard().getObjectiveInDisplaySlot(1) != null;
        FontRenderer font = mc.fontRendererObj;
        String balance = String.format("%,d", data.coins);
        int width = font.getStringWidth(balance) + 22;
        int x = resolution.getScaledWidth() - width - 3, y = sidebar ? 3 : resolution.getScaledHeight() / 2 - 8;
        drawRect(x, y, x + width, y + 16, 0x90101014);
        drawRect(x + width - 2, y, x + width, y + 16, 0xFFFFB938);
        GlStateManager.pushMatrix();
        GlStateManager.translate(x + 2, y + 2, 0);
        GlStateManager.scale(0.75F, 0.75F, 1);
        RenderHelper.enableGUIStandardItemLighting();
        mc.getRenderItem().renderItemAndEffectIntoGUI(COIN, 0, 0);
        RenderHelper.disableStandardItemLighting();
        GlStateManager.popMatrix();
        GlStateManager.disableLighting();
        font.drawStringWithShadow(balance, x + 16, y + 4, 0xFFB938);
        if (coinChange != 0 && Minecraft.getSystemTime() - coinChangeAt < SHOW_MS) {
            String change = String.format("%+,d", coinChange);
            font.drawStringWithShadow(change, x + width - 4 - font.getStringWidth(change), y + 18, coinChange > 0 ? 0x55FF55 : 0xFF5555);
        }
        GlStateManager.color(1, 1, 1, 1);
        GlStateManager.enableBlend();
    }

    static void drawBar(Skill skill, int level, int xp, int x, int y, int width) {
        Menu.bar(x, y, width, 4, xp / (float) Skill.xpToNext(Math.max(1, level)), skill.color);
    }
}
