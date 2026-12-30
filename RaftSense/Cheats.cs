using System.Collections.Generic;
using System.Linq;
using HarmonyLib;
using UnityEngine;
using UnityEngine.AzureSky;

namespace RaftSense
{
    public static class Cheats
    {
        static PersonController pc;
        static float walk, run, swim, jump, grav;
        static Raft raft;
        static float maxSpeed, maxVel, drift;
        static bool held, reached, unlocked;
        static float auraT, weatherT;
        static BoxCollider plank;
        static Item_Base[] shown = new Item_Base[0];
        static string search; static int known = -1;
        static readonly AccessTools.FieldRef<ObjectSpawner_RaftDirection, float> timer = AccessTools.FieldRefAccess<ObjectSpawner_RaftDirection, float>("spawnTimer");

        public static bool Flying => Game.Ready && Game.Full && Game.Alive && S.Fly.On;

        public static void Tick()
        {
            Move();
            if (!Game.Full) { if (held) held = false; return; }
            var st = Game.Me.Stats;
            if (S.NoHunger.V) st.stat_hunger.Normal.SetToMaxValue();
            if (S.NoThirst.V) st.stat_thirst.Normal.SetToMaxValue();
            if (S.Oxy.V) st.stat_oxygen.SetToMaxValue();
            if (S.NoFall.V || S.God.On) pc.ResetFallDuration();
            if (S.AllCraft.V != unlocked) Cheat.UnlockAllCrafting = unlocked = S.AllCraft.V;

            if (S.Reach.V) { Player.UseDistance = S.ReachV.V; reached = true; }
            else if (reached) { reached = false; Player.UseDistance = Game.Third ? Player.UseDistanceThirdperson : Player.UseDistanceDefault; }

            if (raft != Game.Raft) { raft = Game.Raft; maxSpeed = raft.maxSpeed; maxVel = raft.maxVelocity; drift = raft.waterDriftSpeed; }
            float k = S.RSpeed.On ? S.RSpeedV.V / 100 : 1;
            raft.maxSpeed = maxSpeed * k; raft.waterDriftSpeed = drift * k;
            raft.maxVelocity = Mathf.Max(maxVel * Mathf.Max(k, 1), S.Steer.On ? S.SteerV.V : 0);
            if (S.Anchor.On != held) { held = S.Anchor.On; if (held) raft.AddAnchor(false); else raft.RemoveAnchor(1); }

            if (S.More.V && ComponentManager<ObjectSpawnerManager>.Value is ObjectSpawnerManager m)
                foreach (var s in new[] { m.itemSpawner, m.plankSpawner }) if (s != null && s.enabled) timer(s) += Time.deltaTime * (S.MoreV.V - 1);
            if (S.Fuel.V) foreach (var e in RaftVelocityManager.Motors) if (e != null && e.FuelTank != null && e.FuelTank.CurrentTankAmount < e.FuelTank.maxCapacity * 0.9f) e.FuelTank.ModifyTankRPC(e.FuelTank.maxCapacity, null);
            if (S.HourF.V) ComponentManager<AzureSkyController>.Value.timeOfDay.GotoTime(S.Hour.V);
            if (S.WeaF.V && Time.time > weatherT)
            {
                weatherT = Time.time + 5;
                var w = ComponentManager<WeatherManager>.Value;
                if (w.GetCurrentWeatherType() != (UniqueWeatherType)S.WeaT.V) w.SetWeather((UniqueWeatherType)S.WeaT.V, true);
            }
            if (S.Killa.On && Time.time > auraT)
            {
                auraT = Time.time + 0.35f;
                var a = Game.Animals.Where(x => x.Side < 2 && !x.Dead && !x.E.IsInvurnerable && (x.Mid - Game.Pos).sqrMagnitude < S.KillaR.V * S.KillaR.V).OrderBy(x => (x.Mid - Game.Pos).sqrMagnitude).FirstOrDefault();
                if (a != null) Hit(a, S.KillaD.V);
            }
            if (Menu.Open && (search != S.Find.V || known != Game.Items.Length)) Search();
        }

        static void Hit(Animal a, float d) => Game.Net.hostNetwork.DamageEntity(a.E, a.T, d, a.Mid, Vector3.up, EntityType.Player);

        static void Move()
        {
            var c = Game.Me.PersonController;
            if (c != pc) { pc = c; walk = c.normalSpeed; run = c.sprintSpeed; swim = c.swimSpeed; jump = c.jumpSpeed; grav = c.gravity; }
            bool on = Game.Full;
            float v = on && S.Speed.On ? S.SpeedV.V / 100 : 1;
            c.normalSpeed = walk * v; c.sprintSpeed = run * v;
            c.swimSpeed = swim * (on && S.Swim.On ? S.SwimV.V / 100 : 1);
            c.jumpSpeed = jump * (on && S.Jump.On ? S.JumpV.V / 100 : 1);
            c.gravity = grav * (on && S.Grav.On ? S.GravV.V / 100 : 1);
            bool free = on && Game.Alive && !Menu.Open && c.IsMovementFree && !ChatTextFieldController.IsChatWindowSelected;
            if (free && S.InfJump.On && !Flying && c.controllerType == ControllerType.Ground && !c.controller.isGrounded && Input.GetKeyDown(KeyCode.Space)) { c.externalVelocity.y = c.jumpSpeed; c.ResetFallDuration(); }
            Plank(on && Game.Alive && S.Walk.On && !Flying);
            if (!free) return;
            if (S.TpAim.V && In.KeyDown(S.TpAim.B.Key))
            {
                var t = Game.Me.Camera.transform;
                Game.Warp(Physics.Raycast(t.position + t.forward, t.forward, out var h, 500, LayerMasks.MASK_GroundMask, QueryTriggerInteraction.Ignore) ? h.point + h.normal * 0.6f + Vector3.up * 0.9f : t.position + t.forward * 30);
            }
            if (S.TpRaft.V && In.KeyDown(S.TpRaft.B.Key)) Do("raft");
        }

        static void Plank(bool on)
        {
            if (on)
            {
                Vector3 f = Game.Feet; float y = Game.WaterY(f);
                on = f.y > y - 0.5f && f.y < y + 6 && !pc.HasRaftAsParent && pc.controllerType == ControllerType.Ground;
                if (on)
                {
                    if (plank == null)
                    {
                        plank = new GameObject("RaftSense water").AddComponent<BoxCollider>();
                        plank.size = new Vector3(4, 0.2f, 4);
                        int mask = LayerMasks.MASK_GroundMask_NonRaft & LayerMasks.MASK_GroundMask;
                        for (int i = 0; i < 32; i++) if ((mask & 1 << i) != 0) { plank.gameObject.layer = i; break; }
                    }
                    plank.transform.position = new Vector3(f.x, y + 0.02f, f.z);
                }
            }
            if (plank != null && plank.enabled != on) plank.enabled = on;
        }

        // Runs in place of the game's own movement while flying.
        public static void Fly(PersonController c)
        {
            var t = Game.Me.Camera.transform;
            Vector3 d = Vector3.zero;
            if (!Menu.Open && c.IsMovementFree && !ChatTextFieldController.IsChatWindowSelected)
            {
                d = t.forward * MyInput.GetAxis("Walk") + t.right * MyInput.GetAxis("Strafe");
                if (Input.GetKey(KeyCode.Space)) d += Vector3.up;
                if (Input.GetKey(KeyCode.LeftControl)) d += Vector3.down;
            }
            d = Vector3.ClampMagnitude(d, 1) * (S.FlyV.V * (Input.GetKey(KeyCode.LeftShift) ? 3 : 1) * Time.deltaTime);
            c.externalVelocity = Vector3.zero;
            c.ResetFallDuration();
            c.controller.enabled = !S.Clip.V;
            if (S.Clip.V) c.transform.position += d; else c.controller.Move(d);
        }

        static bool flew;
        public static void AfterFly(PersonController c)
        {
            if (Flying) { flew = true; return; }
            if (!flew) return;
            flew = false;
            c.controller.enabled = true;
        }

        public static void Fixed()
        {
            if (!Game.Full || !S.Steer.On || Menu.Open) return;
            var t = Game.Me.Camera.transform;
            Vector3 f = Vector3.ProjectOnPlane(t.forward, Vector3.up).normalized, r = Vector3.Cross(Vector3.up, f), d = Vector3.zero;
            if (Input.GetKey(KeyCode.UpArrow)) d += f;
            if (Input.GetKey(KeyCode.DownArrow)) d -= f;
            if (Input.GetKey(KeyCode.RightArrow)) d += r;
            if (Input.GetKey(KeyCode.LeftArrow)) d -= r;
            if (d != Vector3.zero) Game.Raft.AddForce(d.normalized, S.SteerV.V, ForceMode.Acceleration, true);
        }

        static void Search()
        {
            search = S.Find.V; known = Game.Items.Length;
            string q = search.Trim();
            shown = Game.Items.Where(i => i != null && !string.IsNullOrEmpty(i.UniqueName) && (Label(i) + " " + i.UniqueName).IndexOf(q, System.StringComparison.OrdinalIgnoreCase) >= 0).OrderBy(Label).ToArray();
            S.ItemRows.Clear();
            foreach (var i in shown) S.ItemRows.Add(Label(i));
            S.ItemL.Sel = 0; S.ItemL.Scroll = 0;
        }

        static string Label(Item_Base i) => string.IsNullOrWhiteSpace(i.settings_Inventory.DisplayName) || i.settings_Inventory.DisplayName.Contains("Item/") ? i.UniqueName.Replace('_', ' ') : i.settings_Inventory.DisplayName;

        static bool Give(Item_Base i, int n)
        {
            if (i == null) return false;
            int size = Mathf.Max(1, i.settings_Inventory.StackSize), room = Game.Bag.allSlots.Where(s => s != null && s.active).Sum(s => s.IsEmpty ? size : s.itemInstance.UniqueIndex == i.UniqueIndex ? size - s.itemInstance.Amount : 0);
            n = Mathf.Min(n, room);
            if (n < 1) { Hud.Log("No room in your bag for " + Label(i), new Color(1, 0.5f, 0.4f)); return false; }
            Game.Bag.AddItem(i.UniqueName, n);
            Hud.Log($"Got {n} x {Label(i)}");
            return true;
        }

        static void Kit(string list)
        {
            foreach (var part in list.Split(' '))
            {
                var p = part.Split(':');
                Give(Game.Items.FirstOrDefault(i => i.UniqueName == p[0]), int.Parse(p[1]));
            }
        }

        public static void Do(string what)
        {
            if (!Game.Ready) { Hud.Log("Load into a world first"); return; }
            if (!Game.Full) { Hud.Log("Only the host can do that, this is someone else's world", new Color(1, 0.6f, 0.3f)); return; }
            var me = Game.Me;
            var sky = ComponentManager<AzureSkyController>.Value;
            switch (what)
            {
                case "build": case "undo": case "nets": case "rails": case "saveraft": case "delraft": case "paint": case "armor": case "stock": case "engines": case "aim": case "tidy": case "tier": Builder.Do(what); break;
                case "heal":
                    me.Stats.stat_health.SetToMaxValue(); me.Stats.stat_hunger.Normal.SetToMaxValue(); me.Stats.stat_thirst.Normal.SetToMaxValue(); me.Stats.stat_oxygen.SetToMaxValue();
                    break;
                case "kill":
                    foreach (var a in Game.Animals.Where(x => x.Side < 2 && !x.Dead && !x.E.IsInvurnerable).ToArray()) Hit(a, 100000);
                    break;
                case "raft": me.SetToWalkableBlockPosition(); pc.externalVelocity = Vector3.zero; pc.ResetFallDuration(); break;
                case "island":
                    var land = Game.Islands.Where(i => i != null).OrderBy(i => (i.transform.position - Game.Pos).sqrMagnitude).FirstOrDefault();
                    if (land == null) { Hud.Log("No island around right now"); break; }
                    Vector3 o = land.transform.position;
                    Game.Warp(Physics.Raycast(o + Vector3.up * 200, Vector3.down, out var h, 260, LayerMasks.MASK_GroundMask, QueryTriggerInteraction.Ignore) ? h.point + Vector3.up * 1.2f : o + Vector3.up * 20);
                    break;
                case "treasure":
                    var gem = Game.Loots.Where(l => l.K == Kind.Treasure && l.T != null).OrderBy(l => (l.T.position - Game.Pos).sqrMagnitude).FirstOrDefault();
                    if (gem == null) Hud.Log("No treasure within 500 m"); else Game.Warp(gem.T.position + Vector3.up * 1.8f);
                    break;
                case "repair": Hud.Log("Repaired " + Auto.Repair(100000) + " pieces"); break;
                case "spawnisland":
                    ComponentManager<ChunkManager>.Value.AddChunkPointCheat(S.Point, Raft.direction.normalized * S.IslD.V);
                    Hud.Log(S.IslT.Text + " is ahead of the raft");
                    break;
                case "reveal":
                    int n = 0;
                    foreach (var c in ComponentManager<TreasurePointManager>.Value.GetTreasurePointsInAreaTo(Game.Pos, 1000, true, true)) { c.SendNetworkRevealTreasure(); n++; }
                    Hud.Log("Revealed " + n + " treasures");
                    break;
                case "notes": ComponentManager<NoteBook>.Value.UnlockAllNotes(); Hud.Log("All notes unlocked"); break;
                case "chars": CharacterManager.UnlockAllCharacters(); Hud.Log("All characters unlocked"); break;
                case "time": sky.timeOfDay.GotoTime(S.Hour.V); break;
                case "weather": ComponentManager<WeatherManager>.Value.SetWeather((UniqueWeatherType)S.WeaT.V, true); break;
                case "beast": Beast(S.Beasts[S.BeastL.Sel]); break;
                case "tame":
                    int k = 0;
                    foreach (var a in Game.Animals) if (a.B is AI_NetworkBehaviour_Domestic d && !d.IsTamed && !a.Dead && (a.Mid - Game.Pos).sqrMagnitude < 625) { d.QuickTameLate(); k++; }
                    Hud.Log("Tamed " + k + " animals");
                    break;
                case "give": if (S.ItemL.Sel < shown.Length) Give(shown[S.ItemL.Sel], (int)S.Amount.V); break;
                case "fixitems":
                    foreach (var s in Game.Bag.allSlots.Concat(Game.Bag.equipSlots)) if (s != null && !s.IsEmpty && s.itemInstance.BaseItemMaxUses > 1) { s.itemInstance.SetUsesToMax(); s.RefreshComponents(); }
                    Hud.Log("Everything in your bag is like new");
                    break;
                case "stacks":
                    foreach (var s in Game.Bag.allSlots) if (s != null && !s.IsEmpty && s.itemInstance.settings_Inventory.Stackable) { s.itemInstance.Amount = s.itemInstance.settings_Inventory.StackSize; s.RefreshComponents(); }
                    break;
                case "dupe":
                    var it = Game.Bag.GetSelectedHotbarItem();
                    if (it == null || !it.Valid) Hud.Log("Hold something first"); else if (Game.Bag.FindSuitableSlot() == null) Hud.Log("Your bag is full"); else Game.Bag.AddItem(it.Clone(), false);
                    break;
                case "learn": ComponentManager<Inventory_ResearchTable>.Value.LearnAllRecipesInstantly(); Hud.Log("Learned every recipe"); break;
                case "kit1": Kit("Plank:40 Plastic:40 Thatch:40 Rope:20 Scrap:20 Nail:20 Stone:20"); break;
                case "kit2": Kit("MetalIngot:20 CopperIngot:20 TitaniumIngot:20 Glass:20 CircuitBoard:20 Bolt:20 Hinge:20 VineGoo:20 Battery:3"); break;
                case "kit3": Kit("Axe_Titanium:1 Hook_Titanium:1 Sword_Titanium:1 Machete:1 Bow:1 Arrow_Titanium:20 MetalDetector:1 Shovel:1"); break;
                case "kit4": Kit("Cooked_Shark:10 Cooked_Salmon:10 Coconut:10 Watermelon:5 PlasticBottle_Water:2 HealingSalve_Good:5"); break;
                case "kit5": Kit("OxygenBottle:1 Flipper:1 HeadLight_Advanced:1 Backpack_Advanced:1 ZiplineTool_Electric:1"); break;
            }
        }

        static void Beast(AI_NetworkBehaviourType t)
        {
            var f = Vector3.ProjectOnPlane(Game.Me.Camera.transform.forward, Vector3.up).normalized;
            bool sea = t == AI_NetworkBehaviourType.Shark || t == AI_NetworkBehaviourType.PufferFish || t == AI_NetworkBehaviourType.AnglerFish || t == AI_NetworkBehaviourType.Dolphin || t == AI_NetworkBehaviourType.Whale || t == AI_NetworkBehaviourType.Turtle || t == AI_NetworkBehaviourType.Stingray;
            Vector3 p = Game.Pos + f * (t == AI_NetworkBehaviourType.Whale ? 90 : sea ? 20 : 4);
            if (sea) p.y = Game.WaterY(p) - (t == AI_NetworkBehaviourType.Whale ? 12 : 2);
            else if (t == AI_NetworkBehaviourType.BirdPack || t == AI_NetworkBehaviourType.StoneBird || t == AI_NetworkBehaviourType.Puffin) p.y += 12;
            ComponentManager<Network_Host_Entities>.Value.CreateAINetworkBehaviour(t, p);
            Hud.Log("Spawned " + (sea ? "in the water ahead" : "in front of you"));
        }

        static float infoT;
        public static void Info()
        {
            if (Time.unscaledTime < infoT) return;
            infoT = Time.unscaledTime + 0.4f;
            Hud.Host = Game.Full;
            var i = Hud.Info; i.Clear();
            void A(string k, string v) => i.Add(new KeyValuePair<string, string>(k, v));
            var sky = ComponentManager<AzureSkyController>.Value;
            if (sky != null) { float h = sky.timeOfDay.hour; A("time", $"day {WorldManager.DayCounter}, {(int)h:00}:{(int)(h % 1 * 60):00}"); }
            A("speed", Game.Raft.IsAnchored ? "anchored" : Game.Raft.Velocity.magnitude.ToString("0.0") + " m/s");
            A("size", BlockCreator.FoundationCount + " foundations");
            int hurt = Game.Pieces.Count(p => p.B != null && p.B.NormalizedHealth < 0.99f);
            if (hurt > 0) A("damaged", hurt.ToString());
            A("loot near", Game.Loots.Count(l => l.K != Kind.Tree && l.T != null && (l.T.position - Game.Pos).sqrMagnitude < 3600).ToString());
            var shark = Game.Animals.Where(a => a.Side == 0 && !a.Dead).Select(a => (a.Mid - Game.Pos).magnitude).DefaultIfEmpty(-1).Min();
            A("shark", shark < 0 ? "none" : Mathf.RoundToInt(shark) + " m");
            if (!Game.Full) A("mode", "visuals only");
        }

        public static void Reset() { pc = null; raft = null; held = reached = flew = false; plank = null; S.Fly.B.Toggled = S.Anchor.B.Toggled = false; if (unlocked) Cheat.UnlockAllCrafting = unlocked = false; }
    }
}
