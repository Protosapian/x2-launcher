#include "proxy.h"
#include "menu.h"
#include "imgui_impl_dx11.h"
#include "imgui_impl_dx12.h"
#include <d3d11.h>
#include <d3d12.h>
#include <dxgi1_4.h>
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
static HRESULT(WINAPI* g_makeFactory)(REFIID, void**);
static HRESULT(WINAPI* g_makeFactory1)(REFIID, void**);
static HRESULT(WINAPI* g_makeFactory2)(UINT, REFIID, void**);
static HRESULT(WINAPI* g_makeChain)(IDXGIFactory*, IUnknown*, DXGI_SWAP_CHAIN_DESC*, IDXGISwapChain**);
static HRESULT(WINAPI* g_makeChainFor)(IDXGIFactory2*, IUnknown*, HWND, const DXGI_SWAP_CHAIN_DESC1*, const DXGI_SWAP_CHAIN_FULLSCREEN_DESC*, IDXGIOutput*, IDXGISwapChain1**);
static HRESULT(WINAPI* g_present)(IDXGISwapChain*, UINT, UINT);
static HRESULT(WINAPI* g_present1)(IDXGISwapChain1*, UINT, UINT, const DXGI_PRESENT_PARAMETERS*);
static ID3D12CommandQueue* g_commands;

static std::string Beside(const char* name)
{
    char path[MAX_PATH];
    GetModuleFileNameA(g_self, path, MAX_PATH);
    return std::string(path, strrchr(path, '\\') + 1) + name;
}
// Kept short on purpose: it's what the user can send when something doesn't show up.
static void Log(const char* text)
{
    static bool started;
    if (FILE* f = fopen(Beside("libertysense.log").c_str(), started ? "a" : "w"))
        fprintf(f, "%s\n", text), fclose(f);
    started = true;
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

static void Draw12(IDXGISwapChain* chain, ID3D12Device* device, const DXGI_SWAP_CHAIN_DESC& desc)
{
    constexpr int kFrames = 4;
    static ID3D12Device* ready;
    static ID3D12DescriptorHeap *targets, *textures;
    static ID3D12CommandAllocator* allocators[kFrames];
    static ID3D12GraphicsCommandList* list;
    static ID3D12Fence* fence;
    static HANDLE signal;
    static UINT64 done[kFrames], count;
    if (!g_commands || (ready && ready != device))
        return;
    if (!ready)
    {
        D3D12_DESCRIPTOR_HEAP_DESC heap = { D3D12_DESCRIPTOR_HEAP_TYPE_RTV, kFrames, D3D12_DESCRIPTOR_HEAP_FLAG_NONE, 0 };
        device->CreateDescriptorHeap(&heap, IID_PPV_ARGS(&targets));
        heap = { D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV, 1, D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE, 0 };
        device->CreateDescriptorHeap(&heap, IID_PPV_ARGS(&textures));
        for (auto& a : allocators)
            device->CreateCommandAllocator(D3D12_COMMAND_LIST_TYPE_DIRECT, IID_PPV_ARGS(&a));
        device->CreateCommandList(0, D3D12_COMMAND_LIST_TYPE_DIRECT, allocators[0], nullptr, IID_PPV_ARGS(&list));
        device->CreateFence(0, D3D12_FENCE_FLAG_NONE, IID_PPV_ARGS(&fence));
        if (!targets || !textures || !list || !fence)
            return;
        list->Close();
        signal = CreateEventW(nullptr, false, false, nullptr);
        Start(), Log("drawing with DirectX 12");
        ImGui_ImplDX12_InitInfo info;
        info.Device = device, info.CommandQueue = g_commands, info.NumFramesInFlight = kFrames, info.RTVFormat = desc.BufferDesc.Format, info.SrvDescriptorHeap = textures;
        info.LegacySingleSrvCpuDescriptor = textures->GetCPUDescriptorHandleForHeapStart();
        info.LegacySingleSrvGpuDescriptor = textures->GetGPUDescriptorHandleForHeapStart();
        ImGui_ImplDX12_Init(&info);
        ready = device;
    }
    IDXGISwapChain3* chain3;
    if (FAILED(chain->QueryInterface(IID_PPV_ARGS(&chain3))))
        return;
    ID3D12Resource* back = nullptr;
    chain3->GetBuffer(chain3->GetCurrentBackBufferIndex(), IID_PPV_ARGS(&back));
    chain3->Release();
    if (!back)
        return;
    int n = count++ % kFrames;
    if (fence->GetCompletedValue() < done[n])
        fence->SetEventOnCompletion(done[n], signal), WaitForSingleObject(signal, 1000);
    if (Resize((float)desc.BufferDesc.Height))
    {
        // The old font picture may still be in use by the last frames.
        fence->SetEventOnCompletion(count - 1, signal), WaitForSingleObject(signal, 1000);
        ImGui_ImplDX12_InvalidateDeviceObjects();
    }
    ImGui_ImplDX12_NewFrame();
    Frame(desc.OutputWindow, (float)desc.BufferDesc.Width, (float)desc.BufferDesc.Height);
    auto target = targets->GetCPUDescriptorHandleForHeapStart();
    target.ptr += n * device->GetDescriptorHandleIncrementSize(D3D12_DESCRIPTOR_HEAP_TYPE_RTV);
    device->CreateRenderTargetView(back, nullptr, target);
    allocators[n]->Reset();
    list->Reset(allocators[n], nullptr);
    D3D12_RESOURCE_BARRIER barrier = {};
    barrier.Transition = { back, D3D12_RESOURCE_BARRIER_ALL_SUBRESOURCES, D3D12_RESOURCE_STATE_PRESENT, D3D12_RESOURCE_STATE_RENDER_TARGET };
    list->ResourceBarrier(1, &barrier);
    list->OMSetRenderTargets(1, &target, false, nullptr);
    list->SetDescriptorHeaps(1, &textures);
    ImGui_ImplDX12_RenderDrawData(ImGui::GetDrawData(), list);
    std::swap(barrier.Transition.StateBefore, barrier.Transition.StateAfter);
    list->ResourceBarrier(1, &barrier);
    list->Close();
    ID3D12CommandList* lists[] = { list };
    g_commands->ExecuteCommandLists(1, lists);
    g_commands->Signal(fence, done[n] = count);
    back->Release();
}

static void Draw(IDXGISwapChain* chain, UINT flags)
{
    DXGI_SWAP_CHAIN_DESC desc;
    if (flags & DXGI_PRESENT_TEST || FAILED(chain->GetDesc(&desc)) || desc.BufferDesc.Width < 300 || desc.BufferDesc.Height < 200)
        return;
    if (g_window && desc.OutputWindow != g_window && IsWindow(g_window))
        return;
    std::lock_guard hold(g_lock);
    ID3D11Device* eleven = nullptr;
    ID3D12Device* twelve = nullptr;
    if (SUCCEEDED(chain->GetDevice(IID_PPV_ARGS(&eleven))))
        Draw11(chain, eleven, desc), eleven->Release();
    else if (SUCCEEDED(chain->GetDevice(IID_PPV_ARGS(&twelve))))
        Draw12(chain, twelve, desc), twelve->Release();
}
static HRESULT WINAPI OnPresent(IDXGISwapChain* chain, UINT sync, UINT flags)
{
    Draw(chain, flags);
    return g_present(chain, sync, flags);
}
static HRESULT WINAPI OnPresent1(IDXGISwapChain1* chain, UINT sync, UINT flags, const DXGI_PRESENT_PARAMETERS* p)
{
    Draw(chain, flags);
    return g_present1(chain, sync, flags, p);
}

template <class T> static void Slot(void* object, int n, T* mine, T** old)
{
    void** table = *(void***)object;
    if (table[n] == (void*)mine)
        return;
    DWORD was;
    VirtualProtect(table + n, 8, PAGE_EXECUTE_READWRITE, &was);
    *old = (T*)table[n], table[n] = (void*)mine;
    VirtualProtect(table + n, 8, was, &was);
}
static void Watch(IUnknown* device, IDXGISwapChain* chain)
{
    // For DirectX 12 the "device" is the queue the game draws with.
    ID3D12CommandQueue* commands;
    if (SUCCEEDED(device->QueryInterface(IID_PPV_ARGS(&commands))))
        g_commands = commands;
    Slot(chain, 8, OnPresent, &g_present);
    IDXGISwapChain1* chain1;
    if (SUCCEEDED(chain->QueryInterface(IID_PPV_ARGS(&chain1))))
        Slot(chain1, 22, OnPresent1, &g_present1), chain1->Release();
}
static HRESULT WINAPI OnMakeChain(IDXGIFactory* f, IUnknown* device, DXGI_SWAP_CHAIN_DESC* desc, IDXGISwapChain** chain)
{
    HRESULT r = g_makeChain(f, device, desc, chain);
    if (SUCCEEDED(r) && chain && *chain)
        Watch(device, *chain);
    return r;
}
static HRESULT WINAPI OnMakeChainFor(IDXGIFactory2* f, IUnknown* device, HWND window, const DXGI_SWAP_CHAIN_DESC1* desc, const DXGI_SWAP_CHAIN_FULLSCREEN_DESC* full, IDXGIOutput* output, IDXGISwapChain1** chain)
{
    HRESULT r = g_makeChainFor(f, device, window, desc, full, output, chain);
    if (SUCCEEDED(r) && chain && *chain)
        Watch(device, *chain);
    return r;
}
static HRESULT Factory(HRESULT r, void** factory)
{
    if (FAILED(r) || !factory || !*factory)
        return r;
    IDXGIFactory* f;
    if (SUCCEEDED(((IUnknown*)*factory)->QueryInterface(IID_PPV_ARGS(&f))))
        Slot(f, 10, OnMakeChain, &g_makeChain), f->Release();
    IDXGIFactory2* f2;
    if (SUCCEEDED(((IUnknown*)*factory)->QueryInterface(IID_PPV_ARGS(&f2))))
        Slot(f2, 15, OnMakeChainFor, &g_makeChainFor), f2->Release();
    return r;
}
static HRESULT WINAPI OnMakeFactory(REFIID id, void** f) { return Factory(g_makeFactory(id, f), f); }
static HRESULT WINAPI OnMakeFactory1(REFIID id, void** f) { return Factory(g_makeFactory1(id, f), f); }
static HRESULT WINAPI OnMakeFactory2(UINT flags, REFIID id, void** f) { return Factory(g_makeFactory2(flags, id, f), f); }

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
    bool one = PatchImport(game, "dxgi.dll", "CreateDXGIFactory", (void*)OnMakeFactory, (void**)&g_makeFactory);
    bool two = PatchImport(game, "dxgi.dll", "CreateDXGIFactory1", (void*)OnMakeFactory1, (void**)&g_makeFactory1);
    bool three = PatchImport(game, "dxgi.dll", "CreateDXGIFactory2", (void*)OnMakeFactory2, (void**)&g_makeFactory2);
    Log(one || two || three ? "found the game's graphics" : "couldn't find the game's graphics");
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
