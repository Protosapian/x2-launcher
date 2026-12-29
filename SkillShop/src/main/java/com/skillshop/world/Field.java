package com.skillshop.world;

import com.skillshop.Armor;
import com.skillshop.Pet;
import com.skillshop.Skill;
import com.skillshop.SkillData;
import com.skillshop.Tool;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;

/** Collections, contracts and mastery. Everything sits in one tag that is also what the client gets. */
public final class Field {
    public static final String TAG = "field";
    /** The first half are mining contracts, the rest farming ones. */
    public static final int CONTRACTS = 4;
    public static final int SWAP_COST = 25;
    private static final int CHOICES = 6;

    private Field() {}

    public static NBTTagCompound of(EntityPlayer player) {
        NBTTagCompound data = SkillData.tag(player);
        if (!data.hasKey(TAG)) {
            data.setTag(TAG, new NBTTagCompound());
        }
        return data.getCompoundTag(TAG);
    }

    public static String token(Skill skill) {
        return skill == Skill.MINING ? "Dust" : "Pollen";
    }

    public static int tokens(NBTTagCompound field, Skill skill) {
        return field.getInteger(token(skill));
    }

    public static void addTokens(EntityPlayerMP player, Skill skill, int amount) {
        of(player).setInteger(token(skill), (int) Math.min(2000000000L, (long) tokens(of(player), skill) + amount));
        Realm.sync(player);
    }

    /** Share added to skill XP by mastery, collection tiers and armor. */
    public static float xpBonus(EntityPlayer player, Skill skill) {
        if (skill != Skill.MINING && skill != Skill.FARMING) {
            return 0;
        }
        int tiers = 0;
        for (Collection collection : Collection.ALL) {
            tiers += collection.skill == skill ? collection.tier(of(player).getInteger(collection.name())) : 0;
        }
        return skill == Skill.MINING ? tiers * 0.005F + (float) Mastery.DEEP_STUDY.value(player) / 100
                : tiers * 0.02F + (float) Mastery.GREEN_THUMB.value(player) / 100 + Armor.stats(player).farmingXp / 100F;
    }

    /** @param block registry name of the blocks, or the id of a gem */
    static void gather(EntityPlayerMP player, String block, int amount) {
        Collection collection = Collection.of(block);
        if (collection == null) {
            return;
        }
        NBTTagCompound field = of(player);
        int before = field.getInteger(collection.name()), after = before + amount;
        field.setInteger(collection.name(), after);
        for (int tier = collection.tier(before); tier < collection.tier(after); tier++) {
            SkillData.addCoins(player, collection.coins(tier));
            addTokens(player, collection.skill, collection.tokens(tier));
            say(player, EnumChatFormatting.GOLD + "" + EnumChatFormatting.BOLD + "COLLECTION " + EnumChatFormatting.WHITE + collection.title + " " + (tier + 1) + EnumChatFormatting.GOLD
                    + String.format(" +%,d coins", collection.coins(tier)) + EnumChatFormatting.AQUA + String.format(" +%,d %s", collection.tokens(tier), token(collection.skill)));
        }
        Armor set = Armor.fullSet(player);
        boolean mining = collection.skill == Skill.MINING;
        double bonus = 1 + (mining ? Mastery.PAY_DIRT : Mastery.FULL_BLOOM).value(player) / 100
                + (set == Armor.PROSPECTOR || set == Armor.HAYMAKER ? 0.25 : set == Armor.DEEPCORE ? 0.6 : 0) + (mining ? Tool.dust(player.getHeldItem()) : com.skillshop.Scythe.pollen(player.getHeldItem())) + Pet.bonus(player, mining ? Pet.Boost.DUST : Pet.Boost.POLLEN) / 100;
        bonus += Treasury.HOARD.share(player);
        double earned = amount * bonus * (mining ? 0.6 + Math.sqrt(collection.level) * 0.25 : 0.2 / Math.min(1, collection.scale));
        addTokens(player, collection.skill, (int) earned + (player.getRNG().nextDouble() < earned % 1 ? 1 : 0));
        if (mining) {
            if (player.getRNG().nextDouble() * 100 < Mastery.STRONGBOX.value(player)) {
                treasure(player, Skill.MINING, "STRONGBOX!");
            }
        } else {
            SkillData.addCoins(player, (int) (amount * (Mastery.MARKET_STALL.value(player) + (set == Armor.CROPKING ? 5 : 0) + Pet.bonus(player, Pet.Boost.CROP_COINS))));
        }
        work(player, collection, amount);
    }

    /** Rolled once per swing, however wide the scythe is. */
    static void harvest(EntityPlayerMP player) {
        if (player.getRNG().nextDouble() * 100 < Mastery.GOLDEN_EAR.value(player)) {
            treasure(player, Skill.FARMING, "GOLDEN EAR!");
        }
    }

    private static void treasure(EntityPlayerMP player, Skill skill, String name) {
        int level = SkillData.level(player, skill), coins = 200 + level * level * 5, tokens = 25 + level;
        SkillData.addCoins(player, coins);
        addTokens(player, skill, tokens);
        say(player, EnumChatFormatting.LIGHT_PURPLE + "" + EnumChatFormatting.BOLD + name + EnumChatFormatting.GOLD + String.format(" +%,d coins", coins)
                + EnumChatFormatting.AQUA + String.format(" +%,d %s", tokens, token(skill)));
        player.worldObj.playSoundAtEntity(player, "random.levelup", 0.6F, 1.8F);
    }

    static int regrow(EntityPlayer player, int ticks) {
        return (int) (ticks * (1 - Mastery.QUICK_SOIL.value(player) / 100) * (Armor.fullSet(player) == Armor.VERDANT ? 0.5 : 1) * (1 - Pet.bonus(player, Pet.Boost.REGROWTH) / 100));
    }

    private static NBTTagCompound contract(NBTTagCompound field, int slot) {
        return field.getCompoundTag("contract_" + slot);
    }

    public static Contract contractAt(NBTTagCompound field, int slot) {
        return contract(field, slot).hasNoTags() ? null : new Contract(contract(field, slot));
    }

    /** What a contract asks for and pays. */
    public static final class Contract {
        public final Collection collection;
        public final int goal, progress, coins, tokens;

        private Contract(NBTTagCompound tag) {
            collection = Collection.valueOf(tag.getString("collection"));
            goal = tag.getInteger("goal");
            progress = tag.getInteger("progress");
            coins = tag.getInteger("coins");
            tokens = tag.getInteger("tokens");
        }
    }

    static void fill(EntityPlayerMP player) {
        for (int slot = 0; slot < CONTRACTS; slot++) {
            if (contract(of(player), slot).hasNoTags()) {
                draw(player, slot);
            }
        }
    }

    private static void draw(EntityPlayerMP player, int slot) {
        Skill skill = slot < CONTRACTS / 2 ? Skill.MINING : Skill.FARMING;
        NBTTagCompound field = of(player);
        List<Collection> open = new ArrayList<Collection>();
        for (Collection collection : Collection.ALL) {
            if (collection.skill == skill && SkillData.level(player, skill) >= collection.level) {
                open.add(collection);
            }
        }
        open = open.subList(Math.max(0, open.size() - CHOICES), open.size());
        for (int offset = 1; offset <= CONTRACTS; offset++) {
            Contract taken = contractAt(field, (slot + offset) % CONTRACTS);
            if (taken != null && open.size() > 1) {
                open.remove(taken.collection);
            }
        }
        Collection collection = open.get(player.getRNG().nextInt(open.size()));
        int size = 1 + player.getRNG().nextInt(3), goal = Math.max(2, (int) (120 * collection.scale * size * Math.min(1, 0.2 + SkillData.level(player, skill) / 50.0)));
        NBTTagCompound tag = new NBTTagCompound();
        tag.setString("collection", collection.name());
        tag.setInteger("goal", goal);
        tag.setInteger("coins", (int) (size * 100 * Math.sqrt(collection.level) + goal * collection.worth() * 0.75));
        tag.setInteger("tokens", size * (60 + 6 * Math.min(200, SkillData.level(player, skill))));
        field.setTag("contract_" + slot, tag);
        Realm.sync(player);
    }

    private static void work(EntityPlayerMP player, Collection collection, int amount) {
        for (int slot = 0; slot < CONTRACTS; slot++) {
            Contract contract = contractAt(of(player), slot);
            if (contract == null || contract.collection != collection) {
                continue;
            }
            contract(of(player), slot).setInteger("progress", contract.progress + amount);
            if (contract.progress + amount >= contract.goal) {
                SkillData.addCoins(player, contract.coins);
                addTokens(player, collection.skill, contract.tokens);
                say(player, EnumChatFormatting.GREEN + "" + EnumChatFormatting.BOLD + "CONTRACT DONE " + EnumChatFormatting.WHITE + collection.title + EnumChatFormatting.GOLD
                        + String.format(" +%,d coins", contract.coins) + EnumChatFormatting.AQUA + String.format(" +%,d %s", contract.tokens, token(collection.skill)));
                player.worldObj.playSoundAtEntity(player, "random.levelup", 1, 1.4F);
                draw(player, slot);
            }
        }
    }

    public static void swap(EntityPlayerMP player, int slot) {
        Skill skill = slot < CONTRACTS / 2 ? Skill.MINING : Skill.FARMING;
        if (slot >= 0 && slot < CONTRACTS && tokens(of(player), skill) >= SWAP_COST) {
            addTokens(player, skill, -SWAP_COST);
            draw(player, slot);
        }
    }

    public static void upgrade(EntityPlayerMP player, Mastery mastery) {
        int level = mastery.level(player), cost = mastery.cost(level);
        if (level < mastery.max && tokens(of(player), mastery.skill) >= cost) {
            addTokens(player, mastery.skill, -cost);
            of(player).setInteger(mastery.name(), level + 1);
            player.worldObj.playSoundAtEntity(player, "random.levelup", 0.5F, 1.6F);
        }
    }

    private static void say(EntityPlayerMP player, String text) {
        player.addChatMessage(new ChatComponentText(text));
    }
}
