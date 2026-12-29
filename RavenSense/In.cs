using System.Collections.Generic;
using UnityEngine;

namespace RavenSense
{
    public static class In
    {
        public static Vector2 Mouse;
        public static bool Down, Click, RClick;
        public static float Wheel;
        public static string Typed = "";
        public static KeyCode Pressed;
        public static HashSet<KeyCode> Sim;

#if PREVIEW
        public static bool Key(KeyCode k) => Sim != null && Sim.Contains(k);
        public static bool KeyDown(KeyCode k) => false;
#else
        static readonly KeyCode[] keys = (KeyCode[])System.Enum.GetValues(typeof(KeyCode));
        public static bool Key(KeyCode k) => Input.GetKey(k);
        public static bool KeyDown(KeyCode k) => Input.GetKeyDown(k);

        public static void Poll(bool wantKey)
        {
            Vector3 m = Input.mousePosition;
            Mouse = new Vector2(m.x, Screen.height - m.y);
            Down = Input.GetMouseButton(0);
            Click |= Input.GetMouseButtonDown(0);
            RClick |= Input.GetMouseButtonDown(1);
            Wheel += Input.mouseScrollDelta.y;
            Typed += Input.inputString;
            if (!wantKey || !Input.anyKeyDown) return;
            foreach (var k in keys)
                if (k < KeyCode.JoystickButton0 && Input.GetKeyDown(k)) { Pressed = k; break; }
        }
#endif

        public static void EndFrame() { Click = RClick = false; Wheel = 0; Typed = ""; Pressed = KeyCode.None; }
    }
}
