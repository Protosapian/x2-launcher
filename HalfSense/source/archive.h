#pragma once
#include <algorithm>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <map>
#include <memory>
#include <string>
#include <vector>

struct ArchiveFile
{
    std::shared_ptr<std::filesystem::path> archive;
    uint64_t offset;
    uint32_t length;
    std::string preload;
};

// Paths are lower case with forward slashes.
inline std::map<std::string, ArchiveFile> g_files;

inline std::string Lower(std::string text)
{
    std::transform(text.begin(), text.end(), text.begin(), [](unsigned char c) { return (char)(c >= 'A' && c <= 'Z' ? c + 32 : c); });
    return text;
}

inline void LoadArchives(const std::filesystem::path& folder)
{
    g_files.clear();
    std::error_code ec;
    for (auto& entry : std::filesystem::directory_iterator(folder, ec))
    {
        std::string name = entry.path().filename().string();
        if (name.size() < 8 || name.substr(name.size() - 8) != "_dir.vpk" || name.find("sound") != std::string::npos)
            continue;
        std::ifstream in(entry.path(), std::ios::binary);
        std::vector<char> data((std::istreambuf_iterator<char>(in)), {});
        if (data.size() < 12)
            continue;
        uint32_t magic, version, treeSize;
        memcpy(&magic, &data[0], 4);
        memcpy(&version, &data[4], 4);
        memcpy(&treeSize, &data[8], 4);
        if (magic != 0x55AA1234 || (version != 1 && version != 2))
            continue;

        std::map<uint16_t, std::shared_ptr<std::filesystem::path>> archives;
        size_t pos = version == 1 ? 12 : 28;
        size_t end = std::min(data.size(), pos + (size_t)treeSize);
        auto next = [&] {
            size_t start = pos;
            while (pos < end && data[pos]) pos++;
            std::string s = start < end ? std::string(&data[start], pos - start) : std::string();
            pos++;
            return s;
        };
        for (std::string ext = next(); !ext.empty(); ext = next())
            for (std::string dir = next(); !dir.empty(); dir = next())
                for (std::string base = next(); !base.empty(); base = next())
                {
                    if (pos + 18 > end)
                    {
                        pos = end;
                        break;
                    }
                    uint16_t preload, archive;
                    uint32_t offset, length;
                    memcpy(&preload, &data[pos + 4], 2);
                    memcpy(&archive, &data[pos + 6], 2);
                    memcpy(&offset, &data[pos + 8], 4);
                    memcpy(&length, &data[pos + 12], 4);
                    size_t preloadAt = pos + 18;
                    pos = preloadAt + preload;
                    if (pos > end)
                        break;
                    if (dir.rfind("models/", 0) != 0 && dir.rfind("materials/", 0) != 0)
                        continue;
                    auto& path = archives[archive];
                    if (!path)
                    {
                        char suffix[16];
                        snprintf(suffix, sizeof(suffix), "_%03u.vpk", archive);
                        path = std::make_shared<std::filesystem::path>(entry.path());
                        if (archive != 0x7FFF)
                            path->replace_filename(name.substr(0, name.size() - 8) + suffix);
                    }
                    g_files[Lower(dir + "/" + base + "." + ext)] = { path, archive == 0x7FFF ? offset + (uint64_t)end : offset, length,
                        std::string(data.data() + preloadAt, preload) };
                }
    }
}

inline std::vector<uint8_t> ReadGameFile(const std::string& path)
{
    auto found = g_files.find(path);
    if (found == g_files.end())
        return {};
    const ArchiveFile& file = found->second;
    std::vector<uint8_t> data(file.preload.begin(), file.preload.end());
    data.resize(file.preload.size() + file.length);
    std::ifstream in(*file.archive, std::ios::binary);
    in.seekg(file.offset);
    in.read((char*)data.data() + file.preload.size(), file.length);
    data.resize(file.preload.size() + (size_t)in.gcount());
    return data;
}
