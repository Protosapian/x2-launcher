using System.Collections.Generic;
using System.Linq;
using HarmonyLib;
using UnityEngine;

namespace PeopleSense
{
    public static class Things
    {
        static readonly AccessTools.FieldRef<CatalogBehaviour, HashSet<SpawnableAsset>> spawnable = AccessTools.FieldRefAccess<CatalogBehaviour, HashSet<SpawnableAsset>>("spawnableSet");
        static readonly HashSet<PhysicalBehaviour> frozen = new HashSet<PhysicalBehaviour>();
        static List<SpawnableAsset> all = new List<SpawnableAsset>(), shown = new List<SpawnableAsset>();
        static string filter;
        static bool keyWas, capped;
        static float rain, debris;

        static readonly HashSet<string> people = new HashSet<string> { "Human", "Android", "Gorse" };

        public static void Reset() { frozen.Clear(); all.Clear(); filter = null; S.RainOn.V = false; }

        public static void Tick()
        {
            if (all.Count == 0)
            {
                all = CatalogBehaviour.Main.Catalog.Items.Concat(spawnable(CatalogBehaviour.Main)).Where(a => a && (a.Prefab || a.InstantiateOverride != null)).Distinct().OrderBy(a => a.name).ToList();
                filter = null;
            }
            if (filter != S.Find.V)
            {
                filter = S.Find.V;
                shown = all.Where(a => a.name.IndexOf(filter, System.StringComparison.OrdinalIgnoreCase) >= 0).ToList();
                S.Rows.Clear();
                S.Rows.AddRange(shown.Select(a => a.name));
                S.ItemL.Sel = 0; S.ItemL.Scroll = 0;
            }

            bool key = S.SpawnK.On && !Menu.Busy;
            if (key && !keyWas) Spawn(Game.Mouse);
            keyWas = key;

            if (S.RainOn.On)
            {
                rain += Time.deltaTime * S.RainV.V;
                for (int i = 0; rain >= 1; i++, rain--)
                {
                    if (i >= 5) continue;
                    var at = S.RainAt.V == 0 ? Game.Mouse + Random.insideUnitCircle * 0.5f : new Vector2(Game.Cam.transform.position.x + Random.Range(-1f, 1f) * Game.Cam.orthographicSize * Game.Cam.aspect, Game.Top + 2);
                    if (Choose() is SpawnableAsset a) One(a, at);
                }
            }
            else rain = 0;

            if (S.ADeb.V && Time.unscaledTime > debris) { debris = Time.unscaledTime + S.ADebT.V; Debris(); }
            if (S.Rand.V && random.Count == 0) random.AddRange(all.Where(a => a.VisibleInCatalog && !a.IsLocked));
        }
        static readonly List<SpawnableAsset> random = new List<SpawnableAsset>();

        public static SpawnableAsset Item => S.ItemL.Sel < shown.Count ? shown[S.ItemL.Sel] : null;
        static SpawnableAsset Choose() => S.Rand.V && random.Count > 0 ? random[Random.Range(0, random.Count)] : Item;
        public static SpawnableAsset Find(string name) => all.FirstOrDefault(a => a.name == name);
        static bool Full
        {
            get
            {
                bool f = Game.Things.Count >= S.Cap.V;
                if (f && !capped) Hud.Log("Too much in the world, clean up first");
                return capped = f;
            }
        }

        public static GameObject Make(SpawnableAsset a, Vector2 at, bool flip, float scale = 1)
        {
            if (Full) return null;
            bool f = flip;
            var g = a.InstantiateOverride != null ? a.InstantiateOverride(at, ref f) : Object.Instantiate(a.Prefab, at, Quaternion.identity);
            var s = g.transform.localScale;
            g.transform.localScale = new Vector3(s.x * scale * (f ? -1 : 1), s.y * scale, s.z);
            if (scale != 1) foreach (var p in g.GetComponentsInChildren<PhysicalBehaviour>()) p.RecalculateMassBasedOnSize();
            g.AddComponent<DeregisterBehaviour>();
            g.AddComponent<TexturePackApplier>();
            g.AddComponent<AudioSourceTimeScaleBehaviour>();
            g.AddComponent<SerialiseInstructions>().OriginalSpawnableAsset = a;
            g.name = a.name;
            CatalogBehaviour.SpawnedGameObjects.Add(g);
            UndoControllerBehaviour.RegisterAction(new ObjectCreationAction(g));
            ModdingApi.Events.OnItemSpawned.Invoke(new UserSpawnEventArgs(g, a));
            return g;
        }

        static GameObject One(SpawnableAsset a, Vector2 at)
        {
            var g = Make(a, at, S.Flip.V, S.Size.V / 100);
            if (!g) return null;
            foreach (var d in g.GetComponentsInChildren<DestroyableBehaviour>()) if (S.Tough.V) d.Indestructible = true;
            if (S.Froz.V || S.Burn.V || S.Float.V || S.Throw.V) Plugin.Me.StartCoroutine(After(g));
            return g;
        }

        // Objects finish setting themselves up a frame after they appear.
        static System.Collections.IEnumerator After(GameObject g)
        {
            yield return null;
            if (!g) yield break;
            float a = S.ThrowA.V * Mathf.Deg2Rad;
            foreach (var p in g.GetComponentsInChildren<PhysicalBehaviour>())
            {
                if (!Game.Loose(p)) continue;
                if (S.Burn.V) p.Ignite(true);
                if (S.Float.V) p.MakeWeightless();
                if (S.Throw.V) p.rigidbody.velocity = new Vector2(Mathf.Cos(a) * (S.Flip.V ? -1 : 1), Mathf.Sin(a)) * S.ThrowV.V;
                if (S.Froz.V) Freeze(p);
            }
        }

        static Vector2 SizeOf(GameObject g)
        {
            Bounds b = new Bounds(); bool any = false;
            foreach (var c in g.GetComponentsInChildren<SpriteRenderer>()) { if (!c.enabled || !c.sprite) continue; if (any) b.Encapsulate(c.bounds); else { b = c.bounds; any = true; } }
            return any ? Vector2.Max(b.size, Vector2.one * 0.1f) : Vector2.one;
        }

        static Vector2 Place(int i, int n, Vector2 s)
        {
            float k = S.Gap.V / 100, w = s.x * k + 0.05f, h = s.y * Mathf.Max(k, 0.05f) + 0.05f;
            int row = Mathf.CeilToInt(Mathf.Sqrt(n));
            switch (S.Shape.V)
            {
                case 0: return new Vector2((i - (n - 1) / 2f) * w, 0);
                case 1: return new Vector2(0, i * h);
                case 2: return new Vector2((i % row - (row - 1) / 2f) * w, i / row * h);
                case 3: float r = Mathf.Max(n * Mathf.Max(w, h) / (Mathf.PI * 2), 1), a = i * Mathf.PI * 2 / n; return n == 1 ? Vector2.zero : new Vector2(Mathf.Cos(a), Mathf.Sin(a)) * r;
                default: return Random.insideUnitCircle * Mathf.Sqrt(n) * Mathf.Max(w, h) * 0.4f;
            }
        }

        public static List<GameObject> Spawn(Vector2 at)
        {
            var made = new List<GameObject>();
            int n = (int)S.Num.V;
            Vector2 size = Vector2.one;
            for (int i = 0; i < n; i++)
            {
                var a = Choose();
                if (!a) { Hud.Log("Pick something from the list first"); break; }
                var g = One(a, at);
                if (!g) break;
                if (i == 0 || S.Rand.V) size = Vector2.Max(size, SizeOf(g));
                if (i == 0 && !S.Rand.V) size = SizeOf(g);
                g.transform.position += (Vector3)Place(i, n, size);
                made.Add(g);
            }
            if (made.Count > 0) Hud.Log("Spawned " + made.Count + " " + (S.Rand.V ? "random things" : made[0].name));
            return made;
        }

        static SpawnableAsset Weapon(bool gun) => Item && Item.Prefab && !Item.Prefab.GetComponentInChildren<PersonBehaviour>() && (!gun || Item.Prefab.GetComponentInChildren<FirearmBehaviour>()) ? Item : Find("Assault Rifle") ?? Item;

        static void Arm(PersonBehaviour p, SpawnableAsset w)
        {
            var g = Make(w, p.transform.position, p.transform.lossyScale.x < 0);
            if (g && !Hands.Give(p, g)) Object.Destroy(g);
        }

        static PersonBehaviour Human(Vector2 at, bool left)
        {
            var g = Make(Find("Human"), at, left);
            return g ? g.GetComponentInChildren<PersonBehaviour>() : null;
        }

        static bool Ground(Collider2D c) => !c.isTrigger && (!c.attachedRigidbody || c.attachedRigidbody.bodyType == RigidbodyType2D.Static) && !c.GetComponentInParent<PersonBehaviour>();

        static float Floor(Vector2 at)
        {
            foreach (var h in Physics2D.RaycastAll(new Vector2(at.x, Game.Top), Vector2.down, 500)) if (h.distance > 0 && Ground(h.collider)) return h.point.y + 1.6f;
            return at.y;
        }

        public static Vector2 Middle()
        {
            Vector2 at = Game.Cam.transform.position;
            foreach (var c in Physics2D.OverlapCircleAll(at, 1)) if (Ground(c)) return new Vector2(at.x, Floor(at));
            return at;
        }

        public static void Armed()
        {
            int n = Mathf.Min((int)S.Num.V, 30);
            Vector2 mid = Game.Cam.transform.position;
            Plugin.Me.StartCoroutine(Line(n, i => new Vector2(mid.x + (i - (n - 1) / 2f) * 1.6f, mid.y), i => S.Flip.V, (p, i) => { }, false));
        }

        public static void Teams()
        {
            int n = Mathf.Clamp((int)S.Num.V, 1, 15);
            Vector2 mid = Game.Cam.transform.position;
            Army.Reset();
            Plugin.Me.StartCoroutine(Line(n * 2, i => new Vector2(mid.x + (i < n ? -1 : 1) * (6 + i % n * 1.5f), mid.y), i => i >= n, (p, i) => Army.Add(p, i < n ? 0 : 1), true));
        }

        static System.Collections.IEnumerator Line(int n, System.Func<int, Vector2> at, System.Func<int, bool> left, System.Action<PersonBehaviour, int> done, bool gun)
        {
            var w = Weapon(gun);
            var made = new List<PersonBehaviour>();
            for (int i = 0; i < n; i++)
            {
                var q = at(i);
                q.y = Floor(q);
                var p = Human(q, left(i));
                if (!p) break;
                made.Add(p);
            }
            yield return null;
            yield return null;
            for (int i = 0; i < made.Count; i++) if (made[i]) { Arm(made[i], w); done(made[i], i); }
            Hud.Log(made.Count + " people with " + w.name);
        }

        public static void Give()
        {
            var w = Weapon(false);
            var who = SelectionController.Main.SelectedObjects.Where(o => o).Select(o => o.GetComponentInParent<PersonBehaviour>()).Where(p => p).Distinct().ToList();
            if (who.Count == 0 && Play.Me) who.Add(Play.Me);
            foreach (var p in who) Arm(p, w);
            Hud.Log(who.Count == 0 ? "Select somebody first" : "Gave " + w.name);
        }

        public static void Shoot() { int n = Game.People.Count(p => p && Hands.Use(p)); Hud.Log(n + (n == 1 ? " person" : " people") + " used what they hold"); }

        public static void Freeze(PhysicalBehaviour p) { if (Game.Loose(p) || Clock.Held(p)) if (frozen.Add(p)) FreezeStackController.RequestFreeze(p.rigidbody); }
        public static void Unfreeze(PhysicalBehaviour p) { if (p && (frozen.Remove(p) || p.rigidbody.bodyType == RigidbodyType2D.Static && Mine(p) && !Clock.Held(p))) FreezeStackController.RequestUnfreeze(p.rigidbody); }

        static bool Mine(PhysicalBehaviour p) => p && p.Deletable && p.rigidbody && !p.GetComponentInParent<MapConfig>() && !p.transform.root.CompareTag("World") && !p.CompareTag("Map");
        static IEnumerable<PhysicalBehaviour> Movable => Game.Things.Where(p => Mine(p) && !p.isDisintegrated).ToArray();

        public static void FreezeAll() { foreach (var p in Movable) Freeze(p); Hud.Log("Everything frozen"); }
        public static void UnfreezeAll() { foreach (var p in Movable) Unfreeze(p); Hud.Log("Everything unfrozen"); }
        public static void Fire(bool on) { foreach (var p in Movable) if (on) p.Ignite(true); else p.Extinguish(); }
        public static void Launch() { foreach (var p in Movable) Clock.Push(p, new Vector2(Random.Range(-8f, 8f), Random.Range(20f, 35f))); }

        public static void Clear(bool men, bool dead, bool objects)
        {
            var roots = new HashSet<GameObject>();
            if (men || dead) foreach (var p in Game.People) if (p && (men || !p.IsAlive())) roots.Add(p.transform.root.gameObject);
            if (objects) foreach (var p in Movable) if (!p.GetComponentInParent<PersonBehaviour>()) roots.Add(p.transform.root.gameObject);
            foreach (var g in roots) Object.Destroy(g);
            Hud.Log("Deleted " + roots.Count);
        }

        public static void Debris()
        {
            foreach (var d in Object.FindObjectsOfType<DecalControllerBehaviour>()) d.Clear();
            foreach (var d in Object.FindObjectsOfType<DebrisComponent>()) Object.Destroy(d.gameObject);
        }
    }

    public static class Sky
    {
        static EnvironmentalSettings before;
        static string last;
        static bool grav;

        public static void Reset() { before = null; last = null; grav = false; Guns.Reset(); }

        public static void Tick()
        {
            var map = MapConfig.Instance;
            string now = S.Wea.On ? S.WeaK.V + "/" + S.Lamp.V + "/" + S.Thun.V + "/" + S.Heat.V : null;
            if (now != last)
            {
                if (before == null) { before = new EnvironmentalSettings(); map.Settings.CopyTo(before); }
                var s = new EnvironmentalSettings();
                before.CopyTo(s);
                if (now != null)
                {
                    s.Rain = S.WeaK.Has(0); s.Snow = S.WeaK.Has(1); s.Fog = S.WeaK.Has(2);
                    s.Floodlights = S.Lamp.V; s.Lightning_chance = S.Thun.V; s.Ambient_temperature = S.Heat.V;
                }
                else before = null;
                map.ApplySettings(s);
                last = now;
            }
            if (S.Grav.On) { Physics2D.gravity = new Vector2(9.81f * S.GravX.V, -9.81f * S.GravV.V) / 100; grav = true; }
            else if (grav) { grav = false; Physics2D.gravity = map.Settings.Gravity * Vector2.up; }
        }
    }

    public static class Guns
    {
        class Was { public float Gap, Spread; public bool Auto; public int Shots; }
        static readonly Dictionary<FirearmBehaviour, Was> was = new Dictionary<FirearmBehaviour, Was>();
        static readonly Dictionary<Cartridge, Cartridge> mine = new Dictionary<Cartridge, Cartridge>();

        public static void Reset() => was.Clear();

        public static void Update(FirearmBehaviour g)
        {
            bool have = was.TryGetValue(g, out var w);
            if (!S.Gun.On)
            {
                if (!have) return;
                g.AutomaticFireInterval = w.Gap; g.Automatic = w.Auto; g.InitialInaccuracy = w.Spread; g.BulletsPerShot = w.Shots;
                if (S.GunBoom.V && !g.GetComponent<ExplosiveAttachmentBehaviour>()) g.BallisticsEmitter.ExplosiveRound = false;
                was.Remove(g);
                return;
            }
            if (!have) was[g] = w = new Was { Gap = g.AutomaticFireInterval, Auto = g.Automatic, Spread = g.InitialInaccuracy, Shots = g.BulletsPerShot };
            g.Automatic = w.Auto || S.GunAuto.V;
            g.AutomaticFireInterval = (w.Auto ? w.Gap : Mathf.Max(w.Gap, 0.12f)) * 100 / S.GunF.V;
            g.InitialInaccuracy = S.GunAcc.V ? 0 : w.Spread;
            g.BulletsPerShot = w.Shots * (int)S.GunB.V;
        }

        public static Cartridge Swap(FirearmBehaviour g)
        {
            var real = g.Cartridge;
            if (!real || g.BallisticsEmitter == null) return null;
            if (!S.Gun.On) { if (g.BallisticsEmitter.Cartridge != real) g.BallisticsEmitter.Cartridge = real; return null; }
            if (!mine.TryGetValue(real, out var c) || !c) mine[real] = c = Object.Instantiate(real);
            c.Damage = real.Damage * S.GunD.V / 100;
            c.ImpactForce = real.ImpactForce * Mathf.Sqrt(S.GunD.V / 100);
            c.Recoil = S.GunRec.V ? 0 : real.Recoil;
            var e = g.BallisticsEmitter;
            e.Cartridge = g.Cartridge = c;
            if (!g.GetComponent<ExplosiveAttachmentBehaviour>())
            {
                e.ExplosiveRound = S.GunBoom.V;
                if (S.GunBoom.V) e.ExplosiveRoundParams = new ExplosionCreator.ExplosionParameters(16, Vector3.zero, 5, 4, true, ExplosionCreator.EffectSize.Small, 0.1f);
            }
            return real;
        }
    }
}
