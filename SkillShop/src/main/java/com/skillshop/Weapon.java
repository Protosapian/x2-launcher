package com.skillshop;

import com.google.common.collect.Multimap;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.entity.Entity;
import net.minecraft.entity.EntityLiving;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.SharedMonsterAttributes;
import net.minecraft.entity.ai.attributes.AttributeModifier;
import net.minecraft.entity.monster.IMob;
import net.minecraft.entity.passive.EntityVillager;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.entity.projectile.EntityArrow;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.network.play.server.S2CPacketSpawnGlobalEntity;
import net.minecraft.entity.effect.EntityLightningBolt;
import net.minecraft.potion.Potion;
import net.minecraft.potion.PotionEffect;
import net.minecraft.util.AxisAlignedBB;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumParticleTypes;
import net.minecraft.util.MovingObjectPosition;
import net.minecraft.util.Vec3;
import net.minecraft.world.World;
import net.minecraft.world.WorldServer;
import net.minecraftforge.event.entity.living.LivingHurtEvent;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Bows, battleaxes, daggers, spears and staffs. Each tier matches the shop sword of the same tier. */
public final class Weapon extends Item implements Ware {
    public static final int TIERS = Gear.PER_SKILL;
    private static final String[][] NAMES = {
        {"Hunter's Shortbow", "Ranger's Recurve", "Frostwind Bow", "Thornstring", "Emberstring", "Bloodstring", "Stormpiercer", "Worldpiercer", "Titan Longbow", "Comet Bow", "Eventide", "Godforge Bow"},
        {"Militia Axe", "Raider's Axe", "Icebreaker", "Widowmaker", "Magma Cleaver", "Redmaw", "Thunderhead", "Ruinbringer", "Titan Waraxe", "Meteor Cleaver", "Nightfall Axe", "Godforge Waraxe"},
        {"Rusty Shiv", "Cutpurse Dagger", "Icicle Stiletto", "Viper Fang", "Cinder Kris", "Leech Dagger", "Sparkstep Dirk", "Whisper", "Titan Dirk", "Flarefang", "Umbral Fang", "Godforge Dagger"},
        {"Sharpened Pole", "Guard's Spear", "Glacier Pike", "Stinger Spear", "Firebrand Lance", "Crimson Pike", "Skybolt Spear", "Abyss Pike", "Titan Lance", "Sunstrike Lance", "Voidpoint", "Godforge Spear"},
        {"Apprentice Wand", "Willow Staff", "Rime Staff", "Hex Staff", "Ember Staff", "Siphon Staff", "Tempest Staff", "Umbra Staff", "Titan Scepter", "Solar Scepter", "Hollow Scepter", "Godforge Scepter"},
        {"Conscript's Greatsword", "Bronzewake", "Glacierbrand", "Briarcleave", "Emberwake", "Bloodmoon Blade", "Skysunder", "Nightwarden", "Colossus Blade", "Dawnbreak", "Starless Edge", "Godforge Greatsword"},
        {"Kitchen Cutters", "Copper Twins", "Frostbitten Pair", "Viper Twins", "Cinder Sisters", "Leeching Pair", "Stormtwins", "Dusk and Dawn", "Titan Twinblades", "Comet Twins", "Umbral Pair", "Godforge Twinblades"},
        {"Whittled Javelin", "Copper Javelin", "Icefall Javelin", "Stingtail", "Embertail", "Heartseeker", "Thunderlance", "Deepdive", "Titan Javelin", "Meteor Javelin", "Gloomtail", "Godforge Javelin"},
        {"Scribbled Notes", "Traveler's Tome", "Book of Rime", "Hexbound Tome", "Burning Pages", "Crimson Gospel", "Storm Almanac", "Umbral Codex", "Titan Codex", "Solar Hymnal", "Hollow Grimoire", "Godforge Codex"},
        {"Ball and Chain", "Copper Flail", "Hailstone Flail", "Thornball", "Emberball", "Crimson Wrecker", "Thunderball Flail", "Gravewell Flail", "Titan Flail", "Falling Star", "Blackball", "Godforge Flail"},
        {"Field Warscythe", "Copper Warscythe", "Frostreaper", "Venomcrest", "Ashreaper", "Blood Crescent", "Stormreaper", "Soulharvest", "Titan Warscythe", "Sunreaper", "Nightreaper", "Godforge Warscythe"},
        {"Tin Ring", "Copper Chakram", "Icering", "Fangwheel", "Emberwheel", "Crimson Wheel", "Stormwheel", "Hollow Ring", "Titan Chakram", "Sunwheel", "Eclipse Ring", "Godforge Chakram"},
        {"Bamboo Blade", "Copper Katana", "Winter Moon", "Jade Whisper", "Emberfold", "Red Lotus", "Lightning Draw", "Shadowfold", "Titan Katana", "Rising Sun", "Moonless Night", "Godforge Katana"},
    };
    private static final Element[] ELEMENTS = {Element.NONE, Element.NONE, Element.FROST, Element.VENOM, Element.FIRE, Element.LIFE,
        Element.STORM, Element.VOID, Element.STORM, Element.FIRE, Element.VOID, Element.LIFE};
    private static final String ARROW_TAG = "skillshop_weapon", READY_TAG = "skillshop_ready", COMBO_TAG = "skillshop_combo", COMBO_AT_TAG = "skillshop_combo_at";
    private static final Element[] ASCENDED_ELEMENTS = {Element.FIRE, Element.FROST, Element.STORM, Element.LIFE, Element.VOID, Element.VOID, Element.STORM, Element.FIRE, Element.VOID, Element.LIFE,
        Element.FIRE, Element.VENOM, Element.STORM, Element.FROST, Element.FIRE, Element.VENOM, Element.LIFE, Element.STORM, Element.VOID, Element.VOID};
    private static final int BLADE = 2;
    private static final String[] FORGED_NAMES = {"Godslayer", "Worldender", "Worldcleaver"};
    private static final WeaponType[] FORGED_TYPES = {WeaponType.GREATSWORD, WeaponType.BOW, WeaponType.BATTLEAXE};
    private static final Element[] FORGED_ELEMENTS = {Element.FIRE, Element.VOID, Element.LIFE};
    private static final int FORGED_REND = 2500, FIRST_FORGED = WeaponType.ALL.length * (TIERS + ASCENDED.length);
    public static final long FORGE_PRICE = 10000000000L;
    public static final Weapon[] ALL = new Weapon[FIRST_FORGED + FORGED_NAMES.length], FORGED = new Weapon[FORGED_NAMES.length];

    public final String title;
    public final WeaponType type;
    public final int tier;
    public final Element element;
    public final Gear sword;
    public final int damage;
    public final int critChance;
    private final int index;
    private final int ascended;

    private Weapon(WeaponType type, int tier, int index, String title, Element element) {
        this.type = type;
        this.tier = tier;
        this.index = index;
        ascended = tier - TIERS;
        this.title = title;
        this.element = element;
        sword = ascended < 0 ? Gear.at(Skill.COMBAT, tier) : Gear.at(Ware.ascendedBase(ascended), BLADE);
        damage = Math.round((sword.damage + 4) * type.power * (ascended < 0 ? 1 : ascended < MYTHIC ? 1.25F + 0.25F * ascended : 3.5F * (float) Math.pow(1.2, ascended - MYTHIC + 1)));
        critChance = Math.max(0, sword.critChance + type.crit);
        setMaxStackSize(1);
        setFull3D();
        setCreativeTab(CreativeTabs.tabCombat);
        setUnlocalizedName(SkillShop.MODID + "." + Ware.id(title));
    }

    @Override
    public Gear base() {
        return sword;
    }

    @Override
    public String family() {
        return isForged() ? "Forged" : type.family;
    }

    @Override
    public int step() {
        return ascended;
    }

    @Override
    public String title() {
        return title;
    }

    public static void register() {
        for (int i = 0; i < WeaponType.ALL.length * TIERS; i++) {
            add(new Weapon(WeaponType.ALL[i / TIERS], i % TIERS, i, NAMES[i / TIERS][i % TIERS], ELEMENTS[i % TIERS]));
        }
    }

    public static void registerAscended() {
        for (int i = 0; i < WeaponType.ALL.length * ASCENDED.length; i++) {
            WeaponType type = WeaponType.ALL[i / ASCENDED.length];
            int step = i % ASCENDED.length;
            add(new Weapon(type, TIERS + step, WeaponType.ALL.length * TIERS + i, ASCENDED[step] + " " + type.ascended, ASCENDED_ELEMENTS[step]));
        }
        for (int i = 0; i < FORGED.length; i++) {
            add(FORGED[i] = new Weapon(FORGED_TYPES[i], TIERS + ASCENDED.length, FIRST_FORGED + i, FORGED_NAMES[i], FORGED_ELEMENTS[i]));
        }
    }

    public boolean isForged() {
        return index >= FIRST_FORGED;
    }

    /** The Worldeater weapon a forged one is made from. */
    public Weapon source() {
        return ALL[WeaponType.ALL.length * TIERS + type.ordinal() * ASCENDED.length + ASCENDED.length - 1];
    }

    private int rend() {
        return isForged() ? FORGED_REND : level();
    }

    /** How far a player's hits get past the limit monsters put on a single hit. Compared with the monster's level. */
    public static float rend(EntityPlayer player, boolean arrow) {
        Weapon weapon = of(player.getHeldItem());
        Gear gear = Gear.of(player.getHeldItem());
        float held = weapon != null ? weapon.rend() : gear != null && gear.skill == Skill.COMBAT ? gear.level : 0;
        Armor set = Armor.fullSet(player);
        // Bows land up to three arrows at once and fire faster than a sword can hit.
        return (held + (set == null ? 0 : set.rend())) * (arrow && weapon != null && weapon.type == WeaponType.BOW ? 0.25F : 1);
    }

    private static void add(Weapon weapon) {
        ALL[weapon.index] = weapon;
        GameRegistry.registerItem(weapon, Ware.id(weapon.title));
        Ware.ALL.add(weapon);
    }

    @Override
    public int level() {
        return ascended < 0 ? sword.level : ASCENDED_LEVELS[Math.min(ascended, ASCENDED_LEVELS.length - 1)];
    }

    @Override
    public int price() {
        return ascended < 0 ? sword.price : ASCENDED_PRICES[Math.min(ascended, ASCENDED_PRICES.length - 1)];
    }

    public static Weapon of(ItemStack stack) {
        return stack != null && stack.getItem() instanceof Weapon ? (Weapon) stack.getItem() : null;
    }

    private int mana() {
        return type.mana == 0 ? 0 : type.mana + tier * 2;
    }

    @Override
    public String getItemStackDisplayName(ItemStack stack) {
        return isForged() ? EnumChatFormatting.GOLD + title : title;
    }

    @Override
    public boolean hasEffect(ItemStack stack) {
        return tier >= TIERS - 1 || super.hasEffect(stack);
    }

    @Override
    public Multimap<String, AttributeModifier> getAttributeModifiers(ItemStack stack) {
        Multimap<String, AttributeModifier> modifiers = super.getAttributeModifiers(stack);
        modifiers.put(SharedMonsterAttributes.attackDamage.getAttributeUnlocalizedName(),
                new AttributeModifier(itemModifierUUID, "Weapon modifier", type == WeaponType.BOW || type == WeaponType.STAFF || type == WeaponType.TOME ? damage / 4F : damage - 1, 0));
        return modifiers;
    }

    @Override
    public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer player) {
        if (world.isRemote) {
            if (type == WeaponType.SPEAR && player.onGround) {
                player.swingItem();
            }
            return stack;
        }
        long now = world.getTotalWorldTime();
        if (now < player.getEntityData().getLong(READY_TAG) && player.getEntityData().getLong(READY_TAG) - now < 100) {
            return stack;
        }
        EntityLivingBase target = type == WeaponType.DAGGER ? first(aimed(player, 14)) : type == WeaponType.CHAKRAM ? first(aimed(player, 24)) : null;
        if ((type == WeaponType.DAGGER || type == WeaponType.CHAKRAM) && target == null) {
            return stack;
        }
        if (!player.capabilities.isCreativeMode && mana() > 0 && !SkillData.spendMana((EntityPlayerMP) player, mana())) {
            player.getEntityData().setLong(READY_TAG, now + 10);
            world.playSoundAtEntity(player, "note.bass", 0.6F, 0.6F);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.RED + "Not enough mana! " + type.ability + " costs " + mana() + "."));
            return stack;
        }
        player.getEntityData().setLong(READY_TAG, now + (type == WeaponType.BOW ? 7 : type == WeaponType.STAFF ? 8 : type == WeaponType.JAVELIN || type == WeaponType.CHAKRAM ? 14 : 20));
        switch (type) {
            case BOW:
                for (int i = 0; i < (tier >= 6 ? 3 : 1); i++) {
                    EntityArrow arrow = new EntityArrow(world, player, 1.6F);
                    double spread = (i == 0 ? 0 : i == 1 ? 1 : -1) * Math.toRadians(5), x = arrow.motionX;
                    arrow.motionX = x * Math.cos(spread) - arrow.motionZ * Math.sin(spread);
                    arrow.motionZ = x * Math.sin(spread) + arrow.motionZ * Math.cos(spread);
                    arrow.canBePickedUp = 2;
                    arrow.getEntityData().setInteger(ARROW_TAG, index + 1);
                    world.spawnEntityInWorld(arrow);
                }
                world.playSoundAtEntity(player, "random.bow", 0.8F, 1.2F);
                break;
            case BATTLEAXE:
                Abilities.blast((EntityPlayerMP) player, roll(player), 5);
                break;
            case DAGGER:
                Vec3 behind = target.getLookVec();
                double length = Math.max(0.01, Math.hypot(behind.xCoord, behind.zCoord));
                double toX = target.posX - behind.xCoord / length * 1.4, toZ = target.posZ - behind.zCoord / length * 1.4;
                boolean open = world.getCollidingBoundingBoxes(player, player.getEntityBoundingBox().offset(toX - player.posX, target.posY + 0.1 - player.posY, toZ - player.posZ)).isEmpty();
                particles(world, player.getPositionVector().addVector(0, 1, 0), 20);
                ((EntityPlayerMP) player).playerNetServerHandler.setPlayerLocation(open ? toX : target.posX, target.posY + 0.1, open ? toZ : target.posZ, target.rotationYawHead, 10);
                player.fallDistance = 0;
                world.playSoundAtEntity(player, "mob.endermen.portal", 0.7F, 1.6F);
                break;
            case SPEAR:
                Vec3 look = player.getLookVec();
                player.motionX = look.xCoord * 1.5;
                player.motionY = Math.max(0.3, look.yCoord * 0.8);
                player.motionZ = look.zCoord * 1.5;
                player.velocityChanged = true;
                player.fallDistance = -6;
                world.playSoundAtEntity(player, "mob.enderdragon.wings", 0.6F, 1.6F);
                break;
            case GREATSWORD:
                Vec3 ahead = player.getLookVec();
                for (EntityLivingBase other : monsters(player, player.getPositionVector(), 9)) {
                    double ox = other.posX - player.posX, oz = other.posZ - player.posZ;
                    if ((ox * ahead.xCoord + oz * ahead.zCoord) / Math.max(0.01, Math.hypot(ox, oz) * Math.hypot(ahead.xCoord, ahead.zCoord)) > 0.55) {
                        cut(player, other, 1.3F);
                    }
                }
                for (int i = 0; i < 27; i++) {
                    double angle = Math.toRadians(player.rotationYaw + (i % 9 - 4) * 12), far = 3 + i / 9 * 2.5;
                    particles(world, player.getPositionVector().addVector(-Math.sin(angle) * far, 1.1, Math.cos(angle) * far), 3);
                }
                world.playSoundAtEntity(player, "mob.irongolem.throw", 0.8F, 0.7F);
                break;
            case TWINBLADES:
                for (EntityLivingBase other : monsters(player, player.getPositionVector(), 4)) {
                    cut(player, other, 0.9F);
                    cut(player, other, 0.9F);
                }
                for (int i = 0; i < 24; i++) {
                    particles(world, player.getPositionVector().addVector(Math.cos(i * Math.PI / 12) * 3, 0.4 + i % 4 * 0.4, Math.sin(i * Math.PI / 12) * 3), 2);
                }
                world.playSoundAtEntity(player, "mob.sheep.shear", 0.9F, 0.8F);
                break;
            case JAVELIN:
                EntityArrow thrown = new EntityArrow(world, player, 2.4F);
                thrown.canBePickedUp = 2;
                thrown.getEntityData().setInteger(ARROW_TAG, index + 1);
                world.spawnEntityInWorld(thrown);
                world.playSoundAtEntity(player, "mob.irongolem.throw", 0.5F, 1.6F);
                break;
            case TOME:
                target = first(aimed(player, 24));
                Vec3 spot = target == null ? reach(player, 24) : target.getPositionVector();
                for (int i = 0; i < 28; i++) {
                    double angle = i * 2.4, far = Math.sqrt(i / 28.0) * 4;
                    particles(world, spot.addVector(Math.cos(angle) * far, 0.3 + i % 7 * 0.7, Math.sin(angle) * far), 4);
                }
                for (EntityLivingBase other : monsters(player, spot, 4)) {
                    cut(player, other, 1);
                }
                world.playSoundEffect(spot.xCoord, spot.yCoord, spot.zCoord, "fireworks.blast", 1, 0.8F);
                break;
            case FLAIL:
                for (EntityLivingBase other : monsters(player, player.getPositionVector(), 7)) {
                    cut(player, other, 1.1F);
                    double dx = player.posX - other.posX, dz = player.posZ - other.posZ, gap = Math.hypot(dx, dz);
                    if (gap > 2) {
                        other.addVelocity(dx * 0.22, 0.25, dz * 0.22);
                    }
                }
                for (int i = 0; i < 40; i++) {
                    particles(world, player.getPositionVector().addVector(Math.cos(i * Math.PI / 10) * (7 - i / 10 * 1.5), 0.5, Math.sin(i * Math.PI / 10) * (7 - i / 10 * 1.5)), 2);
                }
                world.playSoundAtEntity(player, "random.anvil_land", 0.4F, 0.7F);
                break;
            case WARSCYTHE:
                List<EntityLivingBase> reaped = monsters(player, player.getPositionVector(), 6);
                for (EntityLivingBase other : reaped) {
                    cut(player, other, 1.2F);
                }
                player.heal(player.getMaxHealth() * 0.04F * Math.min(10, reaped.size()));
                for (int i = 0; i < 48; i++) {
                    particles(world, player.getPositionVector().addVector(Math.cos(i * Math.PI / 24) * (4 + i % 3), 0.9 + i % 3 * 0.15, Math.sin(i * Math.PI / 24) * (4 + i % 3)), 2);
                }
                world.playSoundAtEntity(player, "mob.irongolem.throw", 0.8F, 0.5F);
                break;
            case CHAKRAM:
                Vec3 from = player.getPositionEyes(1);
                List<EntityLivingBase> struck = new ArrayList<>();
                while (target != null && struck.size() < 6) {
                    Vec3 to = target.getPositionVector().addVector(0, target.height / 2, 0);
                    for (double d = 0; d < 1; d += 0.6 / Math.max(1, from.distanceTo(to))) {
                        particles(world, from.addVector((to.xCoord - from.xCoord) * d, (to.yCoord - from.yCoord) * d, (to.zCoord - from.zCoord) * d), 2);
                    }
                    cut(player, target, 1.3F);
                    struck.add(target);
                    EntityLivingBase last = target;
                    target = monsters(player, last.getPositionVector(), 8).stream().filter(other -> !struck.contains(other)).min((a, b) -> Double.compare(a.getDistanceSqToEntity(last), b.getDistanceSqToEntity(last))).orElse(null);
                    from = to;
                }
                world.playSoundAtEntity(player, "random.bow", 0.8F, 1.8F);
                break;
            case KATANA:
                Vec3 dash = player.getLookVec();
                double flat = Math.max(0.01, Math.hypot(dash.xCoord, dash.zCoord)), dirX = dash.xCoord / flat, dirZ = dash.zCoord / flat;
                for (EntityLivingBase other : monsters(player, player.getPositionVector(), 9)) {
                    double ox = other.posX - player.posX, oz = other.posZ - player.posZ;
                    if (ox * dirX + oz * dirZ > -1 && Math.abs(ox * dirZ - oz * dirX) < 1.8) {
                        cut(player, other, 2);
                    }
                }
                for (int i = 0; i < 18; i++) {
                    particles(world, player.getPositionVector().addVector(dirX * i / 2, 1, dirZ * i / 2), 3);
                }
                player.motionX = dirX * 1.9;
                player.motionY = 0.2;
                player.motionZ = dirZ * 1.9;
                player.velocityChanged = true;
                player.fallDistance = -4;
                world.playSoundAtEntity(player, "mob.enderdragon.wings", 0.6F, 2);
                break;
            default:
                Vec3 eye = player.getPositionEyes(1), end = reach(player, 28);
                target = first(aimed(player, 28));
                double distance = target == null ? eye.distanceTo(end) : eye.distanceTo(target.getPositionEyes(1));
                Vec3 aim = player.getLookVec();
                for (double d = 1.5; d < distance; d += 0.7) {
                    particles(world, eye.addVector(aim.xCoord * d, aim.yCoord * d - 0.15, aim.zCoord * d), 2);
                }
                world.playSoundAtEntity(player, "mob.ghast.fireball", 0.4F, 1.7F);
                if (target != null) {
                    float amount = strike(player, target, roll(player));
                    target.hurtResistantTime = 0;
                    target.attackEntityFrom(Abilities.source((EntityPlayerMP) player), amount);
                }
        }
        return stack;
    }

    private static List<EntityLivingBase> monsters(EntityPlayer player, Vec3 at, double radius) {
        List<EntityLivingBase> found = player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class,
                new AxisAlignedBB(at.xCoord - radius, at.yCoord - 3, at.zCoord - radius, at.xCoord + radius, at.yCoord + 4, at.zCoord + radius));
        found.removeIf(entity -> !(entity instanceof IMob) || !entity.isEntityAlive() || Math.hypot(entity.posX - at.xCoord, entity.posZ - at.zCoord) > radius);
        return found;
    }

    private void cut(EntityPlayer player, EntityLivingBase target, float share) {
        float amount = strike(player, target, roll(player) * share);
        target.hurtResistantTime = 0;
        target.attackEntityFrom(Abilities.source((EntityPlayerMP) player), amount);
    }

    /** Hits landed in a row, this one included. Two seconds without one start it over. */
    private static int combo(EntityPlayer player) {
        long now = player.worldObj.getTotalWorldTime(), last = player.getEntityData().getLong(COMBO_AT_TAG);
        int combo = now >= last && now - last < 40 ? player.getEntityData().getInteger(COMBO_TAG) + 1 : 1;
        player.getEntityData().setInteger(COMBO_TAG, combo);
        player.getEntityData().setLong(COMBO_AT_TAG, now);
        return combo;
    }

    private void particles(World world, Vec3 at, int count) {
        double speed = element == Element.LIFE ? 0 : 0.02;
        ((WorldServer) world).spawnParticle(element.particle, at.xCoord, at.yCoord, at.zCoord, count, 0.06, 0.06, 0.06, speed);
    }

    static Vec3 reach(EntityPlayer player, double range) {
        Vec3 eye = player.getPositionEyes(1), look = player.getLookVec(), end = eye.addVector(look.xCoord * range, look.yCoord * range, look.zCoord * range);
        MovingObjectPosition wall = player.worldObj.rayTraceBlocks(eye, end, false, true, false);
        return wall == null ? end : wall.hitVec;
    }

    /** Creatures under the crosshair, nearest first. */
    private static List<EntityLivingBase> aimed(EntityPlayer player, double range) {
        Vec3 eye = player.getPositionEyes(1), end = reach(player, range);
        List<EntityLivingBase> found = new ArrayList<>();
        for (EntityLiving entity : player.worldObj.getEntitiesWithinAABB(EntityLiving.class, player.getEntityBoundingBox().expand(range, range, range))) {
            if (!(entity instanceof EntityVillager) && entity.isEntityAlive()
                    && entity.getEntityBoundingBox().expand(0.4, 0.4, 0.4).calculateIntercept(eye, end) != null) {
                found.add(entity);
            }
        }
        found.sort((a, b) -> Double.compare(a.getDistanceSqToEntity(player), b.getDistanceSqToEntity(player)));
        return found;
    }

    private static EntityLivingBase first(List<EntityLivingBase> entities) {
        return entities.isEmpty() ? null : entities.get(0);
    }

    private float roll(EntityPlayer player) {
        return damage * (1 + sword.strength / 100F) * (player.getRNG().nextInt(100) < critChance ? 1 + sword.critDamage / 100F : 1);
    }

    /** Applies the weapon's element and returns the changed damage. */
    private float strike(EntityPlayer player, EntityLivingBase victim, float amount) {
        switch (element) {
            case FROST:
                victim.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 60, 2));
                break;
            case VENOM:
                victim.addPotionEffect(new PotionEffect(Potion.poison.id, 100, 1));
                victim.addPotionEffect(new PotionEffect(Potion.weakness.id, 100, 0));
                break;
            case FIRE:
                victim.setFire(4);
                amount *= 1.1F;
                break;
            case LIFE:
                player.heal(Math.min(amount * 0.05F, player.getMaxHealth() * 0.15F));
                break;
            case STORM:
                if (player.getRNG().nextInt(5) == 0) {
                    amount *= 2;
                    // Built below the world so its constructor finds no loaded area to set fire in.
                    EntityLightningBolt bolt = new EntityLightningBolt(victim.worldObj, victim.posX, -64, victim.posZ);
                    bolt.setPosition(victim.posX, victim.posY, victim.posZ);
                    ((EntityPlayerMP) player).mcServer.getConfigurationManager().sendToAllNear(victim.posX, victim.posY, victim.posZ, 64, victim.dimension, new S2CPacketSpawnGlobalEntity(bolt));
                }
                break;
            case VOID:
                if (player.getRNG().nextInt(100) < 12) {
                    amount *= 3;
                    ((WorldServer) victim.worldObj).spawnParticle(EnumParticleTypes.PORTAL, victim.posX, victim.posY + 1, victim.posZ, 60, 0.3, 0.6, 0.3, 0.6);
                    victim.worldObj.playSoundAtEntity(victim, "mob.endermen.portal", 0.5F, 0.7F);
                }
                break;
            default:
                break;
        }
        return amount;
    }

    static void onHurt(LivingHurtEvent event, EntityPlayer player) {
        EntityLivingBase victim = event.entityLiving;
        Entity direct = event.source.getSourceOfDamage();
        int shot = direct instanceof EntityArrow ? direct.getEntityData().getInteger(ARROW_TAG) : 0;
        float skill = 1 + SkillData.level(player, Skill.COMBAT) * 0.02F;
        if (shot > 0) {
            Weapon bow = ALL[shot - 1];
            event.ammount = bow.strike(player, victim, bow.roll(player)) * skill * (bow.type == WeaponType.JAVELIN ? 2.5F : 1);
            if (bow.type == WeaponType.JAVELIN) {
                bow.particles(victim.worldObj, victim.getPositionVector().addVector(0, 1, 0), 30);
                for (EntityLivingBase other : monsters(player, victim.getPositionVector(), 3)) {
                    if (other != victim) {
                        bow.cut(player, other, 1.2F);
                    }
                }
            }
            // Lets every arrow of a volley count instead of only the first.
            victim.hurtResistantTime = 0;
            return;
        }
        Weapon weapon = of(player.getHeldItem());
        if (weapon == null || direct != player || event.source.getDamageType().equals(Abilities.DAMAGE_TYPE) || event.source.isExplosion()) {
            return;
        }
        event.ammount *= weapon.roll(player) / weapon.damage;
        if (weapon.type == WeaponType.DAGGER) {
            Vec3 facing = victim.getLookVec();
            if (facing.xCoord * (victim.posX - player.posX) + facing.zCoord * (victim.posZ - player.posZ) > 0) {
                event.ammount *= 2;
                player.onCriticalHit(victim);
            }
        }
        if (weapon.type == WeaponType.TWINBLADES) {
            event.ammount *= 1 + 0.08F * Math.min(10, combo(player) - 1);
        } else if (weapon.type == WeaponType.GREATSWORD && combo(player) % 3 == 0) {
            event.ammount *= 2.5F;
            player.onCriticalHit(victim);
        }
        if (weapon.type == WeaponType.FLAIL) {
            victim.addPotionEffect(new PotionEffect(Potion.moveSlowdown.id, 30, 3));
        }
        event.ammount = weapon.strike(player, victim, event.ammount);
        if (weapon.type != WeaponType.BATTLEAXE && weapon.type != WeaponType.WARSCYTHE && weapon.type != WeaponType.SPEAR) {
            return;
        }
        List<EntityLivingBase> others = weapon.type == WeaponType.SPEAR ? aimed(player, 8)
                : player.worldObj.getEntitiesWithinAABB(EntityLivingBase.class, victim.getEntityBoundingBox().expand(3, 1.5, 3));
        for (EntityLivingBase other : others) {
            if (other != victim && other instanceof IMob) {
                other.attackEntityFrom(Abilities.source((EntityPlayerMP) player), event.ammount / skill * (weapon.type == WeaponType.SPEAR ? 0.8F : 0.5F));
            }
        }
    }

    @Override
    public List<String> lore() {
        List<String> lines = new ArrayList<>();
        lines.add(EnumChatFormatting.GRAY + "Damage: " + EnumChatFormatting.RED + "+" + damage);
        if (sword.strength > 0) {
            lines.add(EnumChatFormatting.GRAY + "Strength: " + EnumChatFormatting.RED + "+" + sword.strength + "%");
        }
        lines.add(EnumChatFormatting.GRAY + "Crit Chance: " + EnumChatFormatting.BLUE + "+" + critChance + "%");
        if (sword.critDamage > 0) {
            lines.add(EnumChatFormatting.GRAY + "Crit Damage: " + EnumChatFormatting.BLUE + "+" + sword.critDamage + "%");
        }
        lines.add(EnumChatFormatting.GRAY + "Rend: " + EnumChatFormatting.GOLD + "+" + rend());
        lines.add("");
        lines.add(EnumChatFormatting.GOLD + "Ability: " + type.ability + EnumChatFormatting.YELLOW + EnumChatFormatting.BOLD + " RIGHT CLICK");
        Gear.wrap(lines, type.text + (type == WeaponType.BOW && tier >= 6 ? " Fires three arrows at once." : ""));
        if (mana() > 0) {
            lines.add(EnumChatFormatting.DARK_GRAY + "Mana Cost: " + EnumChatFormatting.DARK_AQUA + mana());
        }
        if (element != Element.NONE) {
            lines.add("");
            lines.add(EnumChatFormatting.GOLD + "Perk: " + element.chat + element.title);
            Gear.wrap(lines, element.text);
        }
        lines.add("");
        lines.add(sword.rarity.chat + "" + EnumChatFormatting.BOLD + sword.rarity.name() + " " + type.title);
        return lines;
    }
}
