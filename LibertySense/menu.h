#pragma once
#include "cheats.h"
#include "imgui.h"
#include <cstdio>

inline int g_menuKey = VK_INSERT, g_panicKey = VK_END;
inline int* g_binding;
inline int g_accent, g_tab;
inline float g_scale = 1;
inline ImFont *g_font, *g_small;

struct Accent { const char* name; ImU32 color; };
inline const Accent g_accents[] = {
    { "Green", IM_COL32(154, 197, 39, 255) }, { "Blue", IM_COL32(78, 154, 232, 255) }, { "Red", IM_COL32(226, 74, 74, 255) },
    { "Orange", IM_COL32(236, 150, 46, 255) }, { "Purple", IM_COL32(168, 104, 232, 255) },
};
inline ImU32 AccentColor() { return g_accents[g_accent].color; }
inline ImU32 Darker(ImU32 c, float k) { return IM_COL32((c & 255) * k, (c >> 8 & 255) * k, (c >> 16 & 255) * k, 255); }
inline float S(float v) { return floorf(v * g_scale + 0.5f); }

inline std::string KeyName(int key)
{
    if (!key)
        return "-";
    static const std::map<int, const char*> named = { { VK_INSERT, "INS" }, { VK_DELETE, "DEL" }, { VK_HOME, "HOME" }, { VK_END, "END" }, { VK_PRIOR, "PGUP" }, { VK_NEXT, "PGDN" }, { VK_MBUTTON, "M3" }, { VK_XBUTTON1, "M4" }, { VK_XBUTTON2, "M5" }, { VK_UP, "UP" }, { VK_DOWN, "DOWN" }, { VK_LEFT, "LEFT" }, { VK_RIGHT, "RIGHT" } };
    if (auto it = named.find(key); it != named.end())
        return it->second;
    char text[32] = {};
    GetKeyNameTextA(MapVirtualKeyA(key, MAPVK_VK_TO_VSC) << 16, text, sizeof(text));
    for (char& c : text)
        c = (char)toupper(c);
    return text[0] ? text : std::to_string(key);
}

inline void Text(ImDrawList* d, ImVec2 at, ImU32 color, const char* text, ImFont* font = nullptr)
{
    font = font ? font : g_font;
    int a = color >> 24;
    for (auto o : { ImVec2(1, 0), ImVec2(-1, 0), ImVec2(0, 1), ImVec2(0, -1) })
        d->AddText(font, font->FontSize, { at.x + o.x, at.y + o.y }, IM_COL32(0, 0, 0, a * 3 / 4), text);
    d->AddText(font, font->FontSize, at, color, text);
}
inline ImVec2 Measure(const char* text, ImFont* font = nullptr)
{
    font = font ? font : g_font;
    return font->CalcTextSizeA(font->FontSize, FLT_MAX, 0, text);
}

inline void Tip(const char* text)
{
    if (!*text || !ImGui::IsItemHovered())
        return;
    ImGui::BeginTooltip();
    ImGui::PushTextWrapPos(S(260));
    ImGui::TextUnformatted(text);
    ImGui::PopTextWrapPos();
    ImGui::EndTooltip();
}

inline void KeyTag(int& key, float y)
{
    std::string text = g_binding == &key ? "[...]" : "[" + KeyName(key) + "]";
    ImVec2 size = Measure(text.c_str(), g_small);
    ImGui::SameLine();
    ImGui::SetCursorScreenPos({ ImGui::GetWindowPos().x + ImGui::GetWindowWidth() - S(20) - size.x, y });
    ImGui::PushID(&key);
    ImVec2 at = ImGui::GetCursorScreenPos();
    if (ImGui::InvisibleButton("key", { size.x + S(4), S(14) }))
        g_binding = &key;
    bool hot = ImGui::IsItemHovered();
    if (ImGui::IsItemClicked(ImGuiMouseButton_Right))
        key = 0, g_save = true;
    ImGui::GetWindowDrawList()->AddText(g_small, g_small->FontSize, { at.x, at.y + S(1) }, g_binding == &key ? AccentColor() : hot ? IM_COL32(200, 200, 200, 255) : IM_COL32(105, 105, 105, 255), text.c_str());
    Tip("Click, then press a key. Right click clears it.");
    ImGui::PopID();
}

inline void Box(ImDrawList* d, ImVec2 at, bool on, bool hot)
{
    float s = S(9);
    ImU32 top = on ? AccentColor() : hot ? IM_COL32(92, 92, 92, 255) : IM_COL32(75, 75, 75, 255), low = Darker(top, 0.7f);
    d->AddRectFilledMultiColor(at, { at.x + s, at.y + s }, top, top, low, low);
    d->AddRect(at, { at.x + s, at.y + s }, IM_COL32(8, 8, 8, 255));
}

inline void Check(int id, bool key = true)
{
    Toggle& t = g_toggles[id];
    ImGui::PushID(id);
    ImVec2 at = ImGui::GetCursorScreenPos();
    if (ImGui::InvisibleButton("on", { Measure(t.label).x + S(22), S(17) }))
        t.on = !t.on, g_save = true;
    ImDrawList* d = ImGui::GetWindowDrawList();
    Box(d, { at.x, at.y + S(4) }, t.on, ImGui::IsItemHovered());
    d->AddText({ at.x + S(18), at.y + S(1) }, IM_COL32(205, 205, 205, 255), t.label);
    Tip(t.tip);
    if (key)
        KeyTag(t.key, at.y);
    ImGui::PopID();
}

inline void Slide(int id)
{
    Slider& s = g_sliders[id];
    ImGui::PushID(1000 + id);
    ImVec2 at = ImGui::GetCursorScreenPos();
    float w = ImGui::GetWindowWidth() - S(56), h = S(7);
    ImGui::InvisibleButton("slide", { w + S(18), S(18) });
    bool hot = ImGui::IsItemHovered() || ImGui::IsItemActive();
    float x = at.x + S(18), y = at.y + S(3);
    if (ImGui::IsItemActive())
    {
        float k = std::clamp((ImGui::GetIO().MousePos.x - x) / w, 0.f, 1.f);
        s.value = std::clamp(roundf((s.min + (s.max - s.min) * k) / s.step) * s.step, s.min, s.max);
        g_save = true;
    }
    // The wheel sets exact values, which dragging a short bar can't.
    if (ImGui::IsItemHovered() && ImGui::GetIO().MouseWheel)
        s.value = std::clamp(s.value + s.step * (ImGui::GetIO().MouseWheel > 0 ? 1 : -1), s.min, s.max), g_save = true;
    ImGui::SetItemKeyOwner(ImGuiKey_MouseWheelY);
    ImDrawList* d = ImGui::GetWindowDrawList();
    float k = (s.value - s.min) / (s.max - s.min);
    ImU32 back = hot ? IM_COL32(66, 66, 66, 255) : IM_COL32(52, 52, 52, 255), a = AccentColor(), b = Darker(a, 0.7f);
    d->AddRectFilled({ x, y }, { x + w, y + h }, back);
    d->AddRectFilledMultiColor({ x, y }, { x + w * k, y + h }, a, a, b, b);
    d->AddRect({ x, y }, { x + w, y + h }, IM_COL32(8, 8, 8, 255));
    char text[32];
    snprintf(text, sizeof(text), s.format, s.value);
    ImVec2 size = Measure(text);
    Text(d, { std::clamp(x + w * k - size.x / 2, x, x + w - size.x), y + h - S(5) }, IM_COL32(225, 225, 225, 255), text);
    ImGui::PopID();
}

inline bool Push(const char* label, float width = 0)
{
    ImVec2 at = ImGui::GetCursorScreenPos(), size = { width ? width : ImGui::GetContentRegionAvail().x, S(21) };
    bool hit = ImGui::InvisibleButton(label, size);
    ImDrawList* d = ImGui::GetWindowDrawList();
    int c = ImGui::IsItemActive() ? 26 : ImGui::IsItemHovered() ? 46 : 36;
    ImVec2 end = { at.x + size.x, at.y + size.y }, t = Measure(label);
    d->AddRectFilledMultiColor(at, end, IM_COL32(c, c, c, 255), IM_COL32(c, c, c, 255), IM_COL32(c - 7, c - 7, c - 7, 255), IM_COL32(c - 7, c - 7, c - 7, 255));
    d->AddRect(at, end, IM_COL32(8, 8, 8, 255));
    d->AddRect({ at.x + 1, at.y + 1 }, { end.x - 1, end.y - 1 }, IM_COL32(52, 52, 52, 255));
    d->AddText({ floorf(at.x + (size.x - t.x) / 2), floorf(at.y + (size.y - t.y) / 2) }, IM_COL32(210, 210, 210, 255), label);
    return hit;
}

inline void Press(int id, const char* tip = "")
{
    float y = ImGui::GetCursorScreenPos().y;
    if (Push(g_actions[id].label, ImGui::GetContentRegionAvail().x - S(46)))
        Queue(id);
    Tip(tip);
    KeyTag(g_actions[id].key, y + S(3));
}

inline void Group(const char* title, float x, float y, float w, float h)
{
    ImGui::SetCursorPos({ S(x), S(y) });
    ImVec2 a = ImGui::GetCursorScreenPos(), b = { a.x + S(w), a.y + S(h) };
    ImDrawList* d = ImGui::GetWindowDrawList();
    d->AddRectFilled(a, b, IM_COL32(23, 23, 23, 255));
    d->AddRect(a, b, IM_COL32(8, 8, 8, 255));
    d->AddRect({ a.x + 1, a.y + 1 }, { b.x - 1, b.y - 1 }, IM_COL32(44, 44, 44, 255));
    ImVec2 t = Measure(title);
    d->AddRectFilled({ a.x + S(10), a.y }, { a.x + S(18) + t.x, a.y + 2 }, IM_COL32(23, 23, 23, 255));
    Text(d, { a.x + S(14), a.y - floorf(t.y / 2) }, IM_COL32(215, 215, 215, 255), title);
    ImGui::SetCursorScreenPos({ a.x + 2, a.y + S(9) });
    ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, { S(16), S(6) });
    ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing, { S(6), S(4) });
    ImGui::BeginChild(title, { S(w) - 4, S(h) - S(9) - 2 }, ImGuiChildFlags_AlwaysUseWindowPadding);
}
inline void EndGroup()
{
    ImGui::EndChild();
    ImGui::PopStyleVar(2);
}

inline void Icon(ImDrawList* d, int tab, ImVec2 c, ImU32 color)
{
    float s = S(1), w = S(2);
    auto p = [&](float x, float y) { return ImVec2(c.x + x * s, c.y + y * s); };
    switch (tab)
    {
    case 0:
        d->AddCircle(c, 8 * s, color, 0, w);
        for (auto [x, y] : { std::pair{ 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } })
            d->AddLine(p(x * 5, y * 5), p(x * 12, y * 12), color, w);
        break;
    case 1:
        d->AddCircleFilled(p(0, -6), 5 * s, color);
        d->PathArcTo(p(0, 10), 9 * s, 3.1416f, 6.2832f), d->PathFillConvex(color);
        break;
    case 2:
        d->AddRectFilled(p(-12, -7), p(11, -1), color);
        d->AddQuadFilled(p(-11, -1), p(-4, -1), p(-6, 10), p(-12, 10), color);
        d->AddRect(p(-5, -2), p(2, 4), color, 0, 0, w);
        break;
    case 3:
        d->AddCircle(c, 10 * s, color, 0, w);
        d->AddEllipse(c, { 4 * s, 10 * s }, color, 0, 0, w);
        d->AddLine(p(-10, 0), p(10, 0), color, w);
        break;
    case 4:
        d->AddQuadFilled(p(-6, -7), p(6, -7), p(9, -1), p(-9, -1), color);
        d->AddRectFilled(p(-12, -1), p(12, 6), color);
        d->AddCircleFilled(p(-7, 6), 3.5f * s, color);
        d->AddCircleFilled(p(7, 6), 3.5f * s, color);
        break;
    case 5:
        d->PathLineTo(p(-12, 0)), d->PathBezierQuadraticCurveTo(p(0, -13), p(12, 0)), d->PathBezierQuadraticCurveTo(p(0, 13), p(-12, 0)), d->PathStroke(color, 0, w);
        d->AddCircleFilled(c, 3.5f * s, color);
        break;
    case 6:
        d->AddRect(p(-9, -9), p(9, 9), color, 0, 0, w);
        d->AddLine(p(-5, 0), p(5, 0), color, w);
        d->AddLine(p(0, -5), p(0, 5), color, w);
        break;
    case 7:
        for (int n = 0; n < 8; n++)
        {
            float a = n * 0.7854f;
            d->AddLine(p(cosf(a) * 6, sinf(a) * 6), p(cosf(a) * 11, sinf(a) * 11), color, S(4));
        }
        d->AddCircle(c, 6 * s, color, 0, S(4));
        break;
    }
}

inline void Pages()
{
    const float L = 14, R = 254, W = 230;
    switch (g_tab)
    {
    case 0:
        Group("Ragebot", L, 16, W, 176);
        Check(RAGE), Check(SILENT), Check(WALLS);
        ImGui::TextUnformatted("Range");
        Slide(REACH);
        ImGui::TextUnformatted("Shots a second");
        Slide(SHOTS);
        EndGroup();
        Group("Anti-aim", L, 208, W, 192);
        Check(ANTIAIM), Check(SPIN, false), Slide(SPIN_X), Check(JITTER, false), Check(BACKWARDS, false), Check(UPSIDE, false);
        EndGroup();
        Group("Aimbot", R, 16, W, 218);
        Check(AIMBOT);
        ImGui::TextUnformatted("Smooth");
        Slide(AIM_SMOOTH);
        ImGui::TextUnformatted("Circle size");
        Slide(AIM_FOV);
        Check(AIM_CIRCLE), Check(AIM_VISIBLE), Check(TRIGGER);
        EndGroup();
        Group("Targets", R, 250, W, 150);
        Check(AIM_HEAD), Check(AIM_ENEMIES), Check(AIM_SPECIAL);
        EndGroup();
        break;
    case 1:
        Group("Player", L, 16, W, 220);
        Check(GOD), Check(IGNORED), Check(NOWANTED), Check(SIXSTARS), Press(HEAL), Press(ADD_MONEY), Slide(MONEY);
        EndGroup();
        Group("Get around", L, 252, W, 148);
        Press(GO_AIM), Press(SAVE_SPOT), Press(LOAD_SPOT);
        EndGroup();
        Group("Movement", R, 16, W, 384);
        Check(SPEED), Slide(SPEED_X), Check(JUMP), Slide(JUMP_X), Check(FLY), Slide(FLY_SPEED), Check(NOCLIP);
        EndGroup();
        break;
    case 2:
        Group("Guns", L, 16, W, 384);
        Check(AMMO), Check(NORELOAD), Check(NOSPREAD), Check(RAPID), Slide(SHOTS);
        ImGui::Dummy({ 0, S(4) });
        Check(ONEHIT), Check(BOOMSHOTS), Check(HEADPOP);
        EndGroup();
        Group("Take a gun", R, 16, W, 384);
        Press(ALL_GUNS);
        for (int n = 0; n < IM_ARRAYSIZE(g_guns); n++)
            if (Push(g_guns[n].name))
                Want(SPAWN_GUN, n);
        EndGroup();
        break;
    case 3:
        Group("Endless bots", L, 16, W, 120);
        Check(HORDE), Slide(HORDE_X), Check(HORDE_GUNS);
        EndGroup();
        Group("Everyone", L, 152, W, 248);
        Press(KILL_ALL), Press(LAUNCH_ALL), Press(PULL_ALL), Press(CARS_BOOM), Press(BOOM_AIM), Press(NUKE, "Turn on god mode first.");
        EndGroup();
        Group("City", R, 16, W, 204);
        Check(TIME), Slide(TIME_X), Check(CLOCK), Slide(CLOCK_X), Check(CROWD), Slide(CROWD_X), Check(TRAFFIC), Slide(TRAFFIC_X);
        EndGroup();
        Group("Weather", R, 236, W, 164);
        Press(SUNNY), Press(CLOUDY), Press(RAINY), Press(FOGGY), Press(ANY_WEATHER);
        EndGroup();
        break;
    case 4:
        Group("My car", L, 16, W, 384);
        Check(CARGOD), Check(BOOST), Slide(BOOST_X), Check(CARFLY), Check(GRIP), Press(FIX_CAR), Press(FLIP_CAR), Press(JUMP_CAR);
        EndGroup();
        Group("Spawn a car", R, 16, W, 384);
        Check(INCAR, false);
        for (int n = 0; n < IM_ARRAYSIZE(g_cars); n++)
            if (Push(g_cars[n].name))
                Want(SPAWN_CAR, n);
        EndGroup();
        break;
    case 5:
        Group("ESP", L, 16, W, 384);
        Check(ENEMIES), Check(PEOPLE), Check(VEHICLES);
        ImGui::Dummy({ 0, S(4) });
        Check(BOX), Check(NAME), Check(HEALTH), Check(SKELETON), Check(LINES);
        ImGui::TextUnformatted("Show within");
        Slide(ESP_RANGE);
        EndGroup();
        Group("Camera", R, 16, W, 110);
        Check(FOV), Slide(FOV_X);
        EndGroup();
        Group("Screen", R, 142, W, 258);
        Check(CROSSHAIR), Check(WATERMARK), Check(KEYLIST);
        EndGroup();
        break;
    case 6:
        Group("Spawn", L, 16, W, 384);
        for (int n = 0; n < IM_ARRAYSIZE(g_people); n++)
            if (Push(g_people[n].name))
                Want(SPAWN_PERSON, n);
        EndGroup();
        Group("How many", R, 16, W, 384);
        Slide(COUNT);
        ImGui::TextWrapped("They show up in front of you.\n\nFor bots that fight back, turn on Endless bots in World.");
        EndGroup();
        break;
    case 7:
        Group("Menu", L, 16, W, 384);
        for (auto [label, key] : { std::pair{ "Open and close", &g_menuKey }, { "Everything off", &g_panicKey } })
        {
            ImVec2 at = ImGui::GetCursorScreenPos();
            ImGui::GetWindowDrawList()->AddText({ at.x, at.y + S(1) }, IM_COL32(205, 205, 205, 255), label);
            ImGui::Dummy({ S(90), S(17) });
            KeyTag(*key, at.y);
        }
        ImGui::Dummy({ 0, S(4) });
        for (int n = 0; n < IM_ARRAYSIZE(g_accents); n++)
        {
            ImVec2 at = ImGui::GetCursorScreenPos();
            if (ImGui::InvisibleButton(g_accents[n].name, { ImGui::GetContentRegionAvail().x, S(17) }))
                g_accent = n, g_save = true;
            ImDrawList* d = ImGui::GetWindowDrawList();
            d->AddRectFilled({ at.x, at.y + S(4) }, { at.x + S(9), at.y + S(13) }, g_accents[n].color);
            d->AddText({ at.x + S(18), at.y + S(1) }, g_accent == n ? g_accents[n].color : IM_COL32(205, 205, 205, 255), g_accents[n].name);
        }
        EndGroup();
        Group("About", R, 16, W, 384);
        ImGui::TextWrapped("LibertySense 1.0.3\n\nClick the [ ] next to anything to give it a key.\n\nKeys and sliders are remembered. Cheats start off every time you start the game.");
        EndGroup();
        break;
    }
}

inline void Menu()
{
    const float W = 580, H = 430;
    ImGuiIO& io = ImGui::GetIO();
    ImGui::SetNextWindowPos({ floorf((io.DisplaySize.x - S(W)) / 2), floorf((io.DisplaySize.y - S(H)) / 2) }, ImGuiCond_Appearing);
    ImGui::SetNextWindowSize({ S(W), S(H) });
    ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 });
    ImGui::Begin("libertysense", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_NoScrollWithMouse);
    ImGui::PopStyleVar();
    ImDrawList* d = ImGui::GetWindowDrawList();
    ImVec2 a = ImGui::GetWindowPos(), b = { a.x + S(W), a.y + S(H) };
    for (auto [inset, c] : { std::pair{ 0.f, 8 }, { 1.f, 58 }, { 2.f, 38 }, { 5.f, 58 }, { 6.f, 17 } })
        d->AddRectFilled({ a.x + inset, a.y + inset }, { b.x - inset, b.y - inset }, IM_COL32(c, c, c, 255));
    float dot = S(4);
    for (float y = a.y + 7; y < b.y - 8; y += dot)
        for (float x = a.x + 7 + ((int)((y - a.y) / dot) & 1) * dot / 2; x < b.x - 8; x += dot)
            d->AddRectFilled({ x, y }, { x + 1, y + 1 }, IM_COL32(11, 11, 11, 255));
    ImU32 blue = IM_COL32(55, 177, 218, 255), pink = IM_COL32(201, 84, 192, 255), lime = IM_COL32(204, 227, 54, 255);
    float mid = floorf((a.x + b.x) / 2);
    d->AddRectFilledMultiColor({ a.x + 7, a.y + 7 }, { mid, a.y + 9 }, blue, pink, pink, blue);
    d->AddRectFilledMultiColor({ mid, a.y + 7 }, { b.x - 7, a.y + 9 }, pink, lime, lime, pink);

    float side = S(76), row = S(50);
    d->AddRectFilled({ a.x + 6, a.y + 10 }, { a.x + side, b.y - 6 }, IM_COL32(12, 12, 12, 255));
    d->AddLine({ a.x + side, a.y + 10 }, { a.x + side, b.y - 6 }, IM_COL32(44, 44, 44, 255));
    static const char* names[] = { "Aim", "Player", "Guns", "World", "Cars", "Visuals", "Spawn", "Settings" };
    for (int n = 0; n < 8; n++)
    {
        ImVec2 at = { a.x + 6, a.y + S(17) + n * row };
        ImGui::SetCursorScreenPos(at);
        if (ImGui::InvisibleButton(names[n], { side - 6, row }))
            g_tab = n;
        bool on = g_tab == n;
        ImU32 c = on ? IM_COL32(230, 230, 230, 255) : ImGui::IsItemHovered() ? IM_COL32(165, 165, 165, 255) : IM_COL32(95, 95, 95, 255);
        if (on)
        {
            d->AddRectFilled(at, { a.x + side + 1, at.y + row }, IM_COL32(20, 20, 20, 255));
            d->AddLine(at, { a.x + side, at.y }, IM_COL32(44, 44, 44, 255));
            d->AddLine({ at.x, at.y + row }, { a.x + side, at.y + row }, IM_COL32(44, 44, 44, 255));
        }
        Icon(d, n, { floorf(at.x + (side - 6) / 2), at.y + S(19) }, c);
        ImVec2 t = Measure(names[n], g_small);
        d->AddText(g_small, g_small->FontSize, { floorf(at.x + (side - 6 - t.x) / 2), at.y + S(35) }, c, names[n]);
    }
    ImGui::SetCursorScreenPos({ a.x + side, a.y + 10 });
    ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 });
    ImGui::BeginChild("page", { b.x - a.x - side - 6, b.y - a.y - 16 }, 0, ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoScrollWithMouse);
    ImGui::PopStyleVar();
    Pages();
    ImGui::EndChild();
    ImGui::End();
}

inline void Overlay()
{
    ImDrawList* d = ImGui::GetBackgroundDrawList();
    ImVec2 size = ImGui::GetIO().DisplaySize;
    if (Playing())
    {
        for (auto& m : g_marks)
        {
            ImU32 c = m.kind == ENEMIES ? IM_COL32(255, 80, 70, 255) : m.kind == VEHICLES ? IM_COL32(90, 190, 255, 255) : IM_COL32(240, 240, 240, 255);
            ImVec2 a = { floorf(m.x1 * size.x), floorf(m.y1 * size.y) }, b = { floorf(m.x2 * size.x), floorf(m.y2 * size.y) };
            if (On(BOX))
            {
                d->AddRect({ a.x - 1, a.y - 1 }, { b.x + 1, b.y + 1 }, IM_COL32(0, 0, 0, 150));
                d->AddRect({ a.x + 1, a.y + 1 }, { b.x - 1, b.y - 1 }, IM_COL32(0, 0, 0, 150));
                d->AddRect(a, b, c);
            }
            if (On(HEALTH))
            {
                float k = std::clamp(m.health, 0.f, 1.f);
                d->AddRectFilled({ a.x - 7, a.y - 1 }, { a.x - 3, b.y + 1 }, IM_COL32(0, 0, 0, 170));
                d->AddRectFilled({ a.x - 6, b.y - (b.y - a.y) * k }, { a.x - 4, b.y }, IM_COL32((int)(255 * (1 - k)), (int)(220 * k), 40, 255));
            }
            if (On(NAME))
            {
                char text[96];
                snprintf(text, sizeof(text), "%s %.0fm", m.name, m.meters);
                Text(d, { floorf((a.x + b.x - Measure(text, g_small).x) / 2), a.y - g_small->FontSize - 2 }, c, text, g_small);
            }
            for (auto& bone : m.bones)
                d->AddLine({ bone.x1 * size.x, bone.y1 * size.y }, { bone.x2 * size.x, bone.y2 * size.y }, c);
            if (On(LINES))
                d->AddLine({ size.x / 2, size.y }, { (a.x + b.x) / 2, b.y }, c);
        }
        if ((On(AIMBOT) || On(SILENT)) && On(AIM_CIRCLE))
            d->AddCircle({ g_aimX * size.x, g_aimY * size.y }, Value(AIM_FOV) * size.y / 720, AccentColor());
        if (On(CROSSHAIR))
        {
            float x = floorf(g_aimX * size.x), y = floorf(g_aimY * size.y), l = S(5);
            d->AddRectFilled({ x - l - 1, y - 1 }, { x + l + 2, y + 2 }, IM_COL32(0, 0, 0, 160));
            d->AddRectFilled({ x - 1, y - l - 1 }, { x + 2, y + l + 2 }, IM_COL32(0, 0, 0, 160));
            d->AddRectFilled({ x - l, y }, { x + l + 1, y + 1 }, AccentColor());
            d->AddRectFilled({ x, y - l }, { x + 1, y + l + 1 }, AccentColor());
        }
        if (On(KEYLIST))
        {
            float y = floorf(size.y * 0.42f);
            for (int n = 0; n < TOGGLES; n++)
                if (g_toggles[n].on && !Remembered(n))
                {
                    std::string text = std::string(g_toggles[n].label) + (g_toggles[n].key ? "  [" + KeyName(g_toggles[n].key) + "]" : "");
                    Text(d, { S(12), y }, AccentColor(), text.c_str());
                    y += S(16);
                }
        }
    }
    if (On(WATERMARK))
    {
        SYSTEMTIME now;
        GetLocalTime(&now);
        char text[64];
        snprintf(text, sizeof(text), " | %.0f fps | %02d:%02d", ImGui::GetIO().Framerate, now.wHour, now.wMinute);
        float w1 = Measure("liberty").x, w2 = Measure("sense").x, w = w1 + w2 + Measure(text).x + S(16);
        ImVec2 a = { size.x - w - S(12), S(10) }, b = { size.x - S(12), S(32) };
        d->AddRectFilled(a, b, IM_COL32(8, 8, 8, 255));
        d->AddRectFilled({ a.x + 1, a.y + 1 }, { b.x - 1, b.y - 1 }, IM_COL32(52, 52, 52, 255));
        d->AddRectFilled({ a.x + 3, a.y + 3 }, { b.x - 3, b.y - 3 }, IM_COL32(17, 17, 17, 255));
        float y = floorf((a.y + b.y - g_font->FontSize) / 2), x = a.x + S(8);
        Text(d, { x, y }, IM_COL32(225, 225, 225, 255), "liberty");
        Text(d, { x + w1, y }, AccentColor(), "sense");
        Text(d, { x + w1 + w2, y }, IM_COL32(225, 225, 225, 255), text);
    }
    if (GetTickCount64() < g_noteUntil)
        Text(d, { floorf((size.x - Measure(g_note.c_str()).x) / 2), floorf(size.y * 0.8f) }, IM_COL32(235, 235, 235, 255), g_note.c_str());
}
