package com.skillshop;

import com.skillshop.world.Mining;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.block.state.IBlockState;
import net.minecraft.creativetab.CreativeTabs;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.init.Blocks;
import net.minecraft.item.ItemPickaxe;
import net.minecraft.item.ItemStack;
import net.minecraft.util.BlockPos;
import net.minecraft.util.ChatComponentText;
import net.minecraft.util.EnumChatFormatting;
import net.minecraft.util.EnumParticleTypes;
import net.minecraft.util.MovingObjectPosition;
import net.minecraft.util.Vec3;
import net.minecraft.world.World;
import net.minecraft.world.WorldServer;
import net.minecraftforge.fml.common.registry.GameRegistry;

/** Mines a pocket of ore from a distance. Gems still need a drill. */
public final class BlastRod extends ItemPickaxe implements Ware, GearItems.Holder {
    private static final String[] NAMES = {"Fizzling Fuse", "Copper Charge", "Frostcracker", "Sporeburst Rod", "Magmaburst Rod", "Crimson Charge", "Sunflare Rod", "Depthcharge", "Titan Charge",
        "Starcracker", "Voidburst Rod", "Godforge Charge"};
    private static final String READY_TAG = "skillshop_blast_ready";
    private static final int COOLDOWN = 30, RANGE = 20;

    private final Gear base;
    private final String title;
    private final int ascended;

    private BlastRod(Gear base, int ascended, String title) {
        super(base.material);
        this.base = base;
        this.title = title;
        this.ascended = ascended;
        setMaxDamage(0);
        setCreativeTab(CreativeTabs.tabTools);
        setUnlocalizedName(SkillShop.MODID + "." + Ware.id(title));
        GameRegistry.registerItem(this, Ware.id(title));
        Ware.ALL.add(this);
    }

    static void register() {
        for (int tier = 0; tier < NAMES.length; tier++) {
            new BlastRod(Gear.at(Skill.MINING, tier), -1, NAMES[tier]);
        }
        for (int step = 0; step < ASCENDED.length; step++) {
            new BlastRod(Gear.at(Ware.ascendedBase(step), 0), step, ASCENDED[step] + " Blast Rod");
        }
    }

    private int ores() {
        return ascended < 0 ? 5 + base.tier() * 2 : 28 + ascended * 2;
    }

    private int radius() {
        return ascended < 0 ? 2 + base.tier() / 5 : 4 + ascended / 10;
    }

    private int mana() {
        return ascended < 0 ? 20 + base.tier() * 3 : 56 + ascended * 4;
    }

    @Override
    public ItemStack onItemRightClick(ItemStack stack, World world, EntityPlayer user) {
        long now = world.getTotalWorldTime(), ready = user.getEntityData().getLong(READY_TAG);
        if (world.isRemote || now < ready && ready - now <= COOLDOWN) {
            return stack;
        }
        EntityPlayerMP player = (EntityPlayerMP) user;
        Vec3 eye = player.getPositionEyes(1), look = player.getLookVec();
        MovingObjectPosition hit = world.rayTraceBlocks(eye, eye.addVector(look.xCoord * RANGE, look.yCoord * RANGE, look.zCoord * RANGE));
        if (hit == null) {
            return stack;
        }
        if (!player.capabilities.isCreativeMode && !SkillData.spendMana(player, mana())) {
            world.playSoundAtEntity(player, "note.bass", 0.6F, 0.6F);
            player.addChatMessage(new ChatComponentText(EnumChatFormatting.RED + "Not enough mana! " + title + " costs " + mana() + "."));
            return stack;
        }
        player.getEntityData().setLong(READY_TAG, now + COOLDOWN);
        BlockPos center = hit.getBlockPos();
        List<BlockPos> targets = new ArrayList<BlockPos>();
        for (BlockPos pos : BlockPos.getAllInBox(center.add(-radius(), -radius(), -radius()), center.add(radius(), radius(), radius()))) {
            IBlockState state = world.getBlockState(pos);
            if (Mining.isOre(state.getBlock()) && state.getBlock() != Blocks.stone && state.getBlock() != Blocks.cobblestone && Mining.breakable(world, pos, state) && Mining.strongEnough(player, state.getBlock())) {
                targets.add(pos);
            }
        }
        targets.sort((a, b) -> Double.compare(a.distanceSq(center), b.distanceSq(center)));
        Events.blast(player, base, targets.subList(0, Math.min(ores(), targets.size())));
        ((WorldServer) world).spawnParticle(EnumParticleTypes.EXPLOSION_LARGE, hit.hitVec.xCoord, hit.hitVec.yCoord, hit.hitVec.zCoord, 3 + radius(), radius() / 3.0, radius() / 3.0, radius() / 3.0, 0);
        world.playSoundEffect(hit.hitVec.xCoord, hit.hitVec.yCoord, hit.hitVec.zCoord, "random.explode", 0.7F, 1.4F);
        return stack;
    }

    @Override
    public Gear base() {
        return base;
    }

    @Override
    public Gear gear() {
        return base;
    }

    @Override
    public String family() {
        return "Blast rods";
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
        lines.add(EnumChatFormatting.GRAY + "Ores per Blast: " + EnumChatFormatting.GREEN + ores());
        lines.add("");
        lines.add(EnumChatFormatting.GOLD + "Ability: Blast" + EnumChatFormatting.YELLOW + EnumChatFormatting.BOLD + " RIGHT CLICK");
        Gear.wrap(lines, "Mines the ore around the spot you look at, up to " + RANGE + " blocks away. Cannot cut gems.");
        lines.add(EnumChatFormatting.DARK_GRAY + "Mana Cost: " + EnumChatFormatting.DARK_AQUA + mana());
        lines.add("");
        lines.add(base.rarity.chat + "" + EnumChatFormatting.BOLD + base.rarity.name() + " BLAST ROD");
        return lines;
    }
}
