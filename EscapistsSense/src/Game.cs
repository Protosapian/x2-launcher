using System.Collections.Generic;
using UnityEngine;

namespace EscapistsSense
{
    public static class Game
    {
        public static bool Ready, InLevel;
        static bool guest;
        public static Player Me;
        public static Camera Cam;
        public static string Why = "Open a prison first";

        // Host migration can hand someone else's prison to us halfway, so having been a guest counts until the level is left.
        public static bool Tick()
        {
            InLevel = GlobalStart.GetInstance() && GlobalStart.GetInstance().GetMode() == GlobalStart.GLOBALSTART_MODE.IN_LEVEL;
            if (!InLevel) { guest = false; Why = "Open a prison first"; return Ready = false; }
            guest |= !T17NetManager.IsMasterClient;
            var config = ConfigManager.GetInstance();
            bool versus = !config || config.gameType == PrisonConfig.ConfigType.Versus;
            var gamer = Gamer.GetPrimaryGamer();
            Me = gamer?.m_PlayerObject;
            Cam = Me && CameraManager.GetInstance() ? CameraManager.GetInstance().GetCamera(Me.m_PlayerCameraManagerBindingID) : null;
            Why = versus ? "Off in versus" : guest ? "Off in other people's games" : "Still loading";
            return Ready = !versus && !guest && Me && Me.CurrentFloor != null && Cam && RoutineManager.GetInstance() && FloorManager.GetInstance() && ItemManager.GetInstance();
        }

        public static bool Mine(Character c) => Ready && c is Player p && p.m_Gamer != null && p.m_Gamer.IsLocal();

        public static bool Law(Character c) => c.m_CharacterRole == CharacterRole.Guard || c.m_CharacterRole == CharacterRole.Dog || c.m_CharacterRole == CharacterRole.Warden;

        public static int Kind(Character c) => c is Player ? 4 : c.m_CharacterRole == CharacterRole.Guard || c.m_CharacterRole == CharacterRole.Warden ? 0 : c.m_CharacterRole == CharacterRole.Dog ? 1 : c.m_CharacterRole == CharacterRole.Inmate ? 2 : 3;

        public static string Name(Character c) => c.m_CharacterCustomisation && !string.IsNullOrEmpty(c.m_CharacterCustomisation.m_DisplayName) ? c.m_CharacterCustomisation.m_DisplayName : c.m_CharacterRole.ToString();

        public static bool Screen(Vector3 w, out Vector2 s)
        {
            Vector3 p = Cam.WorldToScreenPoint(w);
            s = new Vector2(p.x, UnityEngine.Screen.height - p.y);
            return p.z > 0;
        }

        public static KeyFunctionality.KeyColour KeyOf(Item i)
        {
            var k = i && i.m_ItemData ? i.HasFunctionality(BaseItemFunctionality.Functionality.Key) as KeyFunctionality : null;
            return k ? k.m_KeyColour : KeyFunctionality.KeyColour.None;
        }

        static readonly List<Item> bag = new List<Item>();
        public static List<Item> Carried(Character c)
        {
            bag.Clear();
            if (c.m_ItemContainer)
            {
                for (int i = 0; i < c.m_ItemContainer.GetItemCount(); i++) bag.Add(c.m_ItemContainer.GetItem(i));
                for (int i = 0; i < c.m_ItemContainer.GetHiddenItemCount(); i++) bag.Add(c.m_ItemContainer.GetHiddenItem(i));
            }
            bag.Add(c.GetEquippedItem());
            bag.RemoveAll(i => !i || !i.m_ItemData);
            return bag;
        }
    }
}
