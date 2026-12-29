return function(api)
    local modules, valid = api.modules, api.valid

    -- FPS -------------------------------------------------------------------

    local SWITCHES = {
        grass = { "grass.Enable 0", "grass.densityScale 0", "foliage.DensityScale 0" },
        flat = { "r.Streaming.MipBias 15", "r.MipMapLODBias 15", "r.MaxAnisotropy 0", "r.DetailMode 0", "r.MaterialQualityLevel 0" },
        shadows = { "r.ShadowQuality 0", "r.Shadow.Virtual.Enable 0", "r.Shadow.DistanceScale 0", "r.Shadow.CSM.MaxCascades 0", "r.ContactShadows 0", "r.DistanceFieldShadowing 0" },
        light = { "r.Lumen.DiffuseIndirect.Allow 0", "r.Lumen.Reflections.Allow 0", "r.AmbientOcclusionLevels 0", "r.SSR.Quality 0", "r.DistanceFieldAO 0", "r.SubsurfaceScattering 0" },
        sky = { "r.VolumetricCloud 0", "r.VolumetricFog 0", "r.Fog 0" },
        effects = { "r.BloomQuality 0", "r.MotionBlurQuality 0", "r.DepthOfFieldQuality 0", "r.LensFlareQuality 0", "r.SceneColorFringeQuality 0", "r.Tonemapper.GrainQuantization 0" }
    }
    local HIDE = {
        grass = { "grass", "weed", "flower", "fern", "bush", "shrub", "plant", "clover", "ivy", "hedge", "wheat", "foliage" },
        trees = { "tree", "pine", "birch", "spruce", "stump", "treelog" },
        clutter = { "trash", "paper", "debris", "litter", "bottle", "newspaper", "cardboard", "leaves", "pebble", "junk" }
    }
    local KEEP = { "_bld_", "mountain", "shelter", "wall", "cliff", "terrain", "landscape" }
    local NOT_THESE = { "street", "power_?plant", "plantation", "planter", "plantpot", "wallpaper", "toiletpaper", "spine", "alpine", "treehouse", "greenhouse" }
    local original, applied = {}, {}
    local function system() return StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") end
    local function command(text) system():ExecuteConsoleCommand(api.controller(), text, api.controller()) end

    local function switch(line)
        local name = line:match("^%S+")
        if original[name] == nil then original[name] = system():GetConsoleVariableFloatValue(name) end
        command(line)
    end
    local function switchBack(line)
        local name = line:match("^%S+")
        if original[name] ~= nil then command(("%s %g"):format(name, original[name])) end
    end

    local groupOf, concealed = {}, {}
    local queue, position, nextSweep, sample = nil, 1, 0, {}
    local function meshGroup(name)
        if groupOf[name] == nil then
            local lower, found = name:lower(), false
            -- These contain a hidden word, like the tree in street.
            for _, word in ipairs(NOT_THESE) do lower = lower:gsub(word, "") end
            for _, word in ipairs(KEEP) do
                if lower:find(word, 1, true) then lower = "" end
            end
            for _, group in ipairs({ "clutter", "grass", "trees" }) do
                for _, word in ipairs(HIDE[group]) do
                    if not found and lower:find(word, 1, true) then found = group end
                end
            end
            groupOf[name] = found
            if found and #sample < 60 then sample[#sample + 1] = name .. "=" .. found end
        end
        return groupOf[name]
    end

    -- Thousands of objects, so a few hundred each frame, and again later for parts of the map that load in.
    local function sweep(settings)
        if not queue then
            if api.now() < nextSweep then return end
            queue, position = FindAllOf("StaticMeshComponent") or {}, 1
        end
        for _ = 1, 150 do
            local part = queue[position]
            if not part then
                if #sample > 0 and nextSweep == 0 then api.log(("looked at %d objects. %s"):format(position, table.concat(sample, " "))) end
                queue, nextSweep = nil, api.now() + 90
                return
            end
            position = position + 1
            if valid(part) then
                local mesh = part.StaticMesh
                if valid(mesh) then
                    local group = meshGroup(mesh:GetFName():ToString())
                    if group and settings[group].value then
                        local address = part:GetAddress()
                        if not concealed[address] and part:IsVisible() then
                            concealed[address] = { part = part, group = group }
                            part:SetVisibility(false, false)
                        end
                    end
                end
            end
        end
    end
    local function reveal(group)
        for address, entry in pairs(concealed) do
            if not group or entry.group == group then
                if valid(entry.part) then entry.part:SetVisibility(true, false) end
                concealed[address] = nil
            end
        end
    end

    function modules.fps.run()
        local settings = modules.fps.get
        for id, lines in pairs(SWITCHES) do
            if settings[id].value and not applied[id] then
                applied[id] = true
                for _, line in ipairs(lines) do switch(line) end
            elseif not settings[id].value and applied[id] then
                applied[id] = nil
                for _, line in ipairs(lines) do switchBack(line) end
            end
        end
        for id in pairs(HIDE) do
            if applied["hide" .. id] ~= settings[id].value then
                if applied["hide" .. id] then reveal(id) end
                applied["hide" .. id], nextSweep = settings[id].value, 0
            end
        end
        if applied.view ~= settings.view.value then
            applied.view = settings.view.value
            switch(("r.ViewDistanceScale %g"):format(settings.view.value / 100))
        end
        if settings.grass.value or settings.trees.value or settings.clutter.value then sweep(settings) end
    end
    function modules.fps.stop()
        for id, lines in pairs(SWITCHES) do
            if applied[id] then for _, line in ipairs(lines) do switchBack(line) end end
        end
        switchBack("r.ViewDistanceScale")
        reveal()
        applied, queue, nextSweep = {}, nil, 0
    end

    -- COLOR -----------------------------------------------------------------

    local FIELDS = { "SceneColorTint", "AutoExposureBias", "ColorSaturation" }
    local before
    function modules.tint.run()
        local settings, look = modules.tint.get, api.pawn().FirstPersonCamera.PostProcessSettings
        if not before then
            before = {}
            for _, name in ipairs(FIELDS) do before[name] = look["bOverride_" .. name] end
            before.bias = look.AutoExposureBias
        end
        local color, strength = api.COLORS[settings.color.value], settings.strength.value / 100
        look.bOverride_SceneColorTint = true
        local tint = look.SceneColorTint
        tint.R, tint.G, tint.B = 1 - strength * (1 - color[1]), 1 - strength * (1 - color[2]), 1 - strength * (1 - color[3])
        look.bOverride_AutoExposureBias = settings.bright.value ~= 0 or before.AutoExposureBias
        look.AutoExposureBias = before.bias + settings.bright.value
        look.bOverride_ColorSaturation = true
        local saturation = look.ColorSaturation
        local amount = settings.color2.value / 100
        saturation.X, saturation.Y, saturation.Z, saturation.W = amount, amount, amount, 1
    end
    function modules.tint.stop()
        if not before then return end
        local look = api.pawn().FirstPersonCamera.PostProcessSettings
        local tint, saturation = look.SceneColorTint, look.ColorSaturation
        tint.R, tint.G, tint.B = 1, 1, 1
        saturation.X, saturation.Y, saturation.Z, saturation.W = 1, 1, 1, 1
        look.AutoExposureBias = before.bias
        for _, name in ipairs(FIELDS) do look["bOverride_" .. name] = before[name] end
        before = nil
    end

    -- HITS AND KILLS --------------------------------------------------------

    local numbers = {}
    function api.addNumber(amount, x, y, z)
        numbers[#numbers + 1] = { text = tostring(math.floor(amount)), x = x, y = y, z = z, time = api.now(), side = math.random(-30, 30) }
        if #numbers > 25 then table.remove(numbers, 1) end
    end
    function modules.numbers.run()
        local camera, now = api.camera(), api.now()
        for i = #numbers, 1, -1 do
            local number = numbers[i]
            local age = now - number.time
            if age > 1 then
                table.remove(numbers, i)
            else
                local x, y = api.Maths.project(camera, number.x, number.y, number.z)
                if x then api.big():text(number.text):color(1, 1 - age * 0.6, 0.3, 1 - age * age):place(x + number.side * age, y - 20 - 55 * age) end
            end
        end
    end

    local WORDS = { "", "DOUBLE KILL", "TRIPLE KILL", "QUAD KILL", "RAMPAGE", "UNSTOPPABLE", "GODLIKE", "MASSACRE" }
    local total, streak, lastKill = nil, 0, -100
    function modules.streak.run()
        local stats, now = api.controller(), api.now()
        local kills = stats.ZombieKills + stats.BossZombieKills + stats.AnimalKills + stats.HumanKills
        if total and kills > total then
            if now - lastKill > modules.streak.get.time.value then streak = 0 end
            streak, lastKill = streak + kills - total, now
        end
        total = kills
        local age = now - lastKill
        if streak >= 2 and age < 2 then
            local camera = api.camera()
            local r, g, b = api.rainbow(now)
            if streak < 5 then r, g, b = 1, 1, 1 end
            local word = WORDS[math.min(streak, #WORDS)]
            api.huge():text(word .. "  x" .. streak):color(r, g, b, math.min(1, 2 - age)):place(camera.width / 2, camera.height * 0.22)
        end
    end
    function modules.streak.stop() total, streak = nil, 0 end

    -- SPOTS -----------------------------------------------------------------

    local spot, message, messageUntil = nil, nil, 0
    local function say(text) message, messageUntil = text, api.now() + 2 end
    local function teleport(x, y, z) api.pawn():K2_SetActorLocation({ X = x, Y = y, Z = z }, false, {}, true) end
    function modules.mark.run()
        modules.mark.on = false
        local here = api.pawn():K2_GetActorLocation()
        spot = { here.X, here.Y, here.Z }
        say("Spot saved")
    end
    function modules.recall.run()
        modules.recall.on = false
        if not spot then return say("Save a spot first") end
        teleport(spot[1], spot[2], spot[3] + 5)
    end
    function modules.cratetp.run()
        modules.cratetp.on = false
        local crate = api.nearestCrate()
        if not crate then return say("Turn on Loot ESP first") end
        teleport(crate.x, crate.y, crate.z + 150)
    end
    function api.drawMessage()
        if message and api.now() < messageUntil then api.big():text(message):color(1, 1, 1, 1):place(api.camera().width / 2, api.camera().height * 0.7) end
    end

    return function()
        applied, concealed, queue, nextSweep, before, numbers, total, streak, spot = {}, {}, nil, 0, nil, {}, nil, 0, nil
    end
end
