using System.Collections.Generic;
using System.Linq;
using HarmonyLib;
using UltimateWater;
using UnityEngine;
using UnityEngine.AzureSky;
using UnityEngine.PostProcessing;

namespace RaftSense
{
    public static class Esp
    {
        class Pile { public Loot L; public Vector3 Sum; public int N; }
        static readonly Dictionary<(string, int, int, int), Pile> piles = new Dictionary<(string, int, int, int), Pile>();
        static readonly Dictionary<Sprite, Rect> uvs = new Dictionary<Sprite, Rect>();
        static readonly List<(Sprite, Rect, float)> icons = new List<(Sprite, Rect, float)>();

        public static Color LootColor(Kind k) => k == Kind.Debris ? S.LDebrisC.C : k == Kind.Barrel ? S.LBarrelC.C : k == Kind.Quest ? S.LQuestC.C : k == Kind.Island ? S.LIslandC.C : k == Kind.Treasure ? S.LTreasureC.C : S.LTreeC.C;
        public static bool Shown(Kind k) => k == Kind.Debris ? S.LDebris.V : k == Kind.Barrel ? S.LBarrel.V : k == Kind.Quest ? S.LQuest.V : k == Kind.Island ? S.LIsland.V : k == Kind.Treasure ? S.LTreasure.V : S.LTree.V;

        static Color Fade(Color c, float a) { c.a *= a; return c; }

        public static void Render()
        {
            icons.Clear();
            Vector3 eye = Game.Cam.transform.position;
            if (S.Loot.On) LootText(eye);
            if (S.Esp.On) Creatures(eye);
            World(eye);
            Fx.Numbers();
            if (S.HitMark.V) Hud.HitMarker(Screen.width / 2f, Screen.height / 2f);
        }

        static void LootText(Vector3 eye)
        {
            piles.Clear();
            foreach (var l in Game.Loots)
            {
                if (l.T == null || !Shown(l.K)) continue;
                Vector3 p = l.T.position;
                float max = l.K == Kind.Debris || l.K == Kind.Barrel ? S.LRange.V : l.K == Kind.Treasure || l.K == Kind.Quest ? S.LRangeI.V * 3 : S.LRangeI.V;
                if ((p - eye).sqrMagnitude > max * max) continue;
                var key = S.LStack.V && l.K != Kind.Treasure ? (l.Name, Mathf.FloorToInt(p.x / 5), Mathf.FloorToInt(p.y / 5), Mathf.FloorToInt(p.z / 5)) : (l.Name, l.T.GetInstanceID(), 0, 0);
                if (!piles.TryGetValue(key, out var pile)) piles[key] = pile = new Pile { L = l };
                pile.Sum += p; pile.N++;
            }
            foreach (var g in piles.Values)
            {
                Vector3 p = g.Sum / g.N + Vector3.up * 0.25f;
                if (!Game.W2S(p, out var s) || s.x < -50 || s.y < -50 || s.x > Screen.width + 50 || s.y > Screen.height + 50) continue;
                float d = (p - eye).magnitude, a = Mathf.Clamp(1.25f - d / 160, 0.45f, 1);
                Color c = Fade(LootColor(g.L.K), a);
                float y = s.y;
                if (S.LIcon.V && g.L.Icon != null)
                {
                    float z = Mathf.Round(S.LIconS.V * Mathf.Clamp(1.15f - d / 120, 0.55f, 1.1f));
                    Draw.Rect(s.x - z / 2 - 2, y - z - 2, z + 4, z + 4, new Color(0, 0, 0, 0.42f * a));
                    Draw.Rect(s.x - z / 2 - 2, y + 2, z + 4, 1, c);
                    icons.Add((g.L.Icon, new Rect(s.x - z / 2, y - z, z, z), a));
                    y += 4;
                }
                else Draw.Disc(s.x, y - 4, 3.5f, c, c, 10);
                if (S.LName.V) { Draw.Text(s.x, y, g.L.Name + (g.N > 1 ? " x" + g.N : ""), c, 11, false, 1, true); y += 12; }
                if (S.LDist.V) Draw.Text(s.x, y, Mathf.RoundToInt(d) + "m", new Color(0.8f, 0.8f, 0.8f, a), 9, false, 1, true);
            }
        }

        static bool Box(Bounds b, out Rect r)
        {
            float x0 = 1e9f, y0 = 1e9f, x1 = -1e9f, y1 = -1e9f; bool ok = true;
            for (int i = 0; i < 8; i++)
            {
                Vector3 p = b.center + Vector3.Scale(b.extents, new Vector3((i & 1) * 2 - 1, (i & 2) - 1, (i >> 2) * 2 - 1));
                if (!Game.W2S(p, out var s)) { ok = false; break; }
                x0 = Mathf.Min(x0, s.x); y0 = Mathf.Min(y0, s.y); x1 = Mathf.Max(x1, s.x); y1 = Mathf.Max(y1, s.y);
            }
            r = new Rect(x0, y0, x1 - x0, y1 - y0);
            return ok && x1 > 0 && y1 > 0 && x0 < Screen.width && y0 < Screen.height;
        }

        static void Creatures(Vector3 eye)
        {
            float cx = Screen.width / 2f, cy = Screen.height / 2f;
            foreach (var a in Game.Animals)
            {
                if (a.T == null || a.Dead || a.Main == null || !(a.Side == 0 ? S.EShark.V : a.Side == 1 ? S.EHostile.V : S.EPassive.V)) continue;
                Vector3 mid = a.Mid; float d = (mid - eye).magnitude;
                if (d > S.EspRange.V) continue;
                Color c = a.Color;
                var h = a.E.stat_health;
                a.Hp = Mathf.Lerp(a.Hp, h.NormalValue, Time.deltaTime * 8);
                if (Box(a.Main.bounds, out var r))
                {
                    r.width = Mathf.Max(r.width, 8); r.height = Mathf.Max(r.height, 8);
                    var e = new EspInfo { X = r.x, Y = r.y, W = r.width, H = r.height, Hp = a.Hp, Name = a.Name, Dist = d, C = c, Alpha = Mathf.Clamp(1.3f - d / S.EspRange.V, 0.4f, 1) };
                    if (a.B is AI_NetworkBehaviour_Domestic pet && pet.IsTamed)
                    {
                        e.Flag("TAMED", new Color32(149, 184, 6, 255));
                        if (pet.IsStarving) e.Flag("HUNGRY", new Color32(255, 120, 60, 255));
                        if (a.B is AI_NetworkBehaviour_Domestic_Resource res && res.Resource != null && res.Resource.IsReady) e.Flag("READY", new Color32(255, 225, 77, 255));
                    }
                    if (a.Side == 0 && a.T.TryGetComponent<AI_StateMachine_Shark>(out var shark) && shark.currentState != null)
                    {
                        if (shark.currentState == shark.biteRaftState) e.Flag("BITING RAFT", new Color32(255, 60, 60, 255));
                    }
                    if (a.E.IsInvurnerable) e.Flag("INVULN", new Color32(120, 200, 255, 255));
                    Hud.Player(e);
                }
                else if (S.EspOof.V && a.Side < 2)
                {
                    Vector3 v = Game.Cam.transform.InverseTransformPoint(mid);
                    Hud.Arrow(cx, cy, Mathf.Atan2(-(Mathf.Abs(v.y) > Mathf.Abs(v.z) * 2 ? v.y : v.z), v.x), S.EspOofR.V, c);
                }
                if (S.EspSnap.V && Game.W2S(mid, out var s)) Draw.Line(cx, Screen.height, s.x, s.y, Fade(c, 0.6f));
            }
        }

        static void Tag(Vector3 at, string text, Color c, float d)
        {
            if (!Game.W2S(at, out var s)) return;
            float w = Draw.Width(text, 11, true) + 14;
            Draw.Rect(s.x - w / 2, s.y - 9, w, 17, new Color(0, 0, 0, 0.45f));
            Draw.Rect(s.x - w / 2, s.y - 9, 2, 17, c);
            Draw.Text(s.x + 1, s.y - 7, text, c, 11, true, 1, true);
            Draw.Text(s.x, s.y + 8, Mathf.RoundToInt(d) + "m", new Color(0.8f, 0.8f, 0.8f), 9, false, 1, true);
        }

        static void World(Vector3 eye)
        {
            if (S.Isl.V)
                foreach (var i in Game.Islands)
                {
                    if (i == null) continue;
                    float d = (i.transform.position - eye).magnitude;
                    if (d > 40 && d < S.IslR.V) Tag(i.transform.position + Vector3.up * 12, IslandName(i), S.IslC.C, d);
                }
            if (S.RaftMark.V)
            {
                float d = (Game.Raft.transform.position - eye).magnitude;
                if (d > 25) Tag(Game.Raft.transform.position + Vector3.up * 3, "Your raft", S.RaftMarkC.C, d);
            }
            if (S.Hurt.V)
                foreach (var p in Game.Pieces)
                {
                    if (p.B == null || p.B.NormalizedHealth >= 0.99f || (p.B.transform.position - eye).sqrMagnitude > 900 || !Game.W2S(p.B.transform.position, out var s)) continue;
                    Draw.Text(s.x, s.y, Mathf.RoundToInt(p.B.NormalizedHealth * 100) + "%", S.HurtC.C, 11, true, 1, true);
                }
            if (S.Station.V)
                foreach (var p in Game.Pieces)
                {
                    if (p.Stand == null || (p.B.transform.position - eye).sqrMagnitude > 225) continue;
                    foreach (var c in p.Stand.cookingSlots)
                        if (c != null && c.CurrentItem != null && !c.FakeSlot && Game.W2S(c.transform.position + Vector3.up * 0.2f, out var s))
                            Draw.Text(s.x, s.y, c.IsComplete ? "done" : Mathf.CeilToInt(Mathf.Max(0, c.CookingTimeLeft)) + "s", S.StationC.C, 11, true, 1, true);
                }
            if (S.Crew.V)
                foreach (var m in Game.Mates)
                {
                    float d = (m.transform.position - eye).magnitude;
                    if (!Game.W2S(m.transform.position + Vector3.up * 1.1f, out var t) || !Game.W2S(m.FeetPosition, out var b)) continue;
                    float h = Mathf.Max(10, b.y - t.y);
                    Hud.Player(new EspInfo { X = b.x - h * 0.24f, Y = t.y, W = h * 0.48f, H = h, Name = m.visualName, Dist = d, C = S.CrewC.C, Hp = m.Stats.stat_health.NormalValue });
                }
        }

        static readonly Dictionary<Landmark, string> names = new Dictionary<Landmark, string>();
        static string IslandName(Landmark l)
        {
            if (names.TryGetValue(l, out var n)) return n;
            if (names.Count > 200) names.Clear();
            n = l.name.Replace("(Clone)", "").Split('#')[0];
            string[] known = { "Vasagatan", "Balboa", "Caravan", "Tangaroa", "Varuna", "Temperance", "Utopia", "Pilot", "Boat", "Radio", "FloatingRaft", "Raft", "Big", "Small" };
            string[] shown = { "Vasagatan", "Balboa", "Caravan Town", "Tangaroa", "Varuna Point", "Temperance", "Utopia", "Plane crash", "Shipwreck", "Radio tower", "Floating raft", "Floating raft", "Big island", "Small island" };
            for (int i = 0; i < known.Length; i++) if (n.IndexOf(known[i], System.StringComparison.OrdinalIgnoreCase) >= 0) { n = shown[i]; break; }
            return names[l] = n;
        }

        public static void Icons()
        {
            foreach (var (s, r, a) in icons)
            {
                if (s == null || s.texture == null) continue;
                if (!uvs.TryGetValue(s, out var u))
                {
                    var v = s.uv;
                    float x0 = v.Min(p => p.x), y0 = v.Min(p => p.y);
                    uvs[s] = u = new Rect(x0, y0, v.Max(p => p.x) - x0, v.Max(p => p.y) - y0);
                }
                Draw.Sprite(s.texture, r, u, a);
            }
        }
    }

    public static class View
    {
        static Vector3 handBase; static float handFov; static Camera handCam;
        static bool third, bobOff, postOff, waterOff, fogOff, sea;
        static PostProcessingBehaviour post;
        static AzureSkyFogScattering fog;
        static UnderwaterIME under;
        static Camera cam;

        public static void Tick()
        {
            var me = Game.Me;
            if (me.HandCamera != handCam && me.HandCamera != null) { handCam = me.HandCamera; handBase = handCam.transform.localPosition; handFov = handCam.fieldOfView; }
            if (me.Camera != cam)
            {
                cam = me.Camera;
                post = cam.GetComponent<PostProcessingBehaviour>(); fog = cam.GetComponent<AzureSkyFogScattering>(); under = cam.GetComponent<UnderwaterIME>();
                postOff = waterOff = fogOff = false;
            }
            var tp = me.currentModel != null ? me.currentModel.thirdPersonSettings : null;
            if (tp != null && S.Third.On != third && Game.Alive) { third = S.Third.On; tp.ForceThirdPersonState(third); }

            if (S.Zoom.On && !Menu.Open) cam.fieldOfView = S.ZoomV.V;
            else if (S.Fov.On) cam.fieldOfView = S.FovV.V;
            if (handCam != null)
            {
                handCam.fieldOfView = S.HandFov.V ? S.HandFovV.V : handFov;
                handCam.transform.localPosition = handBase - (S.HandPos.V ? new Vector3(S.HandX.V, S.HandY.V, S.HandZ.V) : Vector3.zero);
            }
            if (S.NoBob.V && !Game.Third) { me.cameraBobAnimator.enabled = false; bobOff = true; }
            else if (bobOff) { me.cameraBobAnimator.enabled = !Game.Third; bobOff = false; }
            if (post != null && S.NoPost.V != postOff) { postOff = S.NoPost.V; post.enabled = !postOff; }
            if (under != null && S.ClearWater.V != waterOff) { waterOff = S.ClearWater.V; under.EffectEnabled = !waterOff; }
            bool noFog = S.NoFog.V || S.Sky.V;
            if (fog != null && noFog) { fog.enabled = false; fogOff = true; }
            else if (fogOff && fog != null) { fog.enabled = true; fogOff = false; }
            Sea();
        }

        static void Sea()
        {
            var w = SingletonGeneric<GameManager>.Singleton.water;
            if (w == null) return;
            if (S.Sea.V)
            {
                sea = true;
                w.Materials.GetParameterOverride(WaterMaterials.ColorParameter.DiffuseColor).Value = S.SeaC.C;
                w.Materials.GetParameterOverride(WaterMaterials.ColorParameter.DepthColor).Value = S.SeaDeepC.C;
            }
            else if (sea)
            {
                sea = false;
                w.Materials.ResetParameter(WaterMaterials.ColorParameter.DiffuseColor);
                w.Materials.ResetParameter(WaterMaterials.ColorParameter.DepthColor);
            }
        }

        public static void Reset() { cam = handCam = null; third = bobOff = postOff = waterOff = fogOff = sea = false; S.Third.B.Toggled = false; }
    }

    public static class World
    {
        static bool held, fog;
        static Color fogC, amb, bg;
        static float fogD, ambI;
        static FogMode fogM;
        static UnityEngine.Rendering.AmbientMode ambM;
        static CameraClearFlags flags;
        static Light sun; static Color sunC; static float sunI;
        static Camera cam;

        public static void Set(Camera c)
        {
            if (held) Undo();
            if (!(S.NoFog.V || S.FogOn.V || S.Night.V || S.Sky.V || S.Bright.On)) return;
            held = true; cam = c;
            fog = RenderSettings.fog; fogC = RenderSettings.fogColor; fogD = RenderSettings.fogDensity; fogM = RenderSettings.fogMode;
            amb = RenderSettings.ambientLight; ambM = RenderSettings.ambientMode; ambI = RenderSettings.ambientIntensity;
            flags = c.clearFlags; bg = c.backgroundColor;
            var sky = ComponentManager<AzureSkyController>.Value;
            sun = sky != null ? sky.m_lightComponent : null;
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
            if (S.Bright.On)
            {
                RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Flat;
                RenderSettings.ambientLight = Color.white * (S.BrightV.V / 100);
            }
            if (S.Sky.V && c.clearFlags == CameraClearFlags.Skybox) { c.clearFlags = CameraClearFlags.SolidColor; c.backgroundColor = S.SkyC.C; }
        }

        public static void Undo()
        {
            if (!held) return;
            held = false;
            RenderSettings.fog = fog; RenderSettings.fogColor = fogC; RenderSettings.fogDensity = fogD; RenderSettings.fogMode = fogM;
            RenderSettings.ambientMode = ambM; RenderSettings.ambientLight = amb; RenderSettings.ambientIntensity = ambI;
            if (cam != null) { cam.clearFlags = flags; cam.backgroundColor = bg; }
            if (sun != null) { sun.color = sunC; sun.intensity = sunI; }
        }
    }
}
