local lastSeen, seenAt = nil, 0

hook.Add("CreateMove", "x2", function(cmd)
	local ply = LocalPlayer()
	if not X2.Allowed or not IsValid(ply) or not ply:Alive() then return end

	local bot = X2.On(ply, "aimbot")
	if bot and not vgui.CursorVisible() then
		local active = bot.hold == "Always" or bot.hold == "Shooting" and cmd:KeyDown(IN_ATTACK) or bot.hold == "Holding right click" and input.IsMouseDown(MOUSE_RIGHT)
		if active then
			local _, pos = X2.FindTarget(ply, bot.fov, bot.part, not bot.visible)
			if pos then
				local goal = (pos - ply:EyePos()):Angle()
				local now = cmd:GetViewAngles()
				local share = bot.smooth == 0 and 1 or math.min(1, FrameTime() * 40 / bot.smooth)
				local ang = LerpAngle(share, now, goal)
				ang:Normalize()
				ang.r = 0
				cmd:SetViewAngles(ang)
			end
		end
	end

	local trigger = X2.On(ply, "trigger")
	if trigger and not vgui.CursorVisible() then
		local ent = ply:GetEyeTrace().Entity
		if IsValid(ent) and (ent:IsNPC() or ent:IsNextBot()) and not X2.IsFriend(ent) then
			if lastSeen ~= ent then lastSeen, seenAt = ent, RealTime() end
			-- Letting go every other tick makes semi auto guns keep shooting.
			if RealTime() - seenAt >= trigger.delay / 1000 and engine.TickCount() % 2 == 0 then cmd:AddKey(IN_ATTACK) end
		else
			lastSeen = nil
		end
	end

	local rapid = X2.On(ply, "rapid")
	if rapid and rapid.auto and cmd:KeyDown(IN_ATTACK) and engine.TickCount() % 2 == 0 then
		local wep = ply:GetActiveWeapon()
		if IsValid(wep) and wep:GetClass() ~= "weapon_physgun" and wep:GetClass() ~= "gmod_tool" and wep:GetMaxClip1() > 0 then cmd:RemoveKey(IN_ATTACK) end
	end

	local hop = X2.On(ply, "bhop")
	if hop and cmd:KeyDown(IN_JUMP) and ply:GetMoveType() == MOVETYPE_WALK and ply:WaterLevel() < 2 and not ply:InVehicle()
		and not X2.On(ply, "jetpack") and not X2.On(ply, "airjump") and not ply:OnGround() then
		cmd:RemoveKey(IN_JUMP)
		if hop.strafe and cmd:GetMouseX() ~= 0 then cmd:SetSideMove(cmd:GetMouseX() > 0 and 10000 or -10000) end
	end
end)
