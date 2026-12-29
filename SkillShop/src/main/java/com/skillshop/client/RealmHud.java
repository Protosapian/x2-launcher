package com.skillshop.client;

import com.skillshop.Gem;
import com.skillshop.net.HitMessage;
import com.skillshop.net.RealmMessage;
import com.skillshop.world.MapWorldType;
import com.skillshop.world.Mining;
import com.skillshop.world.NpcEntity;
import com.skillshop.world.Job;
import com.skillshop.world.Quest;
import com.skillshop.world.Zone;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import net.minecraft.client.Minecraft;
import net.minecraft.util.BlockPos;
import net.minecraft.util.MovingObjectPosition;
import net.minecraft.util.Vec3;
import net.minecraft.client.gui.FontRenderer;
import net.minecraft.client.gui.Gui;
import net.minecraft.client.gui.GuiButton;
import net.minecraft.client.gui.GuiMainMenu;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.entity.Entity;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.boss.BossStatus;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.world.WorldSettings;
import net.minecraftforge.client.event.GuiScreenEvent;
import net.minecraftforge.client.event.MouseEvent;
import net.minecraftforge.client.event.RenderGameOverlayEvent;
import net.minecraftforge.client.event.RenderLivingEvent;
import net.minecraftforge.client.event.RenderWorldLastEvent;
import net.minecraftforge.fml.common.eventhandler.EventPriority;
import net.minecraftforge.fml.common.eventhandler.SubscribeEvent;
import net.minecraftforge.fml.common.gameevent.TickEvent;

public class RealmHud extends Gui {
    static final String SAVE = "Skill Shop Realm";
    private static final String BOSS_MARK = "\u2620";
    private static final int WIDTH = 124, PLAY_BUTTON = 71809;
    private static final long HIT_MS = 900;
    private static final float BOSS_SCALE = 1.7F, TAG_RANGE = 28;

    private static final class Hit {
        HitMessage at;
        long born;
        double drift;
    }

    RealmMessage data = new RealmMessage();
    private final Hud hud;
    private final List<Hit> hits = new ArrayList<Hit>();
    private Zone zone = Zone.SKY;

    RealmHud(Hud hud) {
        this.hud = hud;
    }

    void addHit(HitMessage message) {
        Hit hit = new Hit();
        hit.at = message;
        hit.born = Minecraft.getSystemTime();
        hit.drift = Math.random() - 0.5;
        hits.add(hit);
        if (hits.size() > 40) {
            hits.remove(0);
        }
    }

    @SubscribeEvent
    public void onMenu(GuiScreenEvent.InitGuiEvent.Post event) {
        if (event.gui instanceof GuiMainMenu) {
            event.buttonList.add(new GuiButton(PLAY_BUTTON, event.gui.width / 2 - 100, event.gui.height / 4 + 24, 200, 20, EnumChatFormatting.GOLD + "Play Skill Shop Realm"));
        }
    }

    @SubscribeEvent
    public void onMenuClick(GuiScreenEvent.ActionPerformedEvent.Post event) {
        if (event.gui instanceof GuiMainMenu && event.button.id == PLAY_BUTTON) {
            event.gui.mc.launchIntegratedServer(SAVE, SAVE, new WorldSettings(0, WorldSettings.GameType.SURVIVAL, false, false, MapWorldType.instance).enableCommands());
        }
    }

    @SubscribeEvent
    public void onTick(TickEvent.ClientTickEvent event) {
        Minecraft mc = Minecraft.getMinecraft();
        if (event.phase != TickEvent.Phase.END || mc.thePlayer == null || mc.thePlayer.ticksExisted % 5 != 0) {
            return;
        }
        if (!MapWorldType.is(mc.theWorld)) {
            zone = Zone.SKY;
            return;
        }
        Zone now = Zone.at(mc.thePlayer.getPosition());
        if (now != zone && now != Zone.SKY) {
            zone = now;
            mc.ingameGUI.displayTitle(null, null, 8, 45, 12);
            mc.ingameGUI.displayTitle(null, EnumChatFormatting.GRAY + now.subtitle, -1, -1, -1);
            mc.ingameGUI.displayTitle(now.chat + "" + EnumChatFormatting.BOLD + now.title, null, -1, -1, -1);
        }
        EntityLivingBase boss = null;
        for (Entity entity : mc.theWorld.loadedEntityList) {
            if (isBoss(entity) && entity.isEntityAlive() && mc.thePlayer.getDistanceSqToEntity(entity) < 40 * 40
                    && (boss == null || mc.thePlayer.getDistanceSqToEntity(entity) < mc.thePlayer.getDistanceSqToEntity(boss))) {
                boss = (EntityLivingBase) entity;
            }
        }
        if (boss != null) {
            BossStatus.healthScale = boss.getHealth() / boss.getMaxHealth();
            BossStatus.statusBarTime = 20;
            BossStatus.bossName = boss.getCustomNameTag();
            BossStatus.hasColorModifier = false;
        }
    }

    private static boolean isBoss(Entity entity) {
        return entity instanceof EntityLivingBase && entity.hasCustomName() && entity.getCustomNameTag().contains(BOSS_MARK);
    }

    @SubscribeEvent
    public void onOverlay(RenderGameOverlayEvent.Post event) {
        Minecraft mc = Minecraft.getMinecraft();
        if (event.type != RenderGameOverlayEvent.ElementType.ALL || !MapWorldType.is(mc.theWorld) || mc.gameSettings.showDebugInfo) {
            return;
        }
        FontRenderer font = mc.fontRendererObj;
        BlockPos aimed = mc.objectMouseOver == null || mc.objectMouseOver.typeOfHit != MovingObjectPosition.MovingObjectType.BLOCK ? null : mc.objectMouseOver.getBlockPos();
        Gem gem = aimed == null || zone == Zone.HOME ? null : Gem.of(mc.theWorld.getBlockState(aimed));
        if (gem != null) {
            boolean cuts = Mining.canCut(mc.thePlayer.getHeldItem(), gem);
            int middle = event.resolution.getScaledWidth() / 2, under = event.resolution.getScaledHeight() / 2 + 14;
            drawCenteredString(font, gem.chat + "" + EnumChatFormatting.BOLD + gem.title, middle, under, 0xFFFFFF);
            drawCenteredString(font, cuts ? EnumChatFormatting.GOLD + String.format("%,d coins", (int) gem.price) : EnumChatFormatting.RED + "Needs the " + gem.drill() + (gem == Gem.PROTO_CRYSTAL ? "" : " or better"), middle, under + 11, 0xFFFFFF);
        }
        List<String> lines = new ArrayList<String>();
        long time = mc.theWorld.getWorldTime() + 6000;
        int hour = (int) (time / 1000 % 24), minute = (int) (time % 1000 * 60 / 1000) / 10 * 10;
        lines.add(EnumChatFormatting.WHITE + "Day " + (time / 24000 + 1) + EnumChatFormatting.GRAY + String.format("  %d:%02d%s", (hour + 11) % 12 + 1, minute, hour < 12 ? "am" : "pm"));
        lines.add(EnumChatFormatting.GRAY + "\u23E3 " + zone.chat + zone.title);
        lines.add("");
        lines.add(EnumChatFormatting.WHITE + "Purse: " + EnumChatFormatting.GOLD + String.format("%,d", hud.data.coins));
        lines.add("");
        if (data.quest < Quest.ALL.length) {
            Quest quest = Quest.ALL[data.quest];
            lines.add(EnumChatFormatting.WHITE + "Objective");
            for (Object line : font.listFormattedStringToWidth(quest.text, WIDTH - 12)) {
                lines.add(EnumChatFormatting.YELLOW + (String) line);
            }
            if (quest.goal > 1) {
                lines.add(EnumChatFormatting.GRAY + "(" + EnumChatFormatting.GREEN + data.progress + EnumChatFormatting.GRAY + "/" + EnumChatFormatting.GREEN + quest.goal + EnumChatFormatting.GRAY + ")");
            }
        } else {
            lines.add(EnumChatFormatting.LIGHT_PURPLE + "All quests done");
        }
        Job job = Job.ALL[data.job];
        lines.add("");
        lines.add(EnumChatFormatting.WHITE + "Side job");
        for (Object line : font.listFormattedStringToWidth(job.text, WIDTH - 12)) {
            lines.add(EnumChatFormatting.AQUA + (String) line);
        }
        lines.add(EnumChatFormatting.GRAY + "(" + EnumChatFormatting.GREEN + data.jobProgress + EnumChatFormatting.GRAY + "/" + EnumChatFormatting.GREEN + job.goal + EnumChatFormatting.GRAY + ")");
        int height = 20 + lines.size() * 10;
        int x = event.resolution.getScaledWidth() - WIDTH - 4, y = event.resolution.getScaledHeight() / 2 - height / 2;
        Shape.pixel = 1F / event.resolution.getScaleFactor();
        Shape.round(x, y - 3, WIDTH, height + 6, 10, 0xA0101014, 0x70101014);
        Shape.round(x + 22, y - 1, WIDTH - 44, 16, 8, 0xFF000000 | Menu.ACTIVE);
        String title = EnumChatFormatting.BOLD + "SKILL SHOP";
        font.drawStringWithShadow(title, x + (WIDTH - font.getStringWidth(title)) / 2, y + 3, Menu.ACCENT);
        for (int i = 0; i < lines.size(); i++) {
            font.drawStringWithShadow(lines.get(i), x + 6, y + 19 + i * 10, 0xFFFFFF);
        }
        GlStateManager.color(1, 1, 1, 1);
        GlStateManager.enableBlend();
    }

    @SubscribeEvent
    public void onWorldRender(RenderWorldLastEvent event) {
        if (hits.isEmpty()) {
            return;
        }
        Minecraft mc = Minecraft.getMinecraft();
        long now = Minecraft.getSystemTime();
        GlStateManager.disableLighting();
        GlStateManager.disableDepth();
        GlStateManager.enableBlend();
        GlStateManager.tryBlendFuncSeparate(770, 771, 1, 0);
        for (Iterator<Hit> it = hits.iterator(); it.hasNext();) {
            Hit hit = it.next();
            float age = (now - hit.born) / (float) HIT_MS;
            if (age >= 1) {
                it.remove();
                continue;
            }
            String text = format(hit.at.damage);
            GlStateManager.pushMatrix();
            GlStateManager.translate(hit.at.x + hit.drift - mc.getRenderManager().viewerPosX, hit.at.y + 0.3 + age * 0.9 - mc.getRenderManager().viewerPosY,
                    hit.at.z + hit.drift * 0.6 - mc.getRenderManager().viewerPosZ);
            GlStateManager.rotate(-mc.getRenderManager().playerViewY, 0, 1, 0);
            GlStateManager.rotate(mc.getRenderManager().playerViewX, 1, 0, 0);
            double away = mc.getRenderManager().livingPlayer.getDistance(hit.at.x, hit.at.y, hit.at.z);
            float scale = 0.032F * (float) Math.max(0.35, Math.min(1, away / 5)) * (age < 0.12F ? 0.6F + age * 5 : 1.2F - age * 0.35F);
            GlStateManager.scale(-scale, -scale, scale);
            int alpha = Math.max(8, (int) (255 * Math.min(1, (1 - age) * 2)));
            mc.fontRendererObj.drawStringWithShadow(text, -mc.fontRendererObj.getStringWidth(text) / 2F, 0, alpha << 24 | (hit.at.damage >= 1000 ? 0xFFB938 : 0xFFFFFF));
            GlStateManager.popMatrix();
        }
        GlStateManager.enableDepth();
        GlStateManager.color(1, 1, 1, 1);
    }

    private static String format(float damage) {
        return damage >= 1000000000 ? String.format("%.1fB", damage / 1000000000) : damage >= 1000000 ? String.format("%.1fM", damage / 1000000) : String.format("%,d", Math.max(1, Math.round(damage)));
    }

    @SubscribeEvent(priority = EventPriority.LOWEST)
    public void onRenderBoss(RenderLivingEvent.Pre<?> event) {
        if (isBoss(event.entity)) {
            GlStateManager.pushMatrix();
            GlStateManager.translate(event.x, event.y, event.z);
            GlStateManager.scale(BOSS_SCALE, BOSS_SCALE, BOSS_SCALE);
            GlStateManager.translate(-event.x, -event.y, -event.z);
        }
    }

    @SubscribeEvent
    public void onRenderedBoss(RenderLivingEvent.Post<?> event) {
        if (isBoss(event.entity)) {
            GlStateManager.popMatrix();
        }
    }

    /** Vanilla 1.8.9 only draws a creature's name while the crosshair is on it. */
    @SubscribeEvent
    public void onRenderName(RenderLivingEvent.Specials.Pre<?> event) {
        Minecraft mc = Minecraft.getMinecraft();
        if (!MapWorldType.is(mc.theWorld) || !event.entity.hasCustomName() || !event.entity.getAlwaysRenderNameTag() || event.entity.getHealth() <= 0) {
            return;
        }
        event.setCanceled(true);
        double distance = event.entity.getDistanceSqToEntity(mc.getRenderManager().livingPlayer);
        if (distance > TAG_RANGE * TAG_RANGE || mc.gameSettings.hideGUI) {
            return;
        }
        String name = event.entity.getCustomNameTag();
        int half = mc.fontRendererObj.getStringWidth(name) / 2;
        float scale = 0.0267F / (isBoss(event.entity) ? BOSS_SCALE : 1) * (float) Math.max(0.55, Math.min(distance < 25 ? Math.sqrt(distance) / 5 : 1, 1)) * (distance > 100 ? (float) Math.sqrt(distance) / 10 : 1);
        GlStateManager.pushMatrix();
        GlStateManager.translate(event.x, event.y + event.entity.height + 0.45, event.z);
        GlStateManager.rotate(-mc.getRenderManager().playerViewY, 0, 1, 0);
        GlStateManager.rotate(mc.getRenderManager().playerViewX * (mc.gameSettings.thirdPersonView == 2 ? -1 : 1), 1, 0, 0);
        GlStateManager.scale(-scale, -scale, scale);
        GlStateManager.disableLighting();
        GlStateManager.enableBlend();
        GlStateManager.tryBlendFuncSeparate(770, 771, 1, 0);
        GlStateManager.depthMask(false);
        Gui.drawRect(-half - 2, -2, half + 2, 9, 0x50000000);
        GlStateManager.enableBlend();
        GlStateManager.translate(0, 0, -0.05F);
        mc.fontRendererObj.drawString(name, -half, 0, 0xFFFFFFFF);
        GlStateManager.depthMask(true);
        GlStateManager.disableBlend();
        GlStateManager.enableLighting();
        GlStateManager.color(1, 1, 1, 1);
        GlStateManager.popMatrix();
    }

    /** Survival reach is only 3 blocks, which a shop counter uses up. */
    @SubscribeEvent
    public void onClick(MouseEvent event) {
        Minecraft mc = Minecraft.getMinecraft();
        if (event.button != 1 || !event.buttonstate || !MapWorldType.is(mc.theWorld)) {
            return;
        }
        Vec3 eye = mc.thePlayer.getPositionEyes(1), look = mc.thePlayer.getLookVec(), end = eye.addVector(look.xCoord * 5, look.yCoord * 5, look.zCoord * 5);
        for (NpcEntity npc : mc.theWorld.getEntitiesWithinAABB(NpcEntity.class, mc.thePlayer.getEntityBoundingBox().expand(5, 5, 5))) {
            if (npc.getEntityBoundingBox().expand(0.2, 0.2, 0.2).calculateIntercept(eye, end) != null) {
                mc.playerController.interactWithEntitySendPacket(mc.thePlayer, npc);
                event.setCanceled(true);
                return;
            }
        }
    }
}
