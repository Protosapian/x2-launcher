using System;
using System.Collections.Generic;
using Photon.Pun;
using UnityEngine;
using Object = UnityEngine.Object;

namespace MarketSense
{
    public static class Game
    {
        public static bool Ready, Host, Online;
        public static PlayerInstance Me;
        public static Camera Cam;
        static readonly Dictionary<int, string> names = new Dictionary<int, string>();
        static readonly Dictionary<int, int> room = new Dictionary<int, int>();

        static class Found<T> where T : MonoBehaviour { public static T It; public static float Next; }

        // HasInstance stays false until the game's own code first asks for one, so look for those in the scene.
        static T Find<T>() where T : MonoBehaviour
        {
            if (Found<T>.It || Time.unscaledTime < Found<T>.Next) return Found<T>.It;
            Found<T>.Next = Time.unscaledTime + 1;
            return Found<T>.It = Object.FindObjectOfType<T>();
        }

        public static T Get<T>() where T : MonoBehaviour => NoktaSingleton<T>.HasInstance ? NoktaSingleton<T>.Instance : Find<T>();
        public static T Net<T>() where T : MonoBehaviourPunCallbacks => NoktaSingletonPunCallbacks<T>.HasInstance ? NoktaSingletonPunCallbacks<T>.Instance : Find<T>();

        public static bool Tick()
        {
            var pm = Get<PlayerManager>();
            Me = pm ? pm.LocalPlayer : null;
            Cam = Camera.main;
            Ready = Me && Cam && Get<MoneyManager>() && Get<IDManager>() && Get<DisplayManager>() && Get<CheckoutManager>() && Get<SaveManager>();
            if (!Ready) { names.Clear(); Host = Online = false; return false; }
            Host = !PhotonNetwork.IsConnected || PhotonNetwork.IsMasterClient;
            Online = PhotonNetwork.IsConnected && PhotonNetwork.CurrentRoom != null && PhotonNetwork.CurrentRoom.PlayerCount > 1;
            return true;
        }

        public static ProductSO Product(int id) => Get<IDManager>().ProductSO(id);

        public static int Room(int id)
        {
            if (room.TryGetValue(id, out int n)) return n;
            var p = Product(id);
            return room[id] = p && p.GridLayoutInStorage != null ? p.GridLayoutInStorage.productCount : 0;
        }

        public static string Name(int id)
        {
            if (names.TryGetValue(id, out var n)) return n;
            var l = Get<LocalizationManager>();
            if (l) n = l.LocalizedProductName(id);
            if (string.IsNullOrEmpty(n)) { var p = Product(id); n = p ? p.ProductName : "product " + id; }
            return names[id] = n;
        }

        public static bool W2S(Vector3 w, out Vector2 s)
        {
            Vector3 v = Cam.WorldToScreenPoint(w);
            float k = (float)Screen.width / Cam.pixelWidth;
            s = new Vector2(v.x * k, Screen.height - v.y * k);
            return v.z > 0.05f;
        }
    }
}
