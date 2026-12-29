package com.skillshop.client;

import com.skillshop.Pet;
import com.skillshop.SkillShop;
import com.skillshop.net.ActionMessage;
import com.skillshop.net.ActionMessage.Action;
import net.minecraft.nbt.NBTTagCompound;

class PetScreen extends Menu {
    private static final int COLUMNS = 7, CELL_W = 65, CELL_H = 53, PANEL = Y + 163;
    private static Pet chosen;

    PetScreen() {
        super(Page.PETS);
        if (chosen == null) {
            Pet active = Pet.active(realm.data.field);
            chosen = active == null ? Pet.TIMBER_WOLF : active;
        }
    }

    @Override
    void content() {
        NBTTagCompound field = realm.data.field;
        Pet active = Pet.active(field);
        for (Pet pet : Pet.ALL) {
            int x = X + pet.ordinal() % COLUMNS * CELL_W, y = Y + pet.ordinal() / COLUMNS * CELL_H;
            boolean owned = pet.owned(field), hover = over(x, y, CELL_W - 5, CELL_H - 5);
            box(x, y, CELL_W - 5, CELL_H - 5, pet == active ? OPEN | 0xFF000000 : pet == chosen ? ACCENT : hover ? HOVER : CARD);
            if (pet == active || pet == chosen) {
                box(x + 1, y + 1, CELL_W - 7, CELL_H - 7, HOVER);
            }
            PetRender.draw(pet, x + 34, y + 38, 26, -35, owned);
            stripe(x + 16, y + 42, 28, 2, pet.rarity.color);
            if (owned) {
                text(String.valueOf(pet.level(field)), x + 6, y + 5, MUTED);
            }
            if (pressed(x, y, CELL_W - 5, CELL_H - 5)) {
                chosen = pet;
            }
        }
        box(X, PANEL, W, H - 163, CARD);
        Shape.round(X + 10, PANEL + 11, 80, 80, 12, WELL);
        PetRender.draw(chosen, X + 50, PANEL + 76, 44, mc.thePlayer.ticksExisted * 2 % 360, chosen.owned(field));
        boolean owned = chosen.owned(field), grown = owned && chosen.level(field) >= Pet.MAX_LEVEL;
        int level = owned ? chosen.level(field) : Pet.MAX_LEVEL, row = 0;
        text(chosen.rarity.chat + chosen.title, X + 102, PANEL + 11, TEXT);
        text(owned ? "Level " + level : "At level " + Pet.MAX_LEVEL, X + 102, PANEL + 23, chosen.skill.color);
        for (String perk : chosen.perks(level)) {
            boolean waiting = chosen.hasAura() && row == chosen.perks(level).size() - 1 && level < Pet.AURA_LEVEL;
            text(waiting ? perk + " at level " + Pet.AURA_LEVEL : perk, X + 102, PANEL + 41 + row++ * 12, waiting ? FAINT : MUTED);
        }
        if (!owned) {
            int line = 0;
            for (String part : fontRendererObj.listFormattedStringToWidth(chosen.source(), 130)) {
                text(part, X + 318, PANEL + 13 + line++ * 11, MUTED);
            }
            if (chosen.price > 0 && button("Adopt for " + brief(chosen.price), X + 318, PANEL + 66, 128, 24, GREEN,
                    hud.data.coins >= chosen.price && hud.data.levels[chosen.skill.ordinal()] >= chosen.level)) {
                SkillShop.NET.sendToServer(new ActionMessage(Action.BUY_PET, chosen.ordinal()));
            }
            return;
        }
        int next = chosen.xpToNext(level), progress = chosen.progress(field);
        right(grown ? "Fully grown" : String.format("%s / %s XP", brief(progress), brief(next)), X + 446, PANEL + 11, MUTED);
        bar(X + 318, PANEL + 24, 128, 6, grown ? 1 : progress / (float) next, chosen.skill.color);
        if (button(chosen == active ? "Send home" : "Call to your side", X + 318, PANEL + 38, 128, 24, chosen == active ? SLATE : GREEN, true)) {
            SkillShop.NET.sendToServer(new ActionMessage(Action.CALL_PET, chosen.ordinal()));
        }
        if (button(grown ? "No treats needed" : "Treat for " + brief(chosen.treatPrice(level)), X + 318, PANEL + 66, 128, 24, AMBER, !grown && hud.data.coins >= chosen.treatPrice(level))) {
            SkillShop.NET.sendToServer(new ActionMessage(Action.FEED_PET, chosen.ordinal()));
        }
    }
}
