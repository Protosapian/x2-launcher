using UnityEngine;

namespace PeopleSense
{
    public static class Esp
    {
        static Color A(Color c, float a) { c.a *= a; return c; }
        static Color Hp(float f) => Color.HSVToRGB(Mathf.Clamp01(f) * 0.33f, 0.85f, 0.95f);
        static readonly Color ink = new Color(0, 0, 0, 0.7f);

        public static void Render()
        {
            if (S.Glow.V)
                foreach (var p in Game.Things)
                {
                    if (!p || !p.rigidbody || p.isDisintegrated || p.rigidbody.velocity.sqrMagnitude < 150) continue;
                    Vector2 a = Game.Screen(p.transform.position), b = Game.Screen((Vector2)p.transform.position - p.rigidbody.velocity * 0.07f);
                    Draw.Line(a.x, a.y, b.x, b.y, A(S.GlowC.C, 0.35f), 6);
                    Draw.Line(a.x, a.y, b.x, b.y, S.GlowC.C, 2);
                }
            if (Play.Me)
            {
                var t = Game.Screen(Play.Eyes);
                Draw.Tri(t + new Vector2(-6, -34), t + new Vector2(6, -34), t + new Vector2(0, -24), S.Accent.C);
            }
            if (S.EspPick.V)
                foreach (var p in Game.Picked)
                {
                    if (!p) continue;
                    var t = Game.Screen(Game.Part(p, LimbBehaviour.BodyPart.Torso).transform.position);
                    Draw.Circle(t.x, t.y, Game.Px(1.1f), S.EspPickC.C, 2, 40);
                }
            if (S.Esp.On) foreach (var p in Game.People) if (p) One(p);
        }

        static void One(PersonBehaviour p)
        {
            bool alive = p.IsAlive();
            if (!alive && !S.EspDead.V) return;
            float x0 = 1e9f, y0 = 1e9f, x1 = -1e9f, y1 = -1e9f, hp = 0, max = 0;
            bool fire = false, bleed = false, broken = false, zombie = false, ice = false;
            foreach (var l in p.Limbs)
            {
                if (!l.On()) { max += l ? l.InitialHealth : 0; continue; }
                Bounds b = l.PhysicalBehaviour.spriteRenderer.bounds;
                x0 = Mathf.Min(x0, b.min.x); y0 = Mathf.Min(y0, b.min.y); x1 = Mathf.Max(x1, b.max.x); y1 = Mathf.Max(y1, b.max.y);
                hp += Mathf.Max(0, l.Health); max += l.InitialHealth;
                fire |= l.PhysicalBehaviour.OnFire; bleed |= l.CirculationBehaviour.BleedingRate > 0.05f; broken |= l.Broken; zombie |= l.IsZombie; ice |= l.PhysicalBehaviour.Temperature < l.FreezingTemperature;
                if (S.EspBone.V && l.HasJoint && l.Joint && l.Joint.connectedBody)
                {
                    Vector2 a = Game.Screen(l.transform.position), c = Game.Screen(l.Joint.connectedBody.transform.position);
                    Draw.Line(a.x, a.y, c.x, c.y, S.EspLimb.V ? Hp(l.Health / l.InitialHealth) : S.EspBoneC.C, 2);
                }
            }
            if (x1 < x0) return;
            Vector2 tl = Game.Screen(new Vector2(x0, y1)), br = Game.Screen(new Vector2(x1, y0));
            float x = Mathf.Round(tl.x), y = Mathf.Round(tl.y), w = Mathf.Round(br.x - tl.x), h = Mathf.Round(br.y - tl.y);
            if (x > Screen.width || y > Screen.height || x + w < 0 || y + h < 0) return;
            Color box = alive ? S.EspBoxC.C : S.EspDeadC.C;
            if (S.EspBox.V)
            {
                if (S.EspStyle.V == 1)
                {
                    float l = Mathf.Max(3, Mathf.Round(Mathf.Min(w, h) * 0.28f));
                    for (int k = 0; k < 2; k++)
                    {
                        Color32 c = k == 0 ? A(ink, box.a) : box; float g = k == 0 ? 1 : 0, t = 1 + g * 2, m = l + g * 2;
                        foreach (float cx in new[] { x - g, x + w - l - g }) { Draw.Rect(cx, y - g, m, t, c); Draw.Rect(cx, y + h - 1 - g, m, t, c); }
                        foreach (float cy in new[] { y - g, y + h - l - g }) { Draw.Rect(x - g, cy, t, m, c); Draw.Rect(x + w - 1 - g, cy, t, m, c); }
                    }
                }
                else
                {
                    if (S.EspStyle.V == 2) Draw.GradV(x + 1, y + 1, w - 2, h - 2, A(box, 0.04f), A(box, 0.38f));
                    Draw.Frame(x - 1, y - 1, w + 2, h + 2, ink); Draw.Frame(x + 1, y + 1, w - 2, h - 2, ink); Draw.Frame(x, y, w, h, box);
                }
            }
            float f = max > 0 ? Mathf.Clamp01(hp / max) : 0;
            if (S.EspHp.V && alive)
            {
                float bh = Mathf.Round(h * f); Color c = Hp(f);
                Draw.Rect(x - 7, y - 1, 4, h + 2, ink);
                Draw.GradV(x - 6, y + h - bh, 2, bh, c, c * 0.75f + Color.black * 0.25f);
                if (f < 0.97f && h > 26) Draw.Text(x - 6, y + h - bh - 5, Mathf.CeilToInt(f * 100).ToString(), Color.white, 9, false, 1, true);
            }
            if (S.EspName.V) Draw.Text(x + w / 2, y - 15, Play.Name(p) + (alive ? "" : " (dead)"), alive ? S.EspNameC.C : S.EspDeadC.C, 11, false, 1, true);
            if (!S.EspFlag.V) return;
            float fy = y - 2, fx = x + w + 4;
            void Flag(bool on, string s, Color c) { if (!on) return; Draw.Text(fx, fy, s, c, 9, false, 0, true); fy += 10; }
            Flag(Man.Safe(p), "GOD", new Color(0.6f, 0.85f, 0.2f));
            Flag(zombie, "ZOMBIE", new Color(0.55f, 0.8f, 0.4f));
            Flag(fire, "FIRE", new Color(1, 0.55f, 0.15f));
            Flag(ice, "ICE", new Color(0.5f, 0.85f, 1));
            Flag(bleed, "BLEEDING", new Color(1, 0.3f, 0.3f));
            Flag(broken, "BROKEN", new Color(0.9f, 0.85f, 0.6f));
            Flag(alive && p.Consciousness < 0.6f, "OUT", new Color(0.7f, 0.7f, 0.7f));
            Flag(alive && p.PainLevel > 0.5f, "PAIN", new Color(1, 0.5f, 0.6f));
            Flag(alive && p.OxygenLevel < 0.4f, "NO AIR", new Color(0.4f, 0.6f, 1));
        }
    }
}
