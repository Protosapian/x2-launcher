package com.skillshop.world;

import com.skillshop.Relic;
import java.lang.reflect.Field;
import java.util.EnumSet;
import java.util.Random;
import java.util.Set;
import net.minecraft.enchantment.Enchantment;
import net.minecraft.entity.EntityLiving;
import net.minecraft.entity.SharedMonsterAttributes;
import net.minecraft.entity.ai.attributes.RangedAttribute;
import net.minecraft.entity.monster.EntityBlaze;
import net.minecraft.entity.monster.EntityCaveSpider;
import net.minecraft.entity.monster.EntityEndermite;
import net.minecraft.entity.monster.EntityMagmaCube;
import net.minecraft.entity.monster.EntitySilverfish;
import net.minecraft.entity.monster.EntitySkeleton;
import net.minecraft.entity.monster.EntitySpider;
import net.minecraft.entity.monster.EntityWitch;
import net.minecraft.entity.monster.EntityZombie;
import net.minecraft.entity.passive.EntityChicken;
import net.minecraft.entity.passive.EntityCow;
import net.minecraft.entity.passive.EntityPig;
import net.minecraft.entity.passive.EntitySheep;
import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.ItemArmor;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.nbt.NBTTagList;
import net.minecraft.potion.Potion;
import net.minecraft.potion.PotionEffect;
import net.minecraft.util.BlockPos;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.MathHelper;
import net.minecraft.world.World;
import net.minecraftforge.fml.relauncher.ReflectionHelper;

public enum Mob {
    ZOMBIE("Restless Dead", EntityZombie.class, "GRAVE", 1, 28, 3, 5, true, Items.wooden_sword, null),
    ARCHER("Grave Archer", EntitySkeleton.class, "GRAVE", 3, 40, 3, 8, true, Items.bow, null),
    COW("Cow", EntityCow.class, "FARM", 1, 12, 0, 3, false, null, null),
    PIG("Pig", EntityPig.class, "FARM", 1, 12, 0, 3, false, null, null),
    SHEEP("Sheep", EntitySheep.class, "FARM", 1, 10, 0, 3, false, null, null),
    CHICKEN("Chicken", EntityChicken.class, "FARM", 1, 6, 0, 2, false, null, null),
    BANDIT("Timberwild Bandit", EntityZombie.class, "WOOD", 4, 70, 4, 12, true, Items.iron_axe, null),
    POACHER("Poacher", EntitySkeleton.class, "WOOD", 5, 65, 4, 14, true, Items.bow, null),
    SPIDER("Webspinner", EntitySpider.class, "WEB", 9, 140, 5, 20, false, null, null),
    CRAWLER("Venom Crawler", EntityCaveSpider.class, "WEB", 12, 190, 6, 28, false, null, null),
    RAT("Tunnel Gnawer", EntitySilverfish.class, "MINE_MID", 8, 90, 4, 16, false, null, null),
    MINER("Lost Miner", EntityZombie.class, "MINE_MID", 11, 180, 6, 26, true, Items.stone_pickaxe, null),
    GUARD("Deepvein Sentinel", EntitySkeleton.class, "MINE_DEEP", 18, 480, 8, 45, true, Items.iron_sword, null),
    DELVER("Mad Delver", EntityZombie.class, "MINE_DEEP", 20, 620, 9, 52, true, Items.iron_pickaxe, null),
    CRYSTAL("Crystal Warden", EntityZombie.class, "MINE_CRYSTAL", 30, 2200, 13, 120, true, Items.diamond_pickaxe, null),
    MITE("Shard Mite", EntityEndermite.class, "MINE_CRYSTAL", 28, 1500, 11, 95, false, null, null),
    FROZEN("Frostbitten Archer", EntitySkeleton.class, "FROST", 21, 700, 9, 55, true, Items.bow, null),
    STALKER("Snow Stalker", EntityZombie.class, "FROST", 24, 950, 11, 68, true, Items.iron_sword, null),
    WISP("Cinder Wisp", EntityBlaze.class, "CINDER", 42, 6500, 15, 240, false, null, null),
    KNIGHT("Ash Knight", EntitySkeleton.class, "CINDER", 46, 9500, 18, 310, true, Items.stone_sword, null),
    MAGMA("Molten Ooze", EntityMagmaCube.class, "CINDER", 40, 5000, 14, 200, false, null, null),
    HERALD("Void Herald", EntitySkeleton.class, "VOID", 72, 60000, 26, 1500, true, Items.diamond_sword, null),
    RIFT("Rift Mite", EntityEndermite.class, "VOID", 70, 45000, 22, 1200, false, null, null),

    MORVANE("Gravelord Morvane", EntityZombie.class, "CRYPT", 15, 1200, 8, 750, true, Items.golden_sword, Relic.FROSTBORN),
    BROOD("Brood Mother", EntitySpider.class, "BROOD", 30, 7500, 12, 4000, false, null, Relic.ASTRAL),
    CINDER_KING("Vharok, Cinder King", EntitySkeleton.class, "KEEP", 60, 160000, 24, 60000, true, Items.golden_axe, Relic.INFERNAL),
    VOIDWARDEN("Nyxar the Hollow", EntitySkeleton.class, "SPIRE", 100, 3000000, 40, 900000, true, Items.diamond_sword, Relic.VOID),

    LURKER("Bog Lurker", EntityZombie.class, "FEN", 33, 3200, 13, 150, true, Items.stone_axe, null),
    WITCH("Fen Witch", EntityWitch.class, "FEN", 35, 3600, 14, 175, false, null, null),
    MARSH("Marsh Crawler", EntityCaveSpider.class, "FEN", 32, 2800, 12, 140, false, null, null),
    RAIDER("Sunscar Raider", EntityZombie.class, "DUNES", 55, 18000, 20, 520, true, Items.golden_sword, null),
    TOMB("Tomb Archer", EntitySkeleton.class, "DUNES", 57, 20000, 21, 600, true, Items.bow, null),
    SCARAB("Scarab", EntitySilverfish.class, "DUNES", 54, 14000, 18, 450, false, null, null),
    HUSK("Starborn Husk", EntityZombie.class, "STAR", 110, 400000, 42, 7000, true, Items.diamond_axe, null),
    COMET("Comet Archer", EntitySkeleton.class, "STAR", 120, 500000, 46, 9000, true, Items.bow, null),
    METEOR("Meteor Mite", EntityEndermite.class, "STAR", 105, 350000, 38, 6000, false, null, null),
    LOOTER("Gem Looter", EntityZombie.class, "GEMS", 26, 1100, 11, 82, true, Items.iron_pickaxe, null),
    SMUGGLER("Smuggler", EntitySkeleton.class, "GEMS", 28, 1250, 12, 90, true, Items.bow, null),
    GEODE_CRAWLER("Geode Crawler", EntityCaveSpider.class, "GEODE", 82, 110000, 29, 2300, false, null, null),
    REVENANT("Stone Revenant", EntityZombie.class, "GEODE", 88, 170000, 33, 3100, true, Items.stone_sword, null),
    SHARDLING("Shardling", EntityEndermite.class, "PRISM", 145, 750000, 50, 12500, false, null, null),
    WRAITH("Glass Wraith", EntityBlaze.class, "PRISM", 155, 950000, 54, 15500, false, null, null),

    HAG("Mother Murk", EntityWitch.class, "MURK", 45, 45000, 18, 12000, false, null, Relic.GLITCH),
    KHAMET("Khamet the Unburied", EntitySkeleton.class, "PYRAMID", 68, 600000, 30, 180000, true, Items.golden_sword, Relic.CHRONO),
    ASTRAEON("Astraeon, the Fallen Star", EntitySkeleton.class, "ASTRA", 200, 40000000, 60, 9000000, true, Items.diamond_sword, Relic.CHAOS),

    THIEF("Honey Thief", EntityZombie.class, "HIVE", 15, 320, 7, 35, true, Items.stone_sword, null),
    HIVE_BEETLE("Hive Beetle", EntitySilverfish.class, "HIVE", 16, 300, 7, 38, false, null, null),
    LEAF_STALKER("Leaf Stalker", EntitySpider.class, "AUTUMN", 12, 200, 6, 28, false, null, null),
    ROGUE("Woodland Rogue", EntitySkeleton.class, "AUTUMN", 13, 210, 6, 30, true, Items.bow, null),
    OX("Highland Ox", EntityCow.class, "TERRACE", 1, 16, 0, 5, false, null, null),
    PHEASANT("Golden Pheasant", EntityChicken.class, "TERRACE", 1, 8, 0, 4, false, null, null),
    SAILOR("Drowned Sailor", EntityZombie.class, "CORAL", 65, 38000, 24, 950, true, Items.golden_axe, null),
    SIREN("Reef Siren", EntityWitch.class, "CORAL", 67, 40000, 25, 1050, false, null, null),
    FACET("Facet Stalker", EntityZombie.class, "RIFT", 160, 1100000, 56, 17000, true, Items.diamond_pickaxe, null),
    PRISMLING("Rift Prism", EntityBlaze.class, "RIFT", 168, 1300000, 58, 19000, false, null, null),
    AUTOMATON("Rusted Automaton", EntityZombie.class, "CLOCK", 170, 1400000, 60, 21000, true, Items.iron_axe, null),
    COG("Cog Mite", EntitySilverfish.class, "CLOCK", 175, 1200000, 58, 20000, false, null, null),
    SPORELING("Sporeling", EntityEndermite.class, "MUSH", 240, 4000000, 74, 40000, false, null, null),
    ROTTED("Gloomcap Host", EntityZombie.class, "MUSH", 245, 4600000, 76, 45000, true, Items.stone_axe, null),
    THUNDER("Thunder Archer", EntitySkeleton.class, "STORM", 300, 8000000, 90, 65000, true, Items.bow, null),
    STORMLING("Storm Wisp", EntityBlaze.class, "STORM", 310, 8500000, 92, 70000, false, null, null),
    GLACIAL("Glacial Knight", EntitySkeleton.class, "GLACIER", 380, 16000000, 110, 110000, true, Items.iron_sword, null),
    WEAVER("Ice Weaver", EntityCaveSpider.class, "GLACIER", 385, 15000000, 108, 105000, false, null, null),
    MARROW("Marrow Raider", EntitySkeleton.class, "BONE", 460, 30000000, 130, 170000, true, Items.stone_axe, null),
    FOSSIL("Fossil Crawler", EntitySpider.class, "BONE", 465, 32000000, 130, 175000, false, null, null),
    IDOL("Temple Guardian", EntityZombie.class, "TEMPLE", 540, 55000000, 150, 260000, true, Items.golden_axe, null),
    SERPENT("Jungle Fang", EntityCaveSpider.class, "TEMPLE", 545, 50000000, 148, 250000, false, null, null),
    BLOODBOUND("Bloodbound", EntityZombie.class, "BLOOD", 640, 100000000, 175, 380000, true, Items.golden_sword, null),
    CLOT("Clotling", EntityMagmaCube.class, "BLOOD", 645, 95000000, 172, 370000, false, null, null),
    ARBITER("Celestial Arbiter", EntitySkeleton.class, "CLOUD", 760, 180000000, 205, 550000, true, Items.diamond_sword, null),
    HALO("Halo Wisp", EntityBlaze.class, "CLOUD", 765, 170000000, 200, 530000, false, null, null),
    SPAWN("Maw Spawn", EntityEndermite.class, "MAW", 880, 320000000, 235, 800000, false, null, null),
    DEVOURER("Hollow Devourer", EntityZombie.class, "MAW", 890, 340000000, 238, 850000, true, Items.diamond_axe, null),
    MATRIARCH("Hive Matriarch", EntitySpider.class, "HIVE", 28, 6000, 11, 3200, false, null, Relic.FROSTBORN),
    PRISMA("Prisma, the First Facet", EntitySkeleton.class, "RIFT", 220, 80000000, 68, 15000000, true, Items.diamond_pickaxe, Relic.CRYSTAL),
    OVERSEER("The Overseer", EntityZombie.class, "CLOCK", 230, 100000000, 70, 18000000, true, Items.iron_sword, Relic.CHRONO),
    MYCELIA("Mycelia, the Rot Queen", EntityWitch.class, "MUSH", 290, 260000000, 88, 40000000, false, null, Relic.TOXIC),
    VOLTARIS("Voltaris, the Stormcaller", EntitySkeleton.class, "STORM", 350, 420000000, 104, 65000000, true, Items.diamond_axe, Relic.TEMPEST),
    ISOLDE("Isolde, the Frozen Queen", EntitySkeleton.class, "GLACIER", 430, 650000000, 124, 100000000, true, Items.diamond_sword, Relic.LUNAR),
    COLOSSUS("Ossuary, the Last Titan", EntityZombie.class, "BONE", 510, 850000000, 146, 150000000, true, Items.stone_axe, Relic.DRAGONBORN),
    ITZAMAR("Itzamar, the Serpent King", EntitySkeleton.class, "TEMPLE", 590, 1000000000, 168, 200000000, true, Items.golden_axe, Relic.GENESIS),
    HEARTKEEPER("Keeper of the Heart", EntityZombie.class, "BLOOD", 690, 1150000000, 195, 260000000, true, Items.golden_sword, Relic.ELDRITCH),
    SERAPHEL("Seraphel, the Last Judge", EntitySkeleton.class, "CLOUD", 820, 1300000000, 228, 330000000, true, Items.golden_sword, Relic.ETHEREAL),
    ULGOROTH("Ulgoroth, the World Eater", EntitySkeleton.class, "MAW", 1000, 1600000000, 270, 500000000, true, Items.diamond_axe, Relic.INFINITY);

    public static final Mob[] ALL = values();
    private static final Item[] CHAIN = {Items.chainmail_boots, Items.chainmail_leggings, Items.chainmail_chestplate, Items.chainmail_helmet},
            IRON = {Items.iron_boots, Items.iron_leggings, Items.iron_chestplate, Items.iron_helmet},
            GOLD = {Items.golden_boots, Items.golden_leggings, Items.golden_chestplate, Items.golden_helmet},
            DIAMOND = {Items.diamond_boots, Items.diamond_leggings, Items.diamond_chestplate, Items.diamond_helmet};
    private static final Set<Mob> WITHERED = EnumSet.of(KNIGHT, CINDER_KING, VOIDWARDEN, HERALD, KHAMET, ASTRAEON, PRISMA, VOLTARIS, MARROW, ITZAMAR, ULGOROTH);
    static final String TAG = "skillshop_mob";
    static final String BOSS_MARK = "\u2620";

    public final String title;
    public final Class<? extends EntityLiving> type;
    public final String area;
    public final int level;
    public final int health;
    public final int damage;
    public final int coins;
    private final boolean armored;
    private final Item weapon;
    public final Relic relic;

    Mob(String title, Class<? extends EntityLiving> type, String area, int level, int health, int damage, int coins, boolean armored, Item weapon, Relic relic) {
        this.title = title;
        this.type = type;
        this.area = area;
        this.level = level;
        this.health = Math.round(health * 1.3F);
        this.damage = Math.round(damage * 1.25F);
        this.coins = coins;
        this.armored = armored;
        this.weapon = weapon;
        this.relic = relic;
    }

    /** Vanilla caps every entity at 1024 health. */
    static void liftHealthCap() {
        Field cap = ReflectionHelper.findField(RangedAttribute.class, "field_111118_b", "maximumValue");
        try {
            Field modifiers = Field.class.getDeclaredField("modifiers");
            modifiers.setAccessible(true);
            modifiers.setInt(cap, cap.getModifiers() & ~java.lang.reflect.Modifier.FINAL);
            cap.set(SharedMonsterAttributes.maxHealth, 2.147E9);
        } catch (ReflectiveOperationException e) {
            throw new RuntimeException(e);
        }
    }

    /** Endgame weapons deal millions, so the toughest fights limit what a single hit can take. Rend equal to the level means 2 hits, or 15 for a boss. */
    float hardestHit(float rend) {
        float edge = rend / level;
        return isBoss() ? health * MathHelper.clamp_float(edge / 15, 1 / 30F, 0.25F) : level >= 105 ? health * MathHelper.clamp_float(edge / 2, 0.25F, 1) : Float.MAX_VALUE;
    }

    /** The first ordinary monster of the same area, or null. */
    Mob minion() {
        for (Mob mob : ALL) {
            if (!mob.isBoss() && mob.area.equals(area)) {
                return mob;
            }
        }
        return null;
    }

    public boolean isBoss() {
        return relic != null;
    }

    /** Combat XP for a full kill, about 15 kills per level when the player matches the mob. */
    public float xp() {
        return (8 + 2 * level + level * level * 0.06F) * (isBoss() ? 20 : 1);
    }

    public static Mob of(net.minecraft.entity.Entity entity) {
        String name = entity.getEntityData().getString(TAG);
        return name.isEmpty() ? null : valueOf(name);
    }

    public EntityLiving spawn(World world, BlockPos pos) {
        EntityLiving entity;
        try {
            entity = type.getConstructor(World.class).newInstance(world);
        } catch (ReflectiveOperationException e) {
            throw new RuntimeException(e);
        }
        entity.getEntityData().setString(TAG, name());
        entity.setLocationAndAngles(pos.getX() + 0.5, pos.getY(), pos.getZ() + 0.5, world.rand.nextFloat() * 360, 0);
        if (entity instanceof EntitySkeleton) {
            if (WITHERED.contains(this)) {
                ((EntitySkeleton) entity).setSkeletonType(1);
            }
        }
        if (weapon != null) {
            entity.setCurrentItemOrArmor(0, new ItemStack(weapon));
        }
        if (armored) {
            Item[] armor = level < 9 ? CHAIN : area.equals("CINDER") || area.equals("KEEP") || area.equals("DUNES") || area.equals("PYRAMID") || area.equals("CORAL") || area.equals("TEMPLE") || area.equals("CLOUD") || area.equals("BLOOD") ? GOLD
                    : area.equals("CLOCK") || area.equals("BONE") ? IRON : area.equals("STORM") ? CHAIN : level < 35 ? IRON : DIAMOND;
            for (int slot = 0; slot < 4; slot++) {
                entity.setCurrentItemOrArmor(slot + 1, new ItemStack(armor[slot]));
            }
        }
        if (entity instanceof EntitySkeleton) {
            ((EntitySkeleton) entity).setCombatTask();
        }
        entity.getEntityAttribute(SharedMonsterAttributes.maxHealth).setBaseValue(health);
        entity.setHealth(health);
        if (isBoss()) {
            entity.getEntityAttribute(SharedMonsterAttributes.knockbackResistance).setBaseValue(0.9);
            entity.getEntityAttribute(SharedMonsterAttributes.followRange).setBaseValue(28);
            entity.addPotionEffect(new PotionEffect(Potion.moveSpeed.id, 1000000, 0, true, false));
        }
        entity.enablePersistence();
        entity.setCanPickUpLoot(false);
        label(entity);
        world.spawnEntityInWorld(entity);
        return entity;
    }

    void label(EntityLiving entity) {
        String hp = EnumChatFormatting.GREEN + shorten(MathHelper.ceiling_float_int(entity.getHealth())) + EnumChatFormatting.WHITE + "/"
                + EnumChatFormatting.GREEN + shorten(health) + EnumChatFormatting.RED + "\u2764";
        String name = EnumChatFormatting.DARK_GRAY + "[" + EnumChatFormatting.GRAY + "Lv" + level + EnumChatFormatting.DARK_GRAY + "] "
                + (isBoss() ? EnumChatFormatting.GOLD + BOSS_MARK + " " + EnumChatFormatting.BOLD : EnumChatFormatting.RED) + title + EnumChatFormatting.RESET + " " + hp;
        if (!name.equals(entity.getCustomNameTag())) {
            entity.setCustomNameTag(name);
            entity.setAlwaysRenderNameTag(true);
        }
    }

    /** Turns the plain gear a mob was wearing into a named, enchanted piece that suits its level. */
    void enchant(ItemStack stack, Random rand) {
        boolean armor = stack.getItem() instanceof ItemArmor, bow = stack.getItem() == Items.bow;
        if (!armor && !stack.getItem().isDamageable()) {
            return;
        }
        int power = Math.min(10, 1 + level / 7);
        NBTTagList modifiers = new NBTTagList();
        if (armor) {
            int slot = ((ItemArmor) stack.getItem()).armorType;
            Enchantment[] extras = {Enchantment.respiration, Enchantment.thorns, Enchantment.blastProtection, Enchantment.featherFalling};
            stack.addEnchantment(Enchantment.protection, power);
            stack.addEnchantment(extras[slot], Math.min(5, 1 + power / 2));
            modifiers.appendTag(modifier("generic.maxHealth", 2 + level / 2, 0, slot));
            modifiers.appendTag(modifier("generic.attackDamage", 0.02 + level * 0.002, 1, slot));
            stack.setStackDisplayName((isBoss() ? EnumChatFormatting.GOLD : EnumChatFormatting.AQUA) + title + "'s " + new String[] {"Hood", "Tunic", "Trousers", "Boots"}[slot]);
        } else {
            stack.addEnchantment(bow ? Enchantment.power : Enchantment.sharpness, power);
            if (rand.nextBoolean()) {
                stack.addEnchantment(bow ? Enchantment.flame : Enchantment.fireAspect, 1 + power / 5);
            }
            if (bow) {
                stack.addEnchantment(Enchantment.infinity, 1);
            } else {
                stack.addEnchantment(Enchantment.looting, Math.min(5, power));
                modifiers.appendTag(modifier("generic.attackDamage", 4 + level, 0, 4));
            }
            stack.setStackDisplayName((isBoss() ? EnumChatFormatting.GOLD : EnumChatFormatting.AQUA) + title + "'s " + new ItemStack(stack.getItem()).getDisplayName());
        }
        if (modifiers.tagCount() > 0) {
            stack.getTagCompound().setTag("AttributeModifiers", modifiers);
        }
    }

    private static NBTTagCompound modifier(String attribute, double amount, int operation, int slot) {
        NBTTagCompound tag = new NBTTagCompound();
        tag.setString("AttributeName", attribute);
        tag.setString("Name", attribute);
        tag.setDouble("Amount", amount);
        tag.setInteger("Operation", operation);
        // Pieces worn together need different ids or only one of them counts.
        tag.setLong("UUIDMost", 0x5B1D2E3F4A5B4C6DL + slot);
        tag.setLong("UUIDLeast", -0x7A6B5C4D3E2F1A0BL + attribute.length());
        return tag;
    }

    public static String shorten(int value) {
        return value >= 1000000000 ? String.format("%.2fB", value / 1.0E9F) : value >= 1000000 ? String.format("%.1fM", value / 1000000F) : value >= 10000 ? String.format("%.1fk", value / 1000F) : String.valueOf(value);
    }
}
