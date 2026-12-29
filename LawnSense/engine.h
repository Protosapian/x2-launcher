#pragma once
#include "canvas.h"
#include "game.h"

// The game's own drawing functions (PopCap's SexyApp framework), called directly so the menu is part of the game's picture.
namespace engine
{
    constexpr uint32_t DrawScreenCall = 0x5D5825, DrawScreen = 0x54F1E0, RemapMouse = 0x54EAD0, NewGraphics = 0x59E760, DeleteGraphics = 0x59E8C0,
        DrawImage = 0x59F180, NewMemoryImage = 0x5ABDC0;
    constexpr uint32_t GameSize = 0x41E000, GraphicsSize = 0x78, MemoryImageSize = 0x6C, SetBitsSlot = 0x74;
}

inline const std::vector<std::pair<uint32_t, Bytes>> ENGINE_BYTES = {
    { engine::DrawScreenCall, { 0xE8, 0xB6, 0x99, 0xF7, 0xFF, 0x88, 0x45, 0xEF } },
    { engine::DrawScreen, { 0x55, 0x8B, 0xEC, 0x6A, 0xFF, 0x68, 0xC1, 0x98, 0x6C, 0x00 } },
    { engine::RemapMouse, { 0x55, 0x8B, 0xEC, 0x51, 0x56, 0x89, 0x4D, 0xFC, 0x8B, 0x45, 0xFC, 0x83, 0xB8, 0xFC } },
    { engine::NewGraphics, { 0x55, 0x8B, 0xEC, 0x6A, 0xFF, 0x68, 0xCB, 0x2C, 0x6C, 0x00 } },
    { engine::DeleteGraphics, { 0x55, 0x8B, 0xEC, 0x83, 0xEC, 0x1C, 0x89, 0x4D, 0xE4, 0x8B, 0x45, 0xE4, 0xC7, 0x00, 0x84, 0xDE, 0x6F, 0x00 } },
    { engine::DrawImage, { 0x55, 0x8B, 0xEC, 0x83, 0xEC, 0x5C, 0x56, 0x57, 0x89, 0x4D, 0xA8 } },
    { engine::NewMemoryImage, { 0x55, 0x8B, 0xEC, 0x6A, 0xFF, 0x68, 0x58, 0x91, 0x6C, 0x00 } },
};

inline bool RightVersion()
{
    uint8_t* game = (uint8_t*)GetModuleHandleA(nullptr);
    auto headers = (IMAGE_NT_HEADERS32*)(game + ((IMAGE_DOS_HEADER*)game)->e_lfanew);
    if (game != (uint8_t*)0x400000 || headers->OptionalHeader.SizeOfImage != engine::GameSize)
        return false;
    for (auto& [address, bytes] : ENGINE_BYTES)
        if (memcmp((void*)address, bytes.data(), bytes.size()))
            return false;
    for (auto& p : PATCHES)
        if (memcmp((void*)p.address, p.original.data(), p.original.size()))
            return false;
    return true;
}

inline void HookDrawScreen(bool(__thiscall* hook)(uint32_t))
{
    Bytes call(5, 0xE8);
    int32_t distance = (int32_t)((uint32_t)hook - (engine::DrawScreenCall + 5));
    memcpy(call.data() + 1, &distance, 4);
    WriteCode(engine::DrawScreenCall, call);
}

inline bool CallDrawScreen(uint32_t widgets) { return ((bool(__thiscall*)(uint32_t))engine::DrawScreen)(widgets); }
inline void RemapMouse(uint32_t widgets, int& x, int& y) { ((void(__thiscall*)(uint32_t, int*, int*))engine::RemapMouse)(widgets, &x, &y); }

inline void MarkAllDirty(uint32_t widgets)
{
    struct Node { Node* next; Node* previous; uint8_t* widget; };
    Node* head = *(Node**)(widgets + at::widgets::List);
    for (Node* n = head->next; n != head; n = n->next)
        n->widget[at::widget::Dirty] = 1;
}

struct Picture
{
    alignas(8) uint8_t image[engine::MemoryImageSize];
    bool made = false;
    std::vector<uint32_t> shown;

    bool Update(const Canvas& from)
    {
        size_t count = from.width * from.height;
        if (shown.size() == count && !memcmp(shown.data(), from.pixels, count * 4))
            return false;
        shown.assign(from.pixels, from.pixels + count);
        if (!made)
            ((void(__thiscall*)(void*))engine::NewMemoryImage)(image);
        made = true;
        auto setBits = (*(void(__thiscall***)(void*, uint32_t*, int, int, bool))image)[engine::SetBitsSlot / 4];
        setBits(image, shown.data(), from.width, from.height, true);
        return true;
    }
};

struct Graphics
{
    alignas(8) uint8_t data[engine::GraphicsSize];

    Graphics(uint32_t target) { ((void(__thiscall*)(void*, uint32_t))engine::NewGraphics)(data, target); }
    ~Graphics() { ((void(__thiscall*)(void*))engine::DeleteGraphics)(data); }
    void Draw(Picture& picture, int x, int y)
    {
        if (picture.made)
            ((void(__thiscall*)(void*, void*, int, int))engine::DrawImage)(data, picture.image, x, y);
    }
};
