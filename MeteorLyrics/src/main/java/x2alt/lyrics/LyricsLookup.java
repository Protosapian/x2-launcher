package x2alt.lyrics;

import meteordevelopment.meteorclient.utils.network.Http;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class LyricsLookup {
    public record Song(String trackName, String artistName, String plainLyrics, String syncedLyrics) {
        public List<String> lines() {
            return (hasText(syncedLyrics) ? syncedLyrics : plainLyrics).lines().toList();
        }

        public boolean timed() {
            return hasText(syncedLyrics);
        }
    }

    private record Video(String title, String author_name) {}

    private static final Pattern VIDEO_ID = Pattern.compile("(?:[?&]v=|youtu\\.be/|/shorts/|/embed/|/live/)([\\w-]{11})");

    public static Song find(String input) {
        String youtubeTitle = null;
        String query = input.strip();

        if (query.matches("(?i)(https?://)?([\\w-]+\\.)*(youtube\\.com|youtu\\.be)/.*")) {
            Matcher matcher = VIDEO_ID.matcher(query);
            if (!matcher.find()) throw new IllegalArgumentException("That YouTube link has no video in it.");

            Video video = Http.get("https://www.youtube.com/oembed?format=json&url=" + encode("https://www.youtube.com/watch?v=" + matcher.group(1))).sendJson(Video.class);
            if (video == null) throw new IllegalArgumentException("Couldn't read that YouTube video. It may be private or blocked.");

            youtubeTitle = cleanTitle(video.title);
            String artist = video.author_name.replaceAll("(?i) - topic$|vevo$|\\s+official$", "").strip();
            query = youtubeTitle.contains(" - ") ? youtubeTitle : artist + " " + youtubeTitle;
        }

        Song song = search(query);
        if (song == null && youtubeTitle != null && !youtubeTitle.equals(query)) song = search(youtubeTitle);
        if (song == null) throw new IllegalArgumentException("No lyrics found for \"" + query + "\". Paste them in instead.");
        return song;
    }

    static String cleanTitle(String title) {
        return title
            .replaceAll("\\([^)]*\\)|\\[[^]]*]|【[^】]*】", " ")
            .replaceAll("\\s[|/]{1,2}\\s.*$", " ")
            .replaceAll("(?i)\\b(official\\s+)?(music|lyrics?)\\s+video\\b|\\bofficial\\s+(video|audio)\\b", " ")
            .replaceAll("\\s+[–—]\\s+", " - ")
            .replaceAll("\\s+", " ")
            .strip();
    }

    private static Song search(String query) {
        Song[] results = Http.get("https://lrclib.net/api/search?q=" + encode(query)).sendJson(Song[].class);
        if (results == null) throw new IllegalArgumentException("The lyrics site (lrclib.net) didn't respond. Try again.");

        String wanted = simplify(query);
        Song best = null;
        int bestScore = -1;
        for (Song song : results) {
            if (!hasText(song.plainLyrics) && !song.timed()) continue;
            int score = (wanted.contains(simplify(song.trackName)) ? 2 : 0) + (wanted.contains(simplify(song.artistName)) ? 2 : 0) + (song.timed() ? 1 : 0);
            if (score > bestScore) {
                best = song;
                bestScore = score;
            }
        }
        return best;
    }

    private static String simplify(String text) {
        return text.toLowerCase().replaceAll("[^\\p{L}\\p{N}]", "");
    }

    private static boolean hasText(String text) {
        return text != null && !text.isBlank();
    }

    private static String encode(String text) {
        return URLEncoder.encode(text, StandardCharsets.UTF_8);
    }
}
