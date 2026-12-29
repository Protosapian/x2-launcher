using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace BoxSense
{
    public static class Power
    {
        public static string Active;
        static readonly Check[] keys = { S.Pow, S.Pow2, S.Pow3, S.Pow4, S.Pow5 };
        static readonly Combo[] kinds = { S.PowK, S.Pow2K, S.Pow3K, S.Pow4K, S.Pow5K };
        static readonly float[] next = new float[5];
        static readonly List<Actor> held = new List<Actor>();
        static Vector2 last, speed;
        static bool holding, hole, beam;

        static readonly Dictionary<string, string> premium = new Dictionary<string, string> { ["Meteor rain"] = "meteorite", ["Tornado"] = "tornado", ["Nuke"] = "atomic_bomb", ["Laser beam"] = "heatray", ["Clone"] = "clone_rain", ["Turn into zombies"] = "zombie_infection" };
        static readonly Dictionary<string, float> every = new Dictionary<string, float> { ["Black hole"] = 0.04f, ["Force push"] = 0.4f, ["Explosion"] = 0.35f, ["Laser beam"] = 0.08f, ["Lightning"] = 0.25f, ["Meteor rain"] = 0.3f, ["Tornado"] = 1, ["Earthquake"] = 1.5f, ["Nuke"] = 1.5f, ["Raise land"] = 0.12f, ["Sink land"] = 0.12f, ["Finish and upgrade buildings"] = 0.6f, ["Clone"] = 1 };

        static bool Skip(Actor a) =>
            S.PowSkip.Has(0) && a.isFavorite() || S.PowSkip.Has(1) && W.Marked.Contains(a.getID()) || S.PowSkip.Has(2) && W.Boss(a)
            || S.PowSkip.Has(3) && a.isKingdomCiv() || S.PowSkip.Has(4) && !a.isKingdomCiv();
        static IEnumerable<Actor> Hit(WorldTile t, float r) => W.Near(t, r).Where(a => !Skip(a));
        static WorldTile Rnd(WorldTile t, float r)
        {
            var o = UnityEngine.Random.insideUnitCircle * r;
            return W.M.GetTile(t.x + Mathf.RoundToInt(o.x), t.y + Mathf.RoundToInt(o.y)) ?? t;
        }

        public static void Tick()
        {
            Active = null;
            hole = beam = false;
            var t = W.Cursor;
            bool grab = false;
            for (int i = 0; i < keys.Length; i++)
            {
                if (!keys[i].On || t == null) continue;
                string k = S.Kinds[kinds[i].V];
                if (premium.TryGetValue(k, out var p) && !W.Need(p, k)) continue;
                Active = k;
                if (k == "Telekinesis") { grab = true; continue; }
                hole |= k == "Black hole"; beam |= k == "Laser beam";
                if (Time.unscaledTime < next[i]) continue;
                next[i] = Time.unscaledTime + (every.TryGetValue(k, out var e) ? e : 0.25f) * 100 / S.PowT.V;
                Fire(k, t, Mathf.RoundToInt(S.PowR.V), S.PowS.V / 100);
            }
            Hold(grab, t);
        }

        static void Fire(string k, WorldTile t, int r, float s)
        {
            Vector2 c = W.Mouse;
            switch (k)
            {
                case "Black hole":
                    foreach (var a in Hit(t, r))
                    {
                        Vector2 d = c - a.current_position; float m = d.magnitude;
                        if (m < 1.2f && S.PowEat.V && !W.Safe(a)) { ActionLibrary.removeUnit(a); continue; }
                        d /= Mathf.Max(m, 0.1f);
                        Units.Throw(a, (d * Mathf.Min(14, m * 4) + new Vector2(-d.y, d.x) * 7) * s, 0.8f);
                    }
                    break;
                case "Force push":
                    foreach (var a in Hit(t, r))
                    {
                        Vector2 d = a.current_position - c;
                        a.makeStunned(2);
                        Units.Throw(a, d.normalized * 16 * s * (1.2f - Mathf.Min(1, d.magnitude / r)), 3 * s);
                    }
                    EffectsLibrary.spawnExplosionWave(t.posV3, r);
                    break;
                case "Explosion":
                    var bomb = AssetManager.terraform.get(s >= 2.5f ? "czar_bomba" : "bomb");
                    if (s >= 2.5f && !W.Need("czar_bomba", "Explosions over 250%")) bomb = AssetManager.terraform.get("bomb");
                    EffectsLibrary.spawnAtTileRandomScale(r > 20 ? "fx_explosion_huge" : r > 8 ? "fx_explosion_middle" : "fx_explosion_small", t, 0.15f + r * 0.02f, 0.2f + r * 0.025f);
                    MapAction.damageWorld(t, r, bomb);
                    break;
                case "Laser beam":
                    int w = Mathf.Max(1, r / 3);
                    foreach (var a in Hit(t, w)) a.getHit(40 * s, true, AttackType.Fire, null, false);
                    foreach (var b in W.Builds(t, w)) b.getHit(40 * s);
                    foreach (var q in W.Tiles(t, w)) q.startFire(true);
                    break;
                case "Lightning": MapBox.spawnLightningBig(Rnd(t, r), 0.25f * s); break;
                case "Meteor rain": Meteorite.spawnMeteorite(Rnd(t, r)); break;
                case "Tornado": EffectsLibrary.spawnAtTile("fx_tornado", Rnd(t, r), 0.5f * s); break;
                case "Earthquake": Earthquake.startQuake(t); break;
                case "Nuke": DropsLibrary.action_atomic_bomb(t); break;
                case "Set on fire":
                    foreach (var q in W.Tiles(t, r)) q.startFire(true);
                    foreach (var a in Hit(t, r)) a.addStatusEffect("burning", 10 * s);
                    break;
                case "Freeze":
                    foreach (var q in W.Tiles(t, r)) q.freeze();
                    foreach (var a in Hit(t, r)) a.addStatusEffect("frozen", 10 * s);
                    break;
                case "Raise land": foreach (var q in W.Tiles(t, r)) MapAction.increaseTile(q, false); break;
                case "Sink land": foreach (var q in W.Tiles(t, r)) MapAction.decreaseTile(q, false); break;
                case "Finish and upgrade buildings":
                    foreach (var b in W.Builds(t, r)) Sky.Improve(b);
                    break;
                case "Wreck buildings": foreach (var b in W.Builds(t, r)) if (b.asset.city_building) b.startDestroyBuilding(); break;
                case "Erase":
                    foreach (var a in Hit(t, r)) ActionLibrary.removeUnit(a);
                    foreach (var b in W.Builds(t, r)) b.startDestroyBuilding();
                    break;
                case "Level up":
                    foreach (var a in Hit(t, r).Where(a => a.asset.can_level_up)) { a.data.level = Mathf.Min(9999, a.data.level + Mathf.CeilToInt(s)); a.setStatsDirty(); a.startColorEffect(); }
                    break;
                case "Heal": Each("Heal and cure", t, r); break;
                case "God mode mark": Each("God mode on", t, r); break;
                case "Turn into zombies": Each("Turn into zombie", t, r); break;
                default: Each(k, t, r); break;
            }
        }

        static void Each(string act, WorldTile t, float r) { foreach (var a in Hit(t, r)) Units.Do(act, a, t); }

        static void Hold(bool on, WorldTile t)
        {
            Vector2 m = W.Mouse;
            if (on && !holding)
            {
                held.Clear();
                foreach (var a in Hit(t, S.PowR.V).Where(a => a.asset.can_be_moved_by_powers && !a.isInsideSomething() && !a.is_in_magnet))
                {
                    a.cancelAllBeh();
                    a.is_in_magnet = true;
                    held.Add(a);
                }
                last = m; speed = Vector2.zero;
            }
            holding = on;
            held.RemoveAll(a => !a.isAlive());
            if (on)
            {
                speed = Vector2.Lerp(speed, (m - last) / Mathf.Max(Time.unscaledDeltaTime, 0.001f), 0.25f);
                last = m;
                float ring = Mathf.Min(S.PowR.V, 1 + Mathf.Sqrt(held.Count));
                for (int i = 0; i < held.Count; i++)
                {
                    float f = (i + 1f) / held.Count * ring, a = i * 2.4f + Time.unscaledTime * 2;
                    held[i].findCurrentTile();
                    held[i].current_position = m + new Vector2(Mathf.Cos(a) * f, Mathf.Sin(a) * f - held[i].position_height);
                }
            }
            else if (held.Count > 0) Drop();
        }

        static void Drop()
        {
            foreach (var a in held)
            {
                a.is_in_magnet = false;
                a.current_position.x = Mathf.Clamp(a.current_position.x, 0, MapBox.width - 1);
                a.current_position.y = Mathf.Clamp(a.current_position.y, 0, MapBox.height - 1);
                a.dirty_current_tile = true;
                a.findCurrentTile();
                a.spawnOn(a.current_tile, a.asset.default_height);
                a.makeStunned(1);
                Units.Throw(a, Vector2.ClampMagnitude(speed * 0.4f, 60) * S.PowS.V / 100, 1 + Mathf.Min(6, speed.magnitude * 0.05f));
            }
            held.Clear();
        }

        public static void Render()
        {
            if (Active == null || Menu.Mouse) return;
            Vector2 m = In.Mouse; float r = S.PowR.V * W.Px;
            if (hole)
            {
                Draw.Disc(m.x, m.y, r * 0.5f, new Color32(0, 0, 0, 230), new Color32(0, 0, 0, 0));
                for (int i = 0; i < 3; i++) Draw.Circle(m.x, m.y, r * (0.2f + 0.8f * Mathf.Repeat(1 - Time.unscaledTime * 0.7f + i / 3f, 1)), S.PowC.WithA(0.5f), 2);
            }
            if (beam)
            {
                float w = Mathf.Max(3, r / 3);
                Draw.Line(m.x, 0, m.x, m.y, S.PowC.WithA(0.3f), w * 2);
                Draw.Line(m.x, 0, m.x, m.y, S.PowC.C, w);
                Draw.Line(m.x, 0, m.x, m.y, Color.white, w * 0.4f);
                Draw.Disc(m.x, m.y, w * 2, Color.white, S.PowC.WithA(0));
            }
            if (S.PowRing.V) Draw.Circle(m.x, m.y, r, S.PowC.C, 1.5f, 64);
        }

        public static void Reset() { held.Clear(); holding = false; Active = null; }
    }
}
