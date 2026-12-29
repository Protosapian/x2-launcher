#pragma once
#include "menu.h"
#include "render.h"

static const float TILE = 78, TILE_TEXT = 13, FOLDERS_W = 140, OPTIONS_W = 190;

inline Panel g_folders = { "Props", "", "Pick a folder.", 0, 0, FOLDERS_W, 0 };
inline Panel g_options = { "Selected", "", "These apply to the next prop you spawn.", 0, 0, OPTIONS_W, 0 };
inline std::string g_folder = "All", g_propSearch, g_selected;
inline std::set<std::string> g_favorites;
inline std::vector<std::string> g_recent;
inline float g_gridScroll, g_gridScrollTo;
inline bool g_gridScrolling, g_turning;
inline ModelView g_previewView;

inline std::map<std::string, std::shared_ptr<GpuModel>> g_models;
inline std::map<std::string, Thumb> g_thumbs;
inline RenderTarget g_thumbTarget, g_hoverTarget, g_previewTarget;
inline unsigned g_frame;

inline Setting g_propSkin = { "Skin", "Some props come in different looks.", 0, 0, 1, 1 };
inline Setting g_propSize = { "Size", "1 is normal.", 1, 0.1, 10, 0.1, "x" };
inline Setting g_propCount = { "Amount", "How many spawn per click.", 1, 1, 10, 1 };
inline int g_propColor;
inline bool g_propFrozen, g_propFire;

inline const int THUMB_PIXELS = 256;

inline GpuModel* UseModel(const std::string& model)
{
    auto found = g_models.find(model);
    if (found == g_models.end())
        return nullptr;
    found->second->lastUsed = g_frame;
    return found->second.get();
}

inline std::string PrettyFolder(const std::string& folder)
{
    std::string name = folder.rfind("props_", 0) == 0 ? folder.substr(6) : folder;
    std::replace(name.begin(), name.end(), '_', ' ');
    if (!name.empty())
        name[0] = (char)toupper(name[0]);
    return name;
}

inline std::string PropName(const std::string& model)
{
    std::string name = model.substr(model.rfind('/') + 1);
    std::replace(name.begin(), name.end(), '_', ' ');
    return name;
}

inline void SpawnSelected(const std::string& model)
{
    // Order matters: scaling rebuilds the physics object, so freezing has to come after it.
    std::string extra;
    auto add = [&](const std::string& input) { extra += (extra.empty() ? "" : ";") + input; };
    if (model == g_selected && g_propSkin.value > 0)
        add("skin " + Num(g_propSkin.value));
    if (g_propColor)
    {
        const ChamColor& c = CHAM_COLORS[g_propColor];
        add("Color \"" + Num(std::round(c.r * 255)) + " " + Num(std::round(c.g * 255)) + " " + Num(std::round(c.b * 255)) + "\"");
    }
    if (g_propSize.value != 1)
        add("SetModelScale \"" + Num(g_propSize.value) + " 0 0\"");
    if (g_propFrozen)
        add("DisableMotion");
    if (g_propFire)
        add("Ignite");
    for (int i = 0; i < (int)g_propCount.value; i++)
        SpawnProp(model, extra);
    g_recent.erase(std::remove(g_recent.begin(), g_recent.end(), model), g_recent.end());
    g_recent.insert(g_recent.begin(), model);
    if (g_recent.size() > 60)
        g_recent.pop_back();
}

inline void ToggleFavorite(const std::string& model)
{
    if (!g_favorites.erase(model))
        g_favorites.insert(model);
    g_dirty = true;
}

inline const std::vector<std::string>& ShownProps()
{
    static std::vector<std::string> shown;
    static std::string lastKey;
    std::string key = g_folder + "|" + g_propSearch + "|" + std::to_string(g_props.size()) + "|" + std::to_string(g_favorites.size())
        + "|" + (g_folder == "Recent" && !g_recent.empty() ? g_recent[0] + std::to_string(g_recent.size()) : "");
    if (key == lastKey)
        return shown;
    lastKey = key;
    shown.clear();
    std::string filter = Lower(g_propSearch);
    std::replace(filter.begin(), filter.end(), ' ', '_');
    if (!filter.empty())
    {
        for (auto& prop : g_props)
            if (prop.find(filter) != std::string::npos)
                shown.push_back(prop);
    }
    else if (g_folder == "All")
        shown = g_props;
    else if (g_folder == "Favorites")
        shown.assign(g_favorites.begin(), g_favorites.end());
    else if (g_folder == "Recent")
        shown = g_recent;
    else
        for (auto& prop : g_props)
            if (prop.compare(0, g_folder.size() + 1, g_folder + "/") == 0)
                shown.push_back(prop);
    g_gridScroll = g_gridScrollTo = 0;
    return shown;
}

inline void BuildFolders()
{
    auto add = [](const std::string& id, const std::string& name, size_t count, const std::string& info) {
        Row row;
        row.text = name;
        row.info = info;
        row.right = std::to_string(count);
        row.lit = g_folder == id && g_propSearch.empty();
        row.dim = !row.lit;
        row.click = [id](int) { g_folder = id; g_propSearch.clear(); };
        g_folders.rows.push_back(row);
    };
    g_folders.rows.clear();
    add("All", "Everything", g_props.size(), "Every physics prop in HL2.");
    add("Favorites", "Favorites", g_favorites.size(), "Right click a prop to add it here.");
    add("Recent", "Recent", g_recent.size(), "Props you spawned.");
    std::map<std::string, size_t> counts;
    for (auto& prop : g_props)
        counts[prop.substr(0, prop.find('/'))]++;
    Row divider;
    divider.text = "Folders";
    divider.info = "Props sorted by where they are in the game files.";
    divider.section = divider.open = true;
    g_folders.rows.push_back(divider);
    for (auto& [folder, count] : counts)
        add(folder, PrettyFolder(folder), count, folder);
}

inline Row PropSetting(Setting& s)
{
    Row row;
    row.text = s.name;
    row.info = s.info;
    row.right = Num(s.value) + s.suffix;
    row.fill = s.max > s.min ? (s.value - s.min) / (s.max - s.min) : 0;
    row.slide = [&s](double t) { s.value = std::clamp(s.min + std::round((s.max - s.min) * t / s.step) * s.step, s.min, s.max); };
    return row;
}

inline Row CheckRow(const std::string& name, const std::string& info, bool* value)
{
    Row row;
    row.text = name;
    row.info = info;
    row.check = *value;
    row.click = [value](int) { *value = !*value; };
    return row;
}

inline void BuildOptions()
{
    auto& rows = g_options.rows;
    rows.clear();
    if (g_selected.empty())
    {
        rows.push_back(ButtonRow("Click a prop to spawn it", "It shows up here in 3D too.", [] {}, 0));
        return;
    }
    auto line = [&](const std::string& name, const std::string& value) {
        Row row;
        row.text = name;
        row.right = value;
        row.info = g_selected;
        row.dim = true;
        rows.push_back(row);
    };
    if (GpuModel* model = UseModel(g_selected); model && model->info.ok)
    {
        const ModelData& info = model->info;
        g_propSkin.max = std::max(0.0, (double)info.skins.size() - 1);
        line("Weight", Num(std::round(info.mass * 10) / 10) + " kg");
        line("Dimensions", Num(std::round(info.maxs[0] - info.mins[0])) + " x " + Num(std::round(info.maxs[1] - info.mins[1])) + " x " + Num(std::round(info.maxs[2] - info.mins[2])));
    }
    rows.push_back(ButtonRow("Spawn", "Spawns it where you're aiming.", [] { SpawnSelected(g_selected); }, 0));
    rows.push_back(ButtonRow(g_favorites.count(g_selected) ? "Remove from favorites" : "Add to favorites", "Right clicking a prop does this too.", [] { ToggleFavorite(g_selected); }, 0));
    if (g_propSkin.max > 0)
        rows.push_back(PropSetting(g_propSkin));
    rows.push_back(PropSetting(g_propSize));
    Row color;
    color.text = "Color";
    color.info = "Tints the prop. White is normal.";
    color.right = CHAM_COLORS[g_propColor].name;
    color.arrow = true;
    // Rainbow is last and only works as a material.
    color.click = [](int button) { int n = IM_ARRAYSIZE(CHAM_COLORS) - 1; g_propColor = (g_propColor + (button == 1 ? n - 1 : 1)) % n; };
    rows.push_back(color);
    rows.push_back(CheckRow("Frozen", "Stays stuck where you spawn it.", &g_propFrozen));
    rows.push_back(CheckRow("On fire", "Spawns burning. Only works on things that can burn.", &g_propFire));
    rows.push_back(PropSetting(g_propCount));
    rows.push_back(ButtonRow("Undo last spawn", "Removes the last thing you spawned.", Undo, 0));
    rows.push_back(ButtonRow("Clear my spawns", "Removes everything you spawned.", ClearSpawns, 0));
    rows.push_back(ButtonRow("Back to cheats", "Opens the main menu.", [] { g_wantView = VIEW_MENU; }, 0));
}

inline void DrawImage(ID3D11ShaderResourceView* view, float x1, float y1, float x2, float y2)
{
    if (view)
        ImGui::GetWindowDrawList()->AddImage((ImTextureID)(intptr_t)view, At(x1, y1), At(x2, y2));
}

inline void DrawTile(const std::string& model, float x, float y, bool over, double now)
{
    Fade(x, y, x + TILE, y + TILE + TILE_TEXT, Ink(over ? 60 : 32), Ink(over ? 34 : 16));
    ID3D11ShaderResourceView* image = nullptr;
    auto thumb = g_thumbs.find(model);
    if (thumb != g_thumbs.end())
    {
        thumb->second.lastUsed = g_frame;
        image = thumb->second.srv.p;
    }
    if (over)
        if (GpuModel* live = UseModel(model))
        {
            static std::string spinning;
            static double since;
            if (spinning != model)
            {
                spinning = model;
                since = now;
            }
            ModelView view;
            view.yaw += (float)(now - since) * 1.6f;
            RenderModel(*live, g_hoverTarget, view);
            image = g_hoverTarget.srv.p;
        }
    if (image)
        DrawImage(image, x + 2, y + 2, x + TILE - 2, y + TILE - 2);
    else
    {
        int step = GetTickCount() / 120 % 3;
        for (int i = 0; i < 3; i++)
            Fill(x + TILE / 2 - 8 + i * 6, y + TILE / 2 - 2, x + TILE / 2 - 4 + i * 6, y + TILE / 2 + 2, Ink(i == step ? 200 : 50));
    }
    Fill(x, y + TILE, x + TILE, y + TILE + TILE_TEXT, Ink(over ? 60 : 20));
    std::string name = Fit(PropName(model), TILE - 6);
    Text(name, x + (TILE - TextWidth(name)) / 2, y + TILE + 1.4f, over ? Ink(255) : Dim());
    if (g_favorites.count(model))
        Fill(x + TILE - 9, y + 4, x + TILE - 4, y + 9, Ink(255));
    Border(x, y, x + TILE, y + TILE + TILE_TEXT, Ink(over || model == g_selected ? 255 : 45));
}

inline void DrawGrid(float x, float width, float height, double now, std::vector<std::string>& wanted)
{
    ImVec2 outer = g_origin;
    g_origin = At(x, 0);
    ImGuiIO& io = ImGui::GetIO();
    float mouseX = (io.MousePos.x - g_origin.x) / g_unit, mouseY = (io.MousePos.y - g_origin.y) / g_unit;
    const std::vector<std::string>& shown = ShownProps();

    Fade(0, 0, width, height, Back(), BackFar());
    Border(0, 0, width, height, Ink(255));
    Fill(1, HEAD_H - 2, width - 1, HEAD_H - 1, Ink(170));
    Text(!g_propSearch.empty() ? "Search" : g_folder == "All" ? "Everything" : PrettyFolder(g_folder), 7, 3.5f, Ink(255));
    RightText(std::to_string(shown.size()) + " props", width - 8, 3.5f, Dim());
    Text("Search", 7, HEAD_H + 2.6f, Ink(255));
    DrawBox(g_propSearch, g_typing == &g_propSearch, 45, width - 8, HEAD_H);

    const float gap = 4, left = 7, top = HEAD_H + ROW_H + 4, bottom = height - 4;
    int columns = std::max(1, (int)((width - left * 2 - 6 + gap) / (TILE + gap)));
    float spacing = (width - left * 2 - 6 - columns * TILE) / std::max(1, columns - 1);
    float rowHeight = TILE + TILE_TEXT + gap, track = bottom - top;
    int rowCount = ((int)shown.size() + columns - 1) / columns;
    float content = rowCount * rowHeight, maxScroll = std::max(0.0f, content - track);
    bool overGrid = mouseX > 0 && mouseX < width && mouseY >= top && mouseY < bottom;
    if (overGrid)
        g_gridScrollTo -= io.MouseWheel * rowHeight * 0.8f;
    float thumbSize = std::max(14.0f, track * track / std::max(track, content));
    if (g_gridScrolling)
        g_gridScrollTo = g_gridScroll = (mouseY - top - thumbSize / 2) / std::max(1.0f, track - thumbSize) * maxScroll;
    g_gridScrollTo = std::clamp(g_gridScrollTo, 0.0f, maxScroll);
    g_gridScroll = std::clamp(g_gridScroll + (g_gridScrollTo - g_gridScroll) * std::min(1.0f, io.DeltaTime * 16), 0.0f, maxScroll);
    if (std::fabs(g_gridScrollTo - g_gridScroll) < 0.3f)
        g_gridScroll = g_gridScrollTo;

    int hovered = -1;
    ImGui::PushClipRect(At(1, top), At(width - 1, bottom), true);
    int firstRow = std::max(0, (int)(g_gridScroll / rowHeight)), lastRow = std::min(rowCount - 1, (int)((g_gridScroll + track) / rowHeight));
    std::vector<std::string> later;
    for (int row = firstRow; row <= lastRow; row++)
        for (int column = 0; column < columns; column++)
        {
            int i = row * columns + column;
            if (i >= (int)shown.size())
                break;
            float tx = left + column * (TILE + spacing), ty = top + row * rowHeight - g_gridScroll;
            bool over = overGrid && !g_gridScrolling && mouseX >= tx && mouseX < tx + TILE && mouseY >= ty && mouseY < ty + rowHeight - gap;
            if (over)
                hovered = i;
            DrawTile(shown[i], tx, ty, over, now);
            if (over && !g_models.count(shown[i]))
                wanted.push_back(shown[i]);
            else if (!g_thumbs.count(shown[i]))
                later.push_back(shown[i]);
        }
    ImGui::PopClipRect();
    // One more row on each side, so scrolling doesn't show empty tiles.
    for (int row : { lastRow + 1, firstRow - 1 })
        for (int i = std::max(0, row * columns); row >= 0 && i < std::min((row + 1) * columns, (int)shown.size()); i++)
            if (!g_thumbs.count(shown[i]))
                later.push_back(shown[i]);
    wanted.insert(wanted.end(), later.begin(), later.end());

    if (maxScroll > 0)
    {
        float thumb = top + (track - thumbSize) * g_gridScroll / maxScroll;
        Fill(width - 5, top, width - 1, bottom, Ink(24));
        Fill(width - 5, thumb, width - 1, thumb + thumbSize, Ink(g_gridScrolling ? 255 : 170));
    }
    if (shown.empty())
        Text(g_props.empty() ? "Start HL2 once so I can find your game files." : g_folder == "Favorites" && g_propSearch.empty() ? "Right click any prop to save it here."
            : "Nothing here.", left, top + 4, Dim());

    g_folders.hint = hovered >= 0 ? shown[hovered] : "Click to spawn, right click to favorite.";
    if (ImGui::IsMouseClicked(0) && mouseX >= 0 && mouseX < width && mouseY >= 0 && mouseY < height)
    {
        g_typing = nullptr;
        if (mouseY < HEAD_H)
            StartDrag();
        else if (mouseY < HEAD_H + ROW_H)
            g_typing = &g_propSearch;
        else if (maxScroll > 0 && mouseX >= width - 6)
            g_gridScrolling = true;
        else if (hovered >= 0)
        {
            std::string model = shown[hovered];
            if (g_selected != model)
            {
                g_selected = model;
                g_propSkin.value = 0;
                g_previewView = {};
            }
            SpawnSelected(model);
        }
    }
    if (ImGui::IsMouseClicked(1) && hovered >= 0)
        ToggleFavorite(std::string(shown[hovered]));
    if (!ImGui::IsMouseDown(0))
        g_gridScrolling = false;
    Shape(0, 0, width, height);
    g_origin = outer;
}

inline void DrawPreview(float x, float size, double now)
{
    ImVec2 outer = g_origin;
    g_origin = At(x, 0);
    ImGuiIO& io = ImGui::GetIO();
    float mouseX = (io.MousePos.x - g_origin.x) / g_unit, mouseY = (io.MousePos.y - g_origin.y) / g_unit;
    bool over = mouseX >= 0 && mouseX < size && mouseY >= 0 && mouseY < size;
    Fade(0, 0, size, size, Back(), BackFar());
    if (GpuModel* model = g_selected.empty() ? nullptr : UseModel(g_selected))
    {
        if (over && ImGui::IsMouseClicked(0))
            g_turning = true;
        if (!ImGui::IsMouseDown(0))
            g_turning = false;
        if (g_turning)
        {
            g_previewView.yaw += io.MouseDelta.x * 0.01f;
            g_previewView.pitch = std::clamp(g_previewView.pitch + io.MouseDelta.y * 0.01f, -1.5f, 1.5f);
        }
        else
            g_previewView.yaw += io.DeltaTime * 0.6f;
        if (over)
            g_previewView.zoom = std::clamp(g_previewView.zoom * (1 + io.MouseWheel * 0.12f), 0.6f, 5.0f);
        g_previewView.skin = (int)g_propSkin.value;
        const ChamColor& c = CHAM_COLORS[g_propColor];
        g_previewView.tint[0] = c.r;
        g_previewView.tint[1] = c.g;
        g_previewView.tint[2] = c.b;
        RenderModel(*model, g_previewTarget, g_previewView);
        DrawImage(g_previewTarget.srv.p, 1, 1, size - 1, size - 1);
        Text(Fit(PropName(g_selected), size - 14), 7, 5, Ink(255));
        Text("Drag to turn, scroll to zoom", 7, size - 14, Dim());
    }
    else
        Text(g_selected.empty() ? "Hover a prop to see it spin" : "Loading...", 7, 5, Dim());
    Border(0, 0, size, size, Ink(255));
    Shape(0, 0, size, size);
    g_origin = outer;
}

inline void UpdateModels(const std::vector<std::string>& wanted)
{
    g_frame++;
    g_loader.start();
    // A few per frame keeps the menu smooth while a page loads.
    std::pair<std::string, ModelData> loaded;
    for (int i = 0; i < 6 && g_loader.take(loaded); i++)
    {
        auto model = Upload(std::move(loaded.second));
        model->lastUsed = g_frame;
        g_models[loaded.first] = model;
        if (g_thumbs.count(loaded.first))
            continue;
        RenderModel(*model, g_thumbTarget, {});
        Thumb& thumb = g_thumbs[loaded.first];
        thumb.lastUsed = g_frame;
        D3D11_TEXTURE2D_DESC desc;
        g_thumbTarget.resolved->GetDesc(&desc);
        g_device->CreateTexture2D(&desc, nullptr, thumb.texture.out());
        if (!thumb.texture.p)
            continue;
        g_context->CopyResource(thumb.texture.p, g_thumbTarget.resolved.p);
        g_device->CreateShaderResourceView(thumb.texture.p, nullptr, thumb.srv.out());
    }
    g_loader.request(wanted);

    auto trim = [](auto& items, size_t limit, auto used) {
        while (items.size() > limit)
            items.erase(std::min_element(items.begin(), items.end(), [&](auto& a, auto& b) { return used(a.second) < used(b.second); }));
    };
    trim(g_models, 40, [](auto& model) { return model->lastUsed; });
    trim(g_thumbs, 600, [](auto& thumb) { return thumb.lastUsed; });
}

inline void DrawPropView(float width, float height, double now)
{
    if (!g_renderer.ready && !InitRenderer())
    {
        Say("Your graphics card couldn't start the 3D view.");
        g_wantView = VIEW_MENU;
        return;
    }
    CreateTarget(g_thumbTarget, THUMB_PIXELS);
    CreateTarget(g_hoverTarget, THUMB_PIXELS);
    CreateTarget(g_previewTarget, 512);
    BuildFolders();
    BuildOptions();
    float gridWidth = width - FOLDERS_W - OPTIONS_W - PANEL_GAP * 2, right = FOLDERS_W + gridWidth + PANEL_GAP * 2;
    std::vector<std::string> wanted;
    if (!g_selected.empty() && !g_models.count(g_selected))
        wanted.push_back(g_selected);
    DrawGrid(FOLDERS_W + PANEL_GAP, gridWidth, height, now, wanted);
    DrawPreview(right, OPTIONS_W, now);
    g_options.x = right;
    g_options.y = OPTIONS_W + PANEL_GAP;
    DrawPanel(g_folders, height);
    DrawPanel(g_options, height - g_options.y);
    UpdateModels(wanted);
}
