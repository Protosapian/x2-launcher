using System.Globalization;
using UnityEngine;

namespace MarketSense
{
    public static class Cash
    {
        // Money is a 32 bit float: much above this, a small sale is less than one rounding step and would add nothing.
        public const float Max = 9999999;
        public static bool Mine;

        static MoneyManager M => Game.Get<MoneyManager>();

        public static void Add(float v)
        {
            Mine = true;
            try { M.MoneyTransition(v, MoneyManager.TransitionType.NONE); }
            finally { Mine = false; }
        }

        public static void Set(float v) { Add(v - M.Money); S.Log("Money is now $" + M.Money.ToString("N0", CultureInfo.InvariantCulture)); }

        public static void Typed(bool set)
        {
            if (!float.TryParse(S.MoneyT.V.Replace(",", "").Replace("$", "").Trim(), NumberStyles.Float, CultureInfo.InvariantCulture, out float v) || !float.IsFinite(v)) { S.Log("Type a number first"); return; }
            Set(Mathf.Clamp(set ? v : M.Money + v, 0, 1e9f));
        }

        public static void Tick()
        {
            if (S.MoneyLock.On && M.Money < S.MoneyMin.V) Add(S.MoneyMin.V - M.Money);
        }

        public static void Level(int to)
        {
            var l = Game.Get<StoreLevelManager>();
            l.CurrentLevel = to;
            l.onLevelChanged?.Invoke(true);
            S.Log("Store level is now " + to);
        }

        public static void Points(int n) { Game.Get<StoreLevelManager>().AddPoint(n); S.Log("Added " + n + " store points"); }

        public static void Licenses()
        {
            var m = Game.Get<ProductLicenseManager>();
            int n = 0;
            foreach (var l in m.Licenses.ToArray())
                if (l && !m.IsLicenseUnlocked(l.ID)) { m.PurchaseLicense(l.ID); n++; }
            S.Log(n == 0 ? "Every license is already unlocked" : "Unlocked " + n + " licenses");
        }

        public static void Store(bool all)
        {
            var m = Game.Get<SectionManager>();
            int n = 0;
            while (!m.IsMaxStoreUpgradeLevel && n < 200) { m.UpgradeStore(); n++; if (!all) break; }
            S.Log(n == 0 ? "The store is already at max size" : "Store grown " + n + (n == 1 ? " time" : " times"));
        }

        public static void Storage(bool all)
        {
            var m = Game.Get<StorageSectionManager>();
            int n = 0;
            if (!m.PurcasedStorage) { m.OpenStorage(); n++; if (!all) { S.Log("Storage opened"); return; } }
            while (m.m_StorageUpgradeLevel < m.m_StorageSections.Length) { m.UpgradeStore(); n++; if (!all) break; }
            S.Log(n == 0 ? "The storage is already at max size" : "Storage grown " + n + (n == 1 ? " time" : " times"));
        }
    }
}
