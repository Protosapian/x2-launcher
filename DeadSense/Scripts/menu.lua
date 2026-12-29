local Menu = { visible = false, capturing = nil }
local Draw, modules
local ROWS, ROW, WIDTH, TOP = 22, 20, 330, 24
local parts, rows
local scroll, pressed = 0, {}

local BIND_KEYS = { "F1", "F2", "F3", "F4", "F5", "F7", "F8", "F9", "F11", "F12", "ThumbMouseButton", "ThumbMouseButton2", "MiddleMouseButton",
    "LeftAlt", "CapsLock", "Home", "End", "Delete", "PageUp", "PageDown" }
for letter in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):gmatch(".") do BIND_KEYS[#BIND_KEYS + 1] = letter end

local THEMES = {
    { ink = 1, background = "black", row = { 1, 1, 1, 0.13 }, fill = { 1, 1, 1, 0.22 } },
    { ink = 0, background = "white", row = { 0, 0, 0, 0.16 }, fill = { 0, 0, 0, 0.22 } }
}

function Menu.build(draw, list)
    Draw, modules = draw, list
    parts = {
        backdrop = Draw.button(100), left = Draw.rect(110), right = Draw.rect(110), upper = Draw.rect(110), lower = Draw.rect(110), title = Draw.label(11, 110), count = Draw.label(11, 110, 1),
        line = Draw.rect(109), track = Draw.rect(109), thumb = Draw.rect(110),
        helpBox = Draw.rect(102), help = Draw.label(10, 110),
        black = Draw.image("black", 102), white = Draw.image("white", 102)
    }
    rows = {}
    for i = 1, ROWS do
        rows[i] = {
            back = Draw.rect(103), fill = Draw.rect(104), mark = Draw.rect(105), label = Draw.label(10, 110), value = Draw.label(10, 110, 1),
            arrow = Draw.label(8, 110, 0.5), button = Draw.button(120), arrowButton = Draw.button(121), slider = Draw.slider(122)
        }
    end
end

function Menu.hide()
    for _, part in pairs(parts) do part:show(false) end
    for _, row in ipairs(rows) do
        for _, part in pairs(row) do
            if part.widget then part:show(false) end
        end
        row.line, row.sliderFor = nil, nil
    end
end

local function clicked(element)
    if not element.visible then
        pressed[element] = nil
        return false
    end
    local down = element.widget:IsPressed()
    local hit = down and not pressed[element]
    pressed[element] = down
    return hit
end

local function valueText(setting)
    if setting.kind == "slider" then
        local number = setting.value % 1 == 0 and ("%d"):format(setting.value) or ("%.1f"):format(setting.value)
        return number .. (setting.unit == "" and "" or (setting.unit == "%" or setting.unit == "s") and setting.unit or " " .. setting.unit)
    elseif setting.kind == "choice" then
        return setting.options[setting.value]
    elseif setting.kind == "check" then
        return setting.value and "On" or "Off"
    end
    return Menu.capturing == setting and "press a key" or setting.value
end

local function flatten()
    local lines = {}
    for _, group in ipairs(modules.groups) do
        lines[#lines + 1] = { group = group }
        for _, module in ipairs(group.open and group or {}) do
            lines[#lines + 1] = { module = module }
            for _, setting in ipairs(module.open and module.settings or {}) do lines[#lines + 1] = { module = module, setting = setting } end
        end
    end
    return lines
end

local function tint(element, color)
    return element:color(color[1], color[2], color[3], color[4])
end

function Menu.update(input)
    if Menu.capturing then
        if input.down("Escape") then
            Menu.capturing.value, Menu.capturing = "None", nil
        else
            for _, key in ipairs(BIND_KEYS) do
                if input.down(key) then
                    Menu.capturing.value, Menu.capturing = key, nil
                    break
                end
            end
        end
    end

    local look = modules.menu.get
    local theme = THEMES[look.theme.value]
    local ink, opacity = theme.ink, look.opacity.value / 100
    local lines = flatten()
    local height = ROWS * ROW + 6
    local left = math.floor((Draw.width - WIDTH) / 2)
    local top = math.floor((Draw.height - height - TOP - 40) / 2)
    local last = math.max(0, #lines - ROWS)

    if input.pressed("MouseScrollDown") or input.pressed("Down") then scroll = scroll + 3 end
    if input.pressed("MouseScrollUp") or input.pressed("Up") then scroll = scroll - 3 end
    scroll = math.max(0, math.min(last, scroll))

    parts.backdrop:place(0, 0, Draw.width, Draw.height)
    parts.upper:color(ink, ink, ink, 0.9):place(left - 1, top - 1, WIDTH + 2, 1)
    parts.lower:color(ink, ink, ink, 0.9):place(left - 1, top + height + TOP, WIDTH + 2, 1)
    parts.left:color(ink, ink, ink, 0.9):place(left - 1, top - 1, 1, height + TOP + 2)
    parts.right:color(ink, ink, ink, 0.9):place(left + WIDTH, top - 1, 1, height + TOP + 2)
    parts[theme.background]:color(1, 1, 1, opacity):place(left, top, WIDTH, height + TOP)
    parts[theme.background == "black" and "white" or "black"]:show(false)
    parts.title:text("DeadSense"):color(ink, ink, ink, 1):place(left + 8, top + 3)
    local on = 0
    for _, module in ipairs(modules) do if module.on then on = on + 1 end end
    parts.count:text(tostring(on)):color(ink, ink, ink, 1):place(left + WIDTH - 12, top + 3)
    parts.line:color(ink, ink, ink, 0.8):place(left, top + TOP - 2, WIDTH, 1)
    local thumb = height * math.min(1, ROWS / #lines)
    parts.track:color(ink, ink, ink, 0.12):place(left + WIDTH - 6, top + TOP, 5, height)
    parts.thumb:color(ink, ink, ink, 0.7):place(left + WIDTH - 6, top + TOP + (last > 0 and (height - thumb) * scroll / last or 0), 5, thumb)

    local help
    for i, row in ipairs(rows) do
        local line = lines[i + scroll]
        local y = top + TOP + 2 + (i - 1) * ROW
        local right = left + WIDTH - 8
        local module, setting = line and line.module, line and line.setting
        -- Anything clicked last frame belongs to the line that was there, so act before redrawing.
        local old = row.line
        if old then
            if clicked(row.arrowButton) then
                old.module.open = not old.module.open
            elseif clicked(row.button) then
                local target = old.setting
                if old.group then
                    old.group.open = not old.group.open
                elseif not target then
                    old.module.on = not old.module.on
                elseif target.kind == "check" then
                    target.value = not target.value
                elseif target.kind == "choice" then
                    target.value = target.value % #target.options + 1
                elseif target.kind == "key" then
                    Menu.capturing = target
                end
            end
            if old.setting and old.setting.kind == "slider" and row.slider.visible and row.sliderFor == old.setting then
                local target = old.setting
                local value = target.min + row.slider.widget:GetValue() * (target.max - target.min)
                target.value = math.max(target.min, math.min(target.max, target.min + math.floor((value - target.min) / target.step + 0.5) * target.step))
            end
            local over = row.slider.visible and row.slider or row.button
            if over.visible and over.widget:IsHovered() or row.arrowButton.visible and row.arrowButton.widget:IsHovered() then
                help = (old.setting or old.module or {}).help
            end
        end
        row.line = line

        if not line then
            for _, part in pairs(row) do
                if part.widget then part:show(false) end
            end
        elseif line.group then
            local active = 0
            for _, member in ipairs(line.group) do if member.on then active = active + 1 end end
            row.mark:show(false)
            row.slider:show(false)
            row.arrowButton:show(false)
            row.fill:show(false)
            row.back:color(ink, ink, ink, 0.07):place(left, y, WIDTH - 7, ROW - 1)
            row.arrow:text(line.group.open and "v" or ">"):color(ink, ink, ink, 0.95):place(left + 11, y + 3)
            row.label:text(line.group.name):color(ink, ink, ink, 1):place(left + 20, y + 1)
            row.value:text(active > 0 and active .. " on" or ""):color(ink, ink, ink, 0.5):place(right - 4, y + 1)
            row.button:place(left, y, WIDTH - 8, ROW)
        elseif not setting then
            local shade = module.on and 1 or 0.45
            if module.on then
                tint(row.back, theme.row):place(left, y, WIDTH - 7, ROW - 1)
                local accent = look.accent.value
                if accent == 1 then
                    row.mark:color(ink, ink, ink, 1)
                else
                    row.mark:color(Menu.accent(accent, i / ROWS))
                end
                row.mark:place(left, y, 3, ROW - 1)
            else
                row.back:show(false)
                row.mark:show(false)
            end
            row.fill:show(false)
            row.slider:show(false)
            row.label:text(module.name):color(ink, ink, ink, shade):place(left + 14, y + 1)
            row.value:text(module.broken and "broke" or module.get.bind.value ~= "None" and module.get.bind.value or ""):color(ink, ink, ink, 0.45):place(right - 20, y + 1)
            row.arrow:text(module.open and "v" or ">"):color(ink, ink, ink, shade):place(right - 7, y + 3)
            row.button:place(left, y, WIDTH - 36, ROW)
            row.arrowButton:place(left + WIDTH - 36, y, 28, ROW)
        else
            row.back:show(false)
            row.mark:show(false)
            row.arrow:show(false)
            row.arrowButton:show(false)
            row.label:text(setting.name):color(ink, ink, ink, 0.95):place(left + 27, y + 1)
            row.value:text(valueText(setting)):color(ink, ink, ink, (setting.kind == "check" and not setting.value or setting.value == "None") and 0.4 or 0.95):place(right - 4, y + 1)
            if setting.kind == "slider" then
                local share = (setting.value - setting.min) / (setting.max - setting.min)
                tint(row.fill, theme.fill):place(left + 18, y + 2, math.max(1, math.floor((WIDTH - 30) * share)), ROW - 4)
                row.button:show(false)
                row.slider:place(left + 18, y, WIDTH - 30, ROW)
                if row.sliderFor ~= setting then
                    row.sliderFor = setting
                    row.slider.widget:SetValue(share)
                end
            else
                row.fill:show(false)
                row.slider:show(false)
                row.button:place(left, y, WIDTH - 8, ROW)
            end
        end
        if not (setting and setting.kind == "slider") then row.sliderFor = nil end
    end

    local helpTop = top + TOP + height + 6
    help = help or "Click a folder to open it. Click a cheat to turn it on, or its arrow for settings."
    if #help > 54 then
        local cut = help:sub(1, 54):match("^.*() ") or 54
        help = help:sub(1, cut - 1) .. "\n" .. help:sub(cut + 1)
    end
    parts.helpBox:color(1 - ink, 1 - ink, 1 - ink, 0.85 * opacity):place(left, helpTop, WIDTH, 38)
    parts.help:text(help):color(ink, ink, ink, 0.95):place(left + 8, helpTop + 3)
end

return Menu
