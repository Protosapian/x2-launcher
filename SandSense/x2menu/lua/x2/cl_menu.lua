local THEMES = {
	{ name = "Blueprint", paper = Color(28, 78, 140), deep = Color(20, 58, 108), ink = Color(236, 245, 255), dim = Color(166, 200, 236), accent = Color(255, 210, 63), on = Color(18, 48, 92) },
	{ name = "Cutting mat", paper = Color(22, 104, 84), deep = Color(15, 78, 63), ink = Color(240, 255, 245), dim = Color(160, 214, 192), accent = Color(255, 224, 102), on = Color(12, 62, 50) },
	{ name = "Kraft paper", paper = Color(214, 184, 138), deep = Color(196, 163, 115), ink = Color(58, 38, 22), dim = Color(112, 82, 52), accent = Color(200, 52, 36), on = Color(255, 240, 215) },
	{ name = "Red alert", paper = Color(150, 34, 40), deep = Color(115, 22, 30), ink = Color(255, 240, 232), dim = Color(240, 172, 160), accent = Color(255, 190, 60), on = Color(98, 16, 22) },
	{ name = "Bubblegum", paper = Color(233, 120, 168), deep = Color(212, 92, 145), ink = Color(255, 255, 255), dim = Color(255, 222, 236), accent = Color(255, 244, 120), on = Color(140, 40, 90) }
}

function X2.Theme()
	for _, t in ipairs(THEMES) do
		if t.name == X2.Options.theme then return t end
	end
	return THEMES[1]
end

local W, H = 1060, 690
local scale = 1
local function S(n) return math.Round(n * scale) end

local function fonts()
	scale = math.Clamp(ScrH() / 1080, 0.75, 2) * X2.Options.scale
	for name, f in pairs({ x2_title = { 38, 700 }, x2_big = { 24, 700 }, x2_name = { 19, 600 }, x2_text = { 17, 400 }, x2_small = { 15, 400 }, x2_tag = { 15, 600 } }) do
		surface.CreateFont(name, { font = "Bahnschrift", size = S(f[1]), weight = f[2], extended = true })
	end
end
fonts()
hook.Add("OnScreenSizeChanged", "x2", fonts)

local function set(c, a) surface.SetDrawColor(c.r, c.g, c.b, a or 255) end
local function box(x, y, w, h, c, a) set(c, a) surface.DrawRect(x, y, w, h) end
local function frame(x, y, w, h, c, a, t) set(c, a) surface.DrawOutlinedRect(x, y, w, h, t or 1) end
local function line(x1, y1, x2, y2, c, a) set(c, a) surface.DrawLine(x1, y1, x2, y2) end

local function text(str, font, x, y, c, align, a)
	surface.SetFont(font)
	local w, h = surface.GetTextSize(str)
	if align == 1 then x = x - w / 2 elseif align == 2 then x = x - w end
	surface.SetTextColor(c.r, c.g, c.b, a or 255)
	surface.SetTextPos(math.floor(x), math.floor(y))
	surface.DrawText(str)
	return w, h
end

local function fit(str, font, width)
	surface.SetFont(font)
	if surface.GetTextSize(str) <= width then return str end
	while #str > 0 and surface.GetTextSize(str .. "...") > width do str = str:sub(1, -2) end
	return str .. "..."
end

local function wrap(str, font, width)
	surface.SetFont(font)
	local lines, now = {}, ""
	for word in str:gmatch("%S+") do
		local try = now == "" and word or now .. " " .. word
		if now ~= "" and surface.GetTextSize(try) > width then
			lines[#lines + 1] = now
			now = word
		else
			now = try
		end
	end
	lines[#lines + 1] = now
	return lines
end

local PANEL = {}
X2.View = X2.View or { cat = "Combat", picked = {}, scroll = {} }
local view = X2.View

function PANEL:Init()
	fonts()
	self:SetSize(S(W), S(H))
	self:Center()
	if view.x then self:SetPos(math.Clamp(view.x, 0, math.max(0, ScrW() - self:GetWide())), math.Clamp(view.y, 0, math.max(0, ScrH() - S(80)))) end
	self:MakePopup()
	self:SetKeyboardInputEnabled(true)
	self.born = RealTime()
	self.zones = {}

	self.search = vgui.Create("DTextEntry", self)
	self.search:SetPos(S(676), S(26))
	self.search:SetSize(S(270), S(30))
	self.search:SetFont("x2_text")
	self.search:SetUpdateOnType(true)
	self.search:SetDrawLanguageID(false)
	self.search.OnValueChange = function(_, value) view.search = value:lower() end
	self.search.Paint = function(entry, w, h)
		local t = X2.Theme()
		box(0, 0, w, h, t.deep)
		frame(0, 0, w, h, t.ink, entry:HasFocus() and 255 or 110)
		if entry:GetText() == "" and not entry:HasFocus() then text("Search", "x2_text", S(9), S(6), t.dim) end
		entry:DrawTextEntryText(t.ink, t.accent, t.ink)
	end
	if view.search and view.search ~= "" then self.search:SetText(view.search) end

	self.preview = vgui.Create("DModelPanel", self)
	self.preview:SetMouseInputEnabled(false)
	self.preview:SetFOV(38)
	self.preview.LayoutEntity = function(_, ent) ent:SetAngles(Angle(0, RealTime() * 40 % 360, 0)) end
	self.preview.PreDrawModel = function(panel)
		local m = panel.module
		if m and m.cfg.style then X2.Style(m.cfg.style, X2.GetColor(m.cfg.color)) end
	end
	self.preview.PostDrawModel = function() X2.Unstyle() end
	self.preview.PaintOver = function(panel, w, h)
		local m = panel.module
		if not m or m.id ~= "esp" then return end
		local c, bw, bh = m.cfg, h * 0.42, h * 0.72
		local x, y, col = w / 2 - bw / 2, h * 0.16, X2.GetColor(m.cfg.color)
		X2.DrawBox(c.box, x, y, bw, bh, col)
		if c.name then X2.DrawTag("Combine Soldier", w / 2, y - S(19), color_white) end
		if c.health then
			box(x - 8, y - 1, 5, bh + 2, color_black, 200)
			box(x - 7, y + bh * 0.25, 3, bh * 0.75, X2.Colors.Green)
		end
		local below = y + bh + 3
		if c.distance then below = below + X2.DrawTag("12 m", w / 2, below, color_white) end
		if c.weapon then X2.DrawTag("SMG", w / 2, below, col) end
	end
end

function PANEL:Zone(x, y, w, h, click, extra)
	local z = extra or {}
	z.x, z.y, z.w, z.h, z.click = x, y, w, h, click
	self.zones[#self.zones + 1] = z
	return not self.sliding and self.mx >= x and self.mx < x + w and self.my >= y and self.my < y + h
end

function PANEL:List()
	local out = {}
	local find = view.search
	if find and find ~= "" then
		for _, m in ipairs(X2.Modules) do
			if (m.name .. " " .. m.info):lower():find(find, 1, true) then out[#out + 1] = m end
		end
		return out
	end
	for _, m in ipairs(X2.Modules) do
		if m.cat == view.cat then out[#out + 1] = m end
	end
	return out
end

function PANEL:Picked()
	local list = self:List()
	local want = view.picked[view.cat]
	for _, m in ipairs(list) do
		if m.id == want then return m end
	end
	return list[1]
end

function PANEL:PaintPaper(t, w, h)
	box(0, 0, w, h, t.paper)
	local step = S(15)
	for i = 1, math.floor(w / step) do line(i * step, 0, i * step, h, t.ink, i % 5 == 0 and 26 or 10) end
	for i = 1, math.floor(h / step) do line(0, i * step, w, i * step, t.ink, i % 5 == 0 and 26 or 10) end
	frame(0, 0, w, h, t.ink, 255, S(2))
	frame(S(8), S(8), w - S(16), h - S(16), t.ink, 150)
end

function PANEL:PaintHead(t, w)
	text("Sand", "x2_title", S(26), S(20), t.accent)
	surface.SetFont("x2_title")
	text("Sense", "x2_title", S(26) + surface.GetTextSize("Sand"), S(20), t.ink)
	line(S(24), S(72), w - S(24), S(72), t.ink, 150)
	self:Zone(0, 0, S(660), S(72), function() self.drag = { gui.MouseX() - self:GetX(), gui.MouseY() - self:GetY() } end)

	local x, y = S(958), S(26)
	local over = self:Zone(x, y, S(78), S(30), function() X2.Panic() end)
	if over then box(x, y, S(78), S(30), t.accent) end
	frame(x, y, S(78), S(30), t.accent)
	text("All off", "x2_text", x + S(39), y + S(6), over and t.on or t.accent, 1)
end

function PANEL:PaintCategories(t)
	local x, y = S(24), S(88)
	local cats = table.Copy(X2.Categories)
	cats[#cats + 1] = "Settings"
	local searching = view.search and view.search ~= ""
	for i, cat in ipairs(cats) do
		local w, h = S(160), S(52)
		local picked = view.cat == cat and not searching
		local over = self:Zone(x, y, w, h, function()
			view.cat = cat
			view.search = ""
			self.search:SetText("")
			surface.PlaySound("ui/buttonclick.wav")
		end)
		if picked then box(x, y, w, h, t.ink) elseif over then box(x, y, w, h, t.ink, 30) end
		frame(x, y, w, h, t.ink, picked and 255 or 90)
		text(cat, "x2_name", x + S(14), y + S(15), picked and t.paper or t.ink)
		local on = X2.CountOn(cat)
		if on > 0 then
			box(x + w - S(34), y + S(15), S(22), S(22), t.accent)
			text(on, "x2_small", x + w - S(23), y + S(18), t.on, 1)
		end
		y = y + h + S(8)
	end
end

function PANEL:PaintModules(t, h)
	local x, top, w = S(200), S(88), S(452)
	local bottom = h - S(24)
	local rows, rowH = self:List(), S(50)
	local key = (view.search ~= "" and view.search) or view.cat
	local most = math.max(0, #rows * rowH - (bottom - top))
	view.goal = math.Clamp((view.scrollKey == key and view.goal or 0), 0, most)
	if view.scrollKey ~= key then view.at = 0 end
	view.scrollKey = key
	view.at = Lerp(math.min(1, FrameTime() * 16), view.at or 0, view.goal)
	if math.abs(view.at - view.goal) < 0.5 then view.at = view.goal end

	local sx, sy = self:LocalToScreen(0, 0)
	render.SetScissorRect(sx + x, sy + top, sx + x + w, sy + bottom, true)
	local current = self:Picked()
	local inside = self.my >= top and self.my < bottom
	for i, m in ipairs(rows) do
		local y = top + (i - 1) * rowH - math.floor(view.at)
		if y + rowH > top and y < bottom then
			local rw = w - (most > 0 and S(14) or 0)
			local over = inside and self:Zone(x, math.max(y, top), rw, math.min(y + rowH - S(6), bottom) - math.max(y, top), function(code)
				view.picked[view.cat] = m.id
				if code == MOUSE_LEFT then
					X2.Toggle(m)
					surface.PlaySound(m.on and "buttons/lightswitch2.wav" or "ui/buttonclick.wav")
				end
			end)
			local bh = rowH - S(6)
			local flash = m.flash and math.max(0, 1 - (RealTime() - m.flash) * 3) or 0
			box(x, y, rw, bh, t.deep, over and 255 or 150)
			if m.on then box(x, y, rw, bh, t.accent, 38) end
			if flash > 0 then box(x, y, rw, bh, t.accent, 160 * flash) end
			frame(x, y, rw, bh, m == current and t.ink or t.ink, m == current and 255 or 60)

			local b = S(18)
			local bx, by = x + S(13), y + (bh - b) / 2
			if m.action then
				for k = 0, b / 2 - 1 do box(bx + S(4) + k, by + k, 1, b - k * 2, t.accent) end
			else
				frame(bx, by, b, b, m.on and t.accent or t.ink, 255, S(2))
				if m.on then box(bx + S(4), by + S(4), b - S(8), b - S(8), t.accent) end
			end

			local tag = 0
			if m.key and m.key ~= KEY_NONE then
				local name = X2.KeyName(m.key)
				surface.SetFont("x2_small")
				tag = surface.GetTextSize(name) + S(14)
				frame(x + rw - tag - S(10), y + S(11), tag, S(22), t.ink, 140)
				text(name, "x2_small", x + rw - tag / 2 - S(10), y + S(14), t.ink, 1)
			end
			text(m.name, "x2_name", x + S(44), y + S(4), m.on and t.accent or t.ink)
			text(fit(m.info, "x2_small", rw - S(66) - tag), "x2_small", x + S(44), y + S(24), t.dim)
		end
	end
	render.SetScissorRect(0, 0, 0, 0, false)
	if #rows == 0 then text("Nothing called that.", "x2_text", x, top, t.dim) end

	if most > 0 then
		local track = bottom - top
		local size = track * track / (track + most)
		local ty = top + (track - size) * view.at / most
		box(x + w - S(6), top, S(6), track, t.deep, 150)
		box(x + w - S(6), ty, S(6), size, t.ink, 200)
		self:Zone(x + w - S(12), top, S(12), track, function()
			self.sliding = function(_, my) view.goal = math.Clamp((my - top - size / 2) / (track - size), 0, 1) * most end
		end)
	end
end

function PANEL:Num(t, x, y, w, name, s, get, put, done)
	text(name, "x2_text", x, y, t.ink)
	text(math.Round(get(), 2) .. s.suffix, "x2_text", x + w, y, t.accent, 2)
	local ly = y + S(38)
	-- Drawn like a ruler.
	for i = 0, 20 do
		local tx = x + math.floor(w * i / 20)
		line(tx, ly, tx, ly - S(i % 10 == 0 and 11 or i % 5 == 0 and 8 or 5), t.ink, i % 5 == 0 and 170 or 90)
	end
	line(x, ly, x + w, ly, t.ink, 200)
	local k = (get() - s.min) / (s.max - s.min)
	box(x, ly, w * k, S(3), t.accent)
	local hx = x + w * k
	box(hx - S(4), ly - S(12), S(8), S(18), t.accent)
	self:Zone(x - S(6), y + S(20), w + S(12), S(28), function()
		self.sliding = function(mx)
			local v = s.min + (s.max - s.min) * math.Clamp((mx - x) / w, 0, 1)
			put(math.Clamp(math.Round(v / s.step) * s.step, s.min, s.max))
		end
		self.slid = done
	end)
	return S(58)
end

function PANEL:Choice(t, x, y, w, name, options, value, put)
	text(name, "x2_text", x, y, t.ink)
	local by, bh, side = y + S(22), S(28), S(28)
	local at = table.KeyFromValue(options, value) or 1
	local function step(d) put(options[(at - 1 + d) % #options + 1]) end
	box(x, by, w, bh, t.deep)
	for _, d in ipairs({ -1, 1 }) do
		local bx = d < 0 and x or x + w - side
		local over = self:Zone(bx, by, side, bh, function() step(d) end)
		if over then box(bx, by, side, bh, t.accent) end
		local c, mid = over and t.on or t.ink, by + bh / 2
		for k = 0, S(6) do box(bx + side / 2 + (d < 0 and -S(3) + k or S(3) - k), mid - k, 1, k * 2 + 1, c) end
	end
	self:Zone(x + side, by, w - side * 2, bh, function(code) step(code == MOUSE_RIGHT and -1 or 1) end)
	frame(x, by, w, bh, t.ink, 140)
	line(x + side, by, x + side, by + bh, t.ink, 140)
	line(x + w - side - 1, by, x + w - side - 1, by + bh, t.ink, 140)
	text(value, "x2_text", x + w / 2, by + S(5), t.ink, 1)
	return S(60)
end

function PANEL:Bool(t, x, y, w, name, value, put)
	local over = self:Zone(x, y, w, S(26), function() put(not value) end)
	text(name, "x2_text", x, y + S(2), over and t.accent or t.ink)
	local b = S(18)
	frame(x + w - b, y + S(3), b, b, value and t.accent or t.ink, 255, S(2))
	if value then box(x + w - b + S(4), y + S(7), b - S(8), b - S(8), t.accent) end
	return S(32)
end

function PANEL:Swatches(t, x, y, w, name, value, put)
	text(name, "x2_text", x, y, t.ink)
	text(value, "x2_text", x + w, y, t.dim, 2)
	local gap = S(4)
	local size = math.floor((w - gap * (#X2.ColorNames - 1)) / #X2.ColorNames)
	for i, c in ipairs(X2.ColorNames) do
		local sx, sy = x + (i - 1) * (size + gap), y + S(24)
		self:Zone(sx, sy, size, size, function() put(c) end)
		if c == "Rainbow" then
			for k = 0, size - 1 do box(sx + k, sy, 1, size, HSVToColor(k / size * 360, 0.8, 1)) end
		else
			box(sx, sy, size, size, X2.Colors[c])
		end
		if c == value then
			frame(sx - S(3), sy - S(3), size + S(6), size + S(6), t.ink, 255, S(2))
		end
	end
	return S(36) + size
end

function PANEL:Key(t, x, y, w, name, id, value, put)
	text(name, "x2_text", x, y + S(5), t.ink)
	local bw = S(130)
	local waiting = X2.Binding and X2.Binding.id == id
	local over = self:Zone(x + w - bw, y, bw, S(28), function(code)
		if code == MOUSE_RIGHT then put(KEY_NONE) return end
		X2.Binding = { id = id, put = put }
		input.StartKeyTrapping()
	end)
	if waiting then box(x + w - bw, y, bw, S(28), t.accent) else box(x + w - bw, y, bw, S(28), t.deep) end
	frame(x + w - bw, y, bw, S(28), t.ink, over and 255 or 140)
	text(waiting and "Press a key" or X2.KeyName(value), "x2_text", x + w - bw / 2, y + S(5), waiting and t.on or t.ink, 1)
	return S(38)
end

local PREVIEWS = {
	esp = { "models/combine_soldier.mdl", Vector(95, 0, 44), Vector(0, 0, 36) }, chams = { "models/combine_soldier.mdl", Vector(95, 0, 44), Vector(0, 0, 36) },
	guns = { "models/weapons/w_physics.mdl", Vector(46, 0, 12), Vector(0, 0, 0) }, hands = { "models/hunter/misc/sphere075x075.mdl", Vector(75, 0, 18), Vector(0, 0, 0) }
}

function PANEL:PaintSettings(t, w, h)
	local x, y, sw = S(676), S(88), S(360)
	local m = self:Picked()
	local shown = PREVIEWS[m and m.id]
	self.preview:SetVisible(shown ~= nil)
	if not m then return end

	text(m.name, "x2_big", x, y - S(2), t.ink)
	y = y + S(30)
	for _, l in ipairs(wrap(m.info, "x2_text", sw)) do
		text(l, "x2_text", x, y, t.dim)
		y = y + S(20)
	end
	y = y + S(12)

	if m.action then
		local over = self:Zone(x, y, sw, S(36), function() X2.Run(m) surface.PlaySound("ui/buttonclick.wav") end)
		box(x, y, sw, S(36), t.accent, over and 255 or 215)
		text("Do it", "x2_name", x + sw / 2, y + S(8), t.on, 1)
		y = y + S(52)
	end

	local function changed()
		X2.Sync(m)
		X2.Save()
	end
	y = y + self:Key(t, x, y, sw, "Key", m.id, m.key, function(k) m.key = k X2.Save() end)

	-- Switches go two to a row, or ESP wouldn't fit.
	local left = true
	for i, s in ipairs(m.settings) do
		local function put(v) m.cfg[s.id] = v if s.type ~= "num" then changed() end end
		if s.type == "bool" then
			local half = (sw - S(28)) / 2
			local wide = surface.GetTextSize(s.name) > half - S(24)
			if wide and not left then y = y + S(32) left = true end
			self:Bool(t, left and x or x + half + S(28), y, wide and sw or half, s.name, m.cfg[s.id], put)
			if wide or not left then y = y + S(32) left = true else left = false end
		else
			if not left then y = y + S(32) left = true end
			if s.type == "num" then
				y = y + self:Num(t, x, y, sw, s.name, s, function() return m.cfg[s.id] end, put, changed)
			elseif s.type == "color" then
				y = y + self:Swatches(t, x, y, sw, s.name, m.cfg[s.id], put)
			else
				y = y + self:Choice(t, x, y, sw, s.name, s.options, m.cfg[s.id], put)
			end
		end
	end
	if not left then y = y + S(32) end

	if shown then
		y = y + S(8)
		local ph = h - S(24) - y
		self.preview:SetVisible(ph > S(110))
		if ph > S(110) then
			box(x, y, sw, ph, t.deep)
			frame(x, y, sw, ph, t.ink, 140)
			self.preview:SetPos(x, y)
			self.preview:SetSize(sw, ph)
			self.preview.module = m
			if self.preview.path ~= shown[1] then
				self.preview.path = shown[1]
				self.preview:SetModel(shown[1])
				self.preview:SetCamPos(shown[2])
				self.preview:SetLookAt(shown[3])
			end
		end
	end
end

function PANEL:PaintOptions(t, w, h)
	self.preview:SetVisible(false)
	local x, y, sw = S(200), S(88), S(452)
	text("Look", "x2_big", x, y - S(2), t.ink)
	y = y + S(38)
	local tw = math.floor((sw - S(8) * (#THEMES - 1)) / #THEMES)
	for i, theme in ipairs(THEMES) do
		local tx = x + (i - 1) * (tw + S(8))
		self:Zone(tx, y, tw, S(84), function() X2.Options.theme = theme.name X2.Save() end)
		box(tx, y, tw, S(56), theme.paper)
		for k = 1, 4 do line(tx + tw * k / 5, y, tx + tw * k / 5, y + S(56), theme.ink, 50) end
		for k = 1, 2 do line(tx, y + S(56) * k / 3, tx + tw, y + S(56) * k / 3, theme.ink, 50) end
		box(tx + S(10), y + S(19), S(18), S(18), theme.accent)
		box(tx + S(34), y + S(26), tw - S(46), S(4), theme.ink)
		frame(tx, y, tw, S(56), theme == t and t.accent or t.ink, 255, theme == t and S(3) or 1)
		text(theme.name, "x2_small", tx + tw / 2, y + S(62), theme == t and t.accent or t.dim, 1)
	end
	y = y + S(106)
	y = y + self:Num(t, x, y, sw, "Menu size", { min = 0.8, max = 1.4, step = 0.05, suffix = "x" }, function() return X2.Options.scale end, function(v) X2.Options.scale = v end, function()
		X2.Save()
		X2.Reopen()
	end)
	y = y + S(12)
	text("Keys", "x2_big", x, y, t.ink)
	y = y + S(38)
	y = y + self:Key(t, x, y, sw, "Open menu", "menu", X2.Options.menuKey, function(k) if k ~= KEY_NONE then X2.Options.menuKey = k X2.Save() end end)
	y = y + self:Key(t, x, y, sw, "Turn everything off", "panic", X2.Options.panicKey, function(k) X2.Options.panicKey = k X2.Save() end)
	text("Right click a key to clear it.", "x2_small", x, y, t.dim)

	x, y, sw = S(676), S(88), S(360)
	text("Friends", "x2_big", x, y - S(2), t.ink)
	y = y + S(38)
	local others = {}
	for _, ply in ipairs(player.GetHumans()) do
		if ply ~= LocalPlayer() then others[#others + 1] = ply end
	end
	local note = not X2.Host and "Only the host can choose who gets this menu." or #others == 0 and "Nobody else is here. Anyone who joins can't use this menu unless you turn it on for them." or "Turn it on for people you want to have this menu."
	for _, l in ipairs(wrap(note, "x2_text", sw)) do
		text(l, "x2_text", x, y, t.dim)
		y = y + S(20)
	end
	y = y + S(10)
	if not X2.Host then return end
	for _, ply in ipairs(others) do
		y = y + self:Bool(t, x, y, sw, fit(ply:Nick(), "x2_text", sw - S(40)), ply:GetNWBool("x2allowed"), function(allow)
			net.Start("x2_grant")
			net.WriteEntity(ply)
			net.WriteBool(allow)
			net.SendToServer()
		end)
		if y > h - S(50) then break end
	end
end

function PANEL:Paint(w, h)
	local t = X2.Theme()
	self.zones = {}
	self.mx, self.my = self:ScreenToLocal(gui.MouseX(), gui.MouseY())
	self:PaintPaper(t, w, h)
	self:PaintHead(t, w)
	self:PaintCategories(t)
	if view.cat == "Settings" and (view.search or "") == "" then
		self:PaintOptions(t, w, h)
	else
		self:PaintModules(t, h)
		self:PaintSettings(t, w, h)
	end
end

function PANEL:Think()
	local bind = X2.Binding
	if bind and bind.held then
		-- Wait until it's let go, or the key you just picked would fire straight away.
		if not input.IsButtonDown(bind.held) then X2.Binding = nil end
	elseif bind then
		local key = input.CheckKeyTrapping()
		if key then
			if key ~= KEY_ESCAPE then bind.put(key) end
			bind.held, bind.id = key, nil
		end
	end
	if not input.IsMouseDown(MOUSE_LEFT) then
		self.drag = nil
		if self.sliding then
			self.sliding = nil
			if self.slid then self.slid() end
			self.slid = nil
		end
	end
	if self.drag then
		view.x, view.y = gui.MouseX() - self.drag[1], gui.MouseY() - self.drag[2]
		self:SetPos(math.Clamp(view.x, 0, math.max(0, ScrW() - self:GetWide())), math.Clamp(view.y, 0, math.max(0, ScrH() - S(80))))
	end
	if self.sliding then self.sliding(self:ScreenToLocal(gui.MouseX(), gui.MouseY())) end
end

function PANEL:OnMousePressed(code)
	if X2.Binding then return end
	self:RequestFocus()
	for i = #self.zones, 1, -1 do
		local z = self.zones[i]
		if self.mx >= z.x and self.mx < z.x + z.w and self.my >= z.y and self.my < z.y + z.h then
			z.click(code)
			if self.sliding then self.sliding(self.mx, self.my) end
			return
		end
	end
end

function PANEL:OnMouseWheeled(delta) view.goal = (view.goal or 0) - delta * S(100) end
function PANEL:OnRemove() X2.Binding = nil end

vgui.Register("X2Menu", PANEL, "EditablePanel")

function X2.ToggleMenu()
	if IsValid(X2.Panel) then X2.Panel:Remove() return end
	if X2.Allowed then X2.Panel = vgui.Create("X2Menu") end
end

function X2.Reopen()
	timer.Simple(0, function()
		if IsValid(X2.Panel) then X2.Panel:Remove() end
		X2.Panel = vgui.Create("X2Menu")
	end)
end

concommand.Add("x2_menu", X2.ToggleMenu)

hook.Add("OnPauseMenuShow", "x2", function()
	if not IsValid(X2.Panel) then return end
	if not X2.Binding then X2.Panel:Remove() end
	return false
end)
