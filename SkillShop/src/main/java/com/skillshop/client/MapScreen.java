package com.skillshop.client;

import com.skillshop.SkillShop;
import com.skillshop.net.ActionMessage;
import com.skillshop.world.Zone;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import net.minecraft.client.gui.Gui;
import net.minecraft.client.gui.GuiScreen;
import net.minecraft.client.gui.ScaledResolution;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.MathHelper;
import net.minecraft.util.ResourceLocation;
import org.lwjgl.input.Mouse;
import org.lwjgl.opengl.GL11;

/** World map. Scroll to zoom, drag to pan, click a discovered area to travel. */
class MapScreen extends Menu {
    private static final ResourceLocation MAP = new ResourceLocation(SkillShop.MODID, "textures/gui/world_map.png");
    private static final int BLOCKS = 1536, MIDDLE_X = 200, MIDDLE_Z = 256, TEXTURE = BLOCKS / 2, SIZE = H, LIST_X = X + SIZE + 10, LIST_W = W - SIZE - 10, ROW = 14, VISIBLE = H / ROW;

    private final List<Zone> zones = new ArrayList<Zone>();
    private float zoom = 1, centerX, centerZ;
    private int pressX, pressY, lastX, lastY;
    private boolean dragged;
    private int scroll;

    MapScreen() {
        super(Page.MAP);
        for (Zone zone : Zone.ALL) {
            if (zone.warp() != null) {
                zones.add(zone);
            }
        }
    }

    private void clamp() {
        float limit = BLOCKS / 2F - BLOCKS / zoom / 2;
        centerX = MathHelper.clamp_float(centerX, -limit, limit);
        centerZ = MathHelper.clamp_float(centerZ, -limit, limit);
    }

    private int screenX(double x) {
        return X + SIZE / 2 + (int) Math.round((x - MIDDLE_X - centerX) * SIZE * zoom / BLOCKS);
    }

    private int screenY(double z) {
        return Y + SIZE / 2 + (int) Math.round((z - MIDDLE_Z - centerZ) * SIZE * zoom / BLOCKS);
    }

    private boolean known(Zone zone) {
        return (realm.data.zones & 1 << zone.ordinal()) != 0;
    }

    private Zone hovered() {
        if (over(LIST_X, Y, LIST_W, VISIBLE * ROW)) {
            return zones.get(scroll + (my - Y) / ROW);
        }
        for (Zone zone : zones) {
            if (over(X, Y, SIZE, SIZE) && Math.hypot(mx - screenX(zone.warp().getX()), my - screenY(zone.warp().getZ())) < 7) {
                return zone;
            }
        }
        return null;
    }

    @Override
    void content() {
        Shape.round(X, Y, SIZE, SIZE, 14, 0xFF2C3E5C, 0xFF4A6486);
        float span = TEXTURE / zoom, u = (TEXTURE + centerX - span) / 2, v = (TEXTURE + centerZ - span) / 2;
        mc.getTextureManager().bindTexture(MAP);
        GlStateManager.color(1, 1, 1, 1);
        GlStateManager.enableBlend();
        Shape.picture(X, Y, SIZE, 14, u / TEXTURE, v / TEXTURE, span / TEXTURE);

        float unit = unit();
        GL11.glEnable(GL11.GL_SCISSOR_TEST);
        GL11.glScissor((int) ((left + X) * unit), mc.displayHeight - (int) ((top + Y + SIZE) * unit), (int) (SIZE * unit), (int) (SIZE * unit));
        Zone hover = hovered();
        for (Zone zone : zones) {
            int x = screenX(zone.warp().getX()), y = screenY(zone.warp().getZ());
            Shape.round(x - 4, y - 4, 8, 8, 4, BACK);
            Shape.round(x - 3, y - 3, 6, 6, 3, known(zone) ? zone == hover ? 0xFFFFFFFF : ACCENT : 0xFF6A7288);
            if (zoom > 1.6F || zone == hover) {
                center(known(zone) ? zone.title : "???", x, y - 13, known(zone) ? 0xFFFFFF : MUTED);
            }
        }
        GlStateManager.pushMatrix();
        GlStateManager.translate(screenX(mc.thePlayer.posX), screenY(mc.thePlayer.posZ), 0);
        GlStateManager.rotate(mc.thePlayer.rotationYaw + 180, 0, 0, 1);
        for (int i = 0; i < 6; i++) {
            drawRect(-1 - i / 2, i - 5, 1 + i / 2, i - 4, 0xFFE0322F);
        }
        GlStateManager.popMatrix();
        GL11.glDisable(GL11.GL_SCISSOR_TEST);

        for (int i = 0; i < VISIBLE; i++) {
            Zone zone = zones.get(scroll + i);
            int y = Y + i * ROW;
            box(LIST_X, y, LIST_W - 6, ROW - 1, zone == hover ? HOVER : CARD);
            text(known(zone) ? zone.chat + zone.title : "Undiscovered", LIST_X + 8, y + 3, FAINT);
            if (known(zone)) {
                right(zone.level == 0 ? "Peaceful" : "Lv " + zone.level + "+", LIST_X + LIST_W - 14, y + 3, MUTED);
            }
        }
        int track = VISIBLE * ROW - 1, size = track * VISIBLE / zones.size();
        Shape.round(LIST_X + LIST_W - 3, Y, 3, track, 1, WELL);
        Shape.round(LIST_X + LIST_W - 3, Y + (track - size) * scroll / (zones.size() - VISIBLE), 3, size, 1, EDGE);
        if (hover != null) {
            tip(known(hover) ? Arrays.asList(hover.chat + hover.title, EnumChatFormatting.GRAY + hover.subtitle, EnumChatFormatting.YELLOW + "Click to travel")
                    : Arrays.asList(EnumChatFormatting.GRAY + "Undiscovered", EnumChatFormatting.DARK_GRAY + "Walk there once to unlock fast travel"));
        }
    }

    @Override
    public void handleMouseInput() throws IOException {
        super.handleMouseInput();
        int wheel = Mouse.getEventDWheel();
        if (wheel != 0 && over(LIST_X, Y, LIST_W, H)) {
            scroll = MathHelper.clamp_int(scroll - Integer.signum(wheel) * 3, 0, zones.size() - VISIBLE);
        } else if (wheel != 0) {
            zoom = MathHelper.clamp_float(zoom * (wheel > 0 ? 1.25F : 0.8F), 1, 6);
            clamp();
        }
    }

    @Override
    protected void mouseClicked(int mouseX, int mouseY, int button) throws IOException {
        super.mouseClicked(mouseX, mouseY, button);
        pressX = lastX = mouseX;
        pressY = lastY = mouseY;
        dragged = false;
    }

    @Override
    protected void mouseClickMove(int mouseX, int mouseY, int button, long held) {
        dragged |= Math.abs(mouseX - pressX) + Math.abs(mouseY - pressY) > 4;
        if (dragged) {
            centerX -= (mouseX - lastX) * BLOCKS / (SIZE * zoom);
            centerZ -= (mouseY - lastY) * BLOCKS / (SIZE * zoom);
            clamp();
        }
        lastX = mouseX;
        lastY = mouseY;
    }

    @Override
    protected void mouseReleased(int mouseX, int mouseY, int state) {
        Zone zone = dragged ? null : hovered();
        if (zone != null && known(zone)) {
            SkillShop.NET.sendToServer(new ActionMessage(ActionMessage.Action.TRAVEL, zone.ordinal()));
            mc.displayGuiScreen(null);
        }
    }
}
