#include "state.h"
#include "version_forward.h"
#include "patch.h"
#include "menu.h"
#include <d3d9.h>
#include <shlobj.h>
#include <cmath>
#include "imgui_impl_dx9.h"
#include "imgui_impl_win32.h"

IMGUI_IMPL_API LRESULT ImGui_ImplWin32_WndProcHandler(HWND, UINT, WPARAM, LPARAM);

static HMODULE Self; static HWND Window; static WNDPROC OldProc; static bool Ready, Active, LettersSwallowed;
static std::wstring RealData, PatchedData;

template <class T> static T Swap(void** slot, T with) {
    DWORD old; VirtualProtect(slot, 4, PAGE_READWRITE, &old); void* was = *slot; *slot = (void*)with; VirtualProtect(slot, 4, old, &old); return (T)was;
}

static void Prepare() {
    static bool done; if (done) return; done = true;
    wchar_t local[MAX_PATH]; if (FAILED(SHGetFolderPathW(nullptr, CSIDL_LOCAL_APPDATA, nullptr, 0, local))) return;
    DataDir = std::wstring(local) + L"\\UnderSense"; PatchedData = DataDir + L"\\data.win";
    std::wstring mine = DataDir + L"\\UNDERTALE", real = std::wstring(local) + L"\\UNDERTALE"; CreateDirectoryW(DataDir.c_str(), nullptr);
    wchar_t exe[MAX_PATH]; GetModuleFileNameW(nullptr, exe, MAX_PATH); RealData = exe; RealData = RealData.substr(0, RealData.rfind(L'\\') + 1) + L"data.win";

    HRSRC r = FindResourceW(Self, MAKEINTRESOURCEW(1), RT_RCDATA);
    RealSaves = real; MySaves = mine;
    Active = r && PrepareData(RealData, PatchedData, (const uint8_t*)LockResource(LoadResource(Self, r)));
    if (!Active) { MessageBoxW(nullptr, L"UnderSense doesn't fit this version of Undertale, so the game starts without cheats.\n\nNothing in the game was changed.", L"UnderSense", MB_ICONINFORMATION); return; }
    if (GetFileAttributesW(mine.c_str()) == INVALID_FILE_ATTRIBUTES) CopySaves(real, mine);
    LoadConfig();
}

static bool IsData(const std::wstring& s) { size_t n = s.size(); return n >= 8 && !_wcsicmp(s.c_str() + n - 8, L"data.win") && (n == 8 || wcschr(L"\\/", s[n - 9])); }

static std::wstring Route(std::wstring s) {
    if (IsData(s)) { Prepare(); return Active ? PatchedData : s; }
    std::replace(s.begin(), s.end(), L'/', L'\\'); size_t p = 0; while ((p = s.find(L"\\\\", p ? p : 1)) != std::wstring::npos) s.erase(p, 1);
    Prepare(); size_t n = RealSaves.size(); if (Active && !_wcsnicmp(s.c_str(), RealSaves.c_str(), n) && (s.size() == n || s[n] == L'\\')) return MySaves + s.substr(n);
    return s;
}
static std::wstring Route(LPCSTR n) { wchar_t w[1024] = {}; MultiByteToWideChar(CP_ACP, 0, n, -1, w, 1023); return Route(std::wstring(w)); }

static HANDLE WINAPI MyCreateFileW(LPCWSTR n, DWORD a, DWORD s, LPSECURITY_ATTRIBUTES p, DWORD c, DWORD f, HANDLE t) { return CreateFileW(n ? Route(std::wstring(n)).c_str() : n, a, s, p, c, f, t); }
static HANDLE WINAPI MyCreateFileA(LPCSTR n, DWORD a, DWORD s, LPSECURITY_ATTRIBUTES p, DWORD c, DWORD f, HANDLE t) { return n ? CreateFileW(Route(n).c_str(), a, s, p, c, f, t) : CreateFileA(n, a, s, p, c, f, t); }
static BOOL WINAPI MyDeleteFileW(LPCWSTR n) { return DeleteFileW(Route(std::wstring(n)).c_str()); }
static BOOL WINAPI MyDeleteFileA(LPCSTR n) { return DeleteFileW(Route(n).c_str()); }
static DWORD WINAPI MyGetFileAttributesW(LPCWSTR n) { return GetFileAttributesW(Route(std::wstring(n)).c_str()); }
static DWORD WINAPI MyGetFileAttributesA(LPCSTR n) { return GetFileAttributesW(Route(n).c_str()); }
static BOOL WINAPI MyRemoveDirectoryW(LPCWSTR n) { return RemoveDirectoryW(Route(std::wstring(n)).c_str()); }
static BOOL WINAPI MyRemoveDirectoryA(LPCSTR n) { return RemoveDirectoryW(Route(n).c_str()); }
static BOOL WINAPI MyCreateDirectoryW(LPCWSTR n, LPSECURITY_ATTRIBUTES a) { return CreateDirectoryW(Route(std::wstring(n)).c_str(), a); }
static BOOL WINAPI MyCreateDirectoryA(LPCSTR n, LPSECURITY_ATTRIBUTES a) { return CreateDirectoryW(Route(n).c_str(), a); }
static HANDLE WINAPI MyFindFirstFileA(LPCSTR n, LPWIN32_FIND_DATAA d) { char a[MAX_PATH * 2]; WideCharToMultiByte(CP_ACP, 0, Route(n).c_str(), -1, a, sizeof a, nullptr, nullptr); return FindFirstFileA(a, d); }
static BOOL WINAPI MyMoveFileA(LPCSTR a, LPCSTR b) { return MoveFileW(Route(a).c_str(), Route(b).c_str()); }
static BOOL WINAPI MySetFileAttributesW(LPCWSTR n, DWORD a) { return SetFileAttributesW(Route(std::wstring(n)).c_str(), a); }
static HANDLE WINAPI MyFindFirstFileW(LPCWSTR n, LPWIN32_FIND_DATAW d) { return FindFirstFileW(Route(std::wstring(n)).c_str(), d); }

static void Pressed(int key, bool down) {
    if (down && key == MenuKey) { Open = !Open; if (!Open) SaveConfig(); return; }
    for (auto& [i, b] : Binds) if (b.key == key) { if (b.hold) G[i] = down; else if (down) { G[i] = !G[i]; Say(std::string(OptName(i)) + (G[i] ? " on" : " off")); } }
    for (int i = 0; i < A_COUNT; i++) if (down && ActBinds[i].key == key) Do((Act)i);
}

static LRESULT CALLBACK MyProc(HWND w, UINT m, WPARAM a, LPARAM b) {
    int key = 0; bool down = m == WM_KEYDOWN || m == WM_SYSKEYDOWN || m == WM_MBUTTONDOWN || m == WM_XBUTTONDOWN;
    if (m == WM_KEYDOWN || m == WM_SYSKEYDOWN || m == WM_KEYUP || m == WM_SYSKEYUP) key = (int)a;
    if (m == WM_MBUTTONDOWN || m == WM_MBUTTONUP) key = VK_MBUTTON;
    if (m == WM_XBUTTONDOWN || m == WM_XBUTTONUP) key = HIWORD(a) == 1 ? VK_XBUTTON1 : VK_XBUTTON2;
    bool repeat = m == WM_KEYDOWN && (b & (1 << 30));
    if (Ready) {
        if (key && down && Waiting) { GotKey(key); return 0; }
        ImGui_ImplWin32_WndProcHandler(w, m, a, b);
        if (Open && ImGui::GetIO().WantTextInput && (m == WM_KEYDOWN || m == WM_CHAR)) return 0;
        if (key && !repeat) Pressed(key, down);
        if (Open && ImGui::GetIO().WantCaptureMouse && m >= WM_LBUTTONDOWN && m <= WM_MOUSEWHEEL) return 0;
    }
    if (m == WM_KILLFOCUS) for (auto& [i, bind] : Binds) if (bind.hold) G[i] = 0;
    if (m == WM_DESTROY || m == WM_CLOSE) SaveConfig();
    return IsWindowUnicode(w) ? CallWindowProcW(OldProc, w, m, a, b) : CallWindowProcA(OldProc, w, m, a, b);
}

#ifdef US_TEST
#include "../test/remote.h"
#else
static void Remote() {}
#endif

static void Draw(IDirect3DDevice9* d) {
    IDirect3DSurface9 *back = nullptr, *was = nullptr; if (!Active || FAILED(d->GetBackBuffer(0, 0, D3DBACKBUFFER_TYPE_MONO, &back))) return;
    D3DSURFACE_DESC size; back->GetDesc(&size);
    if (!Ready) {
        D3DDEVICE_CREATION_PARAMETERS c; d->GetCreationParameters(&c); Window = c.hFocusWindow; IDirect3DSwapChain9* s; D3DPRESENT_PARAMETERS pp;
        if (SUCCEEDED(d->GetSwapChain(0, &s))) { if (SUCCEEDED(s->GetPresentParameters(&pp)) && pp.hDeviceWindow) Window = pp.hDeviceWindow; s->Release(); }
        ImGui::CreateContext(); ImGui::GetIO().IniFilename = nullptr; ImGui::GetIO().ConfigFlags |= ImGuiConfigFlags_NoMouseCursorChange;
        ImGui_ImplWin32_Init(Window); ImGui_ImplDX9_Init(d); MenuInit();
        OldProc = IsWindowUnicode(Window) ? (WNDPROC)SetWindowLongW(Window, GWL_WNDPROC, (LONG)MyProc) : (WNDPROC)SetWindowLongA(Window, GWL_WNDPROC, (LONG)MyProc);
        Ready = true;
    }
    ImGui_ImplDX9_NewFrame(); ImGui_ImplWin32_NewFrame();
    ImGuiIO& io = ImGui::GetIO(); RECT c; GetClientRect(Window, &c); POINT p; GetCursorPos(&p); ScreenToClient(Window, &p);
    float sx = c.right ? size.Width / (float)c.right : 1, sy = c.bottom ? size.Height / (float)c.bottom : 1;
    io.DisplaySize = ImVec2((float)size.Width, (float)size.Height); io.AddMousePosEvent(p.x * sx, p.y * sy); io.MouseDrawCursor = Open;
    Remote(); ImGui::NewFrame(); DrawAll(); ImGui::EndFrame(); ImGui::Render();
    d->GetRenderTarget(0, &was); d->SetRenderTarget(0, back);
    if (SUCCEEDED(d->BeginScene())) { ImGui_ImplDX9_RenderDrawData(ImGui::GetDrawData()); d->EndScene(); }
    if (was) { d->SetRenderTarget(0, was); was->Release(); } back->Release();
}

typedef HRESULT(WINAPI* PresentFn)(IDirect3DDevice9*, const RECT*, const RECT*, HWND, const RGNDATA*);
typedef HRESULT(WINAPI* SwapFn)(IDirect3DSwapChain9*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD);
typedef HRESULT(WINAPI* ResetFn)(IDirect3DDevice9*, D3DPRESENT_PARAMETERS*);
typedef HRESULT(WINAPI* DeviceFn)(IDirect3D9*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*, IDirect3DDevice9**);
static PresentFn OldPresent; static SwapFn OldSwap; static ResetFn OldReset; static DeviceFn OldDevice; static decltype(&Direct3DCreate9) RealCreate; static decltype(&Direct3DCreate9Ex) RealCreateEx;
static HRESULT(WINAPI* OldPresentEx)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD); static HRESULT(WINAPI* OldResetEx)(IDirect3DDevice9Ex*, D3DPRESENT_PARAMETERS*, D3DDISPLAYMODEEX*);
static HRESULT(WINAPI* OldDeviceEx)(IDirect3D9Ex*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*, D3DDISPLAYMODEEX*, IDirect3DDevice9Ex**); static bool Inside;

static HRESULT WINAPI MyPresent(IDirect3DDevice9* d, const RECT* a, const RECT* b, HWND w, const RGNDATA* r) { Draw(d); Inside = true; HRESULT h = OldPresent(d, a, b, w, r); Inside = false; return h; }
static HRESULT WINAPI MySwap(IDirect3DSwapChain9* s, const RECT* a, const RECT* b, HWND w, const RGNDATA* r, DWORD f) {
    IDirect3DDevice9* d; if (!Inside && SUCCEEDED(s->GetDevice(&d))) { Draw(d); d->Release(); } return OldSwap(s, a, b, w, r, f);
}
static HRESULT WINAPI MyReset(IDirect3DDevice9* d, D3DPRESENT_PARAMETERS* p) { if (Ready) ImGui_ImplDX9_InvalidateDeviceObjects(); return OldReset(d, p); }
static void HookDevice(IDirect3DDevice9* d) {
    void** v = *(void***)d; OldReset = Swap(v + 16, MyReset); OldPresent = Swap(v + 17, MyPresent);
    IDirect3DSwapChain9* s; if (SUCCEEDED(d->GetSwapChain(0, &s))) { OldSwap = Swap(*(void***)s + 3, MySwap); s->Release(); }
}
static HRESULT WINAPI MyDevice(IDirect3D9* o, UINT n, D3DDEVTYPE t, HWND w, DWORD f, D3DPRESENT_PARAMETERS* p, IDirect3DDevice9** out) {
    HRESULT h = OldDevice(o, n, t, w, f, p, out); if (SUCCEEDED(h) && out && *out && !OldPresent) HookDevice(*out); return h;
}
static HRESULT WINAPI MyPresentEx(IDirect3DDevice9Ex* d, const RECT* a, const RECT* b, HWND w, const RGNDATA* r, DWORD f) { Draw(d); Inside = true; HRESULT h = OldPresentEx(d, a, b, w, r, f); Inside = false; return h; }
static HRESULT WINAPI MyResetEx(IDirect3DDevice9Ex* d, D3DPRESENT_PARAMETERS* p, D3DDISPLAYMODEEX* m) { if (Ready) ImGui_ImplDX9_InvalidateDeviceObjects(); return OldResetEx(d, p, m); }
static HRESULT WINAPI MyDeviceEx(IDirect3D9Ex* o, UINT n, D3DDEVTYPE t, HWND w, DWORD f, D3DPRESENT_PARAMETERS* p, D3DDISPLAYMODEEX* m, IDirect3DDevice9Ex** out) {
    HRESULT h = OldDeviceEx(o, n, t, w, f, p, m, out); if (FAILED(h) || !out || !*out || OldPresentEx) return h;
    if (!OldPresent) HookDevice(*out); void** v = *(void***)*out; OldPresentEx = Swap(v + 121, MyPresentEx); OldResetEx = Swap(v + 132, MyResetEx); return h;
}
static HRESULT WINAPI MyCreateEx(UINT v, IDirect3D9Ex** out) {
    HRESULT h = RealCreateEx(v, out); if (SUCCEEDED(h) && !OldDeviceEx) { OldDeviceEx = Swap(*(void***)*out + 20, MyDeviceEx); OldDevice = Swap(*(void***)*out + 16, MyDevice); } return h;
}
static IDirect3D9* WINAPI MyCreate(UINT v) { IDirect3D9* o = RealCreate(v); if (o && !OldDevice) OldDevice = Swap(*(void***)o + 16, MyDevice); return o; }

static FARPROC WINAPI MyProcAddress(HMODULE m, LPCSTR n) {
    FARPROC p = GetProcAddress(m, n); if (p && HIWORD(n) && !strcmp(n, "Direct3DCreate9")) { RealCreate = (decltype(RealCreate))(void*)p; return (FARPROC)(void*)MyCreate; }
    if (p && HIWORD(n) && !strcmp(n, "Direct3DCreate9Ex")) { RealCreateEx = (decltype(RealCreateEx))(void*)p; return (FARPROC)(void*)MyCreateEx; }
    return p;
}

static void Hook(const char* name, void* with) {
    auto base = (BYTE*)GetModuleHandleW(nullptr); auto nt = (IMAGE_NT_HEADERS*)(base + ((IMAGE_DOS_HEADER*)base)->e_lfanew);
    auto d = (IMAGE_IMPORT_DESCRIPTOR*)(base + nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress);
    for (; d->Name; d++) {
        auto names = (IMAGE_THUNK_DATA*)(base + d->OriginalFirstThunk), slots = (IMAGE_THUNK_DATA*)(base + d->FirstThunk);
        for (; d->OriginalFirstThunk && names->u1.AddressOfData; names++, slots++)
            if (!IMAGE_SNAP_BY_ORDINAL(names->u1.Ordinal) && !strcmp(((IMAGE_IMPORT_BY_NAME*)(base + names->u1.AddressOfData))->Name, name)) Swap((void**)&slots->u1.Function, with);
    }
}

extern "C" {
double us_get(double i) { int n = (int)i; if (n == O_speed) return G[O_slowon] ? G[O_slowset] : G[O_speedon] ? G[O_speedset] : 1; return n >= 0 && n < 256 ? G[n] : 0; }
double us_set(double i, double v) { int n = (int)i; if (n >= 0 && n < 256) G[n] = v; return 0; }
double us_text(double i, const char* s) { Texts[(int)i] = s; return 0; }
double us_box(double a, double b, double c, double d, double k) { Boxes.push_back({ (float)a, (float)b, (float)c, (float)d, (int)k }); return 0; }
double us_label(const char* s) { if (!Boxes.empty()) { Boxes.back().label = s; Boxes.back().hp = G[210]; Boxes.back().max = G[211]; } return 0; }
double us_command() { if (Orders.empty()) return 0; Order o = Orders.front(); Orders.pop_front(); G[O_arg1] = o.a; G[O_arg2] = o.b; return o.id; }
double us_frame() { Boxes.clear(); return 0; }
}

BOOL WINAPI DllMain(HINSTANCE self, DWORD why, LPVOID) {
    if (why != DLL_PROCESS_ATTACH) return TRUE;
    Self = self; DisableThreadLibraryCalls(self); LoadRealVersion();
    wchar_t exe[MAX_PATH]; GetModuleFileNameW(nullptr, exe, MAX_PATH); if (_wcsicmp(wcsrchr(exe, L'\\') + 1, L"UNDERTALE.exe")) return TRUE;
    Hook("GetProcAddress", (void*)MyProcAddress);
#define H(n) Hook(#n, (void*)My##n);
    H(CreateFileW) H(CreateFileA) H(DeleteFileW) H(DeleteFileA) H(GetFileAttributesW) H(GetFileAttributesA) H(RemoveDirectoryW) H(RemoveDirectoryA) H(CreateDirectoryW) H(CreateDirectoryA) H(FindFirstFileW) H(FindFirstFileA) H(MoveFileA) H(SetFileAttributesW)
#undef H
    return TRUE;
}
