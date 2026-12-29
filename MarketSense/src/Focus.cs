using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;

namespace MarketSense
{
    // While the menu is open the game must not walk, look around or click. Its controls are switched off and the same ones back on after.
    public static class Focus
    {
        static readonly List<InputAction> off = new List<InputAction>();
        static bool on, seen;
        static CursorLockMode mode;
        static float next;

        public static void Tick()
        {
            if (Menu.Open && !on) { on = true; next = 0; mode = Cursor.lockState; seen = Cursor.visible; }
            else if (!Menu.Open && on)
            {
                on = false;
                foreach (var a in off) if (!a.enabled) a.Enable();
                off.Clear();
                Cursor.lockState = mode; Cursor.visible = seen;
            }
            if (!on) return;
            Cursor.lockState = CursorLockMode.None; Cursor.visible = true;
            if (Time.unscaledTime < next) return;
            next = Time.unscaledTime + 0.25f;
            foreach (var a in InputSystem.ListEnabledActions().ToArray()) { a.Disable(); if (!off.Contains(a)) off.Add(a); }
        }

        // A new scene builds its own controls, so the old ones are left alone.
        public static void Forget() => off.Clear();
    }
}
