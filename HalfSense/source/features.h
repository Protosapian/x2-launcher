#pragma once
#include "chams.h"

struct Setting
{
    const char *name, *info;
    double value, min, max, step;
    const char* suffix = "";
    std::vector<const char*> options = {};
};

struct Module
{
    const char *group, *name, *info;
    bool toggles;
    std::vector<Setting> settings;
    // Actions only use on(). Toggles call on() again whenever a setting changes or a map load may have reset the game.
    std::function<void(Module&)> on, off = nullptr, tick = nullptr;
    double interval = 0;
    bool repeatable = true;
    int key = 0;
    std::function<void(Module&)> changed = nullptr;
    bool active = false, keyDown = false;
    double next = 0;

    double get(int i) const { return settings[i].value; }
    std::string option(int i) const { return settings[i].options[(int)settings[i].value]; }
};

inline bool g_inGame;

inline std::string Num(double value)
{
    char text[32];
    snprintf(text, sizeof(text), "%g", std::round(value * 1000) / 1000);
    return text;
}

inline bool Held(int key) { return g_inGame && (GetAsyncKeyState(key) & 0x8000); }

inline const char* ENEMIES[] = {
    "npc_combine_s", "npc_metropolice", "npc_manhack", "npc_cscanner", "npc_clawscanner", "npc_rollermine", "npc_stalker",
    "npc_strider", "npc_hunter", "npc_zombie", "npc_zombie_torso", "npc_fastzombie", "npc_fastzombie_torso", "npc_poisonzombie",
    "npc_zombine", "npc_headcrab", "npc_headcrab_fast", "npc_headcrab_black", "npc_antlion", "npc_antlionguard",
};

inline std::string EachEnemy(const std::string& before, const std::string& after)
{
    std::string command;
    for (auto enemy : ENEMIES)
        command += before + enemy + after + ";";
    return command;
}

inline std::string Relationship(const std::string& name, const std::string& subject, const std::string& target, const char* disposition)
{
    return "ent_create ai_relationship targetname " + name + " subject " + subject + " target " + target
        + " disposition " + disposition + " rank 99 reciprocal 1 StartActive 1;";
}

inline std::string EndRelationship(const std::string& name)
{
    return "ent_fire " + name + " RevertToDefaultRelationship;ent_fire " + name + " kill";
}

inline std::string Explosion(double size)
{
    return "ent_create env_explosion targetname x2_boom iMagnitude " + Num(size) + ";ent_fire x2_boom Explode";
}

inline std::string Launch(double power) { return "ent_fire !player AddOutput \"basevelocity 0 0 " + Num(power) + "\""; }

inline std::string CivilWar(const std::string& name)
{
    return "ent_remove_all " + name + ";" + Relationship(name, "npc_combine_s", "npc_metropolice", "1")
        + Relationship(name, "npc_combine_s", "npc_combine_s", "1") + Relationship(name, "npc_metropolice", "npc_metropolice", "1");
}

inline const char* DAMAGE_CVARS[] = { "crowbar", "stunstick", "pistol", "smg1", "ar2", "357", "buckshot", "crossbow" };

inline const char* HORDE_CLASSES[] = { "npc_zombie", "npc_fastzombie", "npc_headcrab", "npc_antlion", "npc_manhack", "npc_combine_s" };
inline const char* PROP_GUN_MODELS[] = { "props_junk/watermelon01", "props_c17/oildrum001_explosive", "props_c17/furnituretoilet001a",
    "props_c17/doll01", "props_junk/gascan001a" };

inline std::vector<const char*> ColorNames()
{
    std::vector<const char*> names;
    for (auto& color : CHAM_COLORS)
        names.push_back(color.name);
    return names;
}

inline void ShowHandChams(Module& m)
{
    SetChams(g_handChams, ChamMaterial(m.option(0), CHAM_COLORS[(int)m.get(1)], (float)m.get(3)), m.get(2) ? GUN_FOLDERS : HAND_FOLDERS, GUN_FOLDERS);
}

inline void ShowNpcChams(Module& m)
{
    SetChams(g_npcChams, ChamMaterial(m.option(0), CHAM_COLORS[(int)m.get(1)], 1, m.get(2) != 0), m.get(3) ? EveryoneFolders() : ENEMY_FOLDERS, EveryoneFolders());
}

inline void ShowItemChams(Module& m)
{
    SetChams(g_itemChams, ChamMaterial(m.option(0), CHAM_COLORS[(int)m.get(1)], 1, true), ITEM_FOLDERS, ITEM_FOLDERS);
}

inline const char* SCREEN_EFFECTS[] = { "effects/combine_binocoverlay", "effects/tp_eyefx/tpeye", "effects/water_warp01", "effects/tp_refract", "effects/com_shield003a" };
inline const char* WEIRD_CVARS[] = { "mat_showlowresimage", "mat_normalmaps", "mat_drawflat", "mat_showmiplevels", "mat_luxels" };

inline std::string WeirdWorld(int on)
{
    std::string command;
    for (int i = 0; i < 5; i++)
        command += std::string(WEIRD_CVARS[i]) + (i == on ? " 1;" : " 0;");
    return command;
}

struct ChaosEvent { const char* name; std::string start, stop; };

inline const std::vector<ChaosEvent>& ChaosEvents()
{
    static const std::vector<ChaosEvent> events = {
        { "Moon gravity", "sv_gravity 80", "sv_gravity 600" },
        { "Heavy gravity", "sv_gravity 2400", "sv_gravity 600" },
        { "Slow motion", "host_timescale 0.35", "host_timescale 1" },
        { "Fast forward", "host_timescale 2.2", "host_timescale 1" },
        { "Wireframe", "mat_wireframe 1", "mat_wireframe 0" },
        { "Third person", "thirdperson", "firstperson" },
        { "No HUD", "cl_drawhud 0", "cl_drawhud 1" },
        { "Headcrab drop", "npc_create npc_headcrab x2_chaos;npc_create npc_headcrab_fast x2_chaos", "" },
        { "Manhacks", "npc_create npc_manhack x2_chaos", "" },
        { "Mystery barrel", "prop_physics_create props_c17/oildrum001_explosive.mdl", "" },
        { "Yeet", Launch(1100), "" },
        { "Boom", Explosion(120), "" },
        { "Enemies on fire", EachEnemy("ent_fire ", " IgniteLifetime 10"), "" },
        { "Combine civil war", CivilWar("x2_chaoswar"), EndRelationship("x2_chaoswar") },
        { "Free guns", "impulse 101", "" },
        { "Drunk", "sv_rollspeed 150;sv_rollangle 40", "sv_rollspeed 200;sv_rollangle 0" },
        { "Pixel vision", "mat_viewportupscale 1;mat_viewportscale 0.12", "mat_viewportscale 1" },
        { "Combine vision", "r_screenoverlay effects/combine_binocoverlay", "r_screenoverlay \"\"" },
        { "Fisheye", "fov 150", "fov 0" },
        { "Tunnel vision", "fov 25", "fov 0" },
        { "Ice skates", "sv_friction 0.2", "sv_friction 4" },
        { "Bad drugs", "mat_normalmaps 1", "mat_normalmaps 0" },
        { "NPC naptime", "ai_disable", "ai_disable" },
        { "Backup arrives", "ent_create npc_citizen targetname x2_chaos citizentype 3 additionalequipment weapon_smg1", "" },
    };
    return events;
}

inline int g_chaosNow = -1;
inline void Reapply();

inline void EndChaosEvent()
{
    if (g_chaosNow < 0)
        return;
    std::string stop = ChaosEvents()[g_chaosNow].stop;
    g_chaosNow = -1;
    if (stop.empty())
        return;
    Send(stop);
    Reapply();
}

inline std::vector<Module> g_modules = {
    { "Player", "Noclip", "Fly through walls.", true,
        { { "Speed", "How fast you fly.", 5, 1, 30, 1 } },
        [](Module& m) { Send("noclip;sv_noclipspeed " + Num(m.get(0))); },
        [](Module&) { Send("noclip;sv_noclipspeed 5"); }, nullptr, 0, false, 'V',
        [](Module& m) { Send("sv_noclipspeed " + Num(m.get(0))); } },
    { "Player", "God mode", "You can't take damage.", true, {},
        [](Module&) { Send("god"); }, [](Module&) { Send("god"); }, nullptr, 0, false },
    { "Player", "Invisible", "NPCs can't see you.", true, {},
        [](Module&) { Send("notarget"); }, [](Module&) { Send("notarget"); }, nullptr, 0, false },
    { "Player", "Speed", "Run faster.", true,
        { { "Multiplier", "How much faster you move.", 2.5, 1, 8, 0.1, "x" } },
        [](Module& m) {
            double x = m.get(0);
            Send("sv_maxspeed 4000;hl2_walkspeed " + Num(150 * x) + ";hl2_normspeed " + Num(190 * x) + ";hl2_sprintspeed " + Num(320 * x)
                + ";cl_forwardspeed " + Num(450 * x) + ";cl_backspeed " + Num(450 * x) + ";cl_sidespeed " + Num(450 * x));
        },
        [](Module&) { Send("sv_maxspeed 320;hl2_walkspeed 150;hl2_normspeed 190;hl2_sprintspeed 320;cl_forwardspeed 450;cl_backspeed 450;cl_sidespeed 450"); } },
    { "Player", "Super jump", "Jump way higher when you press Space.", true,
        { { "Power", "How hard you get launched.", 400, 100, 1500, 50 } },
        nullptr, nullptr,
        [](Module& m) {
            static bool down;
            bool now = Held(VK_SPACE);
            if (now && !down)
                Send(Launch(m.get(0)));
            down = now;
        } },
    { "Player", "Jetpack", "Hold Space to fly up.", true,
        { { "Thrust", "How fast you go up.", 60, 40, 200, 5 } },
        nullptr, nullptr,
        [](Module& m) { if (Held(VK_SPACE)) Send(Launch(m.get(0))); }, 0.05 },
    { "Player", "Bhop", "Hold Space to keep jumping, with full control in the air.", true,
        { { "Air control", "How hard you can turn and speed up in the air. Normal is 10.", 150, 10, 1000, 10 } },
        [](Module& m) { Send("sv_autojump 1;player_limit_jump_speed 0;sv_airaccelerate " + Num(m.get(0))); },
        [](Module&) { Send("sv_autojump 0;player_limit_jump_speed 1;sv_airaccelerate 10"); } },
    { "Player", "Teleport", "Puts you where you're aiming. Bind a key to it.", false, {},
        [](Module&) { if (Send("ent_teleport !player")) Say("Teleported."); } },
    { "Player", "Auto heal", "Keeps topping your health back up.", true,
        { { "Every", "Time between heals.", 1, 0.1, 10, 0.1, "s" } },
        nullptr, nullptr, [](Module& m) { m.interval = m.get(0); Send("ent_fire !player SetHealth 100"); }, 1 },
    { "Player", "Big steps", "Walk straight up walls and crates.", true,
        { { "Height", "How tall a step you can walk up. Normal is 18.", 80, 18, 400, 2 } },
        [](Module& m) { Send("sv_stepsize " + Num(m.get(0))); }, [](Module&) { Send("sv_stepsize 18"); } },
    { "Player", "Infinite sprint", "Sprint, flashlight and oxygen never run out.", true, {},
        [](Module&) { Send("sv_infinite_aux_power 1"); }, [](Module&) { Send("sv_infinite_aux_power 0"); } },
    { "Player", "Heal", "Fills your health and suit.", false, {},
        [](Module&) { if (Send("ent_fire !player SetHealth 100;give item_battery;give item_battery;give item_battery;give item_battery;give item_battery;give item_battery;give item_battery")) Say("Healed."); } },

    { "Weapons", "Give all weapons", "Every gun with full ammo, plus the suit.", false, {},
        [](Module&) { if (Send("impulse 101")) Say("Gave you everything."); } },
    { "Weapons", "Infinite ammo", "Keeps your spare ammo full. You still have to reload.", true, {},
        nullptr, nullptr, [](Module&) { Send("givecurrentammo"); }, 2 },
    { "Weapons", "One hit kill", "Your guns and crowbar kill anything they can hurt in one hit.", true, {},
        [](Module&) {
            std::string command;
            for (auto weapon : DAMAGE_CVARS)
                command += std::string("sk_plr_dmg_") + weapon + " 9999;";
            Send(command);
        },
        [](Module&) { Send("exec skill_manifest.cfg"); } },
    { "Weapons", "Super gravity gun", "The blue one from the Citadel. Works on people.", true, {},
        [](Module&) { Send("physcannon_mega_enabled 1"); }, [](Module&) { Send("physcannon_mega_enabled 0"); } },
    { "Weapons", "Telekinesis", "The gravity gun grabs heavy stuff from far away.", true,
        { { "Range", "How far you can grab from.", 3000, 250, 8000, 50 } },
        [](Module& m) { Send("physcannon_maxmass 100000;physcannon_pullforce 40000;physcannon_tracelength " + Num(m.get(0)) + ";physcannon_mega_tracelength " + Num(m.get(0))); },
        [](Module&) { Send("physcannon_maxmass 250;physcannon_pullforce 4000;physcannon_tracelength 250;physcannon_mega_tracelength 850"); } },
    { "Weapons", "Explosive bullets", "Everything you shoot at blows up. Turn on god mode first.", true,
        { { "Size", "How big the explosions are.", 100, 20, 500, 10 } },
        nullptr, nullptr, [](Module& m) { if (Held(VK_LBUTTON)) Send(Explosion(m.get(0))); }, 0.12 },

    { "Weapons", "Fire gun", "Sets the ground on fire where you shoot.", true,
        { { "Size", "How big the fires are.", 80, 20, 300, 10 } },
        nullptr, nullptr,
        [](Module& m) { if (Held(VK_LBUTTON)) Send("ent_create env_fire targetname x2_fire firesize " + Num(m.get(0)) + " health 12 fireattack 1 damagescale 10 spawnflags 132"); }, 0.2 },
    { "Weapons", "Super punt", "The gravity gun launches stuff way harder.", true,
        { { "Force", "Normal is 1500.", 20000, 1500, 100000, 500 } },
        [](Module& m) { Send("physcannon_minforce " + Num(m.get(0)) + ";physcannon_maxforce " + Num(m.get(0)) + ";player_throwforce " + Num(m.get(0))); },
        [](Module&) { Send("physcannon_minforce 700;physcannon_maxforce 1500;player_throwforce 1000"); } },
    { "Weapons", "Ragdoll force", "Explosions send bodies and props flying.", true,
        { { "Force", "Normal is 1.", 15, 1, 100, 1, "x" } },
        [](Module& m) { Send("phys_pushscale " + Num(m.get(0)) + ";phys_impactforcescale " + Num(m.get(0))); },
        [](Module&) { Send("phys_pushscale 1;phys_impactforcescale 1"); } },

    { "World", "Ice floors", "Everything is slippery.", true,
        { { "Grip", "Normal is 4.", 0.3, 0, 4, 0.1 } },
        [](Module& m) { Send("sv_friction " + Num(m.get(0))); }, [](Module&) { Send("sv_friction 4"); } },
    { "World", "Prop speed", "Physics runs faster or slower than you do.", true,
        { { "Speed", "0 freezes every prop.", 0.2, 0, 4, 0.1, "x" } },
        [](Module& m) { Send("phys_timescale " + Num(m.get(0))); }, [](Module&) { Send("phys_timescale 1"); } },
    { "World", "Gravity", "Changes how heavy everything is. Normal is 600.", true,
        { { "Amount", "Low is floaty, high is heavy.", 120, 0, 2400, 20 } },
        [](Module& m) { Send("sv_gravity " + Num(m.get(0))); }, [](Module&) { Send("sv_gravity 600"); } },
    { "World", "Time speed", "Slow motion or fast forward.", true,
        { { "Speed", "1 is normal.", 0.3, 0.1, 4, 0.05, "x" } },
        [](Module& m) { Send("host_timescale " + Num(m.get(0))); }, [](Module&) { Send("host_timescale 1"); } },
    { "World", "Freeze NPCs", "Everyone stops thinking.", true, {},
        [](Module&) { Send("ai_disable"); }, [](Module&) { Send("ai_disable"); }, nullptr, 0, false },
    { "World", "Combine on your side", "Soldiers and metrocops stop attacking you and act friendly.", true, {},
        [](Module&) { Send("ent_remove_all x2_ally;" + Relationship("x2_ally", "npc_combine_s", "player", "3") + Relationship("x2_ally", "npc_metropolice", "player", "3")
            + Relationship("x2_ally", "npc_manhack", "player", "3")); },
        [](Module&) { Send(EndRelationship("x2_ally")); } },
    { "World", "Kill all enemies", "Drops every enemy on the map.", false, {},
        [](Module&) { if (Send(EachEnemy("ent_fire ", " SetHealth 0"))) Say("Killed every enemy."); } },

    { "Fun", "Chaos mode", "A random event every few seconds. Its name shows on screen.", true,
        { { "Every", "Time between events.", 15, 5, 120, 1, "s" } },
        nullptr, [](Module&) { EndChaosEvent(); },
        [](Module& m) {
            m.interval = m.get(0);
            EndChaosEvent();
            static int last = -1;
            int pick = rand() % ChaosEvents().size();
            if (pick == last)
                pick = (pick + 1) % ChaosEvents().size();
            g_chaosNow = last = pick;
            const ChaosEvent& event = ChaosEvents()[pick];
            Send(event.start);
            Send(std::string("ent_create game_text targetname x2_title message \"") + event.name
                + "\" x -1 y 0.2 channel 4 color \"255 255 255\" fadein 0.1 fadeout 0.5 holdtime 3 spawnflags 1;ent_fire x2_title Display;ent_fire x2_title kill \"\" 1");
            Say(std::string("Chaos: ") + event.name);
        }, 1 },
    { "Fun", "Combine civil war", "Every soldier and metrocop hates every other one.", true, {},
        [](Module&) { Send(CivilWar("x2_war")); }, [](Module&) { Send(EndRelationship("x2_war")); } },
    { "Fun", "Prop gun", "Every shot leaves a prop where you're aiming.", true,
        { { "Prop", "What you shoot.", 0, 0, 5, 1, "", { "Last from prop menu", "Watermelon", "Explosive barrel", "Toilet", "Doll", "Gas can" } } },
        nullptr, nullptr, [](Module& m) { if (Held(VK_LBUTTON)) SpawnProp(m.get(0) ? PROP_GUN_MODELS[(int)m.get(0) - 1] : g_lastProp); }, 0.2 },
    { "Fun", "NPC gun", "Every shot spawns an NPC.", true,
        { { "NPC", "Who you shoot.", 0, 0, 5, 1, "", { "Headcrab", "Manhack", "Crow", "Antlion", "Zombie", "Rollermine" } } },
        nullptr, nullptr,
        [](Module& m) {
            static const char* classes[] = { "npc_headcrab", "npc_manhack", "npc_crow", "npc_antlion", "npc_zombie", "npc_rollermine" };
            if (!Held(VK_LBUTTON))
                return;
            std::string name = NextName();
            Spawn(std::string("npc_create ") + classes[(int)m.get(0)] + " " + name, name, Lower(m.option(0)));
        }, 0.3 },
    { "Fun", "Drunk", "Your head tilts when you move sideways.", true,
        { { "Tilt", "How far you lean.", 30, 5, 90, 5 } },
        [](Module& m) { Send("sv_rollspeed 150;sv_rollangle " + Num(m.get(0))); }, [](Module&) { Send("sv_rollspeed 200;sv_rollangle 0"); } },
    { "Fun", "Horde", "Keeps spawning enemies where you're aiming.", true,
        { { "Enemy", "What spawns.", 0, 0, 5, 1, "", { "Zombie", "Fast zombie", "Headcrab", "Antlion", "Manhack", "Combine soldier" } },
          { "Every", "Time between spawns.", 3, 0.5, 30, 0.5, "s" } },
        nullptr, nullptr,
        [](Module& m) {
            m.interval = m.get(1);
            if (!g_inGame)
                return;
            std::string name = NextName();
            Spawn(std::string("npc_create_equipment \"") + ((int)m.get(0) == 5 ? "weapon_smg1" : "") + "\";npc_create "
                + HORDE_CLASSES[(int)m.get(0)] + " " + name, name, Lower(m.option(0)));
        }, 1 },
    { "Fun", "Burn enemies", "Sets every enemy on fire.", false, {},
        [](Module&) { if (Send(EachEnemy("ent_fire ", " IgniteLifetime 20"))) Say("Everyone's on fire."); } },
    { "Fun", "Dissolve enemies", "Turns every enemy to dust like a combine ball.", false, {},
        [](Module&) {
            if (Send("ent_create env_entity_dissolver targetname x2_dust dissolvetype 0 magnitude 1;" + EachEnemy("ent_fire x2_dust Dissolve ", "") + "ent_fire x2_dust kill \"\" 1"))
                Say("Dusted.");
        } },
    { "Fun", "Resize target", "Makes the person or prop you're aiming at bigger or smaller.", false,
        { { "Size", "1 is normal.", 3, 0.2, 8, 0.1, "x" } },
        [](Module& m) { if (Send("ent_fire !picker SetModelScale \"" + Num(m.get(0)) + " 0 0\"")) Say("Resized to " + Num(m.get(0)) + "x."); } },
    { "Fun", "Ignite target", "Sets what you're aiming at on fire.", false, {},
        [](Module&) { if (Send("ent_fire !picker Ignite")) Say("Lit it up."); } },
    { "Fun", "Explode target", "Blows up where you're aiming.", false,
        { { "Size", "How big the explosion is.", 200, 20, 1000, 20 } },
        [](Module& m) { if (Send(Explosion(m.get(0)))) Say("Boom."); } },
    { "Fun", "Yeet yourself", "Launches you into the sky.", false,
        { { "Power", "How high you go.", 1200, 300, 3500, 100 } },
        [](Module& m) { if (Send(Launch(m.get(0)))) Say("Bye."); } },

    { "Visuals", "Hand chams", "Gives your hands a custom material. Can do your guns too.", true,
        { { "Style", "How it looks.", 0, 0, 8, 1, "", { std::begin(CHAM_STYLES), std::end(CHAM_STYLES) } },
          { "Color", "Rainbow keeps changing.", 5, 0, 10, 1, "", ColorNames() },
          { "Apply to", "Just your hands, or your guns as well.", 0, 0, 1, 1, "", { "Hands", "Hands and guns" } },
          { "Flow speed", "How fast liquid, water, plasma and hologram move.", 1, 0, 5, 0.1, "x" } },
        ShowHandChams, [](Module&) { SetChams(g_handChams, "", {}, GUN_FOLDERS); }, nullptr, 0, false, 0, ShowHandChams },
    { "Visuals", "NPC chams", "Recolors NPCs and shows them through walls.", true,
        { { "Style", "How they look.", 0, 0, 5, 1, "", { "Solid", "Glow", "Plasma", "Hologram", "Wireframe", "Liquid" } },
          { "Color", "Rainbow keeps changing.", 1, 0, 10, 1, "", ColorNames() },
          { "Through walls", "See them behind stuff.", 1, 0, 1, 1, "", { "Off", "On" } },
          { "Who", "Just enemies, or friends too.", 0, 0, 1, 1, "", { "Enemies", "Everyone" } } },
        ShowNpcChams, [](Module&) { SetChams(g_npcChams, "", {}, EveryoneFolders()); }, nullptr, 0, false, 0, ShowNpcChams },
    { "Visuals", "Item ESP", "Shows weapons, ammo and health through walls.", true,
        { { "Style", "How they look.", 0, 0, 3, 1, "", { "Solid", "Glow", "Plasma", "Wireframe" } },
          { "Color", "Rainbow keeps changing.", 4, 0, 10, 1, "", ColorNames() } },
        ShowItemChams, [](Module&) { SetChams(g_itemChams, "", {}, ITEM_FOLDERS); }, nullptr, 0, false, 0, ShowItemChams },
    { "Visuals", "Fullbright", "No shadows or darkness, everything is lit.", true, {},
        [](Module&) { Send("mat_fullbright 1"); }, [](Module&) { Send("mat_fullbright 0"); } },
    { "Visuals", "World FOV", "Zooms the whole view out or in.", true,
        { { "FOV", "Normal is 75.", 110, 20, 160, 1 } },
        [](Module& m) { Send("fov " + Num(m.get(0))); }, [](Module&) { Send("fov 0"); } },
    { "Visuals", "Custom fog", "Puts colored fog over the map.", true,
        { { "Color", "Rainbow counts as white here.", 7, 0, 10, 1, "", ColorNames() },
          { "Distance", "How far you can see.", 1500, 200, 8000, 100 },
          { "Thickness", "How solid the fog gets.", 0.9, 0.1, 1, 0.05 } },
        [](Module& m) {
            const ChamColor& c = CHAM_COLORS[(int)m.get(0)];
            std::string color = "\"" + Num(std::round(c.r * 255)) + " " + Num(std::round(c.g * 255)) + " " + Num(std::round(c.b * 255)) + "\"";
            Send("fog_override 1;fog_enable 1;fog_enableskybox 1;fog_color " + color + ";fog_colorskybox " + color + ";fog_start 0;fog_startskybox 0;fog_end "
                + Num(m.get(1)) + ";fog_endskybox " + Num(m.get(1)) + ";fog_maxdensity " + Num(m.get(2)) + ";fog_maxdensityskybox " + Num(m.get(2)));
        },
        [](Module&) { Send("fog_override 0;fog_enable -1;fog_enableskybox -1"); } },
    { "Visuals", "Screen effect", "Puts a filter over your screen.", true,
        { { "Effect", "Which filter.", 0, 0, 4, 1, "", { "Combine vision", "Teleport", "Underwater", "Ripple", "Shield" } } },
        [](Module& m) { Send(std::string("r_screenoverlay ") + SCREEN_EFFECTS[(int)m.get(0)]); }, [](Module&) { Send("r_screenoverlay \"\""); } },
    { "Visuals", "Brightness", "Makes the game darker or blown out. Needs HDR on.", true,
        { { "Amount", "1 is about normal.", 3, 0.1, 10, 0.1 } },
        [](Module& m) { Send("mat_force_tonemap_scale " + Num(m.get(0))); }, [](Module&) { Send("mat_force_tonemap_scale 0"); } },
    { "Visuals", "Pixelate", "Makes the game look like it's from 1996.", true,
        { { "Quality", "Lower means bigger pixels.", 0.2, 0.05, 1, 0.05 } },
        [](Module& m) { Send("mat_viewportupscale 1;mat_viewportscale " + Num(m.get(0))); }, [](Module&) { Send("mat_viewportscale 1"); } },
    { "Visuals", "Weird world", "Swaps every texture for something cursed.", true,
        { { "Look", "Which look.", 0, 0, 4, 1, "", { "Mush textures", "Rainbow bumps", "Flat", "Mip colors", "Grid" } } },
        [](Module& m) { Send(WeirdWorld((int)m.get(0))); }, [](Module&) { Send(WeirdWorld(-1)); } },
    { "Visuals", "No sky", "Turns the sky off.", true, {},
        [](Module&) { Send("r_skybox 0;r_3dsky 0"); }, [](Module&) { Send("r_skybox 1;r_3dsky 1"); } },
    { "Visuals", "Wireframe models", "NPCs and props turn into lines.", true, {},
        [](Module&) { Send("r_drawothermodels 2"); }, [](Module&) { Send("r_drawothermodels 1"); } },
    { "Visuals", "FPS and speed", "Shows your FPS, position and speed.", true, {},
        [](Module&) { Send("cl_showfps 1;cl_showpos 1"); }, [](Module&) { Send("cl_showfps 0;cl_showpos 0"); } },
    { "Visuals", "Wireframe", "See the world as lines, enemies through walls included.", true, {},
        [](Module&) { Send("mat_wireframe 1"); }, [](Module&) { Send("mat_wireframe 0"); } },
    { "Visuals", "Third person", "See Gordon from behind.", true,
        { { "Distance", "How far back the camera is.", 120, 40, 400, 10 } },
        [](Module& m) { Send("thirdperson;cam_idealdist " + Num(m.get(0))); }, [](Module&) { Send("firstperson;cam_idealdist 150"); } },
    { "Visuals", "Weapon FOV", "Moves your gun further out or closer in. Normal is 54.", true,
        { { "FOV", "Higher makes the gun look smaller.", 80, 30, 130, 1 } },
        [](Module& m) { Send("viewmodel_fov " + Num(m.get(0))); }, [](Module&) { Send("viewmodel_fov 54"); } },
    { "Visuals", "Hide HUD", "Clean screen for clips.", true, {},
        [](Module&) { Send("cl_drawhud 0"); }, [](Module&) { Send("cl_drawhud 1"); } },
};

inline void SetModule(Module& m, bool active)
{
    if (!g_game)
    {
        Say("HL2 isn't running.");
        return;
    }
    if (!m.toggles)
    {
        m.on(m);
        return;
    }
    m.active = active;
    m.next = 0;
    if (active && m.on)
        m.on(m);
    if (!active && m.off)
        m.off(m);
    Say(std::string(m.name) + (active ? " on." : " off."));
    if (active && (strstr(m.name, "chams") || !strcmp(m.name, "Item ESP")) && ChamsNeedRestart())
        Say("Restart HL2 once so it can see the chams folder. After that it works live.");
}

inline void Reapply()
{
    for (auto& m : g_modules)
        if (m.active && m.on && m.repeatable)
            m.on(m);
}

inline void SettingChanged(Module& m)
{
    if (!m.active)
        return;
    if (m.repeatable && m.on)
        m.on(m);
    else if (m.changed)
        m.changed(m);
}

inline void Panic()
{
    for (auto& m : g_modules)
        if (m.active)
            SetModule(m, false);
    Say("Everything is off.");
}

inline void RunModules(double now)
{
    static double reapplyAt;
    if (!g_game)
    {
        if (!g_handChams.last.empty() || !g_npcChams.last.empty() || !g_itemChams.last.empty())
            ClearChamFiles();
        for (auto& m : g_modules)
            m.active = false;
        g_chaosNow = -1;
        return;
    }
    // Loading a map runs skill.cfg and can reset cvars, so anything that is still on gets sent again.
    if (now > reapplyAt)
    {
        reapplyAt = now + 5;
        for (auto& m : g_modules)
            if (m.active && m.on && m.repeatable && !strstr(m.name, "Combine"))
                m.on(m);
    }
    for (auto& m : g_modules)
        if (m.active && m.tick && now >= m.next)
        {
            m.tick(m);
            m.next = now + m.interval;
        }
}
