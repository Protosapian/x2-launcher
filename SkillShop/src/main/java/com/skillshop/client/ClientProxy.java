package com.skillshop.client;

import com.skillshop.Armor;
import com.skillshop.ArmorPiece;
import com.skillshop.CommonProxy;
import com.skillshop.Gear;
import com.skillshop.Gem;
import com.skillshop.ProtoCrystal;
import com.skillshop.Skill;
import com.skillshop.PetEntity;
import com.skillshop.SkillData;
import com.skillshop.SkillShop;
import com.skillshop.Tool;
import com.skillshop.Ware;
import com.skillshop.net.HitMessage;
import com.skillshop.net.ProfilesMessage;
import com.skillshop.net.RealmMessage;
import com.skillshop.net.SizeMessage;
import com.skillshop.net.SyncMessage;
import com.skillshop.world.Field;
import com.skillshop.world.MapWorldType;
import com.skillshop.world.NpcEntity;
import net.minecraft.client.Minecraft;
import net.minecraft.client.multiplayer.PlayerControllerMP;
import net.minecraft.client.renderer.entity.RenderVillager;
import net.minecraft.client.resources.model.ModelResourceLocation;
import net.minecraft.client.settings.KeyBinding;
import net.minecraft.item.Item;
import net.minecraftforge.client.model.ModelLoader;
import net.minecraftforge.common.MinecraftForge;
import net.minecraftforge.fml.client.registry.ClientRegistry;
import net.minecraftforge.fml.client.registry.RenderingRegistry;
import net.minecraftforge.fml.common.eventhandler.SubscribeEvent;
import net.minecraftforge.fml.common.gameevent.InputEvent;
import net.minecraftforge.fml.common.gameevent.TickEvent;
import net.minecraftforge.fml.relauncher.ReflectionHelper;
import org.lwjgl.input.Keyboard;

public class ClientProxy extends CommonProxy {
    private static final String[] BREAK_DELAY = {"field_78781_i", "blockHitDelay"};

    private final KeyBinding openKey = new KeyBinding("key.skillshop.open", Keyboard.KEY_K, "Skill Shop");
    private final KeyBinding sizeKey = new KeyBinding("key.skillshop.size", Keyboard.KEY_V, "Skill Shop");
    private final KeyBinding mapKey = new KeyBinding("key.skillshop.map", Keyboard.KEY_M, "Skill Shop");
    private final KeyBinding sandboxKey = new KeyBinding("key.skillshop.sandbox", Keyboard.KEY_B, "Skill Shop");
    private final KeyBinding profilesKey = new KeyBinding("key.skillshop.profiles", Keyboard.KEY_P, "Skill Shop");
    private final Hud hud = new Hud();
    private final RealmHud realm = new RealmHud(hud);

    @Override
    public void preInit() {
        for (Gear gear : Gear.ALL) {
            if (gear.skill != Skill.FISHING) {
                ModelLoader.setCustomModelResourceLocation(gear.item, 0, new ModelResourceLocation(gear.item.getRegistryName(), "inventory"));
            }
        }
        for (Ware ware : Ware.ALL) {
            Item item = (Item) ware;
            ModelLoader.setCustomModelResourceLocation(item, 0, new ModelResourceLocation(item.getRegistryName(), "inventory"));
        }
        for (Armor set : Armor.ALL) {
            for (ArmorPiece item : set.items) {
                ModelLoader.setCustomModelResourceLocation(item, 0, new ModelResourceLocation(item.getRegistryName(), "inventory"));
            }
        }
        for (Gem gem : Gem.ALL) {
            for (int grade = 0; grade <= Gem.BEST_GRADE; grade++) {
                ModelLoader.setCustomModelResourceLocation(gem.item, grade, new ModelResourceLocation(gem.item.getRegistryName(), "inventory"));
            }
        }
        ModelLoader.setCustomModelResourceLocation(Item.getItemFromBlock(ProtoCrystal.block), 0, new ModelResourceLocation(ProtoCrystal.block.getRegistryName(), "inventory"));
        Menu.hud = hud;
        Menu.realm = realm;
        ClientRegistry.registerKeyBinding(profilesKey);
        ClientRegistry.registerKeyBinding(openKey);
        ClientRegistry.registerKeyBinding(sizeKey);
        ClientRegistry.registerKeyBinding(mapKey);
        ClientRegistry.registerKeyBinding(sandboxKey);
        RenderingRegistry.registerEntityRenderingHandler(NpcEntity.class, RenderVillager::new);
        RenderingRegistry.registerEntityRenderingHandler(PetEntity.class, PetRender::new);
        MinecraftForge.EVENT_BUS.register(realm);
        MinecraftForge.EVENT_BUS.register(this);
        MinecraftForge.EVENT_BUS.register(hud);
    }

    @Override
    public void onSync(final SyncMessage message) {
        Minecraft.getMinecraft().addScheduledTask(new Runnable() {
            @Override
            public void run() {
                hud.onSync(message);
                // Block breaking speed is worked out on both sides, so the client needs the levels as well.
                for (Skill skill : Skill.ALL) {
                    SkillData.tag(Minecraft.getMinecraft().thePlayer).setInteger(skill.name() + "_level", message.levels[skill.ordinal()]);
                }
            }
        });
    }

    @Override
    public void onRealm(RealmMessage message) {
        Minecraft.getMinecraft().addScheduledTask(() -> {
            realm.data = message;
            SkillData.tag(Minecraft.getMinecraft().thePlayer).setTag(Field.TAG, message.field);
        });
    }

    @Override
    public void onShow(int tab) {
        Minecraft.getMinecraft().addScheduledTask(() -> Menu.open(Menu.Page.values()[tab]));
    }

    @Override
    public void onProfiles(ProfilesMessage message) {
        Minecraft.getMinecraft().addScheduledTask(() -> {
            if (message.list.getInteger("active") != ProfileScreen.list.getInteger("active")) {
                hud.forget();
            }
            ProfileScreen.list = message.list;
        });
    }

    @Override
    public void onHit(HitMessage message) {
        Minecraft.getMinecraft().addScheduledTask(() -> realm.addHit(message));
    }

    @SubscribeEvent
    public void onTick(TickEvent.ClientTickEvent event) {
        Minecraft mc = Minecraft.getMinecraft();
        if (event.phase != TickEvent.Phase.START || mc.thePlayer == null) {
            return;
        }
        Gear gear = Gear.of(mc.thePlayer.getHeldItem());
        int delay = Tool.isAllGems(mc.thePlayer.getHeldItem()) ? 3 : gear == null ? 0 : gear.breakDelay();
        if (gear != null && ReflectionHelper.<Integer, PlayerControllerMP>getPrivateValue(PlayerControllerMP.class, mc.playerController, BREAK_DELAY) > delay) {
            ReflectionHelper.setPrivateValue(PlayerControllerMP.class, mc.playerController, delay, BREAK_DELAY);
        }
    }

    @SubscribeEvent
    public void onKey(InputEvent.KeyInputEvent event) {
        if (sizeKey.isPressed()) {
            SkillShop.NET.sendToServer(new SizeMessage());
        }
        if (mapKey.isPressed() && MapWorldType.is(Minecraft.getMinecraft().theWorld)) {
            Menu.open(Menu.Page.MAP);
        }
        if (profilesKey.isPressed() && MapWorldType.is(Minecraft.getMinecraft().theWorld)) {
            Menu.open(Menu.Page.PROFILES);
        }
        if (sandboxKey.isPressed() && Menu.sandbox()) {
            Menu.open(Menu.Page.SANDBOX);
        }
        if (openKey.isPressed()) {
            Menu.open(Menu.Page.SKILLS);
        }
    }
}
