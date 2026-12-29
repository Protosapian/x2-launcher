using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Microsoft.Xna.Framework.Input;
using ReLogic.OS;
using Terraria;
using Terraria.GameInput;
using Terraria.ModLoader;
using Terraria.UI;

namespace TerraSense
{
    public class TerraSense : Mod
    {
        static readonly HashSet<string> seen = new HashSet<string>();
        static TerraSense me;

        public override void Load()
        {
            me = this;
            Draw.Load(GetFileBytes("font.bin"));
            Opts.Dir = Path.Combine(Main.SavePath, "TerraSense");
            Directory.CreateDirectory(Opts.Dir);
            S.Log = Hud.Log;
            S.Do = s => Try(s, () => Acts.Do(s));
            S.Copy = s => Platform.Get<IClipboard>().Value = s;
            S.Paste = () => Platform.Get<IClipboard>().Value;
            In.Type = s =>
            {
                PlayerInput.WritingText = true;
                Main.instance.HandleIME();
                s = Main.GetInputText(s);
                if (Main.inputTextEnter || Main.inputTextEscape) Menu.Unfocus();
                return s;
            };
            Hooks.Load();
            Opts.LoadFile("default");
            S.Refresh();
        }

        public override void PostSetupContent() => Acts.Lists();

        public override void Unload()
        {
            me = null;
            if (!Rules.Server) Main.QueueMainThreadAction(Draw.Free);
        }

        // One broken feature must not take the game down with it, so each reports once and the rest carry on.
        public static void Try(string what, Action a)
        {
            try { a(); }
            catch (Exception e) when (e is not OutOfMemoryException)
            {
                if (seen.Add(what + e.GetType().Name + e.TargetSite?.Name)) me?.Logger.Error(what, e);
            }
        }
    }

    public static class Rules
    {
        static readonly FieldInfo server = typeof(Main).GetField("tServer", BindingFlags.NonPublic | BindingFlags.Static);

        public static bool Server = Main.dedServ;
        public static bool Solo => Main.netMode == 0;
        public static bool Hosting => Main.netMode == 1 && server?.GetValue(null) != null;
        public static bool On { get; private set; }

        // Off on other people's servers, and off while fighting friends, so nobody else's game gets spoiled.
        public static void Tick() => On = !Main.gameMenu && (Solo || Hosting && !Main.LocalPlayer.hostile);
    }

    public class Sys : ModSystem
    {
        static readonly System.Diagnostics.Stopwatch clock = System.Diagnostics.Stopwatch.StartNew();

        public override void PostUpdateInput()
        {
            if (Rules.Server) return;
            Rules.Tick();
            bool busy = Main.gameMenu || Main.drawingPlayerChat || Main.editSign || Main.editChest || Main.blockInput || !Main.instance.IsActive || Menu.Typing || PlayerInput.WritingText;
            In.Poll(Keyboard.GetState(), PlayerInput.MouseInfo, new V2(PlayerInput.MouseX, PlayerInput.MouseY), busy, Menu.WantKey);
            if (Main.gameMenu) { Menu.Open = false; return; }
            if (Menu.Typing) PlayerInput.WritingText = true;
            Menu.Run();
            foreach (var b in Opts.Binds) b.B.Tick();
            if (Menu.Hovered)
            {
                Main.mouseLeft = Main.mouseRight = Main.mouseMiddle = false;
                PlayerInput.Triggers.Current.MouseLeft = PlayerInput.Triggers.Current.MouseRight = false;
                PlayerInput.ScrollWheelDelta = PlayerInput.ScrollWheelDeltaForUI = 0;
                PlayerInput.LockVanillaMouseScroll("TerraSense/Menu");
                Main.LocalPlayer.mouseInterface = true;
            }
            TerraSense.Try("tick", Acts.Tick);
        }

        public override void ModifyInterfaceLayers(List<GameInterfaceLayer> layers)
        {
            layers.Insert(0, new LegacyGameInterfaceLayer("TerraSense: World", () => { Paint(false); return true; }, InterfaceScaleType.None));
            int at = layers.FindIndex(l => l.Name == "Vanilla: Mouse Text");
            layers.Insert(at < 0 ? layers.Count : at, new LegacyGameInterfaceLayer("TerraSense: Menu", () => { Paint(true); return true; }, InterfaceScaleType.None));
        }

        static void Info()
        {
            var p = Main.LocalPlayer;
            void Add(string k, string v) => Hud.Info.Add(new KeyValuePair<string, string>(k, v));
            Hud.Info.Clear();
            double hour = (Main.time / 3600 + (Main.dayTime ? 4.5 : 19.5)) % 24;
            int feet = (int)((p.Bottom.Y / 16 - Main.worldSurface) * 2), near = 0;
            foreach (var n in Main.ActiveNPCs) if (n.CanBeChasedBy() && n.Distance(p.Center) < 1600) near++;
            Add("Time", (int)hour + ":" + ((int)(hour * 60) % 60).ToString("00"));
            Add("Position", (int)(p.Center.X / 16) + ", " + (int)(p.Center.Y / 16));
            Add("Depth", feet > 0 ? feet + " ft down" : -feet + " ft up");
            Add("Speed", (int)(p.velocity.Length() * 225 / 44) + " mph");
            Add("Enemies near", near.ToString());
            Add("Defense", p.statDefense.ToString());
            Add("Damage a second", p.getDPS().ToString());
        }

        static void Paint(bool top)
        {
            var g = Main.instance.GraphicsDevice;
            Hud.Now = (float)(clock.Elapsed.TotalSeconds);
            Hud.Host = Rules.On;
            Main.spriteBatch.End();
            Draw.Begin(g);
            if (!top)
            {
                Hud.Fps = Main.frameRate;
                if (Rules.On) { TerraSense.Try("effects", Fx.Render); TerraSense.Try("esp", Esp.Render); }
            }
            else
            {
                if (S.Stats.V && Rules.On) TerraSense.Try("info", Info);
                Menu.Screen = new V2(g.Viewport.Width, g.Viewport.Height);
                TerraSense.Try("hud", () => Hud.Screen(g.Viewport.Width, g.Viewport.Height));
                // Text is drawn after shapes, so the menu needs its own batch to cover what is under it.
                TerraSense.Try("draw", () => Draw.End(g));
                Draw.Begin(g);
                TerraSense.Try("menu", Menu.Render);
                if (Menu.Hovered) Main.LocalPlayer.mouseInterface = true;
                In.EndFrame();
            }
            TerraSense.Try("draw", () => Draw.End(g));
            Main.spriteBatch.Begin(SpriteSortMode.Deferred, null, null, null, null, null, Matrix.Identity);
        }

        public override void PostUpdatePlayers() { if (Rules.On) Me.AimOver(); }
        public override void PreUpdateProjectiles() { if (Rules.On && S.AimHeld.V) Me.AimStart(); }
        public override void PostUpdateProjectiles() => Me.AimStop();
        public override void PostUpdateEverything() { if (Rules.On) TerraSense.Try("world", () => { Esp.Scan(); Acts.World(); Fx.Tick(); }); }
        public override void OnWorldUnload() { Esp.Clear(); Fx.Clear(); Acts.Clear(); }

        public override void ModifyTimeRate(ref double timeRate, ref double tileUpdateRate, ref double eventUpdateRate)
        {
            if (!Rules.On || !Rules.Solo) return;
            if (S.TimeStop.On) timeRate = 0; else if (S.TimeFast.On) timeRate *= S.TimeV.V;
            if (S.Grow.On) tileUpdateRate *= S.GrowV.V;
        }

        public override void ModifySunLightColor(ref Color tileColor, ref Color backgroundColor)
        {
            if (!Rules.On) return;
            Color Tint(Color c, Cf t) => Color.Lerp(c, new Color(c.R / 255f * t.r, c.G / 255f * t.g, c.B / 255f * t.b), t.a);
            if (S.Tinted.V) { tileColor = Tint(tileColor, S.TintC.C); backgroundColor = Tint(backgroundColor, S.TintC.C); }
            if (S.Sky.V) { var k = S.SkyC.C; backgroundColor = Color.Lerp(backgroundColor, new Color(k.r, k.g, k.b), k.a); }
        }

        public override void PostDrawFullscreenMap(ref string mouseText)
        {
            if (Rules.On && S.MapTp.V)
            {
                if (mouseText == "") mouseText = "Right click to teleport";
                if (In.RClick)
                {
                    var tile = Main.mapFullscreenPos + (new Vector2(PlayerInput.MouseX, PlayerInput.MouseY) - new Vector2(PlayerInput.RealScreenWidth, PlayerInput.RealScreenHeight) / 2) / Main.mapFullscreenScale;
                    Acts.Tp(tile * 16);
                    Main.mapFullscreen = false;
                }
            }
            In.EndFrame();
        }
    }
}
