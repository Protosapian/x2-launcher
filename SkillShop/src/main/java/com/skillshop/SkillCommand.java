package com.skillshop;

import java.util.ArrayList;
import java.util.List;
import net.minecraft.command.CommandBase;
import net.minecraft.command.CommandException;
import net.minecraft.command.ICommandSender;
import net.minecraft.command.WrongUsageException;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.server.MinecraftServer;
import net.minecraft.util.BlockPos;

public class SkillCommand extends CommandBase {
    @Override
    public String getCommandName() {
        return "skillshop";
    }

    @Override
    public String getCommandUsage(ICommandSender sender) {
        return "/skillshop coins <player> <amount> | /skillshop xp <player> <skill> <amount> | /skillshop shards <player> <relic> <amount>";
    }

    @Override
    public int getRequiredPermissionLevel() {
        return 2;
    }

    @Override
    public void processCommand(ICommandSender sender, String[] args) throws CommandException {
        if (args.length == 3 && args[0].equals("coins")) {
            EntityPlayerMP player = getPlayer(sender, args[1]);
            SkillData.setCoins(player, SkillData.coins(player) + parseInt(args[2]));
            notifyOperators(sender, this, player.getName() + " now has " + SkillData.coins(player) + " coins");
            return;
        }
        if (args.length == 4 && args[0].equals("xp")) {
            EntityPlayerMP player = getPlayer(sender, args[1]);
            for (Skill skill : Skill.ALL) {
                if (skill.name().equalsIgnoreCase(args[2])) {
                    SkillData.addXp(player, skill, parseInt(args[3], 1, 1000000));
                    notifyOperators(sender, this, player.getName() + " is now " + skill.title + " level " + SkillData.level(player, skill));
                    return;
                }
            }
        }
        if (args.length == 4 && args[0].equals("shards")) {
            EntityPlayerMP player = getPlayer(sender, args[1]);
            for (Relic relic : Relic.ALL) {
                if (relic.name().equalsIgnoreCase(args[2])) {
                    SkillData.setShards(player, relic, SkillData.shards(player, relic) + parseInt(args[3]));
                    notifyOperators(sender, this, player.getName() + " now has " + SkillData.shards(player, relic) + " " + relic.shard);
                    return;
                }
            }
        }
        throw new WrongUsageException(getCommandUsage(sender));
    }

    @Override
    public List<String> addTabCompletionOptions(ICommandSender sender, String[] args, BlockPos pos) {
        if (args.length == 1) {
            return getListOfStringsMatchingLastWord(args, "coins", "xp", "shards");
        }
        if (args.length == 2) {
            return getListOfStringsMatchingLastWord(args, MinecraftServer.getServer().getAllUsernames());
        }
        if (args.length == 3 && args[0].equals("xp")) {
            List<String> names = new ArrayList<String>();
            for (Skill skill : Skill.ALL) {
                names.add(skill.title.toLowerCase());
            }
            return getListOfStringsMatchingLastWord(args, names);
        }
        if (args.length == 3 && args[0].equals("shards")) {
            return getListOfStringsMatchingLastWord(args, relicNames());
        }
        return null;
    }

    private static String[] relicNames() {
        String[] names = new String[Relic.ALL.length];
        for (Relic relic : Relic.ALL) {
            names[relic.ordinal()] = relic.name().toLowerCase();
        }
        return names;
    }
}
