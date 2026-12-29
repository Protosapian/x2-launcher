#pragma once
#include "archive.h"
#include <cctype>
#include <cmath>

struct Vertex { float pos[3], normal[3], uv[2]; };

struct TextureData
{
    enum Format { None, RGBA, BC1, BC2, BC3 } format = None;
    struct Mip { int width, height; std::vector<uint8_t> data; };
    std::vector<Mip> mips;
};

struct ModelPart
{
    uint32_t start, count;
    int texture; // index into skin families, not into textures
};

struct MaterialData
{
    TextureData texture;
    bool alphaTest = false, translucent = false, noCull = false;
};

struct ModelData
{
    std::vector<Vertex> vertices;
    std::vector<uint32_t> indices;
    std::vector<ModelPart> parts;
    std::vector<MaterialData> materials;
    std::vector<std::vector<int>> skins;
    float mins[3], maxs[3], mass = 0;
    bool ok = false;
};

// Reads out of bounds come back as zero, so a broken file gives a broken picture instead of a crash.
struct Bytes
{
    const std::vector<uint8_t>& data;
    template <class T> T at(size_t offset) const
    {
        T value{};
        if (offset + sizeof(T) <= data.size())
            memcpy(&value, &data[offset], sizeof(T));
        return value;
    }
    int i32(size_t offset) const { return at<int>(offset); }
    std::string str(size_t offset) const
    {
        std::string text;
        while (offset < data.size() && data[offset])
            text += (char)data[offset++];
        return text;
    }
};

inline TextureData LoadTexture(const std::string& name, int maxSize)
{
    TextureData texture;
    std::vector<uint8_t> file = ReadGameFile("materials/" + name + ".vtf");
    Bytes b{ file };
    if (file.size() < 64 || memcmp(file.data(), "VTF", 4))
        return texture;
    int minor = b.i32(8), width = b.at<uint16_t>(16), height = b.at<uint16_t>(18), frames = std::max<int>(1, b.at<uint16_t>(24));
    int format = b.i32(52), mipCount = file[56], lowFormat = b.i32(57), lowW = file[61], lowH = file[62];
    int depth = minor >= 2 ? std::max<int>(1, b.at<uint16_t>(63)) : 1;
    int faces = b.i32(20) & 0x4000 ? 6 : 1;
    size_t at = b.i32(12);
    if (minor >= 3)
    {
        int resources = b.i32(68);
        for (int i = 0; i < resources && i < 32; i++)
            if ((b.i32(80 + i * 8) & 0xFFFFFF) == 0x30)
                at = b.i32(84 + i * 8);
    }
    else if (lowFormat != -1)
        at += (size_t)std::max(1, (lowW + 3) / 4) * std::max(1, (lowH + 3) / 4) * 8;

    int pixel = 0;
    switch (format)
    {
    case 0: case 1: case 11: case 12: case 16: pixel = 4; texture.format = TextureData::RGBA; break;
    case 2: case 3: pixel = 3; texture.format = TextureData::RGBA; break;
    case 5: pixel = 1; texture.format = TextureData::RGBA; break;
    case 6: pixel = 2; texture.format = TextureData::RGBA; break;
    case 13: case 20: texture.format = TextureData::BC1; break;
    case 14: texture.format = TextureData::BC2; break;
    case 15: texture.format = TextureData::BC3; break;
    default: return texture;
    }
    // Smallest mip comes first.
    for (int level = mipCount - 1; level >= 0; level--)
    {
        int w = std::max(1, width >> level), h = std::max(1, height >> level);
        size_t size = pixel ? (size_t)w * h * pixel : (size_t)((w + 3) / 4) * ((h + 3) / 4) * (texture.format == TextureData::BC1 ? 8 : 16);
        if (at + size > file.size())
            break;
        if (std::max(w, h) <= maxSize || level == mipCount - 1)
        {
            TextureData::Mip mip = { w, h, {} };
            const uint8_t* p = &file[at];
            if (!pixel)
                mip.data.assign(p, p + size);
            else
            {
                mip.data.resize((size_t)w * h * 4);
                for (int i = 0; i < w * h; i++, p += pixel)
                {
                    uint8_t* out = &mip.data[(size_t)i * 4];
                    uint8_t c[4] = { p[0], p[pixel > 2 ? 1 : 0], p[pixel > 2 ? 2 : 0], 255 };
                    if (format == 0) c[3] = p[3];
                    if (format == 1) c[0] = p[3], c[1] = p[2], c[2] = p[1], c[3] = p[0];
                    if (format == 11) c[0] = p[1], c[1] = p[2], c[2] = p[3], c[3] = p[0];
                    if (format == 3 || format == 12 || format == 16) std::swap(c[0], c[2]);
                    if (format == 12) c[3] = p[3];
                    if (format == 6) c[3] = p[1];
                    memcpy(out, c, 4);
                }
            }
            texture.mips.insert(texture.mips.begin(), std::move(mip));
        }
        at += size * frames * faces * depth;
    }
    if (texture.mips.empty() || (!pixel && (texture.mips[0].width % 4 || texture.mips[0].height % 4)))
        texture.format = TextureData::None;
    return texture;
}

inline std::string CleanPath(std::string path)
{
    path = Lower(path);
    std::replace(path.begin(), path.end(), '\\', '/');
    std::string out;
    for (char c : path)
        if (c != '/' || (!out.empty() && out.back() != '/'))
            out += c;
    return out;
}

inline std::map<std::string, std::string> ReadMaterial(const std::string& path, int depth = 0)
{
    std::vector<uint8_t> file = ReadGameFile(path);
    std::map<std::string, std::string> values;
    std::vector<std::string> tokens;
    std::vector<bool> quoted;
    for (size_t i = 0; i < file.size();)
    {
        char c = (char)file[i];
        if (isspace((unsigned char)c) || !c) { i++; continue; }
        if (c == '/' && i + 1 < file.size() && file[i + 1] == '/')
        {
            while (i < file.size() && file[i] != '\n') i++;
            continue;
        }
        std::string token;
        bool quote = c == '"';
        if (quote)
        {
            for (i++; i < file.size() && file[i] != '"'; i++) token += (char)file[i];
            i++;
        }
        else if (c == '{' || c == '}')
            token = c, i++;
        else
            while (i < file.size() && !isspace(file[i]) && file[i] != '{' && file[i] != '}' && file[i] != '"') token += (char)file[i++];
        tokens.push_back(Lower(token));
        quoted.push_back(quote);
    }
    if (tokens.empty())
        return values;
    values["shader"] = tokens[0];
    std::vector<std::string> blocks;
    auto is = [&](size_t i, const char* text) { return i < tokens.size() && !quoted[i] && tokens[i] == text; };
    for (size_t i = 1; i < tokens.size();)
    {
        if (is(i, "{")) { blocks.push_back(""); i++; continue; }
        if (is(i, "}")) { if (!blocks.empty()) blocks.pop_back(); i++; continue; }
        if (is(i + 1, "{")) { blocks.push_back(tokens[i]); i += 2; continue; }
        if (i + 1 >= tokens.size())
            break;
        // Fallback blocks for old cards start with '<' or name another shader. Proxies aren't textures.
        bool use = std::all_of(blocks.begin(), blocks.end(), [](const std::string& b) {
            return b.empty() || b == "insert" || b == "replace" || b[0] == '>'; });
        if (use)
            values[tokens[i]] = tokens[i + 1];
        i += 2;
    }
    if (values["shader"] == "patch" && depth < 4)
    {
        auto base = ReadMaterial(CleanPath(values["include"]), depth + 1);
        for (auto& [key, value] : values)
            if (key != "shader" && key != "include")
                base[key] = value;
        return base;
    }
    return values;
}

inline MaterialData LoadMaterial(const std::vector<std::string>& candidates, int maxSize)
{
    MaterialData material;
    for (auto& path : candidates)
    {
        if (!g_files.count(path))
            continue;
        auto values = ReadMaterial(path);
        auto on = [&](const char* key) { return values.count(key) && atoi(values[key].c_str()); };
        material.alphaTest = on("$alphatest");
        material.translucent = on("$translucent") || on("$additive") || values["shader"] == "refract";
        material.noCull = on("$nocull");
        std::string texture = CleanPath(values["$basetexture"]);
        if (texture.size() > 4 && texture.substr(texture.size() - 4) == ".vtf")
            texture.resize(texture.size() - 4);
        if (!texture.empty())
            material.texture = LoadTexture(texture, maxSize);
        break;
    }
    return material;
}

inline ModelData LoadModel(const std::string& model, int maxTexture)
{
    ModelData out;
    std::string base = "models/" + Lower(model);
    std::vector<uint8_t> mdlFile = ReadGameFile(base + ".mdl"), vvdFile = ReadGameFile(base + ".vvd"), vtxFile = ReadGameFile(base + ".dx90.vtx");
    if (vtxFile.empty())
        vtxFile = ReadGameFile(base + ".dx80.vtx");
    Bytes mdl{ mdlFile }, vvd{ vvdFile }, vtx{ vtxFile };
    if (mdlFile.size() < 400 || vvdFile.size() < 64 || vtxFile.size() < 36)
        return out;
    out.mass = mdl.at<float>(328);

    std::vector<uint32_t> remap;
    size_t vertexCount = std::clamp<int>(vvd.i32(16), 0, (int)(vvdFile.size() / 48)), fixups = std::clamp(vvd.i32(48), 0, 65536);
    if (fixups)
        for (size_t i = 0; i < fixups; i++)
        {
            size_t at = vvd.i32(52) + i * 12;
            for (int v = 0, n = std::clamp(vvd.i32(at + 8), 0, 65536); v < n; v++)
                remap.push_back(vvd.i32(at + 4) + v);
        }
    else
        for (uint32_t i = 0; i < vertexCount; i++)
            remap.push_back(i);
    for (uint32_t source : remap)
    {
        size_t at = vvd.i32(56) + (size_t)source * 48;
        out.vertices.push_back(vvd.at<Vertex>(at + 16));
    }

    int bodyParts = std::clamp(mdl.i32(232), 0, 64), bodyAt = mdl.i32(236), vtxBodyAt = vtx.i32(32);
    for (int body = 0; body < bodyParts; body++)
    {
        size_t mdlBody = bodyAt + body * 16, vtxBody = vtxBodyAt + body * 8;
        if (mdl.i32(mdlBody + 4) < 1 || vtx.i32(vtxBody) < 1)
            continue;
        // Only the first choice of each body group, which is what spawns by default.
        size_t mdlModel = mdlBody + mdl.i32(mdlBody + 12), vtxModel = vtxBody + vtx.i32(vtxBody + 4);
        size_t vtxLod = vtxModel + vtx.i32(vtxModel + 4);
        int firstVertex = mdl.i32(mdlModel + 84) / 48;
        int meshes = std::clamp(std::min(mdl.i32(mdlModel + 72), vtx.i32(vtxLod)), 0, 128);
        for (int mesh = 0; mesh < meshes; mesh++)
        {
            size_t mdlMesh = mdlModel + mdl.i32(mdlModel + 76) + mesh * 116, vtxMesh = vtxLod + vtx.i32(vtxLod + 4) + mesh * 9;
            int meshVertex = firstVertex + mdl.i32(mdlMesh + 12);
            ModelPart part = { (uint32_t)out.indices.size(), 0, mdl.i32(mdlMesh) };
            for (int group = 0, groups = std::clamp(vtx.i32(vtxMesh), 0, 64); group < groups; group++)
            {
                size_t g = vtxMesh + vtx.i32(vtxMesh + 4) + group * 25;
                size_t verts = g + vtx.i32(g + 4), indices = g + vtx.i32(g + 12);
                auto index = [&](int i) { return (uint32_t)(meshVertex + vtx.at<uint16_t>(verts + vtx.at<uint16_t>(indices + i * 2) * 9 + 4)); };
                auto triangle = [&](uint32_t a, uint32_t b, uint32_t c) {
                    if (std::max({ a, b, c }) < out.vertices.size() && a != b && b != c && a != c)
                        out.indices.insert(out.indices.end(), { a, b, c });
                };
                for (int strip = 0, strips = std::clamp(vtx.i32(g + 16), 0, 4096); strip < strips; strip++)
                {
                    size_t s = g + vtx.i32(g + 20) + strip * 27;
                    int count = std::clamp(vtx.i32(s), 0, 200000), first = vtx.i32(s + 4);
                    if (vtx.at<uint8_t>(s + 18) & 2)
                        for (int i = 0; i + 2 < count; i++)
                            i % 2 ? triangle(index(first + i + 1), index(first + i), index(first + i + 2))
                                  : triangle(index(first + i), index(first + i + 1), index(first + i + 2));
                    else
                        for (int i = 0; i + 2 < count; i += 3)
                            triangle(index(first + i), index(first + i + 1), index(first + i + 2));
                }
            }
            part.count = (uint32_t)out.indices.size() - part.start;
            if (part.count)
                out.parts.push_back(part);
        }
    }
    if (out.indices.empty())
        return out;

    for (int axis = 0; axis < 3; axis++)
        out.mins[axis] = 1e9f, out.maxs[axis] = -1e9f;
    for (uint32_t i : out.indices)
        for (int axis = 0; axis < 3; axis++)
        {
            out.mins[axis] = std::min(out.mins[axis], out.vertices[i].pos[axis]);
            out.maxs[axis] = std::max(out.maxs[axis], out.vertices[i].pos[axis]);
        }

    int textures = std::clamp(mdl.i32(204), 0, 64), folders = std::clamp(mdl.i32(212), 0, 32);
    for (int t = 0; t < textures; t++)
    {
        size_t at = mdl.i32(208) + t * 64;
        std::string name = mdl.str(at + mdl.i32(at));
        std::vector<std::string> candidates;
        for (int f = 0; f < folders; f++)
            candidates.push_back(CleanPath("materials/" + mdl.str(mdl.i32(mdl.i32(216) + f * 4)) + "/" + name + ".vmt"));
        out.materials.push_back(LoadMaterial(candidates, maxTexture));
    }
    int refs = std::clamp(mdl.i32(220), 0, 64), families = std::clamp(mdl.i32(224), 1, 64);
    for (int family = 0; family < families; family++)
    {
        std::vector<int> skin;
        for (int r = 0; r < refs; r++)
            skin.push_back(mdl.at<int16_t>(mdl.i32(228) + (size_t)(family * refs + r) * 2));
        out.skins.push_back(skin);
    }
    out.ok = true;
    return out;
}
