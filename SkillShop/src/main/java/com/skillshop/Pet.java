package com.skillshop;

import com.skillshop.world.Field;
import com.skillshop.world.Mob;
import com.skillshop.world.Realm;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.WeakHashMap;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.potion.Potion;
import net.minecraft.potion.PotionEffect;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.world.World;

/** Companions. The ones a player owns and their XP sit in the field tag, so profiles and the client get them for free. */
public enum Pet {
    GRAVEL_GRUB("Gravel Grub", Rarity.COMMON, Skill.MINING, 1, 2500, null, 0, "", null, 0, Boost.MINING_SPEED, 15, Boost.MINING_XP, 10),
    QUARRY_BAT("Quarry Bat", Rarity.UNCOMMON, Skill.MINING, 15, 40000, null, 0, "", Potion.nightVision, 0, Boost.MINING_SPEED, 20, Boost.DUST, 25),
    PEBBLE_GOLEM("Pebble Golem", Rarity.EPIC, Skill.MINING, 75, 3000000, null, 0, "", null, 0, Boost.MINING_SPEED, 30, Boost.DUST, 35, Boost.TOUGHNESS, 15),
    GEODE_SLIME("Geode Slime", Rarity.LEGENDARY, Skill.MINING, 1, 0, null, 1500, "Sometimes hides inside a gem you cut", null, 0, Boost.GEM_COINS, 50, Boost.MINING_SPEED, 30, Boost.MINING_XP, 30),
    GEMSCALE_WYRM("Gemscale Wyrm", Rarity.COSMIC, Skill.MINING, 300, 400000000, null, 0, "", Potion.digSpeed, 0, Boost.GEM_COINS, 100, Boost.MINING_SPEED, 60, Boost.DUST, 60),
    BARN_HEN("Barn Hen", Rarity.COMMON, Skill.FARMING, 1, 2500, null, 0, "", null, 0, Boost.FARMING_XP, 15, Boost.CROP_COINS, 1),
    CLOVER_RABBIT("Clover Rabbit", Rarity.UNCOMMON, Skill.FARMING, 15, 40000, null, 0, "", Potion.moveSpeed, 0, Boost.FARMING_XP, 15, Boost.POLLEN, 25),
    TRUFFLE_PIG("Truffle Pig", Rarity.RARE, Skill.FARMING, 1, 0, null, 8000, "Sometimes follows you out of a field you harvest", null, 0, Boost.POLLEN, 35, Boost.CROP_COINS, 3),
    MEADOW_COW("Meadow Cow", Rarity.EPIC, Skill.FARMING, 75, 3000000, null, 0, "", null, 0, Boost.CROP_COINS, 4, Boost.FARMING_XP, 35, Boost.HEALTH, 10),
    SUNMANE("Sunmane", Rarity.MYTHIC, Skill.FARMING, 200, 60000000, null, 0, "", Potion.moveSpeed, 1, Boost.REGROWTH, 25, Boost.FARMING_XP, 60, Boost.POLLEN, 50),
    TIMBER_WOLF("Timber Wolf", Rarity.UNCOMMON, Skill.COMBAT, 15, 40000, null, 0, "", null, 0, Boost.DAMAGE, 15, Boost.BITE, 25),
    BARROW_HOUND("Barrow Hound", Rarity.RARE, Skill.COMBAT, 1, 0, Mob.MORVANE, 12, "", null, 0, Boost.DAMAGE, 18, Boost.HEALTH, 15, Boost.KILL_COINS, 10),
    SPIDERLING("Webspire Spiderling", Rarity.RARE, Skill.COMBAT, 1, 0, Mob.BROOD, 12, "", null, 0, Boost.DAMAGE, 20, Boost.BITE, 40),
    FEN_CAT("Fen Cat", Rarity.EPIC, Skill.COMBAT, 1, 0, Mob.HAG, 15, "", Potion.nightVision, 0, Boost.MANA, 30, Boost.DAMAGE, 22, Boost.COMBAT_XP, 25),
    CINDERLING("Cinderling", Rarity.LEGENDARY, Skill.COMBAT, 1, 0, Mob.CINDER_KING, 18, "", Potion.fireResistance, 0, Boost.DAMAGE, 35, Boost.BITE, 70),
    GILDED_SCARAB("Gilded Scarab", Rarity.LEGENDARY, Skill.COMBAT, 1, 0, Mob.KHAMET, 18, "", null, 0, Boost.KILL_COINS, 40, Boost.DAMAGE, 28, Boost.TOUGHNESS, 15),
    HOLLOW_STALKER("Hollow Stalker", Rarity.MYTHIC, Skill.COMBAT, 1, 0, Mob.VOIDWARDEN, 20, "", null, 0, Boost.DAMAGE, 50, Boost.BITE, 90, Boost.COMBAT_XP, 30),
    FALLEN_STARLET("Fallen Starlet", Rarity.COSMIC, Skill.COMBAT, 1, 0, Mob.ASTRAEON, 25, "", Potion.regeneration, 0, Boost.DAMAGE, 75, Boost.HEALTH, 40, Boost.TOUGHNESS, 25),
    CINDER_DRAGON("Cinder Dragon", Rarity.INFINITE, Skill.COMBAT, 400, 1500000000, null, 0, "", Potion.fireResistance, 0, Boost.DAMAGE, 100, Boost.BITE, 150, Boost.SKILL_XP, 50),
    GROVE_OCELOT("Grove Ocelot", Rarity.RARE, Skill.FORAGING, 1, 0, null, 1200, "Sometimes jumps out of a tree you chop", Potion.moveSpeed, 0, Boost.FORAGING_XP, 40, Boost.DAMAGE, 10),
    HARBOR_SQUID("Harbor Squid", Rarity.UNCOMMON, Skill.FISHING, 10, 40000, null, 0, "", Potion.waterBreathing, 0, Boost.FISHING_XP, 40, Boost.MANA, 15);

    /** What a pet gives, in percent unless the text says otherwise. */
    public enum Boost {
        MINING_SPEED("+%s%% mining speed"), DUST("+%s%% Dust"), GEM_COINS("+%s%% coins from every gem"),
        POLLEN("+%s%% Pollen"), CROP_COINS("+%s coins for every crop"), REGROWTH("Crops grow back %s%% sooner"),
        DAMAGE("+%s%% damage to mobs"), BITE("Adds %s%% to a hit every 3 seconds"), HEALTH("+%s%% health"), TOUGHNESS("%s%% less damage taken"),
        MANA("+%s%% mana"), KILL_COINS("+%s%% coins from mobs"),
        MINING_XP("+%s%% Mining XP"), FARMING_XP("+%s%% Farming XP"), COMBAT_XP("+%s%% Combat XP"), FORAGING_XP("+%s%% Foraging XP"), FISHING_XP("+%s%% Fishing XP"), SKILL_XP("+%s%% XP in every skill");

        private final String text;

        Boost(String text) {
            this.text = text;
        }
    }

    public static final Pet[] ALL = values();
    public static final int MAX_LEVEL = 100, AURA_LEVEL = 10;
    private static final int STRIKE_COOLDOWN = 60, SPARE_LEVELS = 10;
    private static final String OWNED = "pets", ACTIVE = "pet", STRIKE_TAG = "skillshop_pet_strike";
    private static final Map<EntityPlayer, PetEntity> OUT = new WeakHashMap<EntityPlayer, PetEntity>();

    public final String title;
    public final Rarity rarity;
    public final Skill skill;
    /** Skill level needed to buy it. */
    public final int level;
    /** Zero for pets that have to be found. */
    public final int price;
    public final Mob boss;
    /** One in this many kills, gems, logs or crops. */
    public final int odds;
    private final String source;
    private final Potion aura;
    private final int auraPower;
    private final Boost[] boosts;
    private final int[] most;

    Pet(String title, Rarity rarity, Skill skill, int level, int price, Mob boss, int odds, String source, Potion aura, int auraPower, Object... boosts) {
        this.title = title;
        this.rarity = rarity;
        this.skill = skill;
        this.level = level;
        this.price = price;
        this.boss = boss;
        this.odds = odds;
        this.source = source;
        this.aura = aura;
        this.auraPower = auraPower;
        this.boosts = new Boost[boosts.length / 2];
        most = new int[boosts.length / 2];
        for (int i = 0; i < most.length; i++) {
            this.boosts[i] = (Boost) boosts[i * 2];
            most[i] = (Integer) boosts[i * 2 + 1];
        }
    }

    private int growth() {
        switch (rarity) {
            case COMMON:
                return 1;
            case UNCOMMON:
                return 3;
            case RARE:
                return 8;
            case EPIC:
                return 25;
            case LEGENDARY:
                return 60;
            case MYTHIC:
                return 150;
            case COSMIC:
                return 400;
            default:
                return 1000;
        }
    }

    public int xpToNext(int level) {
        return growth() * (40 + level * level * 3 / 5);
    }

    private int xpFor(int level) {
        int total = 0;
        for (int i = 1; i < level; i++) {
            total += xpToNext(i);
        }
        return total;
    }

    private int level(int xp) {
        int level = 1;
        for (int left = xp; level < MAX_LEVEL && left >= xpToNext(level); level++) {
            left -= xpToNext(level);
        }
        return level;
    }

    public boolean owned(NBTTagCompound field) {
        return field.getCompoundTag(OWNED).hasKey(name());
    }

    public int level(NBTTagCompound field) {
        return level(field.getCompoundTag(OWNED).getInteger(name()));
    }

    /** XP gained since the last level. */
    public int progress(NBTTagCompound field) {
        return field.getCompoundTag(OWNED).getInteger(name()) - xpFor(level(field));
    }

    public static Pet active(NBTTagCompound field) {
        return field.getString(ACTIVE).isEmpty() ? null : valueOf(field.getString(ACTIVE));
    }

    private static double grown(int most, int level) {
        return most * (0.2 + 0.8 * level / MAX_LEVEL);
    }

    public static double bonus(EntityPlayer player, Boost boost) {
        NBTTagCompound field = Field.of(player);
        Pet pet = active(field);
        if (pet == null) {
            return 0;
        }
        for (int i = 0; i < pet.boosts.length; i++) {
            if (pet.boosts[i] == boost) {
                return grown(pet.most[i], pet.level(field));
            }
        }
        return 0;
    }

    static double xpBonus(EntityPlayer player, Skill skill) {
        return (bonus(player, Boost.SKILL_XP) + (skill == Skill.DIGGING ? 0 : bonus(player, Boost.valueOf(skill.name() + "_XP")))) / 100;
    }

    public List<String> perks(int level) {
        List<String> lines = new ArrayList<String>();
        for (int i = 0; i < boosts.length; i++) {
            double value = grown(most[i], level);
            lines.add(String.format(boosts[i].text, most[i] < 10 ? String.format("%.1f", value) : String.valueOf((int) value)));
        }
        if (aura != null) {
            lines.add(aura == Potion.nightVision ? "Night vision" : aura == Potion.fireResistance ? "Immune to fire" : aura == Potion.waterBreathing ? "Breathe underwater" : aura == Potion.digSpeed ? "Haste I"
                    : aura == Potion.regeneration ? "Regeneration I" : auraPower == 0 ? "Speed I" : "Speed II");
        }
        return lines;
    }

    public boolean hasAura() {
        return aura != null;
    }

    public String source() {
        return price > 0 ? "Sold by Juniper at " + skill.title + " level " + level : boss != null ? "1 in " + odds + " from " + boss.title : source;
    }

    public int treatPrice(int level) {
        return (int) Math.max(50, xpToNext(level) * 0.6 * Math.sqrt(growth()));
    }

    static void train(EntityPlayerMP player, Skill skill, int xp) {
        Pet pet = active(Field.of(player));
        if (pet != null) {
            pet.gain(player, skill == pet.skill ? xp : Math.max(1, xp / 4));
        }
    }

    void gain(EntityPlayerMP player, int xp) {
        NBTTagCompound owned = Field.of(player).getCompoundTag(OWNED);
        int before = owned.getInteger(name()), level = level(before);
        if (level >= MAX_LEVEL) {
            return;
        }
        int after = (int) Math.min(xpFor(MAX_LEVEL), (long) before + xp), next = level(after);
        owned.setInteger(name(), after);
        if (next / 5 > level / 5) {
            player.addChatMessage(new ChatComponentText(rarity.chat + title + EnumChatFormatting.GREEN + " is now level " + next + (next == MAX_LEVEL ? ", fully grown!" : "!")));
            player.worldObj.playSoundAtEntity(player, "random.levelup", 0.4F, 1.9F);
        }
        Realm.sync(player);
    }

    public void grant(EntityPlayerMP player) {
        NBTTagCompound field = Field.of(player);
        if (owned(field)) {
            int level = level(field);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.LIGHT_PURPLE + "Another " + rarity.chat + title + EnumChatFormatting.LIGHT_PURPLE + "! Yours learns from it."));
            gain(player, xpFor(Math.min(MAX_LEVEL, level + SPARE_LEVELS)) - xpFor(level));
            return;
        }
        Realm.count(player, null, "pet", 1);
        if (!field.hasKey(OWNED)) {
            field.setTag(OWNED, new NBTTagCompound());
        }
        field.getCompoundTag(OWNED).setInteger(name(), 0);
        if (active(field) == null) {
            field.setString(ACTIVE, name());
        }
        player.addChatMessage(new ChatComponentText(EnumChatFormatting.GOLD + "" + EnumChatFormatting.BOLD + "NEW PET! " + rarity.chat + title + EnumChatFormatting.GRAY + " Open the Pets page in the K menu."));
        player.worldObj.playSoundAtEntity(player, "random.levelup", 1, 1.5F);
        Realm.sync(player);
    }

    /** @param tries how many chances this one action counts for */
    public void find(EntityPlayerMP player, int tries) {
        if (player.getRNG().nextInt(odds) < tries) {
            grant(player);
        }
    }

    public void buy(EntityPlayerMP player) {
        if (price > 0 && !owned(Field.of(player)) && SkillData.coins(player) >= price && SkillData.level(player, skill) >= level) {
            SkillData.setCoins(player, SkillData.coins(player) - price);
            grant(player);
        }
    }

    public void feed(EntityPlayerMP player) {
        NBTTagCompound field = Field.of(player);
        int level = level(field), cost = treatPrice(level);
        if (owned(field) && level < MAX_LEVEL && SkillData.coins(player) >= cost) {
            SkillData.setCoins(player, SkillData.coins(player) - cost);
            gain(player, xpToNext(level));
            player.worldObj.playSoundAtEntity(player, "random.eat", 0.6F, 1.2F);
        }
    }

    /** Calls the pet, or sends it home if it is already out. */
    public void call(EntityPlayerMP player) {
        NBTTagCompound field = Field.of(player);
        if (owned(field)) {
            field.setString(ACTIVE, active(field) == this ? "" : name());
            Realm.count(player, null, "pet", 1);
            player.worldObj.playSoundAtEntity(player, "random.pop", 0.5F, 1.4F);
            Realm.sync(player);
        }
    }

    /** Sandbox only. */
    public static void grantAll(EntityPlayerMP player) {
        NBTTagCompound owned = new NBTTagCompound();
        for (Pet pet : ALL) {
            owned.setInteger(pet.name(), pet.xpFor(MAX_LEVEL));
        }
        Field.of(player).setTag(OWNED, owned);
        Realm.sync(player);
    }

    /** Extra share of this hit. The pet joins in once every few seconds. */
    static float strike(EntityPlayer player) {
        double bite = bonus(player, Boost.BITE);
        long now = player.worldObj.getTotalWorldTime(), ready = player.getEntityData().getLong(STRIKE_TAG);
        if (bite == 0 || now < ready && ready - now <= STRIKE_COOLDOWN) {
            return 0;
        }
        player.getEntityData().setLong(STRIKE_TAG, now + STRIKE_COOLDOWN);
        if (OUT.containsKey(player)) {
            player.worldObj.setEntityState(OUT.get(player), PetEntity.LUNGE);
        }
        return (float) bite / 100;
    }

    /** Keeps the right pet at the player's side and its aura running. */
    static void tend(EntityPlayerMP player) {
        NBTTagCompound field = Field.of(player);
        Pet pet = active(field);
        int level = pet == null ? 0 : pet.level(field);
        World world = player.worldObj;
        PetEntity out = OUT.get(player);
        if (out != null && (out.isDead || out.pet() != pet || world.getEntityByID(out.getEntityId()) != out || player.isSpectator() || !player.isEntityAlive())) {
            out.setDead();
            OUT.remove(player);
            out = null;
        }
        if (pet == null || player.isSpectator() || !player.isEntityAlive()) {
            return;
        }
        if (out == null) {
            out = new PetEntity(world, player, pet);
            world.spawnEntityInWorld(out);
            OUT.put(player, out);
        }
        out.setLevel(level);
        if (pet.aura != null && level >= AURA_LEVEL) {
            PotionEffect running = player.getActivePotionEffect(pet.aura);
            // Regeneration heals on a timer that starts over whenever the effect is renewed.
            if (running == null || running.getAmplifier() <= pet.auraPower && running.getDuration() < 220) {
                player.addPotionEffect(new PotionEffect(pet.aura.id, 260, pet.auraPower, true, false));
            }
        }
    }
}
