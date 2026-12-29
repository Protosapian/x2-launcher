package x2alt.lyrics;

import meteordevelopment.meteorclient.events.game.GameLeftEvent;
import meteordevelopment.meteorclient.events.world.TickEvent;
import meteordevelopment.meteorclient.gui.GuiTheme;
import meteordevelopment.meteorclient.gui.WidgetScreen;
import meteordevelopment.meteorclient.gui.widgets.WWidget;
import meteordevelopment.meteorclient.gui.widgets.containers.WVerticalList;
import meteordevelopment.meteorclient.settings.BoolSetting;
import meteordevelopment.meteorclient.settings.DoubleSetting;
import meteordevelopment.meteorclient.settings.EnumSetting;
import meteordevelopment.meteorclient.settings.Setting;
import meteordevelopment.meteorclient.settings.SettingGroup;
import meteordevelopment.meteorclient.settings.StringListSetting;
import meteordevelopment.meteorclient.settings.StringSetting;
import meteordevelopment.meteorclient.systems.config.Config;
import meteordevelopment.meteorclient.systems.modules.Categories;
import meteordevelopment.meteorclient.systems.modules.Module;
import meteordevelopment.meteorclient.utils.network.MeteorExecutor;
import meteordevelopment.meteorclient.utils.player.ChatUtils;
import meteordevelopment.orbit.EventHandler;

import java.util.ArrayList;
import java.util.List;

public class LyricsModule extends Module {
    public enum Timing {
        Delay,
        Song
    }

    private static final int MAX_CHAT_LENGTH = 256;

    private final SettingGroup sgGeneral = settings.getDefaultGroup();
    private final SettingGroup sgSong = settings.createGroup("Song");
    private final SettingGroup sgLines = settings.createGroup("Loaded Lyrics", false);

    private final Setting<Timing> timing = sgGeneral.add(new EnumSetting.Builder<Timing>()
        .name("timing")
        .description("Delay sends a line every few seconds. Song follows the real timing of the song, if the lyrics have it.")
        .defaultValue(Timing.Delay)
        .build()
    );

    private final Setting<Double> delay = sgGeneral.add(new DoubleSetting.Builder()
        .name("delay")
        .description("Seconds between lines. Servers may kick you for spam below about 1 second.")
        .defaultValue(3)
        .min(0.05)
        .sliderRange(0.5, 15)
        .decimalPlaces(2)
        .build()
    );

    private final Setting<Double> offset = sgGeneral.add(new DoubleSetting.Builder()
        .name("song-offset")
        .description("Seconds to shift Song timing. Positive sends lines later, negative sends them earlier.")
        .defaultValue(0)
        .sliderRange(-10, 10)
        .decimalPlaces(2)
        .visible(() -> timing.get() == Timing.Song)
        .build()
    );

    private final Setting<String> prefix = sgGeneral.add(new StringSetting.Builder()
        .name("line-prefix")
        .description("Text put before every line. Use something like '/msg Steve ' to send the lyrics to one player.")
        .defaultValue("")
        .build()
    );

    private final Setting<Boolean> skipTags = sgGeneral.add(new BoolSetting.Builder()
        .name("skip-section-tags")
        .description("Skips lines like [Chorus] and [Verse 1].")
        .defaultValue(true)
        .build()
    );

    private final Setting<Boolean> loop = sgGeneral.add(new BoolSetting.Builder()
        .name("loop")
        .description("Starts again after the last line.")
        .defaultValue(false)
        .build()
    );

    private final Setting<String> song = sgSong.add(new StringSetting.Builder()
        .name("song")
        .description("A YouTube link or a song name. Press 'Get lyrics from song' below to load it.")
        .defaultValue("")
        .wide()
        .build()
    );

    private final Setting<List<String>> lines = sgLines.add(new StringListSetting.Builder()
        .name("lines")
        .description("The lyrics that get sent, one line per message.")
        .build()
    );

    private List<Lyrics.Line> queue = List.of();
    private boolean followSong;
    private int index;
    private long startedAt;
    private long nextAt;

    public LyricsModule() {
        super(Categories.Misc, "lyrics", "Sends song lyrics in chat line by line.");
    }

    @Override
    public WWidget getWidget(GuiTheme theme) {
        WVerticalList list = theme.verticalList();
        list.add(theme.button("Get lyrics from song")).expandX().widget().action = this::loadSong;
        list.add(theme.button("Paste lyrics from clipboard")).expandX().widget().action = () -> setLines(mc.keyboard.getClipboard().lines().toList());
        return list;
    }

    @Override
    public void onActivate() {
        Lyrics lyrics = Lyrics.parse(lines.get(), skipTags.get());
        if (lyrics.lines().isEmpty()) {
            error("No lyrics loaded. Paste some or load a song first.");
            toggle();
            return;
        }

        followSong = timing.get() == Timing.Song && lyrics.timed();
        if (timing.get() == Timing.Song && !lyrics.timed()) warning("These lyrics have no song timing, using the delay instead.");

        queue = new ArrayList<>();
        int room = Math.max(1, MAX_CHAT_LENGTH - prefix.get().length());
        for (Lyrics.Line line : lyrics.lines()) {
            String text = stripCommandPrefix(line.text());
            if (text.isEmpty()) continue;
            for (String part : Lyrics.split(text, room)) queue.add(new Lyrics.Line(line.at(), part));
        }
        restart(0);
    }

    @EventHandler
    private void onTick(TickEvent.Post event) {
        long now = System.currentTimeMillis();

        if (index >= queue.size()) {
            if (loop.get() && !queue.isEmpty()) restart(Math.round(delay.get() * 1000));
            else {
                info("Finished.");
                toggle();
            }
            return;
        }

        Lyrics.Line line = queue.get(index);
        long due = followSong ? startedAt + line.at() + Math.round(offset.get() * 1000) : nextAt;
        if (now < due) return;

        String message = prefix.get() + line.text();
        ChatUtils.sendPlayerMsg(message.substring(0, Math.min(message.length(), MAX_CHAT_LENGTH)));
        index++;
        nextAt = now + Math.round(delay.get() * 1000);
    }

    @EventHandler
    private void onGameLeft(GameLeftEvent event) {
        toggle();
    }

    @Override
    public String getInfoString() {
        return index + "/" + queue.size();
    }

    private void restart(long wait) {
        index = 0;
        startedAt = nextAt = System.currentTimeMillis() + wait;
    }

    // Lyrics come from the internet, so a line must never run as a server, Meteor or Baritone command.
    private String stripCommandPrefix(String text) {
        String meteorPrefix = Config.get().prefix.get();
        while (true) {
            if (text.startsWith("/") || text.startsWith("#")) text = text.substring(1).strip();
            else if (!meteorPrefix.isEmpty() && text.startsWith(meteorPrefix)) text = text.substring(meteorPrefix.length()).strip();
            else return text;
        }
    }

    private void loadSong() {
        String input = song.get();
        if (input.isBlank()) {
            error("Put a YouTube link or song name in the song box first.");
            return;
        }

        info("Looking up lyrics...");
        MeteorExecutor.execute(() -> {
            try {
                LyricsLookup.Song found = LyricsLookup.find(input);
                mc.execute(() -> {
                    setLines(found.lines());
                    info("Loaded (highlight)%s(default) by (highlight)%s(default)%s.", found.trackName(), found.artistName(), found.timed() ? ", with song timing" : ", without song timing");
                });
            } catch (IllegalArgumentException e) {
                mc.execute(() -> error("%s", e.getMessage()));
            }
        });
    }

    private void setLines(List<String> newLines) {
        lines.set(new ArrayList<>(newLines.stream().filter(line -> !line.isBlank()).toList()));
        if (mc.currentScreen instanceof WidgetScreen screen) screen.reload();
    }
}
