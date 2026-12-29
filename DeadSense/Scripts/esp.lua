return function(api)
    local modules, valid, project = api.modules, api.valid, api.Maths.project
    local HUMAN = {
        { "Head", "neck_01" }, { "neck_01", "spine_03" }, { "spine_03", "Pelvis" },
        { "neck_01", "upperarm_l" }, { "upperarm_l", "lowerarm_l" }, { "lowerarm_l", "hand_l" },
        { "neck_01", "upperarm_r" }, { "upperarm_r", "lowerarm_r" }, { "lowerarm_r", "hand_r" },
        { "Pelvis", "Thigh_L" }, { "Thigh_L", "calf_l" }, { "calf_l", "Foot_L" },
        { "Pelvis", "Thigh_R" }, { "Thigh_R", "calf_r" }, { "calf_r", "Foot_R" }
    }
    local ANIMAL = {
        { "Head", "Neck" }, { "Neck", "Spine1" }, { "Spine1", "Pelvis" },
        { "Neck", "L-Forearm" }, { "L-Forearm", "L-Hand" }, { "Neck", "R-Forearm" }, { "R-Forearm", "R-Hand" },
        { "Pelvis", "L-Calf" }, { "L-Calf", "L-Foot" }, { "Pelvis", "R-Calf" }, { "R-Calf", "R-Foot" }
    }
    local KIND_COLORS = { zombie = { 0.4, 1, 0.3 }, human = { 1, 0.35, 0.25 }, animal = { 1, 0.75, 0.25 } }

    local function pick(choice, shift)
        if choice == 7 then return { api.rainbow(api.now() / 3 + shift) } end
        return api.COLORS[choice]
    end

    local function bar(x, y, w, h, color, alpha)
        if w > 0 and h > 0 then api.rect():color(color[1], color[2], color[3], alpha):place(x, y, w, h) end
    end

    local BLACK = { 0, 0, 0 }
    local function box(style, x, y, w, h, thick, color, alpha, outline)
        if style == 3 then
            bar(x, y, w, h, color, alpha * 0.25)
            style = 1
        end
        if outline then
            bar(x - 1, y - 1, w + 2, thick + 2, BLACK, alpha * 0.7)
            bar(x - 1, y + h - thick - 1, w + 2, thick + 2, BLACK, alpha * 0.7)
            bar(x - 1, y, thick + 2, h, BLACK, alpha * 0.7)
            bar(x + w - thick - 1, y, thick + 2, h, BLACK, alpha * 0.7)
        end
        if style == 1 then
            bar(x, y, w, thick, color, alpha)
            bar(x, y + h - thick, w, thick, color, alpha)
            bar(x, y, thick, h, color, alpha)
            bar(x + w - thick, y, thick, h, color, alpha)
            return
        end
        local across, down = math.max(4, w * 0.25), math.max(4, h * 0.2)
        for _, left in ipairs({ true, false }) do
            for _, top in ipairs({ true, false }) do
                bar(left and x or x + w - across, top and y or y + h - thick, across, thick, color, alpha)
                bar(left and x or x + w - thick, top and y or y + h - down, thick, down, color, alpha)
            end
        end
    end

    local function healthColor(share)
        return { math.min(1, 2 - 2 * share), math.min(1, 2 * share), 0.1 }
    end

    local function measure(enemy, lines, camera, detailed)
        local points, x1, y1, x2, y2 = {}, math.huge, math.huge, -math.huge, -math.huge
        local function add(x, y)
            x1, y1, x2, y2 = math.min(x1, x), math.min(y1, y), math.max(x2, x), math.max(y2, y)
        end
        if not detailed then
            local head = api.boneAt(enemy, "Head")
            local hx, hy = project(camera, head[1], head[2], head[3] + 8)
            local fx, fy = project(camera, enemy.x, enemy.y, enemy.z - (enemy.human and 88 or 45))
            if not hx or not fx then return end
            local half = math.abs(fy - hy) * (enemy.human and 0.2 or 0.5)
            add(math.min(hx, fx) - half, hy)
            add(math.max(hx, fx) + half, fy)
            return points, x1, y1, x2, y2
        end
        for _, line in ipairs(lines) do
            for _, name in ipairs(line) do
                if not points[name] then
                    local p = api.boneAt(enemy, name)
                    local x, y = project(camera, p[1], p[2], p[3])
                    if not x then return end
                    points[name] = { x, y }
                    add(x, y)
                end
            end
        end
        return points, x1, y1, x2, y2
    end

    function modules.esp.run()
        local settings, camera = modules.esp.get, api.camera()
        local shown, offScreen = 0, 0
        local fps = settings.auto.value and api.fps() or 60
        local limit = settings.max.value
        local boneRange = settings.bones.value * (fps < 25 and 0 or fps < 40 and 0.4 or 1)
        if fps < 25 then limit = math.min(limit, 8) end
        for _, enemy in ipairs(api.enemies()) do
            if shown >= limit or enemy.distance > settings.range.value then break end
            local ahead = (enemy.x - camera.x) * camera.fx + (enemy.y - camera.y) * camera.fy + (enemy.z - camera.z) * camera.fz
            if ahead < 30 or settings.seen.value and not enemy.visible or not valid(enemy.actor) or not valid(enemy.mesh) then
                offScreen = offScreen + 1
            else
                local lines = enemy.human and HUMAN or ANIMAL
                local detailed = settings.skeleton.value and enemy.distance <= boneRange
                local points, x1, y1, x2, y2 = measure(enemy, lines, camera, detailed)
                if not points or x2 < 0 or x1 > camera.width or y2 < 0 or y1 > camera.height then
                    offScreen = offScreen + 1
                else
                    shown = shown + 1
                    local color = settings.kinds.value and KIND_COLORS[enemy.kind] or pick(enemy.visible and settings.color.value or settings.hidden.value, shown / 10)
                    local alpha = settings.alpha.value / 100
                    if settings.fade.value then alpha = alpha * math.max(0.25, 1 - enemy.distance / settings.range.value) end
                    if detailed then
                        local pad = math.max(2, (y2 - y1) * 0.12)
                        x1, y1, x2, y2 = x1 - pad, y1 - pad, x2 + pad, y2 + pad * 0.5
                        local tone = settings.bonecolor.value == 8 and color or pick(settings.bonecolor.value, shown / 10)
                        for _, line in ipairs(lines) do
                            local a, b = points[line[1]], points[line[2]]
                            api.stroke():color(tone[1], tone[2], tone[3], alpha * 0.8):line(a[1], a[2], b[1], b[2], settings.thick.value)
                        end
                    end
                    local w, h, middle = x2 - x1, y2 - y1, (x1 + x2) / 2
                    if settings.box.value then box(settings.style.value, x1, y1, w, h, settings.thick.value, color, alpha, settings.outline.value) end
                    if settings.dot.value then
                        local head = api.boneAt(enemy, "Head")
                        local hx, hy = project(camera, head[1], head[2], head[3] + (enemy.human and 8 or 0))
                        local size = math.max(3, math.min(14, 1500 / ahead))
                        if hx then api.overDot():color(color[1], color[2], color[3], alpha):place(hx - size / 2, hy - size / 2, size, size) end
                    end
                    local size, above, below = settings.text.value, y1 - settings.text.value - 6, y2 + 3
                    if settings.health.value and enemy.health then
                        local share = math.max(0, math.min(1, enemy.health / enemy.full))
                        local tone = healthColor(share)
                        local style = settings.hpstyle.value
                        if style == 1 or style == 3 then
                            bar(x1 - 6, y1, 4, h, BLACK, 0.6)
                            bar(x1 - 5, y2 - h * share, 2, h * share, tone, 1)
                        elseif style == 2 then
                            bar(x1, below, w, 4, BLACK, 0.6)
                            bar(x1 + 1, below + 1, (w - 2) * share, 2, tone, 1)
                            below = below + 6
                        end
                        if style >= 3 then
                            api.label():size(size):text(tostring(math.floor(enemy.health)) .. " HP"):color(tone[1], tone[2], tone[3], alpha):place(middle, below)
                            below = below + size + 5
                        end
                    end
                    if settings.name.value then
                        local tone = settings.namecolor.value == 8 and color or pick(settings.namecolor.value, shown / 10)
                        api.label():size(size):text(enemy.name):color(tone[1], tone[2], tone[3], alpha):place(middle, above)
                    end
                    if settings.distance.value then
                        api.label():size(size):text(math.floor(enemy.distance) .. "m"):color(0.85, 0.85, 0.85, alpha):place(middle, below)
                    end
                    if settings.snap.value then
                        local from = ({ camera.height, camera.height / 2, 0 })[settings.snapfrom.value]
                        api.stroke():color(color[1], color[2], color[3], alpha * 0.6):line(camera.width / 2, from, middle, settings.snapfrom.value == 3 and y1 or y2, 1)
                    end
                end
            end
        end
        api.espReport = ("drawn %d, off screen %d"):format(shown, offScreen)
    end

    function modules.arrows.run()
        local settings, camera = modules.arrows.get, api.camera()
        local cx, cy, count = camera.width / 2, camera.height / 2, 0
        for _, enemy in ipairs(api.enemies()) do
            if count >= 12 or enemy.distance > settings.range.value then break end
            local x, y = project(camera, enemy.x, enemy.y, enemy.z)
            if not x or x < 0 or x > camera.width or y < 0 or y > camera.height then
                count = count + 1
                local dx, dy = enemy.x - camera.x, enemy.y - camera.y
                local yaw = math.rad(camera.yaw)
                local angle = math.atan(dy * math.cos(yaw) - dx * math.sin(yaw), dx * math.cos(yaw) + dy * math.sin(yaw))
                local sx, sy = math.sin(angle), -math.cos(angle)
                local px, py, size = cx + sx * settings.radius.value, cy + sy * settings.radius.value, settings.size.value
                local color = pick(settings.color.value, count / 12)
                for side = -1, 1, 2 do
                    api.stroke():color(color[1], color[2], color[3], 0.9):line(px + sx * size, py + sy * size, px - sy * side * size * 0.7, py + sx * side * size * 0.7, 3)
                end
            end
        end
    end

    return function() end
end
