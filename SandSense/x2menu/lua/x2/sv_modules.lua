local S = X2.Server

local function aim(ply)
	return util.TraceLine({ start = ply:EyePos(), endpos = ply:EyePos() + ply:EyeAngles():Forward() * 32768, filter = ply, mask = MASK_SHOT })
end

local function boom(pos, size)
	local e = EffectData()
	e:SetOrigin(pos)
	e:SetMagnitude(size)
	e:SetScale(1)
	util.Effect("Explosion", e, true, true)
end

local function blast(ply, pos, radius, damage)
	ply.X2NoBlast = true
	util.BlastDamage(ply, ply, pos, radius, damage)
	ply.X2NoBlast = false
end

local function kill(ent, ply, kind)
	local d = DamageInfo()
	d:SetDamage(ent:Health() + 10000)
	d:SetDamageType(kind or DMG_GENERIC)
	d:SetAttacker(ply)
	d:SetInflictor(ply)
	d:SetDamagePosition(ent:WorldSpaceCenter())
	ent:TakeDamageInfo(d)
end

local function push(ent, vel)
	if ent:IsNPC() or ent:IsNextBot() or ent:IsPlayer() then
		if ent:IsNPC() then ent:SetGroundEntity(NULL) end
		ent:SetVelocity(vel)
		return
	end
	for i = 0, ent:GetPhysicsObjectCount() - 1 do
		local phys = ent:GetPhysicsObjectNum(i)
		if IsValid(phys) then
			phys:EnableMotion(true)
			phys:Wake()
			phys:AddVelocity(vel)
		end
	end
end

local function physicsProps()
	local out = {}
	for _, ent in ipairs(ents.GetAll()) do
		local class = ent:GetClass()
		if class:StartWith("prop_physics") or class == "prop_ragdoll" then out[#out + 1] = ent end
	end
	return out
end

-- Oldest ones go first, so holding the trigger can't fill the map up and crash it.
local function track(ply, list, ent, limit)
	ply[list] = ply[list] or {}
	table.insert(ply[list], ent)
	while #ply[list] > limit do
		local old = table.remove(ply[list], 1)
		if IsValid(old) then old:Remove() end
	end
	cleanup.Add(ply, "props", ent)
end

local MAGIC = {
	Launch = function(ply, ent) push(ent, Vector(0, 0, 700) + ply:EyeAngles():Forward() * 500) end,
	Ignite = function(_, ent) ent:Ignite(10) end,
	Dissolve = function(ply, ent)
		if ent:IsNPC() or ent:IsNextBot() then kill(ent, ply, DMG_DISSOLVE) return end
		local d = ents.Create("env_entity_dissolver")
		ent:SetName("x2_dust" .. ent:EntIndex())
		d:SetKeyValue("dissolvetype", 0)
		d:Spawn()
		d:Fire("Dissolve", ent:GetName())
		d:Fire("Kill", "", 0.5)
	end,
	Shrink = function(_, ent) ent:SetModelScale(math.max(ent:GetModelScale() * 0.8, 0.2), 0.15) end,
	Grow = function(_, ent) ent:SetModelScale(math.min(ent:GetModelScale() * 1.25, 8), 0.15) end,
	Freeze = function(_, ent)
		if ent:IsNPC() then
			ent:SetSchedule(SCHED_NPC_FREEZE)
			ent:SetColor(Color(140, 210, 255))
			timer.Simple(8, function()
				if not IsValid(ent) then return end
				ent:SetCondition(68)
				ent:SetColor(color_white)
			end)
		else
			local phys = ent:GetPhysicsObject()
			if IsValid(phys) then phys:EnableMotion(false) end
		end
	end
}

hook.Add("EntityFireBullets", "x2", function(ent, data)
	local ply = ent:IsPlayer() and ent or ent:GetOwner()
	if not IsValid(ply) or not ply:IsPlayer() or not ply.X2State then return end
	local silent, spread, explosive = X2.On(ply, "silent"), X2.On(ply, "nospread"), X2.On(ply, "explosive")
	local magic, tracers = X2.On(ply, "magic"), X2.On(ply, "tracers")
	if not (silent or spread or explosive or magic or tracers) then return end

	if spread then data.Spread = vector_origin end
	local eye = data.Src
	if silent then
		local _, pos = X2.FindTarget(ply, silent.fov, silent.part, silent.walls)
		if pos then
			local dir = (pos - data.Src):GetNormalized()
			if silent.walls then data.Src = pos - dir * 12 end
			data.Dir = dir
			data.Spread = vector_origin
		end
	end

	local before = data.Callback
	data.Callback = function(attacker, tr, dmg)
		if explosive and tr.Hit and not tr.HitSky then
			boom(tr.HitPos, explosive.radius)
			blast(ply, tr.HitPos, explosive.radius, explosive.dmg)
		end
		if magic and IsValid(tr.Entity) and not tr.Entity:IsPlayer() then MAGIC[magic.kind](ply, tr.Entity) end
		if tracers then
			net.Start("x2_tracer", true)
			net.WriteVector(eye)
			net.WriteVector(tr.HitPos)
			net.Send(ply)
		end
		if before then return before(attacker, tr, dmg) end
	end
	return true
end)

hook.Add("EntityTakeDamage", "x2", function(ent, dmg)
	if ent:IsPlayer() then
		if ent.X2NoBlast then return true end
		if dmg:IsFallDamage() and X2.On(ent, "nofall") then return true end
		return
	end
	local ply = dmg:GetAttacker()
	if not IsValid(ply) or not ply:IsPlayer() or not (ent:IsNPC() or ent:IsNextBot()) then return end
	local boost = X2.On(ply, "damage")
	if boost then dmg:ScaleDamage(boost.mult) end
end)

hook.Add("PostEntityTakeDamage", "x2", function(ent, dmg, took)
	if not took or not (ent:IsNPC() or ent:IsNextBot()) then return end
	local ply = dmg:GetAttacker()
	if not IsValid(ply) or not ply:IsPlayer() or not X2.On(ply, "hits") then return end
	local pos = dmg:GetDamagePosition()
	net.Start("x2_hit", true)
	net.WriteVector(pos:IsZero() and ent:WorldSpaceCenter() or pos)
	net.WriteFloat(dmg:GetDamage())
	net.WriteBool(ent:Health() <= 0)
	net.Send(ply)
end)

S.norecoil = { think = function(ply) ply:SetViewPunchAngles(angle_zero) end }

S.ammo = { every = 0.1, think = function(ply)
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) then return end
	if wep:GetMaxClip1() > 0 then wep:SetClip1(wep:GetMaxClip1()) end
	if wep:GetMaxClip2() > 0 then wep:SetClip2(wep:GetMaxClip2()) end
	for _, kind in ipairs({ wep:GetPrimaryAmmoType(), wep:GetSecondaryAmmoType() }) do
		if kind >= 0 and ply:GetAmmoCount(kind) < 200 then ply:SetAmmo(200, kind) end
	end
end }

S.physcolor = {
	think = function(ply, c)
		local col = X2.GetColor(c.color)
		ply:SetWeaponColor(Vector(col.r / 255, col.g / 255, col.b / 255))
	end,
	every = 0.05,
	off = function(ply) ply:SetWeaponColor(Vector(ply:GetInfo("cl_weaponcolor"))) end
}

S.noclip = {
	respawn = true,
	on = function(ply, c)
		RunConsoleCommand("sv_noclipspeed", c.speed)
		ply:SetMoveType(MOVETYPE_NOCLIP)
	end,
	off = function(ply)
		RunConsoleCommand("sv_noclipspeed", 5)
		ply:SetMoveType(MOVETYPE_WALK)
	end
}
S.god = { respawn = true, on = function(ply) ply:GodEnable() end, off = function(ply) ply:GodDisable() end }
S.ghost = { respawn = true, on = function(ply) ply:SetNoTarget(true) end, off = function(ply) ply:SetNoTarget(false) end }
S.jump = {
	respawn = true,
	on = function(ply, c)
		if ply:GetJumpPower() ~= ply.X2SetJump then ply.X2OldJump = ply:GetJumpPower() end
		ply.X2SetJump = c.power
		ply:SetJumpPower(c.power)
	end,
	off = function(ply)
		ply:SetJumpPower(ply.X2OldJump or 200)
		ply.X2SetJump = nil
	end
}

local function setSize(ply, scale)
	ply:SetModelScale(scale)
	ply:SetViewOffset(Vector(0, 0, 64 * scale))
	ply:SetViewOffsetDucked(Vector(0, 0, 28 * scale))
	ply:SetStepSize(18 * scale)
	X2.SetSize(ply, scale)
	net.Start("x2_size")
	net.WriteEntity(ply)
	net.WriteFloat(scale)
	net.Broadcast()
end
S.size = { respawn = true, on = function(ply, c) setSize(ply, c.scale) end, off = function(ply) setSize(ply, 1) end }

S.teleport = { run = function(ply)
	local tr = aim(ply)
	local mins, maxs = ply:GetHull()
	-- Step back towards the player until they fit, so they don't end up stuck in a wall.
	for back = 0, 400, 8 do
		local pos = tr.HitPos + tr.HitNormal * 2 - tr.Normal * back
		if tr.HitNormal.z < -0.5 then pos.z = pos.z - maxs.z end
		if util.IsInWorld(pos) and not util.TraceHull({ start = pos, endpos = pos, mins = mins, maxs = maxs, filter = ply, mask = MASK_PLAYERSOLID }).Hit then
			ply:SetPos(pos)
			ply:SetLocalVelocity(vector_origin)
			return
		end
	end
end }
S.heal = { run = function(ply)
	if not ply:Alive() then return end
	ply:SetHealth(math.max(ply:Health(), ply:GetMaxHealth()))
	ply:SetArmor(math.max(ply:Armor(), 100))
	ply:Extinguish()
end }

local KEEP = { additionalequipment = true, citizentype = true, squadname = true, spawnflags = true, ammosupply = true, ammoamount = true }

hook.Add("OnEntityCreated", "x2", function(ent)
	timer.Simple(0.1, function()
		if not IsValid(ent) or not (ent:IsNPC() or ent:IsNextBot()) or ent.X2Home then return end
		ent.X2Home = { class = ent:GetClass(), pos = ent:GetPos(), ang = Angle(0, ent:GetAngles().y, 0), model = ent:GetModel(), skin = ent:GetSkin(), health = ent:GetMaxHealth(), keys = {} }
		for k, v in pairs(ent:GetKeyValues()) do
			if KEEP[k:lower()] then ent.X2Home.keys[k:lower()] = v end
		end
		if ent:IsNPC() and IsValid(ent:GetActiveWeapon()) then ent.X2Home.keys.additionalequipment = ent:GetActiveWeapon():GetClass() end
	end)
end)

local function seen(pos)
	for _, ply in ipairs(player.GetAll()) do
		local to = pos + Vector(0, 0, 40) - ply:EyePos()
		if ply:GetAimVector():Dot(to:GetNormalized()) > 0.4 and not util.TraceLine({ start = ply:EyePos(), endpos = pos + Vector(0, 0, 40), mask = MASK_OPAQUE }).Hit then return true end
	end
	return false
end

local function fits(pos)
	local lift = pos + Vector(0, 0, 4)
	return not util.TraceHull({ start = lift, endpos = lift, mins = Vector(-14, -14, 0), maxs = Vector(14, 14, 64), mask = MASK_NPCSOLID }).Hit
end

local function spawnNPC(class, pos, ang, keys, setup)
	local npc = ents.Create(class)
	if not IsValid(npc) then return end
	npc:SetPos(pos + Vector(0, 0, 4))
	npc:SetAngles(ang)
	for k, v in pairs(keys or {}) do npc:SetKeyValue(k, tostring(v)) end
	if setup then setup(npc) end
	npc:Spawn()
	npc:Activate()
	return npc
end

local waiting = {}
hook.Add("OnNPCKilled", "x2", function(npc)
	if not npc.X2Home or npc.X2NoRespawn then return end
	for _, ply in ipairs(player.GetHumans()) do
		local c = X2.On(ply, "respawn")
		if c then
			waiting[#waiting + 1] = { home = npc.X2Home, at = CurTime() + c.delay }
			return
		end
	end
end)

S.respawn = {
	every = 0.5,
	off = function() waiting = {} end,
	think = function(_, c)
		for i = #waiting, 1, -1 do
			local w = waiting[i]
			if CurTime() >= w.at and fits(w.home.pos) and not (c.hidden and seen(w.home.pos)) then
				table.remove(waiting, i)
				local h = w.home
				local keys = table.Copy(h.keys)
				-- 2048 marks a template NPC, which would sit there without ever spawning.
				if keys.spawnflags then keys.spawnflags = bit.band(tonumber(keys.spawnflags) or 0, bit.bnot(2048)) end
				local npc = spawnNPC(h.class, h.pos, h.ang, keys, function(n) if h.model and util.IsValidModel(h.model) then n:SetModel(h.model) end end)
				if IsValid(npc) then
					npc.X2Home = h
					npc:SetSkin(h.skin or 0)
					if (h.health or 0) > 0 then npc:SetMaxHealth(h.health) npc:SetHealth(h.health) end
				end
			end
		end
	end
}

local GROUPS = {
	Combine = { { "npc_combine_s", "weapon_smg1" }, { "npc_combine_s", "weapon_ar2" }, { "npc_combine_s", "weapon_shotgun" }, { "npc_combine_s", "weapon_ar2", "models/combine_super_soldier.mdl" }, { "npc_manhack" } },
	Metrocops = { { "npc_metropolice", "weapon_pistol" }, { "npc_metropolice", "weapon_smg1" }, { "npc_metropolice", "weapon_stunstick" } },
	Zombies = { { "npc_zombie" }, { "npc_zombie" }, { "npc_fastzombie" }, { "npc_poisonzombie" }, { "npc_headcrab" }, { "npc_headcrab_fast" } },
	Antlions = { { "npc_antlion" } },
	Rebels = { { "npc_citizen", "weapon_smg1", nil, 3 }, { "npc_citizen", "weapon_ar2", nil, 3 }, { "npc_citizen", "weapon_shotgun", nil, 3 } }
}
GROUPS.Everything = {}
for name, list in pairs(GROUPS) do
	if name ~= "Everything" then table.Add(GROUPS.Everything, list) end
end

local function randomSpot(ply, range)
	local areas = navmesh.IsLoaded() and navmesh.Find(ply:GetPos(), range, 1000, 1000) or {}
	for _ = 1, 25 do
		local pos
		if #areas > 0 then
			pos = areas[math.random(#areas)]:GetRandomPoint()
		else
			local from = ply:GetPos() + Angle(0, math.random(360), 0):Forward() * math.random(400, range) + Vector(0, 0, math.random(20, 300))
			if util.IsInWorld(from) then
				local tr = util.TraceLine({ start = from, endpos = from - Vector(0, 0, 2000), mask = MASK_NPCSOLID })
				if tr.HitWorld and not tr.StartSolid and tr.HitNormal.z > 0.7 and bit.band(util.PointContents(tr.HitPos), CONTENTS_WATER) == 0 then pos = tr.HitPos end
			end
		end
		if pos and pos:DistToSqr(ply:GetPos()) > 400 ^ 2 and fits(pos) and not seen(pos) then return pos end
	end
end

local function clearList(ply, list)
	for _, ent in ipairs(ply[list] or {}) do
		if IsValid(ent) then ent:Remove() end
	end
	ply[list] = {}
end

S.populate = {
	every = function(c) return c.delay end,
	off = function(ply) clearList(ply, "X2Crowd") end,
	think = function(ply, c)
		ply.X2Crowd = ply.X2Crowd or {}
		for i = #ply.X2Crowd, 1, -1 do
			local npc = ply.X2Crowd[i]
			if not IsValid(npc) or npc:Health() <= 0 then
				table.remove(ply.X2Crowd, i)
			elseif npc:GetPos():DistToSqr(ply:GetPos()) > (c.range * 2) ^ 2 then
				npc:Remove()
				table.remove(ply.X2Crowd, i)
			end
		end
		if #ply.X2Crowd >= c.count then return end
		local pos = randomSpot(ply, c.range)
		if not pos then return end
		local pick = GROUPS[c.who][math.random(#GROUPS[c.who])]
		local npc = spawnNPC(pick[1], pos, Angle(0, math.random(360), 0), { additionalequipment = pick[2], citizentype = pick[4], spawnflags = 512 }, function(n)
			if pick[3] then n:SetModel(pick[3]) end
		end)
		if not IsValid(npc) then return end
		npc.X2NoRespawn = true
		npc:Fire("StartPatrolling")
		ply.X2Crowd[#ply.X2Crowd + 1] = npc
	end
}

local function relate(npc, other, mood)
	npc.X2Moods = npc.X2Moods or {}
	if npc.X2Moods[other] and npc.X2Moods[other].now == mood then return end
	npc.X2Moods[other] = { now = mood, was = npc.X2Moods[other] and npc.X2Moods[other].was or npc:Disposition(other) }
	npc:AddEntityRelationship(other, mood, 99)
end

local function endWar()
	for _, npc in ipairs(X2.NPCs()) do
		for other, mood in pairs(npc.X2Moods or {}) do
			if IsValid(other) then npc:AddEntityRelationship(other, mood.was, 99) end
		end
		npc.X2Moods = nil
		npc:SetNWBool("x2friend", false)
	end
end

S.war = {
	every = 1,
	on = function(_, _, wasOn) if wasOn then endWar() end end,
	off = endWar,
	think = function(ply, c)
		local list = X2.NPCs()
		for _, npc in ipairs(list) do
			if npc:IsNPC() then
				if c.kind == "Everyone protects me" then
					relate(npc, ply, D_LI)
					npc:SetNWBool("x2friend", true)
				end
				for _, other in ipairs(list) do
					if other ~= npc then relate(npc, other, c.kind == "Everyone protects me" and D_LI or D_HT) end
				end
			end
		end
	end
}

S.freeze = { on = function() RunConsoleCommand("ai_disabled", 1) end, off = function() RunConsoleCommand("ai_disabled", 0) end }
S.gravity = { on = function(_, c) RunConsoleCommand("sv_gravity", c.amount) end, off = function() RunConsoleCommand("sv_gravity", 600) end }
S.time = { on = function(_, c) game.SetTimeScale(c.speed) end, off = function() game.SetTimeScale(1) end }
S.killall = { run = function(ply) for _, npc in ipairs(X2.NPCs()) do kill(npc, ply) end end }
S.burnall = { run = function() for _, npc in ipairs(X2.NPCs()) do npc:Ignite(20) end end }
S.dustall = { run = function(ply) for _, npc in ipairs(X2.NPCs()) do kill(npc, ply, DMG_DISSOLVE) end end }
S.cleanup = { run = function() waiting = {} game.CleanUpMap() end }

local PROPS = {
	Melon = "models/props_junk/watermelon01.mdl", ["Explosive barrel"] = "models/props_c17/oildrum001_explosive.mdl", Toilet = "models/props_c17/FurnitureToilet001a.mdl",
	Couch = "models/props_c17/FurnitureCouch001a.mdl", Sawblade = "models/props_junk/sawblade001a.mdl", Bathtub = "models/props_c17/FurnitureBathtub001a.mdl"
}

S.propgun = {
	every = function(c) return 1 / c.rate end,
	think = function(ply, c)
		if not ply:Alive() or not ply:KeyDown(IN_ATTACK) or not game.SinglePlayer() and not gamemode.Call("PlayerSpawnProp", ply, PROPS.Melon) then return end
		local model = PROPS[c.prop] or table.Random(PROPS)
		local ent = ents.Create("prop_physics")
		ent:SetModel(model)
		ent:SetPos(ply:EyePos() + ply:GetAimVector() * 70)
		ent:SetAngles(ply:EyeAngles())
		ent:SetOwner(ply)
		ent:Spawn()
		ent:SetPhysicsAttacker(ply, 10)
		local phys = ent:GetPhysicsObject()
		if IsValid(phys) then
			phys:SetVelocity(ply:GetVelocity() + ply:GetAimVector() * c.speed)
			phys:AddAngleVelocity(VectorRand() * 300)
		end
		-- Without an owner again, or you could never touch it.
		timer.Simple(0.5, function() if IsValid(ent) then ent:SetOwner(NULL) end end)
		track(ply, "X2Props", ent, 80)
	end
}

local GUN_NPCS = { Headcrab = "npc_headcrab", Manhack = "npc_manhack", Crow = "npc_crow", Zombie = "npc_zombie", Rollermine = "npc_rollermine", Rebel = "npc_citizen" }
S.npcgun = {
	every = 0.3,
	think = function(ply, c)
		if not ply:Alive() or not ply:KeyDown(IN_ATTACK) then return end
		local rebel = c.npc == "Rebel"
		local npc = spawnNPC(GUN_NPCS[c.npc], ply:EyePos() + ply:GetAimVector() * 80 - Vector(0, 0, 20), Angle(0, ply:EyeAngles().y, 0),
			rebel and { citizentype = 3, additionalequipment = "weapon_smg1" } or nil)
		if not IsValid(npc) then return end
		npc.X2NoRespawn = true
		local vel = ply:GetAimVector() * c.speed + Vector(0, 0, 150)
		local phys = npc:GetPhysicsObject()
		if IsValid(phys) and npc:GetMoveType() == MOVETYPE_VPHYSICS then phys:SetVelocity(vel) else push(npc, vel) end
		track(ply, "X2Shot", npc, 30)
	end
}

S.storm = { every = 0.05, think = function(ply, c)
	local center = ply:GetPos() + Vector(0, 0, 90)
	for i, ent in ipairs(physicsProps()) do
		local phys = ent:GetPhysicsObject()
		if IsValid(phys) and ent:GetPos():DistToSqr(center) < c.range ^ 2 and not ent:IsPlayerHolding() then
			phys:EnableMotion(true)
			phys:Wake()
			local a = CurTime() * 1.6 + i * 2.4
			local goal = center + Vector(math.cos(a), math.sin(a), 0) * c.radius + Vector(0, 0, math.sin(a * 0.7 + i) * 50)
			phys:SetVelocity((goal - ent:WorldSpaceCenter()) * 4)
		end
	end
end }

hook.Add("GravGunPunt", "x2", function(ply, ent)
	local c = X2.On(ply, "punt")
	if not c then return end
	local dir = ply:GetAimVector()
	timer.Simple(0, function() if IsValid(ent) then push(ent, dir * 1000 * c.force) end end)
end)

local function blackHole(ply, pos, time, range)
	local id = "x2_hole" .. ply:EntIndex() .. "_" .. math.floor(CurTime() * 100)
	local ends = CurTime() + time
	timer.Create(id, 0.05, 0, function()
		if not IsValid(ply) then timer.Remove(id) return end
		if CurTime() > ends then
			timer.Remove(id)
			boom(pos, 300)
			blast(ply, pos, range * 0.5, 200)
			for _, ent in ipairs(ents.FindInSphere(pos, 400)) do
				if not ent:IsPlayer() then push(ent, (ent:WorldSpaceCenter() - pos):GetNormalized() * 1500) end
			end
			return
		end
		local e = EffectData()
		e:SetOrigin(pos)
		e:SetMagnitude(4)
		e:SetScale(1)
		e:SetRadius(120)
		util.Effect("Sparks", e, true, true)
		for _, ent in ipairs(ents.FindInSphere(pos, range)) do
			if ent:IsNPC() or ent:IsNextBot() then
				ent:SetGroundEntity(NULL)
				ent:SetLocalVelocity((pos - ent:WorldSpaceCenter()):GetNormalized() * 700)
			elseif ent:GetClass():StartWith("prop_") then
				local phys = ent:GetPhysicsObject()
				if IsValid(phys) then
					phys:EnableMotion(true)
					phys:Wake()
					phys:SetVelocity((pos - ent:WorldSpaceCenter()):GetNormalized() * 900 + VectorRand() * 200)
				end
			end
		end
	end)
end

local function launchAll(power)
	for _, npc in ipairs(X2.NPCs()) do push(npc, Vector(0, 0, power)) end
	for _, ent in ipairs(physicsProps()) do push(ent, Vector(math.Rand(-200, 200), math.Rand(-200, 200), power)) end
end

S.hole = { run = function(ply, c)
	local tr = aim(ply)
	blackHole(ply, tr.HitPos + tr.HitNormal * 120, c.time, c.range)
end }
S.nuke = { run = function(ply, c)
	local tr = aim(ply)
	boom(tr.HitPos, c.radius)
	blast(ply, tr.HitPos, c.radius, c.radius)
end }
S.resize = { run = function(ply, c)
	local ent = aim(ply).Entity
	if IsValid(ent) and not ent:IsPlayer() then ent:SetModelScale(c.scale, 0.3) end
end }
S.launchall = { run = function(_, c) launchAll(c.power) end }
S.yeet = { run = function(ply, c)
	ply:SetGroundEntity(NULL)
	ply:SetVelocity(Vector(0, 0, c.power))
end }

local function drop(ply, class, count, keys)
	for i = 1, count do
		local npc = spawnNPC(class, ply:GetPos() + Angle(0, 360 / count * i, 0):Forward() * 160 + Vector(0, 0, 40), angle_zero, keys)
		if IsValid(npc) then
			npc.X2NoRespawn = true
			track(ply, "X2Shot", npc, 30)
		end
	end
end

local function rain(ply, model, count)
	timer.Create("x2_rain", 0.12, count, function()
		if not IsValid(ply) then return end
		local ent = ents.Create("prop_physics")
		ent:SetModel(model)
		local up = util.TraceLine({ start = ply:EyePos(), endpos = ply:EyePos() + Vector(0, 0, 900), mask = MASK_SOLID_BRUSHONLY })
		ent:SetPos(up.HitPos - Vector(0, 0, 40) + Vector(math.Rand(-400, 400), math.Rand(-400, 400), 0))
		if not util.IsInWorld(ent:GetPos()) then ent:Remove() return end
		ent:Spawn()
		track(ply, "X2Props", ent, 80)
	end)
end

local function restore(ply, id, normal)
	local c = X2.On(ply, id)
	if c then S[id].on(ply, c, true) else normal() end
end

local EVENTS = {
	{ "Moon gravity", function() RunConsoleCommand("sv_gravity", 90) end, function(ply) restore(ply, "gravity", function() RunConsoleCommand("sv_gravity", 600) end) end },
	{ "Heavy gravity", function() RunConsoleCommand("sv_gravity", 2200) end, function(ply) restore(ply, "gravity", function() RunConsoleCommand("sv_gravity", 600) end) end },
	{ "Slow motion", function() game.SetTimeScale(0.35) end, function(ply) restore(ply, "time", function() game.SetTimeScale(1) end) end },
	{ "Fast forward", function() game.SetTimeScale(2) end, function(ply) restore(ply, "time", function() game.SetTimeScale(1) end) end },
	{ "NPC naptime", function() RunConsoleCommand("ai_disabled", 1) end, function(ply) restore(ply, "freeze", function() RunConsoleCommand("ai_disabled", 0) end) end },
	{ "Tiny you", function(ply) setSize(ply, 0.3) end, function(ply) restore(ply, "size", function() setSize(ply, 1) end) end },
	{ "Big you", function(ply) setSize(ply, 2.5) end, function(ply) restore(ply, "size", function() setSize(ply, 1) end) end },
	{ "Headcrab party", function(ply) drop(ply, "npc_headcrab", 6) end },
	{ "Manhacks", function(ply) drop(ply, "npc_manhack", 4) end },
	{ "Backup arrives", function(ply) drop(ply, "npc_citizen", 4, { citizentype = 3, additionalequipment = "weapon_smg1" }) end },
	{ "It's raining melons", function(ply) rain(ply, PROPS.Melon, 40) end },
	{ "It's raining barrels", function(ply) rain(ply, PROPS["Explosive barrel"], 15) end },
	{ "Yeet", function(ply) S.yeet.run(ply, { power = 1500 }) end },
	{ "Everything goes up", function() launchAll(900) end },
	{ "Everyone burns", function() S.burnall.run() end },
	{ "Black hole", function(ply) S.hole.run(ply, { time = 4, range = 1500 }) end },
	{ "Free guns", function(ply) for _, w in ipairs({ "weapon_ar2", "weapon_shotgun", "weapon_rpg", "weapon_357", "weapon_crossbow", "weapon_frag" }) do ply:Give(w) end end },
	{ "Giants", function() for _, npc in ipairs(X2.NPCs()) do npc:SetModelScale(2.5, 1) end end, function() for _, npc in ipairs(X2.NPCs()) do npc:SetModelScale(1, 1) end end }
}

local function endEvent(ply)
	local event = ply.X2Event
	ply.X2Event = nil
	if event and event[3] then event[3](ply) end
end

S.chaos = {
	every = function(c) return c.every end,
	off = endEvent,
	think = function(ply)
		endEvent(ply)
		local event
		repeat event = EVENTS[math.random(#EVENTS)] until event ~= ply.X2LastEvent
		ply.X2Event, ply.X2LastEvent = event, event
		event[2](ply)
		X2.Title(event[1])
	end
}

timer.Create("x2_health", 0.2, 0, function()
	for _, npc in ipairs(X2.NPCs()) do
		npc:SetNW2Int("x2hp", npc:Health())
		npc:SetNW2Int("x2max", npc:GetMaxHealth())
	end
end)
