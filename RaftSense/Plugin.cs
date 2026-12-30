using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using BepInEx;
using HarmonyLib;
using UnityEngine;

namespace RaftSense
{
    [BepInPlugin("raftsense", "RaftSense", "1.1.0")]
    public class Plugin : BaseUnityPlugin
    {
        bool open, due;
        CursorLockMode oldLock;
        bool oldCursor;
        readonly HashSet<string> seen = new HashSet<string>();

        void Start()
        {
            DontDestroyOnLoad(gameObject);
            gameObject.hideFlags = HideFlags.HideAndDontSave;
            Opts.Dir = Path.Combine(Paths.ConfigPath, "RaftSense");
            Directory.CreateDirectory(Opts.Dir);
            S.Log = s => Hud.Log(s);
            S.Do = s => Try(s, () => Cheats.Do(s));
            Opts.LoadFile("default");
            S.Refresh();
            Draw.Init();
            Fx.Init(gameObject);
            Try("bases", Builder.Init);
            Hands.Init();
            Hands.Note = m => Logger.LogInfo(m);

            var h = new Harmony("raftsense");
            int good = 0;
            foreach (var t in typeof(Plugin).Assembly.GetTypes().Where(t => t.GetCustomAttributes(typeof(HarmonyPatch), false).Length > 0))
                try { h.CreateClassProcessor(t).Patch(); good++; }
                catch (Exception e) { Logger.LogError(t.Name + " did not hook: " + e.Message); }
            Logger.LogInfo($"Ready, {good} hooks. Insert opens the menu.");
            Camera.onPreCull += PreCull;
            Camera.onPostRender += PostRender;
            Canvas.willRenderCanvases += Overlay;
            Hud.Now = Time.unscaledTime;
            Hud.Log("RaftSense loaded, press " + Menu.KeyText(S.MenuKey.B.Key) + " for the menu");
        }

        bool Try(string what, Action a)
        {
            try { a(); return true; }
            catch (Exception e) when (seen.Add(what + e.GetType().Name + e.TargetSite?.Name)) { Logger.LogError(what + ": " + e); return false; }
            catch (Exception) { return false; }
        }

        void Update()
        {
            Hud.Now = Time.unscaledTime;
            Hud.Fps = Mathf.Lerp(Hud.Fps, 1 / Mathf.Max(Time.unscaledDeltaTime, 1e-4f), 0.05f);
            In.Poll(Menu.WantKey);
            Menu.Run();
            if (!Menu.Typing && !ChatTextFieldController.IsChatWindowSelected) foreach (var b in Opts.Binds) b.B.Tick();
            if (Menu.Open != open)
            {
                open = Menu.Open;
                if (open) { oldLock = Cursor.lockState; oldCursor = Cursor.visible; }
                else { Cursor.lockState = oldLock; Cursor.visible = oldCursor; }
            }

            bool was = Game.Ready;
            Try("game", Game.Tick);
            if (was && !Game.Ready) { Fx.Reset(); Hands.Reset(); Auto.Reset(); Builder.Reset(); Cheats.Reset(); View.Reset(); Hud.Info.Clear(); }
            Try("base list", Builder.Pick);
            if (!Game.Ready) return;
            Try("cheats", Cheats.Tick);
            Try("builder", Builder.Tick);
            Try("automation", Auto.Tick);
            Try("effects", Fx.Tick);
            Try("info", Cheats.Info);
        }

        void FixedUpdate() { if (Game.Ready) Try("raft", Cheats.Fixed); }

        void LateUpdate()
        {
            due = true;
            if (open) { Cursor.lockState = CursorLockMode.None; Cursor.visible = true; }
            if (!Game.Ready) return;
            Try("view", View.Tick);
            Try("hands", Hands.Draw);
        }

        void PreCull(Camera c)
        {
            if (!Game.Ready || Game.Me == null || c != Game.Me.Camera && c != Game.Me.HandCamera) return;
            Try("world", () => World.Set(c));
            if (c != Game.Me.Camera) return;
            Game.Cam = c;
            Try("3D effects", () => Fx.Build(c));
        }

        void PostRender(Camera c) => World.Undo();

        // Runs after every LateUpdate, so the camera has already reached its final spot for this frame.
        void Overlay()
        {
            if (!due) return;
            due = false;
            bool world = Game.Ready && Game.Cam != null && CanvasHelper.ActiveMenu != MenuType.PauseMenu;
            Draw.Begin();
            if (world) Try("esp", Esp.Render);
            Try("hud", () => { Hud.Screen(Screen.width, Screen.height); if (world) Hud.InfoPanel(Screen.width); });
            Try("overlay", Draw.End);
            if (world) Try("icons", Esp.Icons);
            Draw.Begin();
            Try("menu", Menu.Render);
            Try("menu overlay", Draw.End);
            Draw.Frame();
            In.EndFrame();
        }

        void OnDestroy()
        {
            Camera.onPreCull -= PreCull;
            Camera.onPostRender -= PostRender;
            Canvas.willRenderCanvases -= Overlay;
            World.Undo();
        }
    }
}
