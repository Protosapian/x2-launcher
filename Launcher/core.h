#pragma once
#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <tlhelp32.h>
#include <algorithm>
#include <atomic>
#include <filesystem>
#include <fstream>
#include <functional>
#include <map>
#include <mutex>
#include <sstream>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>
#include "json.hpp"
#include "miniz.h"

namespace fs = std::filesystem;
using std::string, std::wstring, std::vector;

inline wstring W(const string& s) { int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0); wstring r(n, 0); MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), r.data(), n); return r; }
inline string U(const wstring& s) { int n = WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0, nullptr, nullptr); string r(n, 0); WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), r.data(), n, nullptr, nullptr); return r; }
inline string U(const fs::path& p) { return U(p.wstring()); }
inline string Low(string s) { for (auto& c : s) c = (char)tolower((unsigned char)c); return s; }
inline bool Starts(const string& s, const string& p) { return Low(s.substr(0, p.size())) == Low(p); }
inline bool Exists(const fs::path& p) { std::error_code e; return fs::exists(p, e); }
inline vector<fs::path> List(const fs::path& d) { vector<fs::path> r; std::error_code e; for (fs::directory_iterator i(d, e), end; !e && i != end; i.increment(e)) r.push_back(i->path()); return r; }

inline vector<int> Nums(const string& s) { vector<int> v; for (size_t i = 0; i < s.size();) if (isdigit((unsigned char)s[i])) { int n = 0; while (i < s.size() && isdigit((unsigned char)s[i])) n = n * 10 + s[i++] - '0'; v.push_back(n); } else i++; while (!v.empty() && !v.back()) v.pop_back(); return v; }
inline int Compare(const string& a, const string& b) { auto x = Nums(a), y = Nums(b); return x < y ? -1 : x > y ? 1 : 0; }

struct Item {
    string id; std::map<string, string> v;
    string operator[](const char* k) const { auto i = v.find(k); return i == v.end() ? "" : i->second; }
};
struct Profile { string name; fs::path dir, jar; bool on = false, needs = true; string have; };
struct State {
    bool found = false, installed = false, on = false, running = false, get = false; string have, offer, appid; fs::path dir, target, source; vector<Profile> profiles; int pick = 0;
};

inline fs::path Home, Documents, Downloads, UserDir, Local;
inline vector<Item> Items;
inline vector<fs::path> Libraries;
inline fs::path SteamDir;

inline vector<Item> LoadItems(const fs::path& f) {
    vector<Item> r; std::ifstream in(f); string s;
    while (std::getline(in, s)) {
        if (!s.empty() && s.back() == '\r') s.pop_back();
        if (s.size() > 2 && s[0] == '[') r.push_back({ s.substr(1, s.size() - 2) });
        else if (size_t q = s.find('='); q != string::npos && !r.empty()) r.back().v[s.substr(0, q)] = s.substr(q + 1);
    }
    return r;
}

inline string VdfValue(const string& s, const char* key) {
    size_t p = s.find("\"" + string(key) + "\""); if (p == string::npos) return "";
    size_t a = s.find('"', p + strlen(key) + 2), b = a == string::npos ? a : s.find('"', a + 1); if (b == string::npos) return "";
    string o; for (size_t i = a + 1; i < b; i++) { o += s[i]; if (s[i] == '\\' && s[i + 1] == '\\') i++; } return o;
}

inline void FindSteam() {
    wchar_t b[512]; DWORD n = sizeof b;
    if (RegGetValueW(HKEY_CURRENT_USER, L"Software\\Valve\\Steam", L"SteamPath", RRF_RT_REG_SZ, nullptr, b, &n)) { n = sizeof b; if (RegGetValueW(HKEY_LOCAL_MACHINE, L"SOFTWARE\\WOW6432Node\\Valve\\Steam", L"InstallPath", RRF_RT_REG_SZ, nullptr, b, &n)) wcscpy(b, L"C:\\Program Files (x86)\\Steam"); }
    SteamDir = fs::path(b).make_preferred(); Libraries = { SteamDir };
    std::ifstream f(SteamDir / "steamapps" / "libraryfolders.vdf"); string s;
    while (std::getline(f, s)) if (string v = VdfValue(s, "path"); !v.empty()) { fs::path p = W(v); if (Low(U(p)) != Low(U(SteamDir))) Libraries.push_back(p); }
}

// A game can leave an empty folder in one library while it is installed in another, so the manifest decides.
inline bool FindGame(const string& folder, State& s) {
    for (auto& l : Libraries) for (auto& f : List(l / "steamapps")) {
        if (f.extension() != ".acf") continue;
        std::ifstream in(f); std::stringstream t; t << in.rdbuf(); string a = t.str();
        if (Low(VdfValue(a, "installdir")) != Low(folder)) continue;
        fs::path d = l / "steamapps" / "common" / W(folder); if (!Exists(d)) continue;
        s.dir = d; s.appid = VdfValue(a, "appid"); return true;
    }
    return false;
}

inline string Bytes(const fs::path& p) { std::ifstream f(p, std::ios::binary); return string(std::istreambuf_iterator<char>(f), {}); }

// Read straight from the file: Windows can answer with its own copy when a cheat uses the name of a system DLL, like dbghelp.dll.
inline string FileVersion(const fs::path& p) {
    string b = Bytes(p); size_t i = b.find(string("\xBD\x04\xEF\xFE\0\0\1\0", 8)); if (i == string::npos || i + sizeof(VS_FIXEDFILEINFO) > b.size()) return "";
    VS_FIXEDFILEINFO v; memcpy(&v, b.data() + i, sizeof v); char t[64]; snprintf(t, 64, "%d.%d.%d", HIWORD(v.dwFileVersionMS), LOWORD(v.dwFileVersionMS), HIWORD(v.dwFileVersionLS)); string s = t; if (s.size() > 4 && s.ends_with(".0")) s.resize(s.size() - 2); return s;
}

inline bool Ours(const fs::path& p, const string& name) {
    string b = Bytes(p); auto wide = [](const wstring& t) { return string((const char*)t.c_str(), t.size() * 2 + 2); }; string key = wide(L"ProductName"), want = wide(W(name));
    for (size_t i = b.find(key); i != string::npos; i = b.find(key, i + 1)) if (b.substr(i + key.size(), want.size() + 4).find(want) != string::npos) return true;
    return false;
}

inline bool Running(const fs::path& dir) {
    HANDLE s = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0); PROCESSENTRY32W e{ sizeof e }; bool r = false; string d = Low(U(dir)) + "\\";
    for (BOOL k = Process32FirstW(s, &e); k && !r; k = Process32NextW(s, &e)) {
        HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, e.th32ProcessID); if (!p) continue;
        wchar_t b[1024]; DWORD n = 1024; if (QueryFullProcessImageNameW(p, 0, b, &n)) { string x = Low(U(wstring(b, n))); r = x.starts_with(d); } CloseHandle(p);
    }
    CloseHandle(s); return r;
}

inline fs::path Off(const fs::path& p) { return p.wstring() + L".off"; }

// Games scan the mod folder itself, so a switched off mod waits one level above it.
inline fs::path Parked(const fs::path& p) { return p.parent_path().parent_path() / (p.filename().wstring() + L".off"); }

struct Instance { string name, version, loader; fs::path dir; };
inline vector<Instance> Instances;
inline void FindInstances() {
    vector<Instance> r;
    for (auto& root : { UserDir / "curseforge" / "minecraft" / "Instances", UserDir / "Documents" / "curseforge" / "minecraft" / "Instances" }) for (auto& d : List(root)) {
        std::ifstream f(d / "minecraftinstance.json", std::ios::binary); if (!f) continue;
        auto j = nlohmann::json::parse(f, nullptr, false); if (!j.is_object()) continue;
        auto text = [](const nlohmann::json& o, const char* k) { return o.is_object() && o.contains(k) && o[k].is_string() ? o[k].get<string>() : string(); };
        r.push_back({ text(j, "name"), text(j, "gameVersion"), j.contains("baseModLoader") ? Low(text(j["baseModLoader"], "name")) : "", d }); if (r.back().name.empty()) r.back().name = U(d.filename());
    }
    Instances = r;
}

inline fs::path Newest(const fs::path& dir, const string& pattern, string& ver) {
    size_t st = pattern.find('*'); string a = Low(pattern.substr(0, st)), b = Low(pattern.substr(st + 1)); fs::path best;
    for (auto& f : List(dir)) { string n = Low(U(f.filename())); if (n.size() <= a.size() + b.size() || !n.starts_with(a) || !n.ends_with(b)) continue; string v = n.substr(a.size(), n.size() - a.size() - b.size()); if (v.find_first_not_of("0123456789.") != string::npos) continue; if (best.empty() || Compare(v, ver) > 0) { best = f; ver = v; } }
    return best;
}

inline string Marked(const fs::path& d) { string v; std::ifstream(d / "x2-version.txt") >> v; return v.empty() ? "Old version" : v; }

// tModLoader reads which mods are on from a list of names in its own Mods folder.
inline nlohmann::json Enabled(const fs::path& mods) { std::ifstream f(mods / "enabled.json"); auto j = nlohmann::json::parse(f, nullptr, false); return j.is_array() ? j : nlohmann::json::array(); }
inline void Enable(const fs::path& mods, const string& name, bool on) {
    auto j = Enabled(mods), n = nlohmann::json::array(); for (auto& m : j) if (m != name) n.push_back(m); if (on) n.push_back(name);
    fs::path tmp = mods / "enabled.json.x2new"; std::ofstream f(tmp); f << n.dump(2); f.close(); if (!f) throw std::runtime_error("Couldn't write to the tModLoader mods folder."); std::error_code e; fs::rename(tmp, mods / "enabled.json", e); if (e) throw std::runtime_error("Couldn't change the tModLoader mod list. Close the game and try again.");
}

inline State Look(const Item& it) {
    State s; string k = it["kind"]; s.offer = it["version"];
    if (k == "bepinex") {
        if (!FindGame(it["steam"], s)) return s; s.found = true; s.target = s.dir / it["dll"]; s.get = !it["url"].empty(); if (!s.get) s.source = Home / "files" / it["file"];
        bool own = !it["dll"].starts_with("BepInEx/"); s.on = Exists(s.target) && (!own || Ours(s.target, it["name"])); s.installed = (s.on || Exists(Off(s.target))) && (own || Exists(s.dir / "winhttp.dll")); if (s.installed) s.have = FileVersion(s.on ? s.target : Off(s.target)); s.running = Running(s.dir);
    } else if (k == "ue4ss") {
        if (!FindGame(it["steam"], s)) return s; s.found = true; s.target = s.dir / it["mod"] / "enabled.txt"; s.installed = Exists(s.dir / it["mod"] / "Scripts" / "main.lua"); s.on = Exists(s.target); s.source = Home / "files" / it["file"]; if (s.installed) s.have = Marked(s.dir / it["mod"]); s.running = Running(s.dir);
    } else if (k == "overlay") {
        if (!FindGame(it["steam"], s)) return s; s.found = true; s.get = true; s.target = Local / it["exe"]; s.installed = Exists(s.target); if (s.installed) s.have = Marked(s.target.parent_path()); s.on = !Exists(Home / (it.id + ".off")); s.running = Running(s.dir);
    } else if (k == "proxy") {
        if (!FindGame(it["steam"], s)) return s; s.found = s.get = true; s.target = s.dir / it["dll"]; fs::path off = s.dir / (it["name"] + ".off"); s.on = Ours(s.target, it["name"]); s.installed = s.on || Exists(off); if (s.installed) s.have = FileVersion(s.on ? s.target : off); s.running = Running(s.dir);
    } else if (k == "folder") {
        if (!FindGame(it["steam"], s)) return s; s.found = true; s.source = Home / "files" / it["file"]; s.target = s.dir / fs::path(it["mod"]).make_preferred(); s.on = Exists(s.target); s.installed = s.on || Exists(Parked(s.target)); if (s.installed) s.have = Marked(s.on ? s.target : Parked(s.target)); s.running = Running(s.dir);
    } else if (k == "tmod") {
        if (!FindGame(it["steam"], s)) return s; s.found = true; s.source = Home / "files" / it["file"]; s.target = Documents / "My Games" / "Terraria" / "tModLoader" / "Mods" / (it["name"] + ".tmod"); s.installed = Exists(s.target); s.running = Running(s.dir);
        if (s.installed) { auto j = Enabled(s.target.parent_path()); s.on = std::find(j.begin(), j.end(), it["name"]) != j.end(); std::ifstream(Home / "versions" / (it.id + ".txt")) >> s.have; if (s.have.empty()) s.have = "Old version"; }
    } else if (k == "jar") {
        s.source = Home / "files" / it["file"]; string pre = it["prefix"], need = it["needs"];
        for (auto& i : Instances) {
            if (i.version != it["minecraft"] || !i.loader.starts_with(it["loader"])) continue;
            Profile p{ i.name, i.dir }; p.needs = need.empty();
            for (auto& f : List(i.dir / "mods")) {
                string n = U(f.filename()), l = Low(n); bool off = l.ends_with(".jar.disabled"); if (!off && !l.ends_with(".jar")) continue; if (!need.empty() && !off && l.starts_with(need)) p.needs = true;
                if (!Starts(n, pre) || !isdigit((unsigned char)n[pre.size()])) continue; string v = n.substr(pre.size(), n.size() - pre.size() - (off ? 13 : 4)); if (p.jar.empty() || Compare(v, p.have) > 0) { p.jar = f; p.have = v; p.on = !off; }
            }
            s.profiles.push_back(p);
        }
        std::stable_sort(s.profiles.begin(), s.profiles.end(), [](auto& a, auto& b) { return std::pair(!a.jar.empty(), a.needs) > std::pair(!b.jar.empty(), b.needs); }); s.found = !s.profiles.empty();
    } else if (k == "zip") {
        s.dir = Home / "games" / fs::path(it["exe"]).begin()->wstring(); s.target = Home / "games" / it["exe"]; string v1, v2; fs::path a = Newest(Downloads, it["zip"], v1), b = Newest(Home / "files", it["zip"], v2); bool d = !a.empty() && (b.empty() || Compare(v1, v2) >= 0);
        s.source = d ? a : b; s.offer = d ? v1 : v2; if (!it["url"].empty() && Compare(it["version"], s.offer) > 0) { s.get = true; s.source.clear(); s.offer = it["version"]; } s.installed = s.on = Exists(s.target) && Exists(s.dir / "x2-version.txt"); if (s.installed) std::ifstream(s.dir / "x2-version.txt") >> s.have; s.found = s.installed || s.get || !s.source.empty(); s.running = s.installed && Running(s.dir);
    }
    return s;
}

struct Job {
    std::atomic<bool> busy{ false }, bad{ false }; std::atomic<float> part{ 0 }; std::mutex m; string id, text;
    void Say(const string& i, const string& t, bool b = false) { std::lock_guard g(m); id = i; text = t; bad = b; }
    string Text(const string& i) { std::lock_guard g(m); return id == i ? text : ""; }
};
inline Job J;
inline std::atomic<bool> Stop{ false };
fs::path Fetch(const Item& it);

inline std::runtime_error Fail(const string& what, std::error_code e) { return std::runtime_error(what + (e.value() == ERROR_SHARING_VIOLATION || e.value() == ERROR_LOCK_VIOLATION ? " It's in use, so close the game and try again." : e.value() == ERROR_ACCESS_DENIED ? " Windows blocked it. If the game is open, close it and try again." : " (" + U(W(e.message())) + ")")); }
inline void Move(const fs::path& a, const fs::path& b) { std::error_code e; fs::rename(a, b, e); if (e) throw Fail("Couldn't change " + U(a.filename()) + ".", e); }

inline void Unzip(const fs::path& zip, const fs::path& to, std::function<bool(const string&)> keep = {}) {
    FILE* f = _wfopen(zip.c_str(), L"rb"); if (!f) throw std::runtime_error("Couldn't open " + U(zip.filename()) + ".");
    mz_zip_archive z{}; struct Close { FILE* f; mz_zip_archive* z; ~Close() { mz_zip_reader_end(z); fclose(f); } } c{ f, &z };
    if (!mz_zip_reader_init_cfile(&z, f, 0, 0)) throw std::runtime_error(U(zip.filename()) + " is broken or didn't finish downloading.");
    mz_uint n = mz_zip_reader_get_num_files(&z); unsigned long long all = 0, done = 0; mz_zip_archive_file_stat st;
    for (mz_uint i = 0; i < n; i++) if (mz_zip_reader_file_stat(&z, i, &st)) all += st.m_uncomp_size;
    std::error_code e; fs::create_directories(to, e); ULARGE_INTEGER room; if (GetDiskFreeSpaceExW(to.c_str(), &room, nullptr, nullptr) && room.QuadPart < all + (50ull << 20)) throw std::runtime_error("Not enough space. It needs " + std::to_string(all >> 20) + " MB and you have " + std::to_string(room.QuadPart >> 20) + " MB free.");
    for (mz_uint i = 0; i < n; i++) {
        if (!mz_zip_reader_file_stat(&z, i, &st)) throw std::runtime_error(U(zip.filename()) + " is broken."); string name = st.m_filename; if (name.ends_with("/")) continue;
        if (name.find("..") != string::npos || name.find(':') != string::npos || name[0] == '/') throw std::runtime_error("Bad file name in " + U(zip.filename()) + ".");
        fs::path out = to / fs::path(W(name)).make_preferred(); if (keep && Exists(out) && keep(Low(name))) continue;
        fs::create_directories(out.parent_path(), e); if (e) throw Fail("Couldn't make " + U(out.parent_path().filename()) + ".", e);
        // Written beside the old file first, so a locked or failed file never leaves a half written one.
        fs::path tmp = out.wstring() + L".x2new"; FILE* o = _wfopen(tmp.c_str(), L"wb"); if (!o) throw Fail("Couldn't write " + U(out.filename()) + ".", { (int)GetLastError(), std::system_category() });
        struct Sink { FILE* o; unsigned long long base, all; } sink{ o, done, all };
        mz_bool ok = mz_zip_reader_extract_to_callback(&z, i, [](void* p, mz_uint64 at, const void* b, size_t l) -> size_t { auto* s = (Sink*)p; J.part = s->all ? (float)((double)(s->base + at + l) / s->all) : 0; return fwrite(b, 1, l, s->o); }, &sink, 0);
        ok = !fclose(o) && ok; if (!ok) { fs::remove(tmp, e); throw std::runtime_error(U(zip.filename()) + " is broken, or the disk filled up."); }
        fs::rename(tmp, out, e); if (e) { std::error_code x = e; fs::remove(tmp, e); throw Fail("Couldn't replace " + U(out.filename()) + ".", x); } done += st.m_uncomp_size;
    }
}

inline string Install(const Item& it, const State& s) {
    string k = it["kind"]; std::error_code e;
    if (s.running) throw std::runtime_error("Close " + (it["steam"].empty() ? it["name"] : it["game"]) + " first.");
    if (k == "bepinex") { if (!s.on && Exists(s.target)) throw std::runtime_error("Another mod already uses " + U(s.target.filename()) + " in " + it["game"] + ". Take that out first."); fs::path z = s.get ? Fetch(it) : s.source; J.part = 0; J.Say(it.id, "Installing..."); Unzip(z, s.dir, [](auto& n) { return n.starts_with("bepinex/config/"); }); if (s.get) fs::remove(z, e); fs::remove(Off(s.target), e); return it["name"] + " " + it["version"] + " is in. Press Play."; }
    if (k == "overlay") { if (Running(s.target.parent_path())) throw std::runtime_error("Close the " + it["name"] + " menu first."); fs::path z = Fetch(it); Unzip(z, s.target.parent_path()); fs::remove(z, e); return it["name"] + " is in. Press Play."; }
    if (k == "proxy") {
        fs::path real = s.dir / it["real"], off = s.dir / (it["name"] + ".off"), old = it["old"].empty() ? fs::path() : Local / it["old"], tmp = Home / "backup" / it.id;
        if (!old.empty() && Running(old)) throw std::runtime_error("Close the old " + it["name"] + " menu first.");
        if (!Exists(s.target) && !Exists(real)) throw std::runtime_error(it["dll"] + " is missing from the game. In Steam, right click the game, Properties, Installed Files, and verify them.");
        if (s.on && !Exists(real)) throw std::runtime_error(it["real"] + " is missing from the game. Verify the game's files in Steam, then install again.");
        fs::path z = Fetch(it); fs::remove_all(tmp, e); fs::create_directories(tmp, e); Unzip(z, tmp); fs::remove(z, e); bool swap = !s.on && Exists(s.target);
        fs::path fresh = s.dir / (it["name"] + ".x2new"); fs::copy_file(tmp / it["dll"], fresh, fs::copy_options::overwrite_existing, e); if (e) throw Fail("Couldn't write to the game folder.", e);
        if (swap) Move(s.target, real); try { Move(fresh, s.target); } catch (...) { if (swap) fs::rename(real, s.target, e); fs::remove(fresh, e); throw; }
        fs::remove(off, e); fs::remove_all(tmp, e); if (!old.empty()) fs::remove_all(old, e); return it["name"] + " is in. Press Play.";
    }
    if (k == "folder") {
        if (string l = it["loader"]; !l.empty() && !Exists(s.dir / W(it["run"]))) {
            Unzip(Home / "files" / l, s.dir); string c = it["copy"]; size_t q = c.find('|');
            // Without its own copy of this file the mod loader quits on the first start and asks to be started again.
            if (q != string::npos) { fs::copy_file(s.dir / W(c.substr(0, q)), s.dir / W(c.substr(q + 1)), fs::copy_options::overwrite_existing, e); if (e) throw Fail("Couldn't set up the mod loader.", e); }
        }
        if (!s.on && Exists(Parked(s.target))) Move(Parked(s.target), s.target); Unzip(s.source, s.dir); fs::remove_all(Parked(s.target), e); return it["name"] + " is in. Press Play.";
    }
    if (k == "ue4ss") {
        fs::path bin = (s.dir / it["mod"]).parent_path().parent_path().parent_path();
        if (!Exists(bin / "ue4ss" / "UE4SS.dll") && (Exists(bin / "UE4SS.dll") || Exists(bin / "dwmapi.dll"))) throw std::runtime_error(it["game"] + " already has another mod loader in it. Take that out first.");
        string ours = Low(it["mod"]) + "/"; Unzip(s.source, s.dir, [ours](auto& n) { return !n.starts_with(ours); }); fs::remove(Off(s.target), e); return it["name"] + " " + it["version"] + " is in. Press Play.";
    }
    if (k == "tmod") {
        fs::path mods = s.target.parent_path(), tmp = s.target.wstring() + L".x2new"; fs::create_directories(mods, e); fs::copy_file(s.source, tmp, fs::copy_options::overwrite_existing, e); if (e) throw Fail("Couldn't copy the mod.", e);
        Move(tmp, s.target); Enable(mods, it["name"], true); fs::create_directories(Home / "versions", e); std::ofstream(Home / "versions" / (it.id + ".txt")) << it["version"]; return it["name"] + " " + it["version"] + " is in. Press Play.";
    }
    if (k == "zip") { fs::path z = s.get ? Fetch(it) : s.source; J.part = 0; J.Say(it.id, "Installing..."); fs::remove(s.dir / "x2-version.txt", e); Unzip(z, Home / "games"); if (s.get) fs::remove(z, e); std::ofstream(s.dir / "x2-version.txt") << s.offer; return it["name"] + " " + s.offer + " is ready. Press Play."; }
    const Profile& p = s.profiles[s.pick]; fs::path mods = p.dir / "mods", tmp = mods / (it["file"] + ".x2new"), bak = Home / "backup" / it.id; fs::create_directories(mods, e); fs::create_directories(bak, e);
    fs::copy_file(s.source, tmp, fs::copy_options::overwrite_existing, e); if (e) throw Fail("Couldn't copy the mod into " + p.name + ".", e);
    string pre = it["prefix"];
    for (auto& f : List(mods)) {
        string n = U(f.filename()), l = Low(n); if (f == tmp || !Starts(n, pre) || !isdigit((unsigned char)n[pre.size()]) || (!l.ends_with(".jar") && !l.ends_with(".jar.disabled"))) continue;
        fs::copy_file(f, bak / f.filename(), fs::copy_options::overwrite_existing, e); if (!e) fs::remove(f, e); if (e) { std::error_code x = e; fs::remove(tmp, e); throw Fail("Couldn't take out " + n + ".", x); }
    }
    Move(tmp, mods / it["file"]); return it["name"] + " " + it["version"] + " is in " + p.name + (p.jar.empty() ? "." : ". The old jar is in the launcher's backup folder.");
}

inline string Switch(const Item& it, const State& s, bool on) {
    string k = it["kind"]; string say = it["name"] + (on ? " is on." : " is off, the game starts normal.");
    if (k == "overlay") { if (on) { std::error_code e; fs::remove(Home / (it.id + ".off"), e); } else std::ofstream(Home / (it.id + ".off")) << "off"; return say; }
    if (s.running) throw std::runtime_error("Close " + it["game"] + " first.");
    if (k == "tmod") { Enable(s.target.parent_path(), it["name"], on); return say; }
    if (k == "proxy") {
        fs::path real = s.dir / it["real"], off = s.dir / (it["name"] + ".off"), from = on ? s.target : real; if (!Exists(from)) throw std::runtime_error("The game's own " + it["dll"] + " is missing. Verify the game's files in Steam.");
        if (on) { Move(s.target, real); Move(off, s.target); } else { Move(s.target, off); Move(real, s.target); } return say;
    }
    if (k == "folder") { on ? Move(Parked(s.target), s.target) : Move(s.target, Parked(s.target)); return say; }
    if (k == "jar") { const Profile& p = s.profiles[s.pick]; string n = U(p.jar); Move(p.jar, on ? W(n.substr(0, n.size() - 9)) : p.jar.wstring() + L".disabled"); return it["name"] + (on ? " is on in " : " is off in ") + p.name + "."; }
    if (k == "ue4ss" && on && !Exists(Off(s.target))) { std::ofstream(s.target) << "1"; return say; }
    if (on && Exists(s.target)) throw std::runtime_error("Another mod already uses " + U(s.target.filename()) + " in " + it["game"] + ". Take that out first.");
    on ? Move(Off(s.target), s.target) : Move(s.target, Off(s.target)); return say;
}

inline void Open(const wstring& what, const wstring& args = L"", const fs::path& dir = {}, const string& err = "") { if ((INT_PTR)ShellExecuteW(nullptr, L"open", what.c_str(), args.empty() ? nullptr : args.c_str(), dir.empty() ? nullptr : dir.c_str(), SW_SHOWNORMAL) <= 32) throw std::runtime_error(err); }

inline string Play(const Item& it, const State& s) {
    string k = it["kind"]; if (s.running) throw std::runtime_error((it["steam"].empty() ? it["name"] : it["game"]) + " is already running.");
    if (k == "overlay" && s.on && s.installed) {
        if (!Running(s.target.parent_path())) Open(s.target.wstring(), L"", s.target.parent_path(), it["name"] + " didn't start.");
        Open((SteamDir / "steam.exe").wstring(), it["args"].empty() ? L"steam://rungameid/" + W(s.appid) : L"-applaunch " + W(s.appid) + L" " + W(it["args"]), {}, "Steam didn't open."); return "Starting " + it["game"] + ". Insert hides or shows the menu.";
    }
    if (string x = it["run"]; !x.empty() && s.on && s.installed) { Open((s.dir / W(x)).wstring(), L"", s.dir, it["game"] + " didn't start."); return "Starting " + it["game"] + " with " + it["name"] + "."; }
    if (!s.appid.empty()) { Open((SteamDir / "steam.exe").wstring(), L"steam://rungameid/" + W(s.appid), {}, "Steam didn't open."); return "Starting " + it["game"] + (s.installed && s.on ? " with " + it["name"] + "." : "."); }
    if (k == "jar") {
        fs::path cf = Local / "Programs" / "CurseForge Windows" / "CurseForge.exe"; Open(Exists(cf) ? cf.wstring() : L"curseforge://", L"", {}, "CurseForge didn't open. Open it yourself and play " + s.profiles[s.pick].name + "."); return "CurseForge is opening. Press Play on " + s.profiles[s.pick].name + ".";
    }
    Open(s.target.wstring(), L"", s.target.parent_path(), it["name"] + " didn't start."); return "Starting " + it["name"] + ".";
}

inline string Remove(const Item& it, const State& s) {
    if (s.running) throw std::runtime_error("Close " + it["name"] + " first.");
    std::error_code e; fs::remove_all(s.dir, e); if (e) throw Fail("Couldn't remove all of it.", e); return it["name"] + " is uninstalled. You can install it again any time.";
}
