using System;
using System.Collections.Generic;
using UnityEngine;

namespace MarketSense
{
    public static class Tills
    {
        class Work { public float Next, Paying; }
        static readonly Dictionary<IntPtr, Work> work = new Dictionary<IntPtr, Work>();
        public static bool Paused => Game.Online;
        public static int Waiting, Served;

        public static void Reset() { work.Clear(); Served = 0; }

        public static void Tick()
        {
            Waiting = 0;
            var m = Game.Get<CheckoutManager>();
            var a = m.m_Checkouts; var b = m.m_SelfCheckouts;
            for (int i = 0; a != null && i < a.Count; i++) if (a[i] && !a[i].IsSelfCheckout) { Waiting += a[i].Customers.Count; if (S.Till.On && !Paused) Run(a[i]); }
            for (int i = 0; b != null && i < b.Count; i++) if (b[i]) { Waiting += b[i].Customers.Count; if (S.Till.On && S.SelfFix.V && !Paused) Help(b[i]); }
        }

        static Work Of(Checkout c)
        {
            if (!work.TryGetValue(c.Pointer, out var w)) work[c.Pointer] = w = new Work();
            return w;
        }

        static void Run(Checkout c)
        {
            var w = Of(c);
            var st = c.CurrentState;
            bool paying = st == Checkout.State.CUSTOMER_HANDING_CASH || st == Checkout.State.CUSTOMER_HANDING_CARD;
            if (!paying) w.Paying = 0;
            if (c.HasCashier || c.PlacingMode && c.PlacingMode.IsPlacingMode || c.Customers.Count == 0) return;

            if (st == Checkout.State.SCANNING)
            {
                var items = c.Belt.Products;
                if (items == null || items.Count == 0 || Time.time < w.Next) return;
                w.Next = Mathf.Max(w.Next + 1 / S.TillScan.V, Time.time);
                c.ProductScanned(items[0]);
            }
            else if (paying)
            {
                if (w.Paying == 0) { w.Paying = Time.time; return; }
                var who = c.Customers[0];
                if (Time.time < w.Paying + S.TillPay.V || !who.HandingPayment) return;
                w.Paying = 0;
                c.CashierTookPayment(who.PaymentViaCreditCard);
                // The next customer sets the checkout to scanning again, so it has to be idle before this one is let go.
                c.ChangeState(Checkout.State.IDLE);
                c.CashierCompletedCheckout();
                Served++;
                if (c.InInteraction && Game.Me.CheckoutInteraction) Game.Me.CheckoutInteraction.DefaultHint(true);
            }
        }

        static void Help(Checkout c)
        {
            if (!c.NeedRepair || c.Customers.Count == 0) return;
            var w = Of(c);
            if (Time.time < w.Next) return;
            w.Next = Time.time + 1 / S.TillScan.V;
            var items = c.Belt.Products;
            if (items == null || items.Count == 0) return;
            c.SelfCheckout.RepairSelfCheckout();
            if (items.Count == 0) c.FinishRepairSelfCheckout();
        }
    }
}
