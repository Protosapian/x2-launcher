#pragma once
#include "state.h"
#include "miniz.h"

struct PatchHead { char magic[4]; uint32_t oldSize, oldCrc, newSize, newCrc, ctrlSize, ctrlPacked, diffSize, diffPacked, extraSize, extraPacked; };

inline std::vector<uint8_t> ReadWhole(const std::wstring& path) {
    std::vector<uint8_t> r; HANDLE f = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr); if (f == INVALID_HANDLE_VALUE) return r;
    DWORD n = GetFileSize(f, nullptr), got = 0; r.resize(n); if (!ReadFile(f, r.data(), n, &got, nullptr) || got != n) r.clear(); CloseHandle(f); return r;
}

inline std::vector<uint8_t> Unpack(const uint8_t*& p, uint32_t packed, uint32_t size) {
    std::vector<uint8_t> r(size); mz_ulong n = size; if (mz_uncompress(r.data(), &n, p, packed) != MZ_OK || n != size) r.clear(); p += packed; return r;
}

inline bool ApplyPatch(const std::vector<uint8_t>& old, const uint8_t* p, std::vector<uint8_t>& out) {
    PatchHead h; memcpy(&h, p, sizeof h); p += sizeof h;
    if (old.size() != h.oldSize || mz_crc32(MZ_CRC32_INIT, old.data(), old.size()) != h.oldCrc) return false;
    auto ctrl = Unpack(p, h.ctrlPacked, h.ctrlSize), diff = Unpack(p, h.diffPacked, h.diffSize), extra = Unpack(p, h.extraPacked, h.extraSize);
    out.resize(h.newSize); size_t at = 0, from = 0, d = 0, e = 0;
    for (size_t i = 0; i + 12 <= ctrl.size(); i += 12) {
        int32_t c[3]; memcpy(c, &ctrl[i], 12);
        if (at + c[0] + c[1] > out.size() || from + c[0] > old.size() || d + c[0] > diff.size() || e + c[1] > extra.size()) return false;
        for (int k = 0; k < c[0]; k++) out[at + k] = old[from + k] + diff[d + k];
        at += c[0]; from += c[0]; d += c[0];
        if (c[1]) memcpy(&out[at], &extra[e], c[1]);
        at += c[1]; e += c[1]; from += c[2];
    }
    return at == out.size() && mz_crc32(MZ_CRC32_INIT, out.data(), out.size()) == h.newCrc;
}

inline std::string FileStamp(const std::wstring& path) {
    WIN32_FILE_ATTRIBUTE_DATA a; if (!GetFileAttributesExW(path.c_str(), GetFileExInfoStandard, &a)) return "";
    char t[80]; snprintf(t, 80, "%lu.%lu.%lu", a.nFileSizeLow, a.ftLastWriteTime.dwHighDateTime, a.ftLastWriteTime.dwLowDateTime); return t;
}

inline bool PrepareData(const std::wstring& original, const std::wstring& patched, const uint8_t* patch) {
    PatchHead h; memcpy(&h, patch, sizeof h);
    std::wstring stampFile = patched + L".txt"; std::string want = FileStamp(original) + " " + std::to_string(h.newCrc), have, made;
    { std::ifstream f(stampFile.c_str()); std::getline(f, have); std::getline(f, made); }
    if (have == want && !made.empty() && FileStamp(patched) == made) return true;
    std::vector<uint8_t> out; if (!ApplyPatch(ReadWhole(original), patch, out)) return false;
    HANDLE f = CreateFileW(patched.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr); if (f == INVALID_HANDLE_VALUE) return false;
    DWORD n = 0; bool ok = WriteFile(f, out.data(), out.size(), &n, nullptr) && n == out.size(); CloseHandle(f);
    if (ok) std::ofstream(stampFile.c_str()) << want << "\n" << FileStamp(patched) << "\n";
    return ok;
}
