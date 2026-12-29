package x2alt.lyrics;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public record Lyrics(List<Line> lines, boolean timed) {
    public record Line(long at, String text) {}

    private static final Pattern TIMESTAMP = Pattern.compile("^\\s*\\[(\\d+):(\\d+(?:\\.\\d+)?)]");
    private static final Pattern TAG_ONLY = Pattern.compile("^\\[.*]$");

    public static Lyrics parse(List<String> source, boolean skipTags) {
        List<Line> lines = new ArrayList<>();
        boolean timed = false;
        long last = 0;

        for (String raw : source) {
            List<Long> times = new ArrayList<>();
            String text = raw;
            Matcher matcher = TIMESTAMP.matcher(text);
            while (matcher.find()) {
                times.add(Math.round((Integer.parseInt(matcher.group(1)) * 60 + Double.parseDouble(matcher.group(2))) * 1000));
                text = text.substring(matcher.end());
                matcher = TIMESTAMP.matcher(text);
            }

            // Servers kick for control characters and section signs in chat.
            text = text.replaceAll("[\\p{Cntrl}§]", " ").strip();
            if (!times.isEmpty()) {
                timed = true;
                last = times.getLast();
            } else {
                times.add(last);
            }

            if (text.isEmpty() || skipTags && TAG_ONLY.matcher(text).matches()) continue;
            for (long time : times) lines.add(new Line(time, text));
        }

        lines.sort(Comparator.comparingLong(Line::at));
        return new Lyrics(lines, timed);
    }

    public static List<String> split(String text, int max) {
        List<String> parts = new ArrayList<>();
        while (text.length() > max) {
            int cut = text.lastIndexOf(' ', max);
            if (cut <= 0) cut = max;
            parts.add(text.substring(0, cut).strip());
            text = text.substring(cut).strip();
        }
        parts.add(text);
        return parts;
    }
}
