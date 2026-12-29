for _, name in ipairs({ "x2_access", "x2_set", "x2_do", "x2_grant", "x2_tracer", "x2_hit", "x2_title", "x2_size" }) do util.AddNetworkString(name) end

X2.Granted = X2.Granted or {}
X2.Server = X2.Server or {}

function X2.IsHost(ply) return game.SinglePlayer() or ply:IsListenServerHost() end
function X2.CanUse(ply) return IsValid(ply) and (X2.IsHost(ply) or X2.Granted[ply:SteamID64()] == true) end

function X2.Title(text)
	net.Start("x2_title")
	net.WriteString(text)
	net.Broadcast()
end

local function sendAccess(ply)
	net.Start("x2_access")
	net.WriteBool(X2.CanUse(ply))
	net.WriteBool(X2.IsHost(ply))
	net.Send(ply)
end

local function turnOff(ply)
	for id, state in pairs(ply.X2State or {}) do
		if state.on then
			state.on = false
			local impl = X2.Server[id]
			if impl and impl.off then impl.off(ply, state.cfg) end
		end
	end
end

-- The client asks for this once its side has loaded, so the answer can't arrive too early.
net.Receive("x2_access", function(_, ply) sendAccess(ply) end)

net.Receive("x2_set", function(_, ply)
	if not X2.CanUse(ply) then return end
	local m = X2.ById[net.ReadString()]
	local on, cfg = net.ReadBool(), net.ReadTable()
	if not m or not m.server or m.action then return end

	ply.X2State = ply.X2State or {}
	local before = ply.X2State[m.id]
	local state = { on = on, cfg = X2.Clean(m, cfg), next = 0 }
	ply.X2State[m.id] = state
	local impl = X2.Server[m.id]
	if not impl then return end
	if on and impl.on then impl.on(ply, state.cfg, before and before.on or false) end
	if not on and before and before.on and impl.off then impl.off(ply, state.cfg) end
end)

net.Receive("x2_do", function(_, ply)
	if not X2.CanUse(ply) then return end
	local m = X2.ById[net.ReadString()]
	local cfg = net.ReadTable()
	if not m or not m.action or (ply.X2NextDo or 0) > CurTime() then return end
	ply.X2NextDo = CurTime() + 0.05
	X2.Server[m.id].run(ply, X2.Clean(m, cfg))
end)

net.Receive("x2_grant", function(_, ply)
	if not X2.IsHost(ply) then return end
	local target, allow = net.ReadEntity(), net.ReadBool()
	if not IsValid(target) or not target:IsPlayer() or X2.IsHost(target) then return end
	X2.Granted[target:SteamID64()] = allow or nil
	target:SetNWBool("x2allowed", allow)
	if not allow then turnOff(target) end
	sendAccess(target)
end)

hook.Add("Think", "x2", function()
	local now = CurTime()
	for _, ply in ipairs(player.GetHumans()) do
		for id, state in pairs(ply.X2State or {}) do
			local impl = X2.Server[id]
			if state.on and impl and impl.think and now >= state.next then
				state.next = now + (isfunction(impl.every) and impl.every(state.cfg) or impl.every or 0)
				impl.think(ply, state.cfg, state)
			end
		end
	end
end)

hook.Add("PlayerSpawn", "x2", function(ply)
	-- Gamemodes set speed, jump and size a moment after this.
	timer.Simple(0.1, function()
		if not IsValid(ply) then return end
		for id, state in pairs(ply.X2State or {}) do
			local impl = X2.Server[id]
			if state.on and impl and impl.on and impl.respawn then impl.on(ply, state.cfg, true) end
		end
	end)
end)

hook.Add("PlayerDisconnected", "x2", turnOff)
