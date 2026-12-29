local function material(id, shader, data)
	data["$model"] = 1
	return CreateMaterial("x2_v1_" .. id, shader, data)
end

local WHITE = "color/white"
local STYLES = {
	Solid = { mat = material("solid", "UnlitGeneric", { ["$basetexture"] = WHITE }) },
	Lit = { mat = material("lit", "VertexLitGeneric", { ["$basetexture"] = WHITE, ["$halflambert"] = 1 }), lit = true },
	Chrome = { mat = material("chrome", "VertexLitGeneric", { ["$basetexture"] = WHITE, ["$envmap"] = "env_cubemap", ["$envmaptint"] = "[1.4 1.4 1.4]" }), lit = true, dark = 0.35 },
	Liquid = { mat = material("liquid", "VertexLitGeneric", {
		["$basetexture"] = WHITE, ["$bumpmap"] = "models/shadertest/shader1_normal", ["$envmap"] = "env_cubemap", ["$envmaptint"] = "[0.8 0.8 0.8]", ["$halflambert"] = 1,
		["$phong"] = 1, ["$phongexponent"] = 25, ["$phongboost"] = 6, ["$phongfresnelranges"] = "[0.4 0.7 1]",
		["Proxies"] = { ["TextureScroll"] = { ["texturescrollvar"] = "$bumptransform", ["texturescrollrate"] = 0.15, ["texturescrollangle"] = 70 } }
	}), lit = true, dark = 0.7 },
	Plasma = { mat = Material("models/props_combine/portalball001_sheet") },
	Energy = { mat = Material("models/props_combine/stasisshield_sheet") },
	Glass = { mat = Material("models/props_c17/frostedglass_01a") },
	Hologram = { mat = Material("models/props_combine/com_shield001a") },
	Wireframe = { mat = Material("models/wireframe") }
}

local function style(name, col)
	local s = STYLES[name] or STYLES.Solid
	local k = s.dark or 1
	render.MaterialOverride(s.mat)
	render.SetColorModulation(col.r / 255 * k, col.g / 255 * k, col.b / 255 * k)
	if not s.lit then render.SuppressEngineLighting(true) end
end

local function unstyle()
	render.SuppressEngineLighting(false)
	render.SetColorModulation(1, 1, 1)
	render.MaterialOverride()
end
X2.Style, X2.Unstyle = style, unstyle

local function drawWith(ent, name, col)
	style(name, col)
	ent:DrawModel()
	local wep = ent:IsNPC() and ent:GetActiveWeapon()
	if IsValid(wep) then wep:DrawModel() end
	unstyle()
end

local function wanted(friends)
	local out = {}
	for _, ent in ipairs(X2.NPCs()) do
		if not ent:GetNoDraw() and (friends or not X2.IsFriend(ent)) then out[#out + 1] = ent end
	end
	return out
end

hook.Add("PostDrawOpaqueRenderables", "x2", function(depth, sky, sky3d)
	if depth or sky or sky3d then return end
	local c = X2.On(LocalPlayer(), "chams")
	if not c then return end
	local col, hidden = X2.GetColor(c.color), X2.GetColor(c.hidden)
	for _, ent in ipairs(wanted(c.friends)) do
		if c.walls then
			cam.IgnoreZ(true)
			drawWith(ent, c.style, hidden)
			cam.IgnoreZ(false)
		end
		drawWith(ent, c.style, col)
	end
end)

hook.Add("PreDrawHalos", "x2", function()
	local c = X2.On(LocalPlayer(), "glow")
	if c then halo.Add(wanted(true), X2.GetColor(c.color), c.size, c.size, 1, true, true) end
end)

hook.Add("PreDrawPlayerHands", "x2", function()
	local c = X2.On(LocalPlayer(), "hands")
	if c then style(c.style, X2.GetColor(c.color)) end
end)
hook.Add("PostDrawPlayerHands", "x2", function()
	if X2.On(LocalPlayer(), "hands") then unstyle() end
end)
hook.Add("PreDrawViewModel", "x2", function()
	local c = X2.On(LocalPlayer(), "guns")
	if c then style(c.style, X2.GetColor(c.color)) end
end)
hook.Add("PostDrawViewModel", "x2", function()
	if X2.On(LocalPlayer(), "guns") then unstyle() end
end)

local function screenBox(ent)
	local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
	local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
	for i = 0, 7 do
		local p = ent:LocalToWorld(Vector(i % 2 == 0 and mins.x or maxs.x, math.floor(i / 2) % 2 == 0 and mins.y or maxs.y, i < 4 and mins.z or maxs.z)):ToScreen()
		if not p.visible then return end
		x1, y1, x2, y2 = math.min(x1, p.x), math.min(y1, p.y), math.max(x2, p.x), math.max(y2, p.y)
	end
	if x2 < 0 or y2 < 0 or x1 > ScrW() or y1 > ScrH() then return end
	return math.floor(x1), math.floor(y1), math.ceil(x2 - x1), math.ceil(y2 - y1)
end

local function rect(x, y, w, h, c, a)
	surface.SetDrawColor(c.r, c.g, c.b, a or 255)
	surface.DrawRect(x, y, w, h)
end

local SHADOW = Color(0, 0, 0)
function X2.DrawBox(kind, x, y, w, h, col)
	if kind == "Full" then
		surface.SetDrawColor(0, 0, 0, 200)
		surface.DrawOutlinedRect(x - 1, y - 1, w + 2, h + 2, 3)
		surface.SetDrawColor(col.r, col.g, col.b, 255)
		surface.DrawOutlinedRect(x, y, w, h, 1)
	elseif kind == "Corners" then
		local lx, ly = math.max(4, math.floor(w / 4)), math.max(4, math.floor(math.min(w, h) / 4))
		for _, c in ipairs({ { SHADOW, 1, 4 }, { col, 0, 2 } }) do
			local o, t = c[2], c[3]
			for _, p in ipairs({ { x, y, 1, 1 }, { x + w, y, -1, 1 }, { x, y + h, 1, -1 }, { x + w, y + h, -1, -1 } }) do
				local hx, vy = p[3] > 0 and p[1] - o or p[1] - lx - o, p[4] > 0 and p[2] - o or p[2] - ly - o
				rect(hx, p[4] > 0 and p[2] - o or p[2] - t + o, lx + o * 2, t, c[1], o == 1 and 200 or 255)
				rect(p[3] > 0 and p[1] - o or p[1] - t + o, vy, t, ly + o * 2, c[1], o == 1 and 200 or 255)
			end
		end
	end
end

function X2.DrawTag(text, x, y, col)
	surface.SetFont("x2_tag")
	local w, h = surface.GetTextSize(text)
	draw.SimpleTextOutlined(text, "x2_tag", x, y, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 200))
	return h, w
end

local function niceName(ent)
	local class = ent:GetClass()
	local name = language.GetPhrase(class)
	if name ~= class and name ~= "#" .. class then return name end
	return (ent.PrintName and ent.PrintName ~= "" and ent.PrintName) or class:gsub("^npc_", ""):gsub("^weapon_", ""):gsub("^item_", ""):gsub("_", " ")
end

local function drawESP(ply, c)
	local eye = ply:EyePos()
	for _, ent in ipairs(wanted(c.friends)) do
		local dist = ent:GetPos():Distance(eye)
		if dist <= c.range then
			local col = X2.IsFriend(ent) and X2.Colors.Green or X2.GetColor(c.color)
			local x, y, w, h = screenBox(ent)
			if x then
				X2.DrawBox(c.box, x, y, w, h, col)
				if c.name then X2.DrawTag(niceName(ent), x + w / 2, y - 18, color_white) end
				local below = y + h + 3
				if c.distance then below = below + X2.DrawTag(math.floor(dist * 0.01905) .. " m", x + w / 2, below, color_white) end
				local wep = c.weapon and ent:IsNPC() and ent:GetActiveWeapon()
				if IsValid(wep) then X2.DrawTag(niceName(wep), x + w / 2, below, col) end
				if c.health then
					local hp, max = ent:GetNW2Int("x2hp", ent:Health()), math.max(1, ent:GetNW2Int("x2max", ent:GetMaxHealth()))
					local k = math.Clamp(hp / max, 0, 1)
					rect(x - 8, y - 1, 5, h + 2, SHADOW, 200)
					rect(x - 7, y + h - math.floor(h * k), 3, math.floor(h * k), HSVToColor(k * 110, 0.85, 1))
				end
				if c.lines then
					surface.SetDrawColor(col.r, col.g, col.b, 160)
					surface.DrawLine(ScrW() / 2, ScrH(), x + w / 2, y + h)
				end
			end
			if c.skeleton then
				surface.SetDrawColor(255, 255, 255, 220)
				for bone = 0, (ent:GetBoneCount() or 0) - 1 do
					local parent = ent:GetBoneParent(bone)
					if parent and parent >= 0 and ent:BoneHasFlag(bone, BONE_USED_BY_HITBOX) then
						local a, b = ent:GetBonePosition(bone), ent:GetBonePosition(parent)
						if a and b then
							a, b = a:ToScreen(), b:ToScreen()
							if a.visible and b.visible then surface.DrawLine(a.x, a.y, b.x, b.y) end
						end
					end
				end
			end
		end
	end
	if not c.items then return end
	for _, ent in ipairs(ents.GetAll()) do
		local class = ent:GetClass()
		if (class:StartWith("item_") or ent:IsWeapon() and not IsValid(ent:GetOwner())) and not ent:IsDormant() then
			local dist = ent:GetPos():Distance(eye)
			local p = ent:WorldSpaceCenter():ToScreen()
			if dist <= c.range and p.visible then
				rect(p.x - 2, p.y - 2, 5, 5, X2.Colors.Yellow)
				X2.DrawTag(niceName(ent), p.x, p.y + 5, X2.Colors.Yellow)
			end
		end
	end
end

local tracers, hits, title, titleAt, hitAt, killAt = {}, {}, nil, 0, 0, 0
net.Receive("x2_tracer", function()
	local from, to = net.ReadVector(), net.ReadVector()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local ang = ply:EyeAngles()
	if from:DistToSqr(ply:EyePos()) < 100 ^ 2 then from = from + ang:Forward() * 24 + ang:Right() * 7 - ang:Up() * 7 end
	tracers[#tracers + 1] = { from, to, CurTime() }
	if #tracers > 200 then table.remove(tracers, 1) end
end)
net.Receive("x2_hit", function()
	local pos, dmg, dead = net.ReadVector(), net.ReadFloat(), net.ReadBool()
	hits[#hits + 1] = { pos, math.Round(dmg), RealTime(), math.Rand(-1, 1), dead }
	if #hits > 60 then table.remove(hits, 1) end
	hitAt = RealTime()
	if dead then killAt = RealTime() end
	local c = X2.On(LocalPlayer(), "hits")
	if c and c.sound then surface.PlaySound(dead and "buttons/button17.wav" or "buttons/lightswitch2.wav") end
end)
net.Receive("x2_title", function() title, titleAt = net.ReadString(), RealTime() end)

local BEAM = Material("trails/laser")
hook.Add("PostDrawTranslucentRenderables", "x2", function(depth, sky, sky3d)
	if depth or sky or sky3d then return end
	local c = X2.On(LocalPlayer(), "tracers")
	if not c then tracers = {} return end
	local col = X2.GetColor(c.color)
	render.SetMaterial(BEAM)
	for i = #tracers, 1, -1 do
		local t = tracers[i]
		local left = 1 - (CurTime() - t[3]) / c.time
		if left <= 0 then
			table.remove(tracers, i)
		else
			render.DrawBeam(t[1], t[2], c.width * left, 0, 1, Color(col.r, col.g, col.b, 255 * left))
		end
	end
end)

local function drawRadar(ply, c)
	local s, x, y = c.size, 20, 20
	local t = X2.Theme()
	rect(x, y, s, s, t.paper, 230)
	surface.SetDrawColor(t.ink.r, t.ink.g, t.ink.b, 40)
	for i = 1, 3 do
		surface.DrawLine(x + s * i / 4, y, x + s * i / 4, y + s)
		surface.DrawLine(x, y + s * i / 4, x + s, y + s * i / 4)
	end
	surface.SetDrawColor(t.ink.r, t.ink.g, t.ink.b, 255)
	surface.DrawOutlinedRect(x, y, s, s, 2)
	local yaw = math.rad(ply:EyeAngles().y)
	for _, ent in ipairs(X2.NPCs()) do
		local d = ent:GetPos() - ply:GetPos()
		local ahead, side = d.x * math.cos(yaw) + d.y * math.sin(yaw), d.x * math.sin(yaw) - d.y * math.cos(yaw)
		local px, py = side / c.range * s / 2, -ahead / c.range * s / 2
		if math.abs(px) < s / 2 - 4 and math.abs(py) < s / 2 - 4 then
			rect(x + s / 2 + px - 3, y + s / 2 + py - 3, 6, 6, X2.IsFriend(ent) and X2.Colors.Green or X2.Colors.Red)
		end
	end
	rect(x + s / 2 - 2, y + s / 2 - 6, 4, 10, t.accent)
end

hook.Add("HUDPaint", "x2", function()
	local ply = LocalPlayer()
	if not X2.Allowed or not IsValid(ply) then return end
	local c = X2.On(ply, "esp")
	if c then drawESP(ply, c) end
	c = X2.On(ply, "radar")
	if c then drawRadar(ply, c) end

	local cx, cy = math.floor(ScrW() / 2), math.floor(ScrH() / 2)
	c = X2.On(ply, "aimbot")
	if c and c.ring and c.fov < 90 then
		-- 4:3 horizontal FOV is what GetFOV gives, so go through the vertical one.
		local half = math.tan(math.rad(ply:GetFOV()) / 2) * 0.75
		surface.DrawCircle(cx, cy, math.tan(math.rad(c.fov)) / half * ScrH() / 2, 255, 255, 255, 90)
	end
	c = X2.On(ply, "crosshair")
	if c then
		local col, t, g, l = X2.GetColor(c.color), c.thick, c.gap, c.size
		local o = math.floor(t / 2)
		for _, p in ipairs({ { cx - g - l - o, cy - o, l, t }, { cx + g + t - o, cy - o, l, t }, { cx - o, cy - g - l - o, t, l }, { cx - o, cy + g + t - o, t, l } }) do
			rect(p[1] - 1, p[2] - 1, p[3] + 2, p[4] + 2, SHADOW, 180)
			rect(p[1], p[2], p[3], p[4], col)
		end
		if c.dot then rect(cx - o, cy - o, t, t, col) end
	end
	c = X2.On(ply, "hits")
	if c then
		local age = RealTime() - hitAt
		if age < 0.25 then
			local col = RealTime() - killAt < 0.25 and X2.Colors.Red or X2.GetColor(c.color)
			surface.SetDrawColor(col.r, col.g, col.b, 255 * (1 - age / 0.25))
			for _, d in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do surface.DrawLine(cx + d[1] * 6, cy + d[2] * 6, cx + d[1] * 14, cy + d[2] * 14) end
		end
		for i = #hits, 1, -1 do
			local h = hits[i]
			local k = (RealTime() - h[3]) / 0.9
			if k >= 1 then
				table.remove(hits, i)
			else
				local p = h[1]:ToScreen()
				local col = h[5] and X2.Colors.Red or X2.GetColor(c.color)
				if p.visible then draw.SimpleTextOutlined(h[2], "x2_big", p.x + h[4] * 40 * k, p.y - 60 * k, Color(col.r, col.g, col.b, 255 * (1 - k)), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200 * (1 - k))) end
			end
		end
	end
	if X2.On(ply, "list") then
		local t, y = X2.Theme(), 20
		for _, m in ipairs(X2.Modules) do
			if m.on and m.id ~= "list" then
				surface.SetFont("x2_text")
				local w, h = surface.GetTextSize(m.name)
				rect(ScrW() - w - 36, y, w + 16, h + 6, t.paper, 230)
				rect(ScrW() - 20, y, 4, h + 6, t.accent)
				draw.SimpleText(m.name, "x2_text", ScrW() - w - 28, y + 3, t.ink)
				y = y + h + 6
			end
		end
	end
	local age = RealTime() - titleAt
	if title and age < 3 then
		draw.SimpleTextOutlined(title, "x2_title", cx, ScrH() * 0.2, Color(255, 255, 255, math.min(1, 3 - age) * 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, math.min(1, 3 - age) * 200))
	end
end)

hook.Add("HUDShouldDraw", "x2", function(name)
	if name == "CHudCrosshair" and X2.Allowed and X2.ById.crosshair.on then return false end
end)

hook.Add("CalcView", "x2", function(ply, pos, ang, fov)
	local third, wide = X2.On(ply, "third"), X2.On(ply, "fov")
	if not third and not wide or ply:InVehicle() or ply:GetViewEntity() ~= ply then return end
	local view = { origin = pos, angles = ang, fov = wide and wide.fov or fov }
	if third then
		local goal = pos - ang:Forward() * third.dist + ang:Right() * third.side
		view.origin = util.TraceHull({ start = pos, endpos = goal, mins = Vector(-6, -6, -6), maxs = Vector(6, 6, 6), filter = ply, mask = MASK_SOLID_BRUSHONLY }).HitPos
		view.drawviewer = true
	end
	return view
end)

hook.Add("PrePlayerDraw", "x2", function(ply)
	local c = X2.On(ply, "spin")
	if c then ply:SetRenderAngles(Angle(0, CurTime() * c.speed % 360, 0)) end
end)

local lit = false
hook.Add("PreRender", "x2", function()
	if not X2.On(LocalPlayer(), "bright") then return end
	render.SetLightingMode(1)
	lit = true
end)
local function unlit()
	if not lit then return end
	render.SetLightingMode(0)
	lit = false
end
hook.Add("PreDrawHUD", "x2", unlit)
hook.Add("PostRender", "x2", unlit)

local function fog(scale)
	local c = X2.On(LocalPlayer(), "fog")
	if not c then return end
	local col = X2.GetColor(c.color)
	render.FogMode(MATERIAL_FOG_LINEAR)
	render.FogStart(0)
	render.FogEnd(c.dist * scale)
	render.FogMaxDensity(c.thick / 100)
	render.FogColor(col.r, col.g, col.b)
	return true
end
hook.Add("SetupWorldFog", "x2", function() return fog(1) end)
hook.Add("SetupSkyboxFog", "x2", function(scale) return fog(scale) end)

local function look(bright, contrast, colour, add, mul)
	return {
		["$pp_colour_brightness"] = bright, ["$pp_colour_contrast"] = contrast, ["$pp_colour_colour"] = colour,
		["$pp_colour_addr"] = add[1], ["$pp_colour_addg"] = add[2], ["$pp_colour_addb"] = add[3],
		["$pp_colour_mulr"] = mul[1], ["$pp_colour_mulg"] = mul[2], ["$pp_colour_mulb"] = mul[3]
	}
end
local LOOKS = {
	Vibrant = look(0, 1.08, 1.7, { 0, 0, 0 }, { 0, 0, 0 }),
	Noir = look(-0.04, 1.35, 0, { 0, 0, 0 }, { 0, 0, 0 }),
	Blood = look(-0.02, 1.1, 0.4, { 0.12, 0, 0 }, { 1, 0, 0 }),
	["Night vision"] = look(0.06, 1.6, 0, { 0, 0.12, 0.01 }, { 0, 0, 0 }),
	Sunset = look(0, 1.05, 1.2, { 0.09, 0.03, 0 }, { 0.3, 0.1, 0 }),
	Acid = look(0, 1.2, 4, { 0, 0, 0 }, { 0, 0, 0 })
}
hook.Add("RenderScreenspaceEffects", "x2", function()
	local c = X2.On(LocalPlayer(), "filter")
	if c then DrawColorModify(LOOKS[c.kind]) end
end)
