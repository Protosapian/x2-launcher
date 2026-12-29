using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace EscapistsSense
{
    public static class Body
    {
        static Player ghost;
        static bool doors, tpHeld;
        static Vector3 spot;
        static FloorManager.Floor spotFloor;
        static readonly List<RoomBlob> rooms = new List<RoomBlob>();
        static float nextRooms;

        public static void Reset()
        {
            if (ghost) ghost.m_bCollisionDisabled_Debug = false;
            ghost = null;
            if (doors && Game.Me && DoorManager.GetInstance()) DoorManager.GetInstance().SetUpCharacterKeys(Game.Me);
            doors = false;
            spotFloor = null;
            rooms.Clear(); S.Places.Clear(); nextRooms = 0;
        }

        public static void Tick()
        {
            var me = Game.Me; var st = me.m_CharacterStats;
            if (S.God.On && st.Health < 100) st.SetHealth(100);
            if (S.Stam.On && st.Energy < 100) st.SetEnergy(100);
            if (S.Heat.On && st.Heat > 0) st.SetHeat(0);
            if (S.Lock.On && (st.Strength != S.Str.V || st.Cardio != S.Fit.V || st.Intellect != S.Int.V)) Stats();
            if (S.Clip.On != (ghost == me && ghost))
            {
                if (ghost) ghost.m_bCollisionDisabled_Debug = false;
                ghost = S.Clip.On ? me : null;
                if (ghost) ghost.m_bCollisionDisabled_Debug = true;
            }
            if (S.Doors.On != doors) { doors = S.Doors.On; DoorManager.GetInstance().SetUpCharacterKeys(me); }
            if (S.Tp.On && !tpHeld) ToCursor();
            tpHeld = S.Tp.On;
            if (Menu.Open && Time.unscaledTime > nextRooms) { nextRooms = Time.unscaledTime + 5; Rooms(); }
        }

        // Through the properties, because the Increase calls also write Steam stats and pop achievements.
        public static void Stats()
        {
            var st = Game.Me.m_CharacterStats;
            st.Strength = S.Str.V; st.Cardio = S.Fit.V; st.Intellect = S.Int.V;
            st.OnStrengthStatChanged?.Invoke(st.Strength); st.OnCardioStatChanged?.Invoke(st.Cardio); st.OnIntellectStatChanged?.Invoke(st.Intellect);
        }

        public static void Money()
        {
            var st = Game.Me.m_CharacterStats;
            st.Money = S.Cash.V;
            st.OnMoneyStatChanged?.Invoke(st.Money);
        }

        public static void GetUp()
        {
            if (Game.Me.m_bIsBound) Game.Me.EscapeBindings(); else Game.Me.RegainConsciousness();
        }

        public static void Go(Vector3 p, FloorManager.Floor f)
        {
            if (f == null) { S.Log("No floor there"); return; }
            Game.Me.RequestStopInteraction();
            Game.Me.Teleport(p, f);
        }

        static void ToCursor()
        {
            var r = Game.Cam.ScreenPointToRay(Input.mousePosition);
            if (new Plane(Vector3.forward, Game.Me.transform.position).Raycast(r, out float d)) Go(r.GetPoint(d), Game.Me.CurrentFloor);
        }

        public static void Floor(int dir)
        {
            var f = dir > 0 ? FloorManager.GetInstance().UpAFloor(Game.Me.CurrentFloor) : FloorManager.GetInstance().DownAFloor(Game.Me.CurrentFloor);
            if (f == null || f == Game.Me.CurrentFloor) { S.Log("No floor there"); return; }
            Go(Game.Me.transform.position, f);
            S.Log("Now on " + f.m_FloorType.ToString().Replace("Floor_", "").ToLowerInvariant() + " floor");
        }

        public static void Mark() { spot = Game.Me.transform.position; spotFloor = Game.Me.CurrentFloor; S.Log("Saved this spot"); }
        public static void Back() { if (spotFloor == null) S.Log("Save a spot first"); else Go(spot, spotFloor); }

        static string Spaced(string s) => string.Concat(s.Select((c, i) => i > 0 && char.IsUpper(c) ? " " + char.ToLowerInvariant(c) : c.ToString()).ToArray());

        static void Rooms()
        {
            rooms.Clear(); S.Places.Clear();
            var cell = Game.Me.GetMyCell();
            if (cell) { rooms.Add(cell); S.Places.Add("My cell"); }
            foreach (RoomBlob.eLocation l in System.Enum.GetValues(typeof(RoomBlob.eLocation)))
            {
                if (l == RoomBlob.eLocation.NowhereSpecial || l == RoomBlob.eLocation.Corridor || l == RoomBlob.eLocation.InmateCell) continue;
                int n = 0;
                foreach (var r in RoomManager.GetInstance().GetAllRoomsByLocation(l))
                {
                    if (!r) continue;
                    rooms.Add(r);
                    S.Places.Add(Spaced(l.ToString()) + (++n > 1 ? " " + n : ""));
                }
            }
        }

        public static void Goto()
        {
            if (S.PlaceL.Sel >= rooms.Count || !rooms[S.PlaceL.Sel]) { S.Log("Pick a place first"); return; }
            var r = rooms[S.PlaceL.Sel];
            Vector3 p = r.position;
            if (r.HasPositionNodes(CharacterRole.Inmate)) r.GetRandomPositionInRoom(CharacterRole.Inmate, ref p);
            else if (r.HasPositionNodes(CharacterRole.Guard)) r.GetRandomPositionInRoom(CharacterRole.Guard, ref p);
            Go(p, r.GetFloor() ? FloorManager.GetInstance().FindFloorbyIndex(r.GetFloor().m_FloorIndex) : FloorManager.GetInstance().FindFloorAtZ(p.z));
        }

        public static void Job()
        {
            var job = JobsManager.GetInstance().GetCharactersJob(Game.Me);
            if (!job) { S.Log("You don't have a job"); return; }
            if (!job.IsJobActive()) { S.Log("Wait for job time"); return; }
            for (int i = job.QuotaAchieved; i < job.QuotaTarget; i++) JobsManager.GetInstance().IncrementQuotaAchieved(job.m_Type);
            S.Log("Job done");
        }
    }
}
