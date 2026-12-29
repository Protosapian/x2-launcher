#pragma once
#include <windows.h>
#include <deque>
#include <fstream>
#include <map>
#include <string>
#include <vector>

enum Opt {
#define X(name, value) O_##name,
#include "../opts.h"
#undef X
    O_COUNT
};
inline double G[256] = {
#define X(name, value) value,
#include "../opts.h"
#undef X
};
inline const char* const KEYS[] = {
#define X(name, value) #name,
#include "../opts.h"
#undef X
};
static_assert(O_COUNT < 200);

enum Cmd { C_GOLD = 1, C_HP, C_LEVEL, C_ITEM, C_WEAPON, C_ARMOR, C_ROOM, C_SPARE, C_KILL, C_SAVE, C_FIGHT, C_KILLS, C_FLAG, C_READFLAG, C_PLOT, C_WINDOW };
struct Order { int id; double a, b; };
struct Box { float x1, y1, x2, y2; int kind; double hp, max; std::string label; };
struct Bind { int key = 0; bool hold = false; };

enum Act { A_SPARE, A_KILL, A_HEAL, A_COUNT };
inline const char* const ACT_KEYS[] = { "act_spare", "act_kill", "act_heal" };
inline const char* const ACT_NAMES[] = { "Skip fight (spare)", "Skip fight (kill)", "Heal" };

inline std::deque<Order> Orders;
inline std::vector<Box> Boxes;
inline std::map<int, std::string> Texts;
inline std::map<int, Bind> Binds = { { O_noclip, { VK_F6, false } }, { O_slowon, { VK_F8, true } } };
inline Bind ActBinds[A_COUNT] = { { VK_F7 }, {}, {} };
inline int MenuKey = VK_INSERT;
inline std::wstring DataDir;
inline std::string Note; inline DWORD NoteTime;

inline void Send(int id, double a = 0, double b = 0) { Orders.push_back({ id, a, b }); }
inline void Say(const std::string& s) { Note = s; NoteTime = GetTickCount(); }

inline void SaveConfig() {
    std::ofstream f((DataDir + L"\\undersense.ini").c_str());
    f.precision(12); for (int i = 0; i < O_arg1; i++) f << KEYS[i] << "=" << G[i] << "\n";
    for (auto& [i, b] : Binds) f << "key_" << KEYS[i] << "=" << b.key << " " << b.hold << "\n";
    for (int i = 0; i < A_COUNT; i++) f << ACT_KEYS[i] << "=" << ActBinds[i].key << "\n";
    f << "menukey=" << MenuKey << "\n";
}

inline void LoadConfig() {
    std::ifstream f((DataDir + L"\\undersense.ini").c_str()); std::string s;
    while (std::getline(f, s)) {
        size_t q = s.find('='); if (q == std::string::npos) continue;
        std::string k = s.substr(0, q); const char* v = s.c_str() + q + 1;
        if (k == "menukey") { if (atoi(v)) MenuKey = atoi(v); continue; }
        for (int i = 0; i < A_COUNT; i++) if (k == ACT_KEYS[i]) ActBinds[i].key = atoi(v);
        for (int i = 0; i < O_arg1; i++) {
            if (k == KEYS[i]) G[i] = atof(v);
            else if (k == std::string("key_") + KEYS[i]) { int key = 0, hold = 0; sscanf(v, "%d %d", &key, &hold); Binds[i] = { key, hold != 0 }; }
        }
    }
    for (auto& [i, b] : Binds) if (b.hold) G[i] = 0;
}
