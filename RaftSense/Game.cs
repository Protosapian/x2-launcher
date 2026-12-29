using System.Collections.Generic;
using HarmonyLib;
using UltimateWater;
using UnityEngine;

namespace RaftSense
{
    public enum Kind { Debris, Barrel, Quest, Island, Treasure, Tree }

    public class Loot
    {
        public PickupItem P;
        public Transform T;
        public Kind K;
        public string Name;
        public Sprite Icon;
        public Renderer[] R;
        public TreasurePoint Chest;
        public HarvestableTree Tree;
        public float NextTry;
        public bool Usable => T != null && T.gameObject.activeInHierarchy && (Tree != null ? !Tree.Depleted : P == null || Chest != null || P.canBePickedUp);
    }

    public class Animal
    {
        public AI_NetworkBehaviour B;
        public Seagull Bird;
        public Network_Entity E;
        public Transform T;
        public Renderer[] R;
        public Renderer Main;
        public string Name;
        public int Side;
        public float Hp;
        public bool Dead => E == null || E.IsDead;
        public Color Color => Side == 0 ? S.ESharkC.C : Side == 1 ? S.EHostileC.C : S.EPassiveC.C;
        public Vector3 Mid => Main != null ? Main.bounds.center : T.position;
    }

    public class Piece
    {
        public Block B;
        public Block_CookingStand Stand;
        public ItemNet Net;
        public BeeHive Hive;
        public Tank[] Tanks;
    }

    public static class Game
    {
        public static Network_Player Me;
        public static Raft_Network Net;
        public static Raft Raft;
        public static Camera Cam;
        public static bool Ready, Full, Alive;
        public static readonly List<Loot> Loots = new List<Loot>();
        public static readonly List<Animal> Animals = new List<Animal>();
        public static readonly List<Piece> Pieces = new List<Piece>();
        public static readonly List<Network_Player> Mates = new List<Network_Player>();
        public static readonly List<Landmark> Islands = new List<Landmark>();
        public static Item_Base[] Items = new Item_Base[0];

        static readonly Dictionary<PickupItem, Loot> lootOf = new Dictionary<PickupItem, Loot>();
        static readonly Dictionary<Landmark, Loot[]> islandLoot = new Dictionary<Landmark, Loot[]>();
        static readonly Dictionary<MonoBehaviour, Animal> animalOf = new Dictionary<MonoBehaviour, Animal>();
        static readonly Dictionary<Block, Piece> pieceOf = new Dictionary<Block, Piece>();
        static readonly AccessTools.FieldRef<HashSet<MonoBehaviour_NetworkTick>> ticks = AccessTools.StaticFieldRefAccess<HashSet<MonoBehaviour_NetworkTick>>(AccessTools.Field(typeof(NetworkIDManager), "networkTickIDs"));
        static float lootT, animalT, pieceT;
        static Water water;

        public static Vector3 Pos => Me.transform.position;
        public static Vector3 Feet => Me.FeetPosition;
        public static PlayerInventory Bag => Me.Inventory;
        public static bool Third => Me.currentModel != null && Me.currentModel.thirdPersonSettings.ThirdPersonModel;

        public static float WaterY(Vector3 p)
        {
            if (water == null) water = SingletonGeneric<GameManager>.Singleton.water;
            float y = water.GetHeightAt(p.x, p.z, water.Time);
            return float.IsNaN(y) ? 0 : y;
        }

        public static void Tick()
        {
            Net = ComponentManager<Raft_Network>.Value;
            Raft = ComponentManager<Raft>.Value;
            Me = ComponentManager<Network_Player>.Value;
            Ready = !Raft_Network.InMenuScene && Me != null && Raft != null && Net != null && Me.Camera != null && Me.PersonController != null && Raft_Network.WorldHasBeenRecieved | Raft_Network.IsHost;
            if (!Ready) { if (Loots.Count + Animals.Count + Pieces.Count + lootOf.Count > 0) Reset(); return; }
            Cam = Me.Camera;
            Full = Raft_Network.IsHost;
            Alive = !Me.PlayerScript.IsDead;
            float t = Time.unscaledTime;
            if (t > lootT) { lootT = t + 0.3f; FindLoot(); }
            if (t > animalT) { animalT = t + 0.7f; FindAnimals(); }
            if (t > pieceT) { pieceT = t + 1.5f; FindPieces(); }
        }

        public static void Reset()
        {
            Loots.Clear(); Animals.Clear(); Pieces.Clear(); Mates.Clear(); Islands.Clear();
            lootOf.Clear(); islandLoot.Clear(); animalOf.Clear(); pieceOf.Clear();
            water = null; Cam = null;
        }

        static Loot Make(PickupItem p, Kind k)
        {
            if (lootOf.TryGetValue(p, out var l) && l.T != null) return l;
            Item_Base item = p.itemInstance != null && p.itemInstance.Valid ? p.itemInstance.baseItem : p.yieldHandler != null && p.yieldHandler.Yield != null && p.yieldHandler.Yield.Count > 0 ? p.yieldHandler.Yield[0]?.item : null;
            if (k == Kind.Debris && p.dropper != null) k = Kind.Barrel;
            if (p.pickupItemType == PickupItemType.QuestItem || p.pickupItemType == PickupItemType.NoteBookNote) k = Kind.Quest;
            return lootOf[p] = new Loot { P = p, T = p.transform, K = k, Name = p.PickupName, Icon = item != null ? item.settings_Inventory.Sprite : null, R = p.GetComponentsInChildren<MeshRenderer>() };
        }

        static void FindLoot()
        {
            Loots.Clear(); Islands.Clear();
            Vector3 me = Pos;
            if (lootOf.Count > 6000) lootOf.Clear();
            var spawners = ComponentManager<ObjectSpawnerManager>.Value;
            if (spawners != null)
                foreach (var s in spawners.spawners)
                {
                    if (s == null || s.spawnedObjects == null) continue;
                    foreach (var n in s.spawnedObjects)
                    {
                        if (n == null || n.PickupItem == null || !n.PickupItem.canBePickedUp) continue;
                        if ((n.transform.position - me).sqrMagnitude < S.LRange.V * S.LRange.V || S.Coll.V) Loots.Add(Make(n.PickupItem, Kind.Debris));
                    }
                }

            float r = Mathf.Max(S.LRangeI.V, S.IslCR.V, S.ChopR.V); r *= r;
            foreach (var land in WorldManager.AllLandmarks)
            {
                if (land == null || !land.isSpawned) continue;
                Islands.Add(land);
                if (land.landmarkItems == null || (land.transform.position - me).sqrMagnitude > 700 * 700) continue;
                if (!islandLoot.TryGetValue(land, out var list))
                {
                    var made = new List<Loot>();
                    foreach (var i in land.landmarkItems)
                    {
                        var p = i is LandmarkItem_PickupItem q ? q.pickupItem ?? i.connectedBehaviourID?.GetComponent<PickupItem>() : null;
                        if (p == null) continue;
                        var tree = p.GetComponent<HarvestableTree>();
                        var l = Make(p, tree != null ? Kind.Tree : Kind.Island);
                        l.Tree = tree;
                        made.Add(l);
                    }
                    islandLoot[land] = list = made.ToArray();
                }
                foreach (var l in list)
                    if (l.T != null && (l.T.position - me).sqrMagnitude < r && l.Usable) Loots.Add(l);
            }

            var chests = ComponentManager<TreasurePointManager>.Value;
            if (chests != null)
                foreach (var c in chests.GetTreasurePointsInAreaTo(me, 500, true, true))
                {
                    if (c == null || c.pickupNetworked == null || c.pickupNetworked.PickupItem == null) continue;
                    var l = Make(c.pickupNetworked.PickupItem, Kind.Treasure);
                    l.K = Kind.Treasure; l.Chest = c; l.T = c.transform;
                    if (string.IsNullOrEmpty(l.Name)) l.Name = "Treasure";
                    Loots.Add(l);
                }
        }

        static int SideOf(AI_NetworkBehaviourType t)
        {
            switch (t)
            {
                case AI_NetworkBehaviourType.Shark: return 0;
                case AI_NetworkBehaviourType.StoneBird:
                case AI_NetworkBehaviourType.StoneBird_Caravan:
                case AI_NetworkBehaviourType.PufferFish:
                case AI_NetworkBehaviourType.Boar:
                case AI_NetworkBehaviourType.Pig:
                case AI_NetworkBehaviourType.Rat:
                case AI_NetworkBehaviourType.Rat_Tangaroa:
                case AI_NetworkBehaviourType.Bear:
                case AI_NetworkBehaviourType.MamaBear:
                case AI_NetworkBehaviourType.BugSwarm_Bee:
                case AI_NetworkBehaviourType.ButlerBot:
                case AI_NetworkBehaviourType.Boss_Varuna:
                case AI_NetworkBehaviourType.AnglerFish:
                case AI_NetworkBehaviourType.PolarBear:
                case AI_NetworkBehaviourType.Roach:
                case AI_NetworkBehaviourType.Hyena:
                case AI_NetworkBehaviourType.HyenaBoss: return 1;
                default: return 2;
            }
        }

        static string NameOf(AI_NetworkBehaviourType t)
        {
            switch (t)
            {
                case AI_NetworkBehaviourType.StoneBird:
                case AI_NetworkBehaviourType.StoneBird_Caravan: return "Screecher";
                case AI_NetworkBehaviourType.PufferFish: return "Poison puffer";
                case AI_NetworkBehaviourType.Boar: return "Warthog";
                case AI_NetworkBehaviourType.Rat:
                case AI_NetworkBehaviourType.Rat_Tangaroa: return "Lurker";
                case AI_NetworkBehaviourType.MamaBear: return "Mama bear";
                case AI_NetworkBehaviourType.BugSwarm_Bee: return "Bee swarm";
                case AI_NetworkBehaviourType.ButlerBot: return "Butler bot";
                case AI_NetworkBehaviourType.Boss_Varuna: return "Rhino shark";
                case AI_NetworkBehaviourType.AnglerFish: return "Angler fish";
                case AI_NetworkBehaviourType.PolarBear: return "Polar bear";
                case AI_NetworkBehaviourType.HyenaBoss: return "Alpha hyena";
                case AI_NetworkBehaviourType.BirdPack: return "Birds";
                default: return t.ToString().Replace("NPC_", "");
            }
        }

        static void FindAnimals()
        {
            Animals.Clear();
            foreach (var n in ticks())
            {
                if (n == null) continue;
                if (n is AI_NetworkBehaviour || n is Seagull)
                {
                    if (!animalOf.TryGetValue(n, out var a) || a.T == null)
                    {
                        var b = n as AI_NetworkBehaviour;
                        a = new Animal { B = b, Bird = n as Seagull, T = n.transform, Name = b != null ? NameOf(b.behaviourType) : "Seagull", Side = b != null ? SideOf(b.behaviourType) : 2 };
                        a.E = b != null ? b.networkEntity : a.Bird.entityComponent;
                        a.Hp = 1;
                        animalOf[n] = a;
                    }
                    if (a.Main == null || !a.Main.gameObject.activeInHierarchy)
                    {
                        a.R = n.GetComponentsInChildren<Renderer>();
                        float best = 0; a.Main = null;
                        foreach (var r in a.R)
                        {
                            if (!(r is SkinnedMeshRenderer) && !(r is MeshRenderer)) continue;
                            float v = r.bounds.size.sqrMagnitude + (r is SkinnedMeshRenderer ? 1000 : 0);
                            if (v > best) { best = v; a.Main = r; }
                        }
                    }
                    if (n.gameObject.activeInHierarchy) Animals.Add(a);
                }
            }
            Mates.Clear();
            foreach (var p in Net.remoteUsers.Values) if (p != null && p != Me && p.currentModel != null) Mates.Add(p);
            if (animalOf.Count > 500) animalOf.Clear();
        }

        static void FindPieces()
        {
            Pieces.Clear();
            if (pieceOf.Count > 20000) pieceOf.Clear();
            foreach (var b in BlockCreator.GetPlacedBlocks())
            {
                if (b == null) continue;
                if (!pieceOf.TryGetValue(b, out var p))
                {
                    p = new Piece { B = b, Stand = b as Block_CookingStand };
                    if (!(b is Block_Foundation))
                    {
                        p.Net = b.GetComponentInChildren<ItemNet>(true);
                        p.Hive = b.GetComponentInChildren<BeeHive>(true);
                        p.Tanks = b.GetComponentsInChildren<Tank>(true);
                        if (p.Tanks.Length == 0) p.Tanks = null;
                    }
                    pieceOf[b] = p;
                }
                Pieces.Add(p);
            }
            if (Items.Length == 0) Items = ItemManager.GetAllItems().ToArray();
        }

        public static bool W2S(Vector3 p, out Vector2 s)
        {
            Vector3 v = Cam.WorldToScreenPoint(p);
            // The game can render the camera at another size than the window, so go through the viewport.
            s = new Vector2(v.x / Cam.pixelWidth * Screen.width, Screen.height - v.y / Cam.pixelHeight * Screen.height);
            return v.z > 0.05f;
        }

        public static void Send(Message m) => Net.RPC(m, Target.Other, Steamworks.EP2PSend.k_EP2PSendReliable, NetworkChannel.Channel_Game);

        public static Slot Held => Bag.GetSelectedHotbarSlot();
        public static bool Room(Item_Base i) => Bag.FindSuitableSlot(i) != null;

        public static bool Room(PickupItem p)
        {
            if (p.itemInstance != null && p.itemInstance.Valid) return Room(p.itemInstance.baseItem);
            if (p.dropper != null) return Bag.FindSuitableSlot() != null;
            if (p.yieldHandler != null && p.yieldHandler.Yield != null) foreach (var y in p.yieldHandler.Yield) if (y?.item != null && !Room(y.item)) return false;
            return true;
        }

        public static void Warp(Vector3 p)
        {
            var c = Me.PersonController;
            c.controller.enabled = false;
            Me.transform.position = p;
            c.controller.enabled = true;
            c.externalVelocity = Vector3.zero;
            c.ResetFallDuration();
        }
    }
}
