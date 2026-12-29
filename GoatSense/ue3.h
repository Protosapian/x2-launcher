#pragma once
#include <windows.h>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <string>
#include <unordered_map>
#include <vector>

struct Vec
{
    float x = 0, y = 0, z = 0;
    Vec operator+(Vec o) const { return { x + o.x, y + o.y, z + o.z }; }
    Vec operator-(Vec o) const { return { x - o.x, y - o.y, z - o.z }; }
    Vec operator*(float s) const { return { x * s, y * s, z * s }; }
    float Dot(Vec o) const { return x * o.x + y * o.y + z * o.z; }
    float Length() const { return sqrtf(Dot(*this)); }
    Vec Unit() const { float l = Length(); return l > 0.001f ? *this * (1 / l) : Vec{}; }
};

struct Rot
{
    int pitch = 0, yaw = 0, roll = 0;
    void Axes(Vec& f, Vec& r, Vec& u) const
    {
        const float k = 3.14159265f / 32768;
        float sp = sinf(pitch * k), cp = cosf(pitch * k), sy = sinf(yaw * k), cy = cosf(yaw * k), sr = sinf(roll * k), cr = cosf(roll * k);
        f = { cp * cy, cp * sy, sp };
        r = { sr * sp * cy - cr * sy, sr * sp * sy + cr * cy, -sr * cp };
        u = { -(cr * sp * cy + sr * sy), cy * sr - cr * sp * sy, cr * cp };
    }
};

struct WideString
{
    const wchar_t* data;
    int count, max;
    WideString(const std::wstring& s) : data(s.c_str()), count((int)s.size() + 1), max(count) {}
};

template <class T> struct Array { T* data; int count, max; };

// Offsets are from the last version of the game, May 25 2016, which is what RightVersion checks for.
namespace at
{
    const uint32_t BuildTime = 1464861605, Objects = 0x2b9fc68, Names = 0x2b5d940;
    const int ProcessEvent = 68;
    const int Flags = 0x08, Outer = 0x28, Name = 0x2c, Class = 0x34;
    const int Next = 0x3c, Super = 0x48, Children = 0x4c, Size = 0x50, Script = 0x54, Default = 0x154;
    const int Offset = 0x60, Mask = 0x70;
    const int NativeIndex = 0x88;
    const uint32_t PendingKill = 0x20;
}

struct Object;
template <class T> T& Raw(void* o, int offset) { return *(T*)((char*)o + offset); }

inline bool RightVersion()
{
    auto base = (char*)GetModuleHandleW(nullptr);
    auto nt = (IMAGE_NT_HEADERS*)(base + ((IMAGE_DOS_HEADER*)base)->e_lfanew);
    return base == (char*)0x400000 && nt->FileHeader.TimeDateStamp == at::BuildTime;
}

inline Array<Object*>& Objects() { return *(Array<Object*>*)at::Objects; }

inline std::string NameText(int index)
{
    auto& names = *(Array<char*>*)at::Names;
    if (index < 0 || index >= names.count || !names.data[index])
        return "";
    char* e = names.data[index];
    if (!(Raw<int>(e, 8) & 1))
        return e + 16;
    std::string s;
    for (auto w = (wchar_t*)(e + 16); *w; w++)
        s += (char)*w;
    return s;
}

// Names keep the capitals of whoever used them first, which is often not the spelling in the script.
inline bool Same(const std::string& a, const char* b) { return !_stricmp(a.c_str(), b); }

struct Object
{
    Object* Class() { return Raw<Object*>(this, at::Class); }
    Object* Outer() { return Raw<Object*>(this, at::Outer); }
    std::string Name() { return NameText(Raw<int>(this, at::Name)); }
    std::string Path() { return Outer() ? Outer()->Path() + "." + Name() : Name(); }
    bool Is(const char* className)
    {
        for (Object* c = Class(); c; c = Raw<Object*>(c, at::Super))
            if (Same(c->Name(), className))
                return true;
        return false;
    }
};

// Keyed by the address of the string literal, so a lookup does not compare text.
inline std::unordered_map<uint64_t, Object*> g_fields;

inline Object* Field(Object* type, const char* name)
{
    uint64_t key = (uint64_t)(uintptr_t)type << 32 | (uintptr_t)name;
    auto known = g_fields.find(key);
    if (known != g_fields.end())
        return known->second;
    for (Object* c = type; c; c = Raw<Object*>(c, at::Super))
        for (Object* f = Raw<Object*>(c, at::Children); f; f = Raw<Object*>(f, at::Next))
            if (Same(f->Name(), name))
                return g_fields[key] = f;
    return g_fields[key] = nullptr;
}

template <class T> T* Prop(Object* o, const char* name)
{
    Object* p = o ? Field(o->Class(), name) : nullptr;
    return p ? &Raw<T>(o, Raw<int>(p, at::Offset)) : nullptr;
}

template <class T> T Get(Object* o, const char* name) { T* p = Prop<T>(o, name); return p ? *p : T{}; }
template <class T> void Set(Object* o, const char* name, T value) { if (T* p = Prop<T>(o, name)) *p = value; }
inline Object* Ref(Object* o, const char* name) { return Get<Object*>(o, name); }

template <> inline bool Get<bool>(Object* o, const char* name)
{
    uint32_t* p = Prop<uint32_t>(o, name);
    return p && *p & Raw<uint32_t>(Field(o->Class(), name), at::Mask);
}
template <> inline void Set<bool>(Object* o, const char* name, bool value)
{
    if (uint32_t* p = Prop<uint32_t>(o, name))
    {
        uint32_t mask = Raw<uint32_t>(Field(o->Class(), name), at::Mask);
        *p = value ? *p | mask : *p & ~mask;
    }
}

inline Object* DefaultOf(Object* type) { return Raw<Object*>(type, at::Default); }

using ProcessEventFn = void(__thiscall*)(Object*, Object*, void*, void*);

// Runs one of the game's own script functions. Game thread only.
class Call
{
    Object *o, *f;
    alignas(16) char parms[1024] = {};

public:
    Call(Object* object, const char* name) : o(object), f(object ? Field(object->Class(), name) : nullptr) {}

    template <class T> Call& With(const char* name, T value)
    {
        for (Object* p = f ? Raw<Object*>(f, at::Children) : nullptr; p; p = Raw<Object*>(p, at::Next))
            if (Same(p->Name(), name))
            {
                if constexpr (std::is_same_v<T, bool>)
                    Raw<uint32_t>(parms, Raw<int>(p, at::Offset)) |= value ? Raw<uint32_t>(p, at::Mask) : 0;
                else
                    Raw<T>(parms, Raw<int>(p, at::Offset)) = value;
            }
        return *this;
    }

    Call& Go()
    {
        if (!f || Raw<int>(f, at::Size) > (int)sizeof(parms))
            return *this;
        // With its number left in, the engine would read the parameters from script code that is not there.
        uint16_t number = Raw<uint16_t>(f, at::NativeIndex);
        Raw<uint16_t>(f, at::NativeIndex) = 0;
        (*(ProcessEventFn**)o)[at::ProcessEvent](o, f, parms, nullptr);
        Raw<uint16_t>(f, at::NativeIndex) = number;
        return *this;
    }

    template <class T> T Out(const char* name)
    {
        for (Object* p = f ? Raw<Object*>(f, at::Children) : nullptr; p; p = Raw<Object*>(p, at::Next))
            if (Same(p->Name(), name))
                return Raw<T>(parms, Raw<int>(p, at::Offset));
        return T{};
    }
};
