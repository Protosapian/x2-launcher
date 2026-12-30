#pragma once
#include "menu.h"
#include <cstring>
#include <utility>

// Every number here belongs to this one build of the game, so Install checks it first.
constexpr DWORD kStamp = 0x6b257faf, kImageSize = 0x923000;

struct Vec3
{
    float x, y, z;
    Vec3 operator+(Vec3 o) const { return { x + o.x, y + o.y, z + o.z }; }
    Vec3 operator-(Vec3 o) const { return { x - o.x, y - o.y, z - o.z }; }
    Vec3 operator*(float k) const { return { x * k, y * k, z * k }; }
    float Dot(Vec3 o) const { return x * o.x + y * o.y + z * o.z; }
    float Length() const { return sqrtf(Dot(*this)); }
    Vec3 Unit() const { float l = Length(); return l > 1e-5f ? *this * (1 / l) : Vec3{ 0, 0, 1 }; }
};
struct Hit { int body = -1; Vec3 at{}, normal{}; float meters = 0; void* thing = nullptr; };
struct alignas(16) Vec4 { float v[4]; };
struct Four { float v[4]; };

inline BYTE* g_base;
inline BYTE* g_world;
inline bool g_updated, g_moving, g_failed;
inline float g_dt = 1 / 60.f, g_fakeYaw;

template <class T> T& At(void* p, size_t offset) { return *(T*)((BYTE*)p + offset); }
template <class R = void, class... A> R Call(DWORD rva, A... a) { return ((R(*)(A...))(g_base + rva))(a...); }

inline void (*g_updatePlayer)(BYTE*, float, BYTE*);
inline void (*g_fire)(BYTE*);
inline void (*g_damage)(BYTE*, float, Vec3*, Vec3*, bool);
inline void (*g_movePlayer)(BYTE*, float, BYTE*);
inline void (*g_updatePerson)(BYTE*, BYTE*, float);
inline void* (*g_drawBody)(BYTE*, void*);

enum { HIPS, BELLY, CHEST, HEAD, PARTS = 14 };
constexpr int kBones[][2] = { { 0, 1 }, { 1, 2 }, { 2, 3 }, { 2, 4 }, { 4, 5 }, { 2, 6 }, { 6, 7 }, { 0, 8 }, { 8, 9 }, { 9, 10 }, { 0, 11 }, { 11, 12 }, { 12, 13 } };
constexpr int kGuns = 99;
// The game only keeps the Spanish names in its gun table. Rows after these are for guns people make themselves.
inline const char* const kGunNames[] = {
    "Service pistol", "Guard shotgun", "Service rifle", "Desert sniper", "Grenade launcher", "Flamethrower", "Katana", "Chainsaw",
    "Bat", "Hammer", "Double barrel", "Minigun", "Crossbow", "Molotov", "Harpoon", "Throwing knives",
    "Mines", "Railgun", "Saw launcher", "Singularity", "Freeze gun", "Physgun", "Fists", "RPG-7",
    "Javelin", "Spear", "Spray can", "Lasso", "Slingshot", "Machete", "Crowbar", "Paintball gun",
    "Glove", "Bow", "Bottle", "AK-47", "Scorpion SMG", "Disc machine gun", "Ram 12", "Avalanche",
    "Wasp", "Bastion 45", "Bison", "Night carbine", "Olive carbine", "Sentinel", "Cerberus", "Jackal",
    "Colossus", "Raven", "Scorpion", "Spectre", "Field rifle", "Compact rifle", "Scout rifle", "Walnut rifle",
    "Glock 17", "Glock 19 (long mag)", "Glock 19 HD", "Propeller", "M16A2", "M16A2 HD", "Tide", "Hammer gun",
    "Nexus 90", "Bonebreaker", "SKS", "Shadow", "Golden SMG", "Drum SMG", "Whisper", "Drum gun",
    "Uzi", "Vector", "Executioner", "Viper", "Watchman",
};

inline BYTE* GunRow(int id) { return g_base + 0x829970 + id * 0x58; }
inline BYTE* Physics() { return At<BYTE*>(g_world, 0x1b8); }
inline Vec3 Eye() { Vec3 v; Call(0x3f5980, g_world, &v); return v; }
inline Vec3 Look() { Vec3 v; Call(0x3f5ea0, g_world, &v); return v; }
inline Vec3 Feet() { return At<Vec3>(At<BYTE*>(g_world, 0x2618), 0x100); }
inline bool Dead() { return At<BYTE>(g_world, 0x2640); }

inline std::vector<BYTE*> People()
{
    std::vector<BYTE*> list;
    for (BYTE** p = At<BYTE**>(g_world, 0x2568); p != At<BYTE**>(g_world, 0x2570); p++)
        // The last one is the player's own body while they're lying dead.
        if (*p && !At<BYTE>(*p, 0x450) && *p != At<BYTE*>(g_world, 0x9050))
            list.push_back(*p);
    return list;
}
inline int Body(BYTE* person, int part)
{
    BYTE* p = At<BYTE*>(person, 0x20 + part * 8);
    return p ? At<int>(p, 0x50) : -1;
}
inline bool Moves(int body) { return body != -1 && Call<bool>(0x3901a0, g_world, body); }
inline Vec3 Where(int body) { Vec3 v; Call(0x4cb510, g_world + 0x190, &v, body); return v; }
inline Vec3 Middle(BYTE* person) { Vec3 v; Call(0x2fa990, person, &v, g_world); return v; }
inline bool Enemy(BYTE* person) { return !At<BYTE>(person, 0x284) && (At<BYTE>(person, 0x186) || At<void*>(person, 0x348)); }
inline bool Trace(Vec3 from, Vec3 dir, float meters, Hit& hit)
{
    void* filter = g_base + 0x74b768;
    return Call<bool>(0x4cb560, g_world + 0x190, &from, &dir, meters, &hit, &filter, 7);
}
inline bool Owns(BYTE* person, int body)
{
    for (int n = 0; n < PARTS; n++)
        if (body != -1 && Body(person, n) == body)
            return true;
    return false;
}
inline void Push(BYTE* person, Vec3 v)
{
    Vec4 velocity{ { v.x, v.y, v.z, v.z } };
    for (int n = 0; n < PARTS; n++)
        if (int body = Body(person, n); Moves(body))
            Call(0xacf0, Physics() + 0x1b8, &body, &velocity);
}

inline bool Project(Vec3 p, ImVec2& out)
{
    const float* m = &At<float>(g_world, 0xe78);
    float w = m[3] * p.x + m[7] * p.y + m[11] * p.z + m[15];
    if (w < 0.05f)
        return false;
    ImVec2 size = ImGui::GetIO().DisplaySize;
    out = { ((m[0] * p.x + m[4] * p.y + m[8] * p.z + m[12]) / w + 1) * size.x / 2, (1 - (m[1] * p.x + m[5] * p.y + m[9] * p.z + m[13]) / w) * size.y / 2 };
    return true;
}

inline bool AimPoint(BYTE* person, Vec3& at)
{
    int body = Body(person, On(AIM_HEAD) ? HEAD : CHEST);
    at = Moves(body) ? Where(body) : Middle(person);
    return std::isfinite(at.x + at.y + at.z);
}
inline bool Visible(BYTE* person, Vec3 at)
{
    Vec3 eye = Eye(), way = at - eye;
    Hit hit;
    return !Trace(eye, way.Unit(), way.Length() + 0.5f, hit) || Owns(person, hit.body) || (hit.at - eye).Length() > way.Length() - 0.25f;
}
inline BYTE* Target(bool everywhere, bool walls, Vec3& at)
{
    std::vector<std::pair<float, BYTE*>> close;
    Vec3 eye = Eye(), p;
    ImVec2 s, size = ImGui::GetIO().DisplaySize;
    for (BYTE* person : People())
    {
        if (At<BYTE>(person, 0x284) || (On(AIM_ENEMIES) && !Enemy(person)) || !AimPoint(person, p))
            continue;
        float d = (p - eye).Length();
        if (!everywhere && (!Project(p, s) || (d = hypotf(s.x - size.x / 2, s.y - size.y / 2)) > Value(AIM_FOV) * size.y / 720))
            continue;
        close.push_back({ d, person });
    }
    std::sort(close.begin(), close.end());
    for (size_t n = 0; n < close.size() && n < 24; n++)
        if (AimPoint(close[n].second, at) && (walls || Visible(close[n].second, at)))
            return close[n].second;
    return nullptr;
}

inline bool Held(int key)
{
    DWORD owner = 0;
    GetWindowThreadProcessId(GetForegroundWindow(), &owner);
    return !g_open && owner == GetCurrentProcessId() && GetAsyncKeyState(key) < 0;
}

inline bool g_magic;
inline Vec3 g_magicAt;

extern "C" inline void BeforeRay(BYTE*, Vec3* from, Vec3* dir)
{
    if (g_magic)
        *from = g_magicAt - dir->Unit() * 0.9f;
}

inline void OnFire(BYTE* w)
{
    float &yaw = At<float>(w, 0x2620), &pitch = At<float>(w, 0x2624), &shake = At<float>(w, 0x96c0), &climb = At<float>(w, 0x97d4), &ads = At<float>(w, 0x8904), &third = At<float>(w, 0x8910);
    BYTE& thirdOn = At<BYTE>(w, 0x8900);
    float wasYaw = yaw, wasPitch = pitch, wasShake = shake, wasClimb = climb, wasAds = ads, wasThird = third;
    BYTE wasOn = thirdOn;
    Vec3 at;
    bool aimed = (On(RAGE) || On(SILENT)) && Target(On(RAGE), On(WALLS), at);
    if (aimed)
    {
        Call(0x3f5560, w, &at);
        third = 0, thirdOn = 0;
        g_magic = On(WALLS), g_magicAt = at;
    }
    if (aimed || On(NOSPREAD))
        ads = 1;
    float startYaw = yaw, startPitch = pitch;
    g_fire(w);
    g_magic = false;
    ads = wasAds;
    if (aimed)
        third = wasThird, thirdOn = wasOn;
    yaw = wasYaw + yaw - startYaw, pitch = wasPitch + pitch - startPitch;
    if (On(NORECOIL))
        yaw = wasYaw, pitch = wasPitch, shake = wasShake, climb = wasClimb;
}

inline void OnDamage(BYTE* w, float amount, Vec3* dir, Vec3* at, bool flag)
{
    if (On(GOD) || (On(NOFALL) && g_moving))
        return;
    g_damage(w, amount, dir, at, flag);
}

inline void Fly(BYTE* w, float dt)
{
    BYTE* body = At<BYTE*>(w, 0x2618);
    Vec3 look = Look(), side = Vec3{ -look.z, 0, look.x }.Unit(), go{};
    if (Held('W')) go = go + look;
    if (Held('S')) go = go - look;
    if (Held('D')) go = go + side;
    if (Held('A')) go = go - side;
    if (Held(VK_SPACE)) go.y += 1;
    if (Held(VK_CONTROL) || Held('C')) go.y -= 1;
    At<Four>(body, 0x120) = {};
    At<Vec3>(w, 0x2628) = {};
    At<float>(w, 0x1978) = 0;
    if (go.Length() < 0.01f)
        return;
    go = go.Unit();
    float step = Value(FLY_SPEED) * dt * (Held(VK_SHIFT) ? 3 : 1);
    if (!On(NOCLIP))
        for (Vec3 from : { Eye(), Feet() + Vec3{ 0, 0.3f, 0 } })
        {
            Hit hit;
            if (Trace(from, go, step + 0.6f, hit))
                step = std::min(step, std::max(0.f, (hit.at - from).Length() - 0.6f));
        }
    Vec3 at = Feet() + go * step;
    At<Four>(body, 0x100) = { { at.x, at.y, at.z, at.z } };
    Call(0x2b3b0, body);
}

inline void OnMovePlayer(BYTE* w, float dt, BYTE* input)
{
    if (On(FLY))
        return Fly(w, dt);
    g_moving = true;
    float before = At<Vec3>(w, 0x2628).y;
    float times = On(SPEED) ? Value(SPEED_X) : 1;
    // More steps instead of longer ones, so going fast can't take you through a wall.
    for (; times > 0.01f; times -= 1)
        g_movePlayer(w, dt * std::min(times, 1.f), input);
    float& up = At<Vec3>(w, 0x2628).y;
    if (On(JUMP) && before < 1 && up > 2 && input[0x10])
    {
        up *= sqrtf(Value(JUMP_X));
        At<Vec3>(At<BYTE*>(w, 0x2618), 0x120).y = up;
    }
    g_moving = false;
}

inline void OnUpdatePerson(BYTE* person, BYTE* w, float dt)
{
    if (On(FREEZE) && !At<BYTE>(person, 0x450) && person != At<BYTE*>(w, 0x9050))
        return Push(person, {});
    g_updatePerson(person, w, dt);
}

inline void* OnDrawBody(BYTE* w, void* a)
{
    float &yaw = At<float>(w, 0x2620), &pitch = At<float>(w, 0x2624), &body = At<float>(w, 0x8f9c);
    if (!On(ANTIAIM) || At<float>(w, 0x8910) < 0.3f)
        return g_drawBody(w, a);
    float wasYaw = yaw, wasPitch = pitch, wasBody = body, turn = 0;
    g_fakeYaw = fmodf(g_fakeYaw + g_dt * Value(SPIN_X) * 2, 6.2832f);
    if (On(BACKWARDS))
        turn += 3.1416f;
    if (On(SPIN))
        turn += g_fakeYaw;
    if (On(JITTER))
        turn += GetTickCount64() / 40 & 1 ? 0.9f : -0.9f;
    yaw += turn, body += turn;
    if (On(PITCH))
        pitch = -1.4f;
    void* r = g_drawBody(w, a);
    yaw = wasYaw, pitch = wasPitch, body = wasBody;
    return r;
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

inline void Guns()
{
    static std::vector<BYTE> original;
    if (original.empty())
    {
        original.assign(GunRow(0), GunRow(kGuns));
        for (int n = 0; n < IM_ARRAYSIZE(kGunNames); n++)
            g_guns.push_back({ n, kGunNames[n] });
    }
    for (int n = 0; n < kGuns; n++)
    {
        BYTE *gun = GunRow(n), *old = original.data() + n * 0x58;
        At<float>(gun, 0xc) = At<float>(old, 0xc) / (On(RAPID) ? Value(RAPID_X) : 1);
        At<float>(gun, 0x14) = On(NOSPREAD) || On(RAGE) ? 0 : At<float>(old, 0x14);
        At<BYTE>(gun, 0x30) = On(RAPID) && !At<BYTE>(old, 0x4d) ? 1 : At<BYTE>(old, 0x30);
        At<float>(gun, 0x34) = On(NORECOIL) ? 0 : At<float>(old, 0x34);
    }
    int gun = At<int>(g_world, 0x3364);
    g_gun = gun;
    if (gun < 0 || gun >= kGuns || At<BYTE>(GunRow(gun), 0x4d))
        return;
    int &loaded = At<int>(g_world, 0x2648 + gun * 4), &spare = At<int>(g_world, 0x27d4 + gun * 4), full = At<int>(GunRow(gun), 0x40), most = At<int>(GunRow(gun), 0x44);
    if (On(NORELOAD) && !At<BYTE>(g_world, 0x29c8))
        loaded = std::max(loaded, full);
    if (On(AMMO) && spare != -1)
        spare = std::max(spare, most);
}

inline void WorldRules()
{
    BYTE* w = g_world;
    static Keep<BYTE> god, ignored, wanted, rainbow, third;
    static Keep<int> blood;
    static Keep<float> fov, gravity, pull;
    god(On(GOD), At<BYTE>(w, 0x134), 1);
    ignored(On(IGNORED), At<BYTE>(w, 0x136), 1);
    wanted(On(NOWANTED), At<BYTE>(w, 0x137), 1);
    rainbow(On(RAINBOW), At<BYTE>(w, 0x25c), 1);
    third(On(THIRD), At<BYTE>(w, 0x8900), 1);
    blood(On(BLOOD), At<int>(w, 0x260), (int)Value(GORE_X));
    fov(On(FOV), At<float>(w, 0x9a38), Value(FOV_X));
    gravity(On(GRAVITY), At<float>(w, 0x258), Value(GRAVITY_X));
    pull(On(GRAVITY), At<float>(Physics(), 0x504), -9.81f * Value(GRAVITY_X));
    if (On(GOD) && !Dead())
        At<float>(w, 0x2634) = 100;

    static const std::pair<int, DWORD> bits[] = { { BIGHEADS, 1 }, { POP, 4 }, { ONEHIT, 0x10 }, { BIGBOOMS, 0x20 }, { KICK, 0x100 }, { CARS, 0x400 }, { FLOATING, 0x800 }, { DISASTERS, 0x1000 }, { RAIN, 0x2000 } };
    static DWORD added;
    DWORD &rules = At<DWORD>(w, 0x9a74), want = 0;
    for (auto [id, bit] : bits)
        want |= On(id) ? bit : 0;
    rules &= ~(added & ~want);
    added = (added & want) | (want & ~rules);
    rules |= want;
}

inline Vec3 Crosshair(float back)
{
    Vec3 eye = Eye(), look = Look();
    Hit hit;
    return Trace(eye, look, 500, hit) ? hit.at - look * back : eye + look * 30;
}
inline void Teleport(Vec3 at)
{
    Vec3 ahead = at + Vec3{ 0, Eye().y - Feet().y, 0 } + Look();
    Call(0x3f5810, g_world, &at, &ahead);
}

inline std::vector<Vec3> g_booms;

inline void Do(int id)
{
    BYTE* w = g_world;
    static Vec3 spot;
    static bool saved;
    Vec3 me = Eye();
    switch (id)
    {
    case HEAL:
        if (Dead())
            return Say("You're already dead.");
        Call(0x367800, w + 0x58c);
        At<float>(w, 0x2634) = 100;
        break;
    case GO_AIM: Teleport(Crosshair(0.6f) + Vec3{ 0, 0.2f, 0 }); break;
    case SAVE_SPOT: spot = Feet(), saved = true, Say("Spot saved."); break;
    case LOAD_SPOT: saved ? Teleport(spot) : Say("Save a spot first."); break;
    case KILL_ALL:
        for (BYTE* p : People())
            Call(0x2ee2e0, p, w);
        break;
    case LAUNCH_ALL:
        for (BYTE* p : People())
            Push(p, { 0, 22, 0 });
        break;
    case PULL_ALL:
        for (BYTE* p : People())
        {
            Vec3 way = me - Middle(p);
            Vec3 v = way.Unit() * std::min(way.Length() * 1.5f, 45.f);
            Push(p, { v.x, v.y + 4, v.z });
        }
        break;
    case REMOVE_ALL:
        for (BYTE* p : People())
            Call(0x2ed110, p, w);
        break;
    case BOOM_AIM: g_booms.push_back(Crosshair(0.2f)); break;
    case NUKE:
        for (int n = 0; n < 24; n++)
        {
            float a = n * 2.4f, r = 4 * sqrtf((float)n);
            g_booms.push_back(Crosshair(0.5f) + Vec3{ cosf(a) * r, 0, sinf(a) * r });
        }
        break;
    case SKIP_WAVE:
    case ADD_MONEY:
    {
        BYTE* wave = Call<BYTE*>(0x4880d0, w);
        if (!At<void*>(w, 0x538) || !wave[0])
            return Say("Only works in the gore arena.");
        if (id == ADD_MONEY)
            At<int>(wave, 0x1c) += (int)Value(MONEY);
        else
        {
            At<int>(wave, 0xc) = 0;
            At<float>(wave, 0x24) = 0;
            Do(KILL_ALL);
        }
        break;
    }
    case CLEAN: Call(0x38c3a0, w); break;
    }
}

inline void Aim(BYTE* input)
{
    BYTE* w = g_world;
    int gun = At<int>(w, 0x3364);
    Vec3 at;
    // 0x15 to 0x22 are the physics gun and the other tools that don't shoot.
    bool shoots = gun >= 0 && gun < kGuns && !At<BYTE>(GunRow(gun), 0x4d) && !(gun >= 0x15 && gun <= 0x22 && gun != 0x17 && gun != 0x18 && gun != 0x1f);
    if (On(AIMBOT) && Held(VK_RBUTTON) && Target(false, !On(AIM_VISIBLE), at))
    {
        float &yaw = At<float>(w, 0x2620), &pitch = At<float>(w, 0x2624), wasYaw = yaw, wasPitch = pitch;
        Call(0x3f5560, w, &at);
        float k = Value(AIM_SMOOTH) <= 1 ? 1 : 1 - expf(-g_dt * 60 / Value(AIM_SMOOTH));
        yaw = wasYaw + remainderf(yaw - wasYaw, 6.2832f) * k;
        pitch = wasPitch + (pitch - wasPitch) * k;
    }
    bool fire = shoots && On(RAGE) && Target(true, On(WALLS), at);
    if (shoots && On(TRIGGER) && !fire)
    {
        Hit hit;
        if (Trace(Eye(), Look(), 400, hit))
            for (BYTE* p : People())
                fire = fire || (!At<BYTE>(p, 0x284) && (!On(AIM_ENEMIES) || Enemy(p)) && Owns(p, hit.body));
    }
    if (fire && !g_open)
        input[0x13] = 1, input[0x14] = At<float>(w, 0x33c8) <= 0;
}

inline void OnUpdatePlayer(BYTE* w, float dt, BYTE* input)
{
    if (!w || !At<void*>(w, 0x2618) || !At<void*>(w, 0x1b8))
        return g_updatePlayer(w, dt, input);
    g_world = w, g_updated = true;
    // The game still owns the struct it passed, so the cheats change a copy.
    BYTE mine[0x80];
    memcpy(mine, input, 0x54);
    Guns();
    WorldRules();
    for (int id : std::exchange(g_queue, {}))
        Do(id);
    // One a frame. The game digs a hole for each, and a single huge one could freeze it.
    if (!g_booms.empty())
    {
        Vec3 at = g_booms.front();
        g_booms.erase(g_booms.begin());
        Call(0x3acbc0, w, &at, 1.6f, true, 1.f);
    }
    for (int id : std::exchange(g_spawnQueue, {}))
    {
        Vec3 at = Crosshair(1);
        for (int n = 0; n < (int)Value(COUNT); n++)
        {
            float a = n * 2.4f, r = 0.7f * sqrtf((float)n);
            Vec3 p = at + Vec3{ cosf(a) * r, 0.1f, sinf(a) * r };
            Call(0x3f0e70, w, g_spawns[id].zombie, &p, g_spawns[id].soldier, g_spawns[id].variant, -1);
        }
    }
    if (int gun = std::exchange(g_takeGun, -1); gun >= 0)
    {
        At<BYTE>(w, 0x2960 + gun) = 1;
        At<int>(w, 0x2648 + gun * 4) = At<int>(GunRow(gun), 0x40);
        At<int>(w, 0x27d4 + gun * 4) = At<int>(GunRow(gun), 0x44);
        Call(0x3cb480, w, gun);
    }
    if (!Dead())
        Aim(mine);
    g_updatePlayer(w, On(TIME) ? dt * Value(TIME_X) : dt, mine);
}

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
inline void Write(BYTE* at, const void* bytes, size_t size)
{
    DWORD was;
    VirtualProtect(at, size, PAGE_EXECUTE_READWRITE, &was);
    memcpy(at, bytes, size);
    VirtualProtect(at, size, was, &was);
    FlushInstructionCache(GetCurrentProcess(), at, size);
}
inline void Jump(BYTE* at, BYTE op, const void* to)
{
    BYTE code[5] = { op };
    *(int*)(code + 1) = (int)((BYTE*)to - (at + 5));
    Write(at, code, 5);
}
struct Detour { DWORD rva; std::initializer_list<BYTE> start; void* mine; void** old; };
struct Site { DWORD rva, target; void* mine; void** old; };

inline bool Install()
{
    g_base = (BYTE*)GetModuleHandleW(nullptr);
    auto nt = (IMAGE_NT_HEADERS64*)(g_base + ((IMAGE_DOS_HEADER*)g_base)->e_lfanew);
    if (nt->FileHeader.TimeDateStamp != kStamp || nt->OptionalHeader.SizeOfImage != kImageSize)
        return false;
    const Detour detours[] = {
        { 0x37c500, { 0x48, 0x8b, 0xc4, 0x48, 0x89, 0x58, 0x20 }, (void*)OnUpdatePlayer, (void**)&g_updatePlayer },
        { 0x3bbf50, { 0x48, 0x8b, 0xc4, 0x55, 0x53 }, (void*)OnFire, (void**)&g_fire },
        { 0x3f49c0, { 0x48, 0x8b, 0xc4, 0x55, 0x53 }, (void*)OnDamage, (void**)&g_damage },
    };
    const Site sites[] = {
        { 0x378898, 0x3f73d0, (void*)OnMovePlayer, (void**)&g_movePlayer },
        { 0x378cd1, 0x2f1820, (void*)OnUpdatePerson, (void**)&g_updatePerson },
        { 0x40c127, 0x2b8160, (void*)OnDrawBody, (void**)&g_drawBody },
    };
    static const BYTE ray[] = { 0x48, 0x8b, 0xc4, 0x55, 0x53 };
    for (auto& d : detours)
        if (memcmp(g_base + d.rva, d.start.begin(), d.start.size()))
            return false;
    for (auto& s : sites)
        if (g_base[s.rva] != 0xe8 || s.rva + 5 + *(int*)(g_base + s.rva + 1) != s.target)
            return false;
    if (memcmp(g_base + 0x3beb50, ray, sizeof(ray)))
        return false;
    for (BYTE* close = g_base + kImageSize + 0x10000; !g_stubs && close < g_base + 0x70000000; close += 0x10000)
        g_stubs = (BYTE*)VirtualAlloc((void*)((ULONG_PTR)close & ~0xffffull), 0x1000, MEM_RESERVE | MEM_COMMIT, PAGE_EXECUTE_READWRITE);
    if (!g_stubs)
        return false;
    for (auto& d : detours)
    {
        *d.old = Stub(d.start, g_base + d.rva + d.start.size());
        Jump(g_base + d.rva, 0xe9, Stub({}, d.mine));
    }
    for (auto& s : sites)
    {
        *s.old = g_base + s.target;
        Jump(g_base + s.rva, 0xe8, Stub({}, s.mine));
    }
    // The bullet function takes more arguments than are known, so this one keeps every register and the stack as they were:
    // save rcx rdx r8 r9 and xmm3, call BeforeRay, put them back, run the bytes the jump replaced, carry on.
    void* before = Stub({}, (void*)BeforeRay);
    BYTE* start = g_stubs;
    auto put = [](std::initializer_list<BYTE> code) { for (BYTE b : code) *g_stubs++ = b; };
    put({ 0x51, 0x52, 0x41, 0x50, 0x41, 0x51, 0x48, 0x83, 0xec, 0x38, 0x0f, 0x11, 0x5c, 0x24, 0x20 });
    put({ 0xe8 });
    *(int*)g_stubs = (int)((BYTE*)before - (g_stubs + 4)), g_stubs += 4;
    put({ 0x0f, 0x10, 0x5c, 0x24, 0x20, 0x48, 0x83, 0xc4, 0x38, 0x41, 0x59, 0x41, 0x58, 0x5a, 0x59 });
    Stub({ 0x48, 0x8b, 0xc4, 0x55, 0x53 }, g_base + 0x3beb55);
    Jump(g_base + 0x3beb50, 0xe9, start);
    return true;
}

inline void Marks()
{
    g_marks.clear();
    Vec3 eye = Eye();
    for (BYTE* person : People())
    {
        bool enemy = Enemy(person), zombie = At<BYTE>(person, 0x186);
        float meters = (Middle(person) - eye).Length();
        if (!On(enemy ? ENEMIES : PEOPLE) || meters > Value(ESP_RANGE))
            continue;
        ImVec2 at[PARTS], low{ 1e9f, 1e9f }, high{ -1e9f, -1e9f };
        bool there[PARTS];
        int seen = 0;
        for (int n = 0; n < PARTS; n++)
        {
            int body = Body(person, n);
            there[n] = Moves(body) && Project(Where(body), at[n]);
            if (!there[n])
                continue;
            seen++;
            low = { std::min(low.x, at[n].x), std::min(low.y, at[n].y) }, high = { std::max(high.x, at[n].x), std::max(high.y, at[n].y) };
        }
        if (seen < 2)
            continue;
        // The points are the middle of each body part, so the box needs some room around them.
        float pad = std::max(2.f, ImGui::GetIO().DisplaySize.y * 0.11f / std::max(meters, 0.5f));
        Mark m{ low.x - pad, low.y - pad, high.x + pad, high.y + pad, meters, At<float>(person, 0x340) / std::max(At<float>(person, 0x32c), 1.f), enemy ? ENEMIES : PEOPLE };
        static const char* zombies[] = { "Zombie", "Fast zombie", "Fat zombie" };
        m.name = zombie ? zombies[std::clamp(At<int>(person, 0x188), 0, 2)] : At<BYTE>(person, 0x284) ? "Friend" : enemy ? "Armed" : "Person";
        if (On(SKELETON))
            for (auto [a, b] : kBones)
                if (there[a] && there[b])
                    m.bones.push_back({ at[a].x, at[a].y, at[b].x, at[b].y });
        g_marks.push_back(m);
    }
}

inline void Tick(float dt)
{
    g_dt = dt;
    static bool installed = Install();
    if (!installed)
    {
        static bool told = (Say("This MemeticBox update isn't supported yet. Cheats are off."), true);
        (void)told;
        g_queue.clear(), g_spawnQueue.clear();
        return;
    }
    g_playing = std::exchange(g_updated, false);
    g_marks.clear();
    if (g_playing)
        Marks();
    else
        g_queue.clear(), g_spawnQueue.clear();
}
