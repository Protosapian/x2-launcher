#pragma once
#include "features.h"
#include "imgui.h"
#include "imgui_internal.h"
#include "spawns.h"

static const float PANEL_GAP = 4, ROW_H = 15, HEAD_H = 18, INFO_LINE = 12, INFO_GAP = 3;

struct Row
{
    std::string text, info, right;
    int indent = 0;
    bool section = false, lit = false, arrow = false, open = false, dim = false, box = false;
    int check = -1;
    double fill = -1;
    std::function<void(int)> click = nullptr;
    std::function<void(double)> slide = nullptr;
};

struct Panel
{
    const char* title;
    std::string corner, hint;
    float x, y, w;
    int pinned;
    std::vector<Row> rows;
    float scroll = 0, scrollTo = 0, height = 0;
    bool scrolling = false;
    int sliding = -1;
};

enum View { VIEW_NONE, VIEW_MENU, VIEW_PROPS };
inline View g_view = VIEW_MENU, g_wantView = VIEW_MENU;
inline ImVec2 g_viewPos[3], g_origin;
inline bool g_dragging;
inline ImVec2 g_dragGrab;
inline std::vector<RECT> g_shape;
inline float g_unit = 2;
inline ImFont* g_font;
inline bool g_dark = true;
inline int g_opacity = 235;
inline int g_menuKey = VK_INSERT, g_undoKey = 0, g_deleteKey = 0, g_panicKey = 0, g_propKey = 'B';
inline int* g_binding;
inline std::string* g_typing;
inline Setting* g_typingNumber;
inline Module* g_typingModule;
inline std::string g_number, g_search;
inline std::set<std::string> g_open = { "Player", "Weapons", "Fun", "Visuals", "spawn NPCs" };
inline int g_npcWeapon;
inline bool g_quit, g_dirty;
inline Panel g_main = { "HalfSense", "", "Left click: on or off.  Right click: settings.", 0, 0, 250, 0 };
inline Panel g_spawn = { "Spawn menu", "", "Click to spawn where you're aiming.", 250 + PANEL_GAP, 0, 250, 1 };

inline ImU32 Ink(int alpha) { return g_dark ? IM_COL32(255, 255, 255, alpha) : IM_COL32(0, 0, 0, alpha); }
inline ImU32 Dim() { return g_dark ? IM_COL32(140, 140, 140, 255) : IM_COL32(100, 100, 100, 255); }
inline ImU32 Back() { return g_dark ? IM_COL32(0, 0, 0, 255) : IM_COL32(255, 255, 255, 255); }
inline ImU32 BackFar() { return g_dark ? IM_COL32(41, 41, 41, 255) : IM_COL32(214, 214, 214, 255); }

inline float Px(float units) { return std::round(units * g_unit); }
inline ImVec2 At(float x, float y) { return { g_origin.x + Px(x), g_origin.y + Px(y) }; }

inline void Fill(float x1, float y1, float x2, float y2, ImU32 color)
{
    if (x2 > x1 && y2 > y1)
        ImGui::GetWindowDrawList()->AddRectFilled(At(x1, y1), At(x2, y2), color);
}

inline void Fade(float x1, float y1, float x2, float y2, ImU32 from, ImU32 to)
{
    if (x2 > x1 && y2 > y1)
        ImGui::GetWindowDrawList()->AddRectFilledMultiColor(At(x1, y1), At(x2, y2), from, to, to, from);
}

inline void Border(float x1, float y1, float x2, float y2, ImU32 color)
{
    float t = 1 / g_unit * std::max(1.0f, std::round(g_unit * 0.6f));
    Fill(x1, y1, x2, y1 + t, color);
    Fill(x1, y2 - t, x2, y2, color);
    Fill(x1, y1 + t, x1 + t, y2 - t, color);
    Fill(x2 - t, y1 + t, x2, y2 - t, color);
}

inline float FontSize() { return Px(9.5f); }
inline float TextWidth(const std::string& text) { return g_font->CalcTextSizeA(FontSize(), FLT_MAX, 0, text.c_str()).x / g_unit; }

inline void Text(const std::string& text, float x, float y, ImU32 color)
{
    ImVec2 at = At(x, y);
    if (g_dark)
        ImGui::GetWindowDrawList()->AddText(g_font, FontSize(), { at.x + 1, at.y + 1 }, IM_COL32(0, 0, 0, 200), text.c_str());
    ImGui::GetWindowDrawList()->AddText(g_font, FontSize(), at, color, text.c_str());
}

inline void RightText(const std::string& text, float right, float y, ImU32 color) { Text(text, right - TextWidth(text), y, color); }

inline std::string Fit(std::string text, float width)
{
    if (TextWidth(text) <= width)
        return text;
    while (!text.empty() && TextWidth(text + "...") > width)
        text.pop_back();
    return text + "...";
}

inline void Arrow(float x, float y, bool open, ImU32 color)
{
    ImDrawList* draw = ImGui::GetWindowDrawList();
    if (open)
        draw->AddTriangleFilled(At(x - 1, y + 5.5f), At(x + 6, y + 5.5f), At(x + 2.5f, y + 9.5f), color);
    else
        draw->AddTriangleFilled(At(x, y + 4), At(x + 4, y + 7.5f), At(x, y + 11), color);
}

inline std::string KeyName(int vk)
{
    switch (vk)
    {
    case 0: return "None";
    case VK_MBUTTON: return "Mouse 3";
    case VK_XBUTTON1: return "Mouse 4";
    case VK_XBUTTON2: return "Mouse 5";
    }
    UINT scan = MapVirtualKeyA(vk, MAPVK_VK_TO_VSC);
    bool extended = (vk >= VK_PRIOR && vk <= VK_DOWN) || vk == VK_INSERT || vk == VK_DELETE || vk == VK_DIVIDE || vk == VK_NUMLOCK;
    char name[64] = {};
    if (!GetKeyNameTextA((scan << 16) | (extended ? 1 << 24 : 0), name, sizeof(name)))
        return "Key " + std::to_string(vk);
    return name;
}

inline void ToggleOpen(const std::string& name)
{
    if (!g_open.erase(name))
        g_open.insert(name);
    g_dirty = true;
}

inline Row SectionRow(const std::string& name, const std::string& info, const std::string& prefix = "")
{
    Row row;
    row.text = name;
    row.info = info;
    row.section = row.arrow = true;
    row.open = g_open.count(prefix + name);
    row.click = [id = prefix + name](int) { ToggleOpen(id); };
    return row;
}

inline Row KeyRow(const std::string& name, const std::string& info, int* key, int indent)
{
    Row row;
    row.text = name;
    row.info = info;
    row.indent = indent;
    row.right = g_binding == key ? "Press a key..." : KeyName(*key);
    row.dim = g_binding != key;
    row.click = [key](int) { g_binding = key; };
    return row;
}

inline Row ButtonRow(const std::string& name, const std::string& info, std::function<void()> press, int indent)
{
    Row row;
    row.text = name;
    row.info = info;
    row.indent = indent;
    row.click = [press](int button) { if (button == 0) press(); };
    return row;
}

inline Row SettingRow(Module& m, Setting& s)
{
    Row row;
    row.text = s.name;
    row.info = s.info;
    row.indent = 10;
    if (!s.options.empty())
    {
        row.right = s.options[(int)s.value];
        row.arrow = true;
        row.click = [&m, &s](int button) {
            int count = (int)s.options.size();
            s.value = ((int)s.value + (button == 1 ? count - 1 : 1)) % count;
            g_dirty = true;
            SettingChanged(m);
        };
        return row;
    }
    if (g_typingNumber == &s)
    {
        row.box = true;
        row.right = g_number;
        return row;
    }
    row.info += " Drag it, or right click to type a number.";
    row.right = Num(s.value) + s.suffix;
    row.fill = (s.value - s.min) / (s.max - s.min);
    row.slide = [&s](double t) {
        s.value = std::clamp(s.min + std::round((s.max - s.min) * t / s.step) * s.step, s.min, s.max);
    };
    row.click = [&m, &s](int button) {
        if (button != 1)
            return;
        g_number.clear();
        g_typing = &g_number;
        g_typingNumber = &s;
        g_typingModule = &m;
    };
    return row;
}

inline void BuildMain()
{
    g_main.rows.clear();
    if (!g_game)
        g_main.rows.push_back(ButtonRow("Launch HL2", "Starts HL2 in borderless window mode so the menu can show on top.", LaunchGame, 0));

    const char* group = "";
    for (auto& m : g_modules)
    {
        if (strcmp(group, m.group))
        {
            group = m.group;
            g_main.rows.push_back(SectionRow(group, "Click to open or close this list."));
        }
        if (!g_open.count(group))
            continue;
        std::string id = std::string("module ") + m.name;
        Row row;
        row.text = m.name;
        row.info = m.info;
        row.arrow = true;
        row.open = g_open.count(id);
        row.lit = m.active;
        row.dim = !m.active;
        row.right = m.key ? KeyName(m.key) : "";
        row.click = [&m, id](int button) {
            if (button == 1)
                ToggleOpen(id);
            else
                SetModule(m, !m.active);
        };
        g_main.rows.push_back(row);
        if (!row.open)
            continue;
        for (auto& s : m.settings)
            g_main.rows.push_back(SettingRow(m, s));
        g_main.rows.push_back(KeyRow("Key", m.toggles ? "Turns it on and off in game. Backspace clears it." : "Does it in game. Backspace clears it.", &m.key, 10));
    }

    g_main.rows.push_back(SectionRow("Menu", "Keys and looks."));
    if (g_open.count("Menu"))
    {
        g_main.rows.push_back(KeyRow("Menu key", "Opens and closes this menu.", &g_menuKey, 0));
        g_main.rows.push_back(KeyRow("Prop menu key", "Opens the 3D prop menu. Backspace clears it.", &g_propKey, 0));
        g_main.rows.push_back(KeyRow("Panic key", "Turns everything off at once. Backspace clears it.", &g_panicKey, 0));
        g_main.rows.push_back(ButtonRow("Turn everything off", "Puts HL2 back to normal.", Panic, 0));

        Row theme;
        theme.text = "Theme";
        theme.info = "Black with white text, or white with black text.";
        theme.right = g_dark ? "Black" : "White";
        theme.arrow = true;
        theme.click = [](int) { g_dark = !g_dark; g_dirty = true; };
        g_main.rows.push_back(theme);

        Row opacity;
        opacity.text = "Opacity";
        opacity.info = "How see-through the menu is. 255 is solid.";
        opacity.right = std::to_string(g_opacity);
        opacity.fill = (g_opacity - 120) / 135.0;
        opacity.slide = [](double t) {
            g_opacity = (int)std::clamp(120 + 135 * t, 120.0, 255.0);
            SetLayeredWindowAttributes(g_window, 0, (BYTE)g_opacity, LWA_ALPHA);
        };
        g_main.rows.push_back(opacity);
        g_main.rows.push_back(ButtonRow("Close the menu for good", "Turns everything off and exits.", [] { g_quit = true; }, 0));
    }
    int active = (int)std::count_if(g_modules.begin(), g_modules.end(), [](const Module& m) { return m.active; });
    g_main.corner = std::to_string(active);
}

inline void SpawnNpc(const Npc& npc)
{
    std::string name = NextName();
    std::string gun = !*npc.weapon ? "" : g_npcWeapon ? NPC_WEAPON_CLASSES[g_npcWeapon] : npc.weapon;
    if (*npc.keyvalues)
        Spawn(std::string("ent_create ") + npc.entity + " targetname " + name + " " + npc.keyvalues
            + (gun.empty() ? "" : " additionalequipment " + gun), name, npc.label);
    else
        Spawn("npc_create_equipment \"" + gun + "\";npc_create " + npc.entity + " " + name, name, npc.label);
}

inline void SpawnEntity(const Entity& entity)
{
    std::string name = NextName();
    Spawn(std::string("ent_create ") + entity.entity + " targetname " + name, name, entity.label);
}

inline void BuildSpawn()
{
    auto& rows = g_spawn.rows;
    rows.clear();
    std::string filter = Lower(g_search);
    bool searching = !filter.empty();
    auto matches = [&](const std::string& text) { return Lower(text).find(filter) != std::string::npos; };

    Row search;
    search.text = "Search";
    search.info = "Finds any NPC, weapon, item or vehicle.";
    search.box = true;
    search.right = g_search;
    search.click = [](int) { g_typing = &g_search; };
    rows.push_back(search);

    if (!searching)
    {
        Row props = ButtonRow("Open prop menu", "Every prop in HL2 with a 3D picture.", [] { g_wantView = VIEW_PROPS; }, 0);
        props.right = g_propKey ? KeyName(g_propKey) : "";
        props.arrow = true;
        rows.push_back(props);
        rows.push_back(SectionRow("Tools", "Undo and delete.", "spawn "));
        if (g_open.count("spawn Tools"))
        {
            rows.push_back(ButtonRow("Undo last spawn", "Removes the last thing you spawned.", Undo, 0));
            rows.push_back(ButtonRow("Delete target", "Deletes whatever you're aiming at.", [] { if (Send("ent_remove")) Say("Deleted it."); }, 0));
            rows.push_back(ButtonRow("Clear my spawns", "Removes everything you spawned except vehicles.", ClearSpawns, 0));
            rows.push_back(KeyRow("Undo key", "Undoes your last spawn in game. Backspace clears it.", &g_undoKey, 0));
            rows.push_back(KeyRow("Delete key", "Deletes what you're aiming at in game. Backspace clears it.", &g_deleteKey, 0));
        }
        rows.push_back(SectionRow("NPCs", "People, zombies, Combine and birds.", "spawn "));
    }
    if (searching || g_open.count("spawn NPCs"))
    {
        if (!searching)
        {
            Row weapon;
            weapon.text = "NPC weapon";
            weapon.info = "What armed NPCs spawn with.";
            weapon.right = NPC_WEAPON_LABELS[g_npcWeapon];
            weapon.arrow = true;
            weapon.click = [](int button) {
                int count = IM_ARRAYSIZE(NPC_WEAPON_LABELS);
                g_npcWeapon = (g_npcWeapon + (button == 1 ? count - 1 : 1)) % count;
            };
            rows.push_back(weapon);
        }
        const char* group = "";
        for (auto& npc : NPCS)
        {
            std::string id = std::string("npc ") + npc.group;
            if (!searching && strcmp(group, npc.group))
            {
                group = npc.group;
                Row row;
                row.text = group;
                row.info = "Click to open or close this list.";
                row.arrow = row.dim = true;
                row.open = g_open.count(id);
                row.click = [id](int) { ToggleOpen(id); };
                rows.push_back(row);
            }
            if (searching ? !matches(npc.label) && !matches(npc.entity) : !g_open.count(id))
                continue;
            Row row = ButtonRow(npc.label, std::string("Spawns ") + npc.entity + " where you're aiming.", [&npc] { SpawnNpc(npc); }, searching ? 0 : 10);
            row.right = searching ? "NPC" : "";
            row.dim = true;
            rows.push_back(row);
        }
    }

    if (!searching)
        rows.push_back(SectionRow("Weapons", "Left click gives it to you. Right click drops it where you're aiming.", "spawn "));
    if (searching || g_open.count("spawn Weapons"))
        for (auto& weapon : WEAPONS)
        {
            if (searching && !matches(weapon.label) && !matches(weapon.entity))
                continue;
            Row row;
            row.text = weapon.label;
            row.info = "Left click gives it to you. Right click drops it where you're aiming.";
            row.right = searching ? "Weapon" : "";
            row.dim = true;
            row.click = [&weapon](int button) {
                if (button == 1)
                    SpawnEntity(weapon);
                else if (Send(std::string("give ") + weapon.entity))
                    Say(std::string("Gave you ") + weapon.label + ".");
            };
            rows.push_back(row);
        }

    if (!searching)
        rows.push_back(SectionRow("Items", "Health, ammo and chargers.", "spawn "));
    if (searching || g_open.count("spawn Items"))
        for (auto& item : ITEMS)
        {
            if (searching && !matches(item.label) && !matches(item.entity))
                continue;
            Row row = ButtonRow(item.label, std::string("Spawns ") + item.entity + " where you're aiming.", [&item] { SpawnEntity(item); }, 0);
            row.right = searching ? "Item" : "";
            row.dim = true;
            rows.push_back(row);
        }

    if (!searching)
        rows.push_back(SectionRow("Vehicles", "Spawns in front of you.", "spawn "));
    if (searching || g_open.count("spawn Vehicles"))
        for (auto [label, command] : { std::pair{ "Buggy", "ch_createjeep" }, std::pair{ "Airboat", "ch_createairboat" } })
        {
            if (searching && !matches(label))
                continue;
            Row row = ButtonRow(label, "Spawns in front of you. Use Delete target to remove it.",
                [label, command] { if (Send(command)) Say(std::string("Spawned ") + label + "."); }, 0);
            row.right = searching ? "Vehicle" : "";
            row.dim = true;
            rows.push_back(row);
        }

    g_spawn.corner = std::to_string(g_undo.size());
}

inline void FinishTyping(bool keep)
{
    if (g_typingNumber && keep && !g_number.empty())
    {
        g_typingNumber->value = std::clamp(atof(g_number.c_str()), g_typingNumber->min, g_typingNumber->max);
        g_dirty = true;
        SettingChanged(*g_typingModule);
    }
    g_typing = nullptr;
    g_typingNumber = nullptr;
}

inline void HandleTyping()
{
    if (!g_typing)
        return;
    for (ImWchar c : ImGui::GetIO().InputQueueCharacters)
        if (c >= 32 && c < 127 && g_typing->size() < 60)
            *g_typing += (char)c;
    if (ImGui::IsKeyPressed(ImGuiKey_Backspace) && !g_typing->empty())
        g_typing->pop_back();
    if (ImGui::IsKeyPressed(ImGuiKey_Enter, false) || ImGui::IsKeyPressed(ImGuiKey_KeypadEnter, false))
        FinishTyping(true);
    else if (ImGui::IsKeyPressed(ImGuiKey_Escape, false))
    {
        g_search = g_typing == &g_search ? "" : g_search;
        FinishTyping(false);
    }
}

inline void DrawBox(const std::string& value, bool active, float from, float right, float y)
{
    std::string text = value;
    Fill(from, y + 1, right + 1, y + ROW_H - 1, Back());
    Border(from, y + 1, right + 1, y + ROW_H - 1, Ink(active ? 220 : 60));
    float room = right - from - 8;
    if (active)
    {
        while (!text.empty() && TextWidth(text) > room - 3)
            text.erase(0, 1);
        if (GetTickCount() / 500 % 2 == 0)
        {
            float at = from + 5 + TextWidth(text);
            Fill(at, y + 3, at + 1, y + ROW_H - 3, Ink(255));
        }
    }
    else
        text = Fit(text, room);
    Text(text, from + 4, y + 2.6f, active ? Ink(255) : Dim());
}

inline void DrawRow(const Panel& p, const Row& row, float y, bool over)
{
    float left = 0, x = left + 7 + row.indent, right = left + p.w - 8, textY = y + 2.6f;
    if (row.section)
    {
        Fill(left + 1, y, right + 1, y + 1, Ink(70));
        Fill(left + 1, y + 1, right + 1, y + ROW_H, Ink(over ? 40 : 22));
        Arrow(left + 8, y, row.open, Ink(255));
        Text(row.text, x + 10, textY, Ink(255));
        return;
    }
    if (row.lit)
    {
        Fade(left + 1, y, right + 1, y + ROW_H, Ink(78), Ink(22));
        Fill(left + 1, y, left + 3, y + ROW_H, Ink(255));
    }
    else if (over)
        Fade(left + 1, y, right + 1, y + ROW_H, Ink(34), Ink(12));
    if (row.fill >= 0)
    {
        float end = x - 3 + (right + 1 - (x - 3)) * (float)std::clamp(row.fill, 0.0, 1.0);
        Fade(x - 3, y + 1, end, y + ROW_H - 1, Ink(70), Ink(26));
        if (end > x - 2)
            Fill(end - 1, y + 1, end, y + ROW_H - 1, Ink(150));
    }

    ImU32 color = !row.dim || row.lit || over ? Ink(255) : Dim();
    if (row.box)
    {
        Text(row.text, x, textY, Ink(255));
        DrawBox(row.right, g_typing && (row.indent ? g_typingNumber != nullptr : g_typing == &g_search), x + TextWidth(row.text) + 8, right, y);
        return;
    }
    float rightEdge = row.arrow ? right - 11 : right;
    Text(Fit(row.text, rightEdge - x - TextWidth(row.right) - 8), x, textY, color);
    if (row.arrow)
        Arrow(right - 6, y, row.open, color);
    if (row.check >= 0)
    {
        Border(right - 9, y + 3, right, y + 12, Ink(150));
        if (row.check)
            Fill(right - 7, y + 5, right - 2, y + 10, Ink(255));
    }
    RightText(row.right, rightEdge, textY, row.fill >= 0 || row.indent ? Ink(255) : Dim());
}

inline std::vector<std::string> Wrap(const std::string& text, float width)
{
    std::vector<std::string> lines;
    std::string line;
    for (size_t at = 0; at < text.size();)
    {
        size_t end = std::min(text.find(' ', at), text.size());
        std::string word = text.substr(at, end - at);
        at = end + 1;
        if (!line.empty() && TextWidth(line + " " + word) > width - 14)
        {
            lines.push_back(line);
            line = word;
        }
        else
            line = line.empty() ? word : line + " " + word;
    }
    lines.push_back(line);
    return lines;
}

inline void Shape(float x1, float y1, float x2, float y2)
{
    ImVec2 a = At(x1, y1), b = At(x2, y2);
    g_shape.push_back({ (LONG)a.x, (LONG)a.y, (LONG)b.x, (LONG)b.y });
}

inline void StartDrag()
{
    g_dragging = true;
    ImVec2 mouse = ImGui::GetIO().MousePos;
    g_dragGrab = { mouse.x - g_viewPos[g_view].x, mouse.y - g_viewPos[g_view].y };
}

inline void DrawPanel(Panel& p, float maxHeight)
{
    ImVec2 outer = g_origin;
    g_origin = At(p.x, p.y);
    static const int INFO_LINES = 2;
    ImGuiIO& io = ImGui::GetIO();
    float mouseX = (io.MousePos.x - g_origin.x) / g_unit, mouseY = (io.MousePos.y - g_origin.y) / g_unit;
    float infoHeight = INFO_LINES * INFO_LINE + 7;
    float left = 0, right = p.w;
    float pinnedBottom = HEAD_H + p.pinned * ROW_H + (p.pinned ? 2 : 0);
    float content = (p.rows.size() - p.pinned) * ROW_H + 2;
    p.height = std::min(pinnedBottom + content + 2, maxHeight - infoHeight - INFO_GAP);
    float listBottom = p.height - 2, track = listBottom - pinnedBottom;
    float maxScroll = std::max(0.0f, content - track);

    bool overPanel = mouseX > left && mouseX < right && mouseY >= 0 && mouseY < p.height;
    if (overPanel)
        p.scrollTo -= io.MouseWheel * ROW_H * 3;
    float thumbSize = std::max(12.0f, track * track / content);
    if (p.scrolling)
        p.scrollTo = p.scroll = (mouseY - pinnedBottom - thumbSize / 2) / std::max(1.0f, track - thumbSize) * maxScroll;
    p.scrollTo = std::clamp(p.scrollTo, 0.0f, maxScroll);
    p.scroll = std::clamp(p.scroll + (p.scrollTo - p.scroll) * std::min(1.0f, io.DeltaTime * 18), 0.0f, maxScroll);
    if (std::fabs(p.scrollTo - p.scroll) < 0.3f)
        p.scroll = p.scrollTo;

    int over = -1;
    if (overPanel && mouseX < right - 5 && mouseY >= HEAD_H && mouseY < listBottom)
    {
        if (mouseY < HEAD_H + p.pinned * ROW_H)
            over = (int)((mouseY - HEAD_H) / ROW_H);
        else if (mouseY >= pinnedBottom)
            over = p.pinned + (int)((mouseY - pinnedBottom + p.scroll) / ROW_H);
        if (over >= (int)p.rows.size())
            over = -1;
    }

    Fade(left, 0, right, p.height, Back(), BackFar());
    Border(left, 0, right, p.height, Ink(255));
    Fill(left + 1, HEAD_H - 2, right - 1, HEAD_H - 1, Ink(170));
    Text(p.title, left + 7, 3.5f, Ink(255));
    RightText(p.corner, right - 8, 3.5f, Ink(255));

    for (int i = 0; i < p.pinned; i++)
        DrawRow(p, p.rows[i], HEAD_H + i * ROW_H, i == over);
    ImGui::PushClipRect(At(left + 1, pinnedBottom), At(right - 1, listBottom), true);
    for (int i = p.pinned; i < (int)p.rows.size(); i++)
    {
        float y = pinnedBottom + (i - p.pinned) * ROW_H - p.scroll;
        if (y + ROW_H > pinnedBottom && y < listBottom)
            DrawRow(p, p.rows[i], y, i == over);
    }
    ImGui::PopClipRect();
    if (maxScroll > 0)
    {
        float thumb = pinnedBottom + (track - thumbSize) * p.scroll / maxScroll;
        Fill(right - 5, pinnedBottom, right - 1, listBottom, Ink(24));
        Fill(right - 5, thumb, right - 1, thumb + thumbSize, Ink(p.scrolling ? 255 : 170));
    }

    float boxTop = p.height + INFO_GAP;
    std::string info = g_typing ? "Type it, then press Enter. Esc cancels."
        : g_binding ? "Press the key you want. Esc cancels."
        : !g_status.empty() && GetTickCount() - g_statusAt < 2500 ? g_status
        : over >= 0 ? p.rows[over].info : p.hint;
    Fill(left, boxTop, right, boxTop + infoHeight, Back());
    Border(left, boxTop, right, boxTop + infoHeight, Ink(110));
    std::vector<std::string> lines = Wrap(info, p.w);
    for (int i = 0; i < std::min((int)lines.size(), INFO_LINES); i++)
        Text(lines[i], left + 7, boxTop + 3.5f + i * INFO_LINE, Ink(255));

    for (int button = 0; button < 2; button++)
    {
        if (!ImGui::IsMouseClicked(button))
            continue;
        if (button == 0 && overPanel && maxScroll > 0 && mouseX >= right - 5 && mouseY >= pinnedBottom)
            p.scrolling = true;
        if (button == 0 && overPanel && mouseY < HEAD_H)
            StartDrag();
        if (over < 0)
            continue;
        FinishTyping(true);
        g_binding = nullptr;
        // Copied because the click can rebuild or reorder what the row points at.
        Row row = p.rows[over];
        bool onArrow = row.arrow && !row.section && row.lit + row.dim && mouseX >= right - 22;
        if (row.slide && button == 0)
            p.sliding = over;
        else if (row.click)
            row.click(onArrow ? 1 : button);
    }
    if (p.sliding >= 0 && p.sliding < (int)p.rows.size() && p.rows[p.sliding].slide)
    {
        float from = left + 4 + p.rows[p.sliding].indent, to = right - 7;
        p.rows[p.sliding].slide(std::clamp((mouseX - from) / (to - from), 0.0f, 1.0f));
    }
    if (!ImGui::IsMouseDown(0))
    {
        if (p.sliding >= 0)
        {
            Reapply();
            for (auto& m : g_modules)
                if (!m.repeatable)
                    SettingChanged(m);
            g_dirty = true;
        }
        p.sliding = -1;
        p.scrolling = false;
    }
    Shape(left, 0, right, p.height);
    Shape(left, boxTop, right, boxTop + infoHeight);
    g_origin = outer;
}
