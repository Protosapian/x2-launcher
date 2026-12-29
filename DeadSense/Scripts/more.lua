return function(api)
    local modules, input, valid, project = api.modules, api.input, api.valid, api.Maths.project
    local OFF_LIMIT = 12

    local function pick(choice, shift)
        if choice == 7 then return api.rainbow(api.now() / 3 + (shift or 0)) end
        return table.unpack(api.COLORS[choice])
    end
    local function near(range, limit, action)
        local count = 0
        for _, enemy in ipairs(api.enemies()) do
            if enemy.distance > range or count >= limit then break end
            if valid(enemy.actor) and valid(enemy.mesh) then
                count = count + 1
                action(enemy, count)
            end
        end
    end
    local function push(enemy, from, power, lift)
        local dx, dy = enemy.x - from.X, enemy.y - from.Y
        local length = math.max(1, math.sqrt(dx * dx + dy * dy))
        enemy.actor:LaunchCharacter({ X = dx / length * power, Y = dy / length * power, Z = lift }, true, true)
    end
    local function mark(x, y, z, text, r, g, b)
        local camera = api.camera()
        local sx, sy = project(camera, x, y, z)
        if sx and sx > 0 and sx < camera.width and sy > 0 and sy < camera.height then
            api.rect():color(r, g, b, 1):place(sx - 2, sy - 2, 4, 4)
            api.label():size(9):text(text):color(r, g, b, 1):place(sx, sy + 4)
        end
    end

    -- COMBAT ----------------------------------------------------------------

    -- Extra hits call the gun's damage event again, which would count as another hit without this.
    local hits, busy, bolts = {}, false, {}
    function api.onHit(gun, actor, head, point)
        if busy or not (modules.chain.on or modules.boost.on or modules.steal.on) then return end
        if #hits < 10 then hits[#hits + 1] = { gun = gun, actor = actor, head = head, point = point } end
    end
    function api.afterHits()
        if #hits == 0 then return end
        local list = hits
        hits, busy, api.extra = {}, true, true
        local ok, problem = pcall(function()
            for _, hit in ipairs(list) do
                if modules.steal.on then
                    local body = api.pawn().MedicalComponent
                    body.Health = math.min(body.MaxHealth, body.Health + modules.steal.get.amount.value)
                end
                if valid(hit.gun) and valid(hit.actor) then
                    if modules.boost.on then
                        for _ = 2, modules.boost.get.times.value do
                            if valid(hit.actor) then hit.gun:SERVER_DamageEvent(hit.head, hit.actor, hit.point) end
                        end
                    end
                    if modules.chain.on then
                        local settings, victim, jumps, last = modules.chain.get, hit.actor:GetAddress(), 0, hit.point
                        for _, enemy in ipairs(api.enemies()) do
                            if jumps >= settings.count.value then break end
                            local dx, dy, dz = enemy.x - hit.point.X, enemy.y - hit.point.Y, enemy.z - hit.point.Z
                            if enemy.address ~= victim and dx * dx + dy * dy + dz * dz < (settings.range.value * 100) ^ 2 and valid(enemy.actor) and valid(enemy.mesh) then
                                jumps = jumps + 1
                                local spot = { X = enemy.x, Y = enemy.y, Z = enemy.z + 30 }
                                hit.gun:SERVER_DamageEvent(false, enemy.actor, spot)
                                bolts[#bolts + 1] = { a = last, b = spot, time = api.now() }
                                last = spot
                            end
                        end
                    end
                end
            end
        end)
        busy, api.extra = false, false
        if not ok then error(problem) end
    end
    function modules.chain.run()
        local camera, now = api.camera(), api.now()
        while #bolts > 20 do table.remove(bolts, 1) end
        for i = #bolts, 1, -1 do
            local bolt = bolts[i]
            local age = (now - bolt.time) / 0.35
            local x1, y1 = project(camera, bolt.a.X, bolt.a.Y, bolt.a.Z)
            local x2, y2 = project(camera, bolt.b.X, bolt.b.Y, bolt.b.Z)
            if age >= 1 then
                table.remove(bolts, i)
            elseif x1 and x2 then
                local px, py = x1, y1
                for step = 1, 5 do
                    local shake = step < 5 and 10 or 0
                    local x = x1 + (x2 - x1) * step / 5 + math.random(-shake, shake)
                    local y = y1 + (y2 - y1) * step / 5 + math.random(-shake, shake)
                    api.stroke():color(0.55, 0.8, 1, 1 - age):line(px, py, x, y, 2)
                    px, py = x, y
                end
            end
        end
    end

    function modules.heal.run()
        if api.frame() % 10 ~= 0 then return end
        local body = api.pawn().MedicalComponent
        local full = body.MaxHealth
        if body.Health < full and body.Health > 0 then body.Health = math.min(full, body.Health + modules.heal.get.rate.value / 6) end
        if modules.heal.get.cure.value then
            for _, name in ipairs({ "Bleed?", "HeavyBleed?", "BrokenBone?", "RadiationSickness?", "Infection?" }) do
                if body[name] then body[name] = false end
            end
            if body.InfectionAmount > 0 then body.InfectionAmount = 0 end
        end
    end

    local quick = false
    function modules.hands.run()
        local pawn = api.pawn()
        local wants = pawn["Reloading?"] or pawn["CurrentlyChangingWeapon?"]
        if wants ~= quick then
            quick = wants
            pawn.Mesh.GlobalAnimRateScale = wants and modules.hands.get.speed.value or 1
        end
    end
    function modules.hands.stop()
        quick = false
        api.pawn().Mesh.GlobalAnimRateScale = 1
    end

    local nextPush = 0
    function modules.field.run()
        local settings, here = modules.field.get, api.pawn():K2_GetActorLocation()
        api.ring(here.X, here.Y, here.Z - 80, settings.range.value * 100, 28, 1.5, 7, 0.5)
        if api.now() < nextPush then return end
        nextPush = api.now() + 0.25
        near(settings.range.value, OFF_LIMIT, function(enemy) push(enemy, here, settings.power.value, 200) end)
    end

    local airSince
    function modules.slam.run()
        local pawn, now = api.pawn(), api.now()
        local up = pawn.CharacterMovement.MovementMode == 3
        if up then
            airSince = airSince or now
        elseif airSince then
            local long = now - airSince > 0.35
            airSince = nil
            if long then
                local here, gun = pawn:K2_GetActorLocation(), api.gun()
                api.addRing(here.X, here.Y, here.Z - 85, modules.slam.get.range.value * 100)
                api.extra = true
                near(modules.slam.get.range.value, 20, function(enemy)
                    if gun and modules.slam.get.hurt.value then gun:SERVER_DamageEvent(false, enemy.actor, { X = enemy.x, Y = enemy.y, Z = enemy.z }) end
                    if valid(enemy.actor) then push(enemy, here, 900, 700) end
                end)
                api.extra = false
            end
        end
    end
    function modules.yeet.run()
        modules.yeet.on = false
        local camera, here = api.camera(), api.pawn():K2_GetActorLocation()
        near(modules.yeet.get.range.value, 30, function(enemy)
            local dx, dy = enemy.x - here.X, enemy.y - here.Y
            if dx * camera.fx + dy * camera.fy > 0 then push(enemy, here, modules.yeet.get.power.value, modules.yeet.get.power.value * 0.6) end
        end)
    end

    -- ENEMIES ---------------------------------------------------------------

    local lifted = {}
    function modules.float.run()
        if api.frame() % 15 ~= 0 then return end
        near(80, 30, function(enemy)
            if lifted[enemy.address] then return end
            lifted[enemy.address] = enemy
            enemy.actor.CharacterMovement.GravityScale = modules.float.get.gravity.value / 100
            enemy.actor:LaunchCharacter({ X = 0, Y = 0, Z = 250 }, false, true)
        end)
    end
    function modules.float.stop()
        for _, enemy in pairs(lifted) do
            if valid(enemy.actor) then enemy.actor.CharacterMovement.GravityScale = 1 end
        end
        lifted = {}
    end

    local dancers = {}
    function modules.rave.run()
        near(40, 12, function(enemy, i)
            dancers[enemy.address] = dancers[enemy.address] or { enemy = enemy, yaw = enemy.mesh.RelativeRotation.Yaw }
            enemy.mesh:K2_SetRelativeRotation({ Pitch = 0, Yaw = dancers[enemy.address].yaw + api.now() * 400 + i * 40, Roll = 0 }, false, {}, true)
        end)
    end
    function modules.rave.stop()
        for _, dancer in pairs(dancers) do
            if valid(dancer.enemy.actor) and valid(dancer.enemy.mesh) then
                dancer.enemy.mesh:K2_SetRelativeRotation({ Pitch = 0, Yaw = dancer.yaw, Roll = 0 }, false, {}, true)
            end
        end
        dancers = {}
    end

    local nextHop = 0
    function modules.hopping.run()
        if api.now() < nextHop then return end
        nextHop = api.now() + 1
        near(60, 25, function(enemy)
            if enemy.actor.CharacterMovement.MovementMode == 1 then enemy.actor:LaunchCharacter({ X = 0, Y = 0, Z = modules.hopping.get.height.value }, false, true) end
        end)
    end

    local warTurn, nextWar = 0, 0
    function modules.war.run()
        local enemies = api.enemies()
        if #enemies < 2 or api.now() < nextWar then return end
        nextWar = api.now() + 0.2
        warTurn = warTurn % #enemies + 1
        local fighter, best, bestAway = enemies[warTurn], nil, nil
        if not fighter.has.SD_AIComponent or fighter.distance > 80 or not valid(fighter.actor) then return end
        for _, other in ipairs(enemies) do
            local away = (other.x - fighter.x) ^ 2 + (other.y - fighter.y) ^ 2
            if other ~= fighter and (not bestAway or away < bestAway) and valid(other.actor) then best, bestAway = other, away end
        end
        if best then fighter.actor.SD_AIComponent:SetBB_ForceAttack(best.actor) end
    end

    -- VISUALS ---------------------------------------------------------------

    function modules.target.run()
        local found = api.closest(modules.target.get.fov.value, 1, false)
        if not found then return end
        local camera, p = api.camera(), found.point
        local x, y = project(camera, p[1], p[2], p[3] + 8)
        if not x then return end
        local size, turn = 14 + math.sin(api.now() * 5) * 3, api.now() * 2
        local r, g, b = pick(modules.target.get.color.value)
        for i = 0, 3 do
            local a, c = turn + i * math.pi / 2, turn + i * math.pi / 2 + 0.9
            api.stroke():color(r, g, b, 1):line(x + math.cos(a) * size, y + math.sin(a) * size, x + math.cos(c) * size, y + math.sin(c) * size, 2)
        end
        local enemy = found.enemy
        local text = enemy.name .. (enemy.health and "  " .. math.floor(enemy.health) .. "/" .. math.floor(enemy.full) or "")
        api.big():text(text):color(1, 1, 1, 1):place(camera.width / 2, camera.height * 0.08)
        if enemy.health then
            local w = 220
            api.rect():color(0, 0, 0, 0.6):place(camera.width / 2 - w / 2, camera.height * 0.08 + 24, w, 8)
            api.rect():color(r, g, b, 1):place(camera.width / 2 - w / 2 + 1, camera.height * 0.08 + 25, math.max(1, (w - 2) * math.min(1, enemy.health / enemy.full)), 6)
        end
    end

    local finds = { items = {}, traps = {} }
    local nextFind = { items = 0, traps = 0 }
    local BASES = { items = { "BP_SkeletalMeshPickup_C", "BP_StaticMeshPickup_C" }, traps = { "BP_Landmine_C" } }
    local function look(what, wait)
        if api.now() < nextFind[what] then return finds[what] end
        nextFind[what] = api.now() + wait
        local list, here = {}, api.pawn():K2_GetActorLocation()
        for _, base in ipairs(BASES[what]) do
            for i, actor in pairs(FindAllOf(base) or {}) do
                if i > 400 then break end
                if valid(actor) then
                    local p = actor:K2_GetActorLocation()
                    local away = math.sqrt((p.X - here.X) ^ 2 + (p.Y - here.Y) ^ 2 + (p.Z - here.Z) ^ 2) / 100
                    if away < 300 and (what ~= "items" or away > 2.5) then
                        local name = actor:GetClass():GetFName():ToString():gsub("_C$", ""):gsub("^BP_", ""):gsub("Pickup", ""):gsub("_", " "):gsub("(%l)(%u)", "%1 %2")
                        list[#list + 1] = { x = p.X, y = p.Y, z = p.Z, away = away, name = name }
                    end
                end
            end
        end
        table.sort(list, function(a, b) return a.away < b.away end)
        finds[what] = list
        return list
    end
    local function showFinds(what, wait, range, r, g, b)
        local camera, shown = api.camera(), 0
        for _, thing in ipairs(look(what, wait)) do
            local away = math.sqrt((thing.x - camera.x) ^ 2 + (thing.y - camera.y) ^ 2 + (thing.z - camera.z) ^ 2) / 100
            if away <= range and shown < 15 then
                shown = shown + 1
                mark(thing.x, thing.y, thing.z + 10, thing.name .. " " .. math.floor(away) .. "m", r, g, b)
            end
        end
    end
    function modules.items.run() showFinds("items", 3, modules.items.get.range.value, 0.5, 0.9, 1) end
    function modules.traps.run() showFinds("traps", 10, modules.traps.get.range.value, 1, 0.3, 0.3) end
    function modules.cars.run()
        local camera = api.camera()
        for _, car in ipairs(api.vehicles()) do
            if valid(car) then
                local p = car:K2_GetActorLocation()
                local away = math.sqrt((p.X - camera.x) ^ 2 + (p.Y - camera.y) ^ 2 + (p.Z - camera.z) ^ 2) / 100
                if away > 6 and away <= modules.cars.get.range.value then
                    local name = car:GetClass():GetFName():ToString():gsub("_C$", ""):gsub("^Vehicle_", ""):gsub("(%l)(%u)", "%1 %2")
                    mark(p.X, p.Y, p.Z + 100, name .. " " .. math.floor(away) .. "m", 0.75, 0.6, 1)
                end
            end
        end
    end

    local bursts, counted = {}, 0
    function modules.burst.run()
        local corpses, camera, now = api.corpses(), api.camera(), api.now()
        for i = #corpses, math.max(1, #corpses - 4), -1 do
            local corpse = corpses[i]
            if not corpse.burst and now - corpse.diedAt < 1 and corpse.x then
                corpse.burst = true
                bursts[#bursts + 1] = { x = corpse.x, y = corpse.y, z = corpse.z, time = now }
                counted = counted + 1
            end
        end
        while #bursts > 8 do table.remove(bursts, 1) end
        for i = #bursts, 1, -1 do
            local burst = bursts[i]
            local age = (now - burst.time) / 0.7
            if age >= 1 then
                table.remove(bursts, i)
            else
                local x, y = project(camera, burst.x, burst.y, burst.z + 20)
                if x then
                    local depth = math.max(200, math.abs((burst.x - camera.x) * camera.fx + (burst.y - camera.y) * camera.fy))
                    local scale = math.min(1.5, 900 / depth)
                    for ray = 0, 11 do
                        local angle = ray / 12 * 2 * math.pi + burst.x
                        local from, to = 120 * age * scale, (30 + 130 * age) * scale
                        local r, g, b = pick(modules.burst.get.color.value, ray / 12)
                        api.stroke():color(r, g, b, 1 - age):line(x + math.cos(angle) * from, y + math.sin(angle) * from, x + math.cos(angle) * to, y + math.sin(angle) * to, 3)
                    end
                end
            end
        end
    end

    -- YOU -------------------------------------------------------------------

    function modules.wings.run()
        local pawn, camera = api.pawn(), api.camera()
        if pawn["PlayerInFirstPerson?"] or pawn["InVehicle?"] then return end
        local settings = modules.wings.get
        local back = pawn.Mesh:GetSocketLocation(api.name("spine_03"))
        local yaw = math.rad(pawn:K2_GetActorRotation().Yaw)
        local fx, fy, rx, ry = math.cos(yaw), math.sin(yaw), -math.sin(yaw), math.cos(yaw)
        local flap = math.sin(api.now() * settings.speed.value) * 0.35
        local size = settings.size.value / 100
        for side = -1, 1, 2 do
            local bx, by, bz = back.X - fx * 12, back.Y - fy * 12, back.Z
            local lastX, lastY
            for feather = 0, 6 do
                local angle = 1.0 - feather * 0.28 + flap
                local length = (95 - feather * 9) * size
                local out, up = math.cos(angle) * length, math.sin(angle) * length
                local tx, ty, tz = bx + rx * side * out - fx * 18 * size, by + ry * side * out - fy * 18 * size, bz + up
                local x1, y1 = project(camera, bx, by, bz)
                local x2, y2 = project(camera, tx, ty, tz)
                if x1 and x2 then
                    local r, g, b = pick(settings.color.value, feather / 10)
                    api.stroke():color(r, g, b, 0.85):line(x1, y1, x2, y2, 3)
                    if lastX then api.stroke():color(r, g, b, 0.85):line(lastX, lastY, x2, y2, 2) end
                    lastX, lastY = x2, y2
                end
            end
        end
    end

    function modules.orbit.run()
        local settings, camera = modules.orbit.get, api.camera()
        local here = api.pawn():K2_GetActorLocation()
        local count = settings.count.value
        for i = 1, count do
            local angle = api.now() * settings.speed.value + i / count * 2 * math.pi
            local x = here.X + math.cos(angle) * 85
            local y = here.Y + math.sin(angle) * 85
            local z = here.Z + math.sin(angle * 2 + i) * 35
            local sx, sy = project(camera, x, y, z)
            if sx then
                local depth = (x - camera.x) * camera.fx + (y - camera.y) * camera.fy + (z - camera.z) * camera.fz
                local size = math.max(4, math.min(60, 12 * camera.scale / depth))
                local r, g, b = pick(settings.color.value, i / count)
                api.overDot():color(r, g, b, 0.9):place(sx - size / 2, sy - size / 2, size, size)
            end
        end
    end

    local GHOST = { "Head", "neck_01", "Pelvis", "hand_l", "lowerarm_l", "hand_r", "lowerarm_r", "calf_l", "Foot_L", "calf_r", "Foot_R" }
    local GHOST_LINES = { { 1, 2 }, { 2, 3 }, { 2, 5 }, { 5, 4 }, { 2, 7 }, { 7, 6 }, { 3, 8 }, { 8, 9 }, { 3, 10 }, { 10, 11 } }
    local ghosts, nextGhost = {}, 0
    function modules.after.run()
        local pawn, camera, now = api.pawn(), api.camera(), api.now()
        if pawn["PlayerInFirstPerson?"] then return end
        if now > nextGhost then
            nextGhost = now + 0.12
            local shape = { time = now }
            for i, name in ipairs(GHOST) do
                local p = pawn.Mesh:GetSocketLocation(api.name(name))
                shape[i] = { p.X, p.Y, p.Z }
            end
            local last = ghosts[#ghosts]
            if not last or (last[3][1] - shape[3][1]) ^ 2 + (last[3][2] - shape[3][2]) ^ 2 > 400 then ghosts[#ghosts + 1] = shape end
        end
        while ghosts[1] and (now - ghosts[1].time > 0.8 or #ghosts > 7) do table.remove(ghosts, 1) end
        for i, shape in ipairs(ghosts) do
            local r, g, b = pick(modules.after.get.color.value, i / 8)
            local fade = 1 - (now - shape.time) / 0.8
            local points = {}
            for j, p in ipairs(shape) do
                local x, y = project(camera, p[1], p[2], p[3])
                points[j] = x and { x, y }
            end
            for _, line in ipairs(GHOST_LINES) do
                local a, c = points[line[1]], points[line[2]]
                if a and c then api.stroke():color(r, g, b, fade * 0.7):line(a[1], a[2], c[1], c[2], 4) end
            end
        end
    end

    -- MOVEMENT --------------------------------------------------------------

    function modules.airjump.run()
        local pawn = api.pawn()
        if api.menuOpen() or modules.fly.on or pawn.CharacterMovement.MovementMode ~= 3 or not input.pressed("SpaceBar") then return end
        pawn:LaunchCharacter({ X = 0, Y = 0, Z = modules.airjump.get.power.value }, false, true)
    end
    function modules.gravity.run() api.pawn().CharacterMovement.GravityScale = modules.gravity.get.value.value / 100 end
    function modules.gravity.stop() api.pawn().CharacterMovement.GravityScale = 1 end

    function modules.climb.run()
        local pawn = api.pawn()
        if api.menuOpen() or modules.fly.on or not input.down("W") or not input.down("SpaceBar") then return end
        local velocity = pawn.CharacterMovement.Velocity
        if velocity.X ^ 2 + velocity.Y ^ 2 < 120 ^ 2 then
            local camera = api.camera()
            pawn:LaunchCharacter({ X = camera.fx * 150, Y = camera.fy * 150, Z = modules.climb.get.speed.value }, true, true)
        end
    end
    function modules.dash.run()
        modules.dash.on = false
        local camera, power = api.camera(), modules.dash.get.power.value
        local length = math.max(0.01, math.sqrt(camera.fx ^ 2 + camera.fy ^ 2))
        api.pawn():LaunchCharacter({ X = camera.fx / length * power, Y = camera.fy / length * power, Z = 180 }, true, true)
    end

    local normalStep, normalAngle
    function modules.step.run()
        local movement = api.pawn().CharacterMovement
        normalStep = normalStep or movement.MaxStepHeight
        normalAngle = normalAngle or movement.WalkableFloorAngle
        movement.MaxStepHeight = modules.step.get.height.value
        movement:SetWalkableFloorAngle(85)
    end
    function modules.step.stop()
        local movement = api.pawn().CharacterMovement
        if normalStep then
            movement.MaxStepHeight = normalStep
            movement:SetWalkableFloorAngle(normalAngle)
        end
        normalStep, normalAngle = nil, nil
    end

    function modules.carfly.run()
        if not api.pawn()["InVehicle?"] or api.menuOpen() then return end
        local car = api.controller().Pawn
        if not valid(car) or car:GetAddress() == api.pawn():GetAddress() then return end
        local camera, speed = api.camera(), modules.carfly.get.speed.value
        local ahead = (input.down("W") and 1 or 0) - (input.down("S") and 1 or 0)
        local up = (input.down("SpaceBar") and 1 or 0) - (input.down("LeftControl") and 1 or 0)
        car.Mesh:SetPhysicsLinearVelocity({ X = camera.fx * ahead * speed, Y = camera.fy * ahead * speed, Z = (camera.fz * ahead + up) * speed + 16 }, false, api.name("None"))
        car:K2_SetActorRotation({ Pitch = camera.pitch, Yaw = camera.yaw, Roll = 0 }, true)
    end

    -- HUD -------------------------------------------------------------------

    function modules.info.run()
        local settings, camera = modules.info.get, api.camera()
        local lines = {}
        local pawn = api.pawn()
        if settings.speed.value then
            local v = pawn.CharacterMovement.Velocity
            lines[#lines + 1] = "Speed  " .. math.floor(math.sqrt(v.X ^ 2 + v.Y ^ 2))
        end
        if settings.coords.value then
            local p = pawn:K2_GetActorLocation()
            lines[#lines + 1] = ("XYZ  %d  %d  %d"):format(math.floor(p.X / 100), math.floor(p.Y / 100), math.floor(p.Z / 100))
        end
        if settings.around.value then
            local close = 0
            for _, enemy in ipairs(api.enemies()) do if enemy.distance < 50 then close = close + 1 end end
            lines[#lines + 1] = "Enemies within 50m  " .. close
        end
        if settings.kills.value then
            local stats = api.controller()
            lines[#lines + 1] = ("Kills  %d zombies  %d humans  %d animals"):format(stats.ZombieKills + stats.BossZombieKills, stats.HumanKills, stats.AnimalKills)
        end
        if settings.clock.value then lines[#lines + 1] = os.date("%H:%M") end
        for i, line in ipairs(lines) do api.note():text(line):color(1, 1, 1, 0.95):place(16, camera.height - 20 - (#lines - i + 1) * 16) end
    end

    local KEYS = { { "W", 1, 0, "W" }, { "A", 0, 1, "A" }, { "S", 1, 1, "S" }, { "D", 2, 1, "D" } }
    function modules.keys.run()
        local camera, r, g, b = api.camera(), pick(modules.keys.get.color.value)
        local left, top, size = camera.width - 130, camera.height - 170, 34
        local function cap(x, y, w, text, down)
            if down then
                api.rect():color(r, g, b, 0.85):place(x, y, w, size)
            else
                api.rect():color(0, 0, 0, 0.5):place(x, y, w, size)
            end
            api.big():text(text):color(down and 0 or 1, down and 0 or 1, down and 0 or 1, 1):place(x + w / 2, y + 6)
        end
        for _, info in ipairs(KEYS) do cap(left + info[2] * 38, top + info[3] * 38, size, info[4], input.down(info[1])) end
        cap(left, top + 76, 110, "SPACE", input.down("SpaceBar"))
    end

    function modules.panic.run()
        for _, module in ipairs(modules) do
            if module.id ~= "menu" and module.id ~= "hud" and module.id ~= "targets" and module.id ~= "horde" and module.id ~= "fps" then module.on = false end
        end
    end

    return function()
        hits, bolts, quick, airSince, lifted, dancers, bursts, ghosts, normalStep, normalAngle = {}, {}, false, nil, {}, {}, {}, {}, nil, nil
        finds, nextFind = { items = {}, traps = {} }, { items = 0, traps = 0 }
    end
end
