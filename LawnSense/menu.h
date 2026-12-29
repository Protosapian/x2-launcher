#pragma once
#include "canvas.h"
#include "cheats.h"
#include <functional>

inline const Color ACCENTS[] = { { 154, 197, 39 }, { 60, 170, 255 }, { 255, 80, 110 }, { 255, 170, 40 }, { 180, 110, 255 } };
inline const char* ACCENT_NAMES[] = { "Green", "Blue", "Red", "Orange", "Purple" };
inline int g_accent;
inline Color Accent() { return ACCENTS[g_accent]; }

inline const Color BODY = { 23, 23, 23 }, BACK = { 17, 17, 17 }, EDGE = { 45, 45, 45 }, DARK = { 5, 5, 5 }, TEXT = { 205, 205, 205 }, DIM = { 110, 110, 110 };
inline const float MENU_W = 620, MENU_H = 372, SIDE_W = 76, TAB_H = 74;

inline Canvas g_menu;
inline int g_tab;
inline int g_menuKey = VK_INSERT, g_panicKey = VK_END;
inline int* g_binding;
inline bool g_dirty = true, g_save, g_quit;
inline std::string g_status, g_note;
inline ULONGLONG g_noteUntil;
inline std::function<void()> g_startGame, g_panic;

struct Mouse { int x = -1, y = -1; bool down = false, clicked = false, rightClicked = false; };
inline Mouse g_mouse;
inline Slider* g_dragging;

inline void Say(const std::string& note) { g_note = note; g_noteUntil = GetTickCount64() + 4000; g_dirty = true; }

inline std::string KeyName(int vk)
{
    if (!vk)
        return "-";
    if (vk == VK_MBUTTON) return "mouse3";
    if (vk == VK_XBUTTON1) return "mouse4";
    if (vk == VK_XBUTTON2) return "mouse5";
    UINT scan = MapVirtualKeyA(vk, MAPVK_VK_TO_VSC);
    bool extended = (vk >= VK_PRIOR && vk <= VK_DOWN) || vk == VK_INSERT || vk == VK_DELETE || vk == VK_DIVIDE || vk == VK_NUMLOCK;
    char name[32] = {};
    GetKeyNameTextA(scan << 16 | (extended ? 1 << 24 : 0), name, sizeof(name));
    return name[0] ? name : "key " + std::to_string(vk);
}

inline bool Hover(int x, int y, int w, int h) { return g_mouse.x >= x && g_mouse.y >= y && g_mouse.x < x + w && g_mouse.y < y + h; }

struct Group
{
    int x, y, w;

    Group(const char* title, float gx, float gy, float gw, float gh) : x(Px(gx)), y(Px(gy)), w(Px(gw))
    {
        g_menu.Fill(x, y, w, Px(gh), BODY);
        g_menu.Frame(x, y, w, Px(gh), EDGE);
        int tw = g_menu.TextWidth(title, FONT_BOLD);
        g_menu.Fill(x + Px(9), y, tw + Px(6), 1, BODY);
        g_menu.Text(title, x + Px(12), y - Px(7), TEXT, FONT_BOLD);
        y += Px(14);
    }

    void KeyTag(int* key, int lineY)
    {
        std::string tag = g_binding == key ? "[...]" : "[" + KeyName(*key) + "]";
        int tw = g_menu.TextWidth(tag, FONT_SMALL), tx = x + w - Px(12) - tw;
        bool over = Hover(tx - Px(4), lineY, tw + Px(8), Px(16));
        g_menu.Text(tag, tx, lineY + Px(3), g_binding == key ? Accent() : over ? TEXT : DIM, FONT_SMALL);
        if (over && g_mouse.clicked)
        {
            g_binding = key;
            g_mouse.clicked = false;
            g_dirty = true;
        }
    }

    void Check(ToggleId id, bool key = true)
    {
        Toggle& t = g_toggles[id];
        if (key)
            KeyTag(&t.key, y);
        bool over = Hover(x + Px(8), y, w - Px(70), Px(16));
        Color a = Accent(), top = t.on ? a : over ? Color{ 90, 90, 90 } : Color{ 72, 72, 72 };
        g_menu.Fill(x + Px(17), y + Px(4), Px(8), Px(8), DARK);
        g_menu.Fade(x + Px(17) + 1, y + Px(4) + 1, Px(8) - 2, Px(8) - 2, top, { top.r * 7 / 10, top.g * 7 / 10, top.b * 7 / 10 }, false);
        g_menu.Text(t.label, x + Px(36), y + Px(1), TEXT);
        if (over && g_mouse.clicked)
        {
            t.on = !t.on;
            g_dirty = g_save = true;
        }
        y += Px(17);
    }

    void Slide(SliderId id, const std::string& shown)
    {
        Slider& s = g_sliders[id];
        g_menu.Text(s.label, x + Px(36), y, TEXT);
        int bx = x + Px(36), by = y + Px(16), bw = Px(168), bh = Px(7);
        if (g_mouse.clicked && Hover(bx - Px(3), by - Px(3), bw + Px(6), bh + Px(6)))
            g_dragging = &s;
        if (g_dragging == &s)
        {
            float t = std::clamp((g_mouse.x - bx) / (float)bw, 0.f, 1.f);
            int value = std::clamp(s.min + (int)std::lround((s.max - s.min) * t / s.step) * s.step, s.min, s.max);
            if (value != s.value)
                s.value = value, g_dirty = g_save = true;
        }
        int filled = (int)((bw - 2) * (float)(s.value - s.min) / (s.max - s.min));
        Color a = Accent();
        g_menu.Fill(bx, by, bw, bh, DARK);
        g_menu.Fade(bx + 1, by + 1, bw - 2, bh - 2, { 52, 52, 52 }, { 68, 68, 68 }, false);
        g_menu.Fade(bx + 1, by + 1, filled, bh - 2, a, { a.r * 6 / 10, a.g * 6 / 10, a.b * 6 / 10 }, false);
        g_menu.Text(shown, std::clamp(bx + filled - g_menu.TextWidth(shown, FONT_BOLD) / 2, bx, bx + bw), by + Px(1), TEXT, FONT_BOLD, true);
        y += Px(34);
    }

    bool Button(const char* label)
    {
        int bx = x + Px(36), bw = Px(168), bh = Px(22);
        bool over = Hover(bx, y, bw, bh);
        g_menu.Fill(bx, y, bw, bh, DARK);
        g_menu.Frame(bx + 1, y + 1, bw - 2, bh - 2, { 50, 50, 50 });
        Color top = over && g_mouse.down ? Color{ 24, 24, 24 } : over ? Color{ 44, 44, 44 } : Color{ 34, 34, 34 };
        g_menu.Fade(bx + 2, y + 2, bw - 4, bh - 4, top, { 26, 26, 26 }, false);
        g_menu.Text(label, bx + (bw - g_menu.TextWidth(label, FONT_BOLD)) / 2, y + Px(4), TEXT, FONT_BOLD);
        y += Px(27);
        return over && g_mouse.clicked;
    }

    void Key(const char* label, int* key)
    {
        g_menu.Text(label, x + Px(36), y + Px(1), TEXT);
        KeyTag(key, y);
        y += Px(17);
    }
};

// Drawn at four times the size and shrunk, because GDI shapes have hard edges.
inline void Icon(int tab, int cx, int cy, Color c, Color behind)
{
    int size = Px(36), big = size * 4;
    static Canvas scratch;
    scratch.Resize(big, big);
    scratch.Fill(0, 0, big, big, behind);
    HDC dc = scratch.dc;
    float u = big / 36.f;
    HBRUSH brush = CreateSolidBrush(Ref(c)), hole = CreateSolidBrush(Ref(behind));
    HPEN pen = CreatePen(PS_SOLID, (int)(2.4f * u), Ref(c));
    auto circle = [&](float x, float y, float r) { Ellipse(dc, int((x - r) * u), int((y - r) * u), int((x + r) * u), int((y + r) * u)); };
    auto line = [&](float x1, float y1, float x2, float y2) { MoveToEx(dc, int(x1 * u), int(y1 * u), nullptr); LineTo(dc, int(x2 * u), int(y2 * u)); };
    auto solid = [&](HBRUSH b) { SelectObject(dc, GetStockObject(NULL_PEN)); SelectObject(dc, b); };
    auto stroke = [&] { SelectObject(dc, pen); SelectObject(dc, GetStockObject(NULL_BRUSH)); };
    if (tab == 0)
    {
        solid(brush);
        for (int n = 0; n < 8; n++)
            circle(18 + 7.5f * cosf(n * 0.7854f), 14 + 7.5f * sinf(n * 0.7854f), 3.6f);
        solid(hole);
        circle(18, 14, 5.4f);
        solid(brush);
        circle(18, 14, 3.6f);
        stroke();
        line(18, 25, 18, 33);
        line(18, 32, 25, 28);
    }
    else if (tab == 1)
    {
        solid(brush);
        RoundRect(dc, int(8 * u), int(5 * u), int(28 * u), int(25 * u), int(16 * u), int(16 * u));
        Rectangle(dc, int(12 * u), int(22 * u), int(24 * u), int(31 * u));
        solid(hole);
        circle(13.6f, 15, 3.2f);
        circle(22.4f, 15, 2.3f);
        for (float x : { 14.6f, 18.f, 21.4f })
            Rectangle(dc, int((x - 0.7f) * u), int(24.5f * u), int((x + 0.7f) * u), int(31.5f * u));
    }
    else if (tab == 2)
    {
        stroke();
        POINT top[] = { { int(4 * u), int(18 * u) }, { int(11 * u), int(6 * u) }, { int(25 * u), int(6 * u) }, { int(32 * u), int(18 * u) } };
        POINT low[] = { { int(4 * u), int(18 * u) }, { int(11 * u), int(30 * u) }, { int(25 * u), int(30 * u) }, { int(32 * u), int(18 * u) } };
        PolyBezier(dc, top, 4);
        PolyBezier(dc, low, 4);
        solid(brush);
        circle(18, 18, 5);
        solid(hole);
        circle(19.6f, 16.4f, 1.6f);
    }
    else
    {
        stroke();
        for (int n = 0; n < 8; n++)
            line(18 + 9 * cosf(n * 0.7854f), 18 + 9 * sinf(n * 0.7854f), 18 + 12.5f * cosf(n * 0.7854f), 18 + 12.5f * sinf(n * 0.7854f));
        solid(brush);
        circle(18, 18, 10);
        solid(hole);
        circle(18, 18, 4.4f);
    }
    SelectObject(dc, GetStockObject(BLACK_PEN));
    SelectObject(dc, GetStockObject(WHITE_BRUSH));
    DeleteObject(brush), DeleteObject(hole), DeleteObject(pen);
    SetStretchBltMode(g_menu.dc, HALFTONE);
    SetBrushOrgEx(g_menu.dc, 0, 0, nullptr);
    StretchBlt(g_menu.dc, cx - size / 2, cy - size / 2, size, size, dc, 0, 0, big, big, SRCCOPY);
    GdiFlush();
}

inline void Rainbow(Canvas& on, int x, int y, int w, int h)
{
    Color stops[] = { { 55, 177, 218 }, { 201, 84, 192 }, { 204, 227, 54 } };
    on.Fade(x, y, w / 2, h, stops[0], stops[1], true);
    on.Fade(x + w / 2, y, w - w / 2, h, stops[1], stops[2], true);
}

inline std::string Num(int n) { return std::to_string(n); }

inline void DrawMenu()
{
    int w = Px(MENU_W), h = Px(MENU_H);
    g_menu.Resize(w, h);
    g_menu.Fill(0, 0, w, h, { 12, 12, 12 });
    g_menu.Frame(1, 1, w - 2, h - 2, { 60, 60, 60 });
    g_menu.Frame(2, 2, w - 4, h - 4, { 40, 40, 40 }, 3);
    g_menu.Frame(5, 5, w - 10, h - 10, { 60, 60, 60 });
    g_menu.Fill(6, 6, w - 12, h - 12, BACK);
    for (int y = 6; y < h - 6; y += 4)
        for (int x = 6 + (y / 4 % 2) * 2; x < w - 6; x += 4)
            g_menu.Fill(x, y, 1, 2, { 12, 12, 12 });
    Rainbow(g_menu, 7, 7, w - 14, Px(2));

    int side = Px(SIDE_W), top = 7 + Px(2);
    g_menu.Fill(6, top, side, h - top - 6, { 12, 12, 12 });
    g_menu.Fill(6 + side, top, 1, h - top - 6, EDGE);
    for (int tab = 0; tab < 4; tab++)
    {
        int ty = Px(30) + Px(TAB_H) * tab;
        bool over = Hover(6, ty, side, Px(TAB_H));
        if (over && g_mouse.clicked)
            g_tab = tab, g_dirty = true;
        bool open = g_tab == tab;
        if (open)
        {
            g_menu.Fill(6, ty, side + 1, Px(TAB_H), BACK);
            g_menu.Fill(6, ty, side + 1, 1, EDGE);
            g_menu.Fill(6, ty + Px(TAB_H) - 1, side + 1, 1, EDGE);
        }
        Icon(tab, 6 + side / 2, ty + Px(TAB_H) / 2, open ? Color{ 215, 215, 215 } : over ? Color{ 150, 150, 150 } : Color{ 90, 90, 90 }, open ? BACK : Color{ 12, 12, 12 });
    }

    const float LEFT = 98, RIGHT = 358, W = 246, TOP = 26;
    if (g_tab == 0)
    {
        Group sun("Sun and seeds", LEFT, TOP, W, 158);
        sun.Check(SUN);
        sun.Slide(SUN_AMOUNT, Num(g_sliders[SUN_AMOUNT].value));
        sun.Check(COOLDOWN);
        sun.Check(FREE);
        sun.Check(ANYWHERE);
        sun.Check(COLLECT);
        Group plants("Plants", RIGHT, TOP, W, 158);
        plants.Check(UNKILLABLE);
        plants.Check(RAPID);
        char delay[16];
        snprintf(delay, sizeof(delay), "%.2fs", g_sliders[FIRE_DELAY].value / 100.0);
        plants.Slide(FIRE_DELAY, delay);
        plants.Check(FASTSUN);
        plants.Check(RECHARGE);
        plants.Check(AWAKE);
        Group money("Money", LEFT, TOP + 176, W, 92);
        money.Slide(MONEY, "$" + Num(g_sliders[MONEY].value));
        if (money.Button("Set my money"))
            Say(SetMoney() ? "Money set to $" + Num(g_sliders[MONEY].value) + "." : "Start the game and pick a profile first.");
    }
    else if (g_tab == 1)
    {
        Group kills("Kills", LEFT, TOP, W, 100);
        kills.Check(ONEHIT);
        kills.Check(AUTOKILL);
        kills.y += Px(6);
        if (kills.Button("Kill every zombie"))
        {
            int killed = KillAll();
            Say(g_scene.playing ? "Killed " + Num(killed) + "." : "Start a level first.");
        }
        Group control("Control", RIGHT, TOP, W, 160);
        control.Check(FREEZE);
        control.Check(DOOR);
        control.Check(HOLDWAVE);
        control.y += Px(6);
        if (control.Button("Send the next wave"))
            Say(CallNextWave() ? "Here they come." : g_scene.playing ? "That was the last wave." : "Start a level first.");
        if (control.Button("Fire the lawn mowers"))
        {
            int fired = FireMowers();
            Say(g_scene.playing ? "Fired " + Num(fired) + "." : "Start a level first.");
        }
    }
    else if (g_tab == 2)
    {
        Group zombies("Zombie ESP", LEFT, TOP, W, 94);
        zombies.Check(ESP);
        zombies.Check(BOX, false);
        zombies.Check(HEALTH, false);
        zombies.Check(NAME, false);
        Group lawn("Lawn", RIGHT, TOP, W, 94);
        lawn.Check(PLANTHP);
        lawn.Check(VASES);
        lawn.Check(NOFOG);
        Group screen("Screen", LEFT, TOP + 112, W, 78);
        screen.Check(INFO);
        screen.Check(WATERMARK, false);
        screen.Check(KEYLIST, false);
    }
    else
    {
        Group game("Game", LEFT, TOP, W, 104);
        game.Check(SPEED);
        game.Slide(SPEED_STEP, SPEED_NAMES[g_sliders[SPEED_STEP].value]);
        if (game.Button("Start the game"))
            g_startGame();
        Group menu("Menu", RIGHT, TOP, W, 158);
        menu.Key("Menu key", &g_menuKey);
        menu.Key("Turn everything off", &g_panicKey);
        menu.y += Px(6);
        if (menu.Button((std::string("Color: ") + ACCENT_NAMES[g_accent]).c_str()))
            g_accent = (g_accent + 1) % 5, g_dirty = g_save = true;
        if (menu.Button("Turn everything off"))
            g_panic();
        if (menu.Button("Close LawnSense"))
            g_quit = true;
    }

    bool note = GetTickCount64() < g_noteUntil;
    g_menu.Text(note ? g_note : g_status, Px(LEFT), h - Px(26), note ? Accent() : DIM);
    g_mouse.clicked = g_mouse.rightClicked = false;
}
