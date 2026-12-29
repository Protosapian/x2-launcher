#pragma once
#include <windows.h>
#include <cstdint>
#include <cstring>
#include <string>
#include <vector>

using Bytes = std::vector<uint8_t>;

// Everything here is for the Steam build, 1.2.0.1096. It always loads at 0x400000, so addresses are fixed.
namespace at
{
    constexpr uint32_t App = 0x731C50;
    namespace app { constexpr uint32_t FrameMs = 0x4B4, Board = 0x868, Mode = 0x918, Scene = 0x91C, FreePlanting = 0x934, Player = 0x94C; }
    namespace board { constexpr uint32_t Zombies = 0xA8, Plants = 0xC4, Coins = 0xFC, Mowers = 0x118, GridItems = 0x134, Seeds = 0x15C, Paused = 0x17C,
        Fog = 0x4E0, Sun = 0x5578, WaveCount = 0x557C, Wave = 0x5594, NextWave = 0x55B4; }
    namespace player { constexpr uint32_t Money = 0x54; }
}

enum PatchId { PATCH_ONE_HIT, PATCH_UNKILLABLE, PATCH_PLANT_ANYWHERE, PATCH_COUNT };

struct Patch
{
    PatchId id;
    uint32_t address;
    Bytes original, changed;
};

inline const std::vector<Patch> PATCHES = {
    { PATCH_ONE_HIT, 0x545DFA, { 0x2B, 0x6C, 0x24, 0x20 }, { 0x2B, 0xED, 0x90, 0x90 } },
    { PATCH_ONE_HIT, 0x545B10, { 0x8B, 0xC6, 0x2B, 0xF0 }, { 0x90, 0x90, 0x90, 0x90 } },
    { PATCH_ONE_HIT, 0x54576D, { 0x8B, 0xC2, 0x2B, 0xD0 }, { 0x90, 0x90, 0x90, 0x90 } },
    { PATCH_UNKILLABLE, 0x5447A0, { 0x83, 0x46, 0x40, 0xFC }, { 0x83, 0x46, 0x40, 0x00 } },
    { PATCH_UNKILLABLE, 0x464F73, { 0x83, 0x46, 0x40, 0xCE }, { 0x83, 0x46, 0x40, 0x00 } },
    { PATCH_UNKILLABLE, 0x474FFB, { 0x29, 0x50, 0x40 }, { 0x90, 0x90, 0x90 } },
    { PATCH_UNKILLABLE, 0x4757B9, { 0x29, 0x4E, 0x40 }, { 0x90, 0x90, 0x90 } },
    { PATCH_UNKILLABLE, 0x468F60, { 0x53, 0x55, 0x8B }, { 0xC2, 0x04, 0x00 } },
    // Jumps to the function's own "planting is fine" exit, after it has checked that the square is on the lawn.
    { PATCH_PLANT_ANYWHERE, 0x411543, { 0x8B, 0x44, 0x24, 0x2C, 0x8B }, { 0xE9, 0x0E, 0x04, 0x00, 0x00 } },
};

struct List { uint32_t items, used; };

struct Entry
{
    uint32_t address;
    const uint8_t* data;
    template <class T> T get(uint32_t offset) const { T value; memcpy(&value, data + offset, sizeof(T)); return value; }
    int i(uint32_t offset) const { return get<int>(offset); }
    float f(uint32_t offset) const { return get<float>(offset); }
    bool b(uint32_t offset) const { return data[offset] != 0; }
};

struct Game
{
    HANDLE process = nullptr;
    HWND window = nullptr;
    bool patched[PATCH_COUNT] = {};

    bool ReadBytes(uint32_t address, void* out, size_t size) const
    {
        SIZE_T got = 0;
        return address && ReadProcessMemory(process, (void*)(uintptr_t)address, out, size, &got) && got == size;
    }
    template <class T> T Read(uint32_t address) const { T value{}; if (!ReadBytes(address, &value, sizeof(T))) return T{}; return value; }
    template <class T> void Write(uint32_t address, T value) const { WriteProcessMemory(process, (void*)(uintptr_t)address, &value, sizeof(T), nullptr); }

    bool Is(const Bytes& bytes, uint32_t address) const
    {
        Bytes now(bytes.size());
        return ReadBytes(address, now.data(), now.size()) && now == bytes;
    }

    // Sites may still hold our own change if the menu was killed last time, so that counts as a match too.
    bool RightVersion() const
    {
        for (auto& p : PATCHES)
            if (!Is(p.original, p.address) && !Is(p.changed, p.address))
                return false;
        return true;
    }

    void SetPatch(PatchId id, bool on)
    {
        if (patched[id] == on)
            return;
        patched[id] = on;
        for (auto& p : PATCHES)
        {
            const Bytes& want = on ? p.changed : p.original;
            if (p.id != id || !Is(on ? p.original : p.changed, p.address))
                continue;
            void* site = (void*)(uintptr_t)p.address;
            DWORD before;
            if (!VirtualProtectEx(process, site, want.size(), PAGE_EXECUTE_READWRITE, &before))
                continue;
            WriteProcessMemory(process, site, want.data(), want.size(), nullptr);
            VirtualProtectEx(process, site, want.size(), before, &before);
            FlushInstructionCache(process, site, want.size());
        }
    }

    // The game keeps zombies, plants and coins in flat arrays. A slot is in use when the top half of its id is set.
    template <class F> void Each(uint32_t list, uint32_t size, uint32_t idOffset, uint32_t deadOffset, F visit) const
    {
        List head = Read<List>(list);
        if (!head.items || !head.used || head.used > 4096)
            return;
        static Bytes block;
        block.resize(head.used * size);
        if (!ReadBytes(head.items, block.data(), block.size()))
            return;
        for (uint32_t n = 0; n < head.used; n++)
        {
            Entry entry{ head.items + n * size, block.data() + n * size };
            if ((entry.get<uint32_t>(idOffset) >> 16) && !entry.b(deadOffset))
                visit(entry);
        }
    }

    void Close()
    {
        if (process)
            CloseHandle(process);
        *this = Game();
    }
};

enum FindResult { FIND_NOTHING, FIND_OK, FIND_DENIED, FIND_WRONG_VERSION };

inline FindResult FindGame(Game& game)
{
    struct Search { std::vector<HWND> windows; } search;
    EnumWindows([](HWND window, LPARAM found) -> BOOL {
        char title[128] = {}, type[64] = {};
        GetWindowTextA(window, title, sizeof(title));
        GetClassNameA(window, type, sizeof(type));
        if (IsWindowVisible(window) && !strcmp(type, "MainWindow") && strstr(title, "Plants vs. Zombies"))
            ((Search*)found)->windows.push_back(window);
        return TRUE;
    }, (LPARAM)&search);

    FindResult result = FIND_NOTHING;
    for (HWND window : search.windows)
    {
        DWORD id = 0;
        GetWindowThreadProcessId(window, &id);
        Game candidate;
        candidate.window = window;
        candidate.process = OpenProcess(PROCESS_VM_READ | PROCESS_VM_WRITE | PROCESS_VM_OPERATION | PROCESS_QUERY_LIMITED_INFORMATION | SYNCHRONIZE, FALSE, id);
        if (!candidate.process)
        {
            result = FIND_DENIED;
            continue;
        }
        if (candidate.RightVersion())
        {
            for (auto& p : PATCHES)
                if (candidate.Is(p.changed, p.address))
                    candidate.patched[p.id] = true;
            game = candidate;
            return FIND_OK;
        }
        candidate.Close();
        result = FIND_WRONG_VERSION;
    }
    return result;
}
