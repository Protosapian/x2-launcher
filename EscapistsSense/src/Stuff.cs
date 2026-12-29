using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using HarmonyLib;
using UnityEngine;

namespace EscapistsSense
{
    public static class Stuff
    {
        static readonly FieldInfo existing = AccessTools.Field(typeof(ItemManager), "m_ExistingItemData");
        static readonly List<ItemData> rows = new List<ItemData>();
        static readonly List<CraftManager.Recipe> recs = new List<CraftManager.Recipe>();
        static string shown;
        static float next;
        static bool held;

        public static void Reset() { rows.Clear(); recs.Clear(); S.Rows.Clear(); S.Recs.Clear(); shown = null; next = 0; }

        public static string Name(ItemData d) => d ? Localization.Get(d.m_ItemLocalizationTag, out string s) && !string.IsNullOrEmpty(s) ? s : d.name.Replace("_ItemData", "").Replace('_', ' ') : "";

        static bool Is(ItemData d, int kind)
        {
            bool key = d.HasFunctionality(BaseItemFunctionality.Functionality.Key);
            switch (kind)
            {
                case 0: return true;
                case 1: return d.IsTool();
                case 2: return d.IsWeapon();
                case 3: return d.IsOutfit();
                case 4: return key;
                case 5: return d.IsContraband();
                case 6: return d.IsConsumable();
                default: return !key && !d.IsTool() && !d.IsWeapon() && !d.IsOutfit() && !d.IsConsumable();
            }
        }

        public static void Tick()
        {
            if (S.GiveK.On && !held) Pick();
            held = S.GiveK.On;
            if (!Menu.Open) return;
            string want = S.Find.V + "|" + S.Kind.V + S.Other.V;
            if (want == shown && Time.unscaledTime < next) return;
            next = Time.unscaledTime + 10;
            if (want != shown) { S.ItemL.Sel = 0; S.ItemL.Scroll = 0; }
            shown = want;
            var m = ItemManager.GetInstance();
            rows.Clear(); S.Rows.Clear();
            var all = S.Other.V ? (List<ItemData>)existing.GetValue(m) : m.GetAllowedList().Concat(m.GetKeyList());
            foreach (var d in all.Where(d => d && Is(d, S.Kind.V)).GroupBy(d => d.m_ItemDataID).Select(g => new { D = g.First(), N = Name(g.First()) })
                .Where(x => x.N.IndexOf(S.Find.V, StringComparison.OrdinalIgnoreCase) >= 0).OrderBy(x => x.N))
            { rows.Add(d.D); S.Rows.Add(d.N); }
            if (recs.Count > 0 || !CraftManager.GetInstance()) return;
            foreach (var r in CraftManager.GetInstance().GetCurrentRecipes().Where(r => r != null && r.m_Product).Select(r => new { R = r, N = Name(r.m_Product) }).OrderBy(x => x.N)) { recs.Add(r.R); S.Recs.Add(r.N); }
        }

        public static void Give(int id, int count)
        {
            for (int i = 0; i < count; i++) { int request = -1; ItemManager.GetInstance().AssignItemRPC(Game.Me.m_NetView.viewID, id, Got, ref request); }
        }

        static void Got(Item item, int request)
        {
            if (!item) { S.Log("The prison ran out of item slots, delete some items"); return; }
            if (!Game.Me) return;
            if (!Game.Me.m_ItemContainer.AddItemRPC(item)) item.DropItemInLevel(Game.Me, Game.Me.transform.position);
        }

        public static void Pick()
        {
            if (S.ItemL.Sel >= rows.Count) { S.Log("Pick an item in the menu first"); return; }
            Give(rows[S.ItemL.Sel].m_ItemDataID, (int)S.Num.V);
            S.Log("Got " + S.Num.V + "x " + S.Rows[S.ItemL.Sel]);
        }

        public static void Make(bool parts)
        {
            if (S.RecL.Sel >= recs.Count) { S.Log("Pick a recipe first"); return; }
            var r = recs[S.RecL.Sel];
            if (parts) foreach (var p in r.m_Ingredients) { if (p) Give(p.m_ItemDataID, 1); }
            else Give(r.m_Product.m_ItemDataID, 1);
            S.Log(parts ? "Got the parts for " + S.Recs[S.RecL.Sel] : "Made " + S.Recs[S.RecL.Sel]);
        }

        public static void Repair()
        {
            foreach (var i in Game.Carried(Game.Me)) i.HandleRespawnedRPC();
            S.Log("Repaired what you carry");
        }

        public static void Dupe()
        {
            var i = Game.Me.GetEquippedItem();
            if (!i) { S.Log("You aren't holding anything"); return; }
            Give(i.ItemDataID, 1);
            S.Log("Copied " + Name(i.m_ItemData));
        }

        public static void Empty()
        {
            Game.Me.m_ItemContainer.RemoveAllItems(true);
            S.Log("Pockets emptied, quest items kept");
        }
    }
}
