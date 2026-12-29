using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace EscapistsSense
{
    public static class Esp
    {
        static Color A(Color c, float a) { c.a *= a; return c; }
        static Color Hp(float f) => Color.HSVToRGB(Mathf.Clamp01(f) * 0.33f, 0.85f, 0.95f);
        static readonly Color ink = new Color(0, 0, 0, 0.7f);
        static readonly Dictionary<Character, Renderer[]> skins = new Dictionary<Character, Renderer[]>();
        static ItemContainer[] boxes = new ItemContainer[0];
        static float next;

        public static void Reset() { skins.Clear(); boxes = new ItemContainer[0]; next = 0; }

        static Color KeyColor(KeyFunctionality.KeyColour k)
        {
            switch (k)
            {
                case KeyFunctionality.KeyColour.Cyan: return new Color(0.3f, 0.9f, 1);
                case KeyFunctionality.KeyColour.Red: return new Color(1, 0.3f, 0.3f);
                case KeyFunctionality.KeyColour.Green: return new Color(0.4f, 0.95f, 0.4f);
                case KeyFunctionality.KeyColour.Yellow: return new Color(1, 0.9f, 0.3f);
                case KeyFunctionality.KeyColour.Purple: return new Color(0.8f, 0.45f, 1);
                default: return new Color(0.85f, 0.85f, 0.85f);
            }
        }

        public static void Render()
        {
            if (S.Loot.On) Items();
            if (!S.Esp.On) return;
            foreach (var c in Character.GetAllCharacters())
                if (c && c != Game.Me && c.CurrentFloor != null && S.EspWho.Has(Game.Kind(c)) && c.gameObject.activeInHierarchy) One(c);
        }

        static Bounds Body(Character c)
        {
            Vector3 p = c.transform.position;
            if (!skins.TryGetValue(c, out var r)) skins[c] = r = c.GetComponentsInChildren<Renderer>().Where(x => x is SkinnedMeshRenderer || x is MeshRenderer).ToArray();
            bool any = false;
            var b = new Bounds();
            foreach (var x in r)
            {
                if (!x || !x.gameObject.activeInHierarchy) continue;
                if (any) b.Encapsulate(x.bounds); else { b = x.bounds; any = true; }
            }
            // The game draws people itself, so a renderer can be left at the origin or oversized.
            if (!any || b.size.x < 0.3f || b.size.y < 0.3f || b.size.x > 3 || b.size.y > 3 || Vector2.Distance(b.center, p) > 2) b = new Bounds(p + new Vector3(0, 0.35f, 0), new Vector3(1, 1.5f, 0));
            return b;
        }

        static void One(Character c)
        {
            bool same = c.CurrentFloor == Game.Me.CurrentFloor;
            if (!same && !S.EspFl.V) return;
            float dim = same ? 1 : 0.45f;
            int kind = Game.Kind(c);
            Color col = A(kind < 2 ? S.GuardC.C : kind == 2 ? S.InmC.C : S.RestC.C, dim);
            Vector3 p = c.transform.position;
            bool hunts = c.m_CharacterTarget && c.m_CharacterTarget == Game.Me;
            bool front = Game.Screen(p, out var mid);
            float sw = Screen.width, sh = Screen.height;
            if (!front || mid.x < 0 || mid.y < 0 || mid.x > sw || mid.y > sh)
            {
                if (!S.EspArr.V || !same || kind > 1 || !front) return;
                var o = new Vector2(sw / 2, sh / 2); var d = (mid - o).normalized;
                var at = o + d * sh * 0.4f; var side = new Vector2(-d.y, d.x);
                Draw.Tri(at + d * 14, at + side * 8, at - side * 8, hunts ? Color.red : A(col, 0.7f));
                Draw.Text(at.x - d.x * 14, at.y - d.y * 14 - 6, Mathf.RoundToInt(Vector2.Distance(p, Game.Me.transform.position)).ToString(), Color.white, 9, false, 1, true);
                return;
            }
            Bounds b = Body(c);
            Game.Screen(new Vector3(b.min.x, b.max.y, p.z), out var tl); Game.Screen(new Vector3(b.max.x, b.min.y, p.z), out var br);
            float x = Mathf.Round(tl.x), y = Mathf.Round(tl.y), w = Mathf.Round(br.x - tl.x), h = Mathf.Round(br.y - tl.y);
            if (hunts && S.EspLine.V && same && Game.Screen(Game.Me.transform.position, out var my)) Draw.Line(my.x, my.y, x + w / 2, y + h / 2, new Color(1, 0.2f, 0.2f, 0.8f), 1.5f);
            if (S.EspBox.V)
            {
                if (S.EspStyle.V == 1)
                {
                    float l = Mathf.Max(3, Mathf.Round(Mathf.Min(w, h) * 0.28f));
                    for (int k = 0; k < 2; k++)
                    {
                        Color32 q = k == 0 ? A(ink, col.a) : col; float g = k == 0 ? 1 : 0, t = 1 + g * 2, m = l + g * 2;
                        for (int s = 0; s < 2; s++)
                        {
                            float cx = s == 0 ? x - g : x + w - l - g, cy = s == 0 ? y - g : y + h - l - g;
                            Draw.Rect(cx, y - g, m, t, q); Draw.Rect(cx, y + h - 1 - g, m, t, q);
                            Draw.Rect(x - g, cy, t, m, q); Draw.Rect(x + w - 1 - g, cy, t, m, q);
                        }
                    }
                }
                else
                {
                    if (S.EspStyle.V == 2) Draw.GradV(x + 1, y + 1, w - 2, h - 2, A(col, 0.04f), A(col, 0.38f));
                    Draw.Frame(x - 1, y - 1, w + 2, h + 2, ink); Draw.Frame(x + 1, y + 1, w - 2, h - 2, ink); Draw.Frame(x, y, w, h, col);
                }
            }
            if (S.EspHp.V && c.m_CharacterStats)
            {
                float f = Mathf.Clamp01(c.m_CharacterStats.Health / 100), bh = Mathf.Round(h * f);
                Draw.Rect(x - 7, y - 1, 4, h + 2, ink);
                Draw.GradV(x - 6, y + h - bh, 2, bh, Hp(f), Hp(f) * 0.75f + Color.black * 0.25f);
            }
            if (S.EspName.V) Draw.Text(x + w / 2, y - 15, Game.Name(c), A(Color.white, dim), 11, false, 1, true);
            float by = y + h + 2, fy = y - 2, fx = x + w + 4;
            void Flag(bool on, string s, Color q) { if (!on) return; Draw.Text(fx, fy, s, A(q, dim), 9, false, 0, true); fy += 10; }
            if (S.EspHeld.V && c.GetEquippedItem()) Draw.Text(x + w / 2, by, Stuff.Name(c.GetEquippedItem().m_ItemData), A(new Color(0.8f, 0.8f, 0.8f), dim), 9, false, 1, true);
            if (S.EspKey.V)
                foreach (var k in Law.Keys(c)) Flag(true, Game.KeyOf(k).ToString().ToUpperInvariant() + " KEY", KeyColor(Game.KeyOf(k)));
            if (!S.EspFlag.V) return;
            Flag(!same, c.CurrentFloor.m_FloorType.ToString().Replace("Floor_", "").ToUpperInvariant(), new Color(0.7f, 0.7f, 0.7f));
            Flag(hunts, "AFTER YOU", new Color(1, 0.25f, 0.25f));
            Flag(c.m_bIsKnockedOut, "OUT", new Color(0.7f, 0.7f, 0.7f));
            Flag(c.m_bIsBound, "TIED UP", new Color(0.9f, 0.85f, 0.6f));
            Flag(Law.Frozen(c), "FROZEN", new Color(0.5f, 0.85f, 1));
            Flag(c.m_bHasQuestAvailable, "FAVOUR", new Color(1, 0.9f, 0.3f));
            Flag(c.m_bIsVendor, "SELLS", new Color(0.6f, 0.85f, 0.2f));
            Flag(kind == 2 && c.m_bHasContraband, "CONTRABAND", new Color(1, 0.55f, 0.15f));
        }

        static bool Wanted(Item i) => i && i.m_ItemData && (S.LootK.Has(3) || S.LootK.Has(0) && i.m_ItemData.IsContraband() || S.LootK.Has(1) && Game.KeyOf(i) != KeyFunctionality.KeyColour.None || S.LootK.Has(2) && i.m_ItemData.IsTool());

        static void Label(Vector3 at, ref float dy, Item i)
        {
            if (!Game.Screen(at, out var s) || s.x < 0 || s.y < 0 || s.x > Screen.width || s.y > Screen.height) return;
            var k = Game.KeyOf(i);
            Draw.Text(s.x, s.y - 6 + dy, Stuff.Name(i.m_ItemData), k != KeyFunctionality.KeyColour.None ? KeyColor(k) : S.LootC.C, 9, false, 1, true);
            dy += 10;
        }

        static bool Here(float z) => FloorManager.GetInstance().FindFloorAtZ(z) == Game.Me.CurrentFloor;

        static void Items()
        {
            if (Time.unscaledTime > next)
            {
                next = Time.unscaledTime + 3;
                boxes = Object.FindObjectsOfType<ItemContainer>().Where(b => !b.GetCharacterOwner() && !b.GetComponent<Character>() && S.LootW.Has(b.m_ContainerType == ItemContainer.ItemContainerType.Level ? 1 : 0)).ToArray();
            }
            foreach (var b in boxes)
            {
                if (!b) continue;
                // Things on the ground share one container, so each one needs its own spot.
                if (b.m_ContainerType == ItemContainer.ItemContainerType.Level)
                {
                    for (int i = 0; i < b.GetItemCount(); i++)
                    {
                        float zero = 0;
                        if (Wanted(b.GetItem(i)) && Here(b.GetItem(i).transform.position.z)) Label(b.GetItem(i).transform.position, ref zero, b.GetItem(i));
                    }
                    continue;
                }
                if (!Here(b.transform.position.z)) continue;
                float dy = 0;
                for (int i = 0; i < b.GetItemCount(); i++) if (Wanted(b.GetItem(i))) Label(b.transform.position, ref dy, b.GetItem(i));
                for (int i = 0; i < b.GetHiddenItemCount(); i++) if (Wanted(b.GetHiddenItem(i))) Label(b.transform.position, ref dy, b.GetHiddenItem(i));
            }
        }
    }
}
