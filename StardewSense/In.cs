using Microsoft.Xna.Framework.Input;
using StardewModdingAPI;
using StardewModdingAPI.Events;
using StardewValley;

namespace StardewSense
{
    public static class In
    {
        public static Vec Mouse;
        public static bool Down, Click, RClick;
        public static float Wheel;
        public static string Typed = "";
        public static SButton Pressed;
        static IInputHelper input;
        static bool wasDown, wasRight;

        public static void Init(IModHelper helper)
        {
            input = helper.Input;
            helper.Events.Input.ButtonPressed += OnPressed;
            helper.Events.Input.MouseWheelScrolled += OnWheel;
            GameRunner.instance.Window.TextInput += (s, e) => { if (Menu.Typing) Typed += e.Character; };
        }

        public static bool Key(SButton k) => input.GetState(k) is SButtonState.Pressed or SButtonState.Held;
        public static bool KeyDown(SButton k) => input.GetState(k) == SButtonState.Pressed;

        static void OnPressed(object sender, ButtonPressedEventArgs e)
        {
            bool mouse = e.Button is SButton.MouseLeft or SButton.MouseRight or SButton.MouseMiddle or SButton.MouseX1 or SButton.MouseX2;
            if (e.Button == S.MenuKey.B.Key && !Menu.WantKey) input.Suppress(e.Button);
            if (!Menu.Open) return;
            if (Menu.WantKey) Pressed = e.Button;
            else if (e.Button == SButton.Escape) Menu.Escape();
            if (mouse || Menu.WantKey || Menu.Typing || e.Button == SButton.Escape) input.Suppress(e.Button);
        }

        static void OnWheel(object sender, MouseWheelScrolledEventArgs e)
        {
            if (!Menu.Open) return;
            Wheel += e.Delta / 120f;
            input.SuppressScrollWheel();
        }

        // The game's own mouse state is suppressed while the menu is open, so this reads the real one.
        public static void Poll()
        {
            var m = Microsoft.Xna.Framework.Input.Mouse.GetState();
            var window = GameRunner.instance.Window.ClientBounds;
            var back = Game1.graphics.GraphicsDevice.PresentationParameters;
            Mouse = new Vec(m.X * (float)back.BackBufferWidth / window.Width, m.Y * (float)back.BackBufferHeight / window.Height);
            bool active = GameRunner.instance.IsActive, right = active && m.RightButton == ButtonState.Pressed;
            Down = active && m.LeftButton == ButtonState.Pressed;
            Click |= Down && !wasDown;
            RClick |= right && !wasRight;
            wasDown = Down; wasRight = right;
        }

        public static void EndFrame() { Click = RClick = false; Wheel = 0; Typed = ""; Pressed = SButton.None; }
    }
}
