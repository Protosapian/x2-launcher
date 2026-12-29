#pragma once
#define VERSION_FUNCTIONS F(GetFileVersionInfoA) F(GetFileVersionInfoByHandle) F(GetFileVersionInfoExA) F(GetFileVersionInfoExW) F(GetFileVersionInfoSizeA) F(GetFileVersionInfoSizeExA) F(GetFileVersionInfoSizeExW) F(GetFileVersionInfoSizeW) F(GetFileVersionInfoW) F(VerFindFileA) F(VerFindFileW) F(VerInstallFileA) F(VerInstallFileW) F(VerLanguageNameA) F(VerLanguageNameW) F(VerQueryValueA) F(VerQueryValueW)
#define F(n) extern "C" { FARPROC real_##n; __attribute__((naked)) void fwd_##n() { asm("jmp *_real_" #n); } }
VERSION_FUNCTIONS
#undef F
inline void LoadRealVersion() {
    wchar_t path[MAX_PATH]; GetSystemDirectoryW(path, MAX_PATH); wcscat(path, L"\\version.dll"); HMODULE m = LoadLibraryW(path);
#define F(n) real_##n = GetProcAddress(m, #n);
    VERSION_FUNCTIONS
#undef F
}
