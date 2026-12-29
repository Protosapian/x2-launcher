return function(api)
    local modules, valid = api.modules, api.valid
    local simple, turn, cleared = {}, 1, 0

    -- Far zombies move their bones less often and drop their shadow. Close ones stay normal.
    local function simplify(enemy, far)
        local level = enemy.distance > far * 2.5 and 2 or enemy.distance > far and 1 or 0
        if simple[enemy.address] and simple[enemy.address].level == level then return end
        local first = not simple[enemy.address]
        simple[enemy.address] = { enemy = enemy, level = level }
        local mesh = enemy.mesh
        if first then
            mesh:SetCastShadow(false)
            mesh.bEnableUpdateRateOptimizations = true
            mesh.VisibilityBasedAnimTickOption = 3
        end
        mesh:SetComponentTickInterval(({ [0] = 0, 0.05, 0.15 })[level])
        mesh:SetForcedLOD(({ [0] = 0, 3, 5 })[level])
        enemy.actor.CharacterMovement:SetComponentTickInterval(({ [0] = 0, 0.03, 0.1 })[level])
    end

    function modules.horde.run()
        local settings, now = modules.horde.get, api.now()
        local enemies = api.enemies()
        if settings.simple.value then
            for _ = 1, math.min(#enemies, 4) do
                turn = turn % #enemies + 1
                local enemy = enemies[turn]
                if valid(enemy.actor) and valid(enemy.mesh) then simplify(enemy, settings.far.value) end
            end
        end
        if api.frame() % 6 ~= 0 or not settings.bodies.value then return end
        local corpses = api.corpses()
        for i, corpse in ipairs(corpses) do
            if now - corpse.diedAt > settings.after.value then
                if valid(corpse.actor) and corpse.kind == "zombie" then
                    corpse.actor:K2_DestroyActor()
                    cleared = cleared + 1
                end
                table.remove(corpses, i)
                break
            end
        end
    end
    function modules.horde.stop()
        for _, entry in pairs(simple) do
            local enemy = entry.enemy
            if valid(enemy.actor) and valid(enemy.mesh) then
                enemy.mesh:SetCastShadow(true)
                enemy.mesh:SetComponentTickInterval(0)
                enemy.mesh:SetForcedLOD(0)
                enemy.actor.CharacterMovement:SetComponentTickInterval(0)
            end
        end
        simple = {}
    end

    -- NO FALL ---------------------------------------------------------------

    local falling, landedAt, playing, described = false, -10, nil, false
    function modules.nofall.run()
        local pawn, now = api.pawn(), api.now()
        local movement = pawn.CharacterMovement
        local mode = movement.MovementMode
        local health = pawn.MedicalComponent
        if mode == 3 then
            if not falling then
                falling = true
                health["CanTakeDamage?"] = false
            end
            local montage = pawn:GetCurrentMontage()
            playing = valid(montage) and montage:GetAddress() or nil
            return
        end
        if falling then
            falling, landedAt = false, now
            described = false
        end
        local since = now - landedAt
        if since > 3 then return end
        if since > 0.4 and not modules.god.on and not health["CanTakeDamage?"] then health["CanTakeDamage?"] = true end
        local montage = pawn:GetCurrentMontage()
        if valid(montage) and montage:GetAddress() ~= playing and since < 0.6 then
            if not described then
                described = true
                api.log("landing montage " .. montage:GetFName():ToString() .. ", movement mode " .. tostring(mode))
            end
            pawn:StopAnimMontage(montage)
        end
        if mode == 0 then
            if not described then
                described = true
                api.log("landing turned movement off")
            end
            movement:SetMovementMode(1, 0)
        end
        if since < 2.5 then api.controller():ResetIgnoreMoveInput() end
    end
    function modules.nofall.stop()
        if not modules.god.on then api.pawn().MedicalComponent["CanTakeDamage?"] = true end
    end

    return function() simple, turn, falling, landedAt = {}, 1, false, -10 end
end
