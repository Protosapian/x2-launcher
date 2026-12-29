#pragma once
#include "core.h"
#include <bcrypt.h>
#include <winhttp.h>

static const unsigned char PUBLIC_KEY[64] = {
    0x08, 0x10, 0x6b, 0x7d, 0xd3, 0xa6, 0x11, 0xb4, 0xcb, 0xda, 0xf6, 0xfc, 0x70, 0x9e, 0xa0, 0xc6,
    0x0b, 0x05, 0xf1, 0x3b, 0x45, 0xd7, 0xcb, 0xe5, 0xe8, 0x16, 0x00, 0x8c, 0x75, 0x49, 0x1c, 0x60,
    0x5f, 0x17, 0x40, 0x99, 0x07, 0x38, 0x9b, 0x6a, 0xfe, 0xe6, 0x59, 0xbe, 0xf9, 0x79, 0x13, 0xbd,
    0x5d, 0x1a, 0x0d, 0xe9, 0xb6, 0x0c, 0xd3, 0x53, 0xaa, 0xa2, 0xd9, 0xc0, 0x55, 0x9d, 0xa1, 0x7b,
};

struct NewFile { string hash, path; };
struct Update { int number = 0; string url; vector<string> news; vector<NewFile> files; };

inline string Get(const string& url, size_t limit, std::function<void(size_t)> step = {}) {
    wstring u = W(url), host(256, 0), path(2048, 0); URL_COMPONENTS c{ sizeof c }; c.lpszHostName = host.data(); c.dwHostNameLength = 256; c.lpszUrlPath = path.data(); c.dwUrlPathLength = 2048;
    if (!WinHttpCrackUrl(u.c_str(), 0, 0, &c)) throw std::runtime_error("The update link is broken.");
    struct Handle { HINTERNET h; ~Handle() { if (h) WinHttpCloseHandle(h); } };
    Handle s{ WinHttpOpen(L"x2-launcher", WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, nullptr, nullptr, 0) }; WinHttpSetTimeouts(s.h, 8000, 8000, 15000, 20000);
    Handle n{ WinHttpConnect(s.h, host.c_str(), c.nPort, 0) }, r{ WinHttpOpenRequest(n.h, L"GET", path.c_str(), nullptr, nullptr, nullptr, c.nScheme == INTERNET_SCHEME_HTTPS ? WINHTTP_FLAG_SECURE : 0) };
    DWORD code = 0, l = sizeof code, k; if (!WinHttpSendRequest(r.h, nullptr, 0, nullptr, 0, 0, 0) || !WinHttpReceiveResponse(r.h, nullptr) || !WinHttpQueryHeaders(r.h, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, nullptr, &code, &l, nullptr) || code != 200) throw std::runtime_error("Couldn't download it. Check your internet and try again.");
    string b; char t[65536]; do { if (!WinHttpReadData(r.h, t, sizeof t, &k)) throw std::runtime_error("The download got cut off. Try again."); b.append(t, k); if (b.size() > limit) throw std::runtime_error("The file is too big."); if (step) step(b.size()); } while (k);
    return b;
}

inline string Sha(const string& d) { unsigned char h[32]; BCRYPT_ALG_HANDLE a; BCRYPT_HASH_HANDLE k; if (BCryptOpenAlgorithmProvider(&a, BCRYPT_SHA256_ALGORITHM, nullptr, 0)) throw std::runtime_error("Windows couldn't check the update."); BCryptCreateHash(a, &k, nullptr, 0, nullptr, 0, 0); BCryptHashData(k, (PUCHAR)d.data(), (ULONG)d.size(), 0); BCryptFinishHash(k, h, 32, 0); BCryptDestroyHash(k); BCryptCloseAlgorithmProvider(a, 0); return string((char*)h, 32); }
inline string Hex(const string& s) { string r; char t[3]; for (unsigned char c : s) { snprintf(t, 3, "%02x", c); r += t; } return r; }
inline string Slurp(const fs::path& p) { std::ifstream f(p, std::ios::binary); return string((std::istreambuf_iterator<char>(f)), {}); }

inline bool Signed(const string& data, const string& sig) {
    if (sig.size() != 64) return false; struct { BCRYPT_ECCKEY_BLOB h; unsigned char k[64]; } b{ { BCRYPT_ECDSA_PUBLIC_P256_MAGIC, 32 } }; memcpy(b.k, PUBLIC_KEY, 64);
    BCRYPT_ALG_HANDLE a; BCRYPT_KEY_HANDLE k; if (BCryptOpenAlgorithmProvider(&a, BCRYPT_ECDSA_P256_ALGORITHM, nullptr, 0)) return false; bool ok = false; string h = Sha(data);
    if (!BCryptImportKeyPair(a, nullptr, BCRYPT_ECCPUBLIC_BLOB, &k, (PUCHAR)&b, sizeof b, 0)) { ok = !BCryptVerifySignature(k, nullptr, (PUCHAR)h.data(), 32, (PUCHAR)sig.data(), 64, 0); BCryptDestroyKey(k); }
    BCryptCloseAlgorithmProvider(a, 0); return ok;
}

inline int Current() { int n = 0; std::ifstream(Home / "update-number.txt") >> n; return n; }

inline Update Check() {
    Update u; std::ifstream(Home / "update-url.txt") >> u.url; if (u.url.empty()) return {}; if (u.url.back() != '/') u.url += '/';
    string m = Get(u.url + "update.txt", 1 << 20), sig = Get(u.url + "update.sig", 4096); if (!Signed(m, sig)) return {};
    std::stringstream s(m); string l;
    while (std::getline(s, l)) {
        size_t q = l.find('='); if (q == string::npos) continue; string k = l.substr(0, q), v = l.substr(q + 1);
        if (k == "number") u.number = atoi(v.c_str()); if (k == "news") u.news.push_back(v);
        if (k == "file" && v.size() > 65) { string p = v.substr(65); if (p.find("..") != string::npos || p.find(':') != string::npos || p[0] == '/' || p[0] == '\\') return {}; u.files.push_back({ v.substr(0, 64), p }); }
    }
    // An old signed list served again would put old versions back, so the number has to go up.
    if (u.number <= Current()) return {}; return u;
}

inline string Escaped(const string& p) { string r; char t[4]; for (unsigned char c : p) if (isalnum(c) || strchr("-_./", c)) r += c; else { snprintf(t, 4, "%%%02X", c); r += t; } return r; }

inline void Apply(const Update& u) {
    fs::path tmp = Home / "update"; std::error_code e; fs::remove_all(tmp, e); vector<NewFile> need; for (auto& f : u.files) if (Hex(Sha(Slurp(Home / W(f.path)))) != f.hash) need.push_back(f);
    for (size_t i = 0; i < need.size(); i++) {
        J.part = (i + .5f) / need.size(); string d = Get(u.url + Escaped(need[i].path), 200u << 20); if (Hex(Sha(d)) != need[i].hash) throw std::runtime_error("The new files aren't all online yet. Try again in 5 minutes.");
        fs::path o = tmp / W(need[i].path); fs::create_directories(o.parent_path(), e); std::ofstream f(o, std::ios::binary); f.write(d.data(), d.size()); f.close(); if (!f) throw std::runtime_error("Couldn't save the update. Check your free space.");
    }
    vector<string> old; for (auto& i : Items) if (string f = i["file"]; !f.empty()) old.push_back(f);
    std::stable_partition(need.begin(), need.end(), [](auto& f) { return Low(f.path) != "x2.exe"; });
    for (auto& f : need) {
        fs::path to = Home / W(f.path); fs::create_directories(to.parent_path(), e);
        // Windows won't overwrite a running program but does let it be renamed.
        if (Low(f.path) == "x2.exe") { fs::remove(Home / "x2-old.exe", e); Move(to, Home / "x2-old.exe"); }
        fs::rename(tmp / W(f.path), to, e); if (e) { std::error_code x = e, y; if (Low(f.path) == "x2.exe") fs::rename(Home / "x2-old.exe", to, y); throw Fail("Couldn't put in " + f.path + ".", x); }
    }
    std::ofstream(Home / "update-number.txt") << u.number; fs::remove_all(tmp, e);
    auto now = LoadItems(Home / "library.txt"); for (auto& f : old) if (std::none_of(now.begin(), now.end(), [&](auto& i) { return i["file"] == f; })) fs::remove(Home / "files" / W(f), e);
}

inline string ShaFile(const fs::path& p) {
    unsigned char h[32]; BCRYPT_ALG_HANDLE a; BCRYPT_HASH_HANDLE k; if (BCryptOpenAlgorithmProvider(&a, BCRYPT_SHA256_ALGORITHM, nullptr, 0)) throw std::runtime_error("Windows couldn't check the download."); BCryptCreateHash(a, &k, nullptr, 0, nullptr, 0, 0);
    std::ifstream f(p, std::ios::binary); vector<char> b(1 << 20); while (f.read(b.data(), b.size()), f.gcount()) BCryptHashData(k, (PUCHAR)b.data(), (ULONG)f.gcount(), 0);
    BCryptFinishHash(k, h, 32, 0); BCryptDestroyHash(k); BCryptCloseAlgorithmProvider(a, 0); return Hex(string((char*)h, 32));
}

// GitHub refuses files over 100 MB, so games are cut into pieces. Whole pieces stay on disk, so a cut off download carries on from there.
inline fs::path Fetch(const Item& it) {
    string url = it["url"]; unsigned long long size = std::stoull(it["size"]), piece = std::stoull(it["piece"]), at = 0; std::error_code e;
    fs::path to = Home / "games" / W(url.substr(url.rfind('/') + 1) + ".part"); fs::create_directories(to.parent_path(), e); J.Say(it.id, "Downloading " + std::to_string((size + 0xfffff) >> 20) + " MB...");
    if (Exists(to)) { at = std::min<unsigned long long>(fs::file_size(to, e), size); if (at < size) { at = at / piece * piece; } fs::resize_file(to, at, e); }
    ULARGE_INTEGER room; if (GetDiskFreeSpaceExW(to.parent_path().c_str(), &room, nullptr, nullptr) && room.QuadPart < size - at + (50ull << 20)) throw std::runtime_error("Not enough space for the download. It needs " + std::to_string(size >> 20) + " MB.");
    while (at < size) {
        char n[8]; snprintf(n, 8, ".%03d", (int)(at / piece + 1)); string d = Get(url + n, piece, [&](size_t got) { J.part = (float)((double)(at + got) / size); if (Stop) throw std::runtime_error("Stopped."); });
        if (d.size() != std::min(piece, size - at)) throw std::runtime_error("The download got cut off. Try again.");
        std::ofstream f(to, std::ios::binary | std::ios::app); f.write(d.data(), d.size()); f.close(); if (!f) throw std::runtime_error("Couldn't save the download. Check your free space."); at += d.size();
    }
    if (ShaFile(to) != it["sha"]) { fs::remove(to, e); throw std::runtime_error("The download came out broken. Try again."); }
    return to;
}
