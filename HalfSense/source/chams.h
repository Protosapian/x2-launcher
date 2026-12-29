#pragma once
#include "game.h"
#include <cmath>

inline const char* CHAM_STYLES[] = { "Liquid", "Water", "Solid", "Chrome", "Plasma", "Hologram", "Glow", "Wireframe", "Invisible" };

struct ChamColor { const char* name; float r, g, b; };
inline const ChamColor CHAM_COLORS[] = {
    { "White", 1, 1, 1 }, { "Red", 1, 0.08f, 0.08f }, { "Orange", 1, 0.45f, 0.05f }, { "Yellow", 1, 0.9f, 0.1f }, { "Green", 0.1f, 1, 0.2f },
    { "Cyan", 0.1f, 0.95f, 1 }, { "Blue", 0.1f, 0.3f, 1 }, { "Purple", 0.55f, 0.15f, 1 }, { "Pink", 1, 0.25f, 0.7f }, { "Black", 0.02f, 0.02f, 0.02f },
    { "Rainbow", 1, 1, 1 },
};

struct ChamSet
{
    std::string last;
    std::vector<std::filesystem::path> written;
};
inline ChamSet g_handChams, g_npcChams, g_itemChams;

inline std::filesystem::path ChamsFolder() { return std::filesystem::path(g_gameRoot) / "hl2" / "custom" / "x2chams"; }

inline void WriteTexture(const std::string& name, uint32_t flags, const std::function<void(float, float, uint8_t*)>& pixel)
{
    const int size = 256;
    std::vector<uint8_t> file(80 + size * size * 4);
    auto put = [&](size_t at, auto value) { memcpy(&file[at], &value, sizeof(value)); };
    memcpy(&file[0], "VTF", 4);
    put(4, 7u);
    put(8, 2u);
    put(12, 80u);
    put(16, (uint16_t)size);
    put(18, (uint16_t)size);
    put(20, flags | 0x300u); // no mips, no lod
    put(24, (uint16_t)1);
    put(32, 0.5f);
    put(36, 0.5f);
    put(40, 0.5f);
    put(48, 1.0f);
    put(52, 0u); // RGBA8888
    file[56] = 1;
    put(57, 0xFFFFFFFFu);
    put(63, (uint16_t)1);
    for (int y = 0; y < size; y++)
        for (int x = 0; x < size; x++)
            pixel(x / (float)size, y / (float)size, &file[80 + (y * size + x) * 4]);
    std::ofstream(ChamsFolder() / "materials" / "x2" / (name + ".vtf"), std::ios::binary).write((char*)file.data(), file.size());
}

// Only whole numbers of waves, so the texture tiles without seams while it scrolls.
inline float Waves(float u, float v)
{
    const float t = 6.2831853f;
    float wu = u + 0.06f * std::sin(t * (2 * v + u)) + 0.03f * std::sin(t * (3 * u - 2 * v));
    float wv = v + 0.06f * std::cos(t * (2 * u - v)) + 0.03f * std::cos(t * (3 * v + u));
    return 0.4f * std::sin(t * (2 * wu + wv)) + 0.3f * std::sin(t * (3 * wv - wu)) + 0.2f * std::sin(t * (4 * wu + 3 * wv)) + 0.1f * std::sin(t * (6 * wv - 5 * wu));
}

inline void ClearChamFiles()
{
    std::error_code ec;
    if (!g_gameRoot.empty())
        std::filesystem::remove_all(ChamsFolder() / "materials" / "models", ec);
    g_handChams = g_npcChams = g_itemChams = {};
}

// HL2 only looks for custom folders while it starts, so this has to exist before then.
inline void PrepareChams()
{
    std::error_code ec;
    std::filesystem::create_directories(ChamsFolder() / "materials" / "x2", ec);
    if (ec)
        return;
    auto level = [](uint8_t* p, float value) {
        p[0] = p[1] = p[2] = (uint8_t)std::clamp(value * 255, 0.0f, 255.0f);
        p[3] = 255;
    };
    WriteTexture("white", 0, [&](float, float, uint8_t* p) { level(p, 1); });
    WriteTexture("plasma", 0, [&](float u, float v, uint8_t* p) { level(p, std::pow(1 - std::fabs(Waves(u, v)), 4.0f) + 0.08f); });
    WriteTexture("scan", 0, [&](float, float v, uint8_t* p) { level(p, 0.12f + 0.88f * std::pow(0.5f + 0.5f * std::sin(v * 6.2831853f * 24), 3.0f)); });
    WriteTexture("liquid", 0x80, [](float u, float v, uint8_t* p) {
        const float e = 1 / 256.0f, strength = 0.05f;
        float dx = (Waves(u + e, v) - Waves(u - e, v)) / (2 * e) * strength, dy = (Waves(u, v + e) - Waves(u, v - e)) / (2 * e) * strength;
        float length = std::sqrt(dx * dx + dy * dy + 1);
        p[0] = (uint8_t)((-dx / length * 0.5f + 0.5f) * 255);
        p[1] = (uint8_t)((-dy / length * 0.5f + 0.5f) * 255);
        p[2] = (uint8_t)((1 / length * 0.5f + 0.5f) * 255);
        p[3] = 255;
    });
}

inline bool ChamsNeedRestart()
{
    DWORD pid;
    GetWindowThreadProcessId(g_game, &pid);
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    FILETIME started = {}, unused;
    GetProcessTimes(process, &started, &unused, &unused, &unused);
    CloseHandle(process);
    WIN32_FILE_ATTRIBUTE_DATA folder;
    return !GetFileAttributesExW(ChamsFolder().c_str(), GetFileExInfoStandard, &folder) || CompareFileTime(&folder.ftCreationTime, &started) > 0;
}

inline std::string ChamMaterial(const std::string& style, const ChamColor& color, float speed, bool throughWalls = false)
{
    auto vec = [&](float scale) {
        char text[64];
        snprintf(text, sizeof(text), "\"[%.3f %.3f %.3f]\"", color.r * scale, color.g * scale, color.b * scale);
        return std::string(text);
    };
    std::string body, proxies;
    auto scroll = [&](const char* var, float rate, int angle) {
        proxies += std::string("TextureScroll { texturescrollvar ") + var + " texturescrollrate " + std::to_string(rate * speed)
            + " texturescrollangle " + std::to_string(angle) + " }\n";
    };
    const char* tint = "$color2";
    std::string shader = "UnlitGeneric";
    if (style == "Liquid")
    {
        shader = "VertexLitGeneric";
        body = "$basetexture x2/white\n$color2 " + vec(0.55f) + "\n$bumpmap x2/liquid\n$halflambert 1\n$envmap env_cubemap\n$envmaptint \"[.45 .45 .45]\"\n"
            "$phong 1\n$phongexponent 35\n$phongboost 6\n$phongfresnelranges \"[.4 .7 1]\"\n";
        scroll("$bumptransform", 0.12f, 70);
    }
    else if (style == "Water")
    {
        shader = "Refract";
        tint = "$refracttint";
        body = "$normalmap x2/liquid\n$refractamount .12\n$bluramount 1\n$refracttint " + vec(1) + "\n";
        scroll("$bumptransform", 0.12f, 70);
    }
    else if (style == "Chrome")
    {
        shader = "VertexLitGeneric";
        tint = "$envmaptint";
        body = "$basetexture x2/white\n$color2 \"[.04 .04 .04]\"\n$envmap env_cubemap\n$envmaptint " + vec(1) + "\n";
    }
    else if (style == "Plasma")
    {
        body = "$basetexture x2/plasma\n$detail x2/plasma\n$detailscale 1\n$detailblendmode 1\n$detailblendfactor .6\n$color2 " + vec(1.3f) + "\n";
        scroll("$basetexturetransform", 0.15f, 60);
        scroll("$detailtexturetransform", 0.1f, 200);
    }
    else if (style == "Hologram")
    {
        body = "$basetexture x2/scan\n$additive 1\n$color2 " + vec(1) + "\n";
        scroll("$basetexturetransform", 0.08f, 90);
    }
    else if (style == "Glow")
        body = "$basetexture x2/white\n$additive 1\n$color2 " + vec(0.45f) + "\n";
    else if (style == "Wireframe")
        body = "$basetexture x2/white\n$wireframe 1\n$color2 " + vec(1) + "\n";
    else if (style == "Invisible")
        body = "$basetexture x2/white\n$no_draw 1\n";
    else
        body = "$basetexture x2/white\n$color2 " + vec(1) + "\n";

    if (!strcmp(color.name, "Rainbow"))
        for (int i = 0; i < 3; i++)
            proxies += std::string("Sine { resultvar \"") + tint + "[" + std::to_string(i) + "]\" sineperiod 4 sinemin .05 sinemax 1 timeoffset "
                + std::to_string(i * 4 / 3.0f) + " }\n";
    return shader + "\n{\n$model 1\n" + (throughWalls ? "$ignorez 1\n" : "") + body + (proxies.empty() ? "" : "Proxies\n{\n" + proxies + "}\n") + "}\n";
}

inline std::vector<std::string> MaterialsIn(const std::vector<std::string>& folders)
{
    std::vector<std::string> found;
    for (auto& folder : folders)
    {
        std::string prefix = "materials/models/" + folder;
        for (auto at = g_files.lower_bound(prefix); at != g_files.end() && at->first.rfind(prefix, 0) == 0; ++at)
            if (at->first.size() > 4 && at->first.substr(at->first.size() - 4) == ".vmt")
                found.push_back(at->first);
    }
    return found;
}

// mat_reloadmaterial takes parts of names split by *, and a console command can't be longer than 511 characters.
inline void ReloadMaterials(const std::vector<std::string>& folders)
{
    std::string command, list;
    for (auto& folder : folders)
    {
        if (list.size() > 380)
        {
            command += "mat_reloadmaterial \"" + list + "\";";
            list.clear();
        }
        list += (list.empty() ? "models/" : "*models/") + folder;
    }
    if (g_game && !list.empty())
        Send(command + "mat_reloadmaterial \"" + list + "\"");
}

inline void SetChams(ChamSet& set, const std::string& material, const std::vector<std::string>& folders, const std::vector<std::string>& reload)
{
    std::string state = material;
    for (auto& folder : folders)
        state += folder + "|";
    if (state == set.last)
        return;
    std::error_code ec;
    for (auto& file : set.written)
        std::filesystem::remove(file, ec);
    set.written.clear();
    set.last = folders.empty() ? "" : state;
    for (auto& path : MaterialsIn(folders))
    {
        std::filesystem::path file = ChamsFolder() / path;
        std::filesystem::create_directories(file.parent_path(), ec);
        if (!(std::ofstream(file) << material))
        {
            Say("Couldn't write to your HL2 folder. Run this as admin once.");
            return;
        }
        set.written.push_back(file);
    }
    ReloadMaterials(reload);
}

inline const std::vector<std::string> GUN_FOLDERS = { "weapons/v_" };
inline const std::vector<std::string> HAND_FOLDERS = { "weapons/v_hand/" };
inline const std::vector<std::string> ITEM_FOLDERS = { "items/", "weapons/w_" };
inline const std::vector<std::string> ENEMY_FOLDERS = { "combine_soldier/", "soldier_stripped/", "police/", "stalker/", "manhack/", "combine_scanner/",
    "shield_scanner/", "roller/", "combine_strider/", "gunship/", "combine_helicopter/", "combine_dropship/", "combine_turrets/", "combine_camera/",
    "zombie_classic/", "zombie_fast/", "zombie_poison/", "headcrab", "antlion/", "antlion_guard/", "barnacle/" };
inline const std::vector<std::string> FRIEND_FOLDERS = { "humans/", "alyx/", "breen/", "eli/", "gman/", "kleiner/", "monk/", "mossman/", "odessa/", "dog/",
    "vortigaunt/", "crow/", "pigeon/", "seagull/" };

inline std::vector<std::string> EveryoneFolders()
{
    std::vector<std::string> all = ENEMY_FOLDERS;
    all.insert(all.end(), FRIEND_FOLDERS.begin(), FRIEND_FOLDERS.end());
    return all;
}
