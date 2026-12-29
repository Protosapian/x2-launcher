using System.Collections.Generic;
using HarmonyLib;
using UnityEngine;

namespace PeopleSense
{
    public static class Game
    {
        public static Global G;
        public static Camera Cam;
        public static bool Ready;
        public static readonly List<PersonBehaviour> People = new List<PersonBehaviour>();
        public static readonly HashSet<PersonBehaviour> Picked = new HashSet<PersonBehaviour>();
        public static readonly AccessTools.FieldRef<Global, float> TimeTarget = AccessTools.FieldRefAccess<Global, float>("timeScaleTarget");
        public static readonly AccessTools.FieldRef<PersonBehaviour, float> AirTime = AccessTools.FieldRefAccess<PersonBehaviour, float>("totalAirtime");
        static float next;

        public static Vector2 Mouse => G.MousePosition;
        public static List<PhysicalBehaviour> Things => G.PhysicalObjectsInWorld;

        public static bool Tick()
        {
            bool same = G == Global.main;
            G = Global.main;
            Ready = G != null && G.camera != null && CatalogBehaviour.Main != null && MapConfig.Instance != null;
            if (!Ready) return false;
            Cam = G.camera;
            if (!same) { People.Clear(); Picked.Clear(); next = 0; }
            if (Time.unscaledTime < next) return same;
            next = Time.unscaledTime + 0.1f;
            People.Clear();
            foreach (var a in AliveBehaviour.AliveByTransform.Values)
                if (a is PersonBehaviour p && p && p.Limbs != null && !People.Contains(p)) People.Add(p);
            Picked.RemoveWhere(p => !p);
            return same;
        }

        public static Vector2 Screen(Vector2 w)
        {
            Vector3 s = Cam.WorldToScreenPoint(w);
            return new Vector2(s.x, UnityEngine.Screen.height - s.y);
        }

        public static float Px(float world) => world * UnityEngine.Screen.height / (Cam.orthographicSize * 2);
        public static float Top => Cam.transform.position.y + Cam.orthographicSize;

        public static bool Loose(PhysicalBehaviour p) => p && !p.isDisintegrated && p.rigidbody && p.rigidbody.bodyType == RigidbodyType2D.Dynamic && p.isActiveAndEnabled;

        public static bool Alive(this LimbBehaviour l) => l && l.PhysicalBehaviour && !l.PhysicalBehaviour.isDisintegrated;
        public static bool On(this LimbBehaviour l) => l.Alive() && l.NodeBehaviour.IsConnectedToRoot;

        public static LimbBehaviour Part(PersonBehaviour p, LimbBehaviour.BodyPart kind)
        {
            foreach (var l in p.Limbs) if (l.On() && l.RoughClassification == kind) return l;
            foreach (var l in p.Limbs) if (l.Alive()) return l;
            return null;
        }

        public static PersonBehaviour Near(Vector2 at, float range)
        {
            PersonBehaviour best = null;
            foreach (var p in People)
            {
                if (!p) continue;
                foreach (var l in p.Limbs)
                {
                    if (!l.Alive()) continue;
                    float d = Vector2.Distance(l.transform.position, at);
                    if (d < range) { range = d; best = p; }
                }
            }
            return best;
        }

        public static bool Is(PhysicalBehaviour p, out LimbBehaviour limb)
        {
            limb = null;
            return p.CompareTag("Limb") && p.TryGetComponent(out limb);
        }
    }
}
