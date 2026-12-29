package com.skillshop;

import com.skillshop.world.MapWorldType;
import com.skillshop.world.RealmEvents;
import com.skillshop.world.Regrowth;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.block.BlockCrops;
import net.minecraft.block.state.IBlockState;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.item.Item;
import net.minecraft.item.ItemStack;
import net.minecraft.util.BlockPos;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumParticleTypes;
import net.minecraft.world.World;
import net.minecraft.world.WorldServer;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Brings harvested crops back at once, and ages the ones planted on the Home Isle. */
public final class WateringCan extends Item implements Ware {
    private static final String[] NAMES = {"Leaky Bucket", "Copper Watering Can", "Dewdrop Can", "Mossy Can", "Hearthwater Can", "Rosewater Can", "Sunshower Can", "Tidal Can", "Titan Watering Can",
        "Meteor Shower", "Moonwell Can", "Godforge Watering Can"};
    private static final String READY_TAG = "skillshop_can_ready";
    private static final int COOLDOWN = 80;

    private final Gear base;
    private final String title;
    private final int ascended;

    private WateringCan(Gear base, int ascended, String title) {
        this.base = base;
        this.title = title;
        this.ascended = ascended;
        setMaxStackSize(1);
        setCreativeTab(CreativeTabs.tabTools);
        setUnlocalizedName(SkillShop.MODID + "." + Ware.id(title));
        GameRegistry.registerItem(this, Ware.id(title));
        Ware.ALL.add(this);
    }

    static void register() {
        for (int tier = 0; tier < NAMES.length; tier++) {
            new WateringCan(Gear.at(Skill.FARMING, tier), -1, NAMES[tier]);
        }
        for (int step = 0; step < ASCENDED.length; step++) {
            new WateringCan(Gear.at(Ware.ascendedBase(step), 1), step, ASCENDED[step] + " Watering Can");
        }
    }

    private int radius() {
        return ascended < 0 ? 2 + base.tier() / 2 : 8 + ascended / 5;
    }

    private int mana() {
        return ascended < 0 ? 10 + base.tier() * 2 : 34 + ascended * 3;
    }

    @Override
    public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer user) {
        long now = world.getTotalWorldTime(), ready = user.getEntityData().getLong(READY_TAG);
        if (world.isRemote || now < ready && ready - now <= COOLDOWN) {
            return stack;
        }
        EntityPlayerMP player = (EntityPlayerMP) user;
        BlockPos feet = player.getPosition();
        List<BlockPos> planted = new ArrayList<BlockPos>();
        if (!MapWorldType.is(world) || RealmEvents.isHome(feet)) {
            for (BlockPos pos : BlockPos.getAllInBox(feet.add(-radius(), -2, -radius()), feet.add(radius(), 2, radius()))) {
                IBlockState state = world.getBlockState(pos);
                if (state.getBlock() instanceof BlockCrops && state.getValue(BlockCrops.AGE) < 7) {
                    planted.add(pos);
                }
            }
        }
        if (SkillData.mana(player) < mana() && !player.capabilities.isCreativeMode) {
            world.playSoundAtEntity(player, "note.bass", 0.6F, 0.6F);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.RED + "Not enough mana! " + title + " costs " + mana() + "."));
            return stack;
        }
        if (planted.isEmpty() && (!MapWorldType.is(world) || Regrowth.get(world).water(world, feet, radius()) == 0)) {
            RealmEvents.hint(player, EnumChatFormatting.GRAY + "Nothing here needs water.");
            return stack;
        }
        if (!player.capabilities.isCreativeMode) {
            SkillData.spendMana(player, mana());
        }
        player.getEntityData().setLong(READY_TAG, now + COOLDOWN);
        for (BlockPos pos : planted) {
            ((BlockCrops) world.getBlockState(pos).getBlock()).grow(world, pos, world.getBlockState(pos));
        }
        ((WorldServer) world).spawnParticle(EnumParticleTypes.WATER_SPLASH, player.posX, player.posY + 1, player.posZ, 40 + radius() * 20, radius() / 2.0, 0.6, radius() / 2.0, 0.1);
        world.playSoundAtEntity(player, "game.neutral.swim", 0.5F, 1.4F);
        return stack;
    }

    @Override
    public Gear base() {
        return base;
    }

    @Override
    public String family() {
        return "Watering cans";
    }

    @Override
    public int step() {
        return ascended;
    }

    @Override
    public int level() {
        return ascended < 0 ? base.level : ASCENDED_LEVELS[ascended];
    }

    @Override
    public int price() {
        return ascended < 0 ? base.price : ASCENDED_PRICES[ascended];
    }

    @Override
    public String title() {
        return title;
    }

    @Override
    public String getItemStackDisplayName(ItemStack stack) {
        return title;
    }

    @Override
    public boolean hasEffect(ItemStack stack) {
        return ascended >= 0 || base.tier() == NAMES.length - 1 || super.hasEffect(stack);
    }

    @Override
    public List<String> lore() {
        List<String> lines = new ArrayList<String>();
        int size = radius() * 2 + 1;
        lines.add(EnumChatFormatting.GRAY + "Area: " + EnumChatFormatting.GREEN + size + "x" + size);
        lines.add("");
        lines.add(EnumChatFormatting.GOLD + "Ability: Downpour" + EnumChatFormatting.YELLOW + EnumChatFormatting.BOLD + " RIGHT CLICK");
        Gear.wrap(lines, "Everything you harvested around you grows back at once. Crops on your Home Isle grow a few stages.");
        lines.add(EnumChatFormatting.DARK_GRAY + "Mana Cost: " + EnumChatFormatting.DARK_AQUA + mana());
        lines.add("");
        lines.add(base.rarity.chat + "" + EnumChatFormatting.BOLD + base.rarity.name() + " WATERING CAN");
        return lines;
    }
}
