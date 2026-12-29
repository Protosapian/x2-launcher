package com.skillshop;

import net.minecraft.init.Items;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;
import net.minecraft.nbt.NBTTagList;
import net.minecraft.nbt.NBTTagString;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.IChatComponent;

/** Apples, potions and the help book. No level needed. */
public enum Supply {
    APPLE(Items.golden_apple, 2, 0, 200),
    NOTCH_APPLE(Items.golden_apple, 1, 1, 2000),
    HEALING(Items.potionitem, 1, 8229, 60),
    REGENERATION(Items.potionitem, 1, 8193, 60),
    SPEED(Items.potionitem, 1, 8194, 40),
    STRENGTH(Items.potionitem, 1, 8201, 100),
    FIRE_RESISTANCE(Items.potionitem, 1, 8227, 40),
    HELP_BOOK(Items.written_book, 1, 0, 0);

    public static final Supply[] ALL = values();

    private final Item item;
    private final int count;
    private final int meta;
    public final int price;

    Supply(Item item, int count, int meta, int price) {
        this.item = item;
        this.count = count;
        this.meta = meta;
        this.price = price;
    }

    public ItemStack stack() {
        ItemStack stack = new ItemStack(item, count, meta);
        if (this == HELP_BOOK) {
            NBTTagList pages = new NBTTagList();
            for (String page : PAGES) {
                pages.appendTag(new NBTTagString(IChatComponent.Serializer.componentToJson(new ChatComponentText(page))));
            }
            NBTTagCompound tag = new NBTTagCompound();
            tag.setString("title", "Skill Shop Guide");
            tag.setString("author", "Skill Shop");
            tag.setTag("pages", pages);
            stack.setTagCompound(tag);
        }
        return stack;
    }

    private static final String[] PAGES = {
        "\u00a7l\u00a75Skill Shop Guide\u00a7r\n\nPress \u00a7lK\u00a7r to open the menu.\n\n1. Use skills\n2. Level up\n3. Earn coins\n4. Buy better gear\n\nYour balance is on the right of your screen.",
        "\u00a7l\u00a71Skills\u00a7r\n\n\u00a7lMining\u00a7r stone, ores\n\u00a7lFarming\u00a7r ripe crops\n\u00a7lCombat\u00a7r mobs\n\u00a7lForaging\u00a7r logs\n\u00a7lDigging\u00a7r dirt, sand\n\u00a7lFishing\u00a7r any catch\n\nBlocks you placed give no XP.",
        "\u00a7l\u00a76Coins\u00a7r\n\nEvery level pays coins. Skills go up to level 1,000.\n\nPast level 1,000, every 5,000 XP pays 6,000.\n\nYou can also sell ores, crops, logs, fish and mob drops on the Sell page.",
        "\u00a7l\u00a72Drops\u00a7r\n\nBlocks drop their normal items. Relic tools can triple drops from ores, crops and logs.\n\nWith Telekinesis, anything that doesn't fit in a full inventory is sold for you.",
        "\u00a7l\u00a73Mana\u00a7r\n\nTools marked RIGHT CLICK have an ability that costs mana.\n\nMana refills by itself. Levels and armor raise your maximum.",
        "\u00a7l\u00a7dPets\u00a7r\n\nAdopt pets under Skills, Pets, or from Juniper by the fountain.\n\nThe rarest ones drop from bosses, crops, logs and gems.\n\nA pet that is out levels up as you train its skill, up to level 100.",
        "\u00a7l\u00a7cWeapons\u00a7r\n\n\u00a7lGreatsword\u00a7r slow, hits hard\n\u00a7lTwinblades\u00a7r build a combo\n\u00a7lJavelin\u00a7r long reach\n\u00a7lTome\u00a7r casts from afar\n\nAscended weapons are built from the best of each kind.",
        "\u00a7l\u00a7bGadgets\u00a7r\n\nBlast rods clear stone. Fellers drop whole trees. Watering cans make crops regrow at once.\n\nBells, flasks and horns sit on a cooldown.\n\nFind them under Shop, Arsenal.",
        "\u00a7l\u00a78Mining tools\u00a7r\n\nPress \u00a7lV\u00a7r to switch between full size, 3x3 and one block. Sneaking also mines one block.\n\nDrills are the endgame. The Infinity Drill clears 11x11 tunnels.",
        "\u00a7l\u00a7bMining and farming\u00a7r\n\nMining pays Dust, harvesting pays Pollen. Spend both under Skills, Mastery.\n\nContracts pay coins for a set amount.\n\nCollections count everything you gather and pay at every tier.",
        "\u00a7l\u00a74Armor\u00a7r\n\nArmor needs Combat levels. Get them by killing, dealing damage, taking hits, or training for coins under Shop, Training.\n\nMining and Farming sets need those levels instead.\n\nWear a full set for its bonus.",
        "\u00a7l\u00a72Homes\u00a7r\n\nYou have 5 homes. Set and visit them under Travel, Homes, or type:\n\n/sethome 1\n/home 1\n\nThey work between dimensions and have no cooldown.",
        "\u00a7l\u00a76More XP\u00a7r\n\nMining: smelt ores, craft ore blocks\nDigging: smelt glass and bricks, flint from gravel\nForaging: make charcoal, break leaves\nFarming: breed animals, shear sheep, milk cows\nFishing: cook fish, kill squid",
        "\u00a7l\u00a7dRelics\u00a7r\n\nThe best gear needs shards. They drop from any skill:\n\nFrost Crystal: Lv 25+\nStar Shard: Lv 30+\nGlitch Core: Lv 35+\nElder Eye: Lv 40+\nLiving Ink: Lv 45+\nPrism Core: Lv 50+",
        "\u00a7l\u00a7dMore relics\u00a7r\n\nThe newest shards need even higher skills:\n\nHellfire Ember: Lv 55+\nStorm Eye: Lv 65+\nTime Shard: Lv 75+\nVoid Pearl: Lv 85+\nGenesis Seed: Lv 95+",
        "\u00a7l\u00a7cLegendary relics\u00a7r\n\nDragon Scale: Lv 105+\nEctoplasm: Lv 115+\nStardust: Lv 125+\nVenom Gland: Lv 135+\nSun Core: Lv 145+\nMoonstone: Lv 155+\nDiamond Heart: Lv 165+\nEther Wisp: Lv 175+\nChaos Fragment: Lv 185+",
        "\u00a7l\u00a76Infinity\u00a7r\n\nThe final relic. Infinity Gems drop at level 195+.\n\nInfinity tools and armor shift through every color, and the set makes you nearly a god.",
        "\u00a7l\u00a73Storage\u00a7r\n\n/vault 1-10 opens one of 10 big vaults.\n\n/loadout 1-5 swaps your whole inventory and armor with a saved loadout.\n\nBoth are tabs in this menu too.\n\nWith every skill at 50+, shards drop 4x as often.",
        "\u00a7l\u00a7dShard tips\u00a7r\n\nMore XP means more chances.\n\nThe Wither always drops a Glitch Core.\n\nThe Ender Dragon always drops an Elder Eye.\n\nRelic tools from Eldritch up find more, and Genesis tools find the most."
    };
}
