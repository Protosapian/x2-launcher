#include "proxy.h"
#include "menu.h"
#include "imgui_impl_dx11.h"
#include <d3d11.h>
#ifdef TESTING
#include "testing.h"
#else
#include "game.h"
#endif

static HMODULE g_self;
static HWND g_window;
static WNDPROC g_proc;
static RECT g_clip;
static bool g_clipped;
static float g_mouseX = 1, g_mouseY = 1;
static BOOL(WINAPI* g_setCursorPos)(int, int);
static BOOL(WINAPI* g_clipCursor)(const RECT*);

static std::string Beside(const char* name)
{
    char path[MAX_PATH];
    GetModuleFileNameA(g_self, path, MAX_PATH);
    return std::string(path, strrchr(path, '\\') + 1) + name;
}
// Kept short on purpose: it's what the user can send when something doesn't show up.
static void Log(const char* text)
{
    static ULONGLONG started;
    ULONGLONG now = GetTickCount64();
    if (FILE* f = fopen(Beside("libertysense.log").c_str(), started ? "a" : "w"))
        fprintf(f, "%.1f %s\n", started ? (now - started) / 1000. : 0., text), fclose(f);
    started = started ? started : now;
}

// The game leaves no crash file, so this writes down why it closed.
static void Name(DWORD64 at, char* to)
{
    HMODULE module = nullptr;
    char path[MAX_PATH] = "\\?";
    if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (char*)at, &module))
        GetModuleFileNameA(module, path, MAX_PATH);
    snprintf(to, 80, "%.50s+%llx", strrchr(path, '\\') + 1, at - (DWORD64)module);
}
static void Trail(std::string text, CONTEXT c)
{
    text += ", thread " + std::to_string(GetCurrentThreadId()) + ", step \"" + g_step + "\"";
    for (int k = 0; k < 24; k++)
    {
        DWORD64 base, frame;
        void* data;
        char where[80];
        if (auto f = RtlLookupFunctionEntry(c.Rip, &base, nullptr))
            RtlVirtualUnwind(UNW_FLAG_NHANDLER, base, c.Rip, f, &c, &data, &frame, nullptr);
        else
        {
            auto stack = (DWORD64*)c.Rsp;
            if (IsBadReadPtr(stack, 8))
                break;
            c.Rip = *stack, c.Rsp += 8;
        }
        if (!c.Rip)
            break;
        Name(c.Rip, where);
        text += std::string("\n  from ") + where;
    }
    Log(text.c_str());
}
static void Trail(const char* what)
{
    CONTEXT c;
    RtlCaptureContext(&c);
    Trail(what, c);
}
static LONG WINAPI OnCrash(EXCEPTION_POINTERS* e)
{
    static LONG count;
    DWORD code = e->ExceptionRecord->ExceptionCode;
    // These are thread names and debug prints, not crashes.
    if (code == 0x406d1388 || code == 0x40010006 || code == 0x4001000a || InterlockedIncrement(&count) > 30)
        return EXCEPTION_CONTINUE_SEARCH;
    char where[80], text[200];
    Name(e->ContextRecord->Rip, where);
    snprintf(text, sizeof(text), "exception %lx at %s (%llx, %llx)", code, where, (DWORD64)e->ExceptionRecord->ExceptionInformation[0], (DWORD64)e->ExceptionRecord->ExceptionInformation[1]);
    // Written once without the trail, in case there's no room left to follow it.
    if (code == EXCEPTION_STACK_OVERFLOW)
        Log(text);
    Trail(text, *e->ContextRecord);
    return EXCEPTION_CONTINUE_SEARCH;
}
static BOOL(WINAPI* g_terminate)(HANDLE, UINT);
static void(WINAPI* g_exitProcess)(UINT);
static void(*g_exit)(int);
static void(*g_exitNow)(int);
static void(*g_abort)();
static int(WINAPI* g_box)(HWND, LPCWSTR, LPCWSTR, UINT);
static BOOL WINAPI OnTerminate(HANDLE process, UINT code)
{
    if (GetProcessId(process) == GetCurrentProcessId())
        Trail("the game ended itself");
    return g_terminate(process, code);
}
static void WINAPI OnExitProcess(UINT code) { Trail("ExitProcess"), g_exitProcess(code); }
static void OnExit(int code) { Trail("exit"), g_exit(code); }
static void OnExitNow(int code) { Trail("_exit"), g_exitNow(code); }
static void OnAbort() { Trail("abort"), g_abort(); }
static int WINAPI OnBox(HWND window, LPCWSTR text, LPCWSTR title, UINT kind)
{
    char out[1500];
    snprintf(out, sizeof(out), "the game says: %.200ls: %.1100ls", title ? title : L"", text ? text : L"");
    Trail(out);
    return g_box(window, text, title, kind);
}
static void WatchExit(HMODULE game)
{
    AddVectoredExceptionHandler(1, OnCrash);
    PatchImport(game, "KERNEL32.dll", "TerminateProcess", (void*)OnTerminate, (void**)&g_terminate);
    PatchImport(game, "KERNEL32.dll", "ExitProcess", (void*)OnExitProcess, (void**)&g_exitProcess);
    PatchImport(game, "api-ms-win-crt-runtime-l1-1-0.dll", "exit", (void*)OnExit, (void**)&g_exit);
    PatchImport(game, "api-ms-win-crt-runtime-l1-1-0.dll", "_exit", (void*)OnExitNow, (void**)&g_exitNow);
    PatchImport(game, "api-ms-win-crt-runtime-l1-1-0.dll", "abort", (void*)OnAbort, (void**)&g_abort);
    PatchImport(game, "USER32.dll", "MessageBoxW", (void*)OnBox, (void**)&g_box);
}

static void Save()
{
    FILE* f = fopen(Beside("libertysense.ini").c_str(), "w");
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
    FILE* f = fopen(Beside("libertysense.ini").c_str(), "r");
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
        g_clipCursor(g_open || !g_clipped ? nullptr : &g_clip);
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

// True when the menu took the message and the game must not see it.
static bool Take(UINT message, WPARAM w, LPARAM l)
{
    std::lock_guard hold(g_lock);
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
        return true;
    }
    if (key)
        PressKey(key);
    if (key == g_menuKey)
        return true;
    if (g_open)
    {
        ImGuiIO& io = ImGui::GetIO();
        if (message >= WM_MOUSEFIRST && message <= WM_MOUSELAST && message != WM_MOUSEWHEEL && message != WM_MOUSEHWHEEL)
            io.AddMousePosEvent((short)LOWORD(l) * g_mouseX, (short)HIWORD(l) * g_mouseY);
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
            return true;
        // Raw mouse movement is what turns the camera.
        if (message == WM_INPUT)
            return true;
    }
    return false;
}
static LRESULT CALLBACK OnMessage(HWND window, UINT message, WPARAM w, LPARAM l)
{
    if (Take(message, w, l))
        return message == WM_INPUT ? DefWindowProcW(window, message, w, l) : 0;
    return CallWindowProcW(g_proc, window, message, w, l);
}

static BOOL WINAPI OnSetCursorPos(int x, int y) { return g_open ? TRUE : g_setCursorPos(x, y); }
static BOOL WINAPI OnClipCursor(const RECT* r)
{
    g_clipped = r != nullptr;
    if (r)
        g_clip = *r;
    return g_clipCursor(g_open ? nullptr : r);
}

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

static void Frame(HWND window, float width, float height)
{
    if (window != g_window)
    {
        g_window = window;
        // Set first, because the game can get a message before the next line has returned.
        g_proc = (WNDPROC)GetWindowLongPtrW(window, GWLP_WNDPROC);
        g_proc = (WNDPROC)SetWindowLongPtrW(window, GWLP_WNDPROC, (LONG_PTR)OnMessage);
    }
    ImGuiIO& io = ImGui::GetIO();
    static LARGE_INTEGER last, rate;
    LARGE_INTEGER now;
    QueryPerformanceCounter(&now);
    QueryPerformanceFrequency(&rate);
    io.DeltaTime = last.QuadPart ? std::clamp((float)(now.QuadPart - last.QuadPart) / rate.QuadPart, 0.0001f, 1.f) : 1 / 60.f;
    last = now;
    RECT client;
    GetClientRect(window, &client);
    // The game can draw at another size than its window, and the mouse counts in window pixels.
    g_mouseX = client.right > 0 ? width / client.right : 1, g_mouseY = client.bottom > 0 ? height / client.bottom : 1;
    io.DisplaySize = { width, height };
    g_wide = width / height;
    io.MouseDrawCursor = g_open;
    if (!g_open)
        g_binding = nullptr, io.AddMouseButtonEvent(0, false);
    ImGui::NewFrame();
    ImGui::PushFont(g_font);
    Overlay();
    if (g_open)
        Menu();
    ImGui::PopFont();
    ImGui::Render();
    if (g_save && !ImGui::IsMouseDown(0))
        g_save = false, Save();
}
static void Start()
{
    ImGui::CreateContext();
    ImGuiStyle& s = ImGui::GetStyle();
    ImGui::GetIO().IniFilename = nullptr;
    s.WindowBorderSize = s.WindowRounding = s.ChildRounding = s.ScrollbarRounding = 0;
    s.Colors[ImGuiCol_Text] = ImColor(IM_COL32(205, 205, 205, 255));
    s.Colors[ImGuiCol_PopupBg] = ImColor(IM_COL32(24, 24, 24, 255));
    s.Colors[ImGuiCol_ScrollbarBg] = ImColor(IM_COL32(30, 30, 30, 255));
    s.Colors[ImGuiCol_ScrollbarGrab] = ImColor(IM_COL32(66, 66, 66, 255));
    Load();
}
// True when the fonts changed and the drawing side has to upload them again.
static bool Resize(float height)
{
    float scale = std::clamp(floorf(height / 720.f * 4) / 4, 1.f, 4.f);
    if (g_font && scale == g_scale)
        return false;
    g_scale = scale;
    ImGui::GetStyle().ScrollbarSize = S(7);
    Fonts();
    return true;
}

static void Draw11(IDXGISwapChain* chain, ID3D11Device* device, const DXGI_SWAP_CHAIN_DESC& desc)
{
    static ID3D11Device* ready;
    ID3D11DeviceContext* context;
    device->GetImmediateContext(&context);
    if (ready != device)
    {
        if (ready)
            ImGui_ImplDX11_Shutdown();
        else
            Start(), Log("drawing with DirectX 11");
        ImGui_ImplDX11_Init(device, context);
        ready = device;
    }
    ID3D11Texture2D* back;
    ID3D11RenderTargetView* target = nullptr;
    if (SUCCEEDED(chain->GetBuffer(0, IID_PPV_ARGS(&back))))
    {
        device->CreateRenderTargetView(back, nullptr, &target);
        back->Release();
    }
    if (target)
    {
        if (Resize((float)desc.BufferDesc.Height))
            ImGui_ImplDX11_InvalidateDeviceObjects();
        ImGui_ImplDX11_NewFrame();
        Frame(desc.OutputWindow, (float)desc.BufferDesc.Width, (float)desc.BufferDesc.Height);
        ID3D11RenderTargetView* was[8];
        ID3D11DepthStencilView* depth;
        context->OMGetRenderTargets(8, was, &depth);
        context->OMSetRenderTargets(1, &target, nullptr);
        ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
        context->OMSetRenderTargets(8, was, depth);
        for (auto* t : was)
            if (t) t->Release();
        if (depth) depth->Release();
        target->Release();
    }
    context->Release();
}

static void Draw(IDXGISwapChain* chain)
{
    static thread_local bool roomy;
    // Leaves enough stack to write the log when the stack itself runs out.
    if (ULONG room = 0x10000; !roomy)
        roomy = SetThreadStackGuarantee(&room);
    DXGI_SWAP_CHAIN_DESC desc;
    if (FAILED(chain->GetDesc(&desc)) || desc.BufferDesc.Width < 300 || desc.BufferDesc.Height < 200)
        return;
    if (g_window && desc.OutputWindow != g_window && IsWindow(g_window))
        return;
    static IDXGISwapChain* last;
    if (chain != last)
        last = chain, Log("drawing on a swap chain");
    static int playing;
    if (playing != g_playing)
        playing = g_playing, Log("in the city, cheats are running");
    std::lock_guard hold(g_lock);
    ID3D11Device* device;
    if (SUCCEEDED(chain->GetDevice(IID_PPV_ARGS(&device))))
        Draw11(chain, device, desc), device->Release();
}
#ifdef TESTING
extern "C" __declspec(dllexport) void TestDraw(IDXGISwapChain* chain) { Draw(chain); }
#endif

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, void*)
{
    if (reason != DLL_PROCESS_ATTACH)
        return TRUE;
    g_self = self;
    load_real();
    HMODULE game = GetModuleHandleW(nullptr);
    char path[MAX_PATH];
    GetModuleFileNameA(nullptr, path, MAX_PATH);
    if (lstrcmpiA(strrchr(path, '\\') + 1, "LibertyCity.exe"))
        return TRUE;
#ifdef WATCHONLY
    Log("watching only, no cheats and no menu");
    WatchExit(game);
    return TRUE;
#endif
    Log("LibertySense 1.0.3");
    WatchExit(game);
    g_draw = Draw;
    if (!PatchImport(game, "USER32.dll", "SetCursorPos", (void*)OnSetCursorPos, (void**)&g_setCursorPos))
        g_setCursorPos = SetCursorPos;
    if (!PatchImport(game, "USER32.dll", "ClipCursor", (void*)OnClipCursor, (void**)&g_clipCursor))
        g_clipCursor = ClipCursor;
    bool ok = Install();
    Log(ok ? "cheats are in" : "this version of the game isn't supported");
    if (!ok)
        Say("This GTA 3 update isn't supported yet. Cheats are off."), g_noteUntil = ~0ull;
    return TRUE;
}
