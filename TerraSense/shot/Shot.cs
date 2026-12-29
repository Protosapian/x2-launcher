using System; using System.Collections.Generic; using System.IO; using System.Linq;
using Microsoft.Xna.Framework; using Microsoft.Xna.Framework.Graphics; using Microsoft.Xna.Framework.Input;
using TerraSense;
class Shot : Game
{
    readonly GraphicsDeviceManager gm; readonly string dir; int w, h;
    Shot(string d) { dir = d; gm = new GraphicsDeviceManager(this) { PreferredBackBufferWidth = 1920, PreferredBackBufferHeight = 1080, PreferredDepthStencilFormat = DepthFormat.None }; }
    static void Main(string[] a) { using var g = new Shot(a[0]); g.Run(); }
    static void On(params Check[] c) { foreach (var x in c) { x.V = true; if (x.B != null) x.B.Active = true; } }
    Texture2D icon;
    void Save(string name, int W, int H, Action a)
    {
        using var rt = new RenderTarget2D(GraphicsDevice, W, H);
        GraphicsDevice.SetRenderTarget(rt); GraphicsDevice.Clear(new Color(38, 52, 74));
        TerraSense.Menu.Screen = new V2(W, H); TerraSense.Draw.Begin(GraphicsDevice);
        if (H < 1000) { TerraSense.Draw.GradV(0, 0, W, H, new C32(30, 34, 46, 255), new C32(12, 13, 18, 255)); }
        else for (int i = 0; i < 24; i++) TerraSense.Draw.GradV(i * 80, 700 + (i * 37 % 5) * 12, 80, 400, new C32(60, 96, 60, 255), new C32(48, 36, 28, 255));
        a(); TerraSense.Draw.End(GraphicsDevice);
        GraphicsDevice.SetRenderTarget(null);
        using var f = File.Create(dir + "/" + name + ".png"); rt.SaveAsPng(f, W, H);
    }
    void Mouse(float x, float y, bool down = false) => In.Poll(new KeyboardState(), new MouseState((int)x, (int)y, 0, down ? ButtonState.Pressed : ButtonState.Released, ButtonState.Released, ButtonState.Released, ButtonState.Released, ButtonState.Released), new V2(x, y), false, false);
    void Esp()
    {
        void E(float x, float y, float w, float h, string n, Cf c, float hp, string far, string flag = null) { TerraSense.Draw.Disc(x + w / 2, y + h / 2, w / 2, h / 2, new C32(90, 110, 90, 255), new C32(60, 80, 60, 255)); var e = new EspInfo { X = x, Y = y, W = w, H = h, Name = n, C = c, Hp = hp, Far = far }; if (flag != null) e.Flag(flag, new C32(255, 200, 60, 255)); Hud.Player(e); }
        E(1100, 640, 40, 56, "Zombie", S.EEnemyC.C, 0.6f, "18"); E(1300, 260, 150, 110, "Eye of Cthulhu", S.EBossC.C, 0.85f, "31", "BOSS"); E(1560, 660, 46, 34, "Blue Slime", S.EEnemyC.C, 1, "40"); Hud.Arrow(960, 540, 0.6f, 220, S.EEnemyC.C);
    }
    void Menu(string name, int tab, int W = 1920, int H = 1080, float mx = 0, float my = 0) => Save(name, W, H, () => { Mouse(mx, my); TerraSense.Menu.Open = true; TerraSense.Menu.TabIx = tab; if (H < 1000) TerraSense.Menu.Pos = new V2(190, 18); Hud.Now = 3; if (H > 1000) { Hud.Screen(W, H); Esp(); TerraSense.Draw.End(GraphicsDevice); TerraSense.Draw.Begin(GraphicsDevice); } TerraSense.Menu.Render(); In.EndFrame(); });
    protected override void Draw(GameTime t)
    {
        TerraSense.Draw.Load(File.ReadAllBytes(Environment.GetEnvironmentVariable("FONT")));
        icon = new Texture2D(GraphicsDevice, 16, 16); icon.SetData(Enumerable.Range(0, 256).Select(i => { int x = i % 16 - 8, y = i / 16 - 8; return x * x + y * y < 50 ? new Color(200 - y * 6, 200 + x * 6, 220) : Color.Transparent; }).ToArray());
        S.ItemRows.AddRange(Enumerable.Range(1, 500)); S.MobRows.AddRange(Enumerable.Range(1, 300)); S.BuffRows.AddRange(Enumerable.Range(1, 200));
        foreach (var g in new[] { S.ItemG, S.MobG, S.BuffG }) { g.Icon = _ => (icon, icon.Bounds); g.Tip = i => new[] { "Zenith", "190 damage", "Click for one, right click for a full stack" }; }
        On(S.Aim, S.AimAuto, S.Homing, S.Dmg, S.Crit, S.Rapid, S.Ammo, S.Mana, S.Esp, S.World, S.God, S.Fly, S.Stats);
        Hud.Host = true; Hud.Fps = 60; Hud.Info.Add(new("Time", "19:30")); Hud.Info.Add(new("Position", "2097, 227")); Hud.Info.Add(new("Depth", "216 ft up"));
        Hud.Now = 2; Hud.Log("Gave you Zenith"); Hud.Log("Blood moon started");
        for (int i = 0; i < 8; i++) Menu("tab" + i, i, 1920, 1080, i == 4 ? 330 : 0, i == 4 ? 330 : 0);
        Menu("launcher", 0, 1080, 456);
        Exit();
    }
}
