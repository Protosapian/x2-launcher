using System.Collections.Generic;
using System.Linq;
using Photon.Pun;
using UnityEngine;
using CheatManager = __Project__.Scripts.Cheating.CheatManager;

namespace MarketSense
{
    public static class Stock
    {
        public class Shelf { public Display D; public DisplaySlot Slot; public int Ix; }
        public static readonly List<Shelf> Shelves = new List<Shelf>();
        public static int Labeled, Empty;
        static readonly Queue<Shelf> todo = new Queue<Shelf>();
        static float scan, next;
        static int priced = -1;
        static float pricedAt;

        public static void Reset() { Shelves.Clear(); todo.Clear(); scan = next = 0; priced = -1; }

        static void Find()
        {
            Shelves.Clear();
            foreach (var d in Object.FindObjectsOfType<Display>())
            {
                var slots = d.m_DisplaySlots;
                if (slots == null) continue;
                for (int i = 0; i < slots.Length; i++)
                {
                    var s = slots[i];
                    // Ice cream tubs and cones keep their own amounts.
                    if (!s || s.TryCast<IceCreamConeDisplaySlot>() != null || s.TryCast<IceCreamFlavourDisplaySlot>() != null) continue;
                    Shelves.Add(new Shelf { D = d, Slot = s, Ix = i });
                }
            }
        }

        public static bool Look(Shelf s, out int id, out int count, out int room)
        {
            id = count = room = 0;
            if (!s.D || !s.Slot || !s.Slot.isActiveAndEnabled || s.D.PlacingMode && s.D.PlacingMode.IsPlacingMode) return false;
            var q = s.Slot.Data;
            if (q == null || !q.HasLabel) return false;
            id = s.Slot.ProductID; count = s.Slot.ProductCount; room = Game.Room(id);
            return room > 0;
        }

        public static void Tick()
        {
            float t = Time.unscaledTime;
            if (t > scan)
            {
                scan = t + 2;
                Find();
                Labeled = Empty = 0;
                foreach (var s in Shelves) if (Look(s, out _, out int c, out _)) { Labeled++; if (c == 0) Empty++; }
            }
            if (!Game.Host) return;
            if (S.Restock.On && t > next)
            {
                next = t + S.RestockSec.V;
                if (todo.Count == 0) foreach (var s in Shelves) todo.Enqueue(s);
            }
            if (!S.Restock.On) todo.Clear();
            for (int k = 0, filled = 0; k < 60 && filled < 3 && todo.Count > 0; k++)
                if (Fill(todo.Dequeue(), S.RestockAt.V, S.RestockPay.V, S.RestockLog.V)) filled++;
            Prices();
        }

        static bool Fill(Shelf s, float below, bool pay, bool say)
        {
            if (!Look(s, out int id, out int count, out int room) || count >= room || count * 100f >= below * room && below < 100) return false;
            float cost = 0;
            if (pay && !S.Free.On)
            {
                cost = Game.Net<PriceManager>().CurrentCost(id) * (room - count);
                if (!Game.Get<MoneyManager>().HasMoney(cost)) return false;
            }
            if (CheatManager.FillSlot(s.Slot, id, room) <= 0) return false;
            if (PhotonNetwork.IsConnected && s.D.OwnNetworkDisplay) s.D.OwnNetworkDisplay.CheatFillSlots_Broadcast(new[] { s.Ix }, new[] { id }, new[] { room });
            if (cost > 0) Game.Get<MoneyManager>().MoneyTransition(-cost, MoneyManager.TransitionType.SUPPLY_COSTS);
            if (say) S.Log("Restocked " + Game.Name(id) + " x" + (s.Slot.ProductCount - count));
            return true;
        }

        public static void FillNow()
        {
            Find();
            int n = Shelves.Count(s => Fill(s, 100, false, false));
            S.Log("Refilled " + n + (n == 1 ? " shelf" : " shelves"));
        }

        static CheatManager Dev()
        {
            foreach (var c in Resources.FindObjectsOfTypeAll<CheatManager>()) return c;
            S.Log("This version of the game doesn't have that");
            return null;
        }

        public static void FillAll() { var d = Dev(); if (d) { d.FillAllShelvesToFull(); S.Log("Filled every shelf"); } }
        public static void Racks() { var d = Dev(); if (d) { d.FillAllRacksToFull(); S.Log("Filled the storage racks"); } }
        public static void Clear() { var d = Dev(); if (d) { d.ClearAllShelfs(); S.Log("Emptied every shelf"); } }

        static void Prices()
        {
            var d = Game.Get<DayCycleManager>();
            if (!S.AutoPrice.On || !d) { priced = -1; return; }
            int now = d.CurrentDay * 24 + d.CurrentHour;
            if (now == priced && Mathf.Approximately(pricedAt, S.Markup.V) || In.Down) return;
            priced = now;
            SetPrices(false);
        }

        public static void SetPrices(bool say)
        {
            pricedAt = S.Markup.V;
            var p = Game.Net<PriceManager>();
            p.EnsurePricingDataComplete();
            p.ApplyBulkMarkup(S.Markup.V);
            if (say) S.Log("Set every price to market " + (S.Markup.V < 0 ? "" : "+") + S.Markup.Text);
        }
    }
}
