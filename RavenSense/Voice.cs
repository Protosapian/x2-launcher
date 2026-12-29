using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using UnityEngine;
using UnityEngine.Networking;

namespace RavenSense
{
    // One wav, mp3 or ogg per line; a file of the same name in the sounds folder replaces the built-in one.
    public static class Voice
    {
        public static string Dir;
        public static Action<string> Error = s => { };
        public static readonly string[] Lines =
        {
            "firstblood", "headshot", "doublekill", "triplekill", "multikill", "megakill", "ultrakill", "monsterkill", "ludicrouskill", "holyshit",
            "killingspree", "rampage", "dominating", "unstoppable", "godlike", "wickedsick", "humiliation", "grenade"
        };
        static readonly string[] multi = { "doublekill", "triplekill", "multikill", "megakill", "ultrakill", "monsterkill", "ludicrouskill", "holyshit" };
        static readonly string[] spree = { "killingspree", "rampage", "dominating", "unstoppable", "godlike", "wickedsick" };
        static readonly Dictionary<string, AudioClip> clips = new Dictionary<string, AudioClip>();
        static readonly List<KeyValuePair<string, UnityWebRequest>> loading = new List<KeyValuePair<string, UnityWebRequest>>();
        static AudioSource src;
        static string next;
        static int nextRank, streak, life, test;
        static float lastKill = -99, nextT;
        static bool blood;

        public static void Init(GameObject host)
        {
            src = host.AddComponent<AudioSource>();
            src.spatialBlend = 0; src.priority = 0;
            src.bypassEffects = src.bypassListenerEffects = src.bypassReverbZones = true;
            string help = Path.Combine(Dir, "how to use.txt");
            if (!File.Exists(help))
                File.WriteAllText(help, "Drop a wav, mp3 or ogg in here to replace a line. Name it after the line, for example headshot.mp3\r\nReload with the button in the menu (Effects tab, Kill voice).\r\n\r\nLines:\r\n" + string.Join("\r\n", Lines) + "\r\n");
            Load();
        }

        public static void Load()
        {
            foreach (var l in loading) l.Value.Dispose();
            loading.Clear();
            foreach (var c in clips.Values) if (c != null) UnityEngine.Object.Destroy(c);
            clips.Clear();
            int own = 0;
            foreach (var n in Lines)
            {
                string f = Directory.GetFiles(Dir).FirstOrDefault(p => string.Equals(Path.GetFileNameWithoutExtension(p), n, StringComparison.OrdinalIgnoreCase) && new[] { ".wav", ".mp3", ".ogg" }.Contains(Path.GetExtension(p).ToLowerInvariant()));
                try
                {
                    if (f != null) { own++; Custom(n, f); }
                }
                catch (Exception e)
                {
                    own--;
                    Error(f + ": " + e);
                    Hud.Log($"Can't play {Path.GetFileName(f)}, using the built-in line", new Color(1, 0.4f, 0.4f));
                }
                if (clips.ContainsKey(n)) continue;
                using (var s = typeof(Voice).Assembly.GetManifestResourceStream("voice." + n + ".wav"))
                using (var m = new MemoryStream()) { s.CopyTo(m); clips[n] = Wav(n, m.ToArray()); }
            }
            if (own > 0) Hud.Log("Kill voice: " + own + " of your own sounds loaded");
        }

        static void Custom(string n, string f)
        {
            string ext = Path.GetExtension(f).ToLowerInvariant();
            if (ext == ".wav") clips[n] = Wav(n, File.ReadAllBytes(f));
            else if (ext == ".mp3" && Mp3(n, f) is AudioClip c) clips[n] = c;
            else
            {
                var r = UnityWebRequestMultimedia.GetAudioClip(new Uri(f).AbsoluteUri, ext == ".mp3" ? AudioType.MPEG : AudioType.OGGVORBIS);
                r.SendWebRequest();
                loading.Add(new KeyValuePair<string, UnityWebRequest>(n, r));
            }
        }

        static AudioClip Clip(string n, float[] d, int count, int channels, int rate)
        {
            if (count < channels) throw new InvalidDataException("no sound in it");
            var c = AudioClip.Create(n, count / channels, channels, rate, false);
            if (count != d.Length) Array.Resize(ref d, count);
            c.SetData(d, 0);
            c.hideFlags = HideFlags.HideAndDontSave;
            return c;
        }

        static AudioClip Mp3(string n, string f)
        {
            using (var m = new NLayer.MpegFile(f))
            {
                // NLayer garbles half-rate mp3s, so those are left to Unity's own decoder.
                if (m.SampleRate < 32000) return null;
                var all = new List<float>(); var b = new float[8192]; int k, max = m.SampleRate * m.Channels * 20;
                while (all.Count < max && (k = m.ReadSamples(b, 0, b.Length)) > 0) for (int i = 0; i < k; i++) all.Add(b[i]);
                return Clip(n, all.ToArray(), all.Count, m.Channels, m.SampleRate);
            }
        }

        static AudioClip Wav(string n, byte[] d)
        {
            var w = WavFile.Read(d, out int ch, out int rate);
            return Clip(n, w, w.Length, ch, rate);
        }

        public static void Kill(bool head, DamageInfo.DamageSourceType type, bool thrown)
        {
            float now = Time.unscaledTime;
            streak = now - lastKill < 5 ? streak + 1 : 1;
            lastKill = now;
            life++;
            int sp = life % 5 == 0 ? Mathf.Min(life / 5, spree.Length) - 1 : -1;
            if (!blood) { blood = true; if (S.VoiceSet.Has(0)) { Say("firstblood", 9); return; } }
            if (sp >= 0 && S.VoiceSet.Has(3)) Say(spree[sp], 8);
            else if (streak > 1 && S.VoiceSet.Has(2)) Say(multi[Mathf.Min(streak - 2, multi.Length - 1)], 5);
            else if (type == DamageInfo.DamageSourceType.Melee && S.VoiceSet.Has(4)) Say("humiliation", 4);
            else if (thrown && S.VoiceSet.Has(4)) Say("grenade", 4);
            else if (head && S.VoiceSet.Has(1)) Say("headshot", 3);
        }

        static void Say(string line, int rank)
        {
            if (!S.Voice.V || next != null && rank < nextRank) return;
            next = line; nextRank = rank; nextT = Time.unscaledTime;
        }

        public static void Test() { next = Lines[test++ % Lines.Length]; nextRank = 99; nextT = Time.unscaledTime; src.Stop(); }

        public static void Tick()
        {
            for (int i = loading.Count - 1; i >= 0; i--)
            {
                var r = loading[i].Value;
                if (!r.isDone) continue;
                string n = loading[i].Key;
                loading.RemoveAt(i);
                var c = r.result == UnityWebRequest.Result.Success ? DownloadHandlerAudioClip.GetContent(r) : null;
                if (c != null && c.length > 0) { clips.TryGetValue(n, out var old); if (old != null) UnityEngine.Object.Destroy(old); clips[n] = c; }
                else { Error(n + ": " + r.error); Hud.Log($"Can't play your {n} sound, save it as wav instead", new Color(1, 0.4f, 0.4f)); }
                r.Dispose();
            }
            if (Game.Ready && !Game.Alive) life = 0;
            if (next == null || src.isPlaying && src.time < Mathf.Min(src.clip.length * 0.75f, 1.6f)) return;
            // After a pile of kills only the newest call matters, an old one would sound late.
            if (Time.unscaledTime - nextT < 2.5f && clips.TryGetValue(next, out var clip) && clip != null)
            {
                src.clip = clip; src.volume = S.VoiceVol.V / 100; src.Play();
            }
            next = null;
        }

        public static void Reset() { life = streak = 0; blood = false; next = null; lastKill = -99; }
    }
}
