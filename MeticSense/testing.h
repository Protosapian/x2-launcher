#pragma once
inline void Tick(float)
{
    static bool once = (g_open = !getenv("ESP"), g_tab = atoi(getenv("TAB") ? getenv("TAB") : "0"), true);
    g_playing = once;
    for (int id : { GOD, AMMO, NORECOIL, RAGE, ANTIAIM, SILENT })
        g_toggles[id].on = true;
    if (g_guns.empty())
        for (const char* n : { "Service pistol", "Guard shotgun", "Service rifle", "Desert sniper", "Grenade launcher", "Flamethrower", "Katana", "Chainsaw", "Bat", "Hammer", "Double barrel", "Minigun", "Crossbow", "Molotov", "Harpoon", "Railgun", "RPG-7" })
            g_guns.push_back({ (int)g_guns.size(), n });
}
