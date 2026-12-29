#include "props.h"
#include "imgui_impl_dx11.h"
#include "imgui_impl_win32.h"
#include <shellapi.h>
#include <sstream>

extern IMGUI_IMPL_API LRESULT ImGui_ImplWin32_WndProcHandler(HWND, UINT, WPARAM, LPARAM);

static const int HOTKEY_MENU = 1, HOTKEY_PROPS = 2;

static IDXGISwapChain* g_swap;
static ID3D11RenderTargetView* g_target;
static RECT g_monitor;

static double Now() { return GetTickCount64() / 1000.0; }

static std::string ConfigPath()
{
    char path[MAX_PATH];
    GetModuleFileNameA(nullptr, path, MAX_PATH);
    return (std::filesystem::path(path).parent_path() / "x2hl2.ini").string();
}

static std::vector<std::pair<const char*, int*>> MenuValues()
{
    static int dark, *darkValue = &dark;
    dark = g_dark;
    return { { "menu key", &g_menuKey }, { "undo key", &g_undoKey }, { "delete key", &g_deleteKey }, { "panic key", &g_panicKey }, { "prop key", &g_propKey },
        { "opacity", &g_opacity }, { "dark", darkValue } };
}

static std::string Read(const char* section, const char* key, const std::string& fallback)
{
    static char text[65535];
    GetPrivateProfileStringA(section, key, fallback.c_str(), text, sizeof(text), ConfigPath().c_str());
    return text;
}

static void LoadConfig()
{
    for (auto& [name, value] : MenuValues())
    {
        *value = atoi(Read("menu", name, std::to_string(*value)).c_str());
        if (!strcmp(name, "dark"))
            g_dark = *value;
    }
    g_opacity = std::clamp(g_opacity, 120, 255);
    for (auto& m : g_modules)
    {
        m.key = atoi(Read(m.name, "key", std::to_string(m.key)).c_str());
        for (auto& s : m.settings)
            s.value = std::clamp(atof(Read(m.name, s.name, Num(s.value)).c_str()), s.min, s.max);
    }
    g_viewPos[VIEW_MENU] = { (float)atof(Read("menu", "x", "40").c_str()), (float)atof(Read("menu", "y", "40").c_str()) };
    g_viewPos[VIEW_PROPS] = { (float)atof(Read("menu", "props x", "-1").c_str()), (float)atof(Read("menu", "props y", "-1").c_str()) };
    std::stringstream favorites(Read("menu", "favorites", ""));
    for (std::string name; std::getline(favorites, name, '|');)
        g_favorites.insert(name);
    std::string open = Read("menu", "open", "?");
    if (open == "?")
        return;
    g_open.clear();
    std::stringstream names(open);
    for (std::string name; std::getline(names, name, '|');)
        g_open.insert(name);
}

static void SaveConfig()
{
    std::string ini = ConfigPath();
    for (auto& [name, value] : MenuValues())
        WritePrivateProfileStringA("menu", name, std::to_string(*value).c_str(), ini.c_str());
    for (auto& m : g_modules)
    {
        WritePrivateProfileStringA(m.name, "key", std::to_string(m.key).c_str(), ini.c_str());
        for (auto& s : m.settings)
            WritePrivateProfileStringA(m.name, s.name, Num(s.value).c_str(), ini.c_str());
    }
    std::string open;
    for (auto& name : g_open)
        open += name + "|";
    WritePrivateProfileStringA("menu", "open", open.c_str(), ini.c_str());
    std::string favorites;
    for (auto& name : g_favorites)
        favorites += name + "|";
    WritePrivateProfileStringA("menu", "favorites", favorites.c_str(), ini.c_str());
    for (auto [name, value] : { std::pair{ "x", g_viewPos[VIEW_MENU].x }, std::pair{ "y", g_viewPos[VIEW_MENU].y },
             std::pair{ "props x", g_viewPos[VIEW_PROPS].x }, std::pair{ "props y", g_viewPos[VIEW_PROPS].y } })
        WritePrivateProfileStringA("menu", name, std::to_string((int)value).c_str(), ini.c_str());
}

static float PropWidth() { return std::min((float)(g_monitor.right - g_monitor.left) * 0.9f / g_unit, FOLDERS_W + OPTIONS_W + PANEL_GAP * 2 + 20 + 6 * (TILE + 4)); }
static float PropHeight() { return std::floor((g_monitor.bottom - g_monitor.top) * 0.84f / g_unit); }

static void FollowGameMonitor()
{
    MONITORINFO monitor = { sizeof(monitor) };
    GetMonitorInfoA(MonitorFromWindow(g_game ? g_game : g_window, MONITOR_DEFAULTTOPRIMARY), &monitor);
    if (EqualRect(&g_monitor, &monitor.rcMonitor))
        return;
    g_monitor = monitor.rcMonitor;
    SetWindowPos(g_window, HWND_TOPMOST, g_monitor.left, g_monitor.top, g_monitor.right - g_monitor.left, g_monitor.bottom - g_monitor.top, SWP_NOACTIVATE);
}

static void SetView(View view)
{
    g_wantView = g_view;
    if (view == VIEW_NONE && !g_game)
    {
        Say("Start HL2 first, then your menu key hides this.");
        return;
    }
    View before = g_view;
    g_view = g_wantView = view;
    g_binding = nullptr;
    g_dragging = false;
    FinishTyping(false);
    if (view == VIEW_NONE)
    {
        SaveConfig();
        ShowWindow(g_window, SW_HIDE);
        SetForegroundWindow(g_game);
        return;
    }
    FollowGameMonitor();
    if (before != VIEW_NONE)
        return;
    ShowWindow(g_window, SW_SHOW);
    SetForegroundWindow(g_window);
}

static void CaptureKey()
{
    static bool waitingForRelease;
    static int* last;
    if (g_binding != last)
    {
        last = g_binding;
        waitingForRelease = true;
    }
    if (!g_binding)
        return;

    int pressed = 0;
    for (int vk = VK_MBUTTON; vk < 0xFF && !pressed; vk++)
        if (GetAsyncKeyState(vk) & 0x8000)
            pressed = vk;
    if (waitingForRelease)
    {
        waitingForRelease = pressed != 0;
        return;
    }
    if (!pressed)
        return;

    bool clear = pressed == VK_BACK;
    if (g_binding == &g_menuKey || g_binding == &g_propKey)
    {
        // RegisterHotKey only takes keyboard keys, and an unbound menu key would leave no way to open the menu.
        if (clear && g_binding == &g_propKey)
            g_propKey = 0;
        else if (pressed > VK_XBUTTON2 && pressed != VK_ESCAPE && !clear)
            *g_binding = pressed;
    }
    else if (pressed != VK_ESCAPE)
        *g_binding = clear ? 0 : pressed;
    g_binding = nullptr;
    g_dirty = true;
}

static bool Pressed(int key, bool& down)
{
    bool now = key && (GetAsyncKeyState(key) & 0x8000);
    bool pressed = now && !down && g_inGame;
    down = now;
    return pressed;
}

static void UpdateHotkeys()
{
    static int registered[2];
    static bool undoDown, deleteDown, panicDown;

    HWND foreground = GetForegroundWindow();
    g_inGame = g_game && foreground == g_game;
    bool listen = !g_binding && !g_typing && (g_inGame || foreground == g_window);
    for (int i = 0; i < 2; i++)
    {
        int id = i ? HOTKEY_PROPS : HOTKEY_MENU, wanted = listen ? (i ? g_propKey : g_menuKey) : 0;
        if (wanted == registered[i])
            continue;
        if (registered[i])
            UnregisterHotKey(g_window, id);
        registered[i] = wanted;
        if (wanted && !RegisterHotKey(g_window, id, MOD_NOREPEAT, wanted))
            Say("Something else is using " + KeyName(wanted) + ". Pick a different key.");
    }

    for (auto& m : g_modules)
        if (Pressed(m.key, m.keyDown))
            SetModule(m, !m.active);
    if (Pressed(g_undoKey, undoDown))
        Undo();
    if (Pressed(g_deleteKey, deleteDown))
        Send("ent_remove");
    if (Pressed(g_panicKey, panicDown))
        Panic();
}

static void ShapeWindow()
{
    static std::vector<RECT> last;
    if (g_shape.size() == last.size() && std::equal(last.begin(), last.end(), g_shape.begin(), [](const RECT& a, const RECT& b) { return EqualRect(&a, &b); }))
        return;
    last = g_shape;
    HRGN shape = CreateRectRgn(0, 0, 0, 0);
    for (const RECT& r : g_shape)
    {
        HRGN part = CreateRectRgn(r.left, r.top, r.right, r.bottom);
        CombineRgn(shape, shape, part, RGN_OR);
        DeleteObject(part);
    }
    SetWindowRgn(g_window, shape, TRUE);
}

static void MoveView()
{
    ImVec2& pos = g_viewPos[g_view];
    ImVec2 screen = ImGui::GetIO().DisplaySize, mouse = ImGui::GetIO().MousePos;
    if (g_view == VIEW_PROPS && pos.x < 0)
        pos = { (screen.x - Px(PropWidth())) / 2, (screen.y - Px(PropHeight())) / 2 };
    if (g_dragging && ImGui::IsMouseDown(0))
        pos = { mouse.x - g_dragGrab.x, mouse.y - g_dragGrab.y };
    else if (g_dragging)
    {
        g_dragging = false;
        g_dirty = true;
    }
    float width = Px(g_view == VIEW_PROPS ? PropWidth() : g_spawn.x + g_spawn.w);
    pos.x = std::round(std::clamp(pos.x, 0.0f, std::max(0.0f, screen.x - width)));
    pos.y = std::round(std::clamp(pos.y, 0.0f, std::max(0.0f, screen.y - Px(HEAD_H * 4))));
    g_origin = pos;
}

static void DrawFrame()
{
    ImGui_ImplDX11_NewFrame();
    ImGui_ImplWin32_NewFrame();
    ImGui::NewFrame();
    bool wasBusy = g_typing || g_binding;
    CaptureKey();
    HandleTyping();
    if (!wasBusy && ImGui::IsKeyPressed(ImGuiKey_Escape, false))
        g_wantView = VIEW_NONE;

    ImGui::SetNextWindowPos({ 0, 0 });
    ImGui::SetNextWindowSize(ImGui::GetIO().DisplaySize);
    ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 });
    ImGui::PushStyleVar(ImGuiStyleVar_WindowBorderSize, 0);
    ImGui::Begin("menu", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings
        | ImGuiWindowFlags_NoBackground | ImGuiWindowFlags_NoNav | ImGuiWindowFlags_NoScrollWithMouse);
    g_shape.clear();
    MoveView();
    if (g_view == VIEW_PROPS)
        DrawPropView(PropWidth(), PropHeight(), Now());
    else
    {
        BuildMain();
        BuildSpawn();
        float maxHeight = std::floor((g_monitor.bottom - g_monitor.top) * 0.86f / g_unit);
        DrawPanel(g_main, maxHeight);
        DrawPanel(g_spawn, maxHeight);
    }
    ImGui::End();
    ImGui::PopStyleVar(2);
    ImGui::Render();
    ShapeWindow();

    float black[4] = {};
    g_context->OMSetRenderTargets(1, &g_target, nullptr);
    g_context->ClearRenderTargetView(g_target, black);
    ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
    g_swap->Present(1, 0);

    if (g_wantView != g_view)
        SetView(g_wantView);
    if (g_dirty)
    {
        g_dirty = false;
        SaveConfig();
    }
}

static void CreateBackBuffer()
{
    ID3D11Texture2D* buffer;
    g_swap->GetBuffer(0, IID_PPV_ARGS(&buffer));
    g_device->CreateRenderTargetView(buffer, nullptr, &g_target);
    buffer->Release();
}

static bool CreateDevice()
{
    DXGI_SWAP_CHAIN_DESC desc = {};
    desc.BufferCount = 1;
    desc.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    desc.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    desc.OutputWindow = g_window;
    desc.SampleDesc.Count = 1;
    desc.Windowed = TRUE;
    D3D_FEATURE_LEVEL levels[] = { D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_0 };
    for (D3D_DRIVER_TYPE type : { D3D_DRIVER_TYPE_HARDWARE, D3D_DRIVER_TYPE_WARP })
        if (SUCCEEDED(D3D11CreateDeviceAndSwapChain(nullptr, type, nullptr, 0, levels, 2, D3D11_SDK_VERSION,
                &desc, &g_swap, &g_device, nullptr, &g_context)))
        {
            CreateBackBuffer();
            return true;
        }
    return false;
}

static LRESULT CALLBACK WndProc(HWND window, UINT message, WPARAM wParam, LPARAM lParam)
{
    if (ImGui_ImplWin32_WndProcHandler(window, message, wParam, lParam))
        return TRUE;
    switch (message)
    {
    case WM_SIZE:
        if (g_swap && wParam != SIZE_MINIMIZED)
        {
            g_target->Release();
            g_swap->ResizeBuffers(0, LOWORD(lParam), HIWORD(lParam), DXGI_FORMAT_UNKNOWN, 0);
            CreateBackBuffer();
        }
        return 0;
    case WM_HOTKEY:
    {
        View view = wParam == HOTKEY_PROPS ? VIEW_PROPS : VIEW_MENU;
        SetView(g_view == view ? VIEW_NONE : view);
        return 0;
    }
    case WM_CLOSE:
        g_quit = true;
        return 0;
    }
    return DefWindowProcA(window, message, wParam, lParam);
}

int WINAPI WinMain(HINSTANCE instance, HINSTANCE, LPSTR, int)
{
    CreateMutexA(nullptr, FALSE, "X2HL2Menu");
    if (GetLastError() == ERROR_ALREADY_EXISTS)
    {
        MessageBoxA(nullptr, "The menu is already running. Press your menu key in HL2 to open it.", "HalfSense", MB_OK);
        return 0;
    }
    srand(GetTickCount());
    ImGui_ImplWin32_EnableDpiAwareness();
    LoadConfig();
    FindInstall();
    // Left over if the menu got killed while chams were on.
    ClearChamFiles();

    g_monitor = { 0, 0, GetSystemMetrics(SM_CXSCREEN), GetSystemMetrics(SM_CYSCREEN) };
    g_unit = std::max(1.5f, g_monitor.bottom / 600.0f);

    WNDCLASSEXA wc = { sizeof(wc) };
    wc.lpfnWndProc = WndProc;
    wc.hInstance = instance;
    wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
    wc.lpszClassName = "X2HL2Menu";
    RegisterClassExA(&wc);
    g_window = CreateWindowExA(WS_EX_TOPMOST | WS_EX_LAYERED, wc.lpszClassName, "HalfSense", WS_POPUP,
        0, 0, g_monitor.right, g_monitor.bottom, nullptr, nullptr, instance, nullptr);
    // Nothing is clickable or visible until the first frame decides the shape.
    SetWindowRgn(g_window, CreateRectRgn(0, 0, 0, 0), FALSE);
    SetLayeredWindowAttributes(g_window, 0, (BYTE)g_opacity, LWA_ALPHA);
    if (!CreateDevice())
    {
        MessageBoxA(nullptr, "Couldn't start Direct3D 11.", "HalfSense", MB_ICONERROR);
        return 1;
    }

    ImGui::CreateContext();
    ImGuiIO& io = ImGui::GetIO();
    io.IniFilename = nullptr;
    const char* font = "C:\\Windows\\Fonts\\arial.ttf";
    g_font = std::filesystem::exists(font) ? io.Fonts->AddFontFromFileTTF(font, FontSize()) : io.Fonts->AddFontDefault();
    ImGui_ImplWin32_Init(g_window);
    ImGui_ImplDX11_Init(g_device, g_context);
    ShowWindow(g_window, SW_SHOW);

    double searchAt = 0, goneAt = 0;
    bool hadGame = false;
    while (!g_quit)
    {
        MSG msg;
        while (PeekMessageA(&msg, nullptr, 0, 0, PM_REMOVE))
        {
            TranslateMessage(&msg);
            DispatchMessageA(&msg);
        }
        if (Now() > searchAt)
        {
            searchAt = Now() + 1;
            FindGame();
            if (g_game)
            {
                hadGame = true;
                goneAt = 0;
            }
            else if (hadGame && g_view == VIEW_NONE)
            {
                // Hidden with no game there is no way to reopen the menu, so close along with HL2.
                if (!goneAt)
                    goneAt = Now();
                g_quit = Now() - goneAt > 5;
            }
        }
        UpdateHotkeys();
        RunModules(Now());
        if (g_view != VIEW_NONE)
            DrawFrame();
        else
            Sleep(5);
    }
    if (g_game)
        Panic();
    SaveConfig();
    return 0;
}
