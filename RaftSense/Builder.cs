using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Linq;
using HarmonyLib;
using UnityEngine;
using UnityEngine.Rendering;
using Object = UnityEngine.Object;

namespace RaftSense
{
    public struct Row { public int Id, Dps; public Vector3 P, E; public uint A, B; }

    public class Plan
    {
        public string Name;
        public string[] About = { "", "" };
        public List<Row> Rows = new List<Row>();
        public Texture2D Pic;
        public string File;
    }

    public static class Builder
    {
        const float Cell = 1.5f;
        static readonly List<Plan> plans = new List<Plan>();
        static readonly List<string> names = new List<string>();
        public static IList<string> Names => names;
        public static Plan Current => plans.Count == 0 ? null : plans[Mathf.Clamp(S.BList.Sel, 0, plans.Count - 1)];

        class Job { public Row R; public Item_Base Item; public Vector3 P, E; }
        static readonly Queue<Job> jobs = new Queue<Job>();
        static readonly Queue<Block> upgrades = new Queue<Block>();
        static readonly List<Block> fresh = new List<Block>();
        static readonly List<List<Block>> history = new List<List<Block>>();
        static List<Block> undo;
        static float budget, stockAt;
        static int total;
        static Vector3 ahead;
        static bool planned;

        static readonly Dictionary<long, Vector3[]> shapes = new Dictionary<long, Vector3[]>();
        static Mesh ghost; static Plan ghostOf; static int ghostSize;
        static MaterialPropertyBlock tint;
        static bool fits; static Vector3 origin; static float fitT;
        static readonly System.Reflection.MethodInfo upgrade = AccessTools.Method(typeof(BlockCreator), "UpgradeBlock");

        static readonly uint[][] themes = { null, new uint[] { 25, 1, 24 }, new uint[] { 39, 26, 24 }, new uint[] { 11, 13, 17 }, new uint[] { 34, 7, 25 }, new uint[] { 20, 5, 25 }, new uint[] { 32, 12, 25 }, new uint[] { 2, 25, 3 }, new uint[] { 0, 0, 0 } };
        static readonly string[][] goods =
        {
            new[] { "Plank:20", "Plastic:20", "Thatch:20", "Rope:20", "Scrap:20", "Nail:20", "Stone:20", "Clay:20", "Sand:20", "VineGoo:20" },
            new[] { "Cooked_Shark:10", "Cooked_Salmon:10", "Cooked_Potato:20", "Cooked_Beet:20", "Coconut:10", "Watermelon:5", "HealingSalve_Good:5", "SharkBait:5" },
            new[] { "MetalIngot:20", "CopperIngot:20", "TitaniumIngot:20", "Glass:20", "CircuitBoard:20", "Bolt:20", "Hinge:20", "Battery:1", "Battery:1" },
            new[] { "Feather:20", "Wool:20", "Leather:20", "ExplosiveGoo:20", "Dirt:20", "Egg:10", "Bucket:1", "Arrow_Titanium:20" }
        };

        public static bool Busy => jobs.Count > 0 || upgrades.Count > 0 || undo != null;
        static Transform Pivot => SingletonGeneric<GameManager>.Singleton.lockedPivot;
        static long Key(int id, int dps) => (long)id << 8 | (uint)dps;
        static string Dir => Path.Combine(Opts.Dir, "bases");
        static Stream Res(string n) => typeof(Builder).Assembly.GetManifestResourceStream("RaftSense." + n);

        public static void Init()
        {
            using (var r = new StreamReader(Res("bases.txt"))) Read(r.ReadToEnd(), null);
            for (int i = 0; i < plans.Count; i++)
                using (var m = new MemoryStream())
                {
                    using (var s = Res("base" + i + ".jpg")) s.CopyTo(m);
                    var t = plans[i].Pic = new Texture2D(2, 2, TextureFormat.RGB24, false) { hideFlags = HideFlags.HideAndDontSave, wrapMode = TextureWrapMode.Clamp };
                    t.LoadImage(m.ToArray());
                }
            using (var b = new BinaryReader(new GZipStream(Res("shapes.gz"), CompressionMode.Decompress)))
                for (int n = b.ReadInt32(); n > 0; n--)
                {
                    int id = b.ReadInt32(), dps = b.ReadInt32();
                    var v = new Vector3[b.ReadInt32() * 3];
                    for (int i = 0; i < v.Length; i++) v[i] = new Vector3(b.ReadInt16(), b.ReadInt16(), b.ReadInt16()) / 200f;
                    shapes[Key(id, dps)] = v;
                }
            tint = new MaterialPropertyBlock();
            Directory.CreateDirectory(Dir);
            Reload();
        }

        static void Read(string text, string file)
        {
            Plan p = null;
            foreach (var line in text.Split('\n'))
            {
                if (line.Length < 2) continue;
                if (line[0] == '#')
                {
                    var h = line.Substring(1).Trim().Split('|');
                    plans.Add(p = new Plan { Name = h[0], File = file });
                    for (int i = 1; i < h.Length && i < 3; i++) p.About[i - 1] = h[i];
                    continue;
                }
                var v = line.Split(' ').Select(x => int.Parse(x, CultureInfo.InvariantCulture)).ToArray();
                p.Rows.Add(new Row { Id = v[0], Dps = v[1], P = new Vector3(v[2], v[3], v[4]) / 1000, E = v.Length > 9 ? new Vector3(v[8], v[5], v[9]) : new Vector3(0, v[5], 0), A = (uint)v[6], B = (uint)v[7] });
            }
        }

        static void Reload()
        {
            plans.RemoveAll(p => p.Pic == null);
            plans.Add(new Plan { Name = "Empty deck", About = new[] { "A flat square of foundations.", "Pick the size on the right." } });
            foreach (var f in Directory.GetFiles(Dir, "*.txt").OrderBy(x => x))
                try { Read(File.ReadAllText(f), f); }
                catch (Exception e) when (e is FormatException || e is OverflowException || e is IndexOutOfRangeException || e is NullReferenceException) { Hud.Log(Path.GetFileName(f) + " is not a base file", new Color(1, 0.5f, 0.4f)); }
            names.Clear();
            names.AddRange(plans.Select(p => p.Name));
            ghostOf = null;
        }

        // Runs without a world too, so the menu shows the picked base from the main menu.
        public static void Pick()
        {
            var p = Current;
            if (p == null) return;
            if (p.Pic == null && p.File == null && p.Rows.Count != S.BDeck.V * S.BDeck.V)
            {
                p.Rows.Clear();
                for (int i = 0; i < S.BDeck.V; i++) for (int j = 0; j < S.BDeck.V; j++) p.Rows.Add(new Row { Id = 2, Dps = 1, P = new Vector3(i * Cell, 0, j * Cell) });
                ghostOf = null;
            }
            S.BAbout1.Label = p.About[0];
            S.BAbout2.Label = p.About[1];
            S.BAbout3.Label = p.Rows.Count + " pieces";
        }

        static Quaternion Turn => Quaternion.Euler(0, 90 * S.BRot.V, 0);
        static Vector2Int CellOf(Vector3 p, Vector2 g) => new Vector2Int(Mathf.RoundToInt((p.x - g.x) / Cell), Mathf.RoundToInt((p.z - g.y) / Cell));
        static bool Deck(int id) => Block.IsBlockIndexFoundation(id);
        static bool Net(int id) => Block.IsBlockIndexCollectionNet(id);

        // Every column a piece hangs over: walls and railings sit between columns and don't count.
        static void Columns(int id, string name, Vector3 p, Quaternion r, Vector2 g, HashSet<Vector2Int> to)
        {
            if (name.Contains("Wall") || name.Contains("Pillar") || name.Contains("Roof") || name.Contains("Ladder")) return;
            to.Add(CellOf(p, g));
            if (name == "Placeable_MotorWheel") for (int z = 0; z < 3; z++) { to.Add(CellOf(p + r * new Vector3(-Cell, 0, z * Cell), g)); to.Add(CellOf(p + r * new Vector3(0, 0, z * Cell), g)); }
            if (name == "Placeable_Electric_Purifier") to.Add(CellOf(p + r * new Vector3(Cell, 0, 0), g));
        }

        static Vector2 Grid()
        {
            foreach (var b in BlockCreator.GetPlacedBlocks()) if (b != null && Deck(b.buildableItem.UniqueIndex)) { var p = b.transform.localPosition; return new Vector2(p.x, p.z); }
            return new Vector2(0.75f, 0.75f);
        }

        static bool Fit(Plan plan, out Vector3 at)
        {
            at = Vector3.zero;
            var g = Grid();
            HashSet<Vector2Int> used = new HashSet<Vector2Int>(), dock = new HashSet<Vector2Int>(), mine = new HashSet<Vector2Int>(), deck = new HashSet<Vector2Int>();
            foreach (var b in BlockCreator.GetPlacedBlocks())
            {
                if (b == null || b.buildableItem == null) continue;
                Columns(b.buildableItem.UniqueIndex, b.buildableItem.UniqueName, b.transform.localPosition, b.transform.localRotation, g, used);
                if (Deck(b.buildableItem.UniqueIndex)) dock.Add(CellOf(b.transform.localPosition, g));
            }
            var q = Turn;
            foreach (var r in plan.Rows)
            {
                var item = ItemManager.GetItemByIndex(r.Id);
                if (item == null) continue;
                Columns(r.Id, item.UniqueName, q * r.P, q * Quaternion.Euler(r.E), Vector2.zero, mine);
                if (Deck(r.Id)) deck.Add(CellOf(q * r.P, Vector2.zero));
            }
            if (dock.Count == 0 || deck.Count == 0) return false;
            var edge = new HashSet<Vector2Int>(dock.SelectMany(Beside).Where(c => !used.Contains(c)));
            Vector2 mid = new Vector2((float)deck.Average(c => c.x), (float)deck.Average(c => c.y));
            float half = Mathf.Max(deck.Max(c => c.x) - deck.Min(c => c.x), deck.Max(c => c.y) - deck.Min(c => c.y)) / 2f + 2;
            Vector3 me = Pivot.InverseTransformPoint(Game.Pos), look = Vector3.ProjectOnPlane(Pivot.InverseTransformDirection(Game.Me.Camera.transform.forward), Vector3.up).normalized;
            Vector2 want = new Vector2((me.x - g.x) / Cell + look.x * half, (me.z - g.y) / Cell + look.z * half) - mid;

            var rim = deck.Where(c => Beside(c).Any(n => !deck.Contains(n))).ToArray();
            var tries = new HashSet<Vector2Int>();
            foreach (var e in edge) foreach (var c in rim) tries.Add(e - c);
            foreach (var o in tries.OrderBy(o => (o - want).sqrMagnitude))
            {
                if (mine.Any(c => used.Contains(c + o))) continue;
                at = new Vector3(g.x + o.x * Cell, 0, g.y + o.y * Cell);
                return true;
            }
            return false;
        }

        static IEnumerable<Vector2Int> Beside(Vector2Int c)
        {
            yield return c + Vector2Int.right; yield return c + Vector2Int.left; yield return c + Vector2Int.up; yield return c + Vector2Int.down;
        }

        public static void Build()
        {
            var plan = Current;
            if (plan == null || plan.Rows.Count == 0) return;
            if (Busy) { Hud.Log("Still working on the last one"); return; }
            if (!Fit(plan, out var at)) { Hud.Log("No free side of the raft for this one, try another rotation", new Color(1, 0.6f, 0.3f)); return; }
            var g = Grid(); var q = Turn;
            var there = new HashSet<Vector2Int>(BlockCreator.GetPlacedBlocks().Where(b => b != null && Deck(b.buildableItem.UniqueIndex)).Select(b => CellOf(b.transform.localPosition, g)));
            var mine = new HashSet<Vector2Int>(plan.Rows.Where(r => Deck(r.Id)).Select(r => CellOf(at + q * r.P, g)));
            foreach (var r in plan.Rows)
            {
                var item = ItemManager.GetItemByIndex(r.Id);
                if (item == null) continue;
                Vector3 p = at + q * r.P;
                // A railing between the old deck and the new one would block the way across.
                if (p.y < 0.1f && item.UniqueName.Contains("Fence"))
                {
                    Vector3 n = q * Quaternion.Euler(r.E) * Vector3.forward * (Cell / 2);
                    if (there.Contains(CellOf(p + n, g)) && mine.Contains(CellOf(p - n, g)) || there.Contains(CellOf(p - n, g)) && mine.Contains(CellOf(p + n, g))) continue;
                }
                jobs.Enqueue(new Job { R = r, Item = item, P = p, E = r.E.x == 0 && r.E.z == 0 ? new Vector3(0, (r.E.y + 90 * S.BRot.V) % 360, 0) : (q * Quaternion.Euler(r.E)).eulerAngles });
            }
            ahead = q * Vector3.forward; planned = true;
            Begin();
            S.BPlace.V = false;
            Hud.Log("Building " + plan.Name + ", " + total + " pieces");
        }

        static void Begin() { total = jobs.Count; budget = 0; history.Add(new List<Block>()); }

        static uint[] Theme => themes[S.BTheme.V];

        static void Paint(Block b, uint a, uint c)
        {
            string n = b.buildableItem.UniqueName;
            if (!b.buildableItem.settings_buildable.Paintable) return;
            if (Theme != null && n.StartsWith("Block_") && !n.Contains("Floor") && !n.Contains("Foundation") && !n.Contains("Stair"))
                a = c = Theme[n.Contains("Roof") ? 1 : n.Contains("Pillar") || n.Contains("Fence") ? 2 : 0];
            else if (a == 0 && c == 0) return;
            if (a == c) Paint(b, a, 3); else { Paint(b, a, 1); Paint(b, c, 2); }
        }

        static void Paint(Block b, uint color, int side)
        {
            var c = ColorPicker.GetColorFromUniqueIndex(color);
            b.SetInstanceColorAndPattern(c, c, side, 0);
            Game.Send(new Message_PaintBlock(Messages.PaintBlock, Game.Me, b.ObjectIndex, b.transform.localPosition, c, c, side, 0));
        }

        static void Armor(Block b)
        {
            if (!(b is Block_Foundation) || b.Reinforced) return;
            b.Reinforced = true;
            Game.Send(new Message_BlockCreator_SetReinforced(Messages.BlockCreator_SetReinforced, Game.Me.BlockCreator, Game.Me.steamID, b.ObjectIndex, true));
        }

        static void Place(Job j)
        {
            var bc = Game.Me.BlockCreator;
            // Counts as a crew member's block for the game: no cost, no hand animation, and the held block stays out of the way.
            var b = bc.CreateBlock(j.Item, j.P, j.E, (DPS)j.R.Dps, -1, true, 0, 0, 0);
            if (b == null) return;
            BlockCreator.PlaceBlockCallStack?.Invoke(b, Game.Me, false, -1);
            var n = b.networkedBehaviour;
            Game.Send(new Message_BlockCreator_PlaceBlock(Messages.BlockCreator_PlaceBlock, bc, j.Item.UniqueIndex, b.ObjectIndex, n != null ? n.ObjectIndex : 0, n != null ? n.BehaviourIndex : 0, b.transform.localPosition, b.transform.localEulerAngles, -1, (DPS)j.R.Dps));
            Paint(b, j.R.A, j.R.B);
            if (S.BArmor.V) Armor(b);
            history[history.Count - 1].Add(b);
            fresh.Add(b);
            if (fresh.Count % 5 == 0) Fx.Picked(b.transform.position, S.BHoloC.C);
        }

        public static void Tick()
        {
            if (!Game.Full) return;
            if (jobs.Count > 0 || upgrades.Count > 0 || undo != null) budget = Mathf.Min(budget + S.BSpeed.V * Time.deltaTime, 12);
            while (budget >= 1 && jobs.Count > 0) { budget--; Place(jobs.Dequeue()); if (jobs.Count == 0) { stockAt = Time.time + 1; Hands(); } }
            // Tanks, batteries and plots finish setting themselves up a moment after they are placed.
            if (fresh.Count > 0 && jobs.Count == 0 && Time.time > stockAt)
            {
                if (planned && S.BStock.V) Stock(fresh, true);
                if (planned) foreach (var m in fresh.Where(b => b != null).SelectMany(b => b.GetComponentsInChildren<MotorWheel>())) Aim(m, Pivot.TransformDirection(ahead));
                Hud.Log(planned ? "Your base is ready" : "Done, " + fresh.Count + " pieces");
                fresh.Clear(); planned = false;
            }
            while (budget >= 1 && upgrades.Count > 0) { budget--; Upgrade(upgrades.Dequeue()); if (upgrades.Count == 0) { Hands(); Hud.Log("The raft is upgraded"); } }
            while (budget >= 1 && undo != null)
            {
                if (undo.Count == 0) { undo = null; Hud.Log("Took the last build down"); break; }
                var b = undo[undo.Count - 1]; undo.RemoveAt(undo.Count - 1);
                if (b == null) continue;
                budget--;
                BlockCreator.RemoveBlockNetwork(b, null, true);
            }

            if (Time.time > fitT && Showing && !Busy)
            {
                fitT = Time.time + 0.3f;
                fits = Current.Rows.Count > 0 && Fit(Current, out origin);
            }
            bool free = !Menu.Open && CanvasHelper.ActiveMenu == MenuType.None && !ChatTextFieldController.IsChatWindowSelected;
            if (!free) return;
            if (S.BPlace.V)
            {
                if (In.KeyDown(KeyCode.RightArrow)) { S.BRot.V = (S.BRot.V + 1) % 4; fitT = 0; }
                if (In.KeyDown(KeyCode.LeftArrow)) { S.BRot.V = (S.BRot.V + 3) % 4; fitT = 0; }
                if (In.KeyDown(S.BPlace.B.Key)) Build();
            }
            if (S.BErase.V && In.KeyDown(S.BErase.B.Key)) Erase();
        }

        static void Hands() => Game.Bag.hotbar.ReselectCurrentSlot();

        static void Erase()
        {
            var t = Game.Me.Camera.transform;
            if (!Physics.Raycast(t.position, t.forward, out var h, 8, LayerMasks.MASK_Block, QueryTriggerInteraction.Ignore)) return;
            var b = h.collider.GetComponentInParent<Block>();
            if (b == null || !b.hasBeenPlaced) return;
            if (Deck(b.buildableItem.UniqueIndex) && BlockCreator.FoundationCount < 3) { Hud.Log("That would sink your raft"); return; }
            Fx.Picked(h.point, S.BHoloC.C);
            BlockCreator.RemoveBlockNetwork(b, null, true);
        }

        static void Aim(MotorWheel m, Vector3 way)
        {
            if (Vector3.Dot(m.rotatesForward ? -m.transform.forward : m.transform.forward, way) < 0) m.OnButtonPressed_ChangeDirection();
        }

        static void Stock(IEnumerable<Block> blocks, bool all)
        {
            int chest = 0, crop = 0;
            var pm = Game.Me.PlantManager;
            var ids = Game.Net.NetworkIDManager;
            foreach (var b in blocks.Where(b => b != null).ToArray())
            {
                foreach (var t in b.GetComponentsInChildren<Tank>()) if (t.CurrentTankAmount < t.maxCapacity) { t.SetTankAmount(t.maxCapacity); t.SendTankSetValueMessage(Game.Me); }
                bool source = b.GetComponentInChildren<BatteryCharger>() != null || b.GetComponentInChildren<WindTurbine>() != null;
                foreach (var c in b.GetComponentsInChildren<Battery>())
                {
                    if (c.NetworkMessageReciever == null) continue;
                    uint o = c.NetworkMessageReciever.ObjectIndex;
                    int uses = ItemManager.GetItemByIndex(176).MaxUses;
                    if (c.BatterySlotIsEmpty && c.Insert(null, uses, 176)) Game.Send(new Message_Battery(Messages.Battery_Insert, ids, Game.Me.steamID, o, uses, c.BatteryIndex));
                    else if (c.BatteryUses < uses) c.AddBatteryUsesNetworked(uses - c.BatteryUses);
                    if (source || c.On) continue;
                    c.On = true;
                    Game.Send(new Message_Battery_OnOff(Messages.Battery_OnOff, ids, Game.Me.steamID, o, c.BatteryUses, true));
                }
                if (b is Block_CookingStand s && s.fuel != null && s.fuel.GetFuelCount() < s.fuel.MaxFuel)
                {
                    int add = s.fuel.MaxFuel - s.fuel.GetFuelCount();
                    s.fuel.AddFuel(add);
                    Game.Send(new Message_CookingStand_IncrementFuel(Messages.CookingStand_IncrementFuel, ids, Game.Me.steamID, s, add));
                }
                if (b is Cropplot plot)
                {
                    var seeds = plot.acceptableItemTypes.Where(i => i != null).Select(i => pm.GetPlantByIndex(i.UniqueIndex)).Where(p => p != null).ToArray();
                    for (int i = plot.plantationSlots.Count; all && i > 0 && seeds.Length > 0 && !plot.IsFull; i--)
                    {
                        var seed = seeds[crop++ % seeds.Length];
                        uint id = SaveAndLoad.GetUniqueObjectIndex();
                        if (!pm.PlantSeed(plot, seed, id, false, false)) continue;
                        Game.Send(new Message_PlantSeed(Messages.PlantManager_PlantSeed, pm, plot, seed, false) { plantObjectIndex = id });
                    }
                    if (plot.SlotsNeedWater()) { Game.Send(new Message_WaterCrop(Messages.PlantManager_WaterPlant, pm, plot, false)); pm.WaterCropplot(plot, false); }
                    if (S.BGrown.V) foreach (var g in plot.plantationSlots) if (g.busy && g.plant != null && !g.plant.FullyGrown()) g.plant.SetGrowTimer(float.MaxValue);
                }
                if (all && b is Storage_Small box && box.GetInventoryReference() is Inventory inv && !(inv is Inventory_Trashcan) && inv.allSlots.All(x => x == null || x.IsEmpty))
                {
                    foreach (var part in goods[chest++ % goods.Length]) { var p = part.Split(':'); inv.AddItem(p[0], int.Parse(p[1])); }
                    Sync(box);
                }
            }
        }

        static void Sync(Storage_Small s) => Game.Send(new Message_Storage_Close(Messages.StorageManager_Close, Game.Me.StorageManager, s));

        static void Upgrade(Block old)
        {
            if (old == null) return;
            var with = ItemManager.GetItemByIndex(new[] { 546, 547, 548 }[S.BTier.V]);
            var item = old.buildableItem.settings_buildable.Upgrades.GetNewItemFromUpgradeItem(with);
            if (item == null || item == old.buildableItem) return;
            var bc = Game.Me.BlockCreator; var prefab = item.settings_buildable.GetBlockPrefab(old.dpsType);
            if (prefab == null) return;
            bool net = prefab.networkedBehaviour != null;
            uint a = SaveAndLoad.GetUniqueObjectIndex(), o = net ? SaveAndLoad.GetUniqueObjectIndex() : 0, h = net ? NetworkUpdateManager.GetUniqueBehaviourIndex() : 0;
            Vector3 p = old.transform.localPosition, e = old.transform.localEulerAngles;
            uint c1 = old.currentColorA != null ? old.currentColorA.uniqueColorIndex : 0, c2 = old.currentColorB != null ? old.currentColorB.uniqueColorIndex : 0;
            var m = new Message_BlockCreator_UpgradeBlock(Messages.BlockCreator_UpgradeBlock, bc, item.UniqueIndex, a, o, h, p, e, -1, old.dpsType, old.ObjectIndex, with.UniqueIndex, Game.Me.steamID);
            var b = upgrade.Invoke(bc, new object[] { item, p, e, old.dpsType, -1, true, a, o, h, old, with, Game.Me }) as Block;
            if (b == null) return;
            BlockCreator.PlaceBlockCallStack?.Invoke(b, Game.Me, false, -1);
            Game.Send(m);
            if (c1 + c2 > 0) { if (c1 == c2) Paint(b, c1, 3); else { Paint(b, c1, 1); Paint(b, c2, 2); } }
        }

        static void Ring(bool nets)
        {
            var g = Grid();
            var item = ItemManager.GetItemByName(nets ? "Placeable_CollectionNet_Advanced" : "Block_Wall_Fence_Plank");
            HashSet<Vector2Int> used = new HashSet<Vector2Int>(), dock = new HashSet<Vector2Int>();
            var walls = new HashSet<Vector2Int>();
            foreach (var b in BlockCreator.GetPlacedBlocks())
            {
                if (b == null || b.buildableItem == null) continue;
                Vector3 p = b.transform.localPosition;
                Columns(b.buildableItem.UniqueIndex, b.buildableItem.UniqueName, p, b.transform.localRotation, g, used);
                if (Deck(b.buildableItem.UniqueIndex) && !Block.IsBlockIndexFoundationTriangular(b.buildableItem.UniqueIndex)) dock.Add(CellOf(p, g));
                if (b.buildableItem.UniqueName.Contains("Wall") && Mathf.Abs(p.y) < 0.3f) walls.Add(new Vector2Int(Mathf.RoundToInt(p.x / 0.75f), Mathf.RoundToInt(p.z / 0.75f)));
            }
            foreach (var c in dock)
                foreach (var n in Beside(c))
                {
                    if (dock.Contains(n)) continue;
                    var d = new Vector3(n.x - c.x, 0, n.y - c.y);
                    Vector3 mid = new Vector3(g.x + c.x * Cell, 0, g.y + c.y * Cell);
                    if (nets) { if (used.Add(n)) jobs.Enqueue(new Job { Item = item, P = mid + d * Cell, R = new Row { Dps = 1 } }); continue; }
                    Vector3 w = mid + d * (Cell / 2);
                    if (used.Contains(n) && !Free(n, g)) continue;
                    if (walls.Add(new Vector2Int(Mathf.RoundToInt(w.x / 0.75f), Mathf.RoundToInt(w.z / 0.75f)))) jobs.Enqueue(new Job { Item = item, P = w, E = new Vector3(0, Mathf.Repeat(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, 360), 0), R = new Row { Dps = 1 } });
                }
            if (jobs.Count == 0) { Hud.Log("There is no free edge left"); return; }
            Begin();
            Hud.Log((nets ? "Nets" : "Railings") + " going up, " + total + " pieces");
        }

        // A railing may stand between the deck and a net, but not in front of an engine wheel or a slanted corner.
        static bool Free(Vector2Int c, Vector2 g) => BlockCreator.GetPlacedBlocks().Any(b => b != null && Net(b.buildableItem.UniqueIndex) && CellOf(b.transform.localPosition, g) == c);

        static void SaveRaft()
        {
            string name = S.BName.V.Trim();
            if (name == "") { Hud.Log("Type a name for it first"); return; }
            var g = Grid();
            string N(float v) => Mathf.RoundToInt(v).ToString(CultureInfo.InvariantCulture);
            var rows = BlockCreator.GetPlacedBlocks().Where(b => b != null && b.buildableItem != null).OrderBy(b => Deck(b.buildableItem.UniqueIndex) ? 0 : b.dpsType == DPS.Pipe ? 2 : 1).Select(b =>
            {
                Vector3 p = b.transform.localPosition, e = b.transform.localEulerAngles;
                uint a = b.currentColorA != null ? b.currentColorA.uniqueColorIndex : 0, c = b.currentColorB != null ? b.currentColorB.uniqueColorIndex : 0;
                return string.Join(" ", b.buildableItem.UniqueIndex.ToString(), ((int)b.dpsType).ToString(), N((p.x - g.x) * 1000), N(p.y * 1000), N((p.z - g.y) * 1000), N(e.y), a.ToString(), c.ToString(), N(e.x), N(e.z));
            }).ToArray();
            File.WriteAllText(Path.Combine(Dir, string.Concat(name.Split(Path.GetInvalidFileNameChars())) + ".txt"), "#" + name.Replace('|', ' ') + "|Saved from your own raft.\n" + string.Join("\n", rows));
            Reload();
            S.BList.Sel = Mathf.Max(0, names.IndexOf(name));
            Hud.Log("Saved " + name + ", " + rows.Length + " pieces");
        }

        static void Tidy()
        {
            int moved = 0;
            foreach (var s in StorageManager.allStorages)
            {
                if (s == null || s.IsOpen || !(s.GetInventoryReference() is Inventory inv) || inv is Inventory_Trashcan) continue;
                var kinds = new HashSet<int>(inv.allSlots.Where(x => x != null && !x.IsEmpty).Select(x => x.itemInstance.UniqueIndex));
                bool any = false;
                foreach (var x in Game.Bag.allSlots)
                {
                    if (x == null || !x.active || x.IsEmpty || Game.Bag.hotbar.ContainsSlot(x) || !kinds.Contains(x.itemInstance.UniqueIndex) || !x.itemInstance.HasMaxUses) continue;
                    int had = x.itemInstance.Amount, left = inv.AddItem(x.itemInstance.UniqueName, had);
                    if (left == had) continue;
                    x.RemoveItem(had - left); moved += had - left; any = true;
                }
                if (any) Sync(s);
            }
            Hud.Log(moved > 0 ? "Put away " + moved + " items" : "No chest holds the same things as your bag");
        }

        public static void Do(string what)
        {
            var placed = BlockCreator.GetPlacedBlocks();
            if (Busy && (what == "undo" || what == "nets" || what == "rails" || what == "tier")) { Hud.Log("Still building, give it a moment"); return; }
            switch (what)
            {
                case "build": Build(); break;
                case "undo":
                    if (history.Count == 0) { Hud.Log("Nothing to take down"); break; }
                    undo = history[history.Count - 1]; history.RemoveAt(history.Count - 1); fresh.Clear(); planned = false;
                    break;
                case "nets": Ring(true); break;
                case "rails": Ring(false); break;
                case "saveraft": SaveRaft(); break;
                case "delraft":
                    if (Current.File == null) { Hud.Log("Only bases you saved can be deleted"); break; }
                    File.Delete(Current.File); Hud.Log("Deleted " + Current.Name); Reload();
                    break;
                case "paint":
                    if (Theme == null) { Hud.Log("Pick a color theme first"); break; }
                    foreach (var b in placed.ToArray()) if (b != null) Paint(b, 0, 0);
                    Hud.Log("Painted the raft");
                    break;
                case "armor": foreach (var b in placed.ToArray()) if (b != null) Armor(b); Hud.Log("Every foundation is armored"); break;
                case "stock": Stock(placed, false); Hud.Log("Tanks, batteries, fuel and crops are topped up"); break;
                case "engines":
                    bool on = RaftVelocityManager.Motors.Any(m => m != null && !m.engineSwitchOn);
                    foreach (var m in RaftVelocityManager.Motors.ToArray()) if (m != null && m.engineSwitchOn != on) m.OnButtonPressed_ToggleEngine();
                    Hud.Log(RaftVelocityManager.Motors.Count == 0 ? "You have no engines" : on ? "All engines on" : "All engines off");
                    break;
                case "aim": foreach (var m in RaftVelocityManager.Motors.ToArray()) if (m != null) Aim(m, Game.Me.Camera.transform.forward); Hud.Log("Engines push where you look"); break;
                case "tidy": Tidy(); break;
                case "tier":
                    var with = ItemManager.GetItemByIndex(new[] { 546, 547, 548 }[S.BTier.V]);
                    foreach (var b in placed) if (b != null && b.buildableItem != null && b.buildableItem.settings_buildable.Upgrades is ItemInstance_Buildable.Upgrade u && u.GetNewItemFromUpgradeItem(with) is Item_Base i && i != null && i != b.buildableItem) upgrades.Enqueue(b);
                    Hud.Log(upgrades.Count == 0 ? "Everything is that material already" : "Upgrading " + upgrades.Count + " pieces");
                    break;
            }
        }

        static bool Showing => Current != null && (S.BPlace.V || S.BHolo.V && Menu.Open && Opts.Tabs[Menu.TabIx] == S.BTab);
        public static string Status => jobs.Count > 0 ? $"building {total - jobs.Count} / {total}" : upgrades.Count > 0 ? "upgrading, " + upgrades.Count + " left" : undo != null ? "taking it down, " + undo.Count + " left" : S.BPlace.V && Game.Full && Current != null ? (fits ? "[" + Menu.KeyText(S.BPlace.B.Key) + "] build " + Current.Name + ", arrow keys turn it" : "no free side of the raft here") : null;

        public static void Hologram(CommandBuffer to, Material mat)
        {
            if (!Game.Full || !Showing || Busy || !fits) return;
            if (ghostOf != Current || ghostSize != Current.Rows.Count) Bake();
            var m = Pivot.localToWorldMatrix * Matrix4x4.TRS(origin, Turn, Vector3.one);
            float k = 0.8f + 0.2f * Mathf.Sin(Time.time * 3);
            Color c = S.BHoloC.C; float a = c.a * k;
            tint.SetColor("_Color", new Color(c.r * a * 0.07f, c.g * a * 0.07f, c.b * a * 0.07f, 1));
            to.DrawMesh(ghost, m, mat, 0, 0, tint);
            tint.SetColor("_Color", new Color(c.r * a * 0.55f, c.g * a * 0.55f, c.b * a * 0.55f, 1));
            to.DrawMesh(ghost, m, mat, 1, 0, tint);
        }

        static Vector3[] Shape(Row r)
        {
            if (shapes.TryGetValue(Key(r.Id, r.Dps), out var v)) return v;
            var prefab = ItemManager.GetItemByIndex(r.Id)?.settings_buildable.GetBlockPrefab((DPS)r.Dps);
            var list = new List<Vector3>();
            if (prefab != null)
                foreach (var f in prefab.GetComponentsInChildren<MeshFilter>())
                {
                    if (f.sharedMesh == null) continue;
                    var b = f.sharedMesh.bounds; var x = prefab.transform.worldToLocalMatrix * f.transform.localToWorldMatrix;
                    Vector3 P(int i) => x.MultiplyPoint3x4(b.center + Vector3.Scale(b.extents, new Vector3((i & 4) != 0 ? 1 : -1, (i & 2) != 0 ? 1 : -1, (i & 1) != 0 ? 1 : -1)));
                    foreach (int i in new[] { 0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3 }) list.Add(P(i));
                }
            return shapes[Key(r.Id, r.Dps)] = list.ToArray();
        }

        static readonly Dictionary<long, int[]> outlines = new Dictionary<long, int[]>();

        // Edges between two flat halves of the same side are left out, so boxes read as boxes.
        static int[] Outline(long key, Vector3[] v)
        {
            if (outlines.TryGetValue(key, out var done)) return done;
            var seen = new Dictionary<(Vector3Int, Vector3Int), (int, Vector3)>(); var flat = new HashSet<(Vector3Int, Vector3Int)>();
            Vector3Int Q(Vector3 p) => Vector3Int.RoundToInt(p * 200);
            for (int t = 0; t < v.Length; t += 3)
            {
                Vector3 n = Vector3.Cross(v[t + 1] - v[t], v[t + 2] - v[t]).normalized;
                for (int i = 0; i < 3; i++)
                {
                    Vector3Int a = Q(v[t + i]), b = Q(v[t + (i + 1) % 3]);
                    var e = (a.x, a.y, a.z).CompareTo((b.x, b.y, b.z)) < 0 ? (a, b) : (b, a);
                    if (!seen.TryGetValue(e, out var o)) seen[e] = (t + i, n);
                    else if (Mathf.Abs(Vector3.Dot(o.Item2, n)) > 0.99f) flat.Add(e);
                }
            }
            return outlines[key] = seen.Where(x => !flat.Contains(x.Key)).SelectMany(x => { int i = x.Value.Item1; return new[] { i, i / 3 * 3 + (i + 1) % 3 }; }).ToArray();
        }

        static void Bake()
        {
            ghostOf = Current; ghostSize = Current.Rows.Count;
            List<Vector3> v = new List<Vector3>(); List<int> tri = new List<int>(), line = new List<int>();
            foreach (var r in Current.Rows)
            {
                var s = Shape(r); var q = Quaternion.Euler(r.E); int at = v.Count;
                foreach (var p in s) { tri.Add(v.Count); v.Add(r.P + q * p); }
                foreach (int i in Outline(Key(r.Id, r.Dps), s)) line.Add(at + i);
            }
            if (ghost == null) ghost = new Mesh { indexFormat = IndexFormat.UInt32, hideFlags = HideFlags.HideAndDontSave };
            ghost.Clear();
            ghost.subMeshCount = 2;
            ghost.SetVertices(v);
            ghost.SetColors(Enumerable.Repeat(Color.white, v.Count).ToList());
            ghost.SetIndices(tri, MeshTopology.Triangles, 0);
            ghost.SetIndices(line, MeshTopology.Lines, 1);
        }

        public static void Reset()
        {
            jobs.Clear(); upgrades.Clear(); fresh.Clear(); history.Clear();
            undo = null; planned = fits = false; S.BPlace.V = false;
        }
    }
}
