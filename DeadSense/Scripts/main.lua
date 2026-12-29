local Draw = require("draw")
local Maths = require("maths")
local Menu = require("menu")
local modules = require("modules")

local folder = debug.getinfo(1, "S").source:match("^@(.*[/\\])[Ss]cripts[/\\]") or "ue4ss/Mods/X2Cheatz/"
local GUN = "/Game/Inventory/Items/Pickups/Weapons/Firearms/BP_FirearmPickup.BP_FirearmPickup_C"
local INVENTORY = "/Game/JigSInventory/Jigsaw/Components/BP_JigComponent.BP_JigComponent_C"
local HUMAN_LINES = {
    { "Head", "neck_01" }, { "neck_01", "spine_03" }, { "spine_03", "Pelvis" },
    { "neck_01", "upperarm_l" }, { "upperarm_l", "lowerarm_l" }, { "lowerarm_l", "hand_l" },
    { "neck_01", "upperarm_r" }, { "upperarm_r", "lowerarm_r" }, { "lowerarm_r", "hand_r" },
    { "Pelvis", "Thigh_L" }, { "Thigh_L", "calf_l" }, { "calf_l", "Foot_L" },
    { "Pelvis", "Thigh_R" }, { "Thigh_R", "calf_r" }, { "calf_r", "Foot_R" }
}
local ANIMAL_LINES = {
    { "Head", "Neck" }, { "Neck", "Spine1" }, { "Spine1", "Pelvis" },
    { "Neck", "L-Forearm" }, { "L-Forearm", "L-Hand" }, { "Neck", "R-Forearm" }, { "R-Forearm", "R-Hand" },
    { "Pelvis", "L-Calf" }, { "L-Calf", "L-Foot" }, { "Pelvis", "R-Calf" }, { "R-Calf", "R-Foot" }
}
local COLORS = { { 1, 1, 1 }, { 1, 0.15, 0.15 }, { 0.2, 1, 0.3 }, { 0.25, 0.55, 1 }, { 0.7, 0.3, 1 }, { 1, 0.9, 0.2 } }
local AIM_KEYS = { "RightMouseButton", "LeftMouseButton", "ThumbMouseButton", "LeftAlt" }

for _, module in ipairs(modules) do modules[module.id] = module end

local controller, pawn, camera
local enemies, vehicles, features, names = {}, {}, {}, {}
local frame, now, delta = 0, os.clock(), 0.016
local hooked = {}
local frameRate = 60
local logFile = io.open(folder .. "x2_cheatz.log", "w")

local function log(text)
    print("[X2] " .. text .. "\n")
    if logFile then
        logFile:write(text, "\n")
        logFile:flush()
    end
end

local function valid(object)
    return object ~= nil and object:IsValid()
end

local keyNames = {}
local function key(name)
    keyNames[name] = keyNames[name] or { KeyName = FName(name) }
    return keyNames[name]
end

local boneNames = {}
local function bone(name)
    boneNames[name] = boneNames[name] or FName(name)
    return boneNames[name]
end

local input = {
    down = function(name) return controller:IsInputKeyDown(key(name)) end,
    pressed = function(name) return controller:WasInputKeyJustPressed(key(name)) end
}

-- SETTINGS ------------------------------------------------------------------

local function save()
    local file = io.open(folder .. "settings.txt", "w")
    if not file then return end
    for _, module in ipairs(modules) do
        file:write(module.id, "|on|", tostring(module.on), "\n")
        for _, setting in ipairs(module.settings) do file:write(module.id, "|", setting.id, "|", tostring(setting.value), "\n") end
    end
    file:close()
end

local function load()
    local file = io.open(folder .. "settings.txt", "r")
    if not file then return end
    for line in file:lines() do
        local id, name, value = line:match("^([^|]+)|([^|]+)|(.*)$")
        local module = modules[id]
        if module and name == "on" then
            module.on = value == "true"
        elseif module and module.get[name] then
            local setting = module.get[name]
            if setting.kind == "check" then
                setting.value = value == "true"
            elseif setting.kind == "key" then
                setting.value = value
            else
                local number = tonumber(value) or setting.value
                setting.value = math.max(setting.min or 1, math.min(setting.max or #setting.options, number))
            end
        end
    end
    file:close()
end

-- ENEMIES -------------------------------------------------------------------

local function propertiesOf(object)
    local class = object:GetClass()
    local id = class:GetFName():ToString()
    if features[id] then return features[id], id end
    local found = { kinds = {} }
    while valid(class) do
        found.kinds[class:GetFName():ToString()] = true
        class:ForEachProperty(function(property) found[property:GetFName():ToString()] = true end)
        class = class:GetSuperStruct()
        if valid(class) and class:GetFullName():find("/Script/Engine", 1, true) then break end
    end
    features[id] = found
    return found, id
end

local function niceName(id)
    if not names[id] then
        names[id] = id:gsub("_C$", ""):gsub("^BP_", ""):gsub("^Animal", ""):gsub("_", " ")
    end
    return names[id]
end

local function isDead(enemy)
    local actor, has = enemy.actor, enemy.has
    if has["IsDead?"] and actor["IsDead?"] or has["Dead"] and actor["Dead"] or has["IsBaseActorDead?"] and actor["IsBaseActorDead?"] then return true end
    return enemy.health ~= nil and enemy.health <= 0
end

local function readHealth(enemy)
    local actor, has = enemy.actor, enemy.has
    if has.DamageComponent then
        local component = actor.DamageComponent
        if valid(component) then enemy.health, enemy.full = component.CurrentHealth, component.StandardHealthValue end
    elseif has.BP_AIComponent then
        local component = actor.BP_AIComponent
        if valid(component) then
            enemy.health, enemy.full = component.Health, component.MaxHealth
            if component.Dead then enemy.health = 0 end
        end
    elseif has.Health then
        enemy.health = actor.Health
    end
    if enemy.health then enemy.full = math.max(enemy.full or 1, enemy.health, 1) end
end

local registry, roster, corpses, seenPawns = {}, {}, {}, {}
local rosterSpot, pawnQueue, pawnSpot, nextPawnList = 1, nil, 1, 0
local scanReport = "not scanned yet"

local function meet(actor)
    local address = actor:GetAddress()
    local old = seenPawns[address]
    local has, id = propertiesOf(actor)
    if old and old.id == id and (old.enemy == nil or valid(old.enemy.actor)) then return end
    seenPawns[address] = { id = id }
    if has.kinds.BP_VehicleMaster_C then
        vehicles[#vehicles + 1] = actor
        return
    end
    local kind = has.kinds.BP_MasterAICharacter_C and "human" or has.kinds.BP_Animal_C and "animal" or has.kinds.BP_AI_C and "zombie"
    if not kind or id:find("AnimalDog") or id:find("Trader") then return end
    local mesh = actor.Mesh
    if not valid(mesh) then return end
    local enemy = { actor = actor, address = address, has = has, name = niceName(id), kind = kind, visible = false, mesh = mesh, distance = 1e9 }
    enemy.human = mesh:GetBoneIndex(bone("spine_03")) >= 0
    seenPawns[address].enemy = enemy
    registry[address] = enemy
    roster[#roster + 1] = enemy
end

local function refresh(enemy, here)
    if not valid(enemy.actor) or not valid(enemy.mesh) then return false end
    readHealth(enemy)
    if isDead(enemy) then
        enemy.diedAt = now
        corpses[#corpses + 1] = enemy
        return false
    end
    local place = enemy.actor:K2_GetActorLocation()
    local x, y, z = place.X - here.X, place.Y - here.Y, place.Z - here.Z
    enemy.x, enemy.y, enemy.z = place.X, place.Y, place.Z
    enemy.distance = math.sqrt(x * x + y * y + z * z) / 100
    return true
end

-- A big horde is over a hundred pawns, so only a few get looked at each frame.
local function trackEnemies()
    if pawnQueue then
        for _ = 1, 12 do
            local actor = pawnQueue[pawnSpot]
            if not actor then
                pawnQueue, nextPawnList = nil, now + 1.5
                break
            end
            pawnSpot = pawnSpot + 1
            if valid(actor) then meet(actor) end
        end
    elseif now >= nextPawnList then
        pawnQueue, pawnSpot = FindAllOf("Pawn") or {}, 1
    end

    local here = pawn:K2_GetActorLocation()
    local checks = math.min(#roster, math.max(4, math.ceil(#roster / 15)))
    for _ = 1, checks do
        if rosterSpot > #roster then rosterSpot = 1 end
        local enemy = roster[rosterSpot]
        if not enemy then break end
        if refresh(enemy, here) then
            rosterSpot = rosterSpot + 1
        else
            registry[enemy.address] = nil
            roster[rosterSpot] = roster[#roster]
            roster[#roster] = nil
        end
    end
    if frame % 12 == 0 then
        local list, wanted = {}, modules.targets.get
        for _, enemy in ipairs(roster) do
            if enemy.distance < 400 and wanted[enemy.kind].value then list[#list + 1] = enemy end
        end
        table.sort(list, function(a, b) return a.distance < b.distance end)
        enemies = list
        for i = #vehicles, 1, -1 do
            if not valid(vehicles[i]) then table.remove(vehicles, i) end
        end
        scanReport = ("alive %d, bodies %d, in range %d"):format(#roster, #corpses, #list)
    end
end

local function boneAt(enemy, name)
    local cache = enemy.bones
    -- Far away nobody can tell that the bones are a couple of frames old.
    local age = enemy.distance < 12 and 1 or enemy.distance < 30 and 2 or enemy.distance < 60 and 4 or 6
    if not cache or frame - enemy.bonesFrame >= age then
        cache = {}
        enemy.bones, enemy.bonesFrame = cache, frame
    end
    if not cache[name] then
        local place = enemy.mesh:GetSocketLocation(bone(name))
        cache[name] = { place.X, place.Y, place.Z }
    end
    return cache[name]
end

local function aimPoints(enemy, wanted)
    local head, neck, chest = "Head", enemy.human and "neck_01" or "Neck", enemy.human and "spine_03" or "Spine1"
    if wanted == 4 then return { head, neck, chest, "Pelvis" } end
    return { ({ head, neck, chest })[wanted] }
end

local function refreshVisibility()
    if #enemies == 0 then return end
    for i = 0, 1 do
        local enemy = enemies[(frame * 2 + i) % math.min(#enemies, 25) + 1]
        if valid(enemy.actor) then enemy.visible = controller:LineOfSightTo(enemy.actor, { X = 0, Y = 0, Z = 0 }, false) end
    end
end

local function closest(limit, wanted, visibleOnly, first)
    local best, bestDistance
    for i = 1, math.min(#enemies, 25) do
        local enemy = enemies[i]
        local ahead = (enemy.x - camera.x) * camera.fx + (enemy.y - camera.y) * camera.fy + (enemy.z - camera.z) * camera.fz
        if ahead > -100 and (enemy.visible or not visibleOnly) and valid(enemy.actor) and valid(enemy.mesh) then
            for _, name in ipairs(aimPoints(enemy, wanted)) do
                local point = boneAt(enemy, name)
                local x, y = Maths.project(camera, point[1], point[2], point[3])
                if x then
                    local away = math.sqrt((x - camera.width / 2) ^ 2 + (y - camera.height / 2) ^ 2)
                    if away < limit then
                        local score = first == 2 and enemy.distance or first == 3 and (enemy.health or 1e6) or away
                        if not bestDistance or score < bestDistance then best, bestDistance = { enemy = enemy, bone = name, point = point }, score end
                    end
                end
            end
        end
    end
    return best
end

-- SHOOTING ------------------------------------------------------------------

local gun
local api
local shots, naturalHit = {}, false
local nextShot, triggerSince = 0, nil
local markerUntil, hitLog, tracers, lastHit = 0, {}, {}, nil

local gunFrame, gunNow = -1, nil
local findGun
local function currentGun()
    if gunFrame ~= frame then gunFrame, gunNow = frame, findGun() end
    return valid(gunNow) and gunNow or nil
end
function findGun()
    if not pawn["HoldingFirearm?"] then return end
    local out = {}
    local ok, returned = pcall(function() return pawn:GetCurrentActiveWeapon(out) end)
    local found = out.EquippedWeapon or (ok and type(returned) == "userdata" and returned) or nil
    if valid(found) then return found end
    return valid(gun) and gun or nil
end

local function shoot(weapon)
    weapon.FireReady = true
    weapon:FireBullet()
end

local refills = {}
local hooks = {
    FireBullet = function(context)
        gun = context:get()
        shots[#shots + 1] = { gun = gun, hit = naturalHit }
        naturalHit = false
    end,
    SERVER_DamageEvent = function(context, head, actor, point)
        -- Hits from other cheats aren't the bullet landing, or Silent Aim would skip the next shot.
        if not api.extra then naturalHit = true end
        markerUntil = now + 0.3
        local target = actor:get()
        if valid(target) and api.onHit then
            local p = point:get()
            api.onHit(context:get(), target, head:get(), { X = p.X, Y = p.Y, Z = p.Z })
        end
        if valid(target) then lastHit = niceName(target:GetClass():GetFName():ToString()) end
    end,
    Client_HitUI = function(_, damage, _, point)
        if modules.numbers.on then
            local p = point:get()
            api.addNumber(damage:get(), p.X, p.Y, p.Z)
        end
        if modules.log.on then hitLog[#hitLog + 1] = { text = "Hit " .. (lastHit or "something") .. " for " .. math.floor(damage:get()), untilTime = now + 4 } end
    end,
    SpawnTrail = function(_, from, to)
        if not modules.tracers.on then return end
        local a, b = from:get(), to:get()
        tracers[#tracers + 1] = { a.X, a.Y, a.Z, b.X, b.Y, b.Z, untilTime = now + modules.tracers.get.time.value }
        if #tracers > 24 then table.remove(tracers, 1) end
    end,
    StartRecoil = function(context)
        if not modules.recoil.on then return end
        local weapon = context:get()
        weapon.TempPitch, weapon.TempYaw = 0, 0
        if valid(weapon.RecoilTL) then weapon.RecoilTL:Stop() end
    end
}
local inventoryHooks = {
    SERVER_FireArmChamberWeapon = function(context, _, _, bullet)
        if not modules.ammo.on then return end
        local id = bullet:get()
        refills[#refills + 1] = { inventory = context:get(), id = { A = id.A, B = id.B, C = id.C, D = id.D } }
    end
}

local hookErrors = {}
local function hookAll(path, list)
    if not valid(StaticFindObject(path)) then return false end
    for name, callback in pairs(list) do
        local ok, problem = pcall(RegisterHook, path .. ":" .. name, function(...)
            local fine, reason = pcall(callback, ...)
            if not fine then
                hookErrors[name] = (hookErrors[name] or 0) + 1
                if hookErrors[name] <= 3 then log("hook " .. name .. ": " .. tostring(reason)) end
            end
        end)
        log(ok and "hooked " .. name or "could not hook " .. name .. ": " .. tostring(problem))
    end
    return true
end

local function hookGun()
    hooked.gun = hooked.gun or hookAll(GUN, hooks)
    hooked.inventory = hooked.inventory or hookAll(INVENTORY, inventoryHooks)
end

local function refillMags()
    local list = refills
    refills = {}
    for _, refill in ipairs(list) do
        if valid(refill.inventory) then
            refill.inventory:ServerUpdateCountByUID(refill.id, 30)
            refill.inventory:ClientUpdateCount(refill.id, 30, false)
        end
    end
end

local function silentAim()
    local settings = modules.silent.get
    local done = shots
    shots = {}
    if not modules.silent.on then return end
    for _, shot in ipairs(done) do
        local target = not shot.hit and valid(shot.gun) and closest(settings.fov.value, settings.bone.value, settings.visible.value)
        if target then
            local p = target.point
            shot.gun:SERVER_DamageEvent(target.bone == "Head", target.enemy.actor, { X = p[1], Y = p[2], Z = p[3] })
            naturalHit = false
        end
    end
end

local function autoFire()
    local weapon = currentGun()
    if not weapon or Menu.visible or pawn["Reloading?"] then
        triggerSince = nil
        return
    end
    local wants = modules.rapid.on and input.down("LeftMouseButton")
    if modules.trigger.on then
        local target = closest(modules.trigger.get.size.value, 4, true)
        if target then
            triggerSince = triggerSince or now
            wants = wants or now - triggerSince >= modules.trigger.get.delay.value / 1000
        else
            triggerSince = nil
        end
    end
    if wants and now >= nextShot then
        nextShot = now + 1 / (modules.rapid.on and modules.rapid.get.rate.value or 8)
        shoot(weapon)
    end
end

local function noRecoil()
    local weapon = currentGun()
    if weapon then
        weapon.TempPitch, weapon.TempYaw = 0, 0
        if valid(weapon.RecoilTL) then weapon.RecoilTL:Stop() end
    end
    if modules.recoil.get.shake.value then controller.PlayerCameraManager:StopAllCameraShakes(true) end
end

local function aimbot()
    local settings = modules.aimbot.get
    local held = AIM_KEYS[settings.key.value]
    if Menu.visible or held and not input.down(held) then return end
    local target = closest(settings.fov.value, settings.bone.value, settings.visible.value, settings.first.value)
    if not target then return end
    local pitch, yaw = Maths.angles(camera, target.point[1], target.point[2], target.point[3])
    local share = settings.smooth.value <= 1 and 1 or math.min(1, delta * 60 / settings.smooth.value)
    local current = controller:GetControlRotation()
    controller:SetControlRotation({
        Pitch = Maths.wrap(current.Pitch + Maths.wrap(pitch - camera.pitch) * share),
        Yaw = current.Yaw + Maths.wrap(yaw - camera.yaw) * share,
        Roll = 0
    })
end

-- VISUALS -------------------------------------------------------------------

local pools, used = {}, {}
local function take(kind, make)
    pools[kind] = pools[kind] or {}
    used[kind] = (used[kind] or 0) + 1
    local pool = pools[kind]
    pool[used[kind]] = pool[used[kind]] or make()
    return pool[used[kind]]
end
local function rect() return take("rect", function() return Draw.rect(20) end) end
local function stroke() return take("stroke", function() return Draw.stroke(19) end) end
local function label() return take("label", function() return Draw.label(9, 21, 0.5) end) end
local function note() return take("note", function() return Draw.label(10, 30) end) end

local function frameOf(x, y, w, h, color, alpha)
    rect():color(color[1], color[2], color[3], alpha):place(x, y, w, 1)
    rect():color(color[1], color[2], color[3], alpha):place(x, y + h, w + 1, 1)
    rect():color(color[1], color[2], color[3], alpha):place(x, y, 1, h)
    rect():color(color[1], color[2], color[3], alpha):place(x + w, y, 1, h)
end

local function radar()
    local settings = modules.radar.get
    local size, range = settings.size.value, settings.range.value
    local left, top = camera.width - size - 16, 16
    rect():color(0.02, 0.02, 0.03, 0.75):place(left, top, size, size)
    frameOf(left, top, size, size, COLORS[1], 0.8)
    rect():color(1, 1, 1, 0.2):place(left + size / 2, top, 1, size)
    rect():color(1, 1, 1, 0.2):place(left, top + size / 2, size, 1)
    local here = pawn:K2_GetActorLocation()
    local yaw = math.rad(camera.yaw)
    for i = 1, math.min(#enemies, 25) do
        local enemy = enemies[i]
        if valid(enemy.actor) and enemy.distance <= range then
            local place = enemy.actor:K2_GetActorLocation()
            local x, y = (place.X - here.X) / 100, (place.Y - here.Y) / 100
            local ahead, side = x * math.cos(yaw) + y * math.sin(yaw), y * math.cos(yaw) - x * math.sin(yaw)
            local half = size / 2
            local px, py = side / range * half, -ahead / range * half
            if math.abs(px) < half - 3 and math.abs(py) < half - 3 then
                local color = COLORS[enemy.visible and modules.esp.get.color.value or modules.esp.get.hidden.value]
                rect():color(color[1], color[2], color[3], 1):place(left + half + px - 2, top + half + py - 2, 4, 4)
            end
        end
    end
end

local function circle()
    local radius = modules.aimbot.on and modules.aimbot.get.fov.value or modules.silent.get.fov.value
    local cx, cy, steps = camera.width / 2, camera.height / 2, 40
    for i = 0, steps - 1 do
        local a, b = i / steps * 2 * math.pi, (i + 1) / steps * 2 * math.pi
        local r, g, blue = Menu.accent(modules.circle.get.color.value, i / steps)
        stroke():color(r, g, blue, 0.6):line(cx + math.cos(a) * radius, cy + math.sin(a) * radius, cx + math.cos(b) * radius, cy + math.sin(b) * radius, 1)
    end
end

local function crosshair()
    local settings = modules.crosshair.get
    local cx, cy = math.floor(camera.width / 2), math.floor(camera.height / 2)
    local size, gap = settings.size.value, settings.gap.value
    local r, g, b = Menu.accent(settings.color.value, 0)
    local turn = settings.spin.value and now * 3 or 0
    if turn == 0 then
        rect():color(r, g, b, 1):place(cx - gap - size, cy, size, 1)
        rect():color(r, g, b, 1):place(cx + gap + 1, cy, size, 1)
        rect():color(r, g, b, 1):place(cx, cy - gap - size, 1, size)
        rect():color(r, g, b, 1):place(cx, cy + gap + 1, 1, size)
    else
        for i = 0, 3 do
            local angle = turn + i * math.pi / 2
            stroke():color(r, g, b, 1):line(cx + math.cos(angle) * gap, cy + math.sin(angle) * gap, cx + math.cos(angle) * (gap + size), cy + math.sin(angle) * (gap + size), 2)
        end
    end
    if settings.dot.value then rect():color(r, g, b, 1):place(cx, cy, 1, 1) end
end

local function marker()
    if now > markerUntil then return end
    local cx, cy = camera.width / 2, camera.height / 2
    for _, way in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
        stroke():color(1, 1, 1, 1):line(cx + way[1] * 5, cy + way[2] * 5, cx + way[1] * 12, cy + way[2] * 12, 2)
    end
end

local function drawTracers()
    local color = COLORS[modules.tracers.get.color.value]
    for i = #tracers, 1, -1 do
        local t = tracers[i]
        if now > t.untilTime then
            table.remove(tracers, i)
        else
            local x1, y1 = Maths.project(camera, t[1], t[2], t[3])
            local x2, y2 = Maths.project(camera, t[4], t[5], t[6])
            if x1 and x2 then stroke():color(color[1], color[2], color[3], 0.8):line(x1, y1, x2, y2, 1.5) end
        end
    end
end

local function drawLog()
    for i = #hitLog, 1, -1 do
        if now > hitLog[i].untilTime or #hitLog - i >= 6 then table.remove(hitLog, i) end
    end
    for i, entry in ipairs(hitLog) do note():text(entry.text):color(1, 1, 1, 0.95):place(16, camera.height / 2 + i * 16) end
end

local logo
local function hud()
    logo = logo or Draw.image("logo", 30)
    logo:color(1, 1, 1, 1):place(12, 10, 34, 34)
    note():text("DeadSense" .. (modules.hud.get.fps.value and "   " .. math.floor(frameRate / 2 + 0.5) * 2 .. " FPS" or "")):color(1, 1, 1, 1):place(52, 18)
    if not modules.hud.get.list.value then return end
    local y = 48
    for _, module in ipairs(modules) do
        if module.on and module.id ~= "hud" and module.id ~= "menu" and module.id ~= "targets" then
            note():text(module.name):color(1, 1, 1, 0.9):place(14, y)
            y = y + 15
        end
    end
end

-- MOVEMENT AND PLAYER -------------------------------------------------------

local hopSpeed, inAir = 0, false
local function bhop()
    if Menu.visible or modules.fly.on or pawn["InVehicle?"] then return end
    local settings = modules.bhop.get
    local movement = pawn.CharacterMovement
    local velocity = movement.Velocity
    local speed = math.sqrt(velocity.X ^ 2 + velocity.Y ^ 2)
    local mode = movement.MovementMode
    if not input.down("SpaceBar") then
        hopSpeed, inAir = 0, false
        return
    end
    local forward = (input.down("W") and 1 or 0) - (input.down("S") and 1 or 0)
    local side = (input.down("D") and 1 or 0) - (input.down("A") and 1 or 0)
    local x, y = speed > 1 and velocity.X / speed or 0, speed > 1 and velocity.Y / speed or 0
    if settings.strafe.value and (forward ~= 0 or side ~= 0) then
        local yaw = math.rad(camera.yaw) + math.atan(side, forward)
        x, y = math.cos(yaw), math.sin(yaw)
    end
    if mode == 1 or mode == 2 then
        hopSpeed = math.min(settings.max.value, math.max(speed, inAir and hopSpeed or 0) * (1 + settings.gain.value / 100))
        pawn:LaunchCharacter({ X = x * hopSpeed, Y = y * hopSpeed, Z = movement.JumpZVelocity }, true, true)
        inAir = true
    elseif mode == 3 and inAir and hopSpeed > 100 then
        velocity.X, velocity.Y = x * hopSpeed, y * hopSpeed
    end
end

local spinBase, spinAngle = nil, 0
local function spin()
    local mesh = pawn.Mesh
    spinBase = spinBase or mesh.RelativeRotation.Yaw
    local settings = modules.spin.get
    if pawn["PlayerInFirstPerson?"] or pawn["InVehicle?"] then
        spinAngle = 0
    elseif settings.mode.value == 1 then
        spinAngle = (spinAngle + settings.speed.value * delta) % 360
    elseif settings.mode.value == 2 then
        spinAngle = math.random(0, 359)
    else
        spinAngle = 180
    end
    mesh:K2_SetRelativeRotation({ Pitch = 0, Yaw = spinBase + spinAngle, Roll = 0 }, false, {}, true)
end
local function spinOff()
    if spinBase then pawn.Mesh:K2_SetRelativeRotation({ Pitch = 0, Yaw = spinBase, Roll = 0 }, false, {}, true) end
    spinBase = nil
end

local function god() pawn.MedicalComponent["CanTakeDamage?"] = false end
local function godOff() pawn.MedicalComponent["CanTakeDamage?"] = true end

local function needs()
    pawn.StaminaComponent.CurrentStamina = pawn.StaminaComponent.MaxStamina
    if frame % 30 ~= 0 then return end
    local food = pawn["Hunger&ThirstComponent"]
    food.CurrentHunger, food.CurrentThirst = food.MaxHunger, food.MaxThirst
    pawn.RadiationComponent.CurrentRadiation = 0
end

local function normalFov()
    pawn.FirstPersonCamera:SetFieldOfView(pawn["PlayerInFirstPerson?"] and pawn.CurrentFieldOfViewFP or pawn.CurrentFieldOfView)
end
local wasZoomed = false
local function fovChanger()
    local zoomed = pawn["IsADS?"] or pawn["InVehicle?"] or pawn["PlayerUsingScope?"]
    if zoomed then
        if not wasZoomed then normalFov() end
    else
        pawn.FirstPersonCamera:SetFieldOfView(modules.fov.get.value.value)
    end
    wasZoomed = zoomed
end

-- MAIN LOOP -----------------------------------------------------------------

modules.aimbot.run, modules.recoil.run, modules.radar.run = aimbot, noRecoil, radar
modules.crosshair.run, modules.marker.run, modules.tracers.run, modules.log.run, modules.hud.run = crosshair, marker, drawTracers, drawLog, hud
modules.bhop.run, modules.god.run, modules.needs.run, modules.circle.run = bhop, god, needs, circle
modules.spin.run, modules.spin.stop = spin, spinOff
modules.god.stop, modules.fov.run, modules.fov.stop = godOff, fovChanger, normalFov

api = {
    modules = modules, input = input, valid = valid, Maths = Maths, Draw = Draw, COLORS = COLORS,
    rect = rect, stroke = stroke, label = label, boneAt = boneAt, gun = currentGun, propertiesOf = propertiesOf,
    controller = function() return controller end, pawn = function() return pawn end, camera = function() return camera end,
    enemies = function() return enemies end, vehicles = function() return vehicles end,
    frame = function() return frame end, now = function() return now end, menuOpen = function() return Menu.visible end,
    corpses = function() return corpses end, fps = function() return frameRate end, frameOf = frameOf, closest = closest, note = note,
    log = log, folder = folder, name = bone,
    underLine = function() return take("underLine", function() return Draw.stroke(8) end) end,
    underDot = function() return take("underDot", function() return Draw.image("dot", 8) end) end,
    overLine = function() return take("overLine", function() return Draw.stroke(9) end) end,
    overDot = function() return take("overDot", function() return Draw.image("dot", 9) end) end,
    big = function() return take("big", function() return Draw.label(13, 31, 0.5) end) end,
    huge = function() return take("huge", function() return Draw.label(26, 31, 0.5) end) end
}
local resets = { require("extras")(api), require("looks")(api), require("world")(api), require("esp")(api), require("horde")(api), require("more")(api) }
Menu.accent = function(choice, shift)
    local r, g, b
    if choice == 7 then r, g, b = api.rainbow(now / 3 + shift) else r, g, b = table.unpack(COLORS[choice]) end
    return r, g, b, 1
end

local failures, spent = {}, {}
local function costs()
    local list = {}
    for id, seconds in pairs(spent) do list[#list + 1] = { id, seconds * 1000 / 600 } end
    spent = {}
    table.sort(list, function(a, b) return a[2] > b[2] end)
    local text, total = {}, 0
    for i, entry in ipairs(list) do
        total = total + entry[2]
        if i <= 6 then text[#text + 1] = ("%s %.2f"):format(entry[1], entry[2]) end
    end
    return ("my cost %.2f ms a frame: "):format(total) .. table.concat(text, ", ")
end
local function attempt(id, callback)
    if (failures[id] or 0) >= 5 then return end
    local began = os.clock()
    local ok, problem = pcall(callback)
    spent[id] = (spent[id] or 0) + os.clock() - began
    if ok then
        failures[id] = nil
    else
        failures[id] = (failures[id] or 0) + 1
        log(id .. " failed: " .. tostring(problem))
        if failures[id] >= 5 and modules[id] then modules[id].broken = true end
    end
end

local function setMenu(visible)
    Menu.visible = visible
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    controller.bShowMouseCursor = visible
    controller:SetIgnoreLookInput(visible)
    if visible then
        library:SetInputMode_GameAndUIEx(controller, Draw.root, 0, false, false)
    else
        Menu.capturing = nil
        Menu.hide()
        library:SetInputMode_GameOnly(controller, false)
        save()
    end
end

local function enter()
    controller, pawn = nil, nil
    for _, candidate in pairs(FindAllOf("BP_PlayerController_C") or {}) do
        if valid(candidate) and valid(candidate.Pawn) and candidate.Pawn:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" then
            controller, pawn = candidate, candidate.Pawn
        end
    end
    if not controller then return false end
    enemies, pools, logo, shots, tracers = {}, {}, nil, {}, {}
    registry, roster, corpses, seenPawns, vehicles, pawnQueue, nextPawnList, rosterSpot = {}, {}, {}, {}, {}, nil, 0, 1
    spinBase, gun, refills, Menu.visible = nil, nil, {}, false
    for _, module in ipairs(modules) do module.running = false end
    for _, reset in ipairs(resets) do reset() end
    if not Draw.alive() then
        Draw.open(controller, folder)
        Menu.build(Draw, modules)
    end
    log("in game, screen " .. math.floor(Draw.width) .. "x" .. math.floor(Draw.height) .. ", art: " .. Draw.artLoaded())
    return true
end

local wantsToggle, waitUntil = false, 0
local function tick()
    local clock = os.clock()
    delta, now = math.min(0.1, math.max(0.001, clock - now)), clock
    frame = frame + 1
    frameRate = frameRate + (1 / delta - frameRate) * 0.05
    if not valid(controller) or not valid(pawn) or not Draw.alive() then
        controller = nil
        if now < waitUntil then return end
        waitUntil = now + 1
        if not enter() then return end
    end
    if frame % 120 == 0 then
        Draw.measure(controller)
        hookGun()
        if valid(controller.Pawn) and controller.Pawn:GetAddress() ~= pawn:GetAddress() and not pawn["InVehicle?"] then
            controller = nil
            return
        end
    end
    if wantsToggle then
        wantsToggle = false
        setMenu(not Menu.visible)
    end

    local manager = controller.PlayerCameraManager
    camera = Maths.camera(manager:GetCameraLocation(), manager:GetCameraRotation(), manager:GetFOVAngle(), Draw.width, Draw.height)
    for kind in pairs(used) do used[kind] = 0 end

    if not Menu.visible then
        for _, module in ipairs(modules) do
            local bind = module.get.bind.value
            if bind ~= "None" and input.pressed(bind) then module.on = not module.on end
        end
    end

    attempt("track", trackEnemies)
    attempt("visibility", refreshVisibility)
    if frame % 600 == 0 then
        local nearest = enemies[1]
        log(("status: %s | esp %s | nearest %s | gun %s"):format(scanReport, api.espReport or "off",
            nearest and nearest.name .. " " .. math.floor(nearest.distance) .. "m, visible " .. tostring(nearest.visible) or "none", tostring(currentGun() ~= nil)))
        log(("%d fps, "):format(math.floor(frameRate)) .. costs())
    end
    if modules.loot.on or modules.import.on or modules.model.on then attempt("crates", api.scanCrates) end
    attempt("ammo", refillMags)
    attempt("silent", silentAim)
    attempt("hits", api.afterHits)
    attempt("autofire", autoFire)
    for _, module in ipairs(modules) do
        if module.on and module.run then
            if not module.running then failures[module.id], module.broken = nil, nil end
            module.running = true
            attempt(module.id, module.run)
        elseif module.running and not module.on then
            module.running = false
            if module.stop then attempt(module.id, module.stop) end
        end
    end
    attempt("rings", api.drawRings)
    attempt("message", api.drawMessage)
    if Menu.visible then attempt("menuDraw", function() Menu.update(input) end) end

    for kind, pool in pairs(pools) do
        for i = (used[kind] or 0) + 1, #pool do pool[i]:show(false) end
    end
end

load()
-- ' is OEM_THREE on UK keyboards and OEM_SEVEN on US ones.
for _, name in ipairs({ "OEM_THREE", "OEM_SEVEN", "INS" }) do
    if Key[name] then RegisterKeyBind(Key[name], function() wantsToggle = true end) end
end

local lastProblem
LoopInGameThreadAfterFrames(1, function()
    local ok, problem = pcall(tick)
    if not ok and problem ~= lastProblem then
        lastProblem = problem
        log("tick failed: " .. tostring(problem))
    end
end)
log("DeadSense loaded. Load into your world, then press ' or Insert.")
