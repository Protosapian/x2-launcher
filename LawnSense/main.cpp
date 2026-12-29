#include "menu.h"
#include <shellapi.h>

static HWND g_menuWindow, g_espWindow;
static Canvas g_esp;
static bool g_open = true, g_hadGame;
static POINT g_at = { -1, -1 }, g_grab;
static bool g_moving;
static FindResult g_found;

static std::string ConfigPath()
{
    char path[MAX_PATH];
    GetModuleFileNameA(nullptr, path, MAX_PATH);
    std::string exe = path;
    return exe.substr(0, exe.find_last_of('\\') + 1) + "lawnsense.ini";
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

static void StartGame()
{
    if (g_gameState.process)
        return Say("The game is already running.");
    bool opened = (INT_PTR)ShellExecuteA(nullptr, "open", "steam://rungameid/3590", nullptr, nullptr, SW_SHOWNORMAL) > 32;
    Say(opened ? "Asking Steam to start it..." : "Steam didn't open. Start the game yourself.");
}

static bool GameInFront()
{
    HWND front = GetForegroundWindow();
    return g_gameState.window && (front == g_gameState.window || front == g_menuWindow);
}

static void BindKey()
{
    static int* last;
    static bool released;
    if (g_binding != last)
        last = g_binding, released = false;
    if (!g_binding)
        return;
    int pressed = 0;
    for (int vk = VK_MBUTTON; vk < 0xFF && !pressed; vk++)
        if (vk != VK_LBUTTON && vk != VK_RBUTTON && (GetAsyncKeyState(vk) & 0x8000))
            pressed = vk;
    if (!released)
    {
        released = !pressed;
        return;
    }
    if (!pressed)
        return;
    bool clear = pressed == VK_ESCAPE || pressed == VK_BACK || pressed == VK_DELETE;
    // Without a menu key there would be no way to open the menu again.
    if (!clear)
        *g_binding = pressed;
    else if (g_binding != &g_menuKey)
        *g_binding = 0;
    g_binding = nullptr;
    g_dirty = g_save = true;
}

static bool Pressed(int key, bool& wasDown)
{
    bool down = key && (GetAsyncKeyState(key) & 0x8000);
    bool pressed = down && !wasDown;
    wasDown = down;
    return pressed;
}

static void Hotkeys()
{
    static bool menuDown, panicDown;
    bool wasBinding = g_binding;
    BindKey();
    bool listen = !wasBinding && (GameInFront() || !g_gameState.process);
    if (Pressed(g_menuKey, menuDown) && listen)
        g_open = !g_open, g_dirty = true;
    if (Pressed(g_panicKey, panicDown) && listen)
        Panic();
    for (auto& t : g_toggles)
        if (Pressed(t.key, t.wasDown) && listen && g_gameState.process)
            t.on = !t.on, g_dirty = g_save = true;
}

static void Attach()
{
    static ULONGLONG next, gone;
    ULONGLONG now = GetTickCount64();
    if (g_gameState.process)
    {
        if (WaitForSingleObject(g_gameState.process, 0) == WAIT_TIMEOUT && IsWindow(g_gameState.window))
            return;
        g_gameState.Close();
        g_scene = {};
        g_freeChanged = g_speedChanged = false;
        g_dirty = true;
        gone = now;
    }
    if (g_hadGame && gone && now - gone > 5000)
        g_quit = true;
    if (now < next)
        return;
    next = now + 1000;
    FindResult found = FindGame(g_gameState);
    if (found == FIND_OK)
        g_hadGame = true, gone = 0;
    if (found != g_found)
        g_found = found, g_dirty = true;
}

// The game draws an 800 by 600 picture and stretches it to fit its window.
struct View { int x, y, w, h; float scale; };
static View GameView()
{
    RECT r = {};
    POINT corner = {};
    GetClientRect(g_gameState.window, &r);
    ClientToScreen(g_gameState.window, &corner);
    float scale = std::min(r.right / 800.f, r.bottom / 600.f);
    return { corner.x, corner.y, (int)r.right, (int)r.bottom, scale };
}

static bool FullScreen(const View& v)
{
    MONITORINFO monitor = { sizeof(monitor) };
    GetMonitorInfoA(MonitorFromWindow(g_gameState.window, MONITOR_DEFAULTTONEAREST), &monitor);
    return v.w >= monitor.rcMonitor.right - monitor.rcMonitor.left && v.h >= monitor.rcMonitor.bottom - monitor.rcMonitor.top;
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

static void DrawEsp(const View& v)
{
    g_esp.Resize(v.w, v.h);
    g_esp.Clear();
    int left = (int)((v.w - 800 * v.scale) / 2), top = (int)((v.h - 600 * v.scale) / 2);
    auto X = [&](float x) { return left + (int)(x * v.scale); };
    auto Y = [&](float y) { return top + (int)(y * v.scale); };
    auto centered = [&](const std::string& text, int x, int y, Color c) { g_esp.Text(text, x - g_esp.TextWidth(text) / 2, y, c, FONT_TEXT, true); };

    for (auto& p : g_scene.plants)
    {
        float part = (float)p.health / p.healthMax;
        Bar(X(p.x + 15.f), Y(p.y + 78.f), (int)(50 * v.scale), part, HealthColor(part));
    }
    for (auto& s : g_scene.vases)
        centered(s.text, X(s.x + 40.f), Y(s.y + 45.f), s.bad ? Color{ 255, 90, 90 } : Color{ 140, 255, 110 });
    for (auto& z : g_scene.zombies)
    {
        int x = X(z.x), y = Y(z.y), w = (int)(z.w * v.scale), h = (int)(z.h * v.scale);
        Color c = z.charmed ? Color{ 200, 110, 255 } : z.type == ZOMBIE_BOSS ? Color{ 230, 60, 200 } : Color{ 255, 70, 70 };
        if (x > v.w || w < 1 || h < 1)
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
        int a = g_esp.TextWidth("lawn", FONT_BOLD), b = g_esp.TextWidth("sense", FONT_BOLD), w = a + b + g_esp.TextWidth(tail) + 20, x = v.w - w - 8;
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
        int w = Px(120), h = Px(14) + line * (int)rows.size(), x = v.w - w - 8, y = 34 + Px(30);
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
        int y = v.h - 34;
        for (int id = 0; id < TOGGLES; id++)
            if (g_toggles[id].on && g_toggles[id].key)
            {
                g_esp.Text(std::string(g_toggles[id].label) + "  [" + KeyName(g_toggles[id].key) + "]", 10, y, Accent(), FONT_TEXT, true);
                y -= line;
            }
    }
    g_esp.Show(g_espWindow, v.x, v.y);
}

static LRESULT CALLBACK MenuProc(HWND window, UINT message, WPARAM wParam, LPARAM lParam)
{
    switch (message)
    {
    // Taking the focus would make the game pause itself on every click.
    case WM_MOUSEACTIVATE:
        return MA_NOACTIVATE;
    case WM_LBUTTONDOWN:
        SetCapture(window);
        g_mouse = { (short)LOWORD(lParam), (short)HIWORD(lParam), true, true, false };
        g_binding = nullptr;
        if (g_mouse.y < Px(18))
        {
            g_moving = true;
            g_grab = { g_mouse.x, g_mouse.y };
        }
        g_dirty = true;
        return 0;
    case WM_LBUTTONUP:
        ReleaseCapture();
        g_mouse.down = g_moving = false;
        g_dragging = nullptr;
        g_dirty = true;
        return 0;
    case WM_MOUSEMOVE:
    {
        g_mouse.x = (short)LOWORD(lParam), g_mouse.y = (short)HIWORD(lParam);
        if (g_moving)
        {
            POINT cursor;
            GetCursorPos(&cursor);
            g_at = { cursor.x - g_grab.x, cursor.y - g_grab.y };
        }
        TRACKMOUSEEVENT track = { sizeof(track), TME_LEAVE, window, 0 };
        TrackMouseEvent(&track);
        g_dirty = true;
        return 0;
    }
    case WM_MOUSELEAVE:
        if (!g_mouse.down)
            g_mouse.x = g_mouse.y = -1;
        g_dirty = true;
        return 0;
    case WM_SETCURSOR:
        SetCursor(LoadCursor(nullptr, IDC_ARROW));
        return TRUE;
    case WM_CLOSE:
        g_quit = true;
        return 0;
    }
    return DefWindowProcA(window, message, wParam, lParam);
}

static void Draw()
{
    static ULONGLONG nextEsp, nextMenu;
    static bool espShown, menuShown, wasFull;
    ULONGLONG now = GetTickCount64();
    bool attached = g_gameState.process, front = GameInFront();
    View view = attached ? GameView() : View{};

    bool espWanted = attached && front && !IsIconic(g_gameState.window) && view.w > 0 && view.h > 0;
    if (espWanted && now >= nextEsp)
    {
        nextEsp = now + 16;
        DrawEsp(view);
    }
    if (espWanted != espShown)
        ShowWindow(g_espWindow, (espShown = espWanted) ? SW_SHOWNOACTIVATE : SW_HIDE);

    bool full = attached && FullScreen(view);
    if (full != wasFull)
        wasFull = full, g_dirty = true;
    std::string status = attached ? full ? "Untick Full Screen in the game's options if this flickers." : g_scene.playing ? "Hooked. In a level." : "Hooked. Start a level."
        : g_found == FIND_DENIED ? "Windows blocked access. Run both the same way (admin or not)." : g_found == FIND_WRONG_VERSION ? "Wrong game version. This needs the Steam one, 1.2.0.1096." : "Waiting for Plants vs. Zombies.";
    if (status != g_status)
        g_status = status, g_dirty = true;
    static bool hadNote;
    bool note = now < g_noteUntil;
    if (note != hadNote)
        hadNote = note, g_dirty = true;

    bool menuWanted = g_open && (!attached || front);
    if (menuWanted && (g_dirty || !menuShown) && now >= nextMenu)
    {
        nextMenu = now + 16;
        g_dirty = false;
        bool clicked = g_mouse.clicked;
        DrawMenu();
        if (clicked)
            DrawMenu();
        if (g_at.x == -1)
        {
            RECT work;
            SystemParametersInfoA(SPI_GETWORKAREA, 0, &work, 0);
            g_at = { (work.right - g_menu.width) / 2, (work.bottom - g_menu.height) / 2 };
        }
        g_menu.Show(g_menuWindow, g_at.x, g_at.y);
    }
    if (menuWanted != menuShown)
        ShowWindow(g_menuWindow, (menuShown = menuWanted) ? SW_SHOWNOACTIVATE : SW_HIDE);
}

int WINAPI WinMain(HINSTANCE instance, HINSTANCE, LPSTR, int)
{
    CreateMutexA(nullptr, FALSE, "LawnSenseMenu");
    if (GetLastError() == ERROR_ALREADY_EXISTS)
    {
        MessageBoxA(nullptr, "LawnSense is already running. Press Insert in the game to open it.", "LawnSense", MB_OK);
        return 0;
    }
    SetProcessDPIAware();
    HDC screen = GetDC(nullptr);
    g_scale = std::max(1.f, GetDeviceCaps(screen, LOGPIXELSY) / 96.f);
    ReleaseDC(nullptr, screen);
    CreateFonts();
    LoadConfig();
    g_startGame = StartGame;
    g_panic = Panic;

    WNDCLASSA type = {};
    type.lpfnWndProc = MenuProc;
    type.hInstance = instance;
    type.lpszClassName = "LawnSense";
    RegisterClassA(&type);
    DWORD style = WS_EX_LAYERED | WS_EX_TOPMOST | WS_EX_NOACTIVATE;
    g_espWindow = CreateWindowExA(style | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW, "LawnSense", "LawnSense overlay", WS_POPUP, 0, 0, 1, 1, nullptr, nullptr, instance, nullptr);
    g_menuWindow = CreateWindowExA(style | WS_EX_APPWINDOW, "LawnSense", "LawnSense", WS_POPUP, 0, 0, 1, 1, nullptr, nullptr, instance, nullptr);

    while (!g_quit)
    {
        MSG message;
        while (PeekMessageA(&message, nullptr, 0, 0, PM_REMOVE))
        {
            TranslateMessage(&message);
            DispatchMessageA(&message);
        }
        Attach();
        Hotkeys();
        if (g_gameState.process)
            RunCheats();
        Draw();
        if (g_save && !g_mouse.down)
            g_save = false, SaveConfig();
        MsgWaitForMultipleObjects(0, nullptr, FALSE, g_gameState.process ? 5 : 30, QS_ALLINPUT);
    }
    PutBack();
    SaveConfig();
    return 0;
}
