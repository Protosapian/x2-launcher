using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace KerbalSense
{
    public static class Tele
    {
        class Place { public string Name; public double Lat, Lon, Alt = double.NaN; }
        class Mark { public CelestialBody Body; public bool Ground, Flat; public double Lat, Lon; public Orbit O; }

        public static readonly List<string> Names = new List<string>();
        public static readonly List<string> PlaceNames = new List<string>();
        static readonly List<CelestialBody> bodies = new List<CelestialBody>();
        static readonly List<Place> places = new List<Place>();
        static CelestialBody shown;
        static Mark last, saved;

        static CelestialBody Body => S.Where.Sel >= 0 && S.Where.Sel < bodies.Count ? bodies[S.Where.Sel] : null;

        public static void Tick()
        {
            if (FlightGlobals.fetch == null || FlightGlobals.Bodies.Count == 0) return;
            if (bodies.Count != FlightGlobals.Bodies.Count || !bodies[0])
            {
                bodies.Clear(); Names.Clear();
                shown = null;
                last = saved = null;
                Add(FlightGlobals.Bodies[0], 0);
                S.Where.Sel = Mathf.Max(0, bodies.IndexOf(FlightGlobals.GetHomeBody()));
            }
            if (S.Spot.V == 1 && Body != shown) FindPlaces(Body);
            else if (S.Spot.V != 1 && shown != null) { shown = null; places.Clear(); PlaceNames.Clear(); }
        }

        static void Add(CelestialBody b, int depth)
        {
            if (bodies.Contains(b)) return;
            bodies.Add(b);
            Names.Add(new string(' ', Math.Max(0, depth - 1) * 4) + b.bodyName);
            foreach (var m in b.orbitingBodies.OrderBy(m => m.orbit.semiMajorAxis)) Add(m, depth + 1);
        }

        static void FindPlaces(CelestialBody b)
        {
            shown = b;
            places.Clear(); PlaceNames.Clear();
            S.Places.Sel = 0; S.Places.Scroll = 0;
            if (b == null) return;
            var setup = PSystemSetup.Instance;
            if (setup)
            {
                foreach (var f in setup.SpaceCenterFacilities)
                    if (f.hostBody == b && f.spawnPoints != null)
                        foreach (var p in f.spawnPoints) if (p.latlonaltSet) places.Add(new Place { Name = f.facilityName, Lat = p.latitude, Lon = p.longitude, Alt = p.altitude });
                foreach (var l in setup.LaunchSites)
                    if (l.Body == b && l.spawnPoints != null && !places.Any(q => q.Name == l.name))
                        foreach (var p in l.spawnPoints) if (p.latlonaltSet) places.Add(new Place { Name = l.name, Lat = p.latitude, Lon = p.longitude, Alt = p.altitude });
            }
            // Easter eggs sit a short walk away, so the ship doesn't land inside them.
            double off = 150 / b.Radius * 180 / Math.PI;
            foreach (var c in b.GetComponentsInChildren<PQSCity>(true))
            {
                if (c.name == "KSC") continue;
                var n = ((Vector3d)c.repositionRadial).normalized;
                places.Add(new Place { Name = Nice(c.name), Lat = Math.Asin(n.y) * 180 / Math.PI + off, Lon = Math.Atan2(n.z, n.x) * 180 / Math.PI });
            }
            foreach (var c in b.GetComponentsInChildren<PQSCity2>(true))
                places.Add(new Place { Name = Nice(c.objectName == "" ? c.name : c.objectName), Lat = c.lat + off, Lon = c.lon });
            var twice = places.GroupBy(p => p.Name).Where(g => g.Count() > 1).ToList();
            foreach (var g in twice) { int i = 1; foreach (var p in g) p.Name += " " + i++; }
            PlaceNames.AddRange(places.Select(p => p.Name));
            if (places.Count == 0) PlaceNames.Add("nothing special here");
        }

        static string Nice(string s)
        {
            s = s.Replace("(Clone)", "").Replace("_", " ").Replace("PQSCity", "").Trim();
            return s.StartsWith("#") ? KSP.Localization.Localizer.Format(s) : s;
        }

        static Vessel Ready()
        {
            var v = FlightGlobals.ActiveVessel;
            if (!FlightGlobals.ready || !v || v.state == Vessel.State.DEAD) { Hud.Log("Fly a ship first"); return null; }
            if (FlightDriver.Pause) { Hud.Log("Unpause first"); return null; }
            return v;
        }

        static Mark Here(Vessel v) => new Mark
        {
            Body = v.mainBody, Ground = v.LandedOrSplashed, Lat = v.latitude, Lon = v.longitude, O = new Orbit(v.orbit),
            Flat = Math.Abs(Vector3d.Dot(v.ReferenceTransform.up, v.upAxis)) < 0.6
        };

        static void Prepare(Vessel v)
        {
            last = Here(v);
            Move.Forget();
            TimeWarp.SetRate(0, true, false);
            foreach (var c in v.FindPartModulesImplementing<LaunchClamp>()) c.Release();
        }

        static double Low(CelestialBody b) =>
            b.isStar ? b.Radius * 4 : b.Radius + Math.Max(Math.Max(b.atmosphere ? b.atmosphereDepth * 1.2 : 0, b.Radius * 0.12), 12000);

        public static void Orbit()
        {
            var v = Ready(); var b = Body;
            if (!v || !b) return;
            double low = Low(b), far = double.IsInfinity(b.sphereOfInfluence) || b.isStar ? 1.2e11 : b.sphereOfInfluence * 0.9, r = low;
            if (S.High.V == 1) r = low + b.Radius;
            if (S.High.V == 2) r = low + b.Radius * 5;
            if (S.High.V == 3) r = far;
            if (S.High.V == 4) r = b.Radius + S.HighV.V * 1000;
            r = Math.Max(Math.Min(r, far), Math.Min(b.Radius * 1.02, far));
            Prepare(v);
            Go(b, S.Inc.V, 0, r, 0, 0, Bright(b, r));
            Hud.Log($"Orbiting {b.bodyName} at {Hud.Far(r - b.Radius)}");
        }

        static void Go(CelestialBody b, double inc, double ecc, double sma, double lan, double arg, double mna) =>
            FlightGlobals.fetch.SetShipOrbit(FlightGlobals.Bodies.IndexOf(b), ecc, sma, inc, lan, mna, arg, 0);

        // Picks where on the circle to arrive, so it's over the sunny side and heading into daylight.
        static double Bright(CelestialBody b, double r)
        {
            if (b.isStar) return 0;
            double ut = Planetarium.GetUniversalTime(), best = 0, top = -2;
            var sun = (Planetarium.fetch.Sun.position - b.position).normalized;
            for (int i = 0; i < 24; i++)
            {
                double m = i * Math.PI / 12;
                var o = new Orbit(S.Inc.V, 0, r, 0, 0, m, ut, b);
                double d = Vector3d.Dot(o.getRelativePositionAtUT(ut).xzy.normalized, sun);
                if (d > top) { top = d; best = m; }
            }
            return best - Math.PI / 6;
        }

        public static void Land()
        {
            var v = Ready(); var b = Body;
            if (!v || !b) return;
            if (!b.hasSolidSurface || b.pqsController == null) { Hud.Log(b.bodyName + " has no ground, go into orbit instead"); return; }
            double lat = S.Lat.V, lon = S.Lon.V, alt = double.NaN;
            string to = b.bodyName;
            if (S.Spot.V == 1)
            {
                if (S.Places.Sel >= places.Count) { Hud.Log("Nothing special here, pick another way to land"); return; }
                var p = places[S.Places.Sel];
                lat = p.Lat; lon = p.Lon; alt = p.Alt; to = p.Name;
            }
            if (S.Spot.V == 0 && !Random(b, out lat, out lon)) Hud.Log("No good spot found, landing anywhere");
            Prepare(v);
            Put(v, b, lat, lon, alt, S.Pose.V == 1);
            Hud.Log("Landing at " + to);
        }

        static bool Random(CelestialBody b, out double lat, out double lon)
        {
            var sun = (Planetarium.fetch.Sun.position - b.position).normalized;
            lat = lon = 0;
            for (int i = 0; i < 300; i++)
            {
                lat = Math.Asin(UnityEngine.Random.Range(-0.94f, 0.94f)) * 180 / Math.PI;
                lon = UnityEngine.Random.Range(-180f, 180f);
                if (S.Day.V && Vector3d.Dot(b.GetSurfaceNVector(lat, lon), sun) < 0.3) continue;
                double h = b.TerrainAltitude(lat, lon, true);
                if (b.ocean && h < 5) continue;
                // About 100 m each way, to stay off steep hills.
                double d = 100 / b.Radius * 180 / Math.PI;
                if (Math.Abs(b.TerrainAltitude(lat + d, lon, true) - h) > 12 || Math.Abs(b.TerrainAltitude(lat, lon + d, true) - h) > 12) continue;
                return true;
            }
            return false;
        }

        static void Put(Vessel v, CelestialBody b, double lat, double lon, double alt, bool flat)
        {
            Vector3 down = flat ? v.ReferenceTransform.forward : -v.ReferenceTransform.up, at = v.vesselTransform.position;
            float reach = 0.5f;
            foreach (var p in v.parts)
                foreach (var c in p.GetPartColliders())
                {
                    if (!c || !c.enabled || c.isTrigger) continue;
                    Vector3 e = c.bounds.extents;
                    reach = Mathf.Max(reach, Vector3.Dot(c.bounds.center - at, down) + Mathf.Abs(e.x * down.x) + Mathf.Abs(e.y * down.y) + Mathf.Abs(e.z * down.z));
                }
            double ground = Math.Max(0, b.TerrainAltitude(lat, lon, true)), above = double.IsNaN(alt) ? 0 : Math.Max(0, alt - ground);
            FlightGlobals.fetch.SetVesselPosition(FlightGlobals.Bodies.IndexOf(b), lat, lon, above + reach + 2, Vector3.zero, true, S.Soft.V, 0.1);
            if (!flat) return;
            // The game always stands ships up. Planes need their belly down and nose north.
            Vector3 up = (v.vesselTransform.position - b.position).normalized, north = Vector3.ProjectOnPlane(b.transform.up, up).normalized;
            v.SetRotation(Quaternion.LookRotation(-up, north) * Quaternion.Inverse(v.ReferenceTransform.rotation) * v.vesselTransform.rotation);
        }

        static void Return(Mark m, string text)
        {
            var v = Ready();
            if (!v) return;
            if (m == null) { Hud.Log("Nowhere to go back to yet"); return; }
            Prepare(v);
            if (m.Ground) Put(v, m.Body, m.Lat, m.Lon, double.NaN, m.Flat);
            else
            {
                double ut = Planetarium.GetUniversalTime();
                var o = new Orbit();
                o.UpdateFromStateVectors(m.O.getRelativePositionAtUT(ut), m.O.getOrbitalVelocityAtUT(ut), m.Body, ut);
                Go(m.Body, o.inclination, o.eccentricity, o.semiMajorAxis, o.LAN, o.argumentOfPeriapsis, o.meanAnomalyAtEpoch);
            }
            Hud.Log(text);
        }

        public static void Undo() => Return(last, "Went back");
        public static void Back() => Return(saved, "Went to your saved spot");
        public static void Save() { var v = Ready(); if (v) { saved = Here(v); Hud.Log("Saved this spot"); } }

        public static void To(Vessel t)
        {
            var v = Ready();
            if (!v) return;
            if (t == v) { Hud.Log("That's the ship you fly"); return; }
            Prepare(v);
            if (t.LandedOrSplashed)
            {
                double off = S.Near.V / t.mainBody.Radius * 180 / Math.PI;
                Put(v, t.mainBody, t.latitude + (t.latitude > 0 ? -off : off), t.longitude, double.NaN, S.Pose.V == 1);
            }
            else FlightGlobals.fetch.SetShipOrbitRendezvous(t, new Vector3d(0, -S.Near.V, 0), Vector3d.zero);
            Hud.Log("Next to " + t.GetDisplayName());
        }

        public static void Shape(bool flip)
        {
            var v = Ready();
            if (!v) return;
            if (v.packed) { Hud.Log("Stop fast forward first"); return; }
            if (v.LandedOrSplashed) { Hud.Log("You're on the ground"); return; }
            Vector3d vel = v.orbit.GetVel(), up = v.upAxis, want = -vel;
            if (!flip)
            {
                var side = Vector3d.Exclude(up, vel);
                if (side.magnitude < 1) side = Vector3d.Cross(v.mainBody.transform.up, up);
                want = side.normalized * Math.Sqrt(v.mainBody.gravParameter / (v.CoMD - v.mainBody.position).magnitude);
            }
            v.ChangeWorldVelocity(want - vel);
            v.IgnoreGForces(20);
            Hud.Log(flip ? "Going the other way" : "Orbit is a circle now");
        }
    }
}
