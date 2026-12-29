X2 = X2 or {}

local shared = { "x2/sh_modules.lua", "x2/sh_core.lua" }
local client = { "x2/cl_core.lua", "x2/cl_visuals.lua", "x2/cl_combat.lua", "x2/cl_menu.lua" }

for _, path in ipairs(shared) do
	if SERVER then AddCSLuaFile(path) end
	include(path)
end

if SERVER then
	for _, path in ipairs(client) do AddCSLuaFile(path) end
	include("x2/sv_core.lua")
	include("x2/sv_modules.lua")
else
	for _, path in ipairs(client) do include(path) end
end
