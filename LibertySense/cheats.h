#pragma once
#include <windows.h>
#include <algorithm>
#include <cmath>
#include <map>
#include <mutex>
#include <string>
#include <vector>

struct Toggle { const char* id; const char* label; const char* tip; bool on = false; int key = 0; };
struct Slider { const char* id; const char* label; const char* format; float min, max, step, value; };
struct Action { const char* id; const char* label; int key = 0; };

enum ToggleId { AIMBOT, AIM_VISIBLE, AIM_CIRCLE, TRIGGER, RAGE, SILENT, WALLS, AIM_HEAD, AIM_ENEMIES, AIM_SPECIAL, ANTIAIM, SPIN, JITTER, BACKWARDS, UPSIDE, GOD, IGNORED, NOWANTED, SIXSTARS, SPEED, JUMP, FLY, NOCLIP, AMMO, NORELOAD, NOSPREAD, RAPID, ONEHIT, BOOMSHOTS, HEADPOP, CARGOD, BOOST, CARFLY, GRIP, TIME, CLOCK, CROWD, TRAFFIC, HORDE, HORDE_GUNS, PEOPLE, ENEMIES, VEHICLES, BOX, NAME, HEALTH, SKELETON, LINES, FOV, CROSSHAIR, WATERMARK, KEYLIST, INCAR, TOGGLES };
enum SliderId { AIM_FOV, AIM_SMOOTH, SHOTS, REACH, SPIN_X, SPEED_X, JUMP_X, FLY_SPEED, BOOST_X, TIME_X, CLOCK_X, CROWD_X, TRAFFIC_X, HORDE_X, ESP_RANGE, FOV_X, COUNT, MONEY, SLIDERS };
enum ActionId { HEAL, GO_AIM, SAVE_SPOT, LOAD_SPOT, ADD_MONEY, ALL_GUNS, KILL_ALL, LAUNCH_ALL, PULL_ALL, CARS_BOOM, BOOM_AIM, NUKE, FIX_CAR, FLIP_CAR, JUMP_CAR, SUNNY, CLOUDY, RAINY, FOGGY, ANY_WEATHER, ACTIONS };

inline Toggle g_toggles[TOGGLES] = {
    { "aimbot", "Aimbot", "Works on foot while you hold right click." },
    { "aim visible", "Only who I can see", "", true },
    { "aim circle", "Show the aim circle", "" },
    { "trigger", "Shoot by itself", "Fires when your crosshair is on someone." },
    { "rage", "Ragebot", "Shoots everyone in range by itself, in every direction. You need a gun in your hands and to be on foot." },
    { "silent", "Silent aim", "Shots hit whoever is closest to your crosshair, and your view doesn't move." },
    { "walls", "Shoot through walls", "For ragebot and silent aim." },
    { "aim head", "Go for the head", "Off goes for the chest.", true },
    { "aim enemies", "Only cops and gangs", "Leaves everyone else on the street alone." },
    { "aim special", "Skip mission people", "So you don't fail a mission by shooting who you work for.", true },
    { "antiaim", "Anti-aim", "Only your body moves. You still walk and aim normally." },
    { "spin", "Spin", "", true },
    { "jitter", "Jitter", "" },
    { "backwards", "Backwards", "" },
    { "upside", "Upside down", "" },
    { "god", "God mode", "" },
    { "ignored", "Nobody attacks me", "" },
    { "nowanted", "Never wanted", "" },
    { "sixstars", "Always 6 stars", "Good with the ragebot." },
    { "speed", "Speed", "" },
    { "jump", "High jump", "Turn on god mode for the landing." },
    { "fly", "Fly", "Space goes up, C goes down, Shift is faster." },
    { "noclip", "Fly through walls", "Works while flying." },
    { "ammo", "Infinite ammo", "" },
    { "noreload", "Never reload", "" },
    { "nospread", "No spread", "" },
    { "rapid", "Rapid fire", "Hold left click." },
    { "onehit", "One hit kills", "" },
    { "boomshots", "Exploding bullets", "" },
    { "headpop", "Heads pop off", "On every kill." },
    { "cargod", "Car god mode", "" },
    { "boost", "Boost on Shift", "" },
    { "carfly", "Cars fly", "Get some speed, then pull back." },
    { "grip", "Better grip", "" },
    { "time", "Game speed", "" },
    { "clock", "Keep the time at", "" },
    { "crowd", "More people", "" },
    { "traffic", "More cars", "" },
    { "horde", "Endless bots", "Gang members keep spawning around you and come for you." },
    { "horde guns", "Give them guns", "Off gives them bats.", true },
    { "people", "People", "", true },
    { "enemies", "Cops and gangs", "", true },
    { "vehicles", "Cars", "" },
    { "box", "Boxes", "", true },
    { "name", "Names", "", true },
    { "health", "Health", "", true },
    { "skeleton", "Skeletons", "" },
    { "lines", "Lines to them", "" },
    { "fov", "Field of view", "" },
    { "crosshair", "Crosshair", "" },
    { "watermark", "Watermark", "", true },
    { "keylist", "Key list", "Shows what is on and its key.", true },
    { "in car", "Put me in it", "", true },
};

inline Slider g_sliders[SLIDERS] = {
    { "aim fov", "Circle size", "%.0f", 10, 600, 10, 150 },
    { "aim smooth", "Smooth", "%.0f", 1, 30, 1, 4 },
    { "shots", "Shots a second", "%.0f", 1, 30, 1, 8 },
    { "reach", "Range", "%.0fm", 10, 150, 5, 60 },
    { "spin x", "Spin speed", "%.0f", 1, 30, 1, 10 },
    { "speed x", "Speed", "%.1fx", 1, 6, 0.5f, 2 },
    { "jump x", "Jump", "%.1fx", 1, 10, 0.5f, 3 },
    { "fly speed", "Fly speed", "%.0f", 5, 100, 5, 20 },
    { "boost x", "Boost", "%.0f", 5, 100, 5, 30 },
    { "time x", "Speed", "%.2fx", 0.1f, 3, 0.05f, 0.35f },
    { "clock x", "Time", "%.0f:00", 0, 23, 1, 12 },
    { "crowd x", "People", "%.1fx", 0, 5, 0.5f, 2 },
    { "traffic x", "Cars", "%.1fx", 0, 5, 0.5f, 2 },
    { "horde x", "How many", "%.0f", 1, 15, 1, 6 },
    { "esp range", "Show within", "%.0fm", 20, 300, 10, 100 },
    { "fov x", "Field of view", "%.0f", 40, 120, 1, 90 },
    { "count", "How many", "%.0f", 1, 10, 1, 1 },
    { "money", "Money", "$%.0f", 1000, 1000000, 1000, 100000 },
};

inline Action g_actions[ACTIONS] = {
    { "heal", "Heal me" }, { "teleport", "Teleport to aim" }, { "save spot", "Remember this spot" }, { "load spot", "Go back to it" },
    { "add money", "Add money" }, { "all guns", "Give me every gun" }, { "kill all", "Kill everyone" }, { "launch all", "Launch everyone" },
    { "pull all", "Pull everyone to me" }, { "cars boom", "Blow up every car" }, { "boom", "Explosion at aim" }, { "nuke", "Nuke" },
    { "fix car", "Repair my car" }, { "flip car", "Flip it back over" }, { "jump car", "Make it jump" },
    { "sunny", "Sunny" }, { "cloudy", "Cloudy" }, { "rainy", "Rain" }, { "foggy", "Fog" }, { "any weather", "Normal weather" },
};

struct Gun { int id, model, ammo; const char* name; };
inline const Gun g_guns[] = {
    { 1, 172, 1, "Baseball bat" }, { 2, 173, 500, "Pistol" }, { 3, 178, 1000, "Uzi" }, { 4, 176, 200, "Shotgun" }, { 5, 171, 1000, "AK-47" }, { 6, 180, 1000, "M16" },
    { 7, 177, 100, "Sniper rifle" }, { 8, 175, 50, "Rocket launcher" }, { 9, 181, 2000, "Flamethrower" }, { 10, 174, 50, "Molotovs" }, { 11, 170, 50, "Grenades" },
};
struct Car { int model; const char* name; };
inline const Car g_cars[] = {
    { 101, "Infernus" }, { 105, "Cheetah" }, { 119, "Banshee" }, { 92, "Stinger" }, { 136, "Yakuza Stinger" }, { 122, "Rhino (tank)" }, { 126, "Dodo (plane)" }, { 116, "Police" }, { 107, "FBI Car" }, { 117, "Enforcer" },
    { 123, "Barracks OL" }, { 106, "Ambulance" }, { 97, "Firetruck" }, { 110, "Taxi" }, { 128, "Cabbie" }, { 148, "Borgnine" }, { 111, "Kuruma" }, { 95, "Sentinel" }, { 134, "Mafia Sentinel" }, { 99, "Stretch" },
    { 129, "Stallion" }, { 137, "Diablo Stallion" }, { 91, "Idaho" }, { 109, "Esperanto" }, { 100, "Manana" }, { 102, "Blista" }, { 94, "Perennial" }, { 90, "Landstalker" }, { 96, "Patriot" }, { 138, "Cartel Cruiser" },
    { 112, "Bobcat" }, { 135, "Yardie Lobo" }, { 114, "BF Injection" }, { 108, "Moonbeam" }, { 103, "Pony" }, { 130, "Rumpo" }, { 139, "Hoods Rumpo XL" }, { 132, "Bellyup" }, { 133, "Mr Wongs" }, { 144, "Panlantic" },
    { 149, "Toyz" }, { 113, "Mr Whoopee" }, { 104, "Mule" }, { 146, "Yankee" }, { 145, "Flatbed" }, { 93, "Linerunner" }, { 98, "Trashmaster" }, { 118, "Securicar" }, { 121, "Bus" }, { 127, "Coach" },
    { 131, "RC Bandit" }, { 120, "Predator (boat)" }, { 142, "Speeder (boat)" }, { 143, "Reefer (boat)" }, { 150, "Ghost (boat)" },
};
struct Person { int type, model; const char* name; };
inline const Person g_people[] = {
    { 6, 1, "Cop" }, { 6, 2, "SWAT" }, { 6, 3, "FBI" }, { 6, 4, "Army" }, { 7, 10, "Mafia" }, { 8, 12, "Triad" }, { 9, 14, "Diablo" }, { 10, 16, "Yakuza" }, { 11, 18, "Yardie" }, { 12, 20, "Cartel" }, { 13, 22, "Hood" }, { 16, 5, "Medic" }, { 4, 7, "Guy off the street" },
};

struct Bone { float x1, y1, x2, y2; };
struct Mark { float x1, y1, x2, y2, meters, health; int kind; const char* name; std::vector<Bone> bones; };
enum SpawnKind { SPAWN_GUN, SPAWN_CAR, SPAWN_PERSON, SPAWN_BOT };
struct Spawn { int kind, n; ULONGLONG since; };

// The game runs on one thread and draws on another. Everything they share goes through this.
inline std::recursive_mutex g_lock;
inline std::vector<Mark> g_marks;
inline float g_aimX = 0.5f, g_aimY = 0.5f, g_aimScale = 1;
inline std::vector<int> g_queue;
inline std::vector<Spawn> g_wanted;
inline std::string g_note;
inline ULONGLONG g_noteUntil, g_lastTick;
inline bool g_save, g_open;
inline int g_gun = -1;

inline bool On(int id) { return g_toggles[id].on; }
inline float Value(int id) { return g_sliders[id].value; }
inline bool Playing() { return GetTickCount64() - g_lastTick < 300; }
inline void Queue(int id) { if (Playing()) g_queue.push_back(id); }
inline void Want(int kind, int n) { if (Playing()) g_wanted.push_back({ kind, n, GetTickCount64() }); }
inline void Say(const std::string& text)
{
    std::lock_guard hold(g_lock);
    g_note = text, g_noteUntil = GetTickCount64() + 4000;
}
inline bool Remembered(int id) { return id == AIM_VISIBLE || id == AIM_CIRCLE || (id >= WALLS && id <= AIM_SPECIAL) || (id >= SPIN && id <= UPSIDE) || id == HORDE_GUNS || (id >= PEOPLE && id <= LINES) || id >= CROSSHAIR; }
