#pragma once
#include "game.h"
#include <algorithm>

struct Toggle { const char* id; const char* label; bool on; int key = 0; bool wasDown = false; };
struct Slider { const char* id; const char* label; int value, min, max, step; const char* suffix; };

enum ToggleId { SUN, COOLDOWN, FREE, ANYWHERE, COLLECT, UNKILLABLE, RAPID, FASTSUN, RECHARGE, AWAKE,
    ONEHIT, AUTOKILL, FREEZE, DOOR, HOLDWAVE,
    ESP, BOX, HEALTH, NAME, PLANTHP, VASES, NOFOG, INFO, WATERMARK, KEYLIST, SPEED, TOGGLES };

inline Toggle g_toggles[TOGGLES] = {
    { "infinite sun", "Infinite sun", true }, { "no cooldowns", "No seed cooldowns", true },
    { "free planting", "Free planting", false }, { "plant anywhere", "Plant anywhere", false },
    { "auto collect", "Auto collect sun and coins", false }, { "unkillable plants", "Unkillable plants", false },
    { "rapid fire", "Rapid fire", false }, { "fast sun", "Fast sun and coin makers", false },
    { "instant recharge", "Instant recharge", false }, { "awake", "Mushrooms never sleep", false },
    { "instant kills", "Instant kills", true }, { "auto kill", "Kill everything on sight", false },
    { "freeze", "Freeze zombies", false }, { "door guard", "Throw them back at the door", false },
    { "hold wave", "Hold the next wave", false },
    { "zombie esp", "Enabled", true }, { "box", "Bounding box", true }, { "health", "Health bar", true }, { "name", "Name and armor", true },
    { "plant health", "Plant health", false }, { "vases", "See inside vases", true }, { "no fog", "Remove fog", false },
    { "info", "Wave info", true }, { "watermark", "Watermark", true }, { "key list", "Hotkey list", true }, { "speed", "Change game speed", false },
};

enum SliderId { SUN_AMOUNT, FIRE_DELAY, MONEY, SPEED_STEP, SLIDERS };
inline Slider g_sliders[SLIDERS] = {
    { "sun amount", "Sun", 9990, 50, 9990, 10, "" },
    { "fire delay", "Time between shots", 45, 40, 120, 5, "" },
    { "money", "Amount", 100000, 0, 990000, 10000, "$" },
    { "speed step", "Speed", 3, 0, 6, 1, "" },
};

inline const int SPEED_MS[] = { 40, 20, 10, 5, 3, 2, 1 };
inline const char* SPEED_NAMES[] = { "0.25x", "0.5x", "1x", "2x", "3.3x", "5x", "10x" };

inline const char* PLANT_NAMES[] = { "Peashooter", "Sunflower", "Cherry Bomb", "Wall-nut", "Potato Mine", "Snow Pea", "Chomper", "Repeater",
    "Puff-shroom", "Sun-shroom", "Fume-shroom", "Grave Buster", "Hypno-shroom", "Scaredy-shroom", "Ice-shroom", "Doom-shroom", "Lily Pad",
    "Squash", "Threepeater", "Tangle Kelp", "Jalapeno", "Spikeweed", "Torchwood", "Tall-nut", "Sea-shroom", "Plantern", "Cactus", "Blover",
    "Split Pea", "Starfruit", "Pumpkin", "Magnet-shroom", "Cabbage-pult", "Flower Pot", "Kernel-pult", "Coffee Bean", "Garlic",
    "Umbrella Leaf", "Marigold", "Melon-pult", "Gatling Pea", "Twin Sunflower", "Gloom-shroom", "Cattail", "Winter Melon", "Gold Magnet",
    "Spikerock", "Cob Cannon", "Imitater", "Explode-o-nut", "Giant Wall-nut", "Sprout", "Left Repeater" };
inline const char* ZOMBIE_NAMES[] = { "Zombie", "Flag Zombie", "Conehead", "Pole Vaulter", "Buckethead", "Newspaper", "Screen Door", "Football",
    "Dancer", "Backup Dancer", "Ducky Tube", "Snorkel", "Zomboni", "Bobsled", "Dolphin Rider", "Jack-in-the-Box", "Balloon", "Digger", "Pogo",
    "Yeti", "Bungee", "Ladder", "Catapult", "Gargantuar", "Imp", "Dr. Zomboss", "Peashooter Zombie", "Wall-nut Zombie", "Jalapeno Zombie",
    "Gatling Zombie", "Squash Zombie", "Tall-nut Zombie", "Giga-gargantuar" };
template <size_t N> const char* NameOf(const char* (&names)[N], int type) { return type >= 0 && type < (int)N ? names[type] : "?"; }

enum { ZOMBIE_BUNGEE = 20, ZOMBIE_BOSS = 25, SCENE_PLAYING = 3 };

namespace zombie
{
    constexpr uint32_t Size = 0x168, Id = 0x164, Dead = 0xEC, X = 0x8, Y = 0xC, Type = 0x24, Phase = 0x28, PosX = 0x2C, FromWave = 0x6C,
        Altitude = 0x84, Rect = 0x8C, Ice = 0xB4, Charmed = 0xB8, HasHead = 0xBA, Body = 0xC8, BodyMax = 0xCC, Helm = 0xD0, HelmMax = 0xD4,
        Shield = 0xDC, ShieldMax = 0xE0, Balloon = 0xE4;
}
namespace plant
{
    constexpr uint32_t Size = 0x14C, Id = 0x148, Dead = 0x141, X = 0x8, Y = 0xC, Type = 0x24, State = 0x3C, Health = 0x40, HealthMax = 0x44,
        Countdown = 0x54, Launch = 0x58, LaunchRate = 0x5C, WakeUp = 0x130, Asleep = 0x143;
}
namespace coin { constexpr uint32_t Size = 0xD8, Id = 0xD0, Dead = 0x38, Collected = 0x50, Type = 0x58, Motion = 0x5C; }
namespace mower { constexpr uint32_t Size = 0x48, Id = 0x44, Dead = 0x30, State = 0x2C; }
namespace grid { constexpr uint32_t Size = 0xEC, Id = 0xE8, Dead = 0x20, Type = 0x8, Col = 0x10, Row = 0x14, ZombieType = 0x3C, SeedType = 0x40, Contents = 0x44, SeeThrough = 0x4C, Suns = 0x50; }
namespace seed { constexpr uint32_t Count = 0x24, First = 0x28, Size = 0x50, Elapsed = 0x24, Needed = 0x28, Refreshing = 0x49; }

struct SeenZombie { float x, y, w, h; int type, body, bodyMax, armor, armorMax; bool charmed; };
struct SeenPlant { int x, y, health, healthMax; };
struct SeenVase { int x, y; std::string text; bool bad; };

struct Scene
{
    bool playing = false;
    int sun = 0, wave = 0, waves = 0, nextWave = 0, money = 0, alive = 0;
    std::vector<SeenZombie> zombies;
    std::vector<SeenPlant> plants;
    std::vector<SeenVase> vases;
};
inline Scene g_scene;
inline Game g_gameState;
inline bool g_speedChanged, g_freeChanged;

inline bool On(ToggleId id) { return g_toggles[id].on; }
inline uint32_t AppPointer() { return g_gameState.Read<uint32_t>(at::App); }
inline uint32_t BoardPointer() { uint32_t app = AppPointer(); return app ? g_gameState.Read<uint32_t>(app + at::app::Board) : 0; }

inline bool PlayingZombies(int mode) { return mode >= 0x3D && mode <= 0x46; }

// Leaves the zombie on its last hit point without a head. The game drains headless zombies itself, so they die its own way and still drop loot.
inline void Kill(const Game& g, const Entry& z)
{
    for (uint32_t hp : { zombie::Body, zombie::Helm, zombie::Shield, zombie::Balloon })
        if (z.i(hp) > 1)
            g.Write<int>(z.address + hp, 1);
    if (z.b(zombie::HasHead) && z.i(zombie::Type) != ZOMBIE_BOSS)
        g.Write<uint8_t>(z.address + zombie::HasHead, 0);
}

template <class F> void EachZombie(const Game& g, uint32_t board, F visit)
{
    g.Each(board + at::board::Zombies, zombie::Size, zombie::Id, zombie::Dead, [&](const Entry& z) {
        int phase = z.i(zombie::Phase);
        bool dying = phase >= 1 && phase <= 3;
        if (!dying && z.i(zombie::FromWave) != -4)
            visit(z);
    });
}

inline int KillAll()
{
    uint32_t board = BoardPointer();
    int killed = 0;
    if (board && g_scene.playing)
        EachZombie(g_gameState, board, [&](const Entry& z) {
            if (!z.b(zombie::Charmed))
                Kill(g_gameState, z), killed++;
        });
    return killed;
}

inline int FireMowers()
{
    uint32_t board = BoardPointer();
    int fired = 0;
    if (board && g_scene.playing)
        g_gameState.Each(board + at::board::Mowers, mower::Size, mower::Id, mower::Dead, [&](const Entry& m) {
            if (m.i(mower::State) == 1)
                g_gameState.Write<int>(m.address + mower::State, 2), fired++;
        });
    return fired;
}

inline bool CallNextWave()
{
    uint32_t board = BoardPointer();
    if (!board || !g_scene.playing || g_scene.wave >= g_scene.waves)
        return false;
    // The game announces huge waves when the timer passes 5, so start just above it.
    g_gameState.Write<int>(board + at::board::NextWave, 6);
    return true;
}

inline bool SetMoney()
{
    uint32_t app = AppPointer(), player = app ? g_gameState.Read<uint32_t>(app + at::app::Player) : 0;
    if (!player)
        return false;
    g_gameState.Write<int>(player + at::player::Money, g_sliders[MONEY].value / 10);
    return true;
}

inline void RunSeeds(const Game& g, uint32_t board)
{
    uint32_t bank = g.Read<uint32_t>(board + at::board::Seeds);
    int count = bank ? g.Read<int>(bank + seed::Count) : 0;
    if (count < 1 || count > 10)
        return;
    uint8_t packets[10 * seed::Size];
    if (!g.ReadBytes(bank + seed::First, packets, count * seed::Size))
        return;
    for (int n = 0; n < count; n++)
    {
        Entry s{ bank + seed::First + n * seed::Size, packets + n * seed::Size };
        if (s.b(seed::Refreshing) && s.i(seed::Elapsed) < s.i(seed::Needed))
            g.Write<int>(s.address + seed::Elapsed, s.i(seed::Needed));
    }
}

inline void RunPlants(const Game& g, uint32_t board)
{
    g.Each(board + at::board::Plants, plant::Size, plant::Id, plant::Dead, [&](const Entry& p) {
        int type = p.i(plant::Type), state = p.i(plant::State), launch = p.i(plant::Launch);
        bool maker = type == 1 || type == 9 || type == 38 || type == 41;
        int limit = maker ? (On(FASTSUN) ? 150 : 0) : (On(RAPID) ? g_sliders[FIRE_DELAY].value : 0);
        if (limit && p.i(plant::LaunchRate) > 0 && launch > limit)
            g.Write<int>(p.address + plant::Launch, limit);
        // Mine digging up, chomper chewing, magnet full, cob cannon empty. Other countdowns run animations and break if cut short.
        bool recharging = (type == 4 && state == 0) || (type == 6 && state == 13) || (type == 31 && state == 27) || (type == 47 && state == 35);
        if (On(RECHARGE) && recharging && p.i(plant::Countdown) > 1)
            g.Write<int>(p.address + plant::Countdown, 1);
        if (On(AWAKE) && p.b(plant::Asleep) && p.i(plant::WakeUp) == 0)
            g.Write<int>(p.address + plant::WakeUp, 2);
        if (On(PLANTHP) && p.i(plant::HealthMax) > 0)
            g_scene.plants.push_back({ p.i(plant::X), p.i(plant::Y), p.i(plant::Health), p.i(plant::HealthMax) });
    });
}

inline void RunZombies(const Game& g, uint32_t board, bool playingZombies)
{
    EachZombie(g, board, [&](const Entry& z) {
        int type = z.i(zombie::Type);
        bool charmed = z.b(zombie::Charmed);
        g_scene.alive += !charmed;
        if (On(ESP))
        {
            float x = z.i(zombie::X) + z.i(zombie::Rect), y = z.i(zombie::Y) + z.i(zombie::Rect + 4) - z.f(zombie::Altitude);
            int armor = std::max(0, z.i(zombie::Helm)) + std::max(0, z.i(zombie::Shield)), armorMax = z.i(zombie::HelmMax) + z.i(zombie::ShieldMax);
            g_scene.zombies.push_back({ x, y, (float)z.i(zombie::Rect + 8), (float)z.i(zombie::Rect + 12), type, z.i(zombie::Body), z.i(zombie::BodyMax), armor, armorMax, charmed });
        }
        if (charmed || playingZombies)
            return;
        if (On(AUTOKILL))
            Kill(g, z);
        if (type == ZOMBIE_BOSS)
            return;
        if (On(FREEZE) && z.i(zombie::Ice) < 50)
            g.Write<int>(z.address + zombie::Ice, 100);
        if (On(DOOR) && type != ZOMBIE_BUNGEE && z.f(zombie::PosX) < -50)
            g.Write<float>(z.address + zombie::PosX, 780);
    });
}

inline void RunVases(const Game& g, uint32_t board)
{
    g.Each(board + at::board::GridItems, grid::Size, grid::Id, grid::Dead, [&](const Entry& item) {
        if (item.i(grid::Type) != 7)
            return;
        g.Write<int>(item.address + grid::SeeThrough, 50);
        int contents = item.i(grid::Contents);
        std::string text = contents == 1 ? NameOf(PLANT_NAMES, item.i(grid::SeedType)) : contents == 2 ? NameOf(ZOMBIE_NAMES, item.i(grid::ZombieType))
            : contents == 3 ? std::to_string(item.i(grid::Suns)) + " sun" : "";
        g_scene.vases.push_back({ 40 + item.i(grid::Col) * 80, 80 + item.i(grid::Row) * 100, text, contents == 2 });
    });
}

inline void RunCheats()
{
    Game& g = g_gameState;
    g_scene = {};
    uint32_t app = AppPointer();
    if (!app)
        return;

    g.SetPatch(PATCH_ONE_HIT, On(ONEHIT));
    g.SetPatch(PATCH_UNKILLABLE, On(UNKILLABLE));
    g.SetPatch(PATCH_PLANT_ANYWHERE, On(ANYWHERE));
    if (On(FREE) || g_freeChanged)
    {
        g.Write<uint8_t>(app + at::app::FreePlanting, On(FREE));
        g_freeChanged = On(FREE);
    }
    if (On(SPEED) || g_speedChanged)
    {
        g.Write<int>(app + at::app::FrameMs, On(SPEED) ? SPEED_MS[g_sliders[SPEED_STEP].value] : 10);
        g_speedChanged = On(SPEED);
    }
    if (uint32_t player = g.Read<uint32_t>(app + at::app::Player))
        g_scene.money = g.Read<int>(player + at::player::Money) * 10;

    uint32_t board = g.Read<uint32_t>(app + at::app::Board);
    if (!board || g.Read<int>(app + at::app::Scene) != SCENE_PLAYING)
        return;
    g_scene.playing = true;
    bool playingZombies = PlayingZombies(g.Read<int>(app + at::app::Mode));

    g_scene.sun = g.Read<int>(board + at::board::Sun);
    if (On(SUN) && g_scene.sun < g_sliders[SUN_AMOUNT].value)
        g.Write<int>(board + at::board::Sun, g_sliders[SUN_AMOUNT].value);
    g_scene.wave = g.Read<int>(board + at::board::Wave);
    g_scene.waves = g.Read<int>(board + at::board::WaveCount);
    g_scene.nextWave = g.Read<int>(board + at::board::NextWave);
    if (On(HOLDWAVE) && g_scene.wave < g_scene.waves && g_scene.nextWave > 0 && g_scene.nextWave < 1000)
        g.Write<int>(board + at::board::NextWave, 1000);
    if (On(COOLDOWN))
        RunSeeds(g, board);
    if (On(NOFOG))
    {
        int fog[63];
        if (g.ReadBytes(board + at::board::Fog, fog, sizeof(fog)) && std::any_of(fog, fog + 63, [](int f) { return f > 0; }))
            WriteProcessMemory(g.process, (void*)(uintptr_t)(board + at::board::Fog), std::vector<int>(63).data(), sizeof(fog), nullptr);
    }
    RunPlants(g, board);
    RunZombies(g, board, playingZombies);
    if (On(VASES))
        RunVases(g, board);
    if (On(COLLECT))
        g.Each(board + at::board::Coins, coin::Size, coin::Id, coin::Dead, [&](const Entry& c) {
            // Motion 5 is the lawn mower coin, the one kind the game already picks up for you. Only sun and money, never level rewards or seed packets.
            if (c.i(coin::Type) >= 1 && c.i(coin::Type) <= 6 && !c.b(coin::Collected) && c.i(coin::Motion) != 5)
                g.Write<int>(c.address + coin::Motion, 5);
        });
}

inline void PutBack()
{
    if (!g_gameState.process)
        return;
    for (int id = 0; id < PATCH_COUNT; id++)
        g_gameState.SetPatch((PatchId)id, false);
    if (uint32_t app = AppPointer())
    {
        if (g_freeChanged)
            g_gameState.Write<uint8_t>(app + at::app::FreePlanting, 0);
        if (g_speedChanged)
            g_gameState.Write<int>(app + at::app::FrameMs, 10);
    }
    g_freeChanged = g_speedChanged = false;
}
