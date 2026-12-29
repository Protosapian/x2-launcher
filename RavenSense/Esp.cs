using System.Collections.Generic;
using UnityEngine;

namespace RavenSense
{
    public static class Esp
    {
        public static readonly List<GrenadeProjectile> Nades = new List<GrenadeProjectile>();
        const int NadeMask = 2101249;
        static readonly EspInfo info = new EspInfo();
        static readonly Vector2[] pts = new Vector2[15];
        static readonly bool[] ok = new bool[15];
        static readonly Color32 green = new Color32(149, 184, 6, 255), yellow = new Color32(255, 200, 60, 255), red = new Color32(255, 70, 70, 255), white = new Color32(255, 255, 255, 255);

        public static void Render()
        {
            float W = Screen.width, H = Screen.height;
            Game.Matrices();
            if (S.Esp.On)
            {
                if (S.EspTeam.V) foreach (var i in Game.Mates) One(i, true, W, H);
                foreach (var i in Game.Enemies) One(i, false, W, H);
            }
            if (S.EspVeh.V) Vehicles();
            if (S.EspNade.V)
                foreach (var n in Nades)
                    if (n != null && n.enabled && Game.W2S(n.transform.position, out var s))
                    {
                        Draw.Circle(s.x, s.y, 9, S.EspNadeC.C, 2, 20);
                        Draw.Text(s.x, s.y + 11, n.explosionConfiguration.damage > 5 ? "FRAG" : "SMOKE", S.EspNadeC.C, 9, true, 1, true);
                    }
            if (S.EspFlagsPts.V)
                foreach (var p in ActorManager.instance.spawnPoints)
                    if (p != null && p.gameObject.activeInHierarchy && Game.W2S(p.transform.position + Vector3.up * 3, out var s))
                    {
                        Color c = p.owner < 0 ? Color.white : p.owner == Game.Me.team ? new Color(0.35f, 0.63f, 1) : new Color(1, 0.35f, 0.35f);
                        Draw.Text(s.x, s.y, $"{p.shortName}  {Mathf.RoundToInt(Vector3.Distance(p.transform.position, Game.Me.Position()))}m", c, 11, true, 1, true);
                    }
            Fx.Numbers();
            if (Game.Alive) Center(W, H);
        }

        static void One(Info i, bool team, float W, float H)
        {
            var a = i.A;
            if (a == null) return;
            float dist = Vector3.Distance(a.Position(), Game.Cam.transform.position);
            if (dist > S.EspDist.V) return;
            float x0 = 1e9f, y0 = 1e9f, x1 = -1e9f, y1 = -1e9f; int n = 0;
            for (int b = 0; b < 15; b++)
            {
                ok[b] = i.Bones[b] != null && Game.W2S(i.Bones[b].position, out pts[b]);
                if (!ok[b]) continue;
                n++;
                x0 = Mathf.Min(x0, pts[b].x); x1 = Mathf.Max(x1, pts[b].x); y0 = Mathf.Min(y0, pts[b].y); y1 = Mathf.Max(y1, pts[b].y);
            }
            bool on = n > 6 && x1 > 0 && x0 < W && y1 > 0 && y0 < H;
            if (!on)
            {
                if (team || !S.EspOof.V || !Game.Alive) return;
                Vector3 l = Game.Cam.transform.InverseTransformPoint(a.CenterPosition());
                Hud.Arrow(W / 2, H / 2, Mathf.Atan2(-l.z, l.x), Mathf.Min(W, H) * 0.32f, S.EspOofC.WithA(Mathf.Clamp(1.2f - dist / 300, 0.25f, 1)));
                return;
            }
            float pad = (y1 - y0) * 0.1f, mid = (x0 + x1) / 2, h = y1 - y0 + pad * 1.6f, w = Mathf.Max(x1 - x0 + pad, h * 0.42f);
            if (S.EspSkel.V)
                for (int k = 0; k < Game.Links.Length; k += 2)
                    if (ok[Game.Links[k]] && ok[Game.Links[k + 1]])
                        Draw.Line(pts[Game.Links[k]].x, pts[Game.Links[k]].y, pts[Game.Links[k + 1]].x, pts[Game.Links[k + 1]].y, S.EspSkelC.C, 1.3f);
            if (S.EspSnap.V && !team) Draw.Line(W / 2, H, mid, y1, S.EspSnapC.C);

            var g = a.activeWeapon;
            info.X = mid - w / 2; info.Y = y0 - pad * 1.1f; info.W = w; info.H = h;
            info.Hp = a.health / a.maxHealth; info.Dist = dist; info.Team = team; info.Visible = team || i.Visible; info.Name = i.Name;
            info.Alpha = Mathf.Clamp(1.25f - dist / S.EspDist.V, 0.35f, 1);
            info.Weapon = g != null && g.weaponEntry != null ? g.weaponEntry.name : null;
            info.Ammo = g != null && g.configuration.ammo > 0 ? g.ammo / (float)g.configuration.ammo : -1;
            info.Flags.Clear();
            if (S.EspFlags.V && dist < 400)
            {
                if (i.White) info.Flag("SAFE", green);
                if (i.Prio) info.Flag("PRIO", red);
                if (g != null && g.reloading) info.Flag("RELOAD", yellow);
                if (a.fallenOver) info.Flag("DOWN", yellow);
                if (a.IsSeated()) info.Flag("SEAT", white);
                if (!team && a.controller is AiActorController ai && ai.target == Game.Me) info.Flag("AIM", red);
                if (Aim.Target == i) info.Flag("TARGET", red);
            }
            Hud.Player(info);
        }

        static void Vehicles()
        {
            foreach (var v in ActorManager.instance.vehicles)
            {
                if (v == null || v.dead || Game.Me.IsSeated() && Game.Me.seat.vehicle == v || !Game.W2S(v.transform.position + Vector3.up, out var s)) continue;
                float d = Vector3.Distance(v.transform.position, Game.Cam.transform.position);
                if (d > S.EspDist.V * 1.5f) continue;
                bool foe = v.HasDriver() && v.Driver().team != Game.Me.team;
                Color c = foe ? new Color(1, 0.35f, 0.35f) : S.EspVehC.C;
                float t = Draw.Text(s.x, s.y, v.name, c, 11, true, 1, true), f = Mathf.Clamp01(v.health / v.maxHealth);
                Draw.Rect(s.x - 26, s.y + 15, 52, 4, new Color32(0, 0, 0, 180));
                Draw.Rect(s.x - 25, s.y + 16, 50 * f, 2, Color.HSVToRGB(f * 0.33f, 0.85f, 0.95f));
                Draw.Text(s.x, s.y + 20, Mathf.RoundToInt(d) + "m", c, 9, false, 1, true);
            }
        }

        static void Center(float W, float H)
        {
            Vector2 c = new Vector2(W / 2, H / 2);
            var fp = Game.Ctl.fpCamera;
            if (View.Third)
            {
                Vector3 far = fp.transform.position + fp.transform.forward * 300;
                if (Physics.Raycast(fp.transform.position, fp.transform.forward, out var hit, 300, Game.Solid)) far = hit.point;
                if (Game.W2S(far, out var p)) c = p;
            }
            float perDeg = H / 2 / Mathf.Tan(Game.Cam.fieldOfView * 0.5f * Mathf.Deg2Rad);
            if (S.LegFovDraw.V && S.Legit.V) Draw.Circle(c.x, c.y, Mathf.Tan(Mathf.Min(S.LegFov.V, 80) * Mathf.Deg2Rad) * perDeg, S.LegFovC.C, 1.2f, 64);
            var g = Game.Gun;
            if (S.SpreadC.V && Aim.Usable(g))
            {
                float r = Mathf.Min(Aim.SpreadOf(g) * perDeg, H);
                Draw.Disc(c.x, c.y, Mathf.Max(r, 2), S.SpreadCol.WithA(0.4f), S.SpreadCol.C, 40);
            }
            if (S.Xhair.V || View.Third)
            {
                Color x = S.XhairC.C;
                Draw.Rect(c.x - 7, c.y - 1.5f, 14, 3, new Color32(0, 0, 0, 150)); Draw.Rect(c.x - 1.5f, c.y - 7, 3, 14, new Color32(0, 0, 0, 150));
                Draw.Rect(c.x - 6, c.y - 0.5f, 12, 1, x); Draw.Rect(c.x - 0.5f, c.y - 6, 1, 12, x);
            }
            Hud.HitMarker(c.x, c.y);
        }

        public static void Paths()
        {
            Nades.RemoveAll(n => n == null || !n.enabled);
            if (!S.NadePath.V || !Game.Alive) return;
            Color c = S.NadePathC.C;
            foreach (var n in Nades) Path(n, n.transform.position, n.velocity, 2.5f, c * 0.7f);
            if (!(Game.Me.activeWeapon is ThrowableWeapon w) || w.configuration.projectilePrefab == null) return;
            var pr = w.configuration.projectilePrefab.GetComponent<GrenadeProjectile>();
            if (pr == null) return;
            Transform m = w.CurrentMuzzle();
            Path(pr, m.position, m.forward * pr.configuration.speed, pr.configuration.lifetime, c);
        }

        static void Path(GrenadeProjectile g, Vector3 p, Vector3 v, float time, Color c)
        {
            const float dt = 0.03f;
            for (float t = 0; t < time; t += dt)
            {
                v += Physics.gravity * dt;
                Vector3 d = v * dt, q = p + d;
                if (Physics.SphereCast(new Ray(p, d), g.radius, out var h, d.magnitude * 2, NadeMask))
                {
                    q = h.point + h.normal * (g.radius + 0.01f);
                    v -= Vector3.Project(v, h.normal) * (g.bounciness + 1);
                    v -= v * g.bounceDrag;
                    Fx.Beam(q - Vector3.up * 0.06f, q + Vector3.up * 0.06f, 0.06f, 0.06f, c, c);
                }
                Fx.Beam(p, q, 0.025f, 0.025f, c, c);
                p = q;
                if (v.sqrMagnitude < 0.2f) break;
            }
            Vector3 last = p + Vector3.right * 0.5f;
            for (int i = 1; i <= 24; i++)
            {
                float a = i * Mathf.PI / 12; Vector3 n = p + new Vector3(Mathf.Cos(a) * 0.5f, 0.03f, Mathf.Sin(a) * 0.5f);
                Fx.Beam(last, n, 0.03f, 0.03f, c, c);
                last = n;
            }
        }
    }

    // Applied only while a camera draws and put back right after, so bots never see through or get blinded by our fog.
    public static class World
    {
        static bool held, fog;
        static Color fogC, amb, sunC, bg;
        static float fogD, sunI;
        static FogMode fogM;
        static UnityEngine.Rendering.AmbientMode ambM;
        static CameraClearFlags flags;
        static Light sun;
        static Camera cam;

        public static void Set(Camera c)
        {
            if (held) Undo();
            if (!(S.NoFog.V || S.FogOn.V || S.Night.V || S.Sky.V)) return;
            held = true; cam = c;
            fog = RenderSettings.fog; fogC = RenderSettings.fogColor; fogD = RenderSettings.fogDensity; fogM = RenderSettings.fogMode;
            amb = RenderSettings.ambientLight; ambM = RenderSettings.ambientMode;
            flags = c.clearFlags; bg = c.backgroundColor;
            sun = GameManager.instance.sceneSunlight;
            if (sun != null) { sunC = sun.color; sunI = sun.intensity; }
            if (S.NoFog.V) RenderSettings.fog = false;
            if (S.FogOn.V)
            {
                RenderSettings.fog = true; RenderSettings.fogMode = FogMode.ExponentialSquared;
                RenderSettings.fogColor = S.FogC.C; RenderSettings.fogDensity = 1.7f / S.FogDist.V;
            }
            if (S.Night.V)
            {
                float k = 1 - S.NightAmt.V / 100;
                RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Flat;
                RenderSettings.ambientLight = S.NightC.C * (0.15f + k * 0.85f);
                if (sun != null) { sun.color = Color.Lerp(sunC, S.NightC.C, 0.8f); sun.intensity = sunI * k; }
            }
            if (S.Sky.V && c.clearFlags == CameraClearFlags.Skybox) { c.clearFlags = CameraClearFlags.SolidColor; c.backgroundColor = S.SkyC.C; }
        }

        public static void Undo()
        {
            if (!held) return;
            held = false;
            RenderSettings.fog = fog; RenderSettings.fogColor = fogC; RenderSettings.fogDensity = fogD; RenderSettings.fogMode = fogM;
            RenderSettings.ambientMode = ambM; RenderSettings.ambientLight = amb;
            if (cam != null) { cam.clearFlags = flags; cam.backgroundColor = bg; }
            if (sun != null) { sun.color = sunC; sun.intensity = sunI; }
        }
    }
}
