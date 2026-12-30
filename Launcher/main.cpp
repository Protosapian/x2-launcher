#include "update.h"
#include <d3d11.h>
#include <dwmapi.h>
#include <windowsx.h>
#include <algorithm>
#include <functional>
#include "imgui.h"
#include "imgui_internal.h"
#include "imgui_impl_win32.h"
#include "imgui_impl_dx11.h"
#define STB_IMAGE_IMPLEMENTATION
#define STBI_ONLY_JPEG
#include "stb_image.h"
IMGUI_IMPL_API LRESULT ImGui_ImplWin32_WndProcHandler(HWND, UINT, WPARAM, LPARAM);

static ID3D11Device* dev; static ID3D11DeviceContext* ctx; static IDXGISwapChain* sc; static ID3D11RenderTargetView* rt;
static HWND wnd; static float K = 1; static std::atomic<bool> quit{ false }; static int hot = 3;
static ImFont* fText, * fBold, * fBig;
static constexpr float WW = 900, HH = 590, SIDE = 92;
static const char* VERSION = "1.20";
struct Theme { const char* name; ImU32 accent; ImVec4 tint; ImU32 line[3]; };
static const Theme THEMES[] = {
    { "Skeet", IM_COL32(159, 202, 43, 255), { 1, 1, 1, 1 }, { IM_COL32(55, 177, 218, 255), IM_COL32(204, 70, 205, 255), IM_COL32(204, 227, 54, 255) } },
    { "Ice", IM_COL32(90, 190, 255, 255), { .82f, .98f, 1.25f, 1 }, { IM_COL32(40, 90, 200, 255), IM_COL32(90, 190, 255, 255), IM_COL32(210, 245, 255, 255) } },
    { "Blood", IM_COL32(235, 70, 70, 255), { 1.25f, .88f, .88f, 1 }, { IM_COL32(90, 10, 20, 255), IM_COL32(235, 50, 50, 255), IM_COL32(255, 140, 60, 255) } },
    { "Grape", IM_COL32(176, 120, 255, 255), { 1.08f, .9f, 1.28f, 1 }, { IM_COL32(80, 60, 220, 255), IM_COL32(176, 100, 255, 255), IM_COL32(255, 110, 200, 255) } },
    { "Pink", IM_COL32(255, 125, 185, 255), { 1.2f, .92f, 1.06f, 1 }, { IM_COL32(255, 90, 140, 255), IM_COL32(255, 160, 210, 255), IM_COL32(190, 130, 255, 255) } },
    { "Gold", IM_COL32(240, 190, 70, 255), { 1.15f, 1.04f, .84f, 1 }, { IM_COL32(150, 90, 20, 255), IM_COL32(240, 190, 70, 255), IM_COL32(255, 240, 170, 255) } },
};
static const ImU32 FINE = IM_COL32(159, 202, 43, 255); static int theme = 0; static ImU32 GREEN = THEMES[0].accent;

static std::mutex lock; static std::map<string, State> States; static std::map<string, int> Picks; static std::atomic<bool> scanning{ false }, ready{ false }; static std::map<string, ID3D11ShaderResourceView*> Art;
static bool hello = false; static int tab = 0, sel[3]{}; static Update New; static bool offer = false; static const char* SECTION[] = { "cheats", "mods", "games" }, * SOURCE = "https://github.com/Protosapian/x2-launcher/tree/source/";

static void Scan(bool full) {
    if (scanning.exchange(true)) return;
    std::thread([full] {
        if (full) { FindSteam(); FindInstances(); }
        std::map<string, State> r; for (auto& i : Items) r[i.id] = Look(i);
        { std::lock_guard g(lock); States = r; } ready = true; scanning = false; PostMessageW(wnd, WM_APP, 0, 0);
    }).detach();
}
static void Do(const Item& it, State s, const char* text, std::function<string(const Item&, const State&)> f) {
    if (J.busy.exchange(true)) return; J.part = 0; J.Say(it.id, text);
    std::thread([it, s, f] {
        CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED); try { string t = f(it, s); J.Say(it.id, t); } catch (const std::exception& e) { J.Say(it.id, e.what(), true); if (IsIconic(wnd)) ShowWindow(wnd, SW_RESTORE); }
        State n = Look(it); { std::lock_guard g(lock); States[it.id] = n; } J.busy = false; PostMessageW(wnd, WM_APP, 0, 0);
    }).detach();
}

static void UpdateLauncher() {
    if (J.busy.exchange(true)) return; J.part = .01f; J.Say("launcher", "Downloading...");
    std::thread([u = New] {
        try { Apply(u); ShellExecuteW(nullptr, L"open", (Home / "x2.exe").c_str(), L"--updated", Home.c_str(), SW_SHOWNORMAL); quit = true; } catch (const std::exception& e) { J.Say("launcher", e.what(), true); }
        J.busy = false; PostMessageW(wnd, WM_APP, 0, 0);
    }).detach();
}
static void UpdateInstalled() {
    while (!ready || J.busy.exchange(true)) Sleep(50); std::map<string, State> st; { std::lock_guard g(lock); st = States; } CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    for (auto& it : Items) {
        State s = st[it.id]; bool jar = it["kind"] == "jar"; if (jar && (s.profiles.empty() || s.profiles[0].jar.empty())) continue;
        string have = jar ? s.profiles[0].have : s.have; if (!(jar ? s.profiles[0].on : s.installed && s.on) || it["kind"] == "zip" || have.empty() || s.source.empty() || Compare(have, s.offer) >= 0) continue;
        J.part = 0; J.Say(it.id, "Updating..."); try { J.Say(it.id, Install(it, s)); } catch (const std::exception& e) { J.Say(it.id, e.what(), true); }
    }
    J.busy = false; Scan(false);
}

static ID3D11ShaderResourceView* Picture(const string& id) {
    if (auto i = Art.find(id); i != Art.end()) return i->second;
    ID3D11ShaderResourceView* v = nullptr; std::ifstream f(Home / "art" / (id + ".jpg"), std::ios::binary); string b((std::istreambuf_iterator<char>(f)), {}); int w, h, n;
    if (stbi_uc* p = b.empty() ? nullptr : stbi_load_from_memory((stbi_uc*)b.data(), (int)b.size(), &w, &h, &n, 4)) {
        D3D11_TEXTURE2D_DESC d{}; d.Width = w; d.Height = h; d.MipLevels = d.ArraySize = 1; d.Format = DXGI_FORMAT_R8G8B8A8_UNORM; d.SampleDesc.Count = 1; d.BindFlags = D3D11_BIND_SHADER_RESOURCE; D3D11_SUBRESOURCE_DATA s{ p, (UINT)w * 4 }; ID3D11Texture2D* t;
        if (SUCCEEDED(dev->CreateTexture2D(&d, &s, &t))) { dev->CreateShaderResourceView(t, nullptr, &v); t->Release(); } stbi_image_free(p);
    }
    return Art[id] = v;
}

static ImDrawList* D;
static ImVec2 P(float x, float y) { return { floorf(x * K), floorf(y * K) }; }
static ImU32 G(int g, int a = 255) { ImVec4 t = g < 70 ? THEMES[theme].tint : ImVec4(1, 1, 1, 1); return IM_COL32((int)(g * t.x), (int)(g * t.y), (int)(g * t.z), a); }
static ImU32 Dim(ImU32 c) { return IM_COL32((c & 255) * 7 / 10, (c >> 8 & 255) * 7 / 10, (c >> 16 & 255) * 7 / 10, 255); }
static void SetTheme(int i) { theme = i; GREEN = THEMES[i].accent; }
static void Box(float x, float y, float w, float h, ImU32 c) { D->AddRectFilled(P(x, y), P(x + w, y + h), c); }
static void Fade(float x, float y, float w, float h, int a, int b) { D->AddRectFilledMultiColor(P(x, y), P(x + w, y + h), G(a), G(a), G(b), G(b)); }
static float Wide(const char* t, ImFont* f = nullptr) { f = f ? f : fText; return f->CalcTextSizeA(f->FontSize, 9999, 0, t).x / K; }
static void Text(float x, float y, ImU32 c, const char* t, ImFont* f = nullptr) { f = f ? f : fText; D->AddText(f, f->FontSize, P(x, y), c, t); }
static float Wrap(float x, float y, float w, ImU32 c, const string& t) { D->AddText(fText, fText->FontSize, P(x, y), c, t.c_str(), nullptr, w * K); return fText->CalcTextSizeA(fText->FontSize, 9999, w * K, t.c_str()).y / K; }
static bool Hit(const char* id, float x, float y, float w, float h, bool* over = nullptr, bool* down = nullptr) { ImGui::SetCursorScreenPos(P(x, y)); bool r = ImGui::InvisibleButton(id, { w * K, h * K }); if (over) *over = ImGui::IsItemHovered(); if (down) *down = ImGui::IsItemActive(); return r; }
static bool Button(const char* t, float x, float y, float w, float h, bool on = true, bool main = false) {
    bool o, d, r = Hit(t, x, y, w, h, &o, &d) && on; Box(x, y, w, h, G(12)); Box(x + 1, y + 1, w - 2, h - 2, main && on ? Dim(GREEN) : G(50)); int g = !on ? 28 : d ? 24 : o ? 44 : 35; Fade(x + 2, y + 2, w - 4, h - 4, g, g - 7);
    ImFont* f = fBold; Text(x + (w - Wide(t, f)) / 2, y + (h - 15) / 2, !on ? G(85) : main ? GREEN : G(215), t, f); return r;
}
static void Group(const char* t, float x, float y, float w, float h) { Box(x, y, w, h, G(12)); Box(x + 1, y + 1, w - 2, h - 2, G(40)); Box(x + 2, y + 2, w - 4, h - 4, G(23)); float tw = Wide(t, fBold); Box(x + 12, y, tw + 8, 2, G(23)); Text(x + 16, y - 7, G(205), t, fBold); }

static void Icon(int i, float x, float y, ImU32 c) {
    ImVec2 o = P(x, y); auto L = [&](float a, float b, float e, float f, float w = 1.8f) { D->AddLine({ o.x + a * K, o.y + b * K }, { o.x + e * K, o.y + f * K }, c, w * K); };
    if (i == 0) { D->AddCircle(o, 10 * K, c, 40, 2 * K); L(0, -16, 0, -5); L(0, 5, 0, 16); L(-16, 0, -5, 0); L(5, 0, 16, 0); }
    if (i == 1) { L(0, -15, 13, -8); L(13, -8, 13, 8); L(13, 8, 0, 15); L(0, 15, -13, 8); L(-13, 8, -13, -8); L(-13, -8, 0, -15); L(-13, -8, 0, 0); L(13, -8, 0, 0); L(0, 0, 0, 15); }
    if (i == 4) for (int q = -1; q < 2; q++) { L(-15, q * 9.f, 15, q * 9.f); D->AddCircleFilled({ o.x + (q ? 7 * q : -4) * K, o.y + q * 9 * K }, 3.6f * K, c); }
    if (i == 3) { L(-8, -8, -16, 0); L(-16, 0, -8, 8); L(8, -8, 16, 0); L(16, 0, 8, 8); L(3, -11, -3, 11); }
    if (i == 2) { D->AddRect({ o.x - 16 * K, o.y - 10 * K }, { o.x + 16 * K, o.y + 10 * K }, c, 9 * K, 0, 2 * K); L(-9, -4.5f, -9, 4.5f, 2.4f); L(-13.5f, 0, -4.5f, 0, 2.4f); D->AddCircleFilled({ o.x + 6 * K, o.y + 3 * K }, 2.2f * K, c); D->AddCircleFilled({ o.x + 11 * K, o.y - 3 * K }, 2.2f * K, c); }
}

static void Source() {
    float x = SIDE + 24, w = WW - x - 24, h = HH - 70, y = 66; Group("Source code", x, 46, w, h); string go;
    y += Wrap(x + 20, y, w - 40, G(200), "Everything in this launcher is free and open source. Pick one to read its code on GitHub.") + 16;
    vector<const Item*> v; for (auto& i : Items) if (!i["source"].empty()) v.push_back(&i); float each = (w - 40 - 16) / 3;
    for (size_t i = 0; i < v.size(); i++) if (Button((*v[i])["name"].c_str(), x + 20 + i % 3 * (each + 8), y + i / 3 * 40, each, 32)) go = (*v[i])["source"];
    y += (v.size() + 2) / 3 * 40 + 14; y += Wrap(x + 20, y, w - 40, G(135), "The code is under the MIT license, so anyone can use and change it. Libraries, sounds, models and game textures made by other people keep their own licenses.") + 14;
    Wrap(x + 20, y, w - 40, G(135), "Windows may flag some of these files. So far it has flagged GarrySense, which was taken out, and HalfSense. If you're not sure about one, read its code here or build it yourself.");
    each = (w - 56) / 3; if (Button("Download all (zip)", x + 20, 46 + h - 48, each, 30, true, true)) go = "zip"; if (Button("See it all on GitHub", x + 28 + each, 46 + h - 48, each, 30)) go = "."; if (Button("The launcher's code", x + 36 + each * 2, 46 + h - 48, each, 30)) go = "Launcher";
    if (!go.empty()) ShellExecuteW(nullptr, L"open", W(go == "zip" ? "https://github.com/Protosapian/x2-launcher/archive/refs/heads/source.zip" : string(SOURCE) + (go == "." ? "" : go)).c_str(), nullptr, nullptr, SW_SHOWNORMAL);
}

static void Dot(float x, float y, ImU32 c) { Box(x, y, 8, 8, G(10)); Box(x + 1, y + 1, 6, 6, c); }

static std::pair<ImU32, string> Status(const Item& it, const State& s) {
    const ImU32 amber = IM_COL32(230, 170, 70, 255); string k = it["kind"]; if (!ready) return { G(70), "Looking..." };
    if (k == "jar") { if (!s.found) return { G(70), "No matching profile" }; auto& p = s.profiles[s.pick]; if (p.jar.empty()) return { G(70), "Not installed" }; if (!p.on) return { amber, p.have + ", off" }; return { FINE, p.have + (Compare(p.have, s.offer) < 0 ? ", update ready" : " installed") }; }
    if (!s.found) return { G(70), k == "zip" ? "Zip not found" : "Game not installed" };
    if (s.running) return { FINE, "Running" }; if (!s.installed) return { G(70), "Not installed" };
    string v = s.have.empty() ? "" : s.have; if (!s.on) return { amber, v.empty() ? "Off" : v + ", off" }; if (!v.empty() && !s.offer.empty() && Compare(v, s.offer) < 0) return { FINE, v + ", update ready" }; return { FINE, v.empty() ? "On" : v + " installed" };
}

static void More(const std::map<string, State>& st) {
    static char what[601] = ""; static int about = 0; float x = SIDE + 24, w = WW - x - 24, y = 46; Group("Theme", x, y, w, 62); int n = IM_ARRAYSIZE(THEMES); float each = (w - 40 - 8 * (n - 1)) / n;
    for (int i = 0; i < n; i++) { float bx = x + 20 + i * (each + 8); bool r = Button(THEMES[i].name, bx, y + 16, each, 32, true, i == theme); Box(bx + 3, y + 44, each - 6, 2, THEMES[i].accent); if (r) { SetTheme(i); std::ofstream(Home / "theme.txt") << THEMES[i].name; } }

    y += 80; float h = HH - y - 24, lw = 300; Group("What's new", x, y, lw, h);
    static const vector<string> news = [] { vector<string> v; std::ifstream f(Home / "news.txt"); string l; while (std::getline(f, l)) { if (!l.empty() && l.back() == '\r') l.pop_back(); v.push_back(l); } return v; }();
    ImGui::SetCursorScreenPos(P(x + 4, y + 12)); ImGui::BeginChild("news", { (lw - 8) * K, (h - 18) * K }); ImDrawList* old = D; D = ImGui::GetWindowDrawList(); float top = ImGui::GetCursorScreenPos().y / K, ny = top + 4;
    for (auto& l : news) if (l.empty()) ny += 12; else if (l[0] == '[') { Text(x + 18, ny, GREEN, l.substr(1, l.size() - 2).c_str(), fBold); ny += 19; } else ny += Wrap(x + 18, ny, lw - 44, G(175), l) + 5;
    ImGui::Dummy({ 1, (ny - top) * K }); D = old; ImGui::EndChild();

    x += lw + 20; w -= lw + 20; Group("Report a bug", x, y, w, h); float cx = x + 20, cw = w - 40, cy = y + 18; Text(cx, cy + 3, G(165), "What broke?");
    const char* name = about ? Items[about - 1].v["name"].c_str() : "The launcher"; bool o; if (Hit("about", cx + 90, cy, cw - 90, 21, &o)) ImGui::OpenPopup("things"); Box(cx + 90, cy, cw - 90, 21, G(12)); Fade(cx + 91, cy + 1, cw - 92, 19, o ? 42 : 34, o ? 36 : 28); Text(cx + 99, cy + 3, G(200), name);
    ImVec2 q = P(cx + cw - 14, cy + 9); D->AddTriangleFilled(q, { q.x + 6 * K, q.y }, { q.x + 3 * K, q.y + 4 * K }, G(150)); ImGui::SetNextWindowPos(P(cx + 90, cy + 22)); ImGui::SetNextWindowSize({ (cw - 90) * K, 0 }); ImGui::SetNextWindowSizeConstraints({ 0, 0 }, { 9999, 200 * K });
    if (ImGui::BeginPopup("things")) { for (int i = 0; i <= (int)Items.size(); i++) if (ImGui::Selectable(i ? Items[i - 1].v["name"].c_str() : "The launcher", i == about)) about = i; ImGui::EndPopup(); }
    cy += 32; Text(cx, cy, G(165), "What happened?"); cy += 18; ImGui::SetCursorScreenPos(P(cx, cy)); ImGui::PushStyleColor(ImGuiCol_FrameBg, G(14)); static float room; room = cw * K - 12;
    // This ImGui version has no word wrap, so the last space of a full line becomes a line break.
    ImGui::InputTextMultiline("##what", what, sizeof what, { cw * K, 84 * K }, ImGuiInputTextFlags_CallbackEdit, [](ImGuiInputTextCallbackData* d) {
        for (int a = 0, sp = -1, i = 0; i < d->BufTextLen; i++) { if (d->Buf[i] == '\n') { a = i + 1; sp = -1; continue; } if (d->Buf[i] == ' ') sp = i; if (sp > a && fText->CalcTextSizeA(fText->FontSize, 9999, 0, d->Buf + a, d->Buf + i + 1).x > room) { d->Buf[sp] = '\n'; d->BufDirty = true; a = sp + 1; sp = -1; i = a - 1; } }
        return 0; }); ImGui::PopStyleColor(); cy += 96;

    static const string windows = [] { char b[32] = "?"; DWORD z = sizeof b; RegGetValueA(HKEY_LOCAL_MACHINE, "SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion", "CurrentBuildNumber", RRF_RT_REG_SZ, nullptr, b, &z); return string(b); }();
    string info = string("Launcher ") + VERSION + ", Windows build " + windows; if (about) { auto& it = Items[about - 1]; if (auto i = st.find(it.id); i != st.end()) info += "\n" + it["name"] + ": " + Status(it, i->second).second; }
    Text(cx, cy, G(165), "This gets added:"); cy += 18; cy += Wrap(cx, cy, cw, G(205), info) + 10; Wrap(cx, cy, cw, G(135), "Nothing is sent from here. GitHub opens with this filled in, and it's only posted if you press the button there. It's public, so don't put anything private in it.");
    string body = string(what) + "\n\n" + info; bool ok = *what != 0; float by = y + h - 48, bw = (cw - 8) / 2;
    if (Button("Open on GitHub", cx, by, bw, 30, ok, true)) ShellExecuteW(nullptr, L"open", W("https://github.com/Protosapian/x2-launcher/issues/new?title=" + Escaped(string(name) + " bug") + "&body=" + Escaped(body)).c_str(), nullptr, nullptr, SW_SHOWNORMAL);
    if (Button("Copy it instead", cx + bw + 8, by, bw, 30, ok)) ImGui::SetClipboardText((string(name) + " bug\n\n" + body).c_str());
}

static void Detail(const Item& it, State& s) {
    float x = SIDE + 262, y = 46, w = WW - x - 24; string k = it["kind"]; bool jar = k == "jar", busy = J.busy;
    float ih = floorf((w - 4) * 456 / 1080); Box(x, y, w, ih + 4, G(12)); Box(x + 1, y + 1, w - 2, ih + 2, G(40));
    if (auto* p = Picture(it.id)) { D->AddImage((ImTextureID)p, P(x + 2, y + 2), P(x + w - 2, y + ih + 2)); D->AddRectFilledMultiColor(P(x + 2, y + ih - 84), P(x + w - 2, y + ih + 2), 0, 0, G(6, 250), G(6, 250)); }
    else { Fade(x + 2, y + 2, w - 4, ih, 30, 14); for (int i = 0; i < 26; i++) D->AddLine(P(x + 2 + i * 21, y + ih + 2), P(x + 2 + i * 21, y + 2), G(255, 6)); }
    Text(x + 16, y + ih - 34, G(240), it["name"].c_str(), fBig); float nw = Wide(it["name"].c_str(), fBig); Text(x + 26 + nw, y + ih - 23, G(170), it["game"].c_str());
    y += ih + 24; float gh = HH - y - 24; Group("Details", x, y, w, gh); float cx = x + 20, cw = w - 40, cy = y + 16;
    auto [c, t] = Status(it, s); Dot(cx, cy + 3, c); Text(cx + 16, cy, G(215), t.c_str(), fBold);
    Profile* p = jar && s.found ? &s.profiles[s.pick] : nullptr; bool have = jar ? p && !p->jar.empty() : s.installed, on = jar ? p && p->on : s.on;
    if (have && k != "zip") {
        const char* l = "Switched on"; float tw = Wide(l); bool o, r = Hit("switch", cx + cw - tw - 18, cy - 2, tw + 18, 18, &o); Dot(cx + cw - tw - 18, cy + 3, on ? FINE : G(o ? 85 : 65)); Text(cx + cw - tw, cy, G(o ? 235 : 205), l); if (r && !busy) Do(it, s, "Switching...", [on](auto& a, auto& b) { return Switch(a, b, !on); });
    }
    cy += 26; cy += Wrap(cx, cy, cw, G(165), it["about"]) + 8; if (string t = it["tested"]; !t.empty()) cy += Wrap(cx, cy, cw, IM_COL32(230, 170, 70, 255), t == "no" ? "Untested: nobody has tried this one in the real game yet." : t) + 8;
    if (string q = it["keys"]; !q.empty()) { float kx = cx; std::stringstream ss(q); string one; while (std::getline(ss, one, '|')) { float tw = Wide(one.c_str()) + 14; if (kx + tw > cx + cw) { kx = cx; cy += 23; } Box(kx, cy, tw, 19, G(12)); Box(kx + 1, cy + 1, tw - 2, 17, G(33)); Text(kx + 7, cy + 2, G(150), one.c_str()); kx += tw + 6; } cy += 28; }
    if (string q = it["tip"]; !q.empty()) {
        std::stringstream ss(q); string one; float top = cy, ty = cy + 6; vector<string> tips; while (std::getline(ss, one, '|')) tips.push_back(one);
        float th = 7; for (auto& l : tips) th += fText->CalcTextSizeA(fText->FontSize, 9999, (cw - 54) * K, l.c_str()).y / K + 5;
        Box(cx, top, cw, th, G(12)); Box(cx + 1, top + 1, cw - 2, th - 2, G(30)); Box(cx, top, 2, th, GREEN); Text(cx + 12, ty, GREEN, "Tip", fBold); for (auto& l : tips) ty += Wrap(cx + 44, ty, cw - 54, G(195), l) + 5; cy += th + 9;
    }
    if (p) {
        Text(cx, cy + 3, G(165), "Profile"); float bx = cx + 56, bw = cw - 56; bool o; ImGui::PushID(it.id.c_str()); if (Hit("prof", bx, cy, bw, 21, &o)) ImGui::OpenPopup("list"); Box(bx, cy, bw, 21, G(12)); Fade(bx + 1, cy + 1, bw - 2, 19, o ? 42 : 34, o ? 36 : 28); Text(bx + 9, cy + 3, G(200), p->name.c_str()); ImVec2 q = P(bx + bw - 14, cy + 9); D->AddTriangleFilled(q, { q.x + 6 * K, q.y }, { q.x + 3 * K, q.y + 4 * K }, G(150));
        ImGui::SetNextWindowPos(P(bx, cy + 22)); ImGui::SetNextWindowSize({ bw * K, 0 }); ImGui::SetNextWindowSizeConstraints({ 0, 0 }, { 9999, 140 * K });
        if (ImGui::BeginPopup("list")) { for (int i = 0; i < (int)s.profiles.size(); i++) if (ImGui::Selectable((s.profiles[i].name + "##" + std::to_string(i)).c_str(), i == s.pick)) { std::lock_guard g(lock); Picks[it.id] = i; } ImGui::EndPopup(); } ImGui::PopID(); cy += 28;
        if (!p->needs) cy += Wrap(cx, cy, cw, IM_COL32(230, 170, 70, 255), "This profile has no " + string(it["needs"] == "fabric-api" ? "Fabric API" : "Meteor Client") + ", so add that in CurseForge first.") + 4;
    } else if (jar && ready) Wrap(cx, cy, cw, IM_COL32(230, 170, 70, 255), "Make a CurseForge profile for Minecraft " + it["minecraft"] + " with " + it["loader"] + ", then open the launcher again.");
    else if (k == "zip" && ready && !s.found) Wrap(cx, cy, cw, IM_COL32(230, 170, 70, 255), "Put " + it["zip"] + " in your Downloads folder and it shows up here.");

    float by = y + gh - 48; string msg = J.Text(it.id);
    if (!msg.empty()) { float mh = fText->CalcTextSizeA(fText->FontSize, 9999, cw * K, msg.c_str()).y / K; Wrap(cx, by - 10 - mh, cw, J.bad ? IM_COL32(235, 100, 90, 255) : FINE, msg); }
    if (busy && J.part > 0 && !msg.empty()) { Box(cx, by - 7, cw, 5, G(12)); Box(cx + 1, by - 6, (cw - 2) * J.part, 3, GREEN); }
    string cur = jar && p ? p->have : s.have; bool src = (s.get || !s.source.empty()) && it["broken"].empty(), upd = have && src && !cur.empty() && Compare(cur, s.offer) < 0, can = ready && !busy; vector<std::tuple<string, bool, bool, std::function<void()>>> b;
    auto install = [&] { Do(it, s, "Installing...", Install); }; auto play = [&] { Do(it, s, "Starting...", Play); ShowWindow(wnd, SW_MINIMIZE); };
    if (!have) { b.push_back({ s.get ? "Install (" + std::to_string((std::stoull(it["size"]) + 0xfffff) >> 20) + " MB download)" : "Install", can && s.found && src, true, install }); if (!s.appid.empty()) b.push_back({ "Play without it", can && !s.running, false, play }); }
    else { b.push_back({ s.running ? "Running" : jar ? "Open CurseForge" : "Play", can && !s.running, true, play }); if (upd) b.push_back({ "Update to " + s.offer, can, false, install }); }
    if (k == "overlay" && have) b.push_back({ "Open menu", can, false, [&] { Do(it, s, "Opening the menu...", [](auto&, auto& z) { Open(z.target.wstring(), L"", z.target.parent_path(), "The menu didn't start."); return string("The menu is open."); }); } });
    fs::path folder = jar ? p ? p->dir / "mods" : fs::path() : (k == "overlay" || k == "tmod") && have ? s.target.parent_path() : s.dir; if (have && !upd) b.push_back({ "Folder", can, false, [&] { Do(it, s, "Opening...", [folder](auto&, auto&) { Open(folder.wstring(), L"", {}, "The folder didn't open."); return string(); }); } });
    if (k == "zip" && have) b.push_back({ "Uninstall", can && !s.running, false, [&] { ImGui::OpenPopup("sure"); } });
    float each = (cw - 8 * (b.size() - 1)) / b.size(); for (size_t i = 0; i < b.size(); i++) if (auto& [n, en, mn, f] = b[i]; Button(n.c_str(), cx + i * (each + 8), by, each, 30, en, mn)) f();
    ImGui::SetNextWindowPos(P(cx + cw - 230, by - 74)); ImGui::SetNextWindowSize({ 230 * K, 66 * K });
    if (ImGui::BeginPopup("sure")) { ImDrawList* old = D; D = ImGui::GetWindowDrawList(); Text(cx + cw - 218, by - 66, G(215), ("Uninstall " + it["name"] + "?").c_str()); if (Button("Yes, uninstall", cx + cw - 218, by - 42, 124, 24)) { Do(it, s, "Uninstalling...", Remove); ImGui::CloseCurrentPopup(); } if (Button("Keep it", cx + cw - 88, by - 42, 76, 24)) ImGui::CloseCurrentPopup(); D = old; ImGui::EndPopup(); }
}

static void Draw() {
    ImGui::SetNextWindowPos({ 0, 0 }); ImGui::SetNextWindowSize({ WW * K, HH * K }); ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 }); ImGui::Begin("x2", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_NoNav | ImGuiWindowFlags_NoBackground); ImGui::PopStyleVar(); D = ImGui::GetWindowDrawList();
    int edge[] = { 12, 60, 40, 40, 40, 60, 12 }; for (int i = 0; i < 7; i++) Box((float)i, (float)i, WW - 2 * i, HH - 2 * i, G(edge[i]));
    Box(7, 7, WW - 14, HH - 14, G(17)); for (float y = 8; y < HH - 8; y += 4) for (float x = SIDE + 8; x < WW - 8; x += 4) if (K < 1.6f) D->AddRectFilled(P(x, y), { P(x, y).x + 1, P(x, y).y + 1 }, G(11));
    auto [a, b, c] = THEMES[theme].line; D->AddRectFilledMultiColor(P(8, 8), P(WW / 2, 10), a, b, b, a); D->AddRectFilledMultiColor(P(WW / 2, 8), P(WW - 8, 10), b, c, c, b);
    Box(7, 11, SIDE, HH - 18, G(12)); Box(SIDE + 7, 11, 1, HH - 18, G(40));
    static const char* TAB[] = { "x2sense", "mods", "games", "source", "more" };
    for (int i = 0; i < 5; i++) {
        float y = 44 + i * 96.f; bool o; if (Hit(TAB[i], 7, y, SIDE, 96, &o)) tab = i; if (tab == i) { Box(7, y, SIDE + 1, 96, G(17)); Box(7, y, SIDE, 1, G(40)); Box(7, y + 95, SIDE, 1, G(40)); }
        ImU32 k = G(tab == i ? 235 : o ? 160 : 95); Icon(i, 7 + SIDE / 2, y + 40, k); float tw = Wide(TAB[i], fBold), tx = 7 + (SIDE - tw) / 2; if (i) Text(tx, y + 66, k, TAB[i], fBold); else { Text(tx, y + 66, k, "x2", fBold); Text(tx + Wide("x2", fBold), y + 66, tab == i ? GREEN : k, "sense", fBold); }
    }
    bool o; if (Hit("close", WW - 34, 14, 22, 20, &o)) quit = true; { ImVec2 q = P(WW - 23, 24); ImU32 k = o ? IM_COL32(235, 100, 90, 255) : G(130); D->AddLine({ q.x - 4 * K, q.y - 4 * K }, { q.x + 4 * K, q.y + 4 * K }, k, 1.5f * K); D->AddLine({ q.x - 4 * K, q.y + 4 * K }, { q.x + 4 * K, q.y - 4 * K }, k, 1.5f * K); }
    if (Hit("min", WW - 58, 14, 22, 20, &o)) ShowWindow(wnd, SW_MINIMIZE); Box(WW - 51, 26, 9, 1.5f, G(o ? 230 : 130));
    std::map<string, State> st; { std::lock_guard g(lock); st = States; for (auto& [id, s] : st) if (int q = Picks.count(id) ? Picks[id] : 0; q < (int)s.profiles.size()) s.pick = q; }
    if (tab == 3) Source(); else if (tab == 4) More(st); else {
    vector<const Item*> v; for (auto& i : Items) if (i["section"] == SECTION[tab]) v.push_back(&i);
    float x = SIDE + 24;
    if (ready) std::erase_if(v, [&](auto* i) { auto& s = st[i->id]; return (*i)["kind"] == "zip" && !s.found; });
    Group(tab == 0 ? "Cheats" : tab == 1 ? "Mods" : "Games", x, 46, 218, HH - 70);
    float room = HH - 94; ImGui::SetCursorScreenPos(P(x + 2, 58)); ImGui::BeginChild(SECTION[tab], { 214 * K, room * K }, 0, ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoBackground); ImDrawList* old = D; D = ImGui::GetWindowDrawList(); float up = ImGui::GetScrollY() / K, all = v.size() * 52.f + 4;
    for (int i = 0; i < (int)v.size(); i++) {
        float y = 62 - up + i * 52.f; bool h; if (Hit(v[i]->id.c_str(), x + 3, y, 212, 48, &h)) sel[tab] = i; bool on = sel[tab] == i; if (on || h) Box(x + 3, y, 212, 48, G(on ? 33 : 28)); if (on) Box(x + 3, y, 2, 48, GREEN);
        auto [k, t] = Status(*v[i], st[v[i]->id]); Text(x + 16, y + 8, G(on ? 240 : 195), (*v[i])["name"].c_str(), fBold); Dot(x + 16, y + 29, k); Text(x + 30, y + 25, G(135), t.c_str());
        if (!(*v[i])["tip"].empty()) { float tw = Wide("tip"); Box(x + 192 - tw, y + 8, tw + 10, 17, G(12)); Box(x + 193 - tw, y + 9, tw + 8, 15, G(38)); Text(x + 197 - tw, y + 9, GREEN, "tip"); }
    }
    if (all > room) Box(x + 212, 58 + up / all * room, 2, room * room / all, G(68)); D = old; ImGui::EndChild();
    if (!v.empty()) Detail(*v[std::min(sel[tab], (int)v.size() - 1)], st[v[std::min(sel[tab], (int)v.size() - 1)]->id]); else Text(x + 242, 54, G(165), Items.empty() ? "library.txt is missing. Unzip the whole folder again." : "Nothing here yet.");
    }
    if (hello) ImGui::OpenPopup("hello");
    ImGui::PushStyleColor(ImGuiCol_ModalWindowDimBg, ImVec4(0, 0, 0, .7f)); float hx = (WW - 420) / 2, hy = (HH - 130) / 2; ImGui::SetNextWindowPos(P(hx, hy)); ImGui::SetNextWindowSize({ 420 * K, 130 * K });
    if (ImGui::BeginPopupModal("hello", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings)) {
        D = ImGui::GetWindowDrawList(); Box(hx, hy, 420, 2, GREEN); const char* t = "This is only my projects some suck and some dont."; Text(hx + (420 - Wide(t, fBold)) / 2, hy + 38, G(225), t, fBold);
        if (Button("OK", hx + 150, hy + 78, 120, 30, true, true)) { hello = false; std::ofstream(Home / "seen.txt") << "1"; ImGui::CloseCurrentPopup(); } ImGui::EndPopup();
    }
    if (offer && !hello) ImGui::OpenPopup("offer");
    string news; for (auto& n : New.news) news += (news.empty() ? "" : "\n") + n; float nh = offer ? fText->CalcTextSizeA(fText->FontSize, 9999, 380 * K, news.c_str()).y / K : 0, uh = 150 + nh, uy = (HH - uh) / 2; ImGui::SetNextWindowPos(P(hx, uy)); ImGui::SetNextWindowSize({ 420 * K, uh * K });
    if (ImGui::BeginPopupModal("offer", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings)) {
        D = ImGui::GetWindowDrawList(); Box(hx, uy, 420, 2, GREEN); Text(hx + 20, uy + 18, G(235), "Update ready", fBold); Wrap(hx + 20, uy + 42, 380, G(175), news); string m = J.Text("launcher"); if (J.busy && !m.empty()) { Box(hx + 20, uy + nh + 74, 380, 5, G(12)); Box(hx + 21, uy + nh + 75, 378 * J.part, 3, GREEN); } else if (!m.empty()) Wrap(hx + 20, uy + nh + 58, 380, IM_COL32(235, 100, 90, 255), m);
        if (Button("Update", hx + 20, uy + uh - 46, 186, 30, !J.busy, true)) UpdateLauncher(); if (Button("Later", hx + 214, uy + uh - 46, 186, 30, !J.busy)) { offer = false; ImGui::CloseCurrentPopup(); } ImGui::EndPopup();
    }
    ImGui::PopStyleColor(); ImGui::End();
}

static LRESULT CALLBACK Proc(HWND h, UINT m, WPARAM w, LPARAM l) {
    if (m != WM_TIMER) hot = 3;
    if (ImGui_ImplWin32_WndProcHandler(h, m, w, l)) return 1;
    switch (m) {
        case WM_NCHITTEST: { POINT p{ GET_X_LPARAM(l), GET_Y_LPARAM(l) }; ScreenToClient(h, &p); return p.y < 40 * K && p.x < (WW - 64) * K ? HTCAPTION : HTCLIENT; }
        case WM_APP: hot = 3; return 0;
        case WM_ACTIVATE: if (LOWORD(w)) Scan(false); return 0;
        case WM_TIMER: if (!IsIconic(h)) Scan(false); return 0;
        case WM_CLOSE: quit = true; return 0;
        case WM_DESTROY: PostQuitMessage(0); return 0;
    }
    return DefWindowProcW(h, m, w, l);
}

int WINAPI wWinMain(HINSTANCE in, HINSTANCE, LPWSTR line, int) {
    bool updated = wcsstr(line, L"--updated"); if (updated) for (int i = 0; i < 100 && FindWindowW(L"x2launcher", nullptr); i++) Sleep(50);
    HANDLE one = CreateMutexW(nullptr, FALSE, L"x2launcher"); for (int i = 0; updated && i < 100 && GetLastError() == ERROR_ALREADY_EXISTS; i++) { CloseHandle(one); Sleep(50); one = CreateMutexW(nullptr, FALSE, L"x2launcher"); } if (GetLastError() == ERROR_ALREADY_EXISTS) { if (HWND o = FindWindowW(L"x2launcher", nullptr)) { ShowWindow(o, SW_RESTORE); SetForegroundWindow(o); } return 0; }
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_SYSTEM_AWARE); CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED); K = GetDpiForSystem() / 96.f;
    wchar_t b[MAX_PATH]; GetModuleFileNameW(nullptr, b, MAX_PATH); Home = fs::path(b).parent_path(); auto known = [](REFKNOWNFOLDERID id) { PWSTR p = nullptr; SHGetKnownFolderPath(id, 0, nullptr, &p); fs::path r = p ? p : L""; CoTaskMemFree(p); return r; }; Downloads = known(FOLDERID_Downloads); Documents = known(FOLDERID_Documents); UserDir = known(FOLDERID_Profile); Local = known(FOLDERID_LocalAppData);
    Items = LoadItems(Home / "library.txt"); { string t; std::ifstream(Home / "theme.txt") >> t; for (int i = 0; i < IM_ARRAYSIZE(THEMES); i++) if (t == THEMES[i].name) SetTheme(i); } if (updated) tab = 4; hello = !Exists(Home / "seen.txt"); { std::error_code e; fs::remove(Home / "x2-old.exe", e); }
    WNDCLASSEXW wc{ sizeof wc }; wc.lpfnWndProc = Proc; wc.hInstance = in; wc.lpszClassName = L"x2launcher"; wc.hCursor = LoadCursor(nullptr, IDC_ARROW); wc.hIcon = LoadIconW(in, MAKEINTRESOURCEW(1)); RegisterClassExW(&wc);
    int w = (int)(WW * K), h = (int)(HH * K); wnd = CreateWindowExW(WS_EX_APPWINDOW, L"x2launcher", L"x2 launcher", WS_POPUP | WS_MINIMIZEBOX | WS_SYSMENU, (GetSystemMetrics(SM_CXSCREEN) - w) / 2, (GetSystemMetrics(SM_CYSCREEN) - h) / 2, w, h, nullptr, nullptr, in, nullptr);
    DXGI_SWAP_CHAIN_DESC sd{}; sd.BufferCount = 2; sd.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM; sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT; sd.OutputWindow = wnd; sd.SampleDesc.Count = 1; sd.Windowed = TRUE; D3D_FEATURE_LEVEL fl; const D3D_FEATURE_LEVEL want[] = { D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_0 };
    if (FAILED(D3D11CreateDeviceAndSwapChain(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0, want, 2, D3D11_SDK_VERSION, &sd, &sc, &dev, &fl, &ctx)) && FAILED(D3D11CreateDeviceAndSwapChain(nullptr, D3D_DRIVER_TYPE_WARP, nullptr, 0, want, 2, D3D11_SDK_VERSION, &sd, &sc, &dev, &fl, &ctx))) { MessageBoxW(nullptr, L"Couldn't start DirectX 11.", L"x2 launcher", MB_ICONERROR); return 1; }
    ID3D11Texture2D* t; sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&t); dev->CreateRenderTargetView(t, nullptr, &rt); t->Release();
    ImGui::CreateContext(); auto& io = ImGui::GetIO(); io.IniFilename = nullptr; wchar_t win[MAX_PATH]; GetWindowsDirectoryW(win, MAX_PATH);
    auto font = [&](const wchar_t* n, float s) { fs::path p = fs::path(win) / "Fonts" / n; ImFontConfig c; c.SizePixels = floorf(s * K); return Exists(p) ? io.Fonts->AddFontFromFileTTF(U(p).c_str(), floorf(s * K), &c, io.Fonts->GetGlyphRangesCyrillic()) : io.Fonts->AddFontDefault(&c); }; fText = font(L"verdana.ttf", 12); fBold = font(L"verdanab.ttf", 12); fBig = font(L"verdanab.ttf", 21);
    auto& s = ImGui::GetStyle(); s.WindowBorderSize = 0; s.PopupBorderSize = 1; s.Colors[ImGuiCol_PopupBg] = { .11f, .11f, .11f, 1 }; s.Colors[ImGuiCol_Border] = { .2f, .2f, .2f, 1 }; s.Colors[ImGuiCol_Header] = { .16f, .16f, .16f, 1 }; s.Colors[ImGuiCol_HeaderHovered] = { .2f, .2f, .2f, 1 }; s.Colors[ImGuiCol_HeaderActive] = { .13f, .13f, .13f, 1 }; s.Colors[ImGuiCol_Text] = { .82f, .82f, .82f, 1 };
    ImGui_ImplWin32_Init(wnd); ImGui_ImplDX11_Init(dev, ctx); Scan(true); if (updated) std::thread(UpdateInstalled).detach(); std::thread([] { try { Update u = Check(); if (u.number) { New = u; offer = true; PostMessageW(wnd, WM_APP, 0, 0); } } catch (const std::exception&) {} }).detach(); ShowWindow(wnd, SW_SHOW); SetForegroundWindow(wnd); SetTimer(wnd, 1, 2500, nullptr);
    while (!quit) {
        MSG m; if (!hot && !J.busy) WaitMessage(); while (PeekMessageW(&m, nullptr, 0, 0, PM_REMOVE)) { TranslateMessage(&m); DispatchMessageW(&m); if (m.message == WM_QUIT) quit = true; }
        if (IsIconic(wnd)) { Sleep(30); continue; } if (!hot && !J.busy) continue; if (hot) hot--;
        ImGui_ImplDX11_NewFrame(); ImGui_ImplWin32_NewFrame(); ImGui::NewFrame(); Draw(); ImGui::Render(); if (ImGui::GetCurrentContext()->InputEventsQueue.Size) hot = 3; float z[4]{ 0, 0, 0, 1 }; ctx->OMSetRenderTargets(1, &rt, nullptr); ctx->ClearRenderTargetView(rt, z); ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData()); sc->Present(1, 0);
    }
    ShowWindow(wnd, SW_HIDE); Stop = true; while (J.busy) Sleep(20); ExitProcess(0);
}
