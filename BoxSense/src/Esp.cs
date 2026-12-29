using UnityEngine;

namespace BoxSense
{
    public static class Esp
    {
        static Color A(Color c, float a) { c.a *= a; return c; }
        static Color Hp(float f) => Color.HSVToRGB(Mathf.Clamp01(f) * 0.33f, 0.85f, 0.95f);
        static readonly Color ink = new Color(0, 0, 0, 0.7f);

        public static void Render()
        {
            if (S.MarkOn.V)
                foreach (long id in W.Marked)
                    if (W.M.units.get(id) is Actor a && a.isAlive())
                    {
                        var p = W.ToScreen(a.current_position);
                        Draw.Circle(p.x, p.y, Mathf.Max(6, W.Px * 1.2f), S.MarkC.C, 2, 24);
                    }
            if (S.FavOn.V)
                foreach (var a in W.M.units.getSimpleList())
                    if (a.isAlive() && a.isFavorite())
                    {
                        var p = W.ToScreen(a.current_position);
                        Draw.Line(Screen.width / 2f, Screen.height, p.x, p.y, S.FavC.C, 1);
                    }
            if (!S.Esp.On || !MapBox.isRenderGameplay()) return;
            var v = W.M.units.visible_units; var rd = W.M.units.render_data;
            int shown = 0;
            for (int i = 0; i < v.count && shown < S.EspMax.V; i++)
            {
                var a = v.array[i];
                if (a == null || !a.isAlive() || a.isInsideSomething() || !W.Is(a, S.EspWho.V)) continue;
                One(a, rd.main_sprites[i]);
                shown++;
            }
        }

        static void One(Actor a, Sprite s)
        {
            float px = W.Px, k = Mathf.Abs(a.current_scale.y) * px;
            float w = 8 * k, h = 10 * k;
            if (s) { w = s.bounds.size.x * k; h = s.bounds.size.y * k; }
            w = Mathf.Max(6, Mathf.Round(w)); h = Mathf.Max(8, Mathf.Round(h));
            var p = W.ToScreen(a.current_position + new Vector2(0, a.position_height));
            float x = Mathf.Round(p.x - w / 2), y = Mathf.Round(p.y - h);
            if (x > Screen.width || y > Screen.height || x + w < 0 || y + h < 0) return;
            Color box = S.EspKing.V && a.isKingdomCiv() && a.kingdom.getColor() != null ? a.kingdom.getColor().getColorMain() : S.EspBoxC.C;
            box.a = S.EspBoxC.A;
            if (S.EspBox.V)
            {
                if (S.EspStyle.V == 1)
                {
                    float l = Mathf.Max(2, Mathf.Round(Mathf.Min(w, h) * 0.28f));
                    for (int j = 0; j < 2; j++)
                    {
                        Color32 c = j == 0 ? A(ink, box.a) : box; float g = j == 0 ? 1 : 0, t = 1 + g * 2, m = l + g * 2;
                        for (int q = 0; q < 2; q++)
                        {
                            float cx = q == 0 ? x - g : x + w - l - g, cy = q == 0 ? y - g : y + h - l - g;
                            Draw.Rect(cx, y - g, m, t, c); Draw.Rect(cx, y + h - 1 - g, m, t, c);
                            Draw.Rect(x - g, cy, t, m, c); Draw.Rect(x + w - 1 - g, cy, t, m, c);
                        }
                    }
                }
                else
                {
                    if (S.EspStyle.V == 2) Draw.GradV(x + 1, y + 1, w - 2, h - 2, A(box, 0.04f), A(box, 0.38f));
                    Draw.Frame(x - 1, y - 1, w + 2, h + 2, ink); Draw.Frame(x, y, w, h, box);
                }
            }
            if (S.EspHp.V)
            {
                float f = Mathf.Clamp01(a.getHealthRatio()), bh = Mathf.Round(h * f); Color c = Hp(f);
                Draw.Rect(x - 6, y - 1, 4, h + 2, ink);
                Draw.GradV(x - 5, y + h - bh, 2, bh, c, c * 0.75f + Color.black * 0.25f);
            }
            if (S.EspName.V) Draw.Text(x + w / 2, y - 14, a.getName() + (S.EspLvl.V ? " " + a.data.level : ""), S.EspNameC.C, 11, false, 1, true);
            else if (S.EspLvl.V) Draw.Text(x + w / 2, y - 14, "lvl " + a.data.level, S.EspNameC.C, 11, false, 1, true);
            if (!S.EspFlag.V) return;
            float fy = y - 2, fx = x + w + 4;
            void Flag(bool on, string t, Color c) { if (!on) return; Draw.Text(fx, fy, t, c, 9, false, 0, true); fy += 10; }
            Flag(W.Safe(a), "GOD", new Color(0.6f, 0.85f, 0.2f));
            Flag(a.isKing(), "KING", new Color(1, 0.82f, 0.3f));
            Flag(a.isCityLeader(), "LEADER", new Color(0.9f, 0.75f, 0.45f));
            Flag(a.isFavorite(), "FAV", new Color(1, 0.6f, 0.75f));
            Flag(a.hasStatus("burning"), "FIRE", new Color(1, 0.55f, 0.15f));
            Flag(a.hasStatus("frozen"), "ICE", new Color(0.5f, 0.85f, 1));
            Flag(a.hasTrait("infected"), "INFECTED", new Color(0.55f, 0.8f, 0.4f));
            Flag(a.hasTrait("madness"), "MAD", new Color(1, 0.3f, 0.3f));
        }
    }
}
