#pragma once
#include "state.h"
#include "gen.h"
#include "imgui.h"
#include "imgui_internal.h"
#include <algorithm>
#include <functional>

inline bool Open = true; inline int* Waiting; inline float U = 1; inline int Tab; inline std::wstring RealSaves, MySaves; inline ImFont *Font, *Bold;

inline ImU32 Col(double bgr, int a = 255) { int c = (int)bgr; return IM_COL32(c & 255, c >> 8 & 255, c >> 16 & 255, a); }
inline ImU32 Accent(int a = 255) { return Col(G[O_accent], a); }
inline void GotKey(int key) { *Waiting = key == VK_ESCAPE || key == VK_BACK ? (Waiting == &MenuKey ? VK_INSERT : 0) : key; Waiting = nullptr; SaveConfig(); }

inline std::string KeyName(int vk) {
    switch (vk) { case 0: return "-"; case VK_MBUTTON: return "M3"; case VK_XBUTTON1: return "M4"; case VK_XBUTTON2: return "M5"; case VK_INSERT: return "Insert"; }
    UINT s = MapVirtualKeyA(vk, MAPVK_VK_TO_VSC); if ((vk >= VK_PRIOR && vk <= VK_DOWN) || vk == VK_DELETE) s |= 256; char n[64]; return GetKeyNameTextA(s << 16, n, 64) ? n : "key " + std::to_string(vk);
}

inline const char* OptName(int i) {
    switch (i) {
        case O_god: return "God mode"; case O_onehit: return "One hit kill"; case O_perfect: return "Perfect hits"; case O_spareable: return "Everyone can be spared"; case O_skipturn: return "Skip enemy turns";
        case O_noencounter: return "No random fights"; case O_noclip: return "Walk through walls"; case O_fasttext: return "Instant text"; case O_goldlock: return "Lock gold"; case O_heartspeedon: return "Heart speed";
        case O_slowon: return "Slow motion"; case O_speedon: return "Speed up"; case O_atkon: return "Attack"; case O_defon: return "Defense"; case O_maxhpon: return "Max HP";
        case O_espbullet: return "Bullets"; case O_espmonster: return "Monsters"; case O_espheart: return "Hitbox"; case O_espdoor: return "Exits"; case O_espthing: return "Things to talk to"; case O_espwall: return "Walls";
        case O_chamheart: return "Soul chams"; case O_champlayer: return "Player chams"; case O_chammonster: return "Monster chams"; case O_trail: return "Trail"; case O_rainbow: return "Rainbow";
    }
    return KEYS[i];
}

inline void Do(Act a) {
    if (a == A_HEAL) { Send(C_HP, G[O_r_maxhp]); Say("Healed"); return; }
    if (!G[O_r_battle]) { Say("No fight to skip"); return; }
    for (auto& f : FIGHTS) if (f.id == (int)G[O_r_group] && f.story) { Say("Story fight, skipping would break its scenes. Use one hit kill"); return; }
    Send(a == A_SPARE ? C_SPARE : C_KILL); Say(a == A_SPARE ? "Skipped, spared" : "Skipped, killed");
}

inline void CopySaves(const std::wstring& from, const std::wstring& to) {
    CreateDirectoryW(to.c_str(), nullptr); WIN32_FIND_DATAW d; HANDLE h = FindFirstFileW((from + L"\\*").c_str(), &d); if (h == INVALID_HANDLE_VALUE) return;
    do if (!(d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) CopyFileW((from + L"\\" + d.cFileName).c_str(), (to + L"\\" + d.cFileName).c_str(), FALSE); while (FindNextFileW(h, &d)); FindClose(h);
}

inline std::string RoomName(int i) {
    std::string s = Texts[1000 + i]; if (s.rfind("room_", 0) == 0) s = s.substr(5); std::replace(s.begin(), s.end(), '_', ' '); return s;
}
inline std::string ItemName(int i) { if (!i) return "empty"; auto t = Texts.find(2000 + i); return t == Texts.end() ? "item " + std::to_string(i) : t->second; }
inline bool Match(std::string a, const char* b) { std::string c = b; for (auto& x : a) x = (char)tolower(x); for (auto& x : c) x = (char)tolower(x); return a.find(c) != std::string::npos; }

inline void Label(ImDrawList* d, ImVec2 p, ImU32 c, const char* s, ImFont* f = nullptr) {
    f = f ? f : Font; float z = f->FontSize; for (auto [x, y] : { std::pair{ 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) d->AddText(f, z, { p.x + x, p.y + y }, IM_COL32(0, 0, 0, 200), s); d->AddText(f, z, p, c, s);
}

inline float RowX() { return ImGui::GetCursorScreenPos().x; }
inline bool Hot(ImVec2 a, ImVec2 b, const char* id, bool* held = nullptr) { ImGui::SetCursorScreenPos(a); bool r = ImGui::InvisibleButton(id, { b.x - a.x, b.y - a.y }); if (held) *held = ImGui::IsItemActive(); return r; }
inline void Next(float x, float y) { ImGui::SetCursorScreenPos({ x, y }); ImGui::Dummy({ 0, 0 }); ImGui::SetCursorScreenPos({ x, y }); }

inline void Group(const char* title, float x, float y, float w, float h, const std::function<void()>& body) {
    ImVec2 o = ImGui::GetWindowPos(), a = { o.x + x * U, o.y + y * U }, b = { a.x + w * U, a.y + h * U }; auto* d = ImGui::GetWindowDrawList();
    d->AddRectFilled(a, b, IM_COL32(23, 23, 23, 255)); d->AddRect(a, b, IM_COL32(12, 12, 12, 255)); d->AddRect({ a.x + 1, a.y + 1 }, { b.x - 1, b.y - 1 }, IM_COL32(46, 46, 46, 255));
    float t = Bold->CalcTextSizeA(Bold->FontSize, 9999, 0, title).x; d->AddRectFilled({ a.x + 10 * U, a.y }, { a.x + 16 * U + t, a.y + 2 }, IM_COL32(23, 23, 23, 255)); Label(d, { a.x + 13 * U, a.y - Bold->FontSize / 2 }, IM_COL32(220, 220, 220, 255), title, Bold);
    ImGui::SetCursorScreenPos({ a.x + 2, a.y + 9 * U }); ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, { 14 * U, 2 * U }); ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing, { 0, 0 });
    ImGui::BeginChild(title, { w * U - 4, h * U - 11 * U }, ImGuiChildFlags_AlwaysUseWindowPadding); body(); ImGui::Dummy({ 1, 4 * U }); ImGui::EndChild(); ImGui::PopStyleVar(2);
}

inline float Right() { return ImGui::GetWindowPos().x + ImGui::GetWindowWidth() - 14 * U - (ImGui::GetScrollMaxY() > 0 ? 4 * U : 0); }

inline void KeyBox(int* key, bool* hold, float y, float right) {
    auto* d = ImGui::GetWindowDrawList(); std::string s = Waiting == key ? "[...]" : "[" + KeyName(*key) + "]"; if (hold && *hold && Waiting != key) s = "hold " + s;
    float w = Font->CalcTextSizeA(Font->FontSize, 9999, 0, s.c_str()).x; ImGui::PushID(key);
    if (Hot({ right - w, y }, { right, y + 14 * U }, "key")) Waiting = key;
    if (hold && ImGui::IsItemClicked(1)) { *hold = !*hold; SaveConfig(); }
    if (ImGui::IsItemHovered()) ImGui::SetTooltip(hold ? "click: set a key\nright click: toggle or hold\nEsc: clear" : "click: set a key\nEsc: clear");
    d->AddText({ right - w, y }, ImGui::IsItemHovered() || Waiting == key ? IM_COL32(230, 230, 230, 255) : IM_COL32(110, 110, 110, 255), s.c_str()); ImGui::PopID();
}

inline void Swatch(int opt, float y, float right) {
    auto* d = ImGui::GetWindowDrawList(); ImVec2 a = { right - 16 * U, y + 3 * U }, b = { right, y + 11 * U }; ImGui::PushID(opt); if (Hot(a, b, "col")) ImGui::OpenPopup("pick");
    d->AddRectFilled(a, b, Col(G[opt])); d->AddRect(a, b, IM_COL32(0, 0, 0, 255));
    if (ImGui::BeginPopup("pick")) {
        int c = (int)G[opt]; float f[3] = { (c & 255) / 255.f, (c >> 8 & 255) / 255.f, (c >> 16 & 255) / 255.f }; ImGui::SetNextItemWidth(150 * U);
        if (ImGui::ColorPicker3("##c", f, ImGuiColorEditFlags_NoSidePreview | ImGuiColorEditFlags_NoInputs)) G[opt] = (int)(f[0] * 255) | (int)(f[1] * 255) << 8 | (int)(f[2] * 255) << 16;
        ImGui::EndPopup();
    }
    ImGui::PopID();
}

inline void Check(int opt, const char* name = nullptr, bool key = false, int color = -1) {
    ImVec2 p = ImGui::GetCursorScreenPos(); auto* d = ImGui::GetWindowDrawList(); if (!name) name = OptName(opt); float s = 7 * U; ImGui::PushID(opt); float right = Right();
    if (Hot(p, { p.x + 18 * U + Font->CalcTextSizeA(Font->FontSize, 9999, 0, name).x, p.y + 14 * U }, "chk")) { G[opt] = !G[opt]; SaveConfig(); }
    ImVec2 a = { p.x, p.y + 4 * U }, b = { a.x + s, a.y + s }; bool on = G[opt], hot = ImGui::IsItemHovered();
    if (on) d->AddRectFilledMultiColor(a, b, Accent(), Accent(), Accent(170), Accent(170)); else d->AddRectFilledMultiColor(a, b, IM_COL32(hot ? 90 : 75, 75, 75, 255), IM_COL32(75, 75, 75, 255), IM_COL32(50, 50, 50, 255), IM_COL32(50, 50, 50, 255));
    d->AddRect(a, b, IM_COL32(8, 8, 8, 255)); d->AddText({ p.x + 16 * U, p.y }, IM_COL32(205, 205, 205, 255), name);
    if (color >= 0) { Swatch(color, p.y, right); right -= 22 * U; }
    if (key) { Bind& k = Binds[opt]; KeyBox(&k.key, &k.hold, p.y, right); }
    ImGui::PopID(); Next(p.x, p.y + 16 * U);
}

inline void Slide(int opt, double lo, double hi, double step, const char* format, const char* name = nullptr) {
    ImVec2 p = ImGui::GetCursorScreenPos(); auto* d = ImGui::GetWindowDrawList(); float x = p.x + 16 * U; ImGui::PushID(opt);
    if (name) { d->AddText({ x, p.y }, IM_COL32(205, 205, 205, 255), name); p.y += 13 * U; }
    ImVec2 a = { x, p.y + 3 * U }, b = { std::min(Right() - 8 * U, x + 170 * U), p.y + 9 * U }; bool held; Hot({ a.x, a.y - 3 * U }, { b.x, b.y + 3 * U }, "sld", &held);
    if (held) G[opt] = std::clamp(std::round((lo + (hi - lo) * std::clamp((ImGui::GetIO().MousePos.x - a.x) / (b.x - a.x), 0.f, 1.f)) / step) * step, lo, hi);
    if (ImGui::IsItemHovered() && ImGui::GetIO().MouseWheel != 0) G[opt] = std::clamp(G[opt] + step * ImGui::GetIO().MouseWheel, lo, hi);
    if (ImGui::IsItemDeactivated()) SaveConfig();
    float t = (float)std::clamp((G[opt] - lo) / (hi - lo), 0.0, 1.0), e = a.x + (b.x - a.x) * t;
    d->AddRectFilledMultiColor(a, b, IM_COL32(50, 50, 50, 255), IM_COL32(50, 50, 50, 255), IM_COL32(70, 70, 70, 255), IM_COL32(70, 70, 70, 255)); d->AddRectFilledMultiColor(a, { e, b.y }, Accent(), Accent(), Accent(170), Accent(170)); d->AddRect(a, b, IM_COL32(8, 8, 8, 255));
    char v[32]; snprintf(v, 32, format, G[opt]); float w = Bold->CalcTextSizeA(Bold->FontSize, 9999, 0, v).x; Label(d, { std::min(e - w / 2, Right() - w), a.y + 2 * U }, IM_COL32(230, 230, 230, 255), v, Bold);
    ImGui::PopID(); Next(p.x, p.y + 19 * U);
}

inline bool Button(const char* name, float w = 0, bool same = false) {
    ImVec2 p = ImGui::GetCursorScreenPos(); auto* d = ImGui::GetWindowDrawList(); float x = same ? p.x : p.x + 16 * U; if (!w) w = std::min(170.f, (Right() - x) / U - 8); ImVec2 a = { x, p.y + 1 * U }, b = { x + w * U, p.y + 19 * U }; bool held, r = Hot(a, b, name, &held); int c = held ? 26 : ImGui::IsItemHovered() ? 42 : 34;
    d->AddRectFilledMultiColor(a, b, IM_COL32(c, c, c, 255), IM_COL32(c, c, c, 255), IM_COL32(c - 7, c - 7, c - 7, 255), IM_COL32(c - 7, c - 7, c - 7, 255)); d->AddRect(a, b, IM_COL32(12, 12, 12, 255)); d->AddRect({ a.x + 1, a.y + 1 }, { b.x - 1, b.y - 1 }, IM_COL32(50, 50, 50, 255));
    float t = Bold->CalcTextSizeA(Bold->FontSize, 9999, 0, name, strstr(name, "##")).x; d->AddText(Bold, Bold->FontSize, { (a.x + b.x - t) / 2, (a.y + b.y - Bold->FontSize) / 2 }, IM_COL32(210, 210, 210, 255), name, strstr(name, "##")); Next(p.x, p.y + 22 * U); return r;
}

inline bool Combo(const char* id, int* v, std::initializer_list<const char*> names, const char* title = nullptr) {
    ImVec2 p = ImGui::GetCursorScreenPos(); auto* d = ImGui::GetWindowDrawList(); bool r = false; ImGui::PushID(id); if (title) { d->AddText({ p.x + 16 * U, p.y }, IM_COL32(205, 205, 205, 255), title); p.y += 14 * U; }
    ImVec2 a = { p.x + 16 * U, p.y }, b = { std::min(Right() - 8 * U, a.x + 170 * U), p.y + 18 * U }; if (Hot(a, b, "cmb")) ImGui::OpenPopup("list"); int c = ImGui::IsItemHovered() ? 42 : 34;
    d->AddRectFilled(a, b, IM_COL32(c, c, c, 255)); d->AddRect(a, b, IM_COL32(12, 12, 12, 255)); d->AddText({ a.x + 7 * U, a.y + 2 * U }, IM_COL32(160, 160, 160, 255), names.begin()[*v]); d->AddTriangleFilled({ b.x - 12 * U, a.y + 7 * U }, { b.x - 6 * U, a.y + 7 * U }, { b.x - 9 * U, a.y + 11 * U }, IM_COL32(160, 160, 160, 255));
    ImGui::SetNextWindowPos({ a.x, b.y }); ImGui::SetNextWindowSize({ b.x - a.x, 0 });
    if (ImGui::BeginPopup("list")) { int i = 0; for (auto n : names) { if (ImGui::Selectable(n, i == *v)) { *v = i; r = true; } i++; } ImGui::EndPopup(); }
    ImGui::PopID(); Next(p.x, p.y + 22 * U); return r;
}

inline void Text(const std::string& s, int shade = 150) { ImVec2 p = ImGui::GetCursorScreenPos(); float w = Right() - p.x - 16 * U; ImGui::GetWindowDrawList()->AddText(Font, Font->FontSize, { p.x + 16 * U, p.y }, IM_COL32(shade, shade, shade, 255), s.c_str(), nullptr, w); Next(p.x, p.y + Font->CalcTextSizeA(Font->FontSize, 9999, w, s.c_str()).y + 2 * U); }
inline void KeyRow(const char* name, int* key) { ImVec2 p = ImGui::GetCursorScreenPos(); ImGui::GetWindowDrawList()->AddText({ p.x + 16 * U, p.y }, IM_COL32(205, 205, 205, 255), name); KeyBox(key, nullptr, p.y, Right()); Next(p.x, p.y + 16 * U); }
inline void ColorRow(const char* name, int opt) { ImVec2 p = ImGui::GetCursorScreenPos(); ImGui::GetWindowDrawList()->AddText({ p.x + 16 * U, p.y }, IM_COL32(205, 205, 205, 255), name); Swatch(opt, p.y, Right()); Next(p.x, p.y + 16 * U); }

inline void Input(const char* id, char* b, int n, const char* hint, bool number = false) {
    ImVec2 p = ImGui::GetCursorScreenPos(); ImGui::SetCursorScreenPos({ p.x + 16 * U, p.y }); ImGui::SetNextItemWidth(std::min(170 * U, Right() - p.x - 24 * U)); ImGui::InputTextWithHint(id, hint, b, n, number ? ImGuiInputTextFlags_CharsDecimal : 0); Next(p.x, p.y + 21 * U);
}
inline void List(const char* id, float h, const std::function<void()>& body) {
    ImVec2 p = ImGui::GetCursorScreenPos(); ImGui::SetCursorScreenPos({ p.x + 16 * U, p.y }); ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, { 6 * U, 4 * U }); ImGui::PushStyleColor(ImGuiCol_ChildBg, IM_COL32(32, 32, 32, 255));
    ImGui::BeginChild(id, { Right() - p.x - 24 * U, h * U }, ImGuiChildFlags_Borders | ImGuiChildFlags_AlwaysUseWindowPadding); body(); ImGui::EndChild(); ImGui::PopStyleColor(); ImGui::PopStyleVar(); Next(p.x, p.y + (h + 4) * U);
}
inline void NeedPlayer(const std::function<void()>& go) { if (G[O_r_free]) go(); else Say("Works while you can walk around"); }

inline void FightTab() {
    Group("Fight", 8, 12, 232, 206, [] {
        Check(O_god, nullptr, true); Check(O_onehit, nullptr, true); Check(O_perfect, nullptr, true); Check(O_spareable, nullptr, true); Check(O_skipturn, nullptr, true); Check(O_heartspeedon, nullptr, true); Slide(O_heartspeed, 1, 12, 1, "%.0f");
        Text("One hit kill needs your attack to land, so turn on perfect hits too.", 100);
    });
    Group("Skip fights", 8, 234, 232, 178, [] {
        Check(O_noencounter, nullptr, true); int v = (int)G[O_autoskip]; if (Combo("auto", &v, { "Off", "Spare them", "Kill them" }, "Skip normal fights")) { G[O_autoskip] = v; SaveConfig(); }
        KeyRow("Skip now, spare", &ActBinds[A_SPARE].key); KeyRow("Skip now, kill", &ActBinds[A_KILL].key); Text("Bosses and story fights can't be skipped, their scenes would break. God mode and one hit kill still work there.", 100);
    });
    Group("Start a fight", 248, 12, 232, 400, [] {
        static char q[32]; static bool bosses; Input("##fs", q, 32, "search"); ImVec2 p = ImGui::GetCursorScreenPos(); ImGui::PushID("b"); if (Hot(p, { p.x + 120 * U, p.y + 14 * U }, "bosses")) bosses = !bosses; ImGui::PopID();
        auto* d = ImGui::GetWindowDrawList(); d->AddRectFilled({ p.x, p.y + 4 * U }, { p.x + 7 * U, p.y + 11 * U }, bosses ? Accent() : IM_COL32(70, 70, 70, 255)); d->AddText({ p.x + 16 * U, p.y }, IM_COL32(205, 205, 205, 255), "Show story fights"); Next(p.x, p.y + 18 * U);
        List("##fights", 268, [] { for (auto& f : FIGHTS) if (f.id > 1 && (bosses || !f.story) && Match(f.name, q)) { ImGui::PushID(f.id); if (ImGui::Selectable(f.name)) NeedPlayer([&] { Send(C_FIGHT, f.id); Say(std::string("Fight: ") + f.name); }); ImGui::PopID(); } });
        Text("Story fights out of place can get stuck. Save first.", 100);
    });
}

inline void PlayerTab() {
    Group("Stats", 8, 12, 232, 254, [] {
        Check(O_goldlock, nullptr, true); Slide(O_gold, 0, 9999, 1, "%.0f G"); if (Button("Max gold")) { Send(C_GOLD, 9999); Say("Gold is 9999"); }
        static double lv = 20; double was = G[255]; G[255] = lv; Slide(255, 1, 20, 1, "LV %.0f", "Level"); lv = G[255]; G[255] = was; if (Button("Set level")) { Send(C_LEVEL, lv); Say("LV " + std::to_string((int)lv)); }
        Check(O_atkon); Slide(O_atk, 0, 999, 1, "%.0f"); Check(O_defon); Slide(O_def, 0, 999, 1, "%.0f"); Check(O_maxhpon); Slide(O_maxhp, 1, 999, 1, "%.0f");
    });
    Group("Now", 8, 282, 232, 130, [] {
        char t[200]; snprintf(t, 200, "HP %.0f / %.0f\nLV %.0f   EXP %.0f\nGold %.0f   Kills %.0f\nATK %.0f   DEF %.0f", G[O_r_hp], G[O_r_maxhp], G[O_r_lv], G[O_r_xp], G[O_r_gold], G[O_r_kills], G[O_r_at], G[O_r_df]); Text(t, 180);
        if (Button("Heal")) Do(A_HEAL); if (Button("Set kills to 0")) { Send(C_KILLS, 0); Say("Kills set to 0"); }
    });
    Group("Items", 248, 12, 232, 254, [] {
        static int slot; static char q[32]; List("##slots", 94, [] { for (int i = 0; i < 8; i++) { ImGui::PushID(i); if (ImGui::Selectable((std::to_string(i + 1) + "  " + ItemName((int)G[200 + i])).c_str(), slot == i)) slot = i; ImGui::PopID(); } });
        Input("##is", q, 32, "search an item"); List("##items", 84, [] { for (int i = 0; i < 65; i++) if ((!i || Texts.count(2000 + i)) && Match(ItemName(i), q)) { ImGui::PushID(i); if (ImGui::Selectable(ItemName(i).c_str())) { Send(C_ITEM, slot, i); Say("Slot " + std::to_string(slot + 1) + ": " + ItemName(i)); if (i && slot < 7) slot++; } ImGui::PopID(); } });
        Text("Pick a slot, then an item. Keep them in order, the game stops at the first empty one.", 100);
    });
    Group("Gear", 248, 282, 232, 130, [] {
        static const short W[] = { 3, 13, 14, 25, 45, 47, 49, 51, 52 }, A[] = { 4, 12, 15, 24, 44, 46, 48, 50, 53, 64 };
        List("##gear", 102, [] { for (int k = 0; k < 2; k++) { ImGui::TextDisabled(k ? "Armor" : "Weapon"); for (int id : k ? std::vector<short>(A, A + 10) : std::vector<short>(W, W + 9)) { ImGui::PushID(id); if (ImGui::Selectable(ItemName(id).c_str(), (int)G[k ? O_r_armor : O_r_weapon] == id)) Send(k ? C_ARMOR : C_WEAPON, id); ImGui::PopID(); } } });
    });
}

inline void VisualsTab() {
    Group("ESP", 8, 12, 232, 222, [] {
        Check(O_espbullet, nullptr, true, O_bulletcol); Check(O_tracers, "Bullet lines"); Check(O_espmonster, nullptr, true, O_espmoncol); Check(O_esphp, "Health bars"); Check(O_espheart, nullptr, true, O_espheartcol);
        Check(O_espdoor, nullptr, true, O_doorcol); Check(O_espthing, nullptr, true, O_thingcol); Check(O_espname, "Names"); Check(O_espwall, nullptr, true);
    });
    Group("Screen", 8, 250, 232, 162, [] { Check(O_watermark, "Watermark"); Check(O_bindlist, "Active keys list"); Check(O_statlist, "Stats list"); Check(O_notify, "Messages"); ColorRow("Menu color", O_accent); });
    Group("Chams", 248, 12, 232, 222, [] {
        Check(O_chamheart, nullptr, true, O_heartcol); Check(O_champlayer, nullptr, true, O_playercol); Check(O_chammonster, nullptr, true, O_monstercol); Slide(O_chamalpha, 0.1, 1, 0.05, "%.2f", "Strength"); Text("Bosses made of moving parts keep their own colors.", 100); Check(O_rainbow, nullptr, true);
        Check(O_trail, nullptr, true, O_trailcol); Slide(O_traillen, 1, 31, 1, "%.0f", "Trail length");
    });
    Group("Window", 248, 250, 232, 162, [] {
        int v = (int)G[O_window] - 1; if (Combo("win", &v, { "640 x 480", "1280 x 960", "1920 x 1440" }, "Window size")) { G[O_window] = v + 1; Send(C_WINDOW, v + 1); SaveConfig(); } Text("F4 is the game's own fullscreen key.", 100);
    });
}

inline void WorldTab() {
    Group("Move", 8, 12, 232, 222, [] {
        Check(O_noclip, nullptr, true); Slide(O_walk, 0, 5, 1, "+%.0f", "Walk faster"); Check(O_speedon, "Speed up the game", true); Slide(O_speedset, 1.25, 6, 0.25, "%.2fx"); Check(O_slowon, nullptr, true); Slide(O_slowset, 0.1, 0.9, 0.05, "%.2fx"); Check(O_fasttext, nullptr, true);
    });
    Group("Story", 8, 250, 232, 162, [] {
        static char f[8] = "0", v[12] = "0"; Text("Story flag number, then its value", 180); Input("##flag", f, 8, "flag", true); Input("##val", v, 12, "value", true); int n = std::clamp(atoi(f), 0, 511);
        if (Button("Set flag")) { Send(C_FLAG, n, atof(v)); Say("Flag " + std::to_string(n) + " set"); } if (Button("Read flag")) Send(C_READFLAG, n); char t[64]; snprintf(t, 64, "Read: %.0f    Plot: %.0f", G[O_r_flag], G[O_r_plot]); Text(t);
    });
    Group("Teleport", 248, 12, 232, 400, [] {
        static char q[32]; static int area; Input("##rs", q, 32, "search a room"); Combo("area", &area, { "Everywhere", "Ruins", "Snowdin", "Waterfall", "Hotland", "Core", "New Home", "True Lab" });
        static const char* const K[] = { "", "ruins", "tundra", "water", "fire", "core", "castle", "truelab" };
        List("##rooms", 268, [] { for (int i : ROOMS) { std::string n = RoomName(i); if (!Match(n, q) || !Match(n, K[area])) continue; ImGui::PushID(i); if (ImGui::Selectable(n.c_str(), (int)G[O_r_room] == i)) NeedPlayer([&] { Send(C_ROOM, i); Say("Teleport: " + n); }); ImGui::PopID(); } });
        Text("If you land in a wall, turn on walk through walls.", 100);
    });
}

inline void SettingsTab() {
    Group("Your save", 8, 12, 232, 254, [] {
        Text("UnderSense plays on its own copy of your save. The real one is never changed, and it comes back when you turn UnderSense off in the launcher.", 180);
        if (Button("Save here")) NeedPlayer([] { Send(C_SAVE); Say("Saved to the UnderSense copy"); });
        static DWORD sure; bool ask = sure && GetTickCount() - sure < 4000; if (Button(ask ? "Click again to replace##c" : "Copy my real save in##c")) { if (ask) { CopySaves(RealSaves, MySaves); sure = 0; Say("Copied. Load it from the title screen"); } else sure = GetTickCount(); }
        Text("That one replaces your UnderSense save with the real one.", 100);
    });
    Group("Keys", 248, 12, 232, 254, [] {
        KeyRow("Menu", &MenuKey); for (int i = 0; i < A_COUNT; i++) KeyRow(ACT_NAMES[i], &ActBinds[i].key); Text("Every switch with a [-] next to it can have a key too. Right click the key to change between toggle and hold.", 100);
        if (Button("Turn everything off")) { for (int i : { O_god, O_onehit, O_perfect, O_spareable, O_autoskip, O_skipturn, O_noencounter, O_noclip, O_walk, O_heartspeedon, O_fasttext, O_goldlock, O_atkon, O_defon, O_maxhpon, O_speedon, O_slowon, O_espbullet, O_espmonster, O_espheart, O_espdoor, O_espthing, O_espwall, O_chamheart, O_champlayer, O_chammonster, O_trail, O_rainbow }) G[i] = 0; SaveConfig(); Say("Everything is off"); }
    });
    Group("About", 8, 282, 472, 130, [] { Text("UnderSense 1.0", 210); Text("Undertale is singleplayer, so nobody else is affected. Your game file isn't changed: the cheats run from a second copy in AppData\\Local\\UnderSense."); });
}

inline const char* const ICONS[5][11] = {
    { "...........", ".##.....##.", "####...####", "###########", "###########", "###########", ".#########.", "..#######..", "...#####...", "....###....", ".....#....." },
    { "....###....", "...#####...", "...#####...", "...#####...", "....###....", "..#######..", ".#########.", ".#########.", ".##.###.##.", "...##.##...", "...##.##..." },
    { "...........", "...#####...", ".##.....##.", "##..###..##", "#..#####..#", "#..##.##..#", "#..#####..#", "##..###..##", ".##.....##.", "...#####...", "..........." },
    { "...#####...", "..#..#..#..", ".#...#...#.", "#....#....#", "#....#....#", "###########", "#....#....#", "#....#....#", ".#...#...#.", "..#..#..#..", "...#####..." },
    { "....###....", ".#..###..#.", "###########", ".####.####.", "..##...##..", "###.....###", "..##...##..", ".####.####.", "###########", ".#..###..#.", "....###...." },
};

inline void Menu() {
    const float W = 560, H = 440; ImGui::SetNextWindowSize({ W * U, H * U }); static ImVec2 was; auto z = ImGui::GetIO().DisplaySize; if (was.x != z.x || was.y != z.y) { was = z; ImGui::SetNextWindowPos({ std::max(0.f, (z.x - W * U) / 2), std::max(0.f, (z.y - H * U) / 2) }); }
    ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 }); ImGui::Begin("UnderSense", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_NoBackground | ImGuiWindowFlags_NoScrollWithMouse); ImGui::PopStyleVar();
    ImVec2 o = ImGui::GetWindowPos(), e = { o.x + W * U, o.y + H * U }; auto* d = ImGui::GetWindowDrawList(); int shades[] = { 12, 60, 40, 40, 40, 60, 20 };
    for (int i = 0; i < 7; i++) d->AddRectFilled({ o.x + i, o.y + i }, { e.x - i, e.y - i }, IM_COL32(shades[i], shades[i], shades[i], 255));
    for (float y = o.y + 7; y < e.y - 7; y += 4) d->AddRectFilled({ o.x + 7, y }, { e.x - 7, y + 2 }, IM_COL32(16, 16, 16, 255));
    float m = (o.x + e.x) / 2; ImU32 a = IM_COL32(55, 177, 218, 255), b = IM_COL32(201, 84, 192, 255), c = IM_COL32(204, 227, 54, 255); d->AddRectFilledMultiColor({ o.x + 7, o.y + 7 }, { m, o.y + 9 }, a, b, b, a); d->AddRectFilledMultiColor({ m, o.y + 7 }, { e.x - 7, o.y + 9 }, b, c, c, b);
    d->AddRectFilled({ o.x + 7, o.y + 10 }, { o.x + 62 * U, e.y - 7 }, IM_COL32(12, 12, 12, 255)); d->AddLine({ o.x + 62 * U, o.y + 10 }, { o.x + 62 * U, e.y - 7 }, IM_COL32(48, 48, 48, 255));
    for (int i = 0; i < 5; i++) {
        ImVec2 p = { o.x + 7, o.y + (14 + i * 70) * U }, q = { o.x + 62 * U + 1, p.y + 70 * U }; ImGui::PushID(i); if (Hot(p, q, "tab")) Tab = i; bool hot = ImGui::IsItemHovered(); ImGui::PopID();
        if (Tab == i) { d->AddRectFilled(p, q, IM_COL32(20, 20, 20, 255)); d->AddLine(p, { q.x, p.y }, IM_COL32(48, 48, 48, 255)); d->AddLine({ p.x, q.y }, q, IM_COL32(48, 48, 48, 255)); }
        int shade = Tab == i ? 215 : hot ? 150 : 90; ImU32 ink = Tab == i && !i ? IM_COL32(235, 40, 50, 255) : IM_COL32(shade, shade, shade, 255); float s = 2.2f * U; ImVec2 g = { (p.x + q.x) / 2 - 5.5f * s, (p.y + q.y) / 2 - 5.5f * s };
        for (int y = 0; y < 11; y++) for (int x = 0; x < 11; x++) if (ICONS[i][y][x] == '#') d->AddRectFilled({ g.x + x * s, g.y + y * s }, { g.x + (x + 1) * s, g.y + (y + 1) * s }, ink);
    }
    ImGui::SetCursorScreenPos({ o.x + 63 * U, o.y + 12 * U }); ImGui::BeginChild("page", { (W - 63) * U - 7, (H - 12) * U - 8 }, 0, ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoScrollWithMouse);
    if (Tab == 0) FightTab(); else if (Tab == 1) PlayerTab(); else if (Tab == 2) VisualsTab(); else if (Tab == 3) WorldTab(); else SettingsTab();
    ImGui::EndChild(); ImGui::End();
}

inline void Panel(ImVec2 p, float w, const char* title, const std::vector<std::pair<std::string, std::string>>& rows, bool right) {
    auto* d = ImGui::GetForegroundDrawList(); float h = (18 + rows.size() * 14) * U; if (right) p.x -= w * U; ImVec2 e = { p.x + w * U, p.y + h };
    d->AddRectFilled(p, e, IM_COL32(18, 18, 18, 235)); d->AddRect(p, e, IM_COL32(60, 60, 60, 255)); d->AddRectFilled({ p.x + 1, p.y + 1 }, { e.x - 1, p.y + 3 }, Accent()); d->AddText(Bold, Bold->FontSize, { p.x + 6 * U, p.y + 3 * U }, IM_COL32(225, 225, 225, 255), title); float y = p.y + 17 * U;
    for (auto& [l, r] : rows) { d->AddText({ p.x + 6 * U, y }, IM_COL32(185, 185, 185, 255), l.c_str()); float t = Font->CalcTextSizeA(Font->FontSize, 9999, 0, r.c_str()).x; d->AddText({ e.x - 6 * U - t, y }, IM_COL32(140, 140, 140, 255), r.c_str()); y += 14 * U; }
}

inline void Overlay() {
    auto* d = ImGui::GetBackgroundDrawList(); ImVec2 z = ImGui::GetIO().DisplaySize; float s = std::min(z.x / 640, z.y / 480), ox = (z.x - 640 * s) / 2, oy = (z.y - 480 * s) / 2; double vw = G[222] ? G[222] : 640, vh = G[223] ? G[223] : 480;
    auto At = [&](float x, float y) { return ImVec2(ox + (float)((x - G[220]) / vw * 640) * s, oy + (float)((y - G[221]) / vh * 480) * s); }; ImVec2 me = At((float)G[224], (float)G[225]);
    for (auto& b : Boxes) {
        ImVec2 p = At(b.x1, b.y1), q = At(b.x2, b.y2); if (q.x < 0 || q.y < 0 || p.x > z.x || p.y > z.y) continue; const int cols[] = { O_bulletcol, O_espmoncol, O_espheartcol, O_doorcol, O_thingcol }; ImU32 c = b.kind == 5 ? IM_COL32(150, 150, 150, 110) : Col(G[cols[b.kind]]);
        if (b.kind != 5) { d->AddRect({ p.x - 1, p.y - 1 }, { q.x + 1, q.y + 1 }, IM_COL32(0, 0, 0, 150)); d->AddRect({ p.x + 1, p.y + 1 }, { q.x - 1, q.y - 1 }, IM_COL32(0, 0, 0, 150)); } d->AddRect(p, q, c);
        if (b.kind == 0 && G[O_tracers] && G[224] >= 0) d->AddLine(me, { (p.x + q.x) / 2, (p.y + q.y) / 2 }, Col(G[O_bulletcol], 110));
        if (b.kind == 1 && G[O_esphp] && b.max > 0) { float t = (float)std::clamp(b.hp / b.max, 0.0, 1.0), top = q.y - (q.y - p.y) * t; d->AddRectFilled({ p.x - 7 * U, p.y - 1 }, { p.x - 3 * U, q.y + 1 }, IM_COL32(0, 0, 0, 190)); d->AddRectFilled({ p.x - 7 * U + 1, top }, { p.x - 3 * U - 1, q.y }, IM_COL32((int)(255 * (1 - t)), (int)(200 * t + 30), 40, 255)); char v[32]; snprintf(v, 32, "%.0f", std::max(0.0, b.hp)); Label(d, { p.x - 7 * U, q.y + 1 * U }, IM_COL32(230, 230, 230, 255), v); }
        if (G[O_espname] && !b.label.empty() && b.kind != 5) { std::string n = b.label; if (n.rfind("obj_", 0) == 0) n = n.substr(4); std::replace(n.begin(), n.end(), '_', ' '); n.erase(0, n.find_first_not_of(' ')); float t = Font->CalcTextSizeA(Font->FontSize, 9999, 0, n.c_str()).x; Label(d, { (p.x + q.x - t) / 2, p.y - 15 * U }, IM_COL32(230, 230, 230, 255), n.c_str()); }
    }
    auto* f = ImGui::GetForegroundDrawList(); float y = 8 * U;
    if (G[O_watermark]) {
        SYSTEMTIME t; GetLocalTime(&t); char v[64]; snprintf(v, 64, "sense  |  %.0f fps  |  %02d:%02d", ImGui::GetIO().Framerate, t.wHour, t.wMinute); float a = Bold->CalcTextSizeA(Bold->FontSize, 9999, 0, "under").x, w = a + Bold->CalcTextSizeA(Bold->FontSize, 9999, 0, v).x + 14 * U; ImVec2 p = { z.x - w - 8 * U, y }, e = { z.x - 8 * U, y + 19 * U };
        f->AddRectFilled(p, e, IM_COL32(18, 18, 18, 235)); f->AddRect(p, e, IM_COL32(60, 60, 60, 255)); f->AddRectFilled({ p.x + 1, p.y + 1 }, { e.x - 1, p.y + 3 }, Accent()); f->AddText(Bold, Bold->FontSize, { p.x + 7 * U, p.y + 4 * U }, IM_COL32(225, 225, 225, 255), "under"); f->AddText(Bold, Bold->FontSize, { p.x + 7 * U + a, p.y + 4 * U }, Accent(), v, v + 5); f->AddText(Bold, Bold->FontSize, { p.x + 7 * U + a + Bold->CalcTextSizeA(Bold->FontSize, 9999, 0, v, v + 5).x, p.y + 4 * U }, IM_COL32(190, 190, 190, 255), v + 5); y += 25 * U;
    }
    if (G[O_bindlist]) { std::vector<std::pair<std::string, std::string>> r; for (auto& [i, b] : Binds) if (b.key && G[i]) r.push_back({ OptName(i), "[" + KeyName(b.key) + "]" }); if (!r.empty()) { Panel({ z.x - 8 * U, y }, 150, "keys", r, true); y += (24 + r.size() * 14) * U; } }
    if (G[O_statlist]) { char a[24], b[24], c[24], e[24]; snprintf(a, 24, "%.0f / %.0f", G[O_r_hp], G[O_r_maxhp]); snprintf(b, 24, "%.0f", G[O_r_gold]); snprintf(c, 24, "%.0f", G[O_r_lv]); snprintf(e, 24, "%.0f", G[O_r_kills]); Panel({ z.x - 8 * U, y }, 150, "stats", { { "hp", a }, { "gold", b }, { "lv", c }, { "kills", e }, { "room", RoomName((int)G[O_r_room]) } }, true); }
    if (DWORD age = GetTickCount() - NoteTime; G[O_notify] && !Note.empty() && age < 3000) { int a = age > 2500 ? (3000 - age) / 2 : 255; f->AddRectFilled({ 8 * U, 8 * U }, { 22 * U + Font->CalcTextSizeA(Font->FontSize, 9999, 0, Note.c_str()).x, 27 * U }, IM_COL32(18, 18, 18, a * 235 / 255)); f->AddRectFilled({ 8 * U, 8 * U }, { 10 * U, 27 * U }, Accent(a)); f->AddText({ 15 * U, 11 * U }, IM_COL32(225, 225, 225, a), Note.c_str()); }
}

inline void MenuInit() {
    wchar_t dir[MAX_PATH]; GetWindowsDirectoryW(dir, MAX_PATH); char path[MAX_PATH * 2]; auto* a = ImGui::GetIO().Fonts; ImVec2 z = ImGui::GetIO().DisplaySize; U = 1;
    auto Load = [&](const wchar_t* n, float s) { WideCharToMultiByte(CP_UTF8, 0, (std::wstring(dir) + L"\\Fonts\\" + n).c_str(), -1, path, sizeof path, nullptr, nullptr); ImFont* f = GetFileAttributesW((std::wstring(dir) + L"\\Fonts\\" + n).c_str()) == INVALID_FILE_ATTRIBUTES ? nullptr : a->AddFontFromFileTTF(path, s); return f ? f : a->AddFontDefault(); };
    Font = Load(L"verdana.ttf", 11); Bold = Load(L"verdanab.ttf", 11);
    ImGuiStyle& s = ImGui::GetStyle(); s.WindowRounding = s.ChildRounding = s.FrameRounding = s.PopupRounding = s.ScrollbarRounding = s.GrabRounding = 0; s.ScrollbarSize = 5; s.PopupBorderSize = 1; s.ItemSpacing = { 4, 3 }; s.FramePadding = { 6, 3 }; s.WindowMinSize = { 1, 1 };
    auto* c = s.Colors; c[ImGuiCol_PopupBg] = { 0.13f, 0.13f, 0.13f, 1 }; c[ImGuiCol_Border] = { 0.05f, 0.05f, 0.05f, 1 }; c[ImGuiCol_FrameBg] = { 0.13f, 0.13f, 0.13f, 1 }; c[ImGuiCol_Text] = { 0.8f, 0.8f, 0.8f, 1 }; c[ImGuiCol_TextDisabled] = { 0.45f, 0.45f, 0.45f, 1 }; c[ImGuiCol_ScrollbarBg] = { 0.1f, 0.1f, 0.1f, 1 }; c[ImGuiCol_ScrollbarGrab] = c[ImGuiCol_ScrollbarGrabHovered] = c[ImGuiCol_ScrollbarGrabActive] = { 0.28f, 0.28f, 0.28f, 1 };
    RECT r; SystemParametersInfoW(SPI_GETWORKAREA, 0, &r, 0);
    if (G[O_window] > 1) { if (r.right - r.left < 640 * G[O_window] || r.bottom - r.top < 480 * G[O_window] + 32) G[O_window] = 1; else Send(C_WINDOW, G[O_window]); }
}

inline void DrawAll() {
    if (G[O_rainbow]) { float r, g, b; ImGui::ColorConvertHSVtoRGB((GetTickCount() % 4000) / 4000.f, 0.75f, 1, r, g, b); G[O_heartcol] = G[O_playercol] = G[O_monstercol] = G[O_trailcol] = (int)(r * 255) | (int)(g * 255) << 8 | (int)(b * 255) << 16; }
    auto* c = ImGui::GetStyle().Colors; ImVec4 a = ImGui::ColorConvertU32ToFloat4(Accent()); c[ImGuiCol_Header] = { a.x, a.y, a.z, 0.35f }; c[ImGuiCol_HeaderHovered] = { a.x, a.y, a.z, 0.25f }; c[ImGuiCol_HeaderActive] = { a.x, a.y, a.z, 0.5f }; c[ImGuiCol_TextSelectedBg] = { a.x, a.y, a.z, 0.4f };
    Overlay(); if (Open) Menu(); else Waiting = nullptr;
}
