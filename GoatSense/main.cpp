#define DIRECTINPUT_VERSION 0x0800
#include "menu.h"
#include "imgui_impl_dx9.h"
#include <d3d9.h>
#include <dinput.h>
#include <fstream>

static HMODULE g_module;
static HWND g_window;
static IUnknown* g_mouse;
static std::mutex g_inputLock;
struct Input { UINT message; float x, y; };
static std::vector<Input> g_input;

template <class T> static T Patch(void* slot, T with)
{
    DWORD old;
    VirtualProtect(slot, 4, PAGE_READWRITE, &old);
    T before = *(T*)slot;
    if (before != with)
        *(T*)slot = with;
    VirtualProtect(slot, 4, old, &old);
    return before;
}

template <class T> static void HookSlot(void* object, int index, T& original, T with)
{
    void* slot = *(void***)object + index;
    if (*(T*)slot != with)
        original = Patch(slot, with);
}

static std::wstring SettingsPath()
{
    wchar_t path[MAX_PATH];
    GetModuleFileNameW(g_module, path, MAX_PATH);
    std::wstring s = path;
    return s.substr(0, s.rfind(L'\\') + 1) + L"goatsense.ini";
}

static bool Remembered(int id) { return id >= PEOPLE && id != COMBO && id != MULTIPLIER; }

static void Load()
{
    std::map<std::string, std::string> v;
    std::ifstream in(SettingsPath().c_str());
    g_open = g_save = !in;
    for (std::string line; std::getline(in, line);)
        if (size_t eq = line.find('='); eq != std::string::npos)
            v[line.substr(0, eq)] = line.substr(eq + 1);
    auto key = [&](std::string name, int& k) { if (v.count(name)) k = std::clamp(atoi(v[name].c_str()), 0, 254); };
    for (int n = 0; n < TOGGLES; n++)
    {
        if (Remembered(n) && v.count(g_toggles[n].id))
            g_toggles[n].on = v[g_toggles[n].id] == "1";
        key(std::string(g_toggles[n].id) + " key", g_toggles[n].key);
    }
    for (auto& a : g_actions)
        key(std::string(a.id) + " key", a.key);
    for (auto& s : g_sliders)
        if (v.count(s.id))
            s.value = std::clamp((float)atof(v[s.id].c_str()), s.min, s.max);
    key("menu key", g_menuKey);
    key("panic key", g_panicKey);
    if (!g_menuKey)
        g_menuKey = VK_INSERT;
    key("accent", g_accent);
    g_accent = std::min<int>(g_accent, IM_ARRAYSIZE(g_accents) - 1);
}

static void Save()
{
    std::ofstream out(SettingsPath().c_str());
    for (int n = 0; n < TOGGLES; n++)
    {
        if (Remembered(n))
            out << g_toggles[n].id << '=' << g_toggles[n].on << '\n';
        out << g_toggles[n].id << " key=" << g_toggles[n].key << '\n';
    }
    for (auto& a : g_actions)
        out << a.id << " key=" << a.key << '\n';
    for (auto& s : g_sliders)
        out << s.id << '=' << s.value << '\n';
    out << "menu key=" << g_menuKey << "\npanic key=" << g_panicKey << "\naccent=" << g_accent << '\n';
}

#ifdef TESTING
#include "testing.h"
#endif

static ProcessEventFn g_viewportEvent, g_goatEvent;

static void __fastcall OnGoatEvent(Object* self, void*, Object* event, void* parms, void* result)
{
    g_goatEvent(self, event, parms, result);
    GoatEvent(self, event);
}

static void __fastcall OnViewportEvent(Object* self, void*, Object* event, void* parms, void* result)
{
    g_viewportEvent(self, event, parms, result);
    static Object* tick;
    if (!tick && event->Name() == "Tick")
        tick = event;
    if (event != tick)
        return;
    bool playing = Find(self);
    {
        std::lock_guard hold(g_lock);
        g_playing = playing;
        // Presses from the main menu or a loading screen should not go off later.
        if (!playing)
            g_queue.clear(), g_goatQueue.clear(), g_marks.clear();
    }
    if (!playing)
        return;
    if (g_world.goat)
        HookSlot(g_world.goat, at::ProcessEvent, g_goatEvent, (ProcessEventFn)OnGoatEvent);
#ifdef TESTING
    RunTests();
#endif
    Tick(*(float*)parms);
}

static bool g_ready;

static void FindViewport()
{
    auto& all = Objects();
    for (int n = 0; n < all.count; n++)
        if (Object* o = all.data[n]; o && o->Class() && !(Raw<uint32_t>(o, at::Flags) & 0x200) && o->Class()->Name() == "GGGameViewportClient")
        {
            HookSlot(o, at::ProcessEvent, g_viewportEvent, (ProcessEventFn)OnViewportEvent);
            g_ready = true;
            return;
        }
}

static void PressKey(int key)
{
    if (key == g_menuKey)
    {
        g_open = !g_open;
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

static decltype(&DispatchMessageW) g_dispatch;

// The game replaces its window procedure while starting, so messages are caught before they are handed out.
static LRESULT WINAPI OnDispatch(const MSG* m)
{
    static ULONGLONG next;
    if (!g_ready && GetTickCount64() > next)
        next = GetTickCount64() + 500, FindViewport();
    if (m->hwnd != g_window)
        return g_dispatch(m);
    int key = 0;
    if (m->message == WM_KEYDOWN || m->message == WM_SYSKEYDOWN)
        key = m->lParam & 1 << 30 ? 0 : (int)m->wParam;
    else if (m->message == WM_MBUTTONDOWN)
        key = VK_MBUTTON;
    else if (m->message == WM_XBUTTONDOWN)
        key = HIWORD(m->wParam) == XBUTTON1 ? VK_XBUTTON1 : VK_XBUTTON2;
    if (key && g_binding)
    {
        *g_binding = key == VK_ESCAPE ? 0 : key;
        g_binding = nullptr;
        g_save = true;
        return 0;
    }
    if (key)
        PressKey(key);
    if (key == g_menuKey)
        return 0;
    if (g_open && m->message >= WM_MOUSEFIRST && m->message <= WM_MOUSELAST)
    {
        {
            std::lock_guard hold(g_inputLock);
            if (m->message == WM_MOUSEWHEEL)
                g_input.push_back({ m->message, 0, GET_WHEEL_DELTA_WPARAM(m->wParam) / 120.f });
            else
                g_input.push_back({ m->message, (float)(short)LOWORD(m->lParam), (float)(short)HIWORD(m->lParam) });
        }
        // The game still gets button releases, or a button held while opening the menu would stick.
        if (m->message != WM_LBUTTONUP && m->message != WM_RBUTTONUP && m->message != WM_MBUTTONUP)
            return 0;
    }
    return g_dispatch(m);
}

static void Fonts()
{
    ImGuiIO& io = ImGui::GetIO();
    wchar_t windows[MAX_PATH];
    GetWindowsDirectoryW(windows, MAX_PATH);
    char path[MAX_PATH];
    WideCharToMultiByte(CP_UTF8, 0, (std::wstring(windows) + L"\\Fonts\\tahoma.ttf").c_str(), -1, path, MAX_PATH, nullptr, nullptr);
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

static void Draw(IDirect3DDevice9* device, const RECT* shown)
{
    static IDirect3DDevice9* started;
    IDirect3DSurface9* back;
    if (FAILED(device->GetBackBuffer(0, 0, D3DBACKBUFFER_TYPE_MONO, &back)))
        return;
    D3DSURFACE_DESC desc;
    back->GetDesc(&desc);
    // In a window the game can use just the corner of a larger picture.
    float width = (float)(shown ? shown->right : desc.Width), height = (float)(shown ? shown->bottom : desc.Height);
    g_aspect = width / height;
    float scale = std::clamp(floorf(height / 720.f * 4) / 4, 1.f, 4.f);
    if (!started)
    {
        ImGui::CreateContext();
        ImGui::GetIO().IniFilename = nullptr;
        ImGui::GetStyle().WindowBorderSize = 0;
        ImGui::GetStyle().WindowRounding = ImGui::GetStyle().ChildRounding = 0;
        ImGui::GetStyle().Colors[ImGuiCol_Text] = ImColor(IM_COL32(205, 205, 205, 255));
        ImGui::GetStyle().Colors[ImGuiCol_PopupBg] = ImColor(IM_COL32(24, 24, 24, 255));
        ImGui::GetStyle().Colors[ImGuiCol_ScrollbarBg] = ImColor(IM_COL32(30, 30, 30, 255));
        ImGui::GetStyle().Colors[ImGuiCol_ScrollbarGrab] = ImColor(IM_COL32(66, 66, 66, 255));
        ImGui::GetStyle().ScrollbarRounding = 0;
    }
    if (started != device)
    {
        if (started)
            ImGui_ImplDX9_Shutdown();
        ImGui_ImplDX9_Init(device);
    }
    if (started != device || scale != g_scale)
    {
        started = device;
        g_scale = scale;
        ImGui::GetStyle().ScrollbarSize = S(7);
        Fonts();
        ImGui_ImplDX9_InvalidateDeviceObjects();
    }

    ImGuiIO& io = ImGui::GetIO();
    RECT client;
    GetClientRect(g_window, &client);
    float sx = width / std::max<LONG>(client.right, 1), sy = height / std::max<LONG>(client.bottom, 1);
    {
        std::lock_guard hold(g_inputLock);
        for (auto& e : g_input)
        {
            if (e.message == WM_MOUSEWHEEL)
            {
                io.AddMouseWheelEvent(0, e.y);
                continue;
            }
            io.AddMousePosEvent(e.x * sx, e.y * sy);
            if (e.message == WM_LBUTTONDOWN || e.message == WM_LBUTTONDBLCLK || e.message == WM_LBUTTONUP)
                io.AddMouseButtonEvent(0, e.message != WM_LBUTTONUP);
            if (e.message == WM_RBUTTONDOWN || e.message == WM_RBUTTONDBLCLK || e.message == WM_RBUTTONUP)
                io.AddMouseButtonEvent(1, e.message != WM_RBUTTONUP);
        }
        g_input.clear();
    }
    static LARGE_INTEGER last, rate;
    LARGE_INTEGER now;
    QueryPerformanceCounter(&now);
    QueryPerformanceFrequency(&rate);
    io.DeltaTime = last.QuadPart ? std::clamp((float)(now.QuadPart - last.QuadPart) / rate.QuadPart, 0.0001f, 1.f) : 1 / 60.f;
    last = now;
    io.DisplaySize = { width, height };
    io.MouseDrawCursor = g_open;
    if (!g_open)
        g_binding = nullptr, io.AddMouseButtonEvent(0, false);

    ImGui_ImplDX9_NewFrame();
    ImGui::NewFrame();
    ImGui::PushFont(g_font);
    Overlay();
    if (g_open)
        Menu();
    ImGui::PopFont();
    ImGui::Render();
    if (g_save && !ImGui::IsMouseDown(0))
        g_save = false, Save();

    IDirect3DSurface9 *target = nullptr, *depth = nullptr;
    DWORD srgb, mask;
    device->GetRenderTarget(0, &target);
    device->GetDepthStencilSurface(&depth);
    device->GetRenderState(D3DRS_SRGBWRITEENABLE, &srgb);
    device->GetRenderState(D3DRS_COLORWRITEENABLE, &mask);
    device->SetRenderTarget(0, back);
    device->SetDepthStencilSurface(nullptr);
    device->SetRenderState(D3DRS_SRGBWRITEENABLE, FALSE);
    device->SetRenderState(D3DRS_COLORWRITEENABLE, 0xf);
    if (SUCCEEDED(device->BeginScene()))
    {
        ImGui_ImplDX9_RenderDrawData(ImGui::GetDrawData());
        device->EndScene();
    }
    device->SetRenderState(D3DRS_SRGBWRITEENABLE, srgb);
    device->SetRenderState(D3DRS_COLORWRITEENABLE, mask);
    device->SetRenderTarget(0, target);
    device->SetDepthStencilSurface(depth);
    if (target)
        target->Release();
    if (depth)
        depth->Release();
    back->Release();
}

using PresentFn = HRESULT(WINAPI*)(IDirect3DDevice9*, const RECT*, const RECT*, HWND, const RGNDATA*);
using ResetFn = HRESULT(WINAPI*)(IDirect3DDevice9*, D3DPRESENT_PARAMETERS*);
using CreateDeviceFn = HRESULT(WINAPI*)(IDirect3D9*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*, IDirect3DDevice9**);
static PresentFn g_present;
static ResetFn g_reset;
static CreateDeviceFn g_createDevice;

static HRESULT WINAPI OnPresent(IDirect3DDevice9* device, const RECT* from, const RECT* to, HWND window, const RGNDATA* dirty)
{
    Draw(device, from);
    return g_present(device, from, to, window, dirty);
}

static HRESULT WINAPI OnReset(IDirect3DDevice9* device, D3DPRESENT_PARAMETERS* how)
{
    // The device refuses to change resolution while any of our textures are left.
    if (ImGui::GetCurrentContext())
        ImGui_ImplDX9_InvalidateDeviceObjects();
    return g_reset(device, how);
}

static HRESULT WINAPI OnCreateDevice(IDirect3D9* d3d, UINT adapter, D3DDEVTYPE type, HWND focus, DWORD flags, D3DPRESENT_PARAMETERS* how, IDirect3DDevice9** device)
{
    HRESULT r = g_createDevice(d3d, adapter, type, focus, flags, how, device);
    HWND window = how->hDeviceWindow ? how->hDeviceWindow : focus;
    if (FAILED(r) || !window)
        return r;
    HookSlot(*device, 16, g_reset, (ResetFn)OnReset);
    HookSlot(*device, 17, g_present, (PresentFn)OnPresent);
    g_window = window;
    return r;
}

static decltype(&Direct3DCreate9) g_createD3d;
static decltype(&SetCursorPos) g_setCursorPos;
static decltype(&ClipCursor) g_clipCursor;
static decltype(&SetCursor) g_setCursor;

static IDirect3D9* WINAPI OnDirect3DCreate9(UINT version)
{
    IDirect3D9* d3d = g_createD3d(version);
    if (d3d)
        HookSlot(d3d, 16, g_createDevice, (CreateDeviceFn)OnCreateDevice);
    return d3d;
}

// The game keeps pulling the pointer to the middle of the window, which would make the menu unusable.
static BOOL WINAPI OnSetCursorPos(int x, int y) { return g_open || g_setCursorPos(x, y); }
static BOOL WINAPI OnClipCursor(const RECT* area) { return g_clipCursor(g_open ? nullptr : area); }
static HCURSOR WINAPI OnSetCursor(HCURSOR cursor) { return g_setCursor(g_open ? nullptr : cursor); }

using GetStateFn = HRESULT(WINAPI*)(IUnknown*, DWORD, void*);
using GetDataFn = HRESULT(WINAPI*)(IUnknown*, DWORD, DIDEVICEOBJECTDATA*, DWORD*, DWORD);
using CreateInputFn = HRESULT(WINAPI*)(IUnknown*, REFGUID, IUnknown**, IUnknown*);
static GetStateFn g_getState;
static GetDataFn g_getData;
static CreateInputFn g_createInput;

static HRESULT WINAPI OnGetState(IUnknown* device, DWORD size, void* state)
{
    HRESULT r = g_getState(device, size, state);
    if (g_open && device == g_mouse && SUCCEEDED(r))
        memset(state, 0, size);
    return r;
}

static HRESULT WINAPI OnGetData(IUnknown* device, DWORD size, DIDEVICEOBJECTDATA* data, DWORD* count, DWORD flags)
{
    HRESULT r = g_getData(device, size, data, count, flags);
    if (!g_open || device != g_mouse || FAILED(r) || !data)
        return r;
    DWORD kept = 0;
    for (DWORD n = 0; n < *count; n++)
        if (data[n].dwOfs >= DIMOFS_BUTTON0 && !(data[n].dwData & 0x80))
            data[kept++] = data[n];
    *count = kept;
    return r;
}

static HRESULT WINAPI OnCreateInput(IUnknown* input, REFGUID which, IUnknown** device, IUnknown* outer)
{
    HRESULT r = g_createInput(input, which, device, outer);
    if (SUCCEEDED(r) && IsEqualGUID(which, GUID_SysMouse))
    {
        g_mouse = *device;
        HookSlot(*device, 9, g_getState, (GetStateFn)OnGetState);
        HookSlot(*device, 10, g_getData, (GetDataFn)OnGetData);
    }
    return r;
}

extern "C" __declspec(dllexport) HRESULT WINAPI GoatDirectInput8Create(HINSTANCE instance, DWORD version, REFIID iid, void** out, IUnknown* outer)
{
    wchar_t path[MAX_PATH];
    GetSystemDirectoryW(path, MAX_PATH);
    static auto real = (decltype(&DirectInput8Create))GetProcAddress(LoadLibraryW((std::wstring(path) + L"\\dinput8.dll").c_str()), "DirectInput8Create");
    HRESULT r = real(instance, version, iid, out, outer);
    if (SUCCEEDED(r) && RightVersion())
        HookSlot(*out, 3, g_createInput, (CreateInputFn)OnCreateInput);
    return r;
}

template <class T> static void HookImport(const char* dll, const char* name, T& original, T with)
{
    auto base = (char*)GetModuleHandleW(nullptr);
    auto nt = (IMAGE_NT_HEADERS*)(base + ((IMAGE_DOS_HEADER*)base)->e_lfanew);
    auto d = (IMAGE_IMPORT_DESCRIPTOR*)(base + nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress);
    for (; d->Name; d++)
        if (!_stricmp(base + d->Name, dll))
            for (auto n = (IMAGE_THUNK_DATA*)(base + d->OriginalFirstThunk), f = (IMAGE_THUNK_DATA*)(base + d->FirstThunk); n->u1.AddressOfData; n++, f++)
                if (!IMAGE_SNAP_BY_ORDINAL(n->u1.Ordinal) && !strcmp((char*)((IMAGE_IMPORT_BY_NAME*)(base + n->u1.AddressOfData))->Name, name))
                    original = Patch(&f->u1.Function, with);
}

BOOL WINAPI DllMain(HINSTANCE module, DWORD reason, void*)
{
    if (reason != DLL_PROCESS_ATTACH)
        return TRUE;
    g_module = module;
    DisableThreadLibraryCalls(module);
    // Any other program or game version just gets the normal dinput8.
    if (!RightVersion())
        return TRUE;
    Load();
    HookImport("d3d9.dll", "Direct3DCreate9", g_createD3d, OnDirect3DCreate9);
    HookImport("user32.dll", "SetCursorPos", g_setCursorPos, OnSetCursorPos);
    HookImport("user32.dll", "ClipCursor", g_clipCursor, OnClipCursor);
    HookImport("user32.dll", "SetCursor", g_setCursor, OnSetCursor);
    HookImport("user32.dll", "DispatchMessageW", g_dispatch, OnDispatch);
    return TRUE;
}
