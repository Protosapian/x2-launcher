local readObj = require("obj")

return function(api)
    local modules, valid, Draw = api.modules, api.valid, api.Draw
    local PARTS = { "Torso", "Biceps", "LowerThighs", "Clothing_Feet", "Clothing_Legs", "Clothing_Torso", "Head", "Clothing_Gloves", "Arms",
        "EyebrowsMesh", "Feet", "LowerLegs", "Legs", "Hands", "Clothing_Armor", "HairMesh", "BeardMesh" }
    local TEXTURE_NAMES = { "Texture", "Albedo", "Albedo_Map", "AlbedoMap", "BaseColor", "Base Color", "Base_Color", "BaseColorTexture", "BaseTexture", "Diffuse",
        "DiffuseTexture", "Color", "ColorTexture", "MainTex", "Tex", "BC", "Emissive", "EmissiveTexture" }
    local none = FName("None")

    local paramNames, reported = {}, {}
    -- Every material calls its color texture something else, so ask it, then also try the usual names.
    local function textureNames(material)
        local id = material:GetFullName()
        if paramNames[id] then return paramNames[id] end
        local list, current = {}, material
        for _ = 1, 6 do
            if not valid(current) then break end
            local ok, isBase = pcall(function() return current:GetClass():GetFName():ToString() == "Material" end)
            if not ok or isBase then break end
            local read, problem = pcall(function()
                local values = current.TextureParameterValues
                for i = 1, #values do
                    local name = values[i].ParameterInfo.Name:ToString()
                    local lower = name:lower()
                    if not lower:find("normal") and not lower:find("rough") and not lower:find("metal") and not lower:find("mask") then list[#list + 1] = name end
                end
            end)
            if not read then api.log("material read: " .. tostring(problem)) end
            current = current.Parent
        end
        if not reported[id] then
            reported[id] = true
            api.log("material " .. id .. " textures: " .. table.concat(list, ", "))
        end
        for _, name in ipairs(TEXTURE_NAMES) do list[#list + 1] = name end
        paramNames[id] = list
        return list
    end

    local function retexture(dynamic, names, texture)
        for _, name in ipairs(names) do dynamic:SetTextureParameterValue(api.name(name), texture) end
    end

    -- CHAMS -----------------------------------------------------------------

    -- { from, to, thickness in cm }
    local HUMAN = {
        { "neck_01", "Pelvis", 30 }, { "upperarm_l", "upperarm_r", 20 }, { "Head", "neck_01", 13 }, { "Thigh_L", "Thigh_R", 24 },
        { "upperarm_l", "lowerarm_l", 13 }, { "lowerarm_l", "hand_l", 11 }, { "upperarm_r", "lowerarm_r", 13 }, { "lowerarm_r", "hand_r", 11 },
        { "Thigh_L", "calf_l", 18 }, { "calf_l", "Foot_L", 14 }, { "Thigh_R", "calf_r", 18 }, { "calf_r", "Foot_R", 14 },
        { "Foot_L", "ball_l", 11 }, { "Foot_R", "ball_r", 11 }
    }
    local ANIMAL = {
        { "Neck", "Pelvis", 32 }, { "Head", "Neck", 18 }, { "Neck", "L-Forearm", 12 }, { "L-Forearm", "L-Hand", 8 }, { "Neck", "R-Forearm", 12 },
        { "R-Forearm", "R-Hand", 8 }, { "Pelvis", "L-Calf", 14 }, { "L-Calf", "L-Foot", 8 }, { "Pelvis", "R-Calf", 14 }, { "R-Calf", "R-Foot", 8 }
    }
    local project = api.Maths.project

    local function shade(choice, shift)
        if choice == 7 then return api.rainbow(api.now() / 3 + shift) end
        return table.unpack(api.COLORS[choice])
    end

    local function paint(get, human, choice, edge, thick)
        local camera = api.camera()
        local spots = {}
        local function spot(name)
            if spots[name] == nil then
                local p = get(name)
                local x, y = project(camera, p[1], p[2], p[3])
                local depth = (p[1] - camera.x) * camera.fx + (p[2] - camera.y) * camera.fy + (p[3] - camera.z) * camera.fz
                spots[name] = x and { x, y, camera.scale / depth } or false
            end
            return spots[name]
        end
        local shapes = {}
        for _, limb in ipairs(human and HUMAN or ANIMAL) do
            local a, b = spot(limb[1]), spot(limb[2])
            if not a or not b then return end
            shapes[#shapes + 1] = { a[1], a[2], b[1], b[2], math.max(2, limb[3] * thick * (a[3] + b[3]) / 2) }
        end
        local head = get("Head")
        local hx, hy = project(camera, head[1], head[2], head[3] + (human and 10 or 0))
        if not hx then return end
        local size = (human and 25 or 20) * thick * spots.Head[3]
        shapes[#shapes + 1] = { hx, hy, hx, hy, math.max(3, size) }

        local function layer(extra, red, green, blue, line, dot)
            for i, s in ipairs(shapes) do
                local r, g, b = red, green, blue
                if not r then r, g, b = shade(choice, i / 40) end
                local width = s[5] + extra
                if i < #shapes then
                    line():color(r, g, b, 1):line(s[1], s[2], s[3], s[4], width)
                    dot():color(r, g, b, 1):place(s[1] - width / 2, s[2] - width / 2, width, width)
                end
                dot():color(r, g, b, 1):place(s[3] - width / 2, s[4] - width / 2, width, width)
            end
        end
        if edge then layer(3, 0.02, 0.02, 0.02, api.underLine, api.underDot) end
        layer(0, nil, nil, nil, api.overLine, api.overDot)
    end

    function modules.chams.run()
        local pawn, settings = api.pawn(), modules.chams.get
        if pawn["PlayerInFirstPerson?"] or pawn["InVehicle?"] then return end
        local mesh = pawn.Mesh
        paint(function(name)
            local p = mesh:GetSocketLocation(api.name(name))
            return { p.X, p.Y, p.Z }
        end, true, settings.color.value, settings.edge.value, settings.thick.value / 100)
    end

    function modules.echams.run()
        local settings, camera = modules.echams.get, api.camera()
        local shown = 0
        for _, enemy in ipairs(api.enemies()) do
            if shown >= 10 or enemy.distance > settings.range.value then break end
            if valid(enemy.actor) and valid(enemy.mesh) then
                local head = api.boneAt(enemy, "Head")
                local x = project(camera, head[1], head[2], head[3])
                if x and x > -100 and x < camera.width + 100 then
                    shown = shown + 1
                    paint(function(name) return api.boneAt(enemy, name) end, enemy.human, enemy.visible and settings.color.value or settings.hidden.value, settings.edge.value, 1)
                end
            end
        end
    end

    -- HAT AND RINGS ---------------------------------------------------------

    local function ring(x, y, z, radius, steps, width, choice, alpha, tip)
        local camera = api.camera()
        local px, py
        local tx, ty
        if tip then tx, ty = project(camera, x, y, z + tip) end
        for i = 0, steps do
            local angle = i / steps * 2 * math.pi
            local sx, sy = project(camera, x + math.cos(angle) * radius, y + math.sin(angle) * radius, z)
            if sx and px and (sx - px) ^ 2 + (sy - py) ^ 2 < 1e6 then
                local r, g, b = shade(choice, i / steps)
                api.stroke():color(r, g, b, alpha):line(px, py, sx, sy, width)
                if tx then api.stroke():color(r, g, b, alpha * 0.55):line(sx, sy, tx, ty, width) end
            end
            px, py = sx, sy
        end
    end

    api.ring = ring

    function modules.hat.run()
        local pawn, settings = api.pawn(), modules.hat.get
        if pawn["PlayerInFirstPerson?"] or pawn["InVehicle?"] then return end
        local head = pawn.Mesh:GetSocketLocation(api.name("Head"))
        local size = settings.size.value
        if settings.style.value == 1 then
            ring(head.X, head.Y, head.Z + 20, size, 28, 2, settings.color.value, 0.9, size * 0.55)
        else
            ring(head.X, head.Y, head.Z + 34 + math.sin(api.now() * 2) * 2, size * 0.5, 20, 3, settings.color.value, 0.95)
        end
    end

    local rings, wasUp = {}, false
    function api.addRing(x, y, z, radius) rings[#rings + 1] = { x, y, z, api.now(), radius } end
    function api.drawRings()
        local now = api.now()
        for i = #rings, 1, -1 do
            local age = (now - rings[i][4]) / 0.8
            if age >= 1 then
                table.remove(rings, i)
            else
                ring(rings[i][1], rings[i][2], rings[i][3], 20 + (rings[i][5] or 140) * (1 - (1 - age) ^ 2), 24, 3, modules.rings.get.color.value, 1 - age)
            end
        end
    end
    function modules.rings.run()
        local pawn = api.pawn()
        local up = pawn.CharacterMovement.MovementMode == 3
        if wasUp and not up then
            local here = pawn:K2_GetActorLocation()
            api.addRing(here.X, here.Y, here.Z - 85)
            if #rings > 5 then table.remove(rings, 1) end
        end
        wasUp = up
    end

    -- IMPORTED MODELS -------------------------------------------------------

    local files = {}
    local function findFiles()
        pcall(function()
            local place = IterateGameDirectories().Game.Binaries.Win64
            for _, step in ipairs({ "ue4ss", "Mods", "X2Cheatz", "models" }) do place = place[step] end
            for _, file in pairs(place.__files) do
                local name = file.__name:match("^(.+)%.[oO][bB][jJ]$")
                if name then files[#files + 1] = name end
            end
        end)
        if #files == 0 then files = { "robot" } end
        table.sort(files)
        modules.import.get.file.options = files
        modules.import.get.file.value = math.min(modules.import.get.file.value, #files)
        api.log("models: " .. table.concat(files, ", "))
    end
    findFiles()

    local shape, hidden, loaded, failed
    local function build(name)
        local model, problem = readObj(api.folder .. "models/" .. name .. ".obj")
        if not model then
            api.log("model " .. name .. ": " .. problem)
            return false
        end
        local pawn = api.pawn()
        local spot = { Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Translation = { X = 0, Y = 0, Z = -90 }, Scale3D = { X = 1, Y = 1, Z = 1 } }
        shape = pawn:AddComponentByClass(StaticFindObject("/Script/ProceduralMeshComponent.ProceduralMeshComponent"), false, spot, false)
        shape:SetCollisionEnabled(0)
        shape:CreateMeshSection_LinearColor(0, model.vertices, model.triangles, model.normals, model.uvs, {}, {}, {}, {}, {}, false, false)
        api.log(("model %s: %d triangles, %d made"):format(name, model.count, shape:GetNumSections()))

        local base = api.propMaterial() or pawn.Mesh:GetMaterial(0)
        if valid(base) then
            shape:SetMaterial(0, base)
            local dynamic = shape:CreateDynamicMaterialInstance(0, base, none)
            local image = Draw.load(api.folder .. "models/" .. name .. ".png") or Draw.texture("cWhite")
            if valid(dynamic) and valid(image) then retexture(dynamic, textureNames(base), image) end
        end
        hidden = {}
        local list = { pawn.Mesh }
        for _, part in ipairs(PARTS) do list[#list + 1] = pawn[part] end
        for _, part in ipairs({ "Mouth", "Accessory1", "Accessory2", "Accessory3" }) do list[#list + 1] = pawn[part] end
        for _, part in ipairs(list) do
            if valid(part) and part:IsVisible() then
                hidden[#hidden + 1] = part
                part:SetVisibility(false, false)
            end
        end
        return true
    end

    function modules.import.run()
        local settings = modules.import.get
        local name = files[settings.file.value]
        if loaded ~= name and failed ~= name then
            if loaded then modules.import.stop() end
            if build(name) then loaded = name else failed = name end
        end
        if not valid(shape) then return end
        local velocity = api.pawn().CharacterMovement.Velocity
        local moving = math.min(1, math.sqrt(velocity.X ^ 2 + velocity.Y ^ 2) / 400)
        local sway = settings.waddle.value and math.sin(api.now() * 9) * 8 * moving or 0
        local spin = modules.spin.on and (api.now() * modules.spin.get.speed.value) % 360 or 0
        shape:K2_SetRelativeRotation({ Pitch = 0, Yaw = settings.turn.value + spin, Roll = sway }, false, {}, true)
        local scale = settings.scale.value
        shape:SetRelativeScale3D({ X = scale, Y = scale, Z = scale })
    end
    function modules.import.stop()
        if valid(shape) then
            shape:ClearAllMeshSections()
            shape:SetVisibility(false, false)
        end
        for _, part in ipairs(hidden or {}) do
            if valid(part) then part:SetVisibility(true, false) end
        end
        shape, hidden, loaded, failed = nil, nil, nil, nil
    end

    return function()
        rings, wasUp = {}, false
        shape, hidden, loaded, failed = nil, nil, nil, nil
    end
end
