package x2alt.lyrics;

import meteordevelopment.meteorclient.addons.MeteorAddon;
import meteordevelopment.meteorclient.systems.modules.Modules;

public class LyricsAddon extends MeteorAddon {
    @Override
    public void onInitialize() {
        Modules.get().add(new LyricsModule());
    }

    @Override
    public String getPackage() {
        return "x2alt.lyrics";
    }
}
