using System.Collections.Generic;
using UnityEngine;

namespace MarketSense
{
    public static class Esp
    {
        static readonly Color ink = new Color(0, 0, 0, 0.7f);
        static readonly List<Box> boxes = new List<Box>();
        static float next;

        static Color A(Color c, float a) { c.a *= a; return c; }

        public static void Reset() => boxes.Clear();

        public static void Render()
        {
            Vector3 eye = Game.Cam.transform.position;
            if (S.Esp.On) People(eye);
            if (S.Low.V)
                foreach (var s in Stock.Shelves)
                    if (Stock.Look(s, out int id, out int n, out int room) && n * 100f < S.LowAt.V * room)
                        Tag(eye, s.Slot.PriceTagTransform ? s.Slot.PriceTagTransform.position : s.Slot.transform.position, Game.Name(id), n + "/" + room, S.LowC.C);
            if (S.Boxes.V)
            {
                if (Time.unscaledTime > next)
                {
                    next = Time.unscaledTime + 2;
                    boxes.Clear();
                    foreach (var b in Object.FindObjectsOfType<Box>()) if (!b.Racked && b.Data != null) boxes.Add(b);
                }
                foreach (var b in boxes)
                    if (b && !b.Racked && b.Data != null) Tag(eye, b.transform.position, b.Data.ProductID > 0 && b.Data.ProductCount > 0 ? Game.Name(b.Data.ProductID) : "empty box", b.Data.ProductCount > 0 ? "x" + b.Data.ProductCount : null, S.BoxC.C);
            }
            var g = S.Trash.V ? Game.Net<GarbageGenerator>() : null;
            if (!g) return;
            for (int i = 0; i < g.Garbages.Count; i++) if (g.Garbages[i]) Tag(eye, g.Garbages[i].transform.position, "garbage", null, S.TrashC.C);
            for (int i = 0; i < g.Dirts.Count; i++) if (g.Dirts[i]) Tag(eye, g.Dirts[i].transform.position, "dirt", null, S.TrashC.C);
        }

        static void Tag(Vector3 eye, Vector3 at, string a, string b, Color c)
        {
            float d = (at - eye).magnitude;
            if (d > S.ERange.V || !Game.W2S(at, out var s)) return;
            Color k = A(c, Mathf.Clamp(1.2f - d / S.ERange.V, 0.35f, 1));
            Draw.Text(s.x, s.y - 12, a, k, 11, false, 1, true);
            if (b != null) Draw.Text(s.x, s.y, b, k, 9, false, 1, true);
        }

        static void People(Vector3 eye)
        {
            var c = Game.Get<CustomerManager>();
            if (c)
            {
                var l = c.ActiveCustomers;
                for (int i = 0; l != null && i < l.Count; i++)
                    if (l[i] && !l[i].isShoplifter && S.EBox.V) One(eye, l[i].transform, "customer", S.EState.V ? Doing(l[i]) : null, S.EBoxC.C);
                l = c.Shoplifters;
                for (int i = 0; l != null && i < l.Count; i++)
                {
                    if (!l[i] || !S.EThief.V) continue;
                    One(eye, l[i].transform, "SHOPLIFTER", S.EState.V ? (l[i].IsShoplifterRunning ? "running" : "stealing") : null, S.EThiefC.C);
                    if (S.ELine.V && Game.W2S(l[i].transform.position, out var s)) Draw.Line(Screen.width / 2f, Screen.height, s.x, s.y, A(S.EThiefC.C, 0.7f), 1.5f);
                }
            }
            var pm = Game.Get<PlayerManager>();
            if (!S.EPlayer.V || !Game.Online) return;
            var r = pm.RemotePlayerInstaces;
            for (int i = 0; r != null && i < r.Count; i++)
                if (r[i] && r[i].FirstPersonController && r[i].gameObject.activeInHierarchy) One(eye, r[i].FirstPersonController.transform, r[i].PhotonView && r[i].PhotonView.Owner != null ? r[i].PhotonView.Owner.NickName : "friend", null, S.EPlayerC.C);
        }

        static string Doing(Customer c) => c.HandingPayment ? "paying" : c.m_InCheckout ? "at checkout" : c.m_FinishedShopping ? "leaving" : c.m_StartedShopping ? "shopping" : "coming";

        static void One(Vector3 eye, Transform t, string name, string sub, Color c)
        {
            Vector3 p = t.position;
            if ((p - eye).sqrMagnitude > S.ERange.V * S.ERange.V) return;
            if (!Game.W2S(p, out var a) || !Game.W2S(p + Vector3.up * 1.85f, out var b)) return;
            float h = Mathf.Round(a.y - b.y), w = Mathf.Round(h * 0.42f), x = Mathf.Round((a.x + b.x) / 2 - w / 2), y = Mathf.Round(b.y);
            if (h < 4 || x > Screen.width || x + w < 0 || y > Screen.height || y + h < 0) return;
            Draw.Frame(x - 1, y - 1, w + 2, h + 2, ink); Draw.Frame(x + 1, y + 1, w - 2, h - 2, ink); Draw.Frame(x, y, w, h, c);
            Draw.Text(x + w / 2, y - 15, name, c, 11, false, 1, true);
            if (sub != null) Draw.Text(x + w / 2, y + h + 2, sub, new Color(0.85f, 0.85f, 0.85f), 9, false, 1, true);
        }
    }
}
