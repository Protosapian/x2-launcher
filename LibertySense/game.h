#pragma once
#include "cheats.h"
#include <cstring>
#include <dxgi.h>
#include <initializer_list>
#include <utility>

// Every number here belongs to 1.0.113.21181 of the game, so Install checks it first.
constexpr DWORD kStamp = 0x67343415, kImageSize = 0x5936400;

struct Vec3
{
    float x, y, z;
    Vec3 operator+(Vec3 o) const { return { x + o.x, y + o.y, z + o.z }; }
    Vec3 operator-(Vec3 o) const { return { x - o.x, y - o.y, z - o.z }; }
    Vec3 operator*(float k) const { return { x * k, y * k, z * k }; }
    float Dot(Vec3 o) const { return x * o.x + y * o.y + z * o.z; }
    float Length() const { return sqrtf(Dot(*this)); }
    Vec3 Unit() const { float l = Length(); return l > 1e-5f ? *this * (1 / l) : Vec3{ 0, 1, 0 }; }
};
struct Hit { Vec3 at{}; float a = 0; Vec3 normal{}; float b = 0; int c = 0; BYTE part = 0; int d = 0, e = -1; BYTE more[0x40] = {}; };
static_assert(offsetof(Hit, part) == 0x24 && offsetof(Hit, e) == 0x2c);

inline BYTE* g_base;
inline const char* volatile g_step = "";
inline volatile int g_playing;
template <class T> T& At(void* p, size_t offset) { return *(T*)((BYTE*)p + offset); }
template <class T> T& Global(DWORD rva) { return *(T*)(g_base + rva); }
template <class R = void, class... A> R Call(DWORD rva, A... a) { return ((R(*)(A...))(g_base + rva))(a...); }
template <class R = void, class... A> R Virtual(void* p, size_t offset, A... a) { return At<R(*)(void*, A...)>(At<BYTE*>(p, 0), offset)(p, a...); }

inline void (*g_draw)(IDXGISwapChain*);
inline bool (*g_show)(BYTE*, int);
inline void (*g_scripts)();
inline bool (*g_fire)(BYTE*, BYTE*, Vec3*);
inline bool (*g_line)(Vec3*, Vec3*, Hit*, BYTE**, bool, bool, bool, bool, bool, bool, bool, void*, void*, float);
inline void (*g_impact)(BYTE*, BYTE*, BYTE*, Vec3*, Vec3*, Hit*, ULONGLONG);
inline bool (*g_damage)(BYTE*, BYTE*, int, float, int, BYTE);
inline void (*g_place)(BYTE*);
inline void (*g_camera)(BYTE*);

constexpr DWORD kCamera = 0x4d9f880, kPeople = 0x53d7470, kCars = 0x53d74a8;
constexpr int kPersonSize = 0x920, kCarSize = 0x7a0;

inline BYTE* PlayerInfo() { return g_base + 0x516e060 + Global<BYTE>(0x4fc306f) * 0x178; }
inline BYTE* Player() { return At<BYTE*>(PlayerInfo(), 0); }
inline BYTE* Wanted() { return At<BYTE*>(Player(), 0x7a8); }
inline Vec3& Where(BYTE* thing) { return At<Vec3>(thing, 0x38); }
inline Vec3& Moving(BYTE* thing) { return At<Vec3>(thing, 0x114); }
inline BYTE* MyCar() { BYTE* me = Player(); return At<BYTE>(me, 0x4a0) ? At<BYTE*>(me, 0x498) : nullptr; }
inline BYTE* Cam() { return g_base + kCamera + 0x1a0 + At<BYTE>(g_base + kCamera, 0x7a) * 0x140; }
inline Vec3& CamFront() { return At<Vec3>(Cam(), 0xdc); }
inline BYTE* Weapon() { BYTE* me = Player(); return me + 0x510 + At<BYTE>(me, 0x6b4) * 0x20; }
inline BYTE* GunInfo(int id) { return g_base + 0x5331110 + id * 0x58; }
inline bool Shoots(int gun) { return gun >= 2 && gun <= 7; }
inline bool Dead(BYTE* person) { int s = At<int>(person, 0x36c); return s == 48 || s == 49 || At<float>(person, 0x430) <= 0; }
inline int Type(BYTE* person) { return At<int>(person, 0x4c0); }
inline bool Enemy(BYTE* person) { int t = Type(person); return (t >= 6 && t <= 15) || t == 18; }

inline std::vector<BYTE*> Pool(DWORD rva, int size)
{
    std::vector<BYTE*> list;
    BYTE* pool = Global<BYTE*>(rva);
    for (int n = 0; pool && n < At<int>(pool, 0x10); n++)
        if (At<signed char*>(pool, 8)[n] >= 0)
            list.push_back(At<BYTE*>(pool, 0) + n * size);
    return list;
}
inline std::vector<BYTE*> People()
{
    auto list = Pool(kPeople, kPersonSize);
    std::erase_if(list, [](BYTE* p) { return p == Player() || Dead(p); });
    return list;
}
inline std::vector<BYTE*> Cars() { return Pool(kCars, kCarSize); }
inline BYTE* FromHandle(DWORD rva, int size, int handle)
{
    BYTE* pool = Global<BYTE*>(rva);
    int n = handle >> 8;
    return pool && handle >= 0 && n < At<int>(pool, 0x10) && At<BYTE*>(pool, 8)[n] == (handle & 255) ? At<BYTE*>(pool, 0) + n * size : nullptr;
}

enum { MID = 1, HEAD, ARM_L, ARM_R, HAND_L, HAND_R, LEG_L, LEG_R, FOOT_L, FOOT_R, PARTS };
constexpr int kBones[][2] = { { HEAD, MID }, { HEAD, ARM_L }, { HEAD, ARM_R }, { ARM_L, HAND_L }, { ARM_R, HAND_R }, { MID, LEG_L }, { MID, LEG_R }, { LEG_L, FOOT_L }, { LEG_R, FOOT_R } };
inline bool Part(BYTE* person, int part, Vec3& at)
{
    BYTE *actor = At<BYTE*>(person, 0x58), *frame = At<BYTE*>(person, 0x298 + part * 8);
    if (!actor || !At<void*>(actor, 0x300) || !frame)
        return false;
    at = At<Vec3>(Call<BYTE*>(0x1073ae0, person, At<int>(frame, 0x18)), 0x30);
    return std::isfinite(at.x + at.y + at.z) && (at - Where(person)).Length() < 4;
}
inline Vec3 AimPoint(BYTE* person)
{
    Vec3 at;
    return Part(person, On(AIM_HEAD) ? HEAD : MID, at) ? at : Where(person) + Vec3{ 0, 0, On(AIM_HEAD) ? 0.7f : 0.2f };
}

inline bool Trace(Vec3 from, Vec3 to, bool people, Hit& hit, BYTE** thing = nullptr)
{
    BYTE* found = nullptr;
    // From inside a car every line would hit that car first.
    bool r = g_line(&from, &to, &hit, &found, true, !MyCar(), people, true, false, true, false, nullptr, nullptr, 0);
    if (thing)
        *thing = found;
    return r;
}
inline Vec3 Eye() { return Where(Player()) + Vec3{ 0, 0, 0.7f }; }
inline bool Visible(BYTE* person, Vec3 at) { Hit hit; return !Trace(Eye(), at, false, hit); }

inline void AimLine(Vec3& from, Vec3& dir)
{
    from = At<Vec3>(Cam(), 0xe8), dir = CamFront().Unit();
    if (MyCar())
        return;
    Vec3 me = Where(Player()), to;
    Call(0x1065850, g_base + kCamera, 100.f, &me, &from, &to, true);
    dir = (to - from).Unit();
}
inline Vec3 Crosshair(float back)
{
    Vec3 from, dir;
    AimLine(from, dir);
    Hit hit;
    return Trace(from, from + dir * 200, false, hit) ? hit.at - dir * back : from + dir * 40;
}

// Runs one of the game's own mission script commands. The arguments have to sit where a script could, a 32-bit offset from the real ones.
inline BYTE* g_words;
inline int Script(int command, std::initializer_list<float> values, int integers)
{
    static const DWORD handlers[] = { 0x102fec0, 0x10310f0, 0x1033110, 0x1035030, 0x1037790, 0x103a6a0, 0x103d2a0, 0x103e0f0, 0x10418c0, 0x1045910 };
    alignas(16) static BYTE script[0x200];
    memset(script, 0, sizeof(script));
    BYTE* p = g_words;
    int n = 0;
    for (float v : values)
    {
        *p++ = 1;
        int whole = (int)v;
        memcpy(p, integers >> n++ & 1 ? (void*)&whole : (void*)&v, 4);
        p += 4;
    }
    static const BYTE out[] = { 3, 0, 0, 3, 1, 0 };
    memcpy(p, out, sizeof(out));
    At<int>(script, 0x18) = (int)(g_words - (g_base + 0x4fd0470));
    Call<char>(handlers[command / 100], script, command);
    return Global<int>(0x4fcb4a0);
}

inline float Now()
{
    static LARGE_INTEGER rate, start;
    LARGE_INTEGER now;
    QueryPerformanceCounter(&now);
    if (!rate.QuadPart)
        QueryPerformanceFrequency(&rate), start = now;
    return (float)((double)(now.QuadPart - start.QuadPart) / rate.QuadPart);
}
inline bool Held(int key)
{
    DWORD owner = 0;
    GetWindowThreadProcessId(GetForegroundWindow(), &owner);
    return !g_open && owner == GetCurrentProcessId() && GetAsyncKeyState(key) < 0;
}

struct View { alignas(16) float m[16]; bool ok = false; };
inline View g_view;
inline void ReadView()
{
    g_view.ok = false;
    BYTE* engine = Global<BYTE*>(0x5483708);
    BYTE* screen = engine ? At<BYTE*>(engine, 0x780) : nullptr;
    BYTE* world = screen ? Virtual<BYTE*>(screen, 0x158) : nullptr;
    BYTE* controller = world ? Call<BYTE*>(0x3027890, world, 0) : nullptr;
    BYTE* local = controller ? Call<BYTE*>(0x32b0490, controller) : nullptr;
    BYTE* client = local ? At<BYTE*>(local, 0x70) : nullptr;
    if (!client || !At<BYTE*>(client, 0xe0))
        return;
    alignas(16) BYTE data[0x100] = {};
    if (!Virtual<bool>(local, 0x2c0, At<BYTE*>(client, 0xe0), 0, (void*)data))
        return;
    Call(0x2b8c140, (void*)data, g_view.m);
    g_view.ok = true;
}
// Gives 0 to 1 across the screen. The engine counts in centimeters with Y the other way around.
inline bool Project(Vec3 p, float& x, float& y)
{
    const float* m = g_view.m;
    Vec3 u = { p.x * 100, p.y * -100, p.z * 100 };
    float w = m[3] * u.x + m[7] * u.y + m[11] * u.z + m[15];
    if (!g_view.ok || w < 5)
        return false;
    x = ((m[0] * u.x + m[4] * u.y + m[8] * u.z + m[12]) / w + 1) / 2;
    y = (1 - (m[1] * u.x + m[5] * u.y + m[9] * u.z + m[13]) / w) / 2;
    return true;
}

inline float g_wide = 16 / 9.f;
inline BYTE* Target(bool everywhere, bool walls, Vec3& at)
{
    std::vector<std::pair<float, BYTE*>> close;
    Vec3 eye = Eye();
    for (BYTE* person : People())
    {
        if ((On(AIM_ENEMIES) && !Enemy(person)) || (On(AIM_SPECIAL) && Type(person) == 21))
            continue;
        float d = (Where(person) - eye).Length(), x, y;
        if (d > (everywhere ? Value(REACH) : 150))
            continue;
        if (!everywhere && (!Project(AimPoint(person), x, y) || (d = hypotf((x - g_aimX) * g_wide, y - g_aimY) * 720) > Value(AIM_FOV)))
            continue;
        close.push_back({ d, person });
    }
    std::sort(close.begin(), close.end());
    for (size_t n = 0; n < close.size() && n < 24; n++)
        if (at = AimPoint(close[n].second); walls || Visible(close[n].second, at))
            return close[n].second;
    return nullptr;
}

inline BYTE *g_magic, *g_rageOn;
inline Vec3 g_magicAt, g_faceAt;
inline float g_faceUntil;
inline std::vector<Vec3> g_booms;

inline bool OnFire(BYTE* gun, BYTE* shooter, Vec3* from)
{
    if (shooter != Player() || !Shoots(At<int>(gun, 0)) || MyCar())
        return g_fire(gun, shooter, from);
    BYTE* who = std::exchange(g_rageOn, nullptr);
    Vec3 at = g_magicAt;
    if (!who && On(SILENT))
        who = Target(false, On(WALLS), at);
    BYTE& steady = At<BYTE>(shooter, 0x6b7);
    BYTE wasSteady = steady;
    if (On(NOSPREAD) || who)
        steady = 100;
    Vec3 &front = CamFront(), wasFront = front;
    if (who)
    {
        // First person guns shoot along the camera, so it looks at them for just this one call.
        front = (at - At<Vec3>(Cam(), 0xe8)).Unit();
        g_magic = who, g_magicAt = at, g_faceAt = at, g_faceUntil = Now() + 0.5f;
    }
    bool r = g_fire(gun, shooter, from);
    g_magic = nullptr;
    front = wasFront;
    steady = wasSteady;
    return r;
}
inline bool OnLine(Vec3* from, Vec3* to, Hit* hit, BYTE** thing, bool buildings, bool cars, bool people, bool objects, bool dummies, bool through, bool some, void* a, void* b, float c)
{
    bool r = g_line(from, to, hit, thing, buildings, cars, people, objects, dummies, through, some, a, b, c);
    if (!g_magic || !people)
        return r;
    hit->at = g_magicAt;
    hit->normal = (*from - g_magicAt).Unit();
    hit->part = On(AIM_HEAD) ? 6 : 0;
    *thing = g_magic;
    return true;
}
inline void OnImpact(BYTE* gun, BYTE* shooter, BYTE* victim, Vec3* from, Vec3* to, Hit* hit, ULONGLONG ahead)
{
    if (On(BOOMSHOTS) && shooter == Player() && victim && g_booms.size() < 40)
        g_booms.push_back(hit->at);
    g_impact(gun, shooter, victim, from, to, hit, ahead);
}
inline bool OnDamage(BYTE* person, BYTE* by, int gun, float amount, int part, BYTE dir)
{
    BYTE* me = Player();
    if (me && person == me && On(GOD))
        return false;
    bool mine = me && by == me && person != me, was = mine && !Dead(person);
    if (mine && On(ONEHIT))
        amount = 1000;
    bool r = g_damage(person, by, gun, amount, part, dir);
    if (was && On(HEADPOP) && At<float>(person, 0x430) < 1)
        Call(0x10f79d0, person, 2, dir);
    return r;
}

inline void Turn(Vec3& v, float angle)
{
    float s = sinf(angle), c = cosf(angle);
    v = { v.x * c - v.y * s, v.x * s + v.y * c, v.z };
}
// Turns the body only while the engine copies where it is, so walking and aiming never notice.
inline void OnPlace(BYTE* thing)
{
    BYTE* me = Player();
    bool face = Now() < g_faceUntil;
    if (thing != me || (!On(ANTIAIM) && !face) || MyCar() || Dead(me))
        return g_place(thing);
    Vec3 &right = At<Vec3>(me, 8), &front = At<Vec3>(me, 0x18), &up = At<Vec3>(me, 0x28);
    Vec3 was[] = { right, front, up };
    float turn = 0;
    if (On(ANTIAIM))
    {
        if (On(BACKWARDS))
            turn += 3.1416f;
        if (On(SPIN))
            turn += fmodf(Now() * Value(SPIN_X) * 2, 6.2832f);
        if (On(JITTER))
            turn += GetTickCount64() / 40 & 1 ? 0.9f : -0.9f;
    }
    else
    {
        Vec3 way = g_faceAt - Where(me);
        turn = atan2f(-way.x, way.y) - atan2f(-front.x, front.y);
    }
    Turn(right, turn), Turn(front, turn);
    if (On(ANTIAIM) && On(UPSIDE))
        right = right * -1, up = up * -1;
    g_place(thing);
    right = was[0], front = was[1], up = was[2];
}
inline void OnCamera(BYTE* cam)
{
    g_camera(cam);
    if (On(FOV) && cam == Cam())
        At<float>(cam, 8) = Value(FOV_X);
}

// Holds a value while a cheat is on and puts the game's own one back after.
template <class T> struct Keep
{
    T was{};
    bool on = false;
    void operator()(bool want, T& value, T to)
    {
        if (want && !on)
            was = value;
        if (want)
            value = to;
        else if (on)
            value = was;
        on = want;
    }
};

inline void Shoot()
{
    BYTE *me = Player(), *gun = Weapon();
    Vec3 dir = g_rageOn ? (g_magicAt - Eye()).Unit() : At<Vec3>(me, 0x18), from = Where(me) + dir * 0.6f + Vec3{ 0, 0, 0.5f };
    if (At<int>(gun, 4) < 2 && At<int>(gun, 8) > 0)
        OnFire(gun, me, &from);
    g_rageOn = nullptr;
}
inline void Aim(float dt)
{
    static float next;
    static bool told;
    int gun = At<int>(Weapon(), 0);
    if (MyCar())
        return;
    if (!On(RAGE))
        told = false;
    else if (!Shoots(gun) && !told)
        told = true, Say("Pull out a gun and the ragebot starts.");
    Vec3 at, from, dir;
    AimLine(from, dir);
    if (On(AIMBOT) && Held(VK_RBUTTON) && Target(false, !On(AIM_VISIBLE), at))
    {
        Vec3 way = (at - from).Unit();
        float k = Value(AIM_SMOOTH) <= 1 ? 1 : 1 - expf(-dt * 60 / Value(AIM_SMOOTH));
        float &up = At<float>(Cam(), 0), &side = At<float>(Cam(), 0x10), tilt = asinf(std::clamp(CamFront().Unit().z, -1.f, 1.f));
        side += remainderf(atan2f(way.y, way.x) - atan2f(dir.y, dir.x), 6.2832f) * k;
        up += (asinf(way.z) - asinf(std::clamp(dir.z, -1.f, 1.f))) * k * (fabsf(up - tilt) <= fabsf(up + tilt) ? 1 : -1);
    }
    if (!Shoots(gun) || g_open || Now() < next)
        return;
    bool fire = false;
    if (On(RAGE))
        if (BYTE* who = Target(true, On(WALLS), at))
            g_rageOn = who, g_magicAt = at, fire = true;
    if (On(TRIGGER) && !fire)
    {
        Hit hit;
        BYTE* thing = nullptr;
        if (Trace(from, from + dir * 150, true, hit, &thing) && thing)
            for (BYTE* p : People())
                fire = fire || (p == thing && (!On(AIM_ENEMIES) || Enemy(p)) && !(On(AIM_SPECIAL) && Type(p) == 21));
    }
    if (!fire && !(On(RAPID) && Held(VK_LBUTTON)))
        return;
    next = Now() + 1 / Value(SHOTS);
    Shoot();
}

inline void Move(float dt)
{
    BYTE *me = Player(), *car = MyCar();
    Vec3& speed = Moving(me);
    static float lastUp;
    if (car)
    {
        if (On(BOOST) && Held(VK_SHIFT))
            Moving(car) = Moving(car) + At<Vec3>(car, 0x18) * (Value(BOOST_X) * dt / 50);
        return;
    }
    if (On(FLY))
    {
        Vec3 look = CamFront().Unit(), side = Vec3{ look.y, -look.x, 0 }.Unit(), go{};
        if (Held('W')) go = go + look;
        if (Held('S')) go = go - look;
        if (Held('D')) go = go + side;
        if (Held('A')) go = go - side;
        if (Held(VK_SPACE)) go.z += 1;
        if (Held('C')) go.z -= 1;
        Vec3 at = Where(me);
        if (go.Length() > 0.01f)
        {
            float step = Value(FLY_SPEED) * dt * (Held(VK_SHIFT) ? 3 : 1);
            go = go.Unit();
            Hit hit;
            if (!On(NOCLIP))
                for (float up : { -0.7f, 0.f, 0.7f })
                    if (Vec3 from = at + Vec3{ 0, 0, up }; Trace(from, from + go * (step + 0.5f), false, hit))
                        step = std::min(step, std::max(0.f, (hit.at - from).Length() - 0.5f));
            at = at + go * step;
        }
        Virtual<void>(me, 0x58, &at);
        return;
    }
    if (On(SPEED) && Value(SPEED_X) > 1 && (Held('W') || Held('A') || Held('S') || Held('D')))
    {
        Vec3 go = Vec3{ speed.x, speed.y, 0 } * (50 * dt * (Value(SPEED_X) - 1));
        float step = go.Length();
        Hit hit;
        bool blocked = step < 0.001f;
        for (float up : { -0.5f, 0.5f })
            if (Vec3 from = Where(me) + Vec3{ 0, 0, up }; !blocked)
                blocked = Trace(from, from + go.Unit() * (step + 0.4f), false, hit);
        if (!blocked)
            Where(me).x += go.x, Where(me).y += go.y;
    }
    if (On(JUMP) && lastUp < 0.03f && speed.z > 0.05f && Held(VK_SPACE))
        speed.z *= sqrtf(Value(JUMP_X));
    lastUp = speed.z;
}

inline void CarRules()
{
    static BYTE* held;
    static DWORD bits;
    constexpr DWORD kProof = 0x0f020000;
    BYTE* car = MyCar();
    if (held && (held != car || !On(CARGOD)))
    {
        for (BYTE* c : Cars())
            if (c == held)
                At<DWORD>(c, 0x6c) = (At<DWORD>(c, 0x6c) & ~kProof) | bits;
        held = nullptr;
    }
    if (!car || !On(CARGOD) || At<float>(car, 0x330) <= 0)
        return;
    if (!held)
        held = car, bits = At<DWORD>(car, 0x6c) & kProof;
    At<DWORD>(car, 0x6c) |= kProof;
    At<float>(car, 0x330) = 1000;
}

inline void Rules()
{
    BYTE *me = Player(), *wanted = Wanted(), *gun = Weapon();
    static Keep<float> speed, crowd, traffic;
    static Keep<BYTE> fly, grip;
    static bool ignored;
    speed(On(TIME), Global<float>(0x5042f50), Value(TIME_X));
    crowd(On(CROWD), Global<float>(0x4d679dc), Value(CROWD_X));
    traffic(On(TRAFFIC), Global<float>(0x4d66c64), Value(TRAFFIC_X));
    fly(On(CARFLY), Global<BYTE>(0x53d78bd), 1);
    grip(On(GRIP), Global<BYTE>(0x53d78bc), 1);
    if (On(CLOCK))
        Global<BYTE>(0x4fc3066) = (BYTE)Value(CLOCK_X), Global<BYTE>(0x4fc3067) = 0;
    if (On(GOD) && !Dead(me))
        At<float>(me, 0x430) = std::max(At<float>(me, 0x430), 100.f);
    if (wanted)
    {
        int stars = At<int>(wanted, 0x18), want = On(NOWANTED) ? 0 : On(SIXSTARS) ? 6 : stars;
        static ULONGLONG again;
        // The game caps the stars early in the story, so asking every frame would never end.
        if (stars != want && GetTickCount64() > again)
            Call(0x10a7330, wanted, want), again = GetTickCount64() + 500;
        if (On(IGNORED))
            At<BYTE>(wanted, 0x16) |= 2;
        else if (ignored)
            At<BYTE>(wanted, 0x16) &= ~2;
        ignored = On(IGNORED);
    }
    int id = At<int>(gun, 0);
    g_gun = id;
    if (id < 2 || id > 11)
        return;
    int full = At<int>(GunInfo(id), 0x10);
    if (On(AMMO))
        At<int>(gun, 0xc) = std::max(At<int>(gun, 0xc), std::max(full, 200));
    if (On(NORELOAD) && At<int>(gun, 0xc) > 0)
    {
        At<int>(gun, 8) = std::min(full, At<int>(gun, 0xc));
        if (At<int>(gun, 4) == 2)
            At<int>(gun, 4) = 0;
    }
}

inline void Push(BYTE* person, Vec3 v)
{
    At<DWORD>(person, 0x224) &= ~1u;
    Moving(person) = v;
}
inline void Teleport(Vec3 at)
{
    BYTE *me = Player(), *car = MyCar();
    Virtual<void>(car ? car : me, 0x58, &at);
}

inline void Do(int id)
{
    static Vec3 spot;
    static bool saved;
    BYTE *me = Player(), *car = MyCar();
    auto needCar = [&] { if (!car) Say("Get in a car first."); return car; };
    switch (id)
    {
    case HEAL: At<float>(me, 0x430) = At<float>(me, 0x434) = 100; break;
    case GO_AIM: Teleport(Crosshair(0.8f) + Vec3{ 0, 0, 1.1f }); break;
    case SAVE_SPOT: spot = Where(car ? car : me), saved = true, Say("Spot saved."); break;
    case LOAD_SPOT: saved ? Teleport(spot + Vec3{ 0, 0, 0.2f }) : Say("Save a spot first."); break;
    case ADD_MONEY: At<int>(PlayerInfo(), 0xf8) += (int)Value(MONEY); break;
    case ALL_GUNS:
        for (int n = 0; n < IM_ARRAYSIZE(g_guns); n++)
            g_wanted.push_back({ SPAWN_GUN, n, GetTickCount64() });
        break;
    case KILL_ALL:
        for (BYTE* p : People())
            if (Type(p) != 21 || !On(AIM_SPECIAL))
                OnDamage(p, me, 4, 1000, 0, 0);
        break;
    case LAUNCH_ALL:
        for (BYTE* p : People())
            Push(p, { 0, 0, 0.5f });
        break;
    case PULL_ALL:
        for (BYTE* p : People())
        {
            Vec3 way = Where(me) - Where(p), go = way.Unit() * std::min(way.Length() / 40, 0.6f);
            Push(p, { go.x, go.y, go.z + 0.12f });
        }
        break;
    case CARS_BOOM:
        for (BYTE* c : Cars())
            if (c != car && At<float>(c, 0x330) > 0)
                Virtual<void>(c, 0x100, me);
        break;
    case BOOM_AIM: g_booms.push_back(Crosshair(0.3f)); break;
    case NUKE:
        for (int n = 0; n < 20; n++)
        {
            float a = n * 2.4f, r = 4 * sqrtf((float)n);
            g_booms.push_back(Crosshair(0.5f) + Vec3{ cosf(a) * r, sinf(a) * r, 0 });
        }
        break;
    case FIX_CAR:
        if (needCar())
            At<float>(car, 0x330) = 1000;
        break;
    case FLIP_CAR:
        if (needCar())
        {
            Vec3 front = At<Vec3>(car, 0x18);
            front.z = 0, front = front.Unit();
            At<Vec3>(car, 8) = { front.y, -front.x, 0 }, At<Vec3>(car, 0x18) = front, At<Vec3>(car, 0x28) = { 0, 0, 1 };
            Where(car).z += 1, Moving(car) = {}, At<Vec3>(car, 0x120) = {};
        }
        break;
    case JUMP_CAR:
        if (needCar())
            Moving(car).z += 0.35f;
        break;
    case SUNNY: case CLOUDY: case RAINY: case FOGGY: Call(0x1135ca0, (short)(id - SUNNY)); break;
    case ANY_WEATHER: Global<short>(0x505f394) = -1; break;
    }
}

inline bool Load(int model)
{
    if (Global<BYTE>(0x5086380 + model * 0x20) == 1)
        return true;
    Script(0x247, { (float)model }, 1);
    return false;
}
inline int Add(const Person& who, Vec3 at) { return Script(0x9a, { (float)who.type, (float)who.model, at.x, at.y, at.z }, 3); }

inline std::vector<int> g_bots;

// Returns false while the game is still loading what it needs.
inline bool Make(const Spawn& s)
{
    BYTE* me = Player();
    Vec3 at = Where(me), front = At<Vec3>(me, 0x18);
    if (s.kind == SPAWN_GUN)
    {
        const Gun& g = g_guns[s.n];
        if (!Load(g.model))
            return false;
        Script(0x1b1, { 0, (float)g.id, (float)g.ammo }, 7);
        Script(0x1b8, { 0, (float)g.id }, 3);
    }
    if (s.kind == SPAWN_CAR)
    {
        int model = g_cars[s.n].model;
        if (!Load(model))
            return false;
        at = at + front * 6;
        int car = Script(0xa5, { (float)model, at.x, at.y, at.z - 0.5f }, 1);
        if (On(INCAR) && !MyCar() && FromHandle(kCars, kCarSize, car))
            Script(0x369, { 0, (float)car }, 3);
        Script(0x1c3, { (float)car }, 1);
        Script(0x249, { (float)model }, 1);
    }
    if (s.kind == SPAWN_PERSON)
    {
        const Person& who = g_people[s.n];
        if (!Load(who.model))
            return false;
        for (int n = 0; n < (int)Value(COUNT); n++)
        {
            float a = atan2f(front.y, front.x) + ((n + 1) / 2) * (n & 1 ? 0.25f : -0.25f);
            Script(0x1c2, { (float)Add(who, at + Vec3{ cosf(a) * 5, sinf(a) * 5, -1 }) }, 1);
        }
        Script(0x249, { (float)who.model }, 1);
    }
    if (s.kind == SPAWN_BOT)
    {
        const Person& who = g_people[s.n];
        const Gun& gun = g_guns[!On(HORDE_GUNS) ? 0 : GetTickCount64() & 1 ? 1 : 2];
        if (!Load(who.model) | !Load(gun.model))
            return false;
        for (int tries = 0; tries < 8; tries++)
        {
            float a = (float)(rand() % 628) / 100, away = 12.f + rand() % 14;
            Vec3 to = at + Vec3{ cosf(a) * away, sinf(a) * away, 0.5f };
            Hit hit;
            if (Trace(at + Vec3{ 0, 0, 0.5f }, to, false, hit) || !Trace(to, to - Vec3{ 0, 0, 8 }, false, hit))
                continue;
            int bot = Add(who, hit.at);
            Script(0x1b2, { (float)bot, (float)gun.id, 500 }, 7);
            Script(0x1ca, { (float)bot, 0 }, 3);
            g_bots.push_back(bot);
            break;
        }
    }
    return true;
}

inline void Horde()
{
    static ULONGLONG next;
    std::erase_if(g_bots, [](int bot) {
        BYTE* p = FromHandle(kPeople, kPersonSize, bot);
        bool gone = !p || Dead(p) || !On(HORDE) || (Where(p) - Where(Player())).Length() > 80;
        // Lets the game clean them up like anyone else.
        if (gone && p)
            Script(0x1c2, { (float)bot }, 1);
        return gone;
    });
    if (!On(HORDE) || GetTickCount64() < next || g_bots.size() >= (size_t)Value(HORDE_X) || Dead(Player()))
        return;
    next = GetTickCount64() + 400;
    for (auto& s : g_wanted)
        if (s.kind == SPAWN_BOT)
            return;
    g_wanted.push_back({ SPAWN_BOT, 4 + rand() % 7, GetTickCount64() });
}

inline std::vector<Mark> Marks()
{
    std::vector<Mark> marks;
    if (!g_view.ok)
        return marks;
    static const char* names[] = { "Player", "Player", "Player", "Player", "Guy", "Woman", "Cop", "Mafia", "Triad", "Diablo", "Yakuza", "Yardie", "Cartel", "Hood", "Gang", "Gang", "Medic", "Fireman", "Criminal", "Person", "Hooker", "Mission" };
    Vec3 me = Where(Player());
    if (On(PEOPLE) || On(ENEMIES))
        for (BYTE* person : People())
        {
            bool enemy = Enemy(person);
            Vec3 at = Where(person), head = at + Vec3{ 0, 0, 0.75f };
            float meters = (at - me).Length(), x, y, x2, y2;
            if (!On(enemy ? ENEMIES : PEOPLE) || meters > Value(ESP_RANGE))
                continue;
            Part(person, HEAD, head);
            if (!Project(head + Vec3{ 0, 0, 0.2f }, x, y) || !Project({ head.x, head.y, std::min(at.z - 1, head.z - 0.4f) }, x2, y2))
                continue;
            float half = fabsf(y2 - y) * 0.25f / g_wide;
            Mark m{ x - half, std::min(y, y2), x + half, std::max(y, y2), meters, At<float>(person, 0x430) / 100, enemy ? ENEMIES : PEOPLE, names[std::clamp(Type(person), 0, 21)] };
            if (On(SKELETON) && meters < 60)
            {
                float px[PARTS], py[PARTS];
                bool there[PARTS] = {};
                Vec3 p;
                for (int n = MID; n < PARTS; n++)
                    there[n] = Part(person, n, p) && Project(p, px[n], py[n]);
                for (auto [a, b] : kBones)
                    if (there[a] && there[b])
                        m.bones.push_back({ px[a], py[a], px[b], py[b] });
            }
            marks.push_back(std::move(m));
        }
    if (On(VEHICLES))
        for (BYTE* car : Cars())
        {
            Vec3 at = Where(car);
            float meters = (at - me).Length(), x, y, x2, y2, health = At<float>(car, 0x330) / 1000;
            if (car == MyCar() || health <= 0 || meters > Value(ESP_RANGE) || !Project(at + Vec3{ 0, 0, 1 }, x, y) || !Project(at - Vec3{ 0, 0, 0.8f }, x2, y2))
                continue;
            float half = fabsf(y2 - y) * 0.9f / g_wide;
            const char* name = "Car";
            for (auto& c : g_cars)
                if (c.model == At<short>(car, 0x78))
                    name = c.name;
            marks.push_back({ x - half, std::min(y, y2), x + half, std::max(y, y2), meters, health, VEHICLES, name });
        }
    return marks;
}

inline void Tick()
{
    BYTE* me = Player();
    static BYTE* seen;
    static int frames;
    frames = me && me == seen && At<void*>(me, 0x58) ? frames + 1 : 0;
    seen = me;
    // The city and the camera aren't all there for the first frames of a load.
    if (frames < 60)
        return;
    if (frames == 60)
        g_playing = g_playing + 1;
    static float last;
    float now = Now(), dt = std::clamp(now - last, 0.0001f, 0.1f);
    last = now;
    std::vector<int> todo;
    std::vector<Spawn> wanted;
    {
        std::lock_guard hold(g_lock);
        todo.swap(g_queue);
    }
    g_step = "view";
    ReadView();
    g_step = "aim line";
    float x = 0.5f, y = 0.5f;
    Vec3 from, dir;
    AimLine(from, dir);
    Project(from + dir * 60, x, y);
    // The game must never be called with the lock held: it can wait for the drawing thread, which waits for the lock.
    if (!Dead(me))
    {
        g_step = "action";
        for (int id : todo)
            Do(id);
        g_step = "rules";
        {
            std::lock_guard hold(g_lock);
            g_aimX = x, g_aimY = y;
        }
        Rules();
        CarRules();
        Move(dt);
        g_step = "aim";
        Aim(dt);
        g_step = "bots";
        Horde();
        g_step = "spawn";
        {
            std::lock_guard hold(g_lock);
            wanted.swap(g_wanted);
        }
        for (auto& s : wanted)
            if (!Make(s))
            {
                std::lock_guard hold(g_lock);
                if (GetTickCount64() - s.since < 15000)
                    g_wanted.push_back(s);
                else
                    Say("The game couldn't load that one.");
            }
    }
    if (!g_booms.empty())
    {
        Vec3 at = g_booms.front();
        g_booms.erase(g_booms.begin());
        Call(0x117af30, (void*)nullptr, me, 0, &at, 0);
    }
    g_step = "anti-aim";
    static bool turned;
    if (On(ANTIAIM) || turned)
        OnPlace(me);
    turned = On(ANTIAIM);
    g_step = "esp";
    auto marks = Marks();
    std::lock_guard hold(g_lock);
    g_marks.swap(marks);
    g_lastTick = GetTickCount64();
}
inline void OnScripts()
{
    // The game also runs its scripts while it's still loading and during cutscene setup. Only the call in its normal frame is safe to use.
    if (__builtin_return_address(0) == g_base + 0x107fec0)
    {
        Tick();
        g_step = "";
    }
    g_scripts();
}

// The menu draws from here and never touches the swap chain itself. Steam and Rockstar hook that one, and with both in there the calls went around forever.
inline bool OnShow(BYTE* viewport, int sync)
{
    if (auto chain = At<IDXGISwapChain*>(viewport, 0x78))
        g_draw(chain);
    return g_show(viewport, sync);
}

struct Detour { DWORD rva; std::initializer_list<BYTE> start; void* mine; void** old; };
inline BYTE* g_stubs;
inline void* Stub(std::initializer_list<BYTE> code, const void* to)
{
    BYTE* at = g_stubs;
    for (BYTE b : code)
        *g_stubs++ = b;
    *g_stubs++ = 0xff, *g_stubs++ = 0x25, *(DWORD*)g_stubs = 0, g_stubs += 4;
    *(const void**)g_stubs = to, g_stubs += 8;
    return at;
}
inline bool Supported()
{
    g_base = g_base ? g_base : (BYTE*)GetModuleHandleW(nullptr);
    auto nt = (IMAGE_NT_HEADERS64*)(g_base + ((IMAGE_DOS_HEADER*)g_base)->e_lfanew);
    return nt->FileHeader.TimeDateStamp == kStamp && nt->OptionalHeader.SizeOfImage == kImageSize;
}
inline bool Install()
{
    if (!Supported())
        return false;
    const Detour detours[] = {
        { 0x1ce7b60, { 0x48, 0x89, 0x5c, 0x24, 0x18 }, (void*)OnShow, (void**)&g_show },
        { 0x102f860, { 0x48, 0x8b, 0xc4, 0x48, 0x81, 0xec, 0x98, 0, 0, 0 }, (void*)OnScripts, (void**)&g_scripts },
        { 0x117d9b0, { 0x40, 0x55, 0x53, 0x56, 0x57 }, (void*)OnFire, (void**)&g_fire },
        { 0x10a8f30, { 0x48, 0x8b, 0xc4, 0x55, 0x53 }, (void*)OnLine, (void**)&g_line },
        { 0x1180250, { 0x48, 0x89, 0x5c, 0x24, 0x18 }, (void*)OnImpact, (void**)&g_impact },
        { 0x10f7020, { 0x48, 0x89, 0x5c, 0x24, 0x18 }, (void*)OnDamage, (void**)&g_damage },
        { 0x1071b10, { 0x40, 0x53, 0x48, 0x83, 0xec, 0x70 }, (void*)OnPlace, (void**)&g_place },
        { 0x1056fd0, { 0x48, 0x8b, 0xc4, 0x48, 0x89, 0x58, 0x10 }, (void*)OnCamera, (void**)&g_camera },
    };
    for (auto& d : detours)
        if (memcmp(g_base + d.rva, d.start.begin(), d.start.size()))
            return false;
    for (BYTE* close = g_base + kImageSize + 0x10000; !g_stubs && close < g_base + 0x70000000; close += 0x10000)
        g_stubs = (BYTE*)VirtualAlloc((void*)((ULONG_PTR)close & ~0xffffull), 0x2000, MEM_RESERVE | MEM_COMMIT, PAGE_EXECUTE_READWRITE);
    if (!g_stubs)
        return false;
    g_words = g_stubs + 0x1000;
    for (auto& d : detours)
    {
        *d.old = Stub(d.start, g_base + d.rva + d.start.size());
        BYTE *at = g_base + d.rva, code[5] = { 0xe9 };
        *(int*)(code + 1) = (int)((BYTE*)Stub({}, d.mine) - (at + 5));
        DWORD was;
        VirtualProtect(at, 5, PAGE_EXECUTE_READWRITE, &was);
        memcpy(at, code, 5);
        VirtualProtect(at, 5, was, &was);
        FlushInstructionCache(GetCurrentProcess(), at, 5);
    }
    return true;
}
