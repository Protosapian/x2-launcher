using System;
using Microsoft.Xna.Framework.Input;

namespace TerraSense
{
    public static class In
    {
        // Mouse buttons share the key type so any bind can hold either.
        public const Keys M1 = (Keys)1001, M2 = (Keys)1002, M3 = (Keys)1003, M4 = (Keys)1004, M5 = (Keys)1005;

        public static V2 Mouse;
        public static bool Down, Click, RClick;
        public static float Wheel;
        public static Keys Pressed;
        public static Func<string, string> Type = s => s;

        static KeyboardState keys, oldKeys;
        static MouseState mouse, oldMouse;
        static bool blocked;

        static bool Held(KeyboardState k, MouseState m, Keys key) => key switch
        {
            M1 => m.LeftButton == ButtonState.Pressed,
            M2 => m.RightButton == ButtonState.Pressed,
            M3 => m.MiddleButton == ButtonState.Pressed,
            M4 => m.XButton1 == ButtonState.Pressed,
            M5 => m.XButton2 == ButtonState.Pressed,
            _ => k.IsKeyDown(key)
        };

        public static bool Key(Keys k) => k != Keys.None && !blocked && Held(keys, mouse, k);
        public static bool KeyDown(Keys k) => k != Keys.None && !blocked && Held(keys, mouse, k) && !Held(oldKeys, oldMouse, k);

        public static void Poll(KeyboardState k, MouseState m, V2 at, bool block, bool wantKey)
        {
            oldKeys = keys; oldMouse = mouse;
            keys = k; mouse = m; blocked = block;
            Mouse = at;
            Down = m.LeftButton == ButtonState.Pressed;
            Click |= Down && oldMouse.LeftButton != ButtonState.Pressed;
            RClick |= m.RightButton == ButtonState.Pressed && oldMouse.RightButton != ButtonState.Pressed;
            Wheel += (m.ScrollWheelValue - oldMouse.ScrollWheelValue) / 120f;
            if (!wantKey) return;
            foreach (var key in k.GetPressedKeys()) if (!oldKeys.IsKeyDown(key)) { Pressed = key; return; }
            for (var b = M1; b <= M5; b++) if (Held(k, m, b) && !Held(oldKeys, oldMouse, b)) { Pressed = b; return; }
        }

        public static void EndFrame() { Click = RClick = false; Wheel = 0; Pressed = Keys.None; }
    }
}
