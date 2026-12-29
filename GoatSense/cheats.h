#pragma once
#include "ue3.h"
#include <algorithm>
#include <map>
#include <mutex>

struct Toggle { const char* id; const char* label; const char* tip; bool on = false; int key = 0; };
struct Slider { const char* id; const char* label; const char* format; float min, max, step, value; };

enum ToggleId { SPEED, JUMP, AIRJUMP, FLY, NOCLIP, UPRIGHT, BIG, INVISIBLE, HEADBUTT, REACH, LICK, BOOMBUTT, BOOMTOUCH, REPEL, MAGNET, GRAVITY, TIME, FREEZE, PEOPLE, BOX, NAME, LINES, TROPHIES, EXPLOSIVES, RIDES, FOV, ZOOM, NOHUD, CROSSHAIR, WATERMARK, KEYLIST, SHOOT, COMBO, MULTIPLIER, TOGGLES };
enum SliderId { SPEED_X, JUMP_X, FLY_SPEED, SIZE_X, HEADBUTT_X, REACH_X, LICK_X, BOOM_X, FIELD_RADIUS, FIELD_POWER, GRAVITY_X, TIME_X, ESP_RANGE, FOV_X, ZOOM_X, COPIES, SCORE, MULTIPLIER_X, SLIDERS };
enum ActionId { GO_AIM, SAVE_SPOT, LOAD_SPOT, RESPAWN, BOOM_AIM, DROP_ALL, LAUNCH_ALL, BRING_ALL, REMOVE_ALL, BLOW_ALL, COPY, BIKE, BOARD, CART, BOMB, ROBOT, ADD_SCORE, NEXT_TROPHY, ALL_TROPHIES, QUESTS, UNLOCK_ALL, RESTART, ACTIONS };

inline Toggle g_toggles[TOGGLES] = {
    { "speed", "Speed", "", false, 0 },
    { "jump", "High jump", "" },
    { "airjump", "Jump in the air", "Jump as many times as you want without landing." },
    { "fly", "Fly", "Move with your normal keys, Space goes up, Ctrl goes down.", false, 'V' },
    { "noclip", "Fly through walls", "Works while flying." },
    { "upright", "Never fall over", "" },
    { "size", "Goat size", "Turn up Camera distance in Visuals when you are huge." },
    { "invisible", "Invisible goat", "" },
    { "headbutt", "Mega headbutt", "Kicks too." },
    { "reach", "Long reach", "Hits everything in front of you from further away." },
    { "lick", "Long tongue", "Lick things from far away. The number is how many times further." },
    { "boombutt", "Exploding headbutt", "Kicks too." },
    { "boomtouch", "Explode on touch", "Everything you run into blows up." },
    { "repel", "Force field", "Pushes everything away from you." },
    { "magnet", "Magnet", "Pulls everything to you." },
    { "gravity", "Gravity", "0% is no gravity, below that things fall up." },
    { "time", "Game speed", "" },
    { "freeze", "Freeze everything but me", "" },
    { "people", "People", "" , true },
    { "box", "Boxes", "", true },
    { "name", "Names", "", true },
    { "lines", "Lines to them", "" },
    { "trophies", "Trophies", "The golden goats you have not picked up yet." },
    { "explosives", "Things that explode", "" },
    { "rides", "Rides", "" },
    { "fov", "Field of view", "" },
    { "zoom", "Camera distance", "" },
    { "nohud", "Hide the game's HUD", "" },
    { "crosshair", "Crosshair", "Shows where copies, teleports and explosions go." },
    { "watermark", "Watermark", "", true },
    { "keylist", "Key list", "Shows what is on and its key.", true },
    { "shoot", "Shoot the copies", "Copies fly out of you instead of landing where you look." },
    { "combo", "Combo never ends", "" },
    { "multiplier", "Lock multiplier", "" },
};

inline Slider g_sliders[SLIDERS] = {
    { "speed x", "Speed", "%.1fx", 1, 15, 0.5f, 3 },
    { "jump x", "Jump", "%.1fx", 1, 15, 0.5f, 3 },
    { "fly speed", "Fly speed", "%.0f", 500, 15000, 250, 3000 },
    { "size x", "Size", "%.2fx", 0.1f, 10, 0.05f, 3 },
    { "headbutt x", "Power", "%.0fx", 2, 100, 1, 15 },
    { "reach x", "Reach", "%.0fx", 2, 30, 1, 5 },
    { "lick x", "Tongue", "%.0fx", 2, 40, 1, 10 },
    { "boom x", "Explosion size", "%.1fx", 0.5f, 8, 0.5f, 1.5f },
    { "field radius", "Range", "%.0fm", 3, 60, 1, 12 },
    { "field power", "Power", "%.0f", 200, 6000, 100, 1500 },
    { "gravity x", "Gravity", "%.0f%%", -100, 300, 5, 25 },
    { "time x", "Speed", "%.2fx", 0.05f, 4, 0.05f, 0.35f },
    { "esp range", "Show within", "%.0fm", 20, 600, 10, 150 },
    { "fov x", "Field of view", "%.0f", 40, 150, 1, 105 },
    { "zoom x", "Distance", "%.0f", 50, 4000, 50, 700 },
    { "copies", "How many", "%.0f", 1, 25, 1, 1 },
    { "score", "Score", "%.0f", 10000, 10000000, 10000, 1000000 },
    { "multiplier x", "Multiplier", "%.0fx", 2, 500, 1, 50 },
};

struct Action { const char* id; const char* label; int key = 0; };
inline Action g_actions[ACTIONS] = {
    { "teleport", "Teleport to crosshair" }, { "save spot", "Remember this spot" }, { "load spot", "Go back to it" }, { "respawn", "Respawn" },
    { "boom", "Explosion at crosshair", 'B' }, { "drop all", "Knock everyone over" }, { "launch all", "Launch everyone" }, { "bring all", "Bring everyone here" },
    { "remove all", "Delete everyone" }, { "blow all", "Blow up everything" }, { "copy", "Copy what I look at", 'C' }, { "bike", "Bike" }, { "board", "Longboard" },
    { "cart", "Shopping cart" }, { "bomb", "Bomb" }, { "robot", "Robot goat" }, { "add score", "Add score" }, { "next trophy", "Go to the nearest trophy" },
    { "all trophies", "Pick up every trophy here" }, { "quests", "Finish every quest" }, { "unlock", "Unlock everything" }, { "restart", "Restart level" },
};

struct Goat { std::string name, type; Object* object; bool on = false; };
struct Mark { float x1, y1, x2, y2; int kind; std::string name; float meters; };

// Held only for short copies. The drawing thread waits on it, and the game can wait on the drawing thread.
inline std::mutex g_lock;
inline std::vector<Goat> g_goats;
inline std::vector<Mark> g_marks;
inline std::vector<int> g_queue;
inline std::vector<std::string> g_goatQueue;
inline std::string g_note;
inline ULONGLONG g_noteUntil;
inline bool g_playing, g_save;
inline float g_aspect = 16 / 9.f;

inline bool On(int id) { return g_toggles[id].on; }
inline float Value(int id) { return g_sliders[id].value; }
inline void Say(const std::string& text)
{
    std::lock_guard hold(g_lock);
    g_note = text;
    g_noteUntil = GetTickCount64() + 4000;
}

struct World
{
    Object *viewport, *info, *game, *player, *pawn, *goat, *cheats, *camera;
    Vec eye;
    Rot look;
    float fov;
};
inline World g_world;

struct Tracked { int index; Object* object; Object* type; };
enum Kind { PROP, NPC, TROPHY, EXPLOSIVE, RIDE, KINDS, IGNORED = KINDS };
inline std::vector<Tracked> g_things[KINDS], g_found[KINDS];
inline int g_scan;

// The original value of everything we change, so switching off puts back what the game or a goat power had set.
inline std::map<std::pair<Object*, std::string>, float> g_before;

inline void Hold(Object* o, const char* name, bool on, float times, bool replace = false)
{
    float* p = Prop<float>(o, name);
    if (!p)
        return;
    auto key = std::make_pair(o, std::string(name));
    auto known = g_before.find(key);
    if (on)
    {
        if (known == g_before.end())
            known = g_before.emplace(key, *p).first;
        *p = replace ? times : known->second * times;
    }
    else if (known != g_before.end())
    {
        *p = known->second;
        g_before.erase(known);
    }
}

inline void HoldInt(Object* o, const char* name, bool on, float times)
{
    int* p = Prop<int>(o, name);
    if (!p)
        return;
    auto key = std::make_pair(o, std::string(name));
    auto known = g_before.find(key);
    if (on)
    {
        if (known == g_before.end())
            known = g_before.emplace(key, (float)*p).first;
        *p = (int)(known->second * times);
    }
    else if (known != g_before.end())
    {
        *p = (int)known->second;
        g_before.erase(known);
    }
}

inline Kind KindOf(Object* type)
{
    static std::unordered_map<Object*, Kind> known;
    if (g_fields.empty())
        known.clear();
    auto it = known.find(type);
    if (it != known.end())
        return it->second;
    Kind kind = IGNORED;
    for (Object* c = type; c && kind == IGNORED; c = Raw<Object*>(c, at::Super))
    {
        std::string n = c->Name();
        kind = n == "GGNpc" ? NPC : n == "GGCollectibleActor" ? TROPHY : n == "GGExplosiveActorAbstract" ? EXPLOSIVE : n == "GGSVehicle" ? RIDE : n == "KActor" ? PROP : IGNORED;
    }
    return known[type] = kind;
}

inline bool Alive(const Tracked& t)
{
    auto& all = Objects();
    return t.index < all.count && all.data[t.index] == t.object && t.object->Class() == t.type && !Get<bool>(t.object, "bDeleteMe");
}

// All objects would take too long in one frame, so a slice is looked at each time.
inline void ScanSome()
{
    auto& all = Objects();
    for (int end = std::min(g_scan + 6000, all.count); g_scan < end; g_scan++)
    {
        Object* o = all.data[g_scan];
        // 0x200 marks the template every class has, which is not in the world.
        if (!o || !o->Class() || Raw<uint32_t>(o, at::Flags) & 0x200)
            continue;
        Kind kind = KindOf(o->Class());
        if (kind != IGNORED && Ref(o, "WorldInfo") == g_world.info)
            g_found[kind].push_back({ g_scan, o, o->Class() });
    }
    if (g_scan < all.count)
        return;
    g_scan = 0;
    for (int k = 0; k < KINDS; k++)
        g_things[k].swap(g_found[k]), g_found[k].clear();
}

inline std::vector<Object*> Things(Kind kind)
{
    std::vector<Object*> r;
    for (auto& t : g_things[kind])
        if (Alive(t))
            r.push_back(t.object);
    return r;
}

inline Vec Where(Object* actor) { return Get<Vec>(actor, "Location"); }

inline Object* FindClass(const std::string& path)
{
    std::string leaf = path.substr(path.find('.') + 1);
    auto& all = Objects();
    for (int n = 0; n < all.count; n++)
        if (Object* o = all.data[n]; o && o->Class() && o->Class()->Name() == "Class" && o->Name() == leaf && o->Path() == path)
            return o;
    return nullptr;
}

struct Hit { Object* actor; Vec at, normal; };

inline Hit Aim()
{
    Vec f, r, u;
    g_world.look.Axes(f, r, u);
    // Starts past the goat, which is between the camera and what it looks at.
    float skip = std::max(0.f, (Where(g_world.pawn) - g_world.eye).Dot(f) + 60 * Get<float>(g_world.pawn, "DrawScale"));
    Vec from = g_world.eye + f * skip, to = g_world.eye + f * 60000;
    Call c(g_world.pawn, "Trace");
    c.With("TraceEnd", to).With("TraceStart", from).With("bTraceActors", true).Go();
    Object* actor = c.Out<Object*>("ReturnValue");
    return { actor, actor ? c.Out<Vec>("HitLocation") : g_world.eye + f * 3000, c.Out<Vec>("HitNormal") };
}

inline bool Project(Vec p, float& x, float& y)
{
    Vec f, r, u, d = p - g_world.eye;
    g_world.look.Axes(f, r, u);
    float depth = d.Dot(f);
    if (depth < 10)
        return false;
    float k = 1 / tanf(g_world.fov * 3.14159265f / 360);
    x = 0.5f + 0.5f * k * d.Dot(r) / depth;
    y = 0.5f - 0.5f * k * g_aspect * d.Dot(u) / depth;
    return true;
}

inline Object* SpawnActor(Object* type, Vec at, Object* like = nullptr, Rot rot = {})
{
    if (!type)
        return nullptr;
    Call c(g_world.pawn, "Spawn");
    c.With("SpawnClass", type).With("SpawnOwner", g_world.goat).With("SpawnLocation", at).With("SpawnRotation", rot).With("ActorTemplate", like).With("bNoCollisionFail", true).Go();
    return c.Out<Object*>("ReturnValue");
}

inline void Explode(Vec at)
{
    static Object* world;
    static Object* bomb;
    if (world != g_world.info)
        world = g_world.info, bomb = FindClass("GoatGame.GGBombActor");
    // The bomb scores for its owner and expects a goat there.
    Object* b = g_world.goat ? SpawnActor(bomb, at) : nullptr;
    if (!b)
        return;
    float x = Value(BOOM_X);
    Set(b, "mDamageRadius", Get<float>(b, "mDamageRadius") * x);
    Set(b, "mExplosiveMomentum", Get<float>(b, "mExplosiveMomentum") * std::max(1.f, x));
    Call(b, "Explode").Go();
}

inline void Throw(Object* actor, Vec velocity)
{
    Object* body = Ref(actor, "CollisionComponent");
    if (KindOf(actor->Class()) == NPC)
    {
        if (!Get<bool>(actor, "mIsRagdoll"))
            Call(actor, "SetRagdoll").With("ragdoll", true).Go();
        body = Ref(actor, "Mesh");
    }
    Call(body, "WakeRigidBody").Go();
    Call(body, "SetRBLinearVelocity").With("NewVel", velocity).Go();
}

inline void Teleport(Vec to)
{
    if (Get<bool>(g_world.goat, "mIsRagdoll"))
        Call(Ref(g_world.goat, "Mesh"), "SetRBPosition").With("NewPos", to).Go();
    else
        Call(g_world.pawn, "SetLocation").With("NewLocation", to).Go();
}

inline void CopyAimed()
{
    Hit hit = Aim();
    Kind kind = hit.actor ? KindOf(hit.actor->Class()) : IGNORED;
    // Small things are hard to hit exactly, so close to the crosshair counts too.
    float nearest = 0.05f;
    for (Kind k : { NPC, PROP, EXPLOSIVE, RIDE })
        for (Object* o : kind == IGNORED ? Things(k) : std::vector<Object*>())
        {
            float x, y;
            Vec middle = Get<Vec>(k == NPC ? Ref(o, "Mesh") : Ref(o, "CollisionComponent"), "Bounds");
            if ((middle - g_world.eye).Length() > 4000 || !Project(middle, x, y))
                continue;
            float off = hypotf(x - 0.5f, (y - 0.5f) / g_aspect);
            if (off < nearest)
                nearest = off, hit = { o, middle, {} };
        }
    if (hit.actor)
        kind = KindOf(hit.actor->Class());
    if (kind == IGNORED || kind == TROPHY)
        return Say("Look at a person or a loose thing first.");
    Vec f, r, u;
    g_world.look.Axes(f, r, u);
    Object* body = Ref(hit.actor, "StaticMeshComponent");
    Object* type = kind == PROP || kind == EXPLOSIVE ? FindClass("GoatGame.GGKActorSpawnable") : hit.actor->Class();
    int made = 0;
    for (int n = 0; n < (int)Value(COPIES); n++)
    {
        Vec at = On(SHOOT) ? Where(g_world.pawn) + f * 200 + u * 80 + r * (float)((n % 5 - 2) * 60) : hit.at + Vec{ (float)(n % 5) * 90, (float)(n / 5) * 90, 90 };
        Object* o = SpawnActor(type, at, body ? nullptr : hit.actor);
        if (!o)
            continue;
        made++;
        if (body)
        {
            Object* mine = Ref(o, "StaticMeshComponent");
            Call(mine, "SetStaticMesh").With("NewMesh", Ref(body, "StaticMesh")).With("bForce", true).Go();
            Call(o, "SetDrawScale").With("NewScale", Get<float>(hit.actor, "DrawScale")).Go();
            Call(o, "SetDrawScale3D").With("NewScale3D", Get<Vec>(hit.actor, "DrawScale3D")).Go();
            Call(o, "SetPhysics").With("newPhysics", (uint8_t)10).Go();
            Call(mine, "InitRBPhys").Go();
        }
        // New things hang in the air until something touches them.
        if (On(SHOOT) || body)
            Throw(o, On(SHOOT) ? f * 3000 : Vec{ 0, 0, -50 });
    }
    Say(made ? "Made " + std::to_string(made) + "." : "The game won't copy that one.");
}

inline void LoadGoats()
{
    // Goats from an add-on only show while playing that add-on.
    std::string mode = g_world.game->Class()->Outer()->Name();
    std::vector<Goat> list;
    auto& all = Objects();
    for (int n = 0; n < all.count; n++)
    {
        Object* o = all.data[n];
        if (!o || !o->Class() || !(Raw<uint32_t>(o, at::Flags) & 0x200) || !o->Is("GGMutator") || !Ref(o, "mMutatorComponentClass"))
            continue;
        std::string path = o->Class()->Path(), package = path.substr(0, path.find('.'));
        if ((package == "GoatHeist" || package == "GoatSpace" || package == "GoatZombie") && package != mode)
            continue;
        auto title = Get<Array<wchar_t>>(o, "mDisplayName");
        std::string name;
        for (int c = 0; c + 1 < title.count; c++)
            name += title.data[c] < 128 ? (char)title.data[c] : title.data[c] == 0xf6 ? 'o' : '?';
        // Some have no title or a placeholder, so their class name is used.
        if (name.empty() || name[0] == '[')
        {
            std::string plain = o->Class()->Name().substr(9);
            if (plain == "GoatVR" || plain == "Inventory")
                continue;
            name.clear();
            for (char c : plain)
                name += (isupper(c) && !name.empty() ? std::string(" ") : "") + c;
        }
        list.push_back({ name, path, o->Class() });
    }
    std::sort(list.begin(), list.end(), [](auto& a, auto& b) { return a.name < b.name; });
    std::lock_guard hold(g_lock);
    g_goats = list;
}

struct ComponentSlot { Array<Object*> components; };

inline Object* ActiveGoat(Object* mutator)
{
    Object* wanted = Ref(DefaultOf(mutator), "mMutatorComponentClass");
    auto slots = Prop<ComponentSlot>(g_world.game, "mMutatorComponents");
    if (!slots || !g_world.goat)
        return nullptr;
    auto& mine = slots[std::clamp(Get<int>(g_world.goat, "mCachedSlotNr"), 0, 3)].components;
    for (int n = 0; n < mine.count; n++)
        if (mine.data[n] && mine.data[n]->Class() == wanted)
            return mine.data[n];
    return nullptr;
}

inline void SwitchGoat(const std::string& type)
{
    Object* mutator = nullptr;
    std::string name;
    {
        std::lock_guard hold(g_lock);
        for (auto& g : g_goats)
            if (g.type == type)
                mutator = g.object, name = g.name;
    }
    if (!mutator || !g_world.goat)
        return Say("Get off the ride first.");
    int slot = Get<int>(g_world.goat, "mCachedSlotNr");
    std::wstring wide(type.begin(), type.end());
    if (Object* active = ActiveGoat(mutator))
    {
        Call(active, "DetachFromPlayer").Go();
        Call(g_world.viewport, "RemoveMutatorEntry").With("mutClass", WideString(wide)).With("playerSlot", slot).Go();
        return Say(name + " is off. If something is still stuck on you, restart the level.");
    }
    // An entry left from before makes the game think it is already on.
    Call(g_world.viewport, "RemoveMutatorEntry").With("mutClass", WideString(wide)).With("playerSlot", slot).Go();
    Call(g_world.game, "SpawnMutator").With("inGoat", g_world.goat).With("mutatorClass", mutator).Go();
    Say(ActiveGoat(mutator) ? name + " is on." : name + " did not start.");
}

// The game only updates its counter when a combo ends.
inline void ShowScore()
{
    Object* widget = Ref(Ref(Ref(g_world.player, "myHUD"), "mHUDMovie"), "mScoreWidget");
    Call score(g_world.game, "GetScore");
    score.With("inPC", g_world.player).Go();
    float missing = Get<float>(widget, "mPendingScore") + score.Out<int>("ReturnValue") - Get<float>(widget, "mScore");
    Set(widget, "mPendingScore", missing);
    Set(widget, "mChunkSize", missing * 0.017f / std::max(0.1f, Get<float>(widget, "mSecondsToTick")));
    Call(widget, "StartScoreUpdate").Go();
}

inline std::vector<Object*> g_fuse;
inline Vec g_spot;
inline Object* g_spotWorld;

inline void Do(int id)
{
    Vec here = Where(g_world.pawn), f, r, u;
    g_world.look.Axes(f, r, u);
    auto dropAt = [&] { Hit h = Aim(); return h.at + h.normal * 60 + Vec{ 0, 0, 40 }; };
    switch (id)
    {
    case GO_AIM: { Hit h = Aim(); Teleport(h.at + h.normal * 60 + Vec{ 0, 0, 40 }); break; }
    case SAVE_SPOT: g_spot = here, g_spotWorld = g_world.info; Say("Spot remembered."); break;
    case LOAD_SPOT: g_spotWorld == g_world.info ? Teleport(g_spot + Vec{ 0, 0, 10 }) : Say("Remember a spot on this map first."); break;
    case RESPAWN: Call(g_world.goat, "Respawn").Go(); break;
    case BOOM_AIM: { Hit h = Aim(); Explode(h.at + h.normal * 20); break; }
    case DROP_ALL: for (Object* o : Things(NPC)) Throw(o, { 0, 0, 100 }); break;
    case LAUNCH_ALL: for (Object* o : Things(NPC)) Throw(o, { (float)(rand() % 800 - 400), (float)(rand() % 800 - 400), 2500 }); break;
    case BRING_ALL:
    {
        int n = 0;
        for (Object* o : Things(NPC))
        {
            float ring = 350.f + 130 * (n / 12), a = n % 12 * 0.5236f;
            Vec to = here + Vec{ cosf(a) * ring, sinf(a) * ring, 60 };
            Get<bool>(o, "mIsRagdoll") ? Call(Ref(o, "Mesh"), "SetRBPosition").With("NewPos", to).Go() : Call(o, "SetLocation").With("NewLocation", to).Go();
            if (Get<bool>(o, "mIsRagdoll"))
                Throw(o, {});
            n++;
        }
        Say("Brought " + std::to_string(n) + ".");
        break;
    }
    case REMOVE_ALL:
    {
        auto all = Things(NPC);
        for (Object* o : all)
            if (o != Ref(g_world.goat, "mGrabbedItem"))
                Call(o, "Destroy").Go();
        Say("Deleted " + std::to_string(all.size()) + ". Restart the level to get them back.");
        break;
    }
    case BLOW_ALL: g_fuse = Things(EXPLOSIVE); Say(std::to_string(g_fuse.size()) + " things are about to go off."); break;
    case COPY: CopyAimed(); break;
    case BIKE: Call(g_world.cheats, "SpawnBike").Go(); break;
    case BOARD: Call(g_world.cheats, "SpawnLongboard").Go(); break;
    case CART: Call(g_world.cheats, "SpawnShoppingCart").Go(); break;
    case BOMB: SpawnActor(FindClass("GoatGame.GGBombActor"), dropAt()); break;
    case ROBOT: Say(SpawnActor(FindClass("GoatGameContent.GGNpcGTwo"), dropAt()) ? "Robot goat is here." : "This map doesn't have the robot goat."); break;
    case ADD_SCORE: Call(g_world.game, "AddScore").With("score", (int)Value(SCORE)).With("inPC", g_world.player).Go(); ShowScore(); break;
    case NEXT_TROPHY:
    {
        Object* best = nullptr;
        for (Object* o : Things(TROPHY))
            if (!best || (Where(o) - here).Length() < (Where(best) - here).Length())
                best = o;
        best ? Teleport(Where(best) + Vec{ 0, 0, 30 }) : Say("No trophies left on this map.");
        break;
    }
    case ALL_TROPHIES: Call(g_world.cheats, "FindCollectible").With("nrOfNewFound", 100000).Go(); Say("Got every trophy that was left here."); break;
    case QUESTS: Call(g_world.cheats, "CompleteAllQuests").Go(); Say("Finished every quest that was open."); break;
    case UNLOCK_ALL: Call(g_world.cheats, "UnlockEverything").Go(); Say("Everything is unlocked."); break;
    case RESTART: Call(g_world.player, "RestartLevel").Go(); break;
    }
}

inline bool Find(Object* viewport)
{
    World w = {};
    w.viewport = viewport;
    auto players = Get<Array<Object*>>(viewport->Outer(), "GamePlayers");
    if (players.count < 1 || !players.data[0])
        return false;
    w.player = Ref(players.data[0], "Actor");
    w.pawn = Ref(w.player, "Pawn");
    w.info = Ref(w.player, "WorldInfo");
    w.game = Ref(w.info, "Game");
    w.camera = Ref(w.player, "PlayerCamera");
    if (!w.pawn || !w.game || !w.camera || !w.game->Is("GGGameInfo") || Get<bool>(w.game, "mIsMenuLevel"))
        return false;
    w.goat = w.pawn->Is("GGGoat") ? w.pawn : Ref(w.pawn, "Driver");
    if (w.goat && !w.goat->Is("GGGoat"))
        w.goat = nullptr;

    // A new level frees the old one's objects, and new ones can land on the same addresses.
    if (w.info != g_world.info)
    {
        g_fields.clear();
        g_before.clear();
        g_fuse.clear();
        g_scan = 0;
        for (int k = 0; k < KINDS; k++)
            g_things[k].clear(), g_found[k].clear();
    }
    // The shipped game leaves the developers' cheat functions switched off.
    if (!Ref(w.player, "CheatManager"))
        Call(w.player, "AddCheats").With("bForce", true).Go();
    w.cheats = Ref(w.player, "CheatManager");

    struct View { float time; Vec at; Rot rot; float fov; };
    View view = Get<View>(w.camera, "CameraCache");
    w.eye = view.at, w.look = view.rot, w.fov = view.fov;
    // Totals, air time and combos go to the public Steam leaderboards. This makes the function that sends them return right away.
    if (Object* board = Ref(w.player, "mLeaderboardHandler"))
        if (Object* send = Field(board->Class(), "FlushLeaderboards"))
        {
            auto script = Raw<Array<uint8_t>>(send, at::Script);
            script.data[0] = 0x04, script.data[1] = 0x0b;
        }

    bool fresh = w.info != g_world.info;
    g_world = w;
    if (fresh)
        LoadGoats();
    return true;
}

inline void Fly()
{
    static bool flying;
    Object* goat = g_world.goat;
    if (!goat || goat != g_world.pawn)
        return;
    if (!On(FLY))
    {
        if (flying)
        {
            flying = false;
            Set(goat, "bCollideWorld", true);
            Hold(goat, "AirSpeed", false, 0);
            Call(goat, "SetPhysics").With("newPhysics", (uint8_t)2).Go();
        }
        return;
    }
    flying = true;
    if (Get<bool>(goat, "mIsRagdoll"))
        Call(goat, "StandUp").Go();
    if (Get<uint8_t>(goat, "Physics") != 4)
        Call(goat, "SetPhysics").With("newPhysics", (uint8_t)4).Go();
    Set(goat, "bCollideWorld", !On(NOCLIP));
    Object* input = Ref(g_world.player, "PlayerInput");
    Vec f, r, u;
    g_world.look.Axes(f, r, u);
    auto stick = [&](const char* name) { float v = Get<float>(input, name); return fabsf(v) < 0.2f ? 0.f : v > 0 ? 1.f : -1.f; };
    auto held = [](int key) { return GetAsyncKeyState(key) & 0x8000 ? 1.f : 0.f; };
    Vec way = f * stick("RawJoyUp") + r * stick("RawJoyRight") + Vec{ 0, 0, held(VK_SPACE) - held(VK_CONTROL) };
    float speed = Value(FLY_SPEED) * (Get<bool>(goat, "mIsSprinting") ? 2 : 1);
    Hold(goat, "AirSpeed", true, speed, true);
    // Without this the goat slowly sinks.
    static Vec hover;
    if (way.Length() > 0)
        hover = Where(goat);
    else if ((Where(goat) - hover).Length() < 100)
        Call(goat, "SetLocation").With("NewLocation", hover).Go();
    else
        hover = Where(goat);
    Set(goat, "Velocity", way.Unit() * speed);
    Set(goat, "Acceleration", way.Unit());
}

inline void Field(float dt)
{
    static float wait;
    if ((wait += dt) < 0.1f || !(On(REPEL) || On(MAGNET)))
        return;
    wait = 0;
    Vec here = Where(g_world.pawn);
    float range = Value(FIELD_RADIUS) * 100;
    int moved = 0;
    for (Kind kind : { NPC, PROP, EXPLOSIVE })
        for (Object* o : Things(kind))
        {
            if (o == Ref(g_world.goat, "mGrabbedItem") || moved > 60)
                continue;
            Object* body = kind == NPC ? Ref(o, "Mesh") : Ref(o, "CollisionComponent");
            Vec away = Get<Vec>(body, "Bounds") - here;
            float apart = away.Length();
            // Without the gap a magnet keeps slamming things into the goat.
            if (apart > range || (On(MAGNET) && apart < 250))
                continue;
            moved++;
            Throw(o, away.Unit() * (On(REPEL) ? Value(FIELD_POWER) : -Value(FIELD_POWER)) + Vec{ 0, 0, On(REPEL) ? Value(FIELD_POWER) * 0.3f : 80 });
        }
}

inline std::string Label(Object* o, Kind kind)
{
    if (kind == TROPHY)
        return "Trophy";
    if (kind == EXPLOSIVE)
        return "Explosive";
    std::string n = o->Class()->Name();
    if (n == "GGNpc")
        return "Person";
    for (const char* cut : { "GG", "Npc", "NPC", "Content", "Abstract", "Agressive", "MMO" })
        if (size_t p = n.find(cut); p != std::string::npos)
            n.erase(p, strlen(cut));
    if (n == "GTwo")
        return "Robot goat";
    for (size_t p = 1; p < n.size(); p++)
        if (isupper(n[p]) && islower(n[p - 1]))
            n[p] = (char)tolower(n[p]), n.insert(p, " ");
    return n.empty() ? "Person" : n;
}

inline void MarkThings()
{
    std::vector<Mark> marks;
    struct Bounds { Vec center, extent; };
    for (auto [kind, id] : { std::pair{ NPC, PEOPLE }, { TROPHY, TROPHIES }, { EXPLOSIVE, EXPLOSIVES }, { RIDE, RIDES } })
    {
        if (!On(id))
            continue;
        for (Object* o : Things(kind))
        {
            float meters = (Where(o) - g_world.eye).Length() / 100;
            // Trophies are the thing to hunt for, so they show at any distance.
            if (kind != TROPHY && meters > Value(ESP_RANGE))
                continue;
            Object* body = kind == NPC ? Ref(o, "Mesh") : Ref(o, "CollisionComponent");
            Bounds b = Get<Bounds>(body, "Bounds");
            // Characters report a box with room for their animations.
            float fit = kind == NPC ? 0.6f : 1;
            Mark m = { 9, 9, -9, -9, kind, Label(o, kind), meters };
            bool seen = true;
            for (int c = 0; c < 8 && seen; c++)
            {
                float x = 0, y = 0;
                seen = Project(b.center + Vec{ c & 1 ? b.extent.x * fit : -b.extent.x * fit, c & 2 ? b.extent.y * fit : -b.extent.y * fit, c & 4 ? b.extent.z : -b.extent.z }, x, y);
                m.x1 = std::min(m.x1, x), m.y1 = std::min(m.y1, y), m.x2 = std::max(m.x2, x), m.y2 = std::max(m.y2, y);
            }
            if (seen && m.x2 > 0 && m.x1 < 1 && m.y2 > 0 && m.y1 < 1)
                marks.push_back(m);
        }
    }
    std::lock_guard hold(g_lock);
    g_marks.swap(marks);
}

inline void Tick(float dt)
{
    ScanSome();
    Object *goat = g_world.goat, *pawn = g_world.pawn, *info = g_world.info;

    static Object* last;
    if (goat && goat != last)
        last = goat, g_before.clear();

    for (const char* name : { "mWalkSpeed", "mSprintSpeed", "mStrafeSpeed", "mReverseSpeed", "mWalkAccelRate", "mSprintAccelRate", "mReverseAccelRate" })
        Hold(goat, name, On(SPEED), Value(SPEED_X));
    Hold(goat, "JumpZ", On(JUMP), Value(JUMP_X));
    Hold(goat, "mRagdollJumpZ", On(JUMP), Value(JUMP_X));
    Hold(goat, "mDoubleJumpThreshold", On(AIRJUMP), 1e6f, true);
    static bool airjump;
    if (On(AIRJUMP) || airjump)
    {
        airjump = On(AIRJUMP);
        Set(goat, "MultiJumpRemaining", airjump ? 99 : Get<int>(goat, "MaxMultiJump"));
        if (airjump)
            Set(goat, "bReadyToDoubleJump", true);
    }
    static bool upright;
    if (On(UPRIGHT) || upright)
    {
        upright = On(UPRIGHT);
        Set(goat, "mCanRagdollByVelocityOrImpact", !upright);
        if (upright && Get<bool>(goat, "mIsRagdoll"))
            Call(goat, "StandUp").Go();
        Set(goat, "mIsRagdollAllowed", !upright);
    }

    float size = On(BIG) ? Value(SIZE_X) : 1;
    static float lastSize = 1;
    static Object* sized;
    if (goat && goat == pawn && (size != lastSize || (goat != sized && size != 1)))
    {
        // Growing in place would push its feet through the ground, and it would fall out of the world.
        if (size > lastSize)
            Teleport(Where(goat) + Vec{ 0, 0, 60 * (size - lastSize) + 20 });
        Call(g_world.cheats, "ChangeSize").With("F", size).Go();
        lastSize = size, sized = goat;
    }
    static bool hidden;
    if (On(INVISIBLE) != hidden)
        hidden = On(INVISIBLE), Call(goat, "SetHidden").With("bNewHidden", hidden).Go();
    Fly();

    Hold(goat, "mAttackMomentumMultiplier", On(HEADBUTT), Value(HEADBUTT_X));
    auto abilities = Get<Array<Object*>>(goat, "mAbilities");
    for (int n = 0; n < abilities.count; n++)
        if (abilities.data[n])
        {
            HoldInt(abilities.data[n], "mRange", n == 2 ? On(LICK) : On(REACH), Value(n == 2 ? LICK_X : REACH_X));
            if (n != 2)
                HoldInt(abilities.data[n], "mDamage", On(HEADBUTT), Value(HEADBUTT_X));
        }

    Hold(info, "WorldGravityZ", On(GRAVITY), Value(GRAVITY_X) / 100);
    static bool timed;
    if (On(TIME) || timed)
    {
        float speed = On(TIME) ? Value(TIME_X) : 1;
        if (fabsf(Get<float>(g_world.game, "GameSpeed") - speed) > 0.01f)
            Call(g_world.game, "SetGameSpeed").With("t", speed).Go();
        timed = On(TIME);
    }
    static bool frozen;
    if (On(FREEZE) != frozen)
    {
        frozen = On(FREEZE);
        if (!frozen)
            Set(info, "bPlayersOnly", false);
        Set(info, "bPlayersOnlyPending", frozen);
    }
    Field(dt);

    Object* cam = g_world.camera;
    static bool locked;
    if (On(FOV) || locked)
    {
        locked = On(FOV);
        Set(cam, "bLockedFOV", locked);
        Set(cam, "LockedFOV", Value(FOV_X));
    }
    auto modes = Get<Array<Object*>>(cam, "mCameraModes");
    int mode = Get<uint8_t>(cam, "mCurrentCameraMode");
    if (mode < modes.count && modes.data[mode])
    {
        Hold(modes.data[mode], "mMaxZoomDistance", On(ZOOM), 5000, true);
        Hold(modes.data[mode], "mDesiredZoomDistance", On(ZOOM), Value(ZOOM_X), true);
    }
    static bool noHud;
    if (On(NOHUD) != noHud)
        noHud = On(NOHUD), Call(g_world.player, "ShowGameHUD").With("show", !noHud).Go();

    auto combos = Get<Array<Object*>>(g_world.game, "mComboManagers");
    if (combos.count && combos.data[0])
    {
        if (On(COMBO))
            Set(combos.data[0], "mTimeSinceLastScoreAdded", 0.f);
        if (On(MULTIPLIER))
            Set(combos.data[0], "mMultiplier", Value(MULTIPLIER_X));
    }

    // All at once would freeze the game for seconds.
    for (int n = 0; n < 3 && !g_fuse.empty(); n++)
    {
        Object* o = g_fuse.back();
        g_fuse.pop_back();
        for (auto& t : g_things[EXPLOSIVE])
            if (t.object == o && Alive(t))
                Call(o, "Explode").Go();
    }
    MarkThings();

    std::vector<int> todo;
    std::vector<std::string> goats;
    {
        std::lock_guard hold(g_lock);
        todo.swap(g_queue);
        goats.swap(g_goatQueue);
        for (auto& g : g_goats)
            g.on = ActiveGoat(g.object);
    }
    for (auto& type : goats)
        SwitchGoat(type);
    // Restarting is last because it throws away everything the others work on.
    std::sort(todo.begin(), todo.end());
    for (int id : todo)
        Do(id);
}

// Called for each event the game sends to the goat.
inline void GoatEvent(Object* goat, Object* event)
{
    if (goat != g_world.goat || !(On(BOOMBUTT) || On(BOOMTOUCH)))
        return;
    static int attack = -1, bump, crash;
    int name = Raw<int>(event, at::Name);
    if (attack < 0)
    {
        auto& names = *(Array<char*>*)at::Names;
        for (int n = 0; n < names.count; n++)
        {
            std::string s = NameText(n);
            if (s == "Attack") attack = n;
            if (s == "Bump") bump = n;
            if (s == "RigidBodyCollision") crash = n;
        }
    }
    static ULONGLONG next;
    static bool busy;
    ULONGLONG now = GetTickCount64();
    bool hit = On(BOOMBUTT) && name == attack, touch = On(BOOMTOUCH) && (name == bump || name == crash) && now > next;
    if (busy || !(hit || touch))
        return;
    busy = true;
    next = now + 350;
    Vec f, r, u;
    Get<Rot>(goat, "Rotation").Axes(f, r, u);
    float size = Get<float>(goat, "DrawScale");
    Explode(Where(goat) + f * (hit ? 130 * size : 70 * size));
    busy = false;
}
