package com.skillshop.client;

import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.client.renderer.Tessellator;
import net.minecraft.client.renderer.WorldRenderer;
import net.minecraft.client.renderer.vertex.DefaultVertexFormats;
import org.lwjgl.opengl.GL11;

/** Round shapes with a soft edge one screen pixel wide, so corners stay smooth at every scale. */
final class Shape {
    private static final int STEPS = 8;
    private static final double[] COS = new double[STEPS * 4 + 4], SIN = new double[STEPS * 4 + 4];

    /** One screen pixel in the units being drawn. */
    static float pixel = 1;

    static {
        for (int i = 0; i < COS.length; i++) {
            // Each corner has its own first and last point, so i / (STEPS + 1) is the corner.
            double angle = Math.PI / 2 * (i / (STEPS + 1) + i % (STEPS + 1) / (double) STEPS);
            COS[i] = Math.cos(angle);
            SIN[i] = Math.sin(angle);
        }
    }

    private Shape() {}

    private static void begin() {
        GlStateManager.enableBlend();
        GlStateManager.disableTexture2D();
        GlStateManager.disableAlpha();
        GlStateManager.disableCull();
        GlStateManager.tryBlendFuncSeparate(770, 771, 1, 0);
        GlStateManager.shadeModel(GL11.GL_SMOOTH);
    }

    private static void end() {
        GlStateManager.shadeModel(GL11.GL_FLAT);
        GlStateManager.enableCull();
        GlStateManager.enableAlpha();
        GlStateManager.enableTexture2D();
        GlStateManager.color(1, 1, 1, 1);
    }

    static void round(double x, double y, double w, double h, double r, int color) {
        round(x, y, w, h, r, color, color);
    }

    static void round(double x, double y, double w, double h, double r, int top, int bottom) {
        r = Math.min(r, Math.min(w, h) / 2);
        double soft = Math.min(pixel, r) / 2;
        begin();
        WorldRenderer out = Tessellator.getInstance().getWorldRenderer();
        out.begin(GL11.GL_TRIANGLE_FAN, DefaultVertexFormats.POSITION_COLOR);
        vertex(out, x + w / 2, y + h / 2, y, h, top, bottom, 1);
        for (int i = 0; i <= COS.length; i++) {
            corner(out, i % COS.length, x, y, w, h, r, r - soft, top, bottom, 1);
        }
        Tessellator.getInstance().draw();
        out.begin(GL11.GL_TRIANGLE_STRIP, DefaultVertexFormats.POSITION_COLOR);
        for (int i = 0; i <= COS.length; i++) {
            corner(out, i % COS.length, x, y, w, h, r, r - soft, top, bottom, 1);
            corner(out, i % COS.length, x, y, w, h, r, r + soft, top, bottom, 0);
        }
        Tessellator.getInstance().draw();
        end();
    }

    private static void corner(WorldRenderer out, int i, double x, double y, double w, double h, double r, double reach, int top, int bottom, float alpha) {
        int side = i / (STEPS + 1);
        double cx = side == 0 || side == 3 ? x + w - r : x + r, cy = side < 2 ? y + h - r : y + r;
        vertex(out, cx + COS[i] * reach, cy + SIN[i] * reach, y, h, top, bottom, alpha);
    }

    private static void vertex(WorldRenderer out, double x, double y, double from, double h, int top, int bottom, float alpha) {
        double part = Math.max(0, Math.min(1, (y - from) / h));
        out.pos(x, y, 0).color(mix(top, bottom, part, 16), mix(top, bottom, part, 8), mix(top, bottom, part, 0), (int) (mix(top, bottom, part, 24) * alpha)).endVertex();
    }

    private static int mix(int a, int b, double part, int shift) {
        return (int) Math.round((a >>> shift & 255) * (1 - part) + (b >>> shift & 255) * part);
    }

    /** Fills clockwise from the top. */
    static void ring(double cx, double cy, double r, double thick, float part, int back, int color) {
        begin();
        arc(cx, cy, r, thick, 1, back);
        if (part > 0) {
            arc(cx, cy, r, thick, Math.min(1, part), color);
        }
        end();
    }

    private static void arc(double cx, double cy, double r, double thick, float part, int color) {
        double soft = pixel / 2;
        double[] reach = {r + soft, r - soft, r - thick + soft, r - thick - soft};
        WorldRenderer out = Tessellator.getInstance().getWorldRenderer();
        int steps = Math.max(2, (int) (64 * part));
        for (int band = 0; band < 3; band++) {
            out.begin(GL11.GL_TRIANGLE_STRIP, DefaultVertexFormats.POSITION_COLOR);
            for (int i = 0; i <= steps; i++) {
                double angle = Math.PI * 2 * part * i / steps, dx = Math.sin(angle), dy = -Math.cos(angle);
                for (int edge = band; edge <= band + 1; edge++) {
                    vertex(out, cx + dx * reach[edge], cy + dy * reach[edge], 0, 1, color, color, edge == 0 || edge == 3 ? 0 : 1);
                }
            }
            Tessellator.getInstance().draw();
        }
    }

    /** Draws part of the bound texture, given in 0 to 1. */
    static void picture(double x, double y, double size, double r, double u, double v, double span) {
        GlStateManager.disableCull();
        WorldRenderer out = Tessellator.getInstance().getWorldRenderer();
        out.begin(GL11.GL_TRIANGLE_FAN, DefaultVertexFormats.POSITION_TEX);
        out.pos(x + size / 2, y + size / 2, 0).tex(u + span / 2, v + span / 2).endVertex();
        for (int n = 0; n <= COS.length; n++) {
            int i = n % COS.length, side = i / (STEPS + 1);
            double px = (side == 0 || side == 3 ? size - r : r) + COS[i] * r, py = (side < 2 ? size - r : r) + SIN[i] * r;
            out.pos(x + px, y + py, 0).tex(u + px / size * span, v + py / size * span).endVertex();
        }
        Tessellator.getInstance().draw();
        GlStateManager.enableCull();
    }
}
