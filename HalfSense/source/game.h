#pragma once
#include "archive.h"
#include <windows.h>
#include <algorithm>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <functional>
#include <iterator>
#include <map>
#include <set>
#include <string>
#include <vector>

inline HWND g_window, g_game;
inline std::wstring g_gameRoot;
inline std::vector<std::string> g_props;
inline std::string g_lastProp = "props_junk/watermelon01";
inline std::vector<std::string> g_undo;
inline unsigned g_spawnCounter = GetTickCount();
inline std::string g_status;
inline DWORD g_statusAt;

inline void Say(const std::string& text)
{
    g_status = text;
    g_statusAt = GetTickCount();
}

inline void LoadProps()
{
    LoadArchives(std::filesystem::path(g_gameRoot) / "hl2");
    g_props.clear();
    // Without a .phy next to it a model has no physics and HL2 won't spawn it as a prop.
    for (auto& [path, file] : g_files)
        if (path.rfind("models/props", 0) == 0 && path.size() > 4 && path.substr(path.size() - 4) == ".mdl"
            && g_files.count(path.substr(0, path.size() - 4) + ".phy"))
            g_props.push_back(path.substr(7, path.size() - 11));
}

inline bool HasPropData(const std::string& model)
{
    std::vector<uint8_t> file = ReadGameFile("models/" + model + ".mdl");
    static const std::string key = "prop_data";
    return std::search(file.begin(), file.end(), key.begin(), key.end()) != file.end();
}

void PrepareChams();

inline void SetGameRoot(const std::wstring& root)
{
    if (root == g_gameRoot)
        return;
    g_gameRoot = root;
    LoadProps();
    PrepareChams();
}

inline void FindInstall()
{
    char steam[MAX_PATH];
    DWORD size = sizeof(steam);
    if (RegGetValueA(HKEY_CURRENT_USER, "Software\\Valve\\Steam", "SteamPath", RRF_RT_REG_SZ, nullptr, steam, &size) != ERROR_SUCCESS)
        return;
    std::ifstream in(std::filesystem::path(steam) / "steamapps" / "libraryfolders.vdf");
    std::vector<std::string> libraries = { steam };
    for (std::string line; std::getline(in, line);)
    {
        size_t key = line.find("\"path\"");
        if (key == std::string::npos)
            continue;
        size_t from = line.find('"', key + 6), to = line.rfind('"');
        if (from == std::string::npos || to <= from)
            continue;
        std::string path;
        for (size_t i = from + 1; i < to; i++)
            if (path.push_back(line[i]); line[i] == '\\' && line[i + 1] == '\\')
                i++;
        libraries.push_back(path);
    }
    for (auto& library : libraries)
    {
        // libraryfolders.vdf is UTF-8.
        std::filesystem::path root = std::filesystem::path((const char8_t*)library.c_str()) / "steamapps" / "common" / "Half-Life 2";
        std::error_code ec;
        if (!std::filesystem::is_directory(root / "hl2", ec))
            continue;
        SetGameRoot(root.make_preferred().wstring() + L"\\");
        return;
    }
}

inline void FindGame()
{
    if (g_game && IsWindow(g_game))
        return;
    g_game = nullptr;
    // Every Source game uses the Valve001 class, so the path check keeps this off TF2, CSS and other multiplayer games.
    for (HWND w = nullptr; (w = FindWindowExA(nullptr, w, "Valve001", nullptr));)
    {
        DWORD pid;
        GetWindowThreadProcessId(w, &pid);
        HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
        if (!process)
            continue;
        wchar_t path[MAX_PATH];
        DWORD length = MAX_PATH;
        bool ok = QueryFullProcessImageNameW(process, 0, path, &length);
        CloseHandle(process);
        if (!ok)
            continue;
        std::wstring lower = path;
        std::transform(lower.begin(), lower.end(), lower.begin(), ::towlower);
        const std::wstring folder = L"\\half-life 2\\";
        size_t at = lower.find(folder);
        if (at == std::wstring::npos)
            continue;
        g_game = w;
        SetGameRoot(std::wstring(path).substr(0, at + folder.size()));
        return;
    }
}

inline bool Send(const std::string& command)
{
    if (!g_game)
    {
        Say("HL2 isn't running.");
        return false;
    }
    std::string full = "sv_cheats 1;" + command;
    COPYDATASTRUCT data = { 0, (DWORD)full.size() + 1, full.data() };
    DWORD_PTR handled = 0;
    if (!SendMessageTimeoutA(g_game, WM_COPYDATA, (WPARAM)g_window, (LPARAM)&data, SMTO_ABORTIFHUNG, 2000, &handled) || !handled)
    {
        Say("HL2 didn't take that. If HL2 runs as admin, run this as admin too.");
        return false;
    }
    return true;
}

inline std::string NextName() { return "x2_" + std::to_string(++g_spawnCounter); }

inline void Spawn(const std::string& command, const std::string& name, const std::string& label)
{
    if (!Send(command))
        return;
    g_undo.push_back(name);
    Say("Spawned " + label + ".");
}

inline void SpawnProp(const std::string& model, const std::string& extra = "")
{
    static std::map<std::string, bool> hasData;
    if (!hasData.count(model))
        hasData[model] = HasPropData(model);
    // HL2 deletes a normal physics prop whose model has no prop_data, so those go through prop_physics_override.
    // prop_physics_create places props better but can't name them, so ent_setname tags what is now under the crosshair.
    std::string name = NextName();
    std::string command = hasData[model]
        ? "prop_physics_create \"" + model + ".mdl\";ent_setname " + name
        : "ent_create prop_physics_override model \"models/" + model + ".mdl\" targetname " + name;
    for (size_t at = 0; at < extra.size();)
    {
        size_t end = std::min(extra.find(';', at), extra.size());
        command += ";ent_fire " + name + " " + extra.substr(at, end - at);
        at = end + 1;
    }
    g_lastProp = model;
    Spawn(command, name, model.substr(model.rfind('/') + 1));
}

inline void Undo()
{
    if (g_undo.empty())
    {
        Say("Nothing to undo.");
        return;
    }
    if (!Send("ent_fire " + g_undo.back() + " kill"))
        return;
    g_undo.pop_back();
    Say("Undone.");
}

inline void ClearSpawns()
{
    if (!Send("ent_fire x2_* kill"))
        return;
    g_undo.clear();
    Say("Cleared your spawns.");
}

inline void LaunchGame()
{
    char steam[MAX_PATH];
    DWORD size = sizeof(steam);
    if (RegGetValueA(HKEY_CURRENT_USER, "Software\\Valve\\Steam", "SteamExe", RRF_RT_REG_SZ, nullptr, steam, &size) != ERROR_SUCCESS)
    {
        Say("Couldn't find Steam.");
        return;
    }
    ShellExecuteA(nullptr, "open", steam, "-applaunch 220 -windowed -noborder", nullptr, SW_SHOWNORMAL);
    Say("Starting HL2...");
}
