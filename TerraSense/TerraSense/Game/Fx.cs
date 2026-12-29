using System;
using System.Collections.Generic;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.Audio;
using Terraria.ID;

namespace TerraSense
{
    public static class Fx
    {
        class Burst { public Vector2 At; public float T, Size; public int Kind; public Cf C; public int Seed; }

        static readonly List<Burst> bursts = new List<Burst>();
        static readonly List<Vector2> trail = new List<Vector2>();
        static bool ground;
        static float killAt = -9;

        public static void Clear() { bursts.Clear(); trail.Clear(); }

        public static void Jumped(Vector2 at) { if (S.JumpC.V && !Rules.Server) bursts.Add(new Burst { At = at, T = Hud.Now, Kind = 0, C = S.JumpCol.C, Size = 46 }); }

        public static void Hit(NPC n, bool killed, bool crit)
        {
            if (Rules.Server) return;
            Hud.HitT = Hud.Now; Hud.HitHead = crit;
            SoundStyle? snd = S.HitSnd.V switch { 1 => SoundID.MenuTick, 2 => SoundID.Item35, 3 => SoundID.CoinPickup, 4 => SoundID.Item85, _ => null };
            if (snd is SoundStyle s) SoundEngine.PlaySound(s with { MaxInstances = 3, Volume = 0.7f });
            if (!killed || n.lifeMax <= 5) return;
            Hud.Streak = Hud.Now - killAt < 6 ? Hud.Streak + 1 : 1;
            killAt = Hud.KillT = Hud.Now;
            Hud.BannerText = "Killed " + n.GivenOrTypeName + (Hud.Streak > 1 ? "  x" + Hud.Streak : "");
            Hud.Log("Killed " + n.GivenOrTypeName);
            if (bursts.Count > 40) bursts.RemoveAt(0);
            int k = S.KillFx.V;
            if ((k & 1) != 0) bursts.Add(new Burst { At = n.Center, T = Hud.Now, Kind = 1, C = S.KillFxC.C, Seed = Main.rand.Next(9999) });
            if ((k & 2) != 0) bursts.Add(new Burst { At = n.Center, T = Hud.Now, Kind = 2, C = S.KillFxC.C, Size = 60 + Math.Max(n.width, n.height) });
        }

        public static void Tick()
        {
            var p = Main.LocalPlayer;
            bool on = p.velocity.Y == 0;
            if (ground && !on && p.velocity.Y * p.gravDir < 0) Jumped(p.gravDir > 0 ? p.Bottom : p.Top);
            ground = on;
            if (trail.Count > 0 && Vector2.Distance(trail[^1], p.Center) > 400) trail.Clear();
            trail.Add(p.Center);
            if (trail.Count > 34) trail.RemoveAt(0);
        }

        public static void Render()
        {
            var vp = Main.instance.GraphicsDevice.Viewport;
            float W = vp.Width, H = vp.Height, z = View.Zoom, now = Hud.Now;
            var p = Main.LocalPlayer;
            if (S.Weather.V > 0) Particles(W, H, now);

            if (S.Trail.V && !p.dead)
                for (int i = 1; i < trail.Count; i++)
                {
                    float a = i / (float)trail.Count;
                    V2 u = View.At(trail[i - 1]), v = View.At(trail[i]);
                    Draw.Line(u.x, u.y, v.x, v.y, S.TrailC.C * (a * a * 0.25f), 14 * z * a);
                    Draw.Line(u.x, u.y, v.x, v.y, S.TrailC.C * a, 3 * z * a);
                }

            if (!p.dead)
            {
                V2 head = View.At(p.gravDir > 0 ? p.Top : p.Bottom), feet = View.At(p.gravDir > 0 ? p.Bottom : p.Top), mid = View.At(p.Center);
                if (S.Hat.V)
                {
                    float r = 24 * z, h = 15 * z, y = head.y + 3 * z;
                    var c = S.HatC.C;
                    Draw.Tri(new V2(head.x, y - h), new V2(head.x + r, y), new V2(head.x - r, y), c * 0.85f, c * 0.35f, c * 0.35f);
                    Draw.Disc(head.x, y, r, r * 0.22f, c * 0.5f, c * 0.3f);
                    Draw.Oval(head.x, y, r, r * 0.22f, c, 1.5f, 32);
                }
                if (S.Halo.V)
                {
                    float y = head.y - 9 * z + Mathf.Sin(now * 3) * 2;
                    Draw.Oval(head.x, y, 15 * z, 4.5f * z, S.HaloC.C * 0.3f, 6 * z, 32);
                    Draw.Oval(head.x, y, 15 * z, 4.5f * z, S.HaloC.C, 2 * z, 32);
                }
                if (S.Ring.V)
                {
                    Draw.Disc(mid.x, mid.y, 60 * z, 60 * z, S.RingC.C * 0.3f, S.RingC.C * 0f);
                    for (int i = 0; i < 3; i++)
                    {
                        float a = Mathf.Repeat(now * 0.6f + i / 3f, 1);
                        Draw.Oval(feet.x, feet.y - a * 46 * z, 26 * z, 6 * z, S.RingC.C * (1 - a), 2, 32);
                    }
                }
                if (S.Aura.On && S.AuraRing.V) Draw.Circle(mid.x, mid.y, S.AuraR.V * 16 * z, S.AuraRingC.C, 1.5f, 72);
            }

            for (int i = bursts.Count - 1; i >= 0; i--)
            {
                var b = bursts[i];
                float life = b.Kind == 1 ? 0.45f : 0.6f, t = (now - b.T) / life;
                if (t >= 1 || t < 0) { bursts.RemoveAt(i); continue; }
                V2 c = View.At(b.At);
                float grow = 1 - (1 - t) * (1 - t);
                if (b.Kind == 0) Draw.Oval(c.x, c.y, b.Size * grow * z, b.Size * grow * z * 0.25f, b.C * (1 - t), 3 * (1 - t) + 1, 40);
                else if (b.Kind == 2)
                {
                    Draw.Circle(c.x, c.y, b.Size * grow * z, b.C * (1 - t), 5 * (1 - t) + 1);
                    Draw.Disc(c.x, c.y, b.Size * grow * z, b.Size * grow * z, b.C * 0f, b.C * ((1 - t) * 0.35f));
                }
                else
                {
                    // The bolt keeps its shape for a few frames, then jumps, the way real lightning flickers.
                    var r = new Random(b.Seed + (int)(t * 4));
                    float x = c.x + r.Next(-60, 60), y = c.y - 700 * z;
                    for (int k = 1; k <= 14; k++)
                    {
                        float f = k / 14f, nx = Mathf.Lerp(x, c.x, f) + (k == 14 ? 0 : r.Next(-22, 22)), ny = Mathf.Lerp(c.y - 700 * z, c.y, f);
                        Draw.Line(x, y, nx, ny, b.C * ((1 - t) * 0.35f), 10);
                        Draw.Line(x, y, nx, ny, Cf.white * (1 - t), 2);
                        x = nx; y = ny;
                    }
                }
            }
            Hud.HitMarker(In.Mouse.x, In.Mouse.y);
        }

        static void Particles(float W, float H, float now)
        {
            int kind = S.Weather.V;
            Cf c = S.WeatherOwn.V ? S.WeatherC.C : kind == 1 ? Cf.white : kind == 2 ? new Cf(0.8f, 1, 0.35f) : new Cf(0.75f, 0.85f, 1);
            Vector2 cam = Main.screenPosition;
            for (int i = 0; i < (int)S.WeatherN.V; i++)
            {
                float u = Mathf.Repeat(i * 0.7548777f, 1), v = Mathf.Repeat(i * 0.5698403f, 1), d = 0.4f + 0.6f * Mathf.Repeat(i * 0.381966f, 1);
                float x = u * W, y = v * H, a = 1, r = 1 + d * 1.5f;
                if (kind == 1) { y += now * 60 * d; x += Mathf.Sin(now * 0.8f + i) * 20; }
                else if (kind == 2) { x += Mathf.Sin(now * 0.5f + i * 1.7f) * 60; y += Mathf.Cos(now * 0.4f + i * 2.3f) * 50; a = 0.5f + 0.5f * Mathf.Sin(now * 2 + i); r += 1; }
                else { d *= 0.3f; a = 0.55f + 0.45f * Mathf.Sin(now * 3 + i * 5); }
                x = Mathf.Repeat(x - cam.X * d, W); y = Mathf.Repeat(y - cam.Y * d, H);
                Draw.Rect(x - r, y - r, r * 2, r * 2, c * (a * 0.8f));
                if (kind != 1) Draw.Disc(x, y, r * 5, r * 5, c * (a * 0.35f), c * 0f, 8);
            }
        }
    }
}
