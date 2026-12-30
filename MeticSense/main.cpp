#include "proxy.h"
#include "menu.h"
#include "imgui_impl_opengl3.h"
#ifdef TESTING
#include "testing.h"
#else
#include "game.h"
#endif

static HMODULE g_self;
static HWND g_window;
static WNDPROC g_proc;
static BOOL(WINAPI* g_swap)(HDC);
static BOOL(WINAPI* g_setCursorPos)(int, int);
static BOOL(WINAPI* g_clipCursor)(const RECT*);

static std::string Settings()
{
    char path[MAX_PATH];
    GetModuleFileNameA(g_self, path, MAX_PATH);
    return std::string(path, strrchr(path, '\\') + 1) + "meticsense.ini";
}

static void Save()
{
    FILE* f = fopen(Settings().c_str(), "w");
    if (!f)
        return Say("Couldn't save your settings.");
    fprintf(f, "menu key=%d\npanic key=%d\naccent=%d\n", g_menuKey, g_panicKey, g_accent);
    for (int n = 0; n < TOGGLES; n++)
    {
        fprintf(f, "key %s=%d\n", g_toggles[n].id, g_toggles[n].key);
        if (Remembered(n))
            fprintf(f, "on %s=%d\n", g_toggles[n].id, g_toggles[n].on);
    }
    for (auto& s : g_sliders)
        fprintf(f, "set %s=%g\n", s.id, s.value);
    for (auto& a : g_actions)
        fprintf(f, "do %s=%d\n", a.id, a.key);
    fclose(f);
}

static void Load()
{
    FILE* f = fopen(Settings().c_str(), "r");
    if (!f)
        return;
    std::map<std::string, float> read;
    char line[128];
    while (fgets(line, sizeof(line), f))
        if (char* e = strchr(line, '='))
            read[std::string(line, e)] = (float)atof(e + 1);
    fclose(f);
    auto get = [&](const std::string& name, auto& to) {
        if (auto it = read.find(name); it != read.end())
            to = (std::remove_reference_t<decltype(to)>)it->second;
    };
    get("menu key", g_menuKey), get("panic key", g_panicKey), get("accent", g_accent);
    g_accent = std::clamp(g_accent, 0, IM_ARRAYSIZE(g_accents) - 1);
    g_menuKey = g_menuKey ? g_menuKey : VK_INSERT;
    for (int n = 0; n < TOGGLES; n++)
    {
        get(std::string("key ") + g_toggles[n].id, g_toggles[n].key);
        if (Remembered(n))
            get(std::string("on ") + g_toggles[n].id, g_toggles[n].on);
    }
    for (auto& s : g_sliders)
        get(std::string("set ") + s.id, s.value), s.value = std::clamp(s.value, s.min, s.max);
    for (auto& a : g_actions)
        get(std::string("do ") + a.id, a.key);
}

static void PressKey(int key)
{
    if (key == g_menuKey)
    {
        g_open = !g_open;
        if (g_open)
            g_clipCursor(nullptr);
        return;
    }
    if (key == g_panicKey)
    {
        for (int n = 0; n < TOGGLES; n++)
            if (!Remembered(n))
                g_toggles[n].on = false;
        return Say("Everything is off.");
    }
    for (int n = 0; n < TOGGLES; n++)
        if (g_toggles[n].key == key)
            g_toggles[n].on = !g_toggles[n].on, g_save = g_save || Remembered(n);
    for (int n = 0; n < ACTIONS; n++)
        if (g_actions[n].key == key)
            Queue(n);
}

static LRESULT CALLBACK OnMessage(HWND window, UINT message, WPARAM w, LPARAM l)
{
    int key = 0;
    if (message == WM_KEYDOWN || message == WM_SYSKEYDOWN)
        key = l & 1 << 30 ? 0 : (int)w;
    else if (message == WM_MBUTTONDOWN)
        key = VK_MBUTTON;
    else if (message == WM_XBUTTONDOWN)
        key = HIWORD(w) == XBUTTON1 ? VK_XBUTTON1 : VK_XBUTTON2;
    if (key && g_binding)
    {
        *g_binding = key == VK_ESCAPE ? (g_binding == &g_menuKey ? g_menuKey : 0) : key;
        g_binding = nullptr;
        g_save = true;
        return 0;
    }
    if (key)
        PressKey(key);
    if (key == g_menuKey)
        return 0;
    if (g_open)
    {
        ImGuiIO& io = ImGui::GetIO();
        if (message >= WM_MOUSEFIRST && message <= WM_MOUSELAST && message != WM_MOUSEWHEEL && message != WM_MOUSEHWHEEL)
            io.AddMousePosEvent((float)(short)LOWORD(l), (float)(short)HIWORD(l));
        switch (message)
        {
        case WM_LBUTTONDOWN: case WM_LBUTTONDBLCLK: io.AddMouseButtonEvent(0, true); break;
        case WM_LBUTTONUP: io.AddMouseButtonEvent(0, false); break;
        case WM_RBUTTONDOWN: case WM_RBUTTONDBLCLK: io.AddMouseButtonEvent(1, true); break;
        case WM_RBUTTONUP: io.AddMouseButtonEvent(1, false); break;
        case WM_MOUSEWHEEL: io.AddMouseWheelEvent(0, GET_WHEEL_DELTA_WPARAM(w) / 120.f); break;
        }
        // The game still gets releases, or a button held while opening the menu would stick.
        bool release = message == WM_LBUTTONUP || message == WM_RBUTTONUP || message == WM_MBUTTONUP || message == WM_XBUTTONUP || message == WM_KEYUP || message == WM_SYSKEYUP;
        if (!release && ((message >= WM_MOUSEFIRST && message <= WM_MOUSELAST) || message == WM_KEYDOWN || message == WM_CHAR))
            return 0;
        // Raw mouse movement is what turns the camera.
        if (message == WM_INPUT)
            return DefWindowProcW(window, message, w, l);
    }
    return CallWindowProcW(g_proc, window, message, w, l);
}

static BOOL WINAPI OnSetCursorPos(int x, int y) { return g_open ? TRUE : g_setCursorPos(x, y); }
static BOOL WINAPI OnClipCursor(const RECT* r) { return g_clipCursor(g_open ? nullptr : r); }

static void Fonts()
{
    ImGuiIO& io = ImGui::GetIO();
    char path[MAX_PATH];
    GetWindowsDirectoryA(path, MAX_PATH);
    lstrcatA(path, "\\Fonts\\tahoma.ttf");
    io.Fonts->Clear();
    ImFontConfig config;
    config.OversampleH = 1, config.PixelSnapH = true;
    bool there = GetFileAttributesA(path) != INVALID_FILE_ATTRIBUTES;
    auto add = [&](float size) {
        config.SizePixels = S(size);
        return there ? io.Fonts->AddFontFromFileTTF(path, S(size), &config) : io.Fonts->AddFontDefault(&config);
    };
    g_font = add(13);
    g_small = add(11);
}

static BOOL WINAPI OnSwap(HDC dc)
{
    HWND window = WindowFromDC(dc);
    if (!window || !wglGetCurrentContext() || (g_window && window != g_window && IsWindow(g_window)))
        return g_swap(dc);
    if (!g_font)
    {
        ImGui::CreateContext();
        ImGuiStyle& s = ImGui::GetStyle();
        ImGui::GetIO().IniFilename = nullptr;
        s.WindowBorderSize = s.WindowRounding = s.ChildRounding = s.ScrollbarRounding = 0;
        s.Colors[ImGuiCol_Text] = ImColor(IM_COL32(205, 205, 205, 255));
        s.Colors[ImGuiCol_PopupBg] = ImColor(IM_COL32(24, 24, 24, 255));
        s.Colors[ImGuiCol_ScrollbarBg] = ImColor(IM_COL32(30, 30, 30, 255));
        s.Colors[ImGuiCol_ScrollbarGrab] = ImColor(IM_COL32(66, 66, 66, 255));
        ImGui_ImplOpenGL3_Init("#version 330 core");
        Load();
    }
    // The game makes a new window when its graphics settings change.
    if (window != g_window)
    {
        g_window = window;
        g_proc = (WNDPROC)SetWindowLongPtrW(window, GWLP_WNDPROC, (LONG_PTR)OnMessage);
    }
    RECT client;
    GetClientRect(window, &client);
    if (client.right < 1 || client.bottom < 1)
        return g_swap(dc);
    float scale = std::clamp(floorf(client.bottom / 720.f * 4) / 4, 1.f, 4.f);
    if (!g_font || scale != g_scale)
    {
        g_scale = scale;
        ImGui::GetStyle().ScrollbarSize = S(7);
        Fonts();
        ImGui_ImplOpenGL3_DestroyFontsTexture();
        ImGui_ImplOpenGL3_CreateFontsTexture();
    }
    ImGuiIO& io = ImGui::GetIO();
    static LARGE_INTEGER last, rate;
    LARGE_INTEGER now;
    QueryPerformanceCounter(&now);
    QueryPerformanceFrequency(&rate);
    io.DeltaTime = last.QuadPart ? std::clamp((float)(now.QuadPart - last.QuadPart) / rate.QuadPart, 0.0001f, 1.f) : 1 / 60.f;
    last = now;
    io.DisplaySize = { (float)client.right, (float)client.bottom };
    io.MouseDrawCursor = g_open;
    if (!g_open)
        g_binding = nullptr, io.AddMouseButtonEvent(0, false);
    Tick(io.DeltaTime);
    ImGui_ImplOpenGL3_NewFrame();
    ImGui::NewFrame();
    ImGui::PushFont(g_font);
    Overlay();
    if (g_open)
        Menu();
    ImGui::PopFont();
    ImGui::Render();
    if (g_save && !ImGui::IsMouseDown(0))
        g_save = false, Save();
    ImGui_ImplOpenGL3_RenderDrawData(ImGui::GetDrawData());
    return g_swap(dc);
}

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, void*)
{
    if (reason != DLL_PROCESS_ATTACH)
        return TRUE;
    g_self = self;
    HMODULE game = GetModuleHandleW(nullptr);
    PatchImport(game, "GDI32.dll", "SwapBuffers", (void*)OnSwap, (void**)&g_swap);
    PatchImport(game, "USER32.dll", "SetCursorPos", (void*)OnSetCursorPos, (void**)&g_setCursorPos);
    if (!PatchImport(game, "USER32.dll", "ClipCursor", (void*)OnClipCursor, (void**)&g_clipCursor))
        g_clipCursor = ClipCursor;
    return TRUE;
}
