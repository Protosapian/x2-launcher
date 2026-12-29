using UnityEngine;

namespace MarketSense
{
    public static class World
    {
        static float clock, rush, clean;
        static bool clockOn, speedOn, cashOn, stockOn;
        static DayCycleManager day;

        public static void Reset() { clockOn = speedOn = cashOn = stockOn = false; day = null; }

        public static void Tick()
        {
            Clock();
            Staff();
            float t = Time.unscaledTime;
            var c = Game.Get<CustomerManager>();
            if (S.Rush.On && t > rush && c)
            {
                rush = t + S.RushSec.V;
                var s = Game.Net<StoreStatus>();
                if (s && s.IsOpen && c.ActiveCustomers.Count < S.RushMax.V) c.SpawnCustomer();
            }
            if (S.Clean.On && t > clean) { clean = t + 3; Sweep(); }
            if (S.Clean.On && S.CleanW.V) Windows(1);
        }

        static void Clock()
        {
            var d = Game.Get<DayCycleManager>();
            if (d)
            {
                if (day != d) { day = d; clockOn = false; }
                bool on = S.ClockStop.On || S.ClockOn.On;
                if (on && !clockOn) clock = d.m_GameTimeScale;
                if (on) d.m_GameTimeScale = S.ClockStop.On ? 0 : clock * S.ClockV.V / 100;
                else if (clockOn) d.m_GameTimeScale = clock;
                clockOn = on;
            }
            if (Time.timeScale == 0) return;
            if (S.Spd.On) Time.timeScale = S.SpdV.V / 100; else if (speedOn) Time.timeScale = 1;
            speedOn = S.Spd.On;
        }

        static void Staff()
        {
            var e = Game.Get<EmployeeManager>();
            if (!e) return;
            if (S.FastCash.On || cashOn)
            {
                var l = e.m_ActiveCashiers;
                for (int i = 0; i < l.Count; i++) if (l[i]) { if (S.FastCash.On) l[i].ScanningInterval = 0.08f; else l[i].ApplySpeeds(); }
                cashOn = S.FastCash.On;
            }
            if (S.FastStock.On || stockOn)
            {
                var l = e.m_ActiveRestockers;
                for (int i = 0; i < l.Count; i++)
                {
                    if (!l[i]) continue;
                    if (!S.FastStock.On) { l[i].ApplySpeeds(); continue; }
                    l[i].m_PlacingProductsInterval = 0.04f;
                    if (l[i].m_NavmeshAgent) l[i].m_NavmeshAgent.speed = S.StaffSpd.V;
                }
                stockOn = S.FastStock.On;
            }
        }

        static int Sweep()
        {
            var g = Game.Net<GarbageGenerator>();
            if (!g) return 0;
            int n = 0;
            if (S.CleanG.V) foreach (var x in g.Garbages.ToArray()) if (x) { g.Despawn(x); n++; }
            if (S.CleanD.V) foreach (var x in g.Dirts.ToArray()) if (x) { g.Despawn(x); n++; }
            return n;
        }

        static int Windows(int most)
        {
            var g = Game.Net<GarbageGenerator>();
            int n = 0;
            if (!g || g.Dusts == null) return 0;
            for (int i = 0; i < g.Dusts.Count && n < most; i++)
            {
                var d = g.Dusts[i];
                if (!d || !d.isActiveAndEnabled || d.IsClean || d.CurrentDustPercentage <= 0.01f) continue;
                // Cleaning takes off a frame's worth each call.
                for (int k = 0; k < 400 && d.CurrentDustPercentage > 0.01f; k++) d.Cleaning();
                d.StopCleaningEffect();
                n++;
            }
            return n;
        }

        public static void CleanNow() { int n = Sweep() + (S.CleanW.V ? Windows(99) : 0); S.Log(n == 0 ? "Nothing to clean" : "Cleaned " + n + " spots"); }

        public static void Customers(int n)
        {
            var c = Game.Get<CustomerManager>();
            for (int i = 0; i < n; i++) c.SpawnCustomer();
            S.Log(n == 1 ? "Customer on the way" : n + " customers on the way");
        }

        public static void Thief() { Game.Get<CustomerManager>().SpawnShoplifter(); S.Log("Shoplifter on the way"); }
    }
}
