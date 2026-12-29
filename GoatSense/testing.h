#include <sstream>
static void Log(const std::string& s) { std::ofstream("C:\\goatsense-test\\out.txt", std::ios::app) << s << std::endl; }
static const char* Keep(const std::string& s) { static std::map<std::string, int> all; return all.emplace(s, 0).first->first.c_str(); }
static void RunTests()
{
    static int frame;
    if (++frame % 5)
        return;
    std::ifstream in("C:\\goatsense-test\\cmd.txt");
    if (!in)
        return;
    std::vector<std::string> lines;
    for (std::string l; std::getline(in, l);)
        lines.push_back(l);
    in.close();
    DeleteFileW(L"C:\\goatsense-test\\cmd.txt");
    for (auto& line : lines)
    {
        std::istringstream s(line);
        std::string verb, id, v;
        std::getline(s, verb, ','), std::getline(s, id, ','), std::getline(s, v, ',');
        if (verb == "t") for (auto& t : g_toggles) if (id == t.id) t.on = v == "1";
        if (verb == "s") for (auto& t : g_sliders) if (id == t.id) t.value = (float)atof(v.c_str());
        if (verb == "a") for (int n = 0; n < ACTIONS; n++) if (id == g_actions[n].id) Queue(n);
        if (verb == "g") { std::lock_guard hold(g_lock); g_goatQueue.push_back(id); }
        if (verb == "menu") g_open = id == "1", g_tab = atoi(v.c_str());
        if (verb == "goats") for (auto& g : g_goats) Log(g.name + " = " + g.type + (g.on ? " ON" : ""));
        if (verb == "cmd") { std::wstring c(id.begin(), id.end()); Call(g_world.player, "ConsoleCommand").With("Command", WideString(c)).Go(); }
        if (verb == "script") { Object* o = Ref(g_world.player, "mLeaderboardHandler"); Object* fn = Field(o->Class(), "FlushLeaderboards"); char b[400]; int p = 0; for (int n = 0x50; n < 0x88; n += 4) p += sprintf(b + p, "%x:%x ", n, Raw<int>(fn, n)); auto sc = Raw<Array<unsigned char>>(fn, 0x54); if (sc.count > 0 && sc.count < 4000) for (int n = 0; n < 12; n++) p += sprintf(b + p, "%02x ", sc.data[n]); Log(b); }
        if (verb == "ride") { Object* best = nullptr; for (Object* o : Things(RIDE)) if (!best || (Where(o) - Where(g_world.pawn)).Length() < (Where(best) - Where(g_world.pawn)).Length()) best = o; Call c(best, "DriverEnter"); c.With("userPawn", g_world.goat).Go(); Log("drive " + best->Name() + " " + std::to_string(c.Out<int>("ReturnValue"))); }
        if (verb == "note") Log("note: " + g_note);
        if (verb == "look") { auto p = Prop<Rot>(g_world.player, "Rotation"); p->pitch = atoi(id.c_str()); p->yaw = atoi(v.c_str()); }
        if (verb == "things") { std::string o; for (int k = 0; k < KINDS; k++) o += std::to_string(Things((Kind)k).size()) + " "; Log("prop npc trophy explosive ride: " + o + "marks " + std::to_string(g_marks.size())); }
        if (verb == "where") { Vec p = Where(g_world.pawn); char b[128]; snprintf(b, 128, "at %.0f %.0f %.0f speed %.0f pawn %s", p.x, p.y, p.z, Get<Vec>(g_world.pawn, "Velocity").Length(), g_world.pawn->Name().c_str()); Log(b); }
        if (verb == "f" || verb == "i" || verb == "b")
        {
            Object* o = v == "" || v == "goat" ? g_world.goat : v == "info" ? g_world.info : v == "cam" ? g_world.camera : v == "game" ? g_world.game : g_world.player;
            Log(id + " " + (verb == "f" ? std::to_string(Get<float>(o, Keep(id))) : verb == "i" ? std::to_string(Get<int>(o, Keep(id))) : std::to_string(Get<bool>(o, Keep(id)))));
        }
    }
}
