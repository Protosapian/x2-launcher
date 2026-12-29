package com.skillshop;

import net.minecraft.command.CommandBase;
import net.minecraft.command.CommandException;
import net.minecraft.command.ICommandSender;
import net.minecraft.entity.player.EntityPlayerMP;
import net.minecraft.util.ChatComponentText;

public class StorageCommand extends CommandBase {
    private final boolean vault;

    public StorageCommand(boolean vault) {
        this.vault = vault;
    }

    @Override
    public String getCommandName() {
        return vault ? "vault" : "loadout";
    }

    @Override
    public String getCommandUsage(ICommandSender sender) {
        return "/" + getCommandName() + " <1-" + (vault ? Storage.VAULTS : Storage.LOADOUTS) + ">";
    }

    @Override
    public boolean canCommandSenderUseCommand(ICommandSender sender) {
        return true;
    }

    @Override
    public void processCommand(ICommandSender sender, String[] args) throws CommandException {
        EntityPlayerMP player = getCommandSenderAsPlayer(sender);
        if (vault) {
            Storage.openVault(player, args.length == 0 ? 1 : parseInt(args[0], 1, Storage.VAULTS));
        } else if (args.length == 0) {
            StringBuilder line = new StringBuilder("Loadouts:");
            for (int i = 1; i <= Storage.LOADOUTS; i++) {
                line.append(" ").append(i).append(Storage.loadoutEmpty(player, i) ? " (empty)" : " (saved)");
            }
            player.addChatMessage(new ChatComponentText(line + ". /loadout <n> swaps your inventory and armor with it."));
        } else {
            Storage.swapLoadout(player, parseInt(args[0], 1, Storage.LOADOUTS));
        }
    }
}
