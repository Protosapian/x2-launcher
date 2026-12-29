#include "engine.h"
#include "menu.h"

static const int SCREEN_W = 800, SCREEN_H = 600;
static std::string g_folder;
static Canvas g_esp;
static Picture g_menuPicture, g_espPicture;
static bool g_open, g_moving, g_shown;
static POINT g_at = { (SCREEN_W - (int)MENU_W) / 2, (SCREEN_H - (int)MENU_H) / 2 }, g_grab;
static HWND g_window;
static WNDPROC g_gameProc;
static uint32_t g_widgets;

static std::string ConfigPath()
{
    return g_folder + "lawnsense.ini";
}

static void LoadConfig()
{
    std::string ini = ConfigPath();
    auto read = [&](const char* section, const char* key, int fallback) { return (int)GetPrivateProfileIntA(section, key, fallback, ini.c_str()); };
    for (auto& t : g_toggles)
        t.on = read("on", t.id, t.on), t.key = read("keys", t.id, t.key);
    for (auto& s : g_sliders)
        s.value = std::clamp(read("sliders", s.id, s.value), s.min, s.max);
    g_menuKey = read("menu", "key", g_menuKey);
    g_panicKey = read("menu", "panic key", g_panicKey);
    g_accent = std::clamp(read("menu", "accent", 0), 0, 4);
    // Shows itself on the very first start only, so people see where it is.
    g_open = GetFileAttributesA(ini.c_str()) == INVALID_FILE_ATTRIBUTES;
    g_save = g_open;
}

static void SaveConfig()
{
    std::string ini = ConfigPath();
    auto write = [&](const char* section, const char* key, int value) { WritePrivateProfileStringA(section, key, std::to_string(value).c_str(), ini.c_str()); };
    for (auto& t : g_toggles)
        write("on", t.id, t.on), write("keys", t.id, t.key);
    for (auto& s : g_sliders)
        write("sliders", s.id, s.value);
    write("menu", "key", g_menuKey);
    write("menu", "panic key", g_panicKey);
    write("menu", "accent", g_accent);
}

static void Panic()
{
    for (int id = 0; id < TOGGLES; id++)
        if (id < ESP || id == SPEED || id == NOFOG)
            g_toggles[id].on = false;
    g_dirty = g_save = true;
    Say("Everything is off.");
}

static void KeyPressed(int key)
{
    if (g_binding)
    {
        bool clear = key == VK_ESCAPE || key == VK_BACK || key == VK_DELETE;
        // Without a menu key there would be no way to open the menu again.
        if (!clear)
            *g_binding = key;
        else if (g_binding != &g_menuKey)
            *g_binding = 0;
        g_binding = nullptr;
        g_dirty = g_save = true;
        return;
    }
    if (key == g_menuKey)
        g_open = !g_open, g_dirty = true, g_moving = false, g_mouse = {}, g_dragging = nullptr;
    if (key == g_panicKey)
        Panic();
    for (auto& t : g_toggles)
        if (t.key == key)
            t.on = !t.on, g_dirty = g_save = true;
}

// Returns true when the menu took the message, so the game never sees clicks meant for it.
static bool MenuMessage(HWND window, UINT message, WPARAM wParam, LPARAM lParam)
{
    if ((message == WM_KEYDOWN || message == WM_SYSKEYDOWN) && !(lParam & 1 << 30))
    {
        bool mine = g_binding || (int)wParam == g_menuKey || (int)wParam == g_panicKey;
        KeyPressed((int)wParam);
        return mine;
    }
    if (message < WM_MOUSEFIRST || message > WM_MOUSELAST)
        return false;
    int button = message == WM_MBUTTONDOWN ? VK_MBUTTON : message == WM_XBUTTONDOWN ? HIWORD(wParam) == XBUTTON1 ? VK_XBUTTON1 : VK_XBUTTON2 : 0;
    if (button)
        KeyPressed(button);
    if (!g_open || !g_widgets || message == WM_MOUSEWHEEL)
        return false;

    int x = (short)LOWORD(lParam), y = (short)HIWORD(lParam);
    RemapMouse(g_widgets, x, y);
    if (g_moving)
        g_at = { std::clamp<LONG>(x - g_grab.x, 40 - g_menu.width, SCREEN_W - 40), std::clamp<LONG>(y - g_grab.y, 0, SCREEN_H - 20) };
    g_mouse.x = x - g_at.x, g_mouse.y = y - g_at.y;
    bool over = Hover(0, 0, g_menu.width, g_menu.height), held = g_mouse.down;
    if (over || held)
        g_dirty = true;
    if (message == WM_LBUTTONUP && held)
    {
        ReleaseCapture();
        g_mouse.down = g_moving = false;
        g_dragging = nullptr;
    }
    if ((message == WM_LBUTTONDOWN || message == WM_LBUTTONDBLCLK) && over)
    {
        SetCapture(window);
        g_mouse.down = g_mouse.clicked = true;
        g_binding = nullptr;
        g_moving = g_mouse.y < Px(18);
        g_grab = { g_mouse.x, g_mouse.y };
    }
    return over || held;
}

static LRESULT CALLBACK WindowProc(HWND window, UINT message, WPARAM wParam, LPARAM lParam)
{
    if (window == g_window && MenuMessage(window, message, wParam, lParam))
        return 0;
    return CallWindowProcA(g_gameProc, window, message, wParam, lParam);
}

static void Bar(int x, int y, int w, float part, Color c)
{
    g_esp.Fill(x - 1, y - 1, w + 2, 5, { 1, 1, 1 });
    g_esp.Fill(x, y, w, 3, { 40, 40, 40 });
    g_esp.Fill(x, y, (int)(w * std::clamp(part, 0.f, 1.f)), 3, c);
}

static Color HealthColor(float part)
{
    part = std::clamp(part, 0.f, 1.f);
    return { (int)(255 * std::min(1.f, 2 - 2 * part)), (int)(220 * std::min(1.f, 2 * part)), 40 };
}

static void Panel(int x, int y, int w, int h)
{
    g_esp.Fill(x, y, w, h, { 12, 12, 12 });
    g_esp.Frame(x + 1, y + 1, w - 2, h - 2, { 60, 60, 60 });
    g_esp.Frame(x + 2, y + 2, w - 4, h - 4, { 40, 40, 40 });
    g_esp.Fill(x + 3, y + 3, w - 6, h - 6, BACK);
    Rainbow(g_esp, x + 4, y + 4, w - 8, 1);
}

static void DrawEsp()
{
    g_esp.Resize(SCREEN_W, SCREEN_H);
    g_esp.Clear();
    auto centered = [&](const std::string& text, int x, int y, Color c) { g_esp.Text(text, x - g_esp.TextWidth(text) / 2, y, c, FONT_TEXT, true); };

    for (auto& p : g_scene.plants)
    {
        float part = (float)p.health / p.healthMax;
        Bar(p.x + 15, p.y + 78, 50, part, HealthColor(part));
    }
    for (auto& s : g_scene.vases)
        centered(s.text, s.x + 40, s.y + 45, s.bad ? Color{ 255, 90, 90 } : Color{ 140, 255, 110 });
    for (auto& z : g_scene.zombies)
    {
        int x = (int)z.x, y = (int)z.y, w = (int)z.w, h = (int)z.h;
        Color c = z.charmed ? Color{ 200, 110, 255 } : z.type == ZOMBIE_BOSS ? Color{ 230, 60, 200 } : Color{ 255, 70, 70 };
        if (x > SCREEN_W || w < 1 || h < 1)
            continue;
        if (On(BOX))
        {
            g_esp.Frame(x - 1, y - 1, w + 2, h + 2, { 1, 1, 1 }, 3);
            g_esp.Frame(x, y, w, h, c);
        }
        int above = y - 6;
        if (On(HEALTH) && z.bodyMax > 0)
        {
            float part = (float)z.body / z.bodyMax;
            Bar(x, above, w, part, HealthColor(part));
            above -= 6;
            if (z.armor > 0 && z.armorMax > 0)
            {
                Bar(x, above, w, (float)z.armor / z.armorMax, { 90, 170, 255 });
                above -= 6;
            }
        }
        if (On(NAME))
            centered(std::string(NameOf(ZOMBIE_NAMES, z.type)) + " " + Num(z.body + z.armor), x + w / 2, above - Px(11), { 235, 235, 235 });
    }

    if (On(WATERMARK))
    {
        std::string tail = " | " + (g_scene.playing ? Num(g_scene.alive) + " zombies" : std::string("menu"));
        int a = g_esp.TextWidth("lawn", FONT_BOLD), b = g_esp.TextWidth("sense", FONT_BOLD), w = a + b + g_esp.TextWidth(tail) + 20, x = SCREEN_W - w - 8;
        Panel(x, 34, w, Px(24));
        g_esp.Text("lawn", x + 10, 34 + Px(6), { 235, 235, 235 }, FONT_BOLD);
        g_esp.Text("sense", x + 10 + a, 34 + Px(6), Accent(), FONT_BOLD);
        g_esp.Text(tail, x + 10 + a + b, 34 + Px(6), TEXT);
    }
    int line = Px(15);
    if (On(INFO) && g_scene.playing)
    {
        std::vector<std::pair<std::string, std::string>> rows = { { "Wave", Num(g_scene.wave) + " / " + Num(g_scene.waves) },
            { "Next in", g_scene.wave >= g_scene.waves ? "-" : Num(std::max(0, g_scene.nextWave) / 100) + "s" }, { "Alive", Num(g_scene.alive) } };
        int w = Px(120), h = Px(14) + line * (int)rows.size(), x = SCREEN_W - w - 8, y = 34 + Px(30);
        Panel(x, y, w, h);
        for (size_t n = 0; n < rows.size(); n++)
        {
            int ry = y + Px(8) + line * (int)n;
            g_esp.Text(rows[n].first, x + 10, ry, DIM);
            g_esp.Text(rows[n].second, x + w - 10 - g_esp.TextWidth(rows[n].second, FONT_BOLD), ry, Accent(), FONT_BOLD);
        }
    }
    if (On(KEYLIST))
    {
        int y = SCREEN_H - 34;
        for (int id = 0; id < TOGGLES; id++)
            if (g_toggles[id].on && g_toggles[id].key)
            {
                g_esp.Text(std::string(g_toggles[id].label) + "  [" + KeyName(g_toggles[id].key) + "]", 10, y, Accent(), FONT_TEXT, true);
                y -= line;
            }
    }
    g_esp.Finish();
}

static bool Refresh()
{
    static ULONGLONG nextEsp;
    static bool hadNote;
    ULONGLONG now = GetTickCount64();
    bool changed = false;
    if (now >= nextEsp)
    {
        nextEsp = now + 33;
        DrawEsp();
        changed = g_espPicture.Update(g_esp);
    }
    std::string status = g_scene.playing ? "In a level." : "Start a level.";
    bool note = now < g_noteUntil;
    if (status != g_status || note != hadNote)
        g_status = status, hadNote = note, g_dirty = true;
    if (g_open && g_dirty)
    {
        g_dirty = false;
        bool clicked = g_mouse.clicked;
        DrawMenu();
        if (clicked)
            DrawMenu();
        g_menu.Finish();
        g_menuPicture.Update(g_menu);
        changed = true;
    }
    if (g_open != g_shown)
        g_shown = g_open, changed = true;
    return changed;
}

// Stands in for the game's call to WidgetManager::DrawScreen, on the game's own thread.
static bool __thiscall DrawScreen(uint32_t widgets)
{
    static bool ready;
    if (!ready)
    {
        ready = true;
        CreateFonts();
        LoadConfig();
        g_panic = Panic;
    }
    g_widgets = widgets;
    // The game makes a new window when it goes in or out of full screen.
    HWND window = (HWND)g_gameState.Read<uint32_t>(AppPointer() + at::app::Window);
    if (window && window != g_window)
    {
        g_window = window;
        g_gameProc = (WNDPROC)SetWindowLongPtrA(window, GWLP_WNDPROC, (LONG_PTR)WindowProc);
    }

    RunCheats();
    bool changed = Refresh();
    // The game only repaints what it thinks has changed, which would leave old boxes behind.
    if (changed)
        MarkAllDirty(widgets);
    bool drew = CallDrawScreen(widgets);
    if (drew || changed)
    {
        Graphics screen(g_gameState.Read<uint32_t>(widgets + at::widgets::Image));
        screen.Draw(g_espPicture, 0, 0);
        if (g_open)
            screen.Draw(g_menuPicture, g_at.x, g_at.y);
    }
    if (g_save && !g_mouse.down)
        g_save = false, SaveConfig();
    return drew || changed;
}

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID)
{
    if (reason != DLL_PROCESS_ATTACH)
        return TRUE;
    DisableThreadLibraryCalls(self);
    char path[MAX_PATH];
    GetModuleFileNameA(self, path, MAX_PATH);
    g_folder = path;
    g_folder.resize(g_folder.find_last_of('\\') + 1);
    // Every sound call is passed on to the game's own file by name, which only works from the right folder once it is loaded.
    LoadLibraryA((g_folder + "bass_real.dll").c_str());
    if (!RightVersion())
        return TRUE;
    // The game unloads its sound file before it is done drawing and cleaning up pictures.
    HMODULE pinned;
    GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_PIN | GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (LPCSTR)&DrawScreen, &pinned);
    HookDrawScreen(&DrawScreen);
    return TRUE;
}
