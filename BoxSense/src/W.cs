using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace BoxSense
{
    public static class W
    {
        public const string GodFlag = "boxsense_god";
        public static readonly HashSet<long> Marked = new HashSet<long>();
        public static bool Ready => Config.game_loaded && World.world != null && World.world.units != null && !SmoothLoader.isLoading();
        public static MapBox M => World.world;

        static HashSet<string> paid;
        static readonly HashSet<string> free = new HashSet<string>();
        static readonly HashSet<string> told = new HashSet<string>();

        static IEnumerable<string> Gives(GodPower p)
        {
            yield return p.id;
            if (!string.IsNullOrEmpty(p.actor_asset_id)) yield return p.actor_asset_id;
            foreach (var a in p.actor_asset_ids ?? new string[0]) yield return a;
            if (!string.IsNullOrEmpty(p.drop_id)) yield return p.drop_id;
        }

        // Things the game sells as premium stay locked here for anyone who doesn't have it.
        public static bool Owned(string id)
        {
            if (Config.hasPremium) return true;
            if (paid == null)
            {
                foreach (var p in AssetManager.powers.list.Where(p => !p.requires_premium)) free.UnionWith(Gives(p));
                paid = new HashSet<string>(AssetManager.powers.list.Where(p => p.requires_premium).SelectMany(Gives).Where(x => !free.Contains(x)));
            }
            return !paid.Contains(id);
        }

        public static bool Need(string id, string what) => Allowed(Owned(id), what);
        public static bool NeedPremium(string what) => Allowed(Config.hasPremium, what);
        static bool Allowed(bool ok, string what)
        {
            if (!ok && told.Add(what)) Hud.Log(what + " needs the game's premium");
            return ok;
        }

        public static bool Boss(Actor a) => a.isKing() || a.isCityLeader();
        public static bool Is(Actor a, int group)
        {
            switch (group)
            {
                case 0: return true;
                case 1: return a.isFavorite();
                case 2: return Marked.Contains(a.getID());
                case 3: return Boss(a);
                default: return a.isKingdomCiv();
            }
        }

        public static bool Safe(Actor a) => a.data != null && a.data.hasFlag(GodFlag) || S.God.On && Is(a, S.Who.V);

        public static Vector2 Mouse => M.camera.ScreenToWorldPoint(Input.mousePosition);
        public static WorldTile At(Vector2 p) => M.GetTile(Mathf.FloorToInt(p.x), Mathf.FloorToInt(p.y));
        public static WorldTile Cursor => Menu.Mouse ? null : At(Mouse);
        public static WorldTile Middle => At(M.camera.transform.position);
        public static float Px => Screen.height / (2 * M.camera.orthographicSize);
        public static Vector2 ToScreen(Vector2 p)
        {
            Vector2 c = M.camera.transform.position; float k = Px;
            return new Vector2(Screen.width / 2f + (p.x - c.x) * k, Screen.height / 2f - (p.y - c.y) * k);
        }

        public static List<Actor> Alive() => M.units.getSimpleList().Where(a => a.isAlive()).ToList();
        public static List<Actor> Near(WorldTile t, float r) => Finder.getUnitsFromChunk(t, Mathf.CeilToInt(r / Config.CHUNK_SIZE), r).ToList();
        public static List<Building> Builds(WorldTile t, int r) => Finder.getBuildingsFromChunk(t, Mathf.CeilToInt(r / (float)Config.CHUNK_SIZE), r).ToList();

        public static IEnumerable<WorldTile> Tiles(WorldTile c, int r)
        {
            for (int x = -r; x <= r; x++)
                for (int y = -r; y <= r; y++)
                    if (x * x + y * y <= r * r && M.GetTile(c.x + x, c.y + y) is WorldTile t) yield return t;
        }

        public static Actor Closest(Vector2 p, float r)
        {
            var t = At(p);
            return t == null ? null : Near(t, r).OrderBy(a => (a.current_position - p).sqrMagnitude).FirstOrDefault();
        }

        public static string Nice(string id) => id.Replace('_', ' ');
    }
}
