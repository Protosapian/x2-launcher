#pragma once
#include <windows.h>
#include <algorithm>
#include <cmath>
#include <map>
#include <string>
#include <vector>

struct Toggle { const char* id; const char* label; const char* tip; bool on = false; int key = 0; };
struct Slider { const char* id; const char* label; const char* format; float min, max, step, value; };
struct Action { const char* id; const char* label; int key = 0; };

enum ToggleId { AIMBOT, AIM_VISIBLE, AIM_CIRCLE, TRIGGER, RAGE, SILENT, WALLS, AIM_HEAD, AIM_ENEMIES, ANTIAIM, SPIN, JITTER, BACKWARDS, PITCH, THIRD, GOD, NOFALL, IGNORED, NOWANTED, SPEED, JUMP, FLY, NOCLIP, AMMO, NORELOAD, NORECOIL, NOSPREAD, RAPID, ONEHIT, TIME, GRAVITY, FREEZE, BLOOD, BIGHEADS, POP, RAINBOW, BIGBOOMS, KICK, FLOATING, CARS, RAIN, DISASTERS, PEOPLE, ENEMIES, BOX, NAME, HEALTH, SKELETON, LINES, BRIGHT, FOV, CROSSHAIR, WATERMARK, KEYLIST, TOGGLES };
enum SliderId { AIM_FOV, AIM_SMOOTH, SPIN_X, SPEED_X, JUMP_X, FLY_SPEED, RAPID_X, TIME_X, GRAVITY_X, ESP_RANGE, FOV_X, BRIGHT_X, GORE_X, COUNT, MONEY, SLIDERS };
enum ActionId { HEAL, GO_AIM, SAVE_SPOT, LOAD_SPOT, KILL_ALL, LAUNCH_ALL, PULL_ALL, REMOVE_ALL, NUKE, BOOM_AIM, SKIP_WAVE, ADD_MONEY, CLEAN, ACTIONS };

inline Toggle g_toggles[TOGGLES] = {
    { "aimbot", "Aimbot", "Works while you hold aim." },
    { "aim visible", "Only who I can see", "", true },
    { "aim circle", "Show the aim circle", "" },
    { "trigger", "Shoot by itself", "Fires when your crosshair is on someone." },
    { "rage", "Ragebot", "Shoots everyone it can reach by itself, in every direction." },
    { "silent", "Silent aim", "Shots hit whoever is closest to your crosshair, and your view doesn't move." },
    { "walls", "Shoot through walls", "For ragebot and silent aim. Works with normal bullets, not rockets or thrown things." },
    { "aim head", "Go for the head", "Off goes for the chest.", true },
    { "aim enemies", "Leave civilians alone", "Only zombies and people holding something." },
    { "antiaim", "Anti-aim", "Only your body moves, not your view. Turn on third person to see it." },
    { "spin", "Spin", "", true },
    { "jitter", "Jitter", "" },
    { "backwards", "Backwards", "" },
    { "pitch", "Look at the floor", "" },
    { "third", "Third person", "" },
    { "god", "God mode", "" },
    { "nofall", "No fall damage", "" },
    { "ignored", "Nobody attacks me", "" },
    { "nowanted", "Never wanted", "" },
    { "speed", "Speed", "" },
    { "jump", "High jump", "" },
    { "fly", "Fly", "Space goes up, crouch goes down." },
    { "noclip", "Fly through walls", "Works while flying." },
    { "ammo", "Infinite ammo", "" },
    { "noreload", "Never reload", "" },
    { "norecoil", "No recoil", "" },
    { "nospread", "No spread", "" },
    { "rapid", "Rapid fire", "" },
    { "onehit", "One hit kills", "" },
    { "time", "Game speed", "" },
    { "gravity", "Gravity", "" },
    { "freeze", "Freeze everyone", "" },
    { "blood", "More blood", "" },
    { "big heads", "Big heads", "" },
    { "pop", "Exploding enemies", "They blow up when they die." },
    { "rainbow", "Rainbow blood", "" },
    { "big booms", "Giant explosions", "" },
    { "kick", "Mule kick", "Your kicks send people flying." },
    { "floating", "Floating bodies", "Dead people float up into the sky." },
    { "cars", "Exploding cars", "They blow up when they crash." },
    { "rain", "Raining blood", "" },
    { "disasters", "Random disasters", "Tornado, earthquake, meteors or a helicopter every so often." },
    { "people", "People", "", true },
    { "enemies", "Zombies and armed", "", true },
    { "box", "Boxes", "", true },
    { "name", "Names", "", true },
    { "health", "Health", "", true },
    { "skeleton", "Skeletons", "" },
    { "lines", "Lines to them", "" },
    { "bright", "Brighter", "For dark maps." },
    { "fov", "Field of view", "" },
    { "crosshair", "Crosshair", "" },
    { "watermark", "Watermark", "", true },
    { "keylist", "Key list", "Shows what is on and its key.", true },
};

inline Slider g_sliders[SLIDERS] = {
    { "aim fov", "Circle size", "%.0f", 10, 600, 10, 150 },
    { "aim smooth", "Smooth", "%.0f", 1, 30, 1, 4 },
    { "spin x", "Spin speed", "%.0f", 1, 30, 1, 10 },
    { "speed x", "Speed", "%.1fx", 1, 10, 0.5f, 2 },
    { "jump x", "Jump", "%.1fx", 1, 10, 0.5f, 3 },
    { "fly speed", "Fly speed", "%.0f", 5, 100, 5, 20 },
    { "rapid x", "Fire rate", "%.1fx", 1, 20, 0.5f, 4 },
    { "time x", "Speed", "%.2fx", 0.05f, 3, 0.05f, 0.35f },
    { "gravity x", "Gravity", "%.1fx", 0, 3, 0.1f, 0.2f },
    { "esp range", "Show within", "%.0fm", 20, 1000, 20, 200 },
    { "fov x", "Field of view", "%.0f", 40, 150, 1, 110 },
    { "bright x", "Brightness", "%.0fx", 2, 8, 1, 3 },
    { "gore x", "Blood", "%.0fx", 2, 20, 1, 5 },
    { "count", "How many", "%.0f", 1, 40, 1, 1 },
    { "money", "Money", "$%.0f", 1000, 1000000, 1000, 10000 },
};

inline Action g_actions[ACTIONS] = {
    { "heal", "Heal me" }, { "teleport", "Teleport to crosshair" }, { "save spot", "Remember this spot" }, { "load spot", "Go back to it" },
    { "kill all", "Kill everyone" }, { "launch all", "Launch everyone" }, { "pull all", "Pull everyone to me" }, { "remove all", "Delete everyone" },
    { "nuke", "Nuke the map" }, { "boom", "Explosion at crosshair" }, { "skip wave", "Skip this wave" }, { "add money", "Add money" }, { "clean", "Clean up the blood" },
};

struct Spawn { const char* name; bool zombie, soldier; int variant; };
inline const Spawn g_spawns[] = { { "Civilian", false, false, 0 }, { "Soldier", false, true, 0 }, { "Zombie", true, false, 0 }, { "Fast zombie", true, false, 1 }, { "Fat zombie", true, false, 2 } };

struct Bone { float x1, y1, x2, y2; };
struct Gun { int id; std::string name; };
inline std::vector<Gun> g_guns;
inline int g_takeGun = -1, g_gun = -1;

struct Mark { float x1, y1, x2, y2, meters, health; int kind; const char* name; std::vector<Bone> bones; };
inline std::vector<Mark> g_marks;
inline std::vector<int> g_queue, g_spawnQueue;
inline std::string g_note;
inline ULONGLONG g_noteUntil;
inline bool g_playing, g_save;

inline bool On(int id) { return g_toggles[id].on; }
inline float Value(int id) { return g_sliders[id].value; }
inline void Queue(int id) { g_queue.push_back(id); }
inline void Say(const std::string& text) { g_note = text, g_noteUntil = GetTickCount64() + 4000; }
inline bool Remembered(int id) { return id == AIM_VISIBLE || id == AIM_CIRCLE || id == WALLS || id == AIM_HEAD || id == AIM_ENEMIES || (id >= SPIN && id <= PITCH) || (id >= PEOPLE && id <= LINES) || id >= CROSSHAIR; }
