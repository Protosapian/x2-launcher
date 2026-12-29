using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace KerbalSense
{
    public static class Esp
    {
        static readonly HashSet<Part> lit = new HashSet<Part>();
        static readonly Color ink = new Color(0, 0, 0, 0.7f);
        static Color A(Color c, float a) { c.a *= a; return c; }

        public static void Glow()
        {
            if (!S.Cham.On && !S.ChamO.On && lit.Count == 0) return;
            foreach (var p in lit.Where(p => !p || !Wants(p.vessel)).ToList())
            {
                if (p) p.Highlight(false);
                lit.Remove(p);
            }
            foreach (var v in FlightGlobals.VesselsLoaded)
            {
                if (!v || !Wants(v)) continue;
                Color c = v == FlightGlobals.ActiveVessel ? S.ChamC.C : S.ChamOC.C;
                for (int i = 0; i < v.parts.Count; i++)
                {
                    var p = v.parts[i];
                    if (!p || p.State == PartStates.DEAD) continue;
                    if (S.ChamK.V == 1) c = Color.HSVToRGB(Mathf.Repeat(Time.unscaledTime * 0.15f + i * 0.02f, 1), 0.7f, 1);
                    if (S.ChamK.V == 2)
                    {
                        float h = Mathf.Clamp01((float)Math.Max(p.temperature / p.maxTemp, p.skinTemperature / p.skinMaxTemp));
                        c = Color.HSVToRGB((1 - h) * 0.6f, 0.9f, 1);
                    }
                    p.Highlight(c);
                    lit.Add(p);
                }
            }
        }

        static bool Wants(Vessel v) => v && (v == FlightGlobals.ActiveVessel ? S.Cham.On : S.ChamO.On);

        static bool map;
        static Camera cam;

        static bool At(Vector3d w, out Vector2 s)
        {
            Vector3 p = cam.WorldToScreenPoint(map ? ScaledSpace.LocalToScaledSpace(w) : w);
            s = new Vector2(p.x, Screen.height - p.y);
            return p.z > 0 && s.x > -200 && s.y > -200 && s.x < Screen.width + 200 && s.y < Screen.height + 200;
        }

        static bool Behind(Vector3d from, Vector3d to, CelestialBody skip)
        {
            Vector3d d = to - from; double len = d.magnitude; d /= len;
            foreach (var b in FlightGlobals.Bodies)
            {
                if (b == skip) continue;
                double t = Vector3d.Dot(b.position - from, d);
                if (t <= 0 || t >= len) continue;
                if ((from + d * t - b.position).magnitude < b.Radius * 0.995) return true;
            }
            return false;
        }

        public static void Render()
        {
            if (!S.Esp.On) return;
            map = MapView.MapIsEnabled;
            cam = map ? PlanetariumCamera.Camera : FlightCamera.fetch.mainCamera;
            var me = FlightGlobals.ActiveVessel;
            if (!cam || !me) return;
            Vector3d eye = map ? (Vector3d)me.GetWorldPos3D() : (Vector3d)cam.transform.position, from = me.GetWorldPos3D();

            if (S.EspK.Has(2))
                foreach (var b in FlightGlobals.Bodies)
                {
                    if (!At(b.position, out var s) || S.EspHide.V && Behind(eye, b.position, b)) continue;
                    double d = (b.position - from).magnitude;
                    // Standing on it, its middle is under your feet and only gets in the way.
                    if (!map && b == me.mainBody && d < b.Radius * 1.3) continue;
                    if (!map)
                    {
                        float r = (float)(b.Radius / Math.Max(1, (b.position - eye).magnitude)) * Screen.height / (2 * Mathf.Tan(cam.fieldOfView * Mathf.Deg2Rad / 2));
                        if (r < Screen.height) Draw.Circle(s.x, s.y, Mathf.Max(5, r + 3), S.EspBodyC.WithA(0.6f), 1, 64);
                    }
                    Draw.Text(s.x + 9, s.y - 14, b.bodyName, S.EspBodyC.C, 11, true, 0, true);
                    if (S.EspDist.V) Draw.Text(s.x + 9, s.y - 1, Hud.Far(d - b.Radius), S.EspBodyC.WithA(0.7f), 9, false, 0, true);
                }

            foreach (var v in FlightGlobals.Vessels)
            {
                if (!v || v == me || v.state == Vessel.State.DEAD) continue;
                var t = v.vesselType;
                int kind = v.isEVA ? 1 : t == VesselType.Debris || t == VesselType.DroppedPart ? 3 : t == VesselType.Flag ? 4 : t == VesselType.SpaceObject ? 5 : 0;
                if (!S.EspK.Has(kind)) continue;
                Vector3d w = v.GetWorldPos3D(); double d = (w - from).magnitude;
                if (S.EspMax.V < S.EspMax.Max && d > S.EspMax.V * 1000) continue;
                if (!At(w, out var s) || S.EspHide.V && Behind(eye, w, null)) continue;
                One(v, s, d, kind == 1 ? S.EspManC.C : S.EspC.C, me);
            }
        }

        static void One(Vessel v, Vector2 s, double d, Color c, Vessel me)
        {
            float x0 = s.x - 6, y0 = s.y - 6, x1 = s.x + 6, y1 = s.y + 6;
            if (v.loaded && !map)
                foreach (var p in v.parts)
                {
                    if (!p || !At(p.transform.position, out var q)) continue;
                    float m = Mathf.Min(200, 0.9f * Screen.height / Mathf.Max(1, Vector3.Distance(cam.transform.position, p.transform.position)) / (2 * Mathf.Tan(cam.fieldOfView * Mathf.Deg2Rad / 2)));
                    x0 = Mathf.Min(x0, q.x - m); y0 = Mathf.Min(y0, q.y - m); x1 = Mathf.Max(x1, q.x + m); y1 = Mathf.Max(y1, q.y + m);
                }
            float x = Mathf.Round(x0), y = Mathf.Round(y0), w = Mathf.Round(x1 - x0), h = Mathf.Round(y1 - y0);
            if (S.EspLine.V) Draw.Line(Screen.width / 2f, Screen.height, s.x, y + h, A(c, 0.6f));
            if (S.EspBox.V)
            {
                if (S.EspStyle.V == 0) { Draw.Frame(x - 1, y - 1, w + 2, h + 2, ink); Draw.Frame(x + 1, y + 1, w - 2, h - 2, ink); Draw.Frame(x, y, w, h, c); }
                else
                {
                    float l = Mathf.Max(3, Mathf.Round(Mathf.Min(w, h) * 0.28f));
                    for (int k = 0; k < 2; k++)
                    {
                        Color32 col = k == 0 ? A(ink, c.a) : c; float g = 1 - k, t = 1 + g * 2, m = l + g * 2;
                        for (int i = 0; i < 4; i++)
                        {
                            float cx = i % 2 == 0 ? x - g : x + w - g, cy = i < 2 ? y - g : y + h - g;
                            Draw.Rect(i % 2 == 0 ? cx : cx - l, cy - (i < 2 ? 0 : 1), m, t, col);
                            Draw.Rect(cx - (i % 2 == 0 ? 0 : 1), i < 2 ? cy : cy - l, t, m, col);
                        }
                    }
                }
            }
            if (S.EspFuel.V && v.loaded && !v.isEVA)
            {
                float f = Hud.FuelOf(v);
                if (f >= 0)
                {
                    Draw.Rect(x - 7, y - 1, 4, h + 2, ink);
                    Draw.Rect(x - 6, y + h - Mathf.Round(h * f), 2, Mathf.Round(h * f), Color.HSVToRGB(f * 0.33f, 0.85f, 0.95f));
                }
            }
            float cxm = x + w / 2, ty = y + h + 2;
            if (S.EspName.V) Draw.Text(cxm, y - 15, v.GetDisplayName(), c, 11, false, 1, true);
            if (S.EspDist.V) { Draw.Text(cxm, ty, Hud.Far(d), Color.white, 9, false, 1, true); ty += 11; }
            if (S.EspSpd.V && v.mainBody == me.mainBody)
                Draw.Text(cxm, ty, Hud.Pace((v.orbit.GetVel() - me.orbit.GetVel()).magnitude), new Color(0.75f, 0.75f, 0.75f), 9, false, 1, true);
        }
    }
}
