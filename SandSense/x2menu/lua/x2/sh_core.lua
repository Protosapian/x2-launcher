-- Anything arriving over the network goes through here, so a bad value can't reach the game.
function X2.Clean(m, cfg)
	local out = {}
	cfg = istable(cfg) and cfg or {}
	for _, s in ipairs(m.settings) do
		local v = cfg[s.id]
		if s.type == "num" then
			v = tonumber(v) or s.def
			if v ~= v then v = s.def end
			out[s.id] = math.Clamp(v, s.min, s.max)
		elseif s.type == "bool" then
			out[s.id] = v == nil and s.def or tobool(v)
		else
			out[s.id] = table.HasValue(s.type == "color" and X2.ColorNames or s.options, v) and v or s.def
		end
	end
	return out
end

-- Returns the settings when the module is on for this player, or nil.
function X2.On(ply, id)
	if CLIENT then
		local m = X2.ById[id]
		return X2.Allowed and ply == LocalPlayer() and m.on and m.cfg or nil
	end
	local state = ply.X2State and ply.X2State[id]
	return state and state.on and state.cfg or nil
end

local IGNORED = { npc_bullseye = true, npc_enemyfinder = true, npc_furniture = true, npc_vehicledriver = true, npc_heli_avoidsphere = true, npc_heli_avoidbox = true,
	npc_heli_nobomb = true, npc_maker = true, npc_template_maker = true, npc_antlion_template_maker = true, npc_grenade_frag = true, npc_bullseye_strider_focus = true }

local cached, cachedAt = {}, -1
function X2.NPCs()
	if cachedAt == engine.TickCount() then return cached end
	cachedAt = engine.TickCount()
	cached = {}
	for _, ent in ipairs(ents.GetAll()) do
		if (ent:IsNPC() or ent:IsNextBot()) and not IGNORED[ent:GetClass()] and not ent:IsDormant() and (CLIENT or ent:Health() > 0) then
			cached[#cached + 1] = ent
		end
	end
	return cached
end

function X2.IsFriend(ent)
	return IsFriendEntityName(ent:GetClass()) or ent:GetNWBool("x2friend")
end

function X2.AimPos(ent, part)
	if part == "Head" then
		for i = 0, (ent:GetHitBoxCount(0) or 0) - 1 do
			if ent:GetHitBoxHitGroup(i, 0) == HITGROUP_HEAD then
				local pos, ang = ent:GetBonePosition(ent:GetHitBoxBone(i, 0))
				local mins, maxs = ent:GetHitBoxBounds(i, 0)
				if pos and mins then return LocalToWorld((mins + maxs) / 2, angle_zero, pos, ang) end
			end
		end
		local bone = ent:LookupBone("ValveBiped.Bip01_Head1")
		local pos = bone and ent:GetBonePosition(bone)
		if pos and pos ~= ent:GetPos() then return pos end
	end
	return ent:WorldSpaceCenter()
end

function X2.CanSee(ply, ent, pos)
	return not util.TraceLine({ start = ply:EyePos(), endpos = pos, filter = { ply, ent, ply:GetActiveWeapon() }, mask = MASK_SHOT }).Hit
end

function X2.FindTarget(ply, fov, part, walls)
	local eye, forward = ply:EyePos(), ply:EyeAngles():Forward()
	local best, bestPos, bestAngle = nil, nil, fov
	for _, ent in ipairs(X2.NPCs()) do
		if not X2.IsFriend(ent) then
			local pos = X2.AimPos(ent, part)
			local angle = math.deg(math.acos(math.Clamp(forward:Dot((pos - eye):GetNormalized()), -1, 1)))
			if angle < bestAngle and (walls or X2.CanSee(ply, ent, pos)) then
				best, bestPos, bestAngle = ent, pos, angle
			end
		end
	end
	return best, bestPos
end

hook.Add("Move", "x2", function(ply, mv)
	local speed = X2.On(ply, "speed")
	if speed and ply:GetMoveType() == MOVETYPE_WALK then
		local max = mv:GetMaxClientSpeed() * speed.mult
		mv:SetMaxClientSpeed(max)
		mv:SetMaxSpeed(max)
		mv:SetForwardSpeed(mv:GetForwardSpeed() * speed.mult)
		mv:SetSideSpeed(mv:GetSideSpeed() * speed.mult)
	end

	local jet = X2.On(ply, "jetpack")
	if jet and mv:KeyDown(IN_JUMP) and ply:GetMoveType() == MOVETYPE_WALK and not ply:OnGround() then
		local vel = mv:GetVelocity()
		vel.z = math.min(vel.z + jet.power * FrameTime(), jet.power * 0.6)
		mv:SetVelocity(vel)
	end

	local air = X2.On(ply, "airjump")
	if air and not jet and mv:KeyPressed(IN_JUMP) and not ply:OnGround() and ply:GetMoveType() == MOVETYPE_WALK then
		local vel = mv:GetVelocity()
		vel.z = air.power
		mv:SetVelocity(vel)
	end
end)

hook.Add("StartCommand", "x2", function(ply, cmd)
	local rapid = X2.On(ply, "rapid")
	if not rapid then return end
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) then return end
	local soonest = CurTime() + 1 / rapid.rate
	if wep:GetNextPrimaryFire() > soonest then wep:SetNextPrimaryFire(soonest) end
end)

local PLAYER = FindMetaTable("Player")
X2.RealSetEyeAngles = X2.RealSetEyeAngles or PLAYER.SetEyeAngles
X2.RealViewPunch = X2.RealViewPunch or PLAYER.ViewPunch

-- Most modded guns kick by calling these while you hold the trigger.
function PLAYER:SetEyeAngles(ang)
	if self:KeyDown(IN_ATTACK) and X2.On(self, "norecoil") then return end
	return X2.RealSetEyeAngles(self, ang)
end

function PLAYER:ViewPunch(ang)
	if X2.On(self, "norecoil") then return end
	return X2.RealViewPunch(self, ang)
end

X2.DefaultHull = { Vector(-16, -16, 0), Vector(16, 16, 72), Vector(16, 16, 36) }
function X2.SetSize(ply, scale)
	if scale == 1 then
		ply:ResetHull()
	else
		ply:SetHull(X2.DefaultHull[1] * scale, X2.DefaultHull[2] * scale)
		ply:SetHullDuck(X2.DefaultHull[1] * scale, X2.DefaultHull[3] * scale)
	end
end
