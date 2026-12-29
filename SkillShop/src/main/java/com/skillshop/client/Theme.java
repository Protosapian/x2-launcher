package com.skillshop.client;

/** Colors of the menu. The first one is the default. */
enum Theme {
    COCOA("Rose Cocoa", 0xFF140C0E, 0xFF1F1315, 0xFF2B1B1E, 0xFF40282E, 0xFF1A1012, 0xFF4E3038, 0xFF55303F, 0xFF7C4C5B, 0xFFFF8FC0, 0xFF50353C, 0xFFA8446F, 0xF8ECEE, 0xB89FA3, 0x77595F),
    MIDNIGHT("Midnight", 0xFF0D1017, 0xFF141822, 0xFF1B1F2A, 0xFF283040, 0xFF11141C, 0xFF2A3040, 0xFF2B3346, 0xFF4A556E, 0xFFFFC24D, 0xFF323A4C, 0xFF3B5BA5, 0xE8EAF0, 0x8B93A7, 0x565E70),
    FOREST("Deepwood", 0xFF0B120D, 0xFF111C14, 0xFF18271C, 0xFF243A2A, 0xFF0E1711, 0xFF294030, 0xFF27452F, 0xFF477455, 0xFF9BE36B, 0xFF2C4534, 0xFF2F7A6B, 0xEAF3EA, 0x90A896, 0x566B5B),
    EMBER("Ember", 0xFF130B08, 0xFF1D110C, 0xFF291811, 0xFF3E2418, 0xFF180E0A, 0xFF4A2A1B, 0xFF552B17, 0xFF85492B, 0xFFFF8A3C, 0xFF4B3024, 0xFFA3512A, 0xF7EEE6, 0xB59E90, 0x745C4F);

    final String title;
    final int back, side, card, hover, well, line, active, edge, accent, slate, blue, text, muted, faint;

    Theme(String title, int back, int side, int card, int hover, int well, int line, int active, int edge, int accent, int slate, int blue, int text, int muted, int faint) {
        this.title = title;
        this.back = back;
        this.side = side;
        this.card = card;
        this.hover = hover;
        this.well = well;
        this.line = line;
        this.active = active;
        this.edge = edge;
        this.accent = accent;
        this.slate = slate;
        this.blue = blue;
        this.text = text;
        this.muted = muted;
        this.faint = faint;
    }
}
