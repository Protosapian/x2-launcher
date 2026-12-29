using System;
using System.Collections.Generic;
using System.Linq;
using ModuleWheels;
using UnityEngine;

namespace KerbalSense
{
    // Changes numbers on game objects and puts the original numbers back when the cheat goes off or the object is no longer covered.
    public class Keep<T> where T : UnityEngine.Object
    {
        readonly Dictionary<T, double[]> old = new Dictionary<T, double[]>();
        readonly Func<T, double[]> read;
        readonly Action<T, double[]> write;
        public Keep(Func<T, double[]> r, Action<T, double[]> w) { read = r; write = w; }

        public void Run(bool on, IEnumerable<T> items, Func<double, double> change)
        {
            if (!on && old.Count == 0) return;
            var now = on ? new HashSet<T>(items) : new HashSet<T>();
            foreach (var o in old.Keys.Where(o => !o || !now.Contains(o)).ToList())
            {
                if (o) write(o, old[o]);
                old.Remove(o);
            }
            foreach (var o in now)
            {
                if (!old.TryGetValue(o, out var v)) old[o] = v = read(o);
                write(o, v.Select(change).ToArray());
            }
        }
    }

    public static class Ship
    {
        public static readonly List<Vessel> Mine = new List<Vessel>();
        static IEnumerable<Part> Parts => Mine.SelectMany(v => v.parts).Where(p => p && p.State != PartStates.DEAD);
        static IEnumerable<T> Mods<T>() where T : PartModule => Parts.SelectMany(p => p.Modules.OfType<T>());

        static readonly Keep<Part> crash = new Keep<Part>(p => new double[] { p.crashTolerance }, (p, v) => p.crashTolerance = (float)v[0]);
        static readonly Keep<Part> heat = new Keep<Part>(p => new double[] { p.tempExplodeChance }, (p, v) => p.tempExplodeChance = (float)v[0]);
        static readonly Keep<Part> gee = new Keep<Part>(p => new double[] { p.gExplodeChance, p.presExplodeChance }, (p, v) => { p.gExplodeChance = (float)v[0]; p.presExplodeChance = (float)v[1]; });
        static readonly Keep<ModuleWheelDamage> wheel = new Keep<ModuleWheelDamage>(m => new double[] { m.stressTolerance, m.impactDamageVelocity }, (m, v) => { m.stressTolerance = (float)v[0]; m.impactDamageVelocity = (float)v[1]; });
        static readonly Keep<ModuleDeployablePart> panel = new Keep<ModuleDeployablePart>(m => new double[] { m.isBreakable ? 1 : 0 }, (m, v) => m.isBreakable = v[0] == 1);
        static readonly Keep<ModuleParachute> chute = new Keep<ModuleParachute>(m => new[] { m.chuteMaxTemp }, (m, v) => m.chuteMaxTemp = v[0]);
        static readonly Keep<ModuleEngines> snap = new Keep<ModuleEngines>(m => new double[] { m.useEngineResponseTime ? 1 : 0 }, (m, v) => m.useEngineResponseTime = v[0] == 1);
        static readonly Keep<ModuleEngines> srb = new Keep<ModuleEngines>(m => new double[] { m.throttleLocked ? 1 : 0, m.allowShutdown ? 0 : 1, m.allowRestart ? 0 : 1 }, (m, v) => { m.throttleLocked = v[0] == 1; m.allowShutdown = v[1] == 0; m.allowRestart = v[2] == 0; });
        static readonly Keep<ModuleReactionWheel> turn = new Keep<ModuleReactionWheel>(m => new double[] { m.PitchTorque, m.YawTorque, m.RollTorque }, (m, v) => { m.PitchTorque = (float)v[0]; m.YawTorque = (float)v[1]; m.RollTorque = (float)v[2]; });
        static readonly Keep<ModuleRCS> rcs = new Keep<ModuleRCS>(m => new double[] { m.thrusterPower }, (m, v) => m.thrusterPower = (float)v[0]);
        static readonly Keep<Vessel> power = new Keep<Vessel>(v => new double[] { v.VesselValues.EnginePower.defaultValue }, (v, n) => { v.VesselValues.EnginePower.defaultValue = (float)n[0]; v.VesselValues.EnginePower.ResetValueCache(); });
        static readonly Keep<Vessel> eco = new Keep<Vessel>(v => new double[] { v.VesselValues.FuelUsage.defaultValue }, (v, n) => { v.VesselValues.FuelUsage.defaultValue = (float)n[0]; v.VesselValues.FuelUsage.ResetValueCache(); });
        static readonly Keep<Vessel> cold = new Keep<Vessel>(v => new double[] { v.VesselValues.HeatProduction.defaultValue }, (v, n) => { v.VesselValues.HeatProduction.defaultValue = (float)n[0]; v.VesselValues.HeatProduction.ResetValueCache(); });
        static readonly Keep<KerbalEVA> run = new Keep<KerbalEVA>(k => new double[] { k.walkSpeed, k.strafeSpeed, k.runSpeed, k.boundSpeed, k.swimSpeed, k.ladderClimbSpeed }, (k, v) => { k.walkSpeed = (float)v[0]; k.strafeSpeed = (float)v[1]; k.runSpeed = (float)v[2]; k.boundSpeed = (float)v[3]; k.swimSpeed = (float)v[4]; k.ladderClimbSpeed = (float)v[5]; });
        static readonly Keep<KerbalEVA> jump = new Keep<KerbalEVA>(k => new double[] { k.maxJumpForce }, (k, v) => k.maxJumpForce = (float)v[0]);
        static readonly Keep<KerbalEVA> pack = new Keep<KerbalEVA>(k => new double[] { k.linPower }, (k, v) => k.linPower = (float)v[0]);
        static readonly Keep<KerbalEVA> trip = new Keep<KerbalEVA>(k => new double[] { k.stumbleThreshold }, (k, v) => k.stumbleThreshold = (float)v[0]);
        static readonly HashSet<PartJoint> glued = new HashSet<PartJoint>();
        static float next;

        public static void Tick()
        {
            if (Time.unscaledTime < next) return;
            next = Time.unscaledTime + 0.2f;
            Mine.Clear();
            foreach (var v in FlightGlobals.VesselsLoaded)
                if (v && v.state != Vessel.State.DEAD && (S.Whose.V == 1 || v == FlightGlobals.ActiveVessel)) Mine.Add(v);

            crash.Run(S.Crash.On || Move.Flying && S.FlySafe.V, Parts, x => 1e9);
            heat.Run(S.Heat.On, Parts, x => -1);
            gee.Run(S.Gee.On, Parts, x => -1);
            wheel.Run(S.Bits.On, Mods<ModuleWheelDamage>(), x => 1e9);
            panel.Run(S.Bits.On, Mods<ModuleDeployablePart>(), x => 0);
            chute.Run(S.Bits.On, Mods<ModuleParachute>(), x => 1e9);
            snap.Run(S.Snap.On, Mods<ModuleEngines>(), x => 0);
            srb.Run(S.Srb.On, Mods<ModuleEngines>(), x => 0);
            turn.Run(S.Turn.On, Mods<ModuleReactionWheel>(), x => x * S.TurnV.V);
            rcs.Run(S.Rcs.On, Mods<ModuleRCS>(), x => x * S.RcsV.V);
            power.Run(S.Pow.On, Mine, x => S.PowV.V);
            eco.Run(S.Eco.On, Mine, x => S.EcoV.V / 100);
            cold.Run(S.Cold.On, Mine, x => 0);
            // The game scales a kerbal's numbers by weight while it spawns, so wait until it is ready.
            var men = Mods<KerbalEVA>().Where(k => k.Ready).ToList();
            run.Run(S.Run.On, men, x => x * S.RunV.V);
            jump.Run(S.Jump.On, men, x => x * S.JumpV.V);
            pack.Run(S.Pack.On, men, x => x * S.PackV.V);
            trip.Run(S.Trip.On, men, x => 1e6);
            Glue();
        }

        static void Glue()
        {
            if (!S.Glue.On && glued.Count == 0) return;
            var now = new HashSet<PartJoint>(S.Glue.On ? Parts.Select(p => p.attachJoint).Where(j => j && j.Joint) : new PartJoint[0]);
            foreach (var j in glued.Where(j => !j || !now.Contains(j)).ToList())
            {
                if (j && j.Joint) j.SetUnbreakable(CheatOptions.UnbreakableJoints, j.Child && j.Child.rigidAttachment);
                glued.Remove(j);
            }
            foreach (var j in now)
                if (glued.Add(j) || !float.IsPositiveInfinity(j.Joint.breakForce)) j.SetUnbreakable(true, j.Child && j.Child.rigidAttachment);
        }

        static bool Wanted(string name)
        {
            switch (name)
            {
                case "LiquidFuel": case "Oxidizer": case "XenonGas": case "IntakeAir": return S.FuelK.Has(0);
                case "SolidFuel": return S.FuelK.Has(1);
                case "MonoPropellant": case "EVA Propellant": return S.FuelK.Has(2);
                case "ElectricCharge": return S.FuelK.Has(3);
                case "Ablator": return S.FuelK.Has(4);
                default: return S.FuelK.Has(5);
            }
        }

        public static void Fixed()
        {
            foreach (var v in Mine)
            {
                if (!v) continue;
                if (S.Fuel.On)
                    foreach (var p in v.parts)
                        for (int i = 0; i < p.Resources.Count; i++)
                        {
                            var r = p.Resources[i];
                            if (r.amount < r.maxAmount && Wanted(r.resourceName)) r.amount = r.maxAmount;
                        }
                if (S.Heat.On)
                    foreach (var p in v.parts)
                    {
                        if (p.temperature > p.maxTemp * 0.9) p.temperature = p.maxTemp * 0.9;
                        if (p.skinTemperature > p.skinMaxTemp * 0.9) p.skinTemperature = p.skinMaxTemp * 0.9;
                    }
                if (S.Awake.On) foreach (var c in v.GetVesselCrew()) c.gExperienced = 0;
            }
        }

        public static void Fill(Vessel v)
        {
            if (v.loaded)
            {
                foreach (var p in v.parts)
                    for (int i = 0; i < p.Resources.Count; i++) p.Resources[i].amount = p.Resources[i].maxAmount;
            }
            else
                foreach (var p in v.protoVessel.protoPartSnapshots)
                    foreach (var r in p.resources) { r.amount = r.maxAmount; r.UpdateConfigNodeAmounts(); }
            Hud.Log("Filled up " + v.GetDisplayName());
        }
    }
}
