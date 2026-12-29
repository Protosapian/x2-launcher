using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using HarmonyLib;
using UnityEngine;

namespace EscapistsSense
{
    public static class World
    {
        static readonly FieldInfo all = AccessTools.Field(typeof(DoorManager), "m_AllDoors");
        static bool frozen, fast, speed;
        static int factor;
        static float zoom = 1;

        public static void Reset()
        {
            var r = RoutineManager.GetInstance();
            if (r && frozen && T17NetManager.IsMasterClient) r.SetTimeFrozenRPC(false);
            if (r && fast) { r.m_bFastForward = false; r.m_FastForwardFactor = factor; }
            if (speed && Time.timeScale != 0) Time.timeScale = 1;
            if (zoom != 1 && CameraManager.GetInstance()) CameraManager.GetInstance().m_ForceRefresh = true;
            frozen = fast = speed = false;
            zoom = 1;
        }

        public static void Tick()
        {
            var r = RoutineManager.GetInstance();
            if (S.Stop.On && !r.IsTimeFrozen()) { r.SetTimeFrozenRPC(true); frozen = true; }
            else if (!S.Stop.On && frozen) { r.SetTimeFrozenRPC(false); frozen = false; }
            if (S.Spd.On)
            {
                if (!fast) factor = r.m_FastForwardFactor;
                fast = r.m_bFastForward = true;
                r.m_FastForwardFactor = (int)S.SpdV.V;
            }
            else if (fast) { fast = r.m_bFastForward = false; r.m_FastForwardFactor = factor; }
            // The game pauses with a time scale of 0, which has to win.
            if (Time.timeScale != 0)
            {
                if (S.Gs.On) { Time.timeScale = S.GsV.V / 100; speed = true; }
                else if (speed) { Time.timeScale = 1; speed = false; }
            }
            float z = S.Zoom.On ? S.ZoomV.V / 100 : 1;
            if (z != zoom) { zoom = z; CameraManager.GetInstance().m_ForceRefresh = true; }
        }

        public static void SetTime(int h, int m, bool tomorrow)
        {
            RoutineManager.GetInstance().SetTime(h, m, tomorrow);
            S.Log("It's now " + h.ToString("00") + ":" + m.ToString("00"));
        }

        public static void Next()
        {
            var r = RoutineManager.GetInstance();
            int now = r.TimeHourPart * 60 + r.TimeMinutePart;
            var l = r.m_RoutinesData.m_Routines.OrderBy(x => x.StartInMinutes).ToList();
            var n = l.FirstOrDefault(x => x.StartInMinutes > now);
            SetTime((n ?? l[0]).m_StartHour, (n ?? l[0]).m_StartMinutes, n == null);
        }

        public static IEnumerable<Door> Doors()
        {
            var l = (FastList<Door>)all.GetValue(DoorManager.GetInstance());
            for (int i = 0; i < l.Count; i++) if (l[i]) yield return l[i];
        }

        public static void Hold(bool open)
        {
            foreach (var d in Doors()) d.SetForceOpen(open);
            S.Log(open ? "Every door is open" : "Doors are back to normal");
        }

        public static void Fences()
        {
            foreach (var f in Object.FindObjectsOfType<ElectricFence>()) f.SetEnabled(false);
            S.Log("Electric fences are off");
        }
    }
}
