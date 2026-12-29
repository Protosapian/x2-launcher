#pragma once
#include <windows.h>
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <string>
#include <vector>

struct Color { int r, g, b; };
inline COLORREF Ref(Color c) { return RGB(c.r, c.g, c.b); }

inline float g_scale = 1;
inline int Px(float v) { return (int)std::lround(v * g_scale); }

enum FontId { FONT_TEXT, FONT_BOLD, FONT_SMALL, FONTS };
inline HFONT g_fonts[FONTS];

inline void CreateFonts()
{
    for (int id = 0; id < FONTS; id++)
        g_fonts[id] = CreateFontA(-Px(id == FONT_SMALL ? 9 : 11), 0, 0, 0, id == FONT_BOLD ? FW_BOLD : FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_TT_PRECIS,
            CLIP_DEFAULT_PRECIS, ANTIALIASED_QUALITY, DEFAULT_PITCH | FF_SWISS, "Verdana");
}

// A layered window drawn in plain GDI. Pixels left pure black are see-through and let clicks fall into the game.
struct Canvas
{
    HDC dc = nullptr;
    HBITMAP bitmap = nullptr;
    uint32_t* pixels = nullptr;
    int width = 0, height = 0;

    void Resize(int w, int h)
    {
        if (w == width && h == height)
            return;
        if (dc)
            DeleteDC(dc), DeleteObject(bitmap);
        width = w, height = h;
        BITMAPINFO info = {};
        info.bmiHeader = { sizeof(BITMAPINFOHEADER), w, -h, 1, 32, BI_RGB };
        dc = CreateCompatibleDC(nullptr);
        bitmap = CreateDIBSection(dc, &info, DIB_RGB_COLORS, (void**)&pixels, nullptr, 0);
        SelectObject(dc, bitmap);
        SetBkMode(dc, TRANSPARENT);
    }

    void Clear() { std::fill(pixels, pixels + width * height, 0u); }

    void Fill(int x, int y, int w, int h, Color c)
    {
        int x2 = std::min(x + w, width), y2 = std::min(y + h, height);
        for (int row = std::max(0, y); row < y2; row++)
            for (int col = std::max(0, x); col < x2; col++)
                pixels[row * width + col] = c.r << 16 | c.g << 8 | c.b;
    }

    void Fade(int x, int y, int w, int h, Color from, Color to, bool sideways)
    {
        int steps = sideways ? w : h;
        for (int n = 0; n < steps; n++)
        {
            float t = steps > 1 ? (float)n / (steps - 1) : 0;
            Color c = { int(from.r + (to.r - from.r) * t), int(from.g + (to.g - from.g) * t), int(from.b + (to.b - from.b) * t) };
            sideways ? Fill(x + n, y, 1, h, c) : Fill(x, y + n, w, 1, c);
        }
    }

    void Frame(int x, int y, int w, int h, Color c, int t = 1)
    {
        Fill(x, y, w, t, c);
        Fill(x, y + h - t, w, t, c);
        Fill(x, y, t, h, c);
        Fill(x + w - t, y, t, h, c);
    }

    int TextWidth(const std::string& text, FontId font = FONT_TEXT)
    {
        SelectObject(dc, g_fonts[font]);
        SIZE size = {};
        GetTextExtentPoint32A(dc, text.c_str(), (int)text.size(), &size);
        return size.cx;
    }

    void Text(const std::string& text, int x, int y, Color c, FontId font = FONT_TEXT, bool outline = false)
    {
        SelectObject(dc, g_fonts[font]);
        if (outline)
        {
            SetTextColor(dc, RGB(1, 1, 1));
            for (auto [dx, dy] : { std::pair{ -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } })
                TextOutA(dc, x + dx, y + dy, text.c_str(), (int)text.size());
        }
        SetTextColor(dc, Ref(c));
        TextOutA(dc, x, y, text.c_str(), (int)text.size());
        GdiFlush();
    }

    void Show(HWND window, int x, int y)
    {
        GdiFlush();
        for (int n = 0; n < width * height; n++)
            pixels[n] = (pixels[n] & 0xFFFFFF) ? pixels[n] | 0xFF000000 : 0;
        POINT to = { x, y }, from = {};
        SIZE size = { width, height };
        BLENDFUNCTION blend = { AC_SRC_OVER, 0, 255, AC_SRC_ALPHA };
        UpdateLayeredWindow(window, nullptr, &to, &size, dc, &from, 0, &blend, ULW_ALPHA);
    }
};
