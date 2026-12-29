package com.skillshop;

import java.util.List;
import net.minecraft.command.CommandBase;
import net.minecraft.command.CommandException;
import net.minecraft.command.ICommandSender;
import net.minecraft.util.BlockPos;

public class HomeCommand extends CommandBase {
    private final boolean setting;

    public HomeCommand(boolean setting) {
        this.setting = setting;
    }

    @Override
    public String getCommandName() {
        return setting ? "sethome" : "home";
    }

    @Override
    public String getCommandUsage(ICommandSender sender) {
        return "/" + getCommandName() + " [1-" + Homes.COUNT + "]";
    }

    @Override
    public boolean canCommandSenderUseCommand(ICommandSender sender) {
        return true;
    }

    @Override
    public void processCommand(ICommandSender sender, String[] args) throws CommandException {
        int slot = args.length == 0 ? 0 : parseInt(args[0], 1, Homes.COUNT) - 1;
        if (setting) {
            Homes.set(getCommandSenderAsPlayer(sender), slot);
        } else {
            Homes.teleport(getCommandSenderAsPlayer(sender), slot);
        }
    }

    @Override
    public List<String> addTabCompletionOptions(ICommandSender sender, String[] args, BlockPos pos) {
        return args.length == 1 ? getListOfStringsMatchingLastWord(args, "1", "2", "3", "4", "5") : null;
    }
}
