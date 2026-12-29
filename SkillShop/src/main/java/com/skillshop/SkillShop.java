package com.skillshop;

import com.skillshop.net.ActionMessage;
import com.skillshop.net.BuyMessage;
import com.skillshop.net.HitMessage;
import com.skillshop.net.HomeMessage;
import com.skillshop.net.ProfilesMessage;
import com.skillshop.net.RealmMessage;
import com.skillshop.net.ReforgeMessage;
import com.skillshop.net.SellMessage;
import com.skillshop.net.ShowMessage;
import com.skillshop.net.SizeMessage;
import com.skillshop.net.StorageMessage;
import com.skillshop.net.SyncMessage;
import com.skillshop.world.RealmEvents;
import net.minecraftforge.common.MinecraftForge;
import net.minecraftforge.common.config.Configuration;
import net.minecraftforge.fml.common.Mod;
import net.minecraftforge.fml.common.SidedProxy;
import net.minecraftforge.fml.common.event.FMLPostInitializationEvent;
import net.minecraftforge.fml.common.event.FMLPreInitializationEvent;
import net.minecraftforge.fml.common.event.FMLServerStartingEvent;
import net.minecraftforge.fml.common.network.NetworkRegistry;
import net.minecraftforge.fml.common.network.simpleimpl.SimpleNetworkWrapper;
import net.minecraftforge.fml.relauncher.Side;

@Mod(modid = SkillShop.MODID, name = "Skill Shop", version = SkillShop.VERSION, acceptedMinecraftVersions = "[1.8.9]")
public class SkillShop {
    public static final String MODID = "skillshop";
    public static final String VERSION = "2.8.0";
    public static final SimpleNetworkWrapper NET = NetworkRegistry.INSTANCE.newSimpleChannel(MODID);

    @Mod.Instance(MODID)
    public static SkillShop instance;

    @SidedProxy(clientSide = "com.skillshop.client.ClientProxy", serverSide = "com.skillshop.CommonProxy")
    public static CommonProxy proxy;

    public static Configuration config;
    public static float xpMultiplier;
    public static float coinMultiplier;
    public static float shardMultiplier;

    @Mod.EventHandler
    public void preInit(FMLPreInitializationEvent event) {
        config = new Configuration(event.getSuggestedConfigurationFile());
        xpMultiplier = config.getFloat("xpMultiplier", Configuration.CATEGORY_GENERAL, 1.0F, 0.1F, 100.0F, "Multiplies all skill XP");
        coinMultiplier = config.getFloat("coinMultiplier", Configuration.CATEGORY_GENERAL, 1.0F, 0.1F, 100.0F, "Multiplies coins earned per level-up");
        shardMultiplier = config.getFloat("shardMultiplier", Configuration.CATEGORY_GENERAL, 1.0F, 0.0F, 1000.0F, "Multiplies the drop chance of relic shards");
        if (config.hasChanged()) {
            config.save();
        }

        Gear.register();
        Weapon.register();
        Tool.register();
        Gadget.register();
        Weapon.registerAscended();
        Tool.registerAscended();
        Tool.registerVeinpicks();
        Scythe.registerSickles();
        Chopper.register();
        Scythe.registerAscended();
        Feller.register();
        WateringCan.register();
        BlastRod.register();
        Gem.register();
        ProtoCrystal.register();
        GemBlock.register();
        Armor.register();
        NET.registerMessage(SyncMessage.Handler.class, SyncMessage.class, 0, Side.CLIENT);
        NET.registerMessage(BuyMessage.Handler.class, BuyMessage.class, 1, Side.SERVER);
        NET.registerMessage(SizeMessage.Handler.class, SizeMessage.class, 2, Side.SERVER);
        NET.registerMessage(SellMessage.Handler.class, SellMessage.class, 3, Side.SERVER);
        NET.registerMessage(HomeMessage.Handler.class, HomeMessage.class, 4, Side.SERVER);
        NET.registerMessage(StorageMessage.Handler.class, StorageMessage.class, 5, Side.SERVER);
        NET.registerMessage(RealmMessage.Handler.class, RealmMessage.class, 6, Side.CLIENT);
        NET.registerMessage(ShowMessage.Handler.class, ShowMessage.class, 7, Side.CLIENT);
        NET.registerMessage(HitMessage.Handler.class, HitMessage.class, 8, Side.CLIENT);
        NET.registerMessage(ActionMessage.Handler.class, ActionMessage.class, 9, Side.SERVER);
        NET.registerMessage(ProfilesMessage.Handler.class, ProfilesMessage.class, 10, Side.CLIENT);
        NET.registerMessage(ReforgeMessage.Handler.class, ReforgeMessage.class, 11, Side.SERVER);
        RealmEvents.register();
        MinecraftForge.EVENT_BUS.register(new Events());
        MinecraftForge.EVENT_BUS.register(new ArmorEvents());
        ActionXp.register();
        FurnaceXp.register();
        proxy.preInit();
    }

    @Mod.EventHandler
    public void postInit(FMLPostInitializationEvent event) {
        Xp.init();
        SellPrices.init();
    }

    @Mod.EventHandler
    public void serverStarting(FMLServerStartingEvent event) {
        event.registerServerCommand(new SkillCommand());
        event.registerServerCommand(new HomeCommand(false));
        event.registerServerCommand(new HomeCommand(true));
        event.registerServerCommand(new StorageCommand(true));
        event.registerServerCommand(new StorageCommand(false));
    }
}
