return function(api)
    local modules, input, valid, Maths, Draw = api.modules, api.input, api.valid, api.Maths, api.Draw
    local FLYING, FALLING = 5, 3

    local function each(range, action)
        for _, enemy in ipairs(api.enemies()) do
            if enemy.distance > range then break end
            if valid(enemy.actor) and valid(enemy.mesh) then action(enemy) end
        end
    end

    local function moveKeys()
        return (input.down("W") and 1 or 0) - (input.down("S") and 1 or 0), (input.down("D") and 1 or 0) - (input.down("A") and 1 or 0)
    end

    local function rainbow(shift)
        local h = (shift % 1) * 6
        local x = 1 - math.abs(h % 2 - 1)
        return table.unpack(({ { 1, x, 0 }, { x, 1, 0 }, { 0, 1, x }, { 0, x, 1 }, { x, 0, 1 }, { 1, 0, x } })[math.floor(h) % 6 + 1])
    end

    -- MOVEMENT --------------------------------------------------------------

    local passing = false
    function modules.fly.run()
        local pawn, camera, settings = api.pawn(), api.camera(), modules.fly.get
        if pawn["InVehicle?"] then return end
        local movement = pawn.CharacterMovement
        if movement.MovementMode ~= FLYING then movement:SetMovementMode(FLYING, 0) end
        if passing ~= settings.noclip.value then
            passing = settings.noclip.value
            pawn:SetActorEnableCollision(not passing)
        end
        local ahead, side, up = 0, 0, 0
        if not api.menuOpen() then
            ahead, side = moveKeys()
            up = (input.down("SpaceBar") and 1 or 0) - (input.down("LeftControl") and 1 or 0)
        end
        local x, y, z = camera.fx * ahead + camera.rx * side, camera.fy * ahead + camera.ry * side, camera.fz * ahead + up
        local length = math.sqrt(x * x + y * y + z * z)
        local speed = length > 0 and settings.speed.value / length or 0
        local velocity = movement.Velocity
        velocity.X, velocity.Y, velocity.Z = x * speed, y * speed, z * speed
    end
    function modules.fly.stop()
        local pawn = api.pawn()
        passing = false
        pawn:SetActorEnableCollision(true)
        pawn.CharacterMovement:SetMovementMode(FALLING, 0)
    end

    function modules.speed.run() api.pawn().CharacterMovement.MaxWalkSpeed = modules.speed.get.value.value end
    function modules.speed.stop() api.pawn().CharacterMovement.MaxWalkSpeed = api.pawn().StaminaComponent.WalkSpeed end

    local normalJump
    function modules.jump.run()
        local movement = api.pawn().CharacterMovement
        normalJump = normalJump or movement.JumpZVelocity
        movement.JumpZVelocity = modules.jump.get.value.value
    end
    function modules.jump.stop()
        if normalJump then api.pawn().CharacterMovement.JumpZVelocity = normalJump end
        normalJump = nil
    end

    function modules.blink.run()
        modules.blink.on = false
        local pawn, camera = api.pawn(), api.camera()
        local here, distance = pawn:K2_GetActorLocation(), modules.blink.get.distance.value * 100
        pawn:K2_SetActorLocation({ X = here.X + camera.fx * distance, Y = here.Y + camera.fy * distance, Z = here.Z + math.max(0, camera.fz) * distance + 10 }, true, {}, false)
    end

    -- ENEMIES ---------------------------------------------------------------

    local tapped = 0
    function modules.onetap.run()
        local enemies = api.enemies()
        for _ = 1, math.min(#enemies, 5) do
            tapped = tapped % #enemies + 1
            local enemy = enemies[tapped]
            if enemy.health == 1 or enemy.distance > 150 or not valid(enemy.actor) then goto skip end
            if enemy.has.DamageComponent then
                enemy.actor.DamageComponent.CurrentHealth = 1
            elseif enemy.has.BP_AIComponent then
                enemy.actor.BP_AIComponent.Health = 1
            elseif enemy.has.Health then
                enemy.actor.Health = 1
            end
            ::skip::
        end
    end

    local nextHit = 0
    function modules.aura.run()
        local settings = modules.aura.get
        if api.now() < nextHit or api.menuOpen() then return end
        local gun = api.gun()
        if not gun then return end
        nextHit = api.now() + 1 / settings.rate.value
        local done = false
        each(settings.range.value, function(enemy)
            if done or settings.visible.value and not enemy.visible then return end
            local head = api.boneAt(enemy, "Head")
            api.extra = true
            gun:SERVER_DamageEvent(true, enemy.actor, { X = head[1], Y = head[2], Z = head[3] })
            api.extra = false
            done = true
        end)
    end

    function modules.magnet.run()
        local settings, camera = modules.magnet.get, api.camera()
        local here, yaw = api.pawn():K2_GetActorLocation(), math.rad(camera.yaw)
        local count = 0
        each(settings.range.value, function(enemy)
            if count >= 8 then return end
            local row = (count % 4 - 1.5) * 90
            local out = settings.hold.value * 100 + math.floor(count / 4) * 100
            count = count + 1
            enemy.actor:K2_SetActorLocation({
                X = here.X + math.cos(yaw) * out - math.sin(yaw) * row,
                Y = here.Y + math.sin(yaw) * out + math.cos(yaw) * row,
                Z = here.Z + 10
            }, false, {}, true)
        end)
    end

    local frozen, resized = {}, {}
    local function restore(list, action)
        for _, actor in pairs(list) do
            if valid(actor) then action(actor) end
        end
    end
    function modules.freeze.run()
        each(400, function(enemy)
            if not frozen[enemy.address] then
                frozen[enemy.address] = enemy.actor
                enemy.actor.CustomTimeDilation = math.max(0.001, modules.freeze.get.speed.value / 100)
            end
        end)
    end
    function modules.freeze.stop()
        restore(frozen, function(actor) actor.CustomTimeDilation = 1 end)
        frozen = {}
    end

    local lastScale
    function modules.resize.run()
        local scale = modules.resize.get.scale.value
        if scale ~= lastScale then resized, lastScale = {}, scale end
        each(400, function(enemy)
            if not resized[enemy.address] then
                resized[enemy.address] = enemy.actor
                enemy.actor:SetActorScale3D({ X = scale, Y = scale, Z = scale })
            end
        end)
    end
    function modules.resize.stop()
        restore(resized, function(actor) actor:SetActorScale3D({ X = 1, Y = 1, Z = 1 }) end)
        resized, lastScale = {}, nil
    end

    function modules.ghost.run()
        if api.frame() % 60 == 0 then api.pawn().AIPerceptionStimuliSource:UnregisterFromPerceptionSystem() end
    end
    function modules.ghost.stop() api.pawn().AIPerceptionStimuliSource:RegisterWithPerceptionSystem() end

    function modules.vehicle.run()
        if api.frame() % 30 ~= 0 then return end
        for _, car in ipairs(api.vehicles()) do
            if valid(car) then
                car.VehicleHealthComponent.CurrentHealth = car.VehicleHealthComponent.MaxHealth
                car.FuelComponent.CurrentFuel = car.FuelComponent.MaxFuel
            end
        end
    end

    -- LOOT ------------------------------------------------------------------

    local raw, rawIndex, crates, found, nextScan = nil, 1, {}, {}, 0
    local function crateKind(id)
        if id:find("Safe") or id:find("Picklock") or id:find("Keycard") then return "locked" end
        if id:find("Gun") or id:find("Firearm") or id:find("Ammo") then return "guns" end
        if id:find("Military") or id:find("Mlitary") or id:find("Heli") then return "military" end
        return id:find("Medical") and "medical" or "rest"
    end
    local function crateName(id)
        return (id:gsub("_C$", ""):gsub("^BP_", ""):gsub("PicklockContainer_", ""):gsub("Container_", ""):gsub("Mlitary", "Military"):gsub("^%w+Loot_", "")
            :gsub("%d+$", ""):gsub("_", " "):gsub("(%l)(%u)", "%1 %2"))
    end

    -- There are thousands of objects, so this looks at a few hundred each frame.
    local function scanCrates()
        if not raw then
            if api.now() < nextScan then return end
            raw, rawIndex, found = FindAllOf("BP_LootContainer_C") or FindAllOf("Actor") or {}, 1, {}
        end
        for _ = 1, 250 do
            local actor = raw[rawIndex]
            if not actor then
                crates, raw, nextScan = found, nil, api.now() + 20
                return
            end
            rawIndex = rawIndex + 1
            if valid(actor) then
                local id = actor:GetClass():GetFName():ToString()
                if id:find("Container") then
                    local has = api.propertiesOf(actor)
                    if has.ContainerLooted then
                        local place = actor:K2_GetActorLocation()
                        found[#found + 1] = { actor = actor, x = place.X, y = place.Y, z = place.Z, name = crateName(id), kind = crateKind(id) }
                    end
                end
            end
        end
    end

    local near = {}
    function api.scanCrates() scanCrates() end
    function modules.loot.run()
        local settings, camera = modules.loot.get, api.camera()
        if api.frame() % 20 == 0 then
            near = {}
            for _, crate in ipairs(crates) do
                if settings[crate.kind].value then
                    local x, y, z = crate.x - camera.x, crate.y - camera.y, crate.z - camera.z
                    crate.distance = math.sqrt(x * x + y * y + z * z) / 100
                    if crate.distance <= settings.range.value then near[#near + 1] = crate end
                end
            end
            table.sort(near, function(a, b) return a.distance < b.distance end)
            local left = {}
            for _, crate in ipairs(near) do
                if #left >= settings.max.value then break end
                if valid(crate.actor) and not crate.actor.ContainerLooted then left[#left + 1] = crate end
            end
            near = left
        end
        for _, crate in ipairs(near) do
            local x, y = Maths.project(camera, crate.x, crate.y, crate.z + 30)
            if x and x > 0 and x < camera.width and y > 0 and y < camera.height then
                api.rect():color(1, 0.8, 0.2, 1):place(x - 2, y - 2, 4, 4)
                api.label():text(crate.name .. " " .. math.floor(crate.distance) .. "m"):color(1, 0.85, 0.35, 1):place(x, y + 4)
            end
        end
    end

    -- YOU -------------------------------------------------------------------

    local BODY = { "Torso", "Biceps", "LowerThighs", "Clothing_Feet", "Clothing_Legs", "Clothing_Torso", "Head", "Clothing_Gloves", "Arms",
        "EyebrowsMesh", "Feet", "LowerLegs", "Legs", "Hands", "Clothing_Armor", "HairMesh", "BeardMesh", "Mouth", "Accessory1", "Accessory2", "Accessory3" }
    local KINDS = { "zombie", "human", "animal" }
    local disguise, hidden, ownMesh, tried

    local function undress()
        hidden = {}
        for _, name in ipairs(BODY) do
            local part = api.pawn()[name]
            if valid(part) and part:IsVisible() then
                hidden[#hidden + 1] = part
                part:SetVisibility(false, false)
            end
        end
    end

    local function become()
        local pawn, what = api.pawn(), modules.model.get.what.value
        if what == 4 then
            local best
            for _, crate in ipairs(crates) do
                local x, y, z = crate.x - api.camera().x, crate.y - api.camera().y, crate.z - api.camera().z
                local away = x * x + y * y + z * z
                if valid(crate.actor) and (not best or away < best.away) then best = { away = away, crate = crate } end
            end
            local source = best and best.crate.actor.StaticMesh
            if not valid(source) or not valid(source.StaticMesh) then return false end
            local spot = { Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Translation = { X = 0, Y = 0, Z = -90 }, Scale3D = { X = 1, Y = 1, Z = 1 } }
            disguise = pawn:AddComponentByClass(StaticFindObject("/Script/Engine.StaticMeshComponent"), false, spot, false)
            disguise:SetMobility(2)
            disguise:SetCollisionEnabled(0)
            disguise:SetStaticMesh(source.StaticMesh)
            undress()
            if pawn.Mesh:IsVisible() then
                hidden[#hidden + 1] = pawn.Mesh
                pawn.Mesh:SetVisibility(false, false)
            end
            return true
        end
        for _, enemy in ipairs(api.enemies()) do
            if enemy.kind == KINDS[what] and valid(enemy.mesh) then
                local asset = enemy.mesh:GetSkeletalMeshAsset()
                if valid(asset) then
                    ownMesh = { asset = pawn.Mesh:GetSkeletalMeshAsset(), visible = pawn.Mesh:IsVisible(), gameHidden = pawn.Mesh.bHiddenInGame }
                    undress()
                    pawn.Mesh:SetSkeletalMeshAsset(asset)
                    pawn.Mesh:SetVisibility(true, false)
                    pawn.Mesh:SetHiddenInGame(false, false)
                    return true
                end
            end
        end
        return false
    end

    function modules.model.run()
        if tried ~= modules.model.get.what.value then
            if hidden then modules.model.stop() end
            if api.frame() % 30 == 0 and become() then tried = modules.model.get.what.value end
        end
    end
    function modules.model.stop()
        local pawn = api.pawn()
        if ownMesh then
            if valid(ownMesh.asset) then pawn.Mesh:SetSkeletalMeshAsset(ownMesh.asset) end
            pawn.Mesh:SetVisibility(ownMesh.visible, false)
            pawn.Mesh:SetHiddenInGame(ownMesh.gameHidden, false)
        end
        if valid(disguise) then disguise:SetVisibility(false, false) end
        for _, part in ipairs(hidden or {}) do
            if valid(part) then part:SetVisibility(true, false) end
        end
        disguise, hidden, ownMesh, tried = nil, nil, nil, nil
    end

    local mySize
    function modules.size.run()
        local scale = modules.size.get.scale.value
        if scale == mySize then return end
        mySize = scale
        api.pawn():SetActorScale3D({ X = scale, Y = scale, Z = scale })
    end
    function modules.size.stop()
        mySize = nil
        api.pawn():SetActorScale3D({ X = 1, Y = 1, Z = 1 })
    end

    local steps = {}
    function modules.trail.run()
        local settings, camera, now = modules.trail.get, api.camera(), api.now()
        if api.frame() % 4 == 0 then
            local here = api.pawn():K2_GetActorLocation()
            local last = steps[#steps]
            if not last or (here.X - last.x) ^ 2 + (here.Y - last.y) ^ 2 + (here.Z - last.z) ^ 2 > 900 then
                steps[#steps + 1] = { x = here.X, y = here.Y, z = here.Z - 70, time = now }
            end
        end
        while steps[1] and (now - steps[1].time > settings.time.value or #steps > 60) do table.remove(steps, 1) end
        for i = 2, #steps do
            local a, b = steps[i - 1], steps[i]
            local x1, y1 = Maths.project(camera, a.x, a.y, a.z)
            local x2, y2 = Maths.project(camera, b.x, b.y, b.z)
            if x1 and x2 and (x2 - x1) ^ 2 + (y2 - y1) ^ 2 < 4e6 then
                local red, green, blue
                if settings.color.value == 7 then
                    red, green, blue = rainbow(i / 20 + now / 2)
                else
                    red, green, blue = table.unpack(api.COLORS[settings.color.value])
                end
                api.stroke():color(red, green, blue, 1 - (now - b.time) / settings.time.value):line(x1, y1, x2, y2, 3)
            end
        end
    end
    function modules.trail.stop() steps = {} end

    -- WORLD -----------------------------------------------------------------

    local function worldSpeed(world, me)
        StaticFindObject("/Script/Engine.Default__GameplayStatics"):SetGlobalTimeDilation(api.controller(), world)
        api.pawn().CustomTimeDilation = me
    end
    local lastSpeed
    function modules.slow.run()
        local settings = modules.slow.get
        local world = settings.value.value / 100
        local me = settings.me.value and 1 / world or 1
        if lastSpeed == world * 1000 + me then return end
        lastSpeed = world * 1000 + me
        worldSpeed(world, me)
    end
    function modules.slow.stop()
        lastSpeed = nil
        worldSpeed(1, 1)
    end

    local sky, skyProperty
    function modules.clock.run()
        if not valid(sky) then
            if api.frame() % 60 ~= 0 then return end
            sky = FindFirstOf("Ultra_Dynamic_Sky_C")
            if not valid(sky) then return end
            for name in pairs(api.propertiesOf(sky)) do
                if name:lower() == "time of day" then skyProperty = name end
            end
            if not skyProperty then error("the sky has no time of day") end
        end
        sky[skyProperty] = modules.clock.get.hour.value * 100
    end

    function api.propMaterial()
        for _, crate in ipairs(crates) do
            if valid(crate.actor) and valid(crate.actor.StaticMesh) then
                local material = crate.actor.StaticMesh:GetMaterial(0)
                if valid(material) then return material end
            end
        end
    end
    function api.nearestCrate() return modules.loot.on and near[1] or nil end
    api.rainbow = rainbow

    return function()
        -- A new world means none of these objects exist anymore.
        raw, crates, near, nextScan, steps, frozen, resized = nil, {}, {}, 0, {}, {}, {}
        disguise, hidden, ownMesh, tried, mySize, normalJump, sky, lastSpeed, lastScale, passing = nil, nil, nil, nil, nil, nil, nil, nil, nil, false
    end
end
