using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace KerbalSense
{
    public static class World
    {
        public static readonly List<string> ShipNames = new List<string>();
        static readonly List<Vessel> ships = new List<Vessel>();
        static readonly Dictionary<CelestialBody, float[]> limits = new Dictionary<CelestialBody, float[]>();
        static float[] rates;
        static float next, drag, lift, zoom;
        static bool gravOn, dragOn, liftOn, slowOn, fovOn, zoomOn, clipOn, looseOn;

        public static Vessel Picked()
        {
            var v = S.Ships.Sel >= 0 && S.Ships.Sel < ships.Count ? ships[S.Ships.Sel] : null;
            if (!v) Hud.Log("Pick a ship from the list first");
            return v;
        }

        // Runs while loading too, so a setting never outlives the scene it was changed in.
        public static void Tick()
        {
            bool flight = HighLogic.LoadedSceneIsFlight && FlightGlobals.ready;

            if (S.Grav.On && flight) { PhysicsGlobals.GraviticForceMultiplier = S.GravV.V / 100; gravOn = true; }
            else if (gravOn) { PhysicsGlobals.GraviticForceMultiplier = 1; gravOn = false; }

            if (S.Drag.On && flight) { if (!dragOn) drag = PhysicsGlobals.DragMultiplier; PhysicsGlobals.DragMultiplier = drag * S.DragV.V / 100; dragOn = true; }
            else if (dragOn) { PhysicsGlobals.DragMultiplier = drag; dragOn = false; }

            if (S.Lift.On && flight) { if (!liftOn) lift = PhysicsGlobals.LiftMultiplier; PhysicsGlobals.LiftMultiplier = lift * S.LiftV.V / 100; liftOn = true; }
            else if (liftOn) { PhysicsGlobals.LiftMultiplier = lift; liftOn = false; }

            if (HighLogic.LoadedSceneIsEditor && S.Clip.V != clipOn) CheatOptions.AllowPartClipping = clipOn = S.Clip.V;
            if (HighLogic.LoadedSceneIsEditor && S.Loose.V != looseOn) CheatOptions.NonStrictAttachmentOrientation = looseOn = S.Loose.V;

            Clock(flight);
            Camera(flight);

            if (Time.unscaledTime < next) return;
            next = Time.unscaledTime + 0.5f;
            if (S.Rich.V && Funding.Instance && Funding.Instance.Funds < S.Cash.V * 1000) Funding.Instance.AddFunds(S.Cash.V * 1000 - Funding.Instance.Funds, TransactionReasons.Cheating);
            if (S.Smart.V && ResearchAndDevelopment.Instance && ResearchAndDevelopment.Instance.Science < S.Sci.V) ResearchAndDevelopment.Instance.AddScience(S.Sci.V - ResearchAndDevelopment.Instance.Science, TransactionReasons.Cheating);
            List(flight);
        }

        static void List(bool flight)
        {
            var was = S.Ships.Sel >= 0 && S.Ships.Sel < ships.Count ? ships[S.Ships.Sel] : null;
            ships.Clear(); ShipNames.Clear();
            if (!flight || !FlightGlobals.ActiveVessel) return;
            var me = FlightGlobals.ActiveVessel;
            ships.AddRange(FlightGlobals.Vessels.Where(v => v && v != me && v.state != Vessel.State.DEAD && v.vesselType != VesselType.SpaceObject && v.vesselType != VesselType.Debris && v.vesselType != VesselType.Flag)
                .OrderBy(v => (v.GetWorldPos3D() - me.GetWorldPos3D()).sqrMagnitude));
            foreach (var v in ships) ShipNames.Add(Hud.Far((v.GetWorldPos3D() - me.GetWorldPos3D()).magnitude) + "  " + v.GetDisplayName());
            S.Ships.Sel = was ? ships.IndexOf(was) : S.Ships.Sel < ships.Count ? S.Ships.Sel : 0;
        }

        static void Clock(bool flight)
        {
            var w = TimeWarp.fetch;
            bool slow = S.Slow.On && flight && w && TimeWarp.CurrentRateIndex == 0 && !FlightDriver.Pause;
            if (slow) { Time.timeScale = S.SlowV.V / 100; Time.fixedDeltaTime = 0.02f * Time.timeScale; }
            else if (slowOn && !FlightDriver.Pause)
            {
                Time.timeScale = w && TimeWarp.WarpMode == TimeWarp.Modes.LOW ? TimeWarp.CurrentRate : 1;
                Time.fixedDeltaTime = 0.02f * Time.timeScale;
            }
            if (!FlightDriver.Pause) slowOn = slow;

            if (S.WarpAny.On && flight)
            {
                if (limits.Count == 0)
                    foreach (var b in FlightGlobals.Bodies)
                    {
                        limits[b] = b.timeWarpAltitudeLimits;
                        b.timeWarpAltitudeLimits = new float[b.timeWarpAltitudeLimits.Length];
                    }
            }
            else if (limits.Count > 0)
            {
                foreach (var l in limits) if (l.Key) l.Key.timeWarpAltitudeLimits = l.Value;
                limits.Clear();
            }

            if (S.WarpPhy.On && w)
            {
                if (rates == null) rates = w.physicsWarpRates;
                float top = S.WarpV.V;
                if (w.physicsWarpRates == rates || w.physicsWarpRates[w.physicsWarpRates.Length - 1] != top)
                    w.physicsWarpRates = rates.Select((r, i) => i == 0 ? 1 : Mathf.Round(Mathf.Lerp(1, top, i / (rates.Length - 1f)))).ToArray();
            }
            else if (rates != null) { if (w) w.physicsWarpRates = rates; rates = null; }
        }

        static void Camera(bool flight)
        {
            var c = FlightCamera.fetch;
            if (!c) { fovOn = zoomOn = false; return; }
            if (S.Fov.On && flight) { if (c.FieldOfView != S.FovV.V) c.SetFoV(S.FovV.V); fovOn = true; }
            else if (fovOn) { c.SetFoV(c.fovDefault); fovOn = false; }
            if (S.Zoom.On && flight) { if (!zoomOn) zoom = c.minDistance; c.minDistance = 0.3f; zoomOn = true; }
            else if (zoomOn) { c.minDistance = zoom; zoomOn = false; }
        }

        public static void Skip(double seconds)
        {
            if (!TimeWarp.fetch) { Hud.Log("Time doesn't run here"); return; }
            TimeWarp.fetch.WarpTo(Planetarium.GetUniversalTime() + seconds);
        }

        public static void Boom(Vessel v)
        {
            string n = v.GetDisplayName();
            if (v.loaded) foreach (var p in v.parts.ToArray()) { if (p && p.State != PartStates.DEAD) p.explode(); }
            else v.Die();
            Hud.Log("Blew up " + n);
        }

        public static void Career(string s)
        {
            var rd = ResearchAndDevelopment.Instance;
            switch (s)
            {
                case "money":
                    if (!Funding.Instance) { Hud.Log("This save has no money"); return; }
                    Funding.Instance.AddFunds(S.Cash.V * 1000, TransactionReasons.Cheating); Hud.Log("Added money"); break;
                case "science":
                    if (!rd) { Hud.Log("This save has no science"); return; }
                    rd.AddScience(S.Sci.V, TransactionReasons.Cheating); Hud.Log("Added science"); break;
                case "rep":
                    if (!Reputation.Instance) { Hud.Log("This save has no reputation"); return; }
                    Reputation.Instance.AddReputation(S.Rep.V, TransactionReasons.Cheating); Hud.Log("Added reputation"); break;
                case "tech":
                    if (!rd) { Hud.Log("Everything is unlocked in this save already"); return; }
                    rd.CheatTechnology(); Hud.Log("Researched everything"); break;
                case "build":
                    if (HighLogic.LoadedScene != GameScenes.SPACECENTER) { Hud.Log("Go to the space center first"); return; }
                    if (HighLogic.CurrentGame.Mode != global::Game.Modes.CAREER || !ScenarioUpgradeableFacilities.Instance) { Hud.Log("Only career saves have upgrades"); return; }
                    ScenarioUpgradeableFacilities.Instance.CheatFacilities(); Hud.Log("Upgraded all buildings"); break;
                case "contracts":
                    var cs = Contracts.ContractSystem.Instance;
                    if (!cs) { Hud.Log("This save has no contracts"); return; }
                    int done = cs.Contracts.Where(c => c.ContractState == Contracts.Contract.State.Active).ToArray().Count(c => c.Complete());
                    Hud.Log(done == 0 ? "No active contracts" : "Finished " + done + (done == 1 ? " contract" : " contracts")); break;
            }
        }

        public static void Crew(string s)
        {
            var g = HighLogic.CurrentGame;
            if (g == null || g.CrewRoster == null) { Hud.Log("Open a save first"); return; }
            var all = g.CrewRoster.Crew.ToArray();
            switch (s)
            {
                case "revive":
                    var dead = all.Where(k => k.rosterStatus == ProtoCrewMember.RosterStatus.Dead || k.rosterStatus == ProtoCrewMember.RosterStatus.Missing).ToArray();
                    foreach (var k in dead) k.rosterStatus = ProtoCrewMember.RosterStatus.Available;
                    Hud.Log(dead.Length == 0 ? "Nobody is dead" : "Brought back " + string.Join(", ", dead.Take(4).Select(k => k.name)) + (dead.Length > 4 ? " and more" : "")); break;
                case "levels":
                    foreach (var k in all) KerbalRoster.SetExperienceLevel(k, KerbalRoster.GetExperienceMaxLevel());
                    Hud.Log("Everyone is max level"); break;
                case "brave":
                    foreach (var k in all) { k.isBadass = true; k.courage = 1; }
                    Hud.Log("Everyone is brave now"); break;
                case "hire":
                    for (int i = 0; i < (int)S.HireN.V; i++)
                    {
                        var k = g.CrewRoster.GetNewKerbal(ProtoCrewMember.KerbalType.Crew);
                        if (S.HireK.V > 0) KerbalRoster.SetExperienceTrait(k, S.HireK.Items[S.HireK.V]);
                        k.rosterStatus = ProtoCrewMember.RosterStatus.Available;
                    }
                    Hud.Log("Hired " + (int)S.HireN.V); break;
            }
        }
    }
}
