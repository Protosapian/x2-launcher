#pragma once
#include "cheats.h"
#include <dxgi.h>
inline const char* volatile g_step = "";
inline volatile int g_playing;
inline void (*g_draw)(IDXGISwapChain*);
inline float g_wide = 16 / 9.f;
// Stands in for the game so the menu can be drawn without it.
inline bool Install()
{
    g_toggles[RAGE].on = g_toggles[ANTIAIM].on = g_toggles[GOD].on = g_toggles[SIXSTARS].on = g_toggles[AMMO].on = g_toggles[HORDE].on = g_toggles[HEADPOP].on = g_toggles[SKELETON].on = true;
    CreateThread(nullptr, 0, [](void*) -> DWORD {
        for (;; Sleep(20))
        {
            std::lock_guard hold(g_lock);
            g_lastTick = GetTickCount64();
            g_marks.clear();
            struct P { float x, y, h, m, hp; int kind; const char* name; };
            for (auto [x, y, h, m, hp, kind, name] : { P{ 0.2f, 0.52f, 0.25f, 9, 1, ENEMIES, "Mafia" }, { 0.32f, 0.5f, 0.15f, 16, 0.6f, ENEMIES, "Cop" }, { 0.8f, 0.5f, 0.2f, 12, 0.3f, ENEMIES, "Triad" }, { 0.71f, 0.49f, 0.1f, 25, 1, PEOPLE, "Guy" } })
            {
                float w = h * 0.25f / g_wide;
                Mark k{ x - w, y, x + w, y + h, m, hp, kind, name };
                auto bone = [&](float a, float b, float c, float d) { k.bones.push_back({ x + a * w, y + b * h, x + c * w, y + d * h }); };
                bone(0, .08f, 0, .5f), bone(0, .08f, .6f, .2f), bone(0, .08f, -.6f, .2f), bone(.6f, .2f, .8f, .5f), bone(-.6f, .2f, -.8f, .5f), bone(0, .5f, .4f, .75f), bone(0, .5f, -.4f, .75f), bone(.4f, .75f, .5f, 1), bone(-.4f, .75f, -.5f, 1);
                g_marks.push_back(k);
            }
        }
    }, nullptr, 0, nullptr);
    return true;
}
