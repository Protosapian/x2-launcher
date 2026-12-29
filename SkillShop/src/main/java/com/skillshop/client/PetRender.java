package com.skillshop.client;

import com.skillshop.Pet;
import com.skillshop.PetEntity;
import com.skillshop.SkillShop;
import java.util.EnumMap;
import java.util.Map;
import net.minecraft.client.Minecraft;
import net.minecraft.client.model.ModelBase;
import net.minecraft.client.model.ModelBat;
import net.minecraft.client.model.ModelBlaze;
import net.minecraft.client.model.ModelChicken;
import net.minecraft.client.model.ModelCow;
import net.minecraft.client.model.ModelDragon;
import net.minecraft.client.model.ModelEnderMite;
import net.minecraft.client.model.ModelEnderman;
import net.minecraft.client.model.ModelGhast;
import net.minecraft.client.model.ModelHorse;
import net.minecraft.client.model.ModelIronGolem;
import net.minecraft.client.model.ModelMagmaCube;
import net.minecraft.client.model.ModelOcelot;
import net.minecraft.client.model.ModelPig;
import net.minecraft.client.model.ModelRabbit;
import net.minecraft.client.model.ModelSilverfish;
import net.minecraft.client.model.ModelSpider;
import net.minecraft.client.model.ModelSquid;
import net.minecraft.client.model.ModelWolf;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.client.renderer.OpenGlHelper;
import net.minecraft.client.renderer.RenderHelper;
import net.minecraft.client.renderer.entity.Render;
import net.minecraft.client.renderer.entity.RenderLiving;
import net.minecraft.client.renderer.entity.RenderManager;
import net.minecraft.entity.Entity;
import net.minecraft.entity.EntityLiving;
import net.minecraft.entity.boss.EntityDragon;
import net.minecraft.entity.monster.EntityBlaze;
import net.minecraft.entity.monster.EntityEnderman;
import net.minecraft.entity.monster.EntityEndermite;
import net.minecraft.entity.monster.EntityGhast;
import net.minecraft.entity.monster.EntityIronGolem;
import net.minecraft.entity.monster.EntityMagmaCube;
import net.minecraft.entity.monster.EntitySilverfish;
import net.minecraft.entity.monster.EntitySpider;
import net.minecraft.entity.passive.EntityBat;
import net.minecraft.entity.passive.EntityChicken;
import net.minecraft.entity.passive.EntityCow;
import net.minecraft.entity.passive.EntityHorse;
import net.minecraft.entity.passive.EntityOcelot;
import net.minecraft.entity.passive.EntityPig;
import net.minecraft.entity.passive.EntityRabbit;
import net.minecraft.entity.passive.EntitySquid;
import net.minecraft.entity.passive.EntityWolf;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.MathHelper;
import net.minecraft.util.ResourceLocation;
import net.minecraft.world.World;

/** Minecraft's own animal models in small, each with its own skin. The models only work on their own entity, so every pet borrows one that never enters the world. */
class PetRender extends Render<PetEntity> {
    private static final int TAG_RANGE = 16;

    private static final class Look {
        final EntityLiving body;
        final Body render;
        final float scale;
        /** Room the model takes on a menu, in its own blocks, and how far its lowest point sits above its feet. */
        final float tall, lift;

        Look(EntityLiving body, Body render, float scale, double tall, double lift) {
            this.body = body;
            this.render = render;
            this.scale = scale;
            this.tall = (float) tall;
            this.lift = (float) lift;
        }
    }

    private static final class Body extends RenderLiving<EntityLiving> {
        private final Pet pet;
        private final ResourceLocation skin;

        Body(RenderManager manager, ModelBase model, Pet pet) {
            super(manager, model, 0);
            this.pet = pet;
            skin = new ResourceLocation(SkillShop.MODID, "textures/pets/" + pet.name().toLowerCase() + ".png");
        }

        @Override
        protected ResourceLocation getEntityTexture(EntityLiving entity) {
            return skin;
        }

        /** Some models read this as an angle instead of an age. */
        @Override
        protected float handleRotationFloat(EntityLiving entity, float partialTicks) {
            float age = entity.ticksExisted + partialTicks;
            switch (pet) {
                case BARN_HEN:
                    return entity.limbSwingAmount * (MathHelper.sin(age) + 1) * 0.3F;
                case HARBOR_SQUID:
                    return 0.45F + 0.3F * MathHelper.sin(age * 0.12F);
                case TIMBER_WOLF:
                case BARROW_HOUND:
                    return 1.75F + 0.12F * MathHelper.sin(age * 0.25F);
                default:
                    return age;
            }
        }
    }

    private static final Map<Pet, Look> LOOKS = new EnumMap<Pet, Look>(Pet.class);
    private static World world;

    PetRender(RenderManager manager) {
        super(manager);
        shadowSize = 0.25F;
    }

    private static Look look(Pet pet, World now) {
        if (world != now) {
            LOOKS.clear();
            world = now;
        }
        Look look = LOOKS.get(pet);
        if (look == null) {
            LOOKS.put(pet, look = make(pet, now));
        }
        return look;
    }

    private static Look make(Pet pet, World world) {
        RenderManager manager = Minecraft.getMinecraft().getRenderManager();
        switch (pet) {
            case GRAVEL_GRUB:
                return new Look(new EntitySilverfish(world), new Body(manager, new ModelSilverfish(), pet), 1.1F, 1.0, 0);
            case QUARRY_BAT:
                EntityBat bat = new EntityBat(world);
                bat.setIsBatHanging(false);
                return new Look(bat, new Body(manager, new ModelBat(), pet), 0.4F, 1.7, 0.45);
            case PEBBLE_GOLEM:
                return new Look(new EntityIronGolem(world), new Body(manager, new ModelIronGolem(), pet), 0.36F, 2.7, 0);
            case GEODE_SLIME:
                return new Look(new EntityMagmaCube(world), new Body(manager, new ModelMagmaCube(), pet), 1.1F, 0.62, 0);
            case GEMSCALE_WYRM:
            case CINDER_DRAGON:
                return new Look(new EntityDragon(world), new Body(manager, new ModelDragon(0), pet), pet == Pet.CINDER_DRAGON ? 0.13F : 0.11F, 5.2, 0.6);
            case BARN_HEN:
                return new Look(new EntityChicken(world), new Body(manager, new ModelChicken(), pet), 0.75F, 0.95, 0);
            case CLOVER_RABBIT:
                return new Look(new EntityRabbit(world), new Body(manager, new ModelRabbit(), pet), 0.75F, 0.85, 0);
            case TRUFFLE_PIG:
                return new Look(new EntityPig(world), new Body(manager, new ModelPig(), pet), 0.55F, 1.15, 0);
            case MEADOW_COW:
                return new Look(new EntityCow(world), new Body(manager, new ModelCow(), pet), 0.5F, 1.5, 0);
            case SUNMANE:
                return new Look(new EntityHorse(world), new Body(manager, new ModelHorse(), pet), 0.45F, 2.0, 0);
            case TIMBER_WOLF:
            case BARROW_HOUND:
                return new Look(new EntityWolf(world), new Body(manager, new ModelWolf(), pet), 0.75F, 1.1, 0);
            case SPIDERLING:
                return new Look(new EntitySpider(world), new Body(manager, new ModelSpider(), pet), 0.42F, 1.15, 0);
            case FEN_CAT:
            case GROVE_OCELOT:
                return new Look(new EntityOcelot(world), new Body(manager, new ModelOcelot(), pet), 0.75F, 0.95, 0);
            case CINDERLING:
                return new Look(new EntityBlaze(world), new Body(manager, new ModelBlaze(), pet), 0.4F, 1.75, 0);
            case GILDED_SCARAB:
                return new Look(new EntityEndermite(world), new Body(manager, new ModelEnderMite(), pet), 1.4F, 0.5, 0);
            case HOLLOW_STALKER:
                return new Look(new EntityEnderman(world), new Body(manager, new ModelEnderman(0), pet), 0.38F, 2.9, 0);
            case FALLEN_STARLET:
                return new Look(new EntityGhast(world), new Body(manager, new ModelGhast(), pet), 0.38F, 1.7, -0.35);
            default:
                return new Look(new EntitySquid(world), new Body(manager, new ModelSquid(), pet), 0.45F, 2.0, -0.75);
        }
    }

    private static void pose(Look look, int age, float yaw, float swing, float amount, float before) {
        EntityLiving body = look.body;
        body.ticksExisted = age;
        body.rotationYaw = body.prevRotationYaw = body.renderYawOffset = body.prevRenderYawOffset = body.rotationYawHead = body.prevRotationYawHead = yaw;
        body.limbSwing = swing;
        body.limbSwingAmount = amount;
        body.prevLimbSwingAmount = before;
        if (body instanceof EntityDragon) {
            ((EntityDragon) body).prevAnimTime = (age - 1) * 0.05F;
            ((EntityDragon) body).animTime = age * 0.05F;
        }
    }

    @Override
    public void doRender(PetEntity entity, double x, double y, double z, float yaw, float partialTicks) {
        Pet pet = entity.pet();
        Look look = look(pet, entity.worldObj);
        float facing = entity.prevRotationYaw + (entity.rotationYaw - entity.prevRotationYaw) * partialTicks;
        pose(look, entity.ticksExisted, facing, entity.limbSwing, entity.limbSwingAmount, entity.prevLimbSwingAmount);
        float leap = entity.lunge == 0 ? 0 : MathHelper.sin((float) Math.PI * (PetEntity.LUNGE_TICKS - entity.lunge + partialTicks) / PetEntity.LUNGE_TICKS);
        double angle = Math.toRadians(facing);
        GlStateManager.pushMatrix();
        GlStateManager.translate(x - Math.sin(angle) * leap * 1.8, y + leap * 0.6, z + Math.cos(angle) * leap * 1.8);
        GlStateManager.scale(look.scale, look.scale, look.scale);
        look.render.doRender(look.body, 0, 0, 0, facing, partialTicks);
        GlStateManager.popMatrix();
        Entity owner = entity.owner();
        if (owner != null && Minecraft.isGuiEnabled() && (owner != Minecraft.getMinecraft().thePlayer || Minecraft.getMinecraft().gameSettings.thirdPersonView != 0)) {
            GlStateManager.pushMatrix();
            GlStateManager.translate(x, y + look.tall * look.scale + 0.15, z);
            GlStateManager.scale(0.45F, 0.45F, 0.45F);
            renderLivingLabel(entity, EnumChatFormatting.DARK_GRAY + "[" + EnumChatFormatting.GRAY + "Lv" + entity.level() + EnumChatFormatting.DARK_GRAY + "] " + pet.rarity.chat
                    + (owner == Minecraft.getMinecraft().thePlayer ? "" : owner.getName() + "'s ") + pet.title, 0, -entity.height, 0, TAG_RANGE);
            GlStateManager.popMatrix();
        }
    }

    /** Draws a pet on a menu, as a black shape when it is not owned yet. */
    static void draw(Pet pet, int x, int y, float size, float yaw, boolean owned) {
        Minecraft mc = Minecraft.getMinecraft();
        Look look = look(pet, mc.theWorld);
        pose(look, mc.thePlayer.ticksExisted, yaw, 0, 0, 0);
        GlStateManager.pushMatrix();
        GlStateManager.translate(x, y, 60);
        GlStateManager.scale(-size / look.tall, size / look.tall, size / look.tall);
        GlStateManager.rotate(180, 0, 0, 1);
        GlStateManager.enableColorMaterial();
        GlStateManager.enableDepth();
        GlStateManager.rotate(135, 0, 1, 0);
        RenderHelper.enableStandardItemLighting();
        GlStateManager.rotate(-135, 0, 1, 0);
        GlStateManager.rotate(-12, 1, 0, 0);
        float shade = owned ? 1 : 0.04F;
        GlStateManager.color(shade, shade, shade, 1);
        OpenGlHelper.setLightmapTextureCoords(OpenGlHelper.lightmapTexUnit, 240, 240);
        look.render.doRender(look.body, 0, -look.lift, 0, yaw, 1);
        GlStateManager.color(1, 1, 1, 1);
        RenderHelper.disableStandardItemLighting();
        GlStateManager.disableRescaleNormal();
        GlStateManager.disableDepth();
        GlStateManager.disableColorMaterial();
        GlStateManager.setActiveTexture(OpenGlHelper.lightmapTexUnit);
        GlStateManager.disableTexture2D();
        GlStateManager.setActiveTexture(OpenGlHelper.defaultTexUnit);
        GlStateManager.popMatrix();
    }

    @Override
    protected ResourceLocation getEntityTexture(PetEntity entity) {
        return null;
    }
}
