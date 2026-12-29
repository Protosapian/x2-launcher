X2.Allowed = X2.Allowed or false
X2.Host = X2.Host or false
X2.Options = X2.Options or { theme = "Blueprint", menuKey = KEY_INSERT, panicKey = KEY_NONE, scale = 1 }

local FILE = "x2menu.json"

for _, m in ipairs(X2.Modules) do
	m.on = m.on or false
	m.cfg = X2.Clean(m, m.cfg)
	m.key = m.key or KEY_NONE
end

function X2.Save()
	local out = { options = X2.Options, modules = {} }
	for _, m in ipairs(X2.Modules) do
		out.modules[m.id] = { cfg = m.cfg, key = m.key, on = not m.server and m.on or nil }
	end
	file.Write(FILE, util.TableToJSON(out, true))
end

local function load()
	local saved = util.JSONToTable(file.Read(FILE, "DATA") or "") or {}
	for k, v in pairs(saved.options or {}) do
		if type(v) == type(X2.Options[k]) then X2.Options[k] = v end
	end
	for id, s in pairs(saved.modules or {}) do
		local m = X2.ById[id]
		if m then
			m.cfg = X2.Clean(m, s.cfg)
			m.key = tonumber(s.key) or m.key
			if not m.server then m.on = s.on or false end
		end
	end
end
load()

function X2.Sync(m)
	if not m.server or m.action then return end
	net.Start("x2_set")
	net.WriteString(m.id)
	net.WriteBool(m.on)
	net.WriteTable(m.cfg)
	net.SendToServer()
end

function X2.Run(m)
	net.Start("x2_do")
	net.WriteString(m.id)
	net.WriteTable(m.cfg)
	net.SendToServer()
	m.flash = RealTime()
end

function X2.Toggle(m)
	if not X2.Allowed then return end
	if m.action then X2.Run(m) return end
	m.on = not m.on
	X2.Sync(m)
	X2.Save()
end

function X2.Panic()
	for _, m in ipairs(X2.Modules) do
		if m.on then
			m.on = false
			X2.Sync(m)
		end
	end
	X2.Save()
end

function X2.CountOn(cat)
	local n = 0
	for _, m in ipairs(X2.Modules) do
		if m.on and (not cat or m.cat == cat) then n = n + 1 end
	end
	return n
end

local function ask()
	net.Start("x2_access")
	net.SendToServer()
end
hook.Add("InitPostEntity", "x2", ask)
if IsValid(LocalPlayer()) then ask() end

net.Receive("x2_access", function()
	X2.Allowed, X2.Host = net.ReadBool(), net.ReadBool()
	if not X2.Allowed then
		for _, m in ipairs(X2.Modules) do
			if m.server then m.on = false end
		end
		if IsValid(X2.Panel) then X2.Panel:Remove() end
		return
	end
	if not X2.Welcomed then
		X2.Welcomed = true
		chat.AddText(X2.Colors.Yellow, "SandSense: ", color_white, "press " .. X2.KeyName(X2.Options.menuKey) .. " to open it.")
	end
end)

net.Receive("x2_size", function()
	local ply, scale = net.ReadEntity(), net.ReadFloat()
	if IsValid(ply) and ply:IsPlayer() then X2.SetSize(ply, scale) end
end)

function X2.KeyName(key)
	if not key or key == KEY_NONE then return "None" end
	local name = input.GetKeyName(key) or "?"
	name = name:gsub("MOUSE(%d)", "Mouse %1"):gsub("^KP_", "Pad ")
	return #name == 1 and name:upper() or name:sub(1, 1):upper() .. name:sub(2):lower()
end

local down = {}
local function pressed(key, id)
	if not key or key == KEY_NONE then return false end
	local now = input.IsButtonDown(key)
	local hit = now and not down[id]
	down[id] = now
	return hit
end

hook.Add("Think", "x2_keys", function()
	if not X2.Allowed then return end
	local busy = X2.Binding or gui.IsConsoleVisible() or gui.IsGameUIVisible() or vgui.GetKeyboardFocus() and vgui.GetKeyboardFocus():GetClassName() == "TextEntry"
	local menu = pressed(X2.Options.menuKey, "menu")
	if menu and not busy then X2.ToggleMenu() end
	local typing = busy or vgui.CursorVisible()
	if pressed(X2.Options.panicKey, "panic") and not typing then X2.Panic() end
	for _, m in ipairs(X2.Modules) do
		if pressed(m.key, m.id) and not typing then X2.Toggle(m) end
	end
end)
