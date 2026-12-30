#pragma once
#include <windows.h>
#include "forwards.h"

#define X(n) #n,
static const char* const kNames[] = { FORWARDS(X) };
#undef X
extern "C" void* g_real[sizeof(kNames) / sizeof(*kNames)] = {};

static INT_PTR WINAPI Missing() { return 0; }

extern "C" void load_real()
{
    wchar_t path[MAX_PATH];
    GetSystemDirectoryW(path, MAX_PATH);
    lstrcatW(path, L"\\dbghelp.dll");
    HMODULE real = LoadLibraryW(path);
    for (size_t n = 0; n < sizeof(kNames) / sizeof(*kNames); n++)
    {
        void* f = real ? (void*)GetProcAddress(real, kNames[n]) : nullptr;
        g_real[n] = f ? f : (void*)Missing;
    }
}

inline bool PatchImport(HMODULE module, const char* dll, const char* name, void* to, void** old)
{
    auto base = (BYTE*)module;
    auto nt = (IMAGE_NT_HEADERS64*)(base + ((IMAGE_DOS_HEADER*)base)->e_lfanew);
    auto dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
    for (auto d = (IMAGE_IMPORT_DESCRIPTOR*)(base + dir.VirtualAddress); d->Name; d++)
    {
        if (lstrcmpiA((char*)base + d->Name, dll) || !d->OriginalFirstThunk)
            continue;
        auto names = (IMAGE_THUNK_DATA64*)(base + d->OriginalFirstThunk), slots = (IMAGE_THUNK_DATA64*)(base + d->FirstThunk);
        for (; names->u1.AddressOfData; names++, slots++)
        {
            if (IMAGE_SNAP_BY_ORDINAL64(names->u1.Ordinal) || lstrcmpA((char*)((IMAGE_IMPORT_BY_NAME*)(base + names->u1.AddressOfData))->Name, name))
                continue;
            DWORD was;
            if (!VirtualProtect(slots, 8, PAGE_READWRITE, &was))
                return false;
            *old = (void*)slots->u1.Function;
            slots->u1.Function = (ULONGLONG)to;
            VirtualProtect(slots, 8, was, &was);
            return true;
        }
    }
    return false;
}
