package com.skillshop.client;

import com.skillshop.Skill;
import com.skillshop.SkillShop;
import com.skillshop.net.ActionMessage;
import com.skillshop.net.ActionMessage.Action;
import com.skillshop.world.Profiles;
import com.skillshop.world.Quest;
import net.minecraft.item.ItemStack;
import net.minecraft.nbt.NBTTagCompound;

class ProfileScreen extends Menu {
    static NBTTagCompound list = new NBTTagCompound();
    private int deleting = -1;

    ProfileScreen() {
        super(Page.PROFILES);
    }

    @Override
    void content() {
        for (int slot = 0; slot < Profiles.COUNT; slot++) {
            int y = Y + slot * 54;
            boolean active = slot == list.getInteger("active"), used = list.hasKey("slot_" + slot);
            NBTTagCompound summary = list.getCompoundTag("slot_" + slot);
            int[] levels = summary.getIntArray("levels");
            box(X, y, W, 48, active ? ACTIVE : CARD);
            if (active) {
                Shape.round(X + 4, y + 10, 2, 28, 1, ACCENT);
            }
            text("Profile " + (slot + 1), X + 12, y + 8, used ? TEXT : MUTED);
            if (used) {
                text(brief(summary.getLong("coins")) + " coins", X + 74, y + 8, GOLD);
                text("Quests " + summary.getInteger("quests") + "/" + Quest.ALL.length, X + 160, y + 8, MUTED);
                for (Skill skill : Skill.ALL) {
                    int x = X + 10 + skill.ordinal() * 44;
                    icon(new ItemStack(skill.icon), x, y + 24, 1);
                    text(String.valueOf(levels[skill.ordinal()]), x + 19, y + 28, skill.color);
                }
            } else {
                text("Empty. Starts at level 1 with the starter kit.", X + 12, y + 28, FAINT);
            }
            if (active) {
                center("Playing now", X + W - 83, y + 20, GOLD);
            } else if (button(used ? "Play" : "Start new", X + W - (used ? 160 : 90), y + 12, 78, 24, GREEN, true)) {
                SkillShop.NET.sendToServer(new ActionMessage(Action.PLAY_PROFILE, slot));
            }
            if (used && !active && button(deleting == slot ? "Really?" : "Delete", X + W - 76, y + 12, 64, 24, RED, true)) {
                if (deleting == slot) {
                    SkillShop.NET.sendToServer(new ActionMessage(Action.DELETE_PROFILE, slot));
                }
                deleting = deleting == slot ? -1 : slot;
            }
        }
    }
}
