local Draw = { width = 1920, height = 1080 }
local root, tree, canvas, art
local classes = {}
local SHOWN, CLICKABLE, GONE = 3, 0, 1

local function class(name)
    classes[name] = classes[name] or StaticFindObject("/Script/UMG." .. name)
    return classes[name]
end

local Element = {}
Element.__index = Element

local function add(kind, z)
    local widget = StaticConstructObject(class(kind), tree)
    local slot = canvas:AddChildToCanvas(widget)
    slot:SetZOrder(z)
    widget:SetVisibility(GONE)
    return setmetatable({ widget = widget, slot = slot, visible = false, whenShown = SHOWN }, Element)
end

function Element:show(visible)
    if self.visible ~= visible then
        self.visible = visible
        self.widget:SetVisibility(visible and self.whenShown or GONE)
    end
    return self
end

function Element:place(x, y, w, h)
    x, y = math.floor(x * 2 + 0.5) / 2, math.floor(y * 2 + 0.5) / 2
    if x ~= self.x or y ~= self.y then
        self.x, self.y = x, y
        self.slot:SetPosition({ X = x, Y = y })
    end
    if w and (w ~= self.w or h ~= self.h) then
        self.w, self.h = w, h
        self.slot:SetSize({ X = w, Y = h })
    end
    return self:show(true)
end

function Element:color(r, g, b, a)
    local key = r * 1000003 + g * 10007 + b * 101 + a
    if key ~= self.colorKey then
        self.colorKey = key
        local color = { R = r, G = g, B = b, A = a }
        if self.isText then
            self.widget:SetColorAndOpacity({ SpecifiedColor = color, ColorUseRule = 0 })
        else
            self.widget:SetColorAndOpacity(color)
        end
    end
    return self
end

function Element:line(x1, y1, x2, y2, thickness)
    local dx, dy = x2 - x1, y2 - y1
    local angle = math.floor(math.deg(math.atan(dy, dx)) * 4 + 0.5) / 4
    if angle ~= self.angle then
        self.angle = angle
        self.widget:SetRenderTransformAngle(angle)
    end
    return self:place(x1, y1 - thickness / 2, math.floor(math.sqrt(dx * dx + dy * dy) + 0.5), thickness)
end

function Element:text(value)
    if value ~= self.value then
        self.value = value
        self.widget:SetText(FText(value))
    end
    return self
end

function Draw.image(name, z)
    local element = add("Image", z)
    if art[name] then element.widget:SetBrushFromTexture(art[name], false) end
    return element
end

function Element:size(points)
    if points ~= self.points then
        self.points = points
        self.widget:SetFont({ FontObject = self.font.FontObject, TypefaceFontName = self.font.TypefaceFontName, Size = points })
    end
    return self
end

function Draw.rect(z)
    return Draw.image("pixel", z)
end

function Draw.stroke(z)
    local element = Draw.image("pixel", z)
    element.widget:SetRenderTransformPivot({ X = 0, Y = 0.5 })
    return element
end

-- align: 0 left, 0.5 centre, 1 right
function Draw.label(size, z, align)
    local element = add("TextBlock", z)
    element.isText = true
    local font = element.widget.Font
    if not font.FontObject:IsValid() then
        for _, other in pairs(FindAllOf("TextBlock") or {}) do
            if other:IsValid() and other.Font.FontObject:IsValid() then
                font = other.Font
                break
            end
        end
    end
    element.font = { FontObject = font.FontObject, TypefaceFontName = font.TypefaceFontName }
    element:size(size)
    element.widget:SetShadowOffset({ X = 1, Y = 1 })
    element.widget:SetShadowColorAndOpacity({ R = 0, G = 0, B = 0, A = 0.7 })
    element.slot:SetAutoSize(true)
    if align then element.slot:SetAlignment({ X = align, Y = 0 }) end
    return element
end

function Draw.button(z)
    local element = add("Button", z)
    element.whenShown = CLICKABLE
    element.widget:SetBackgroundColor({ R = 0, G = 0, B = 0, A = 0 })
    return element
end

function Draw.slider(z)
    local element = add("Slider", z)
    element.whenShown = CLICKABLE
    element.widget:SetSliderBarColor({ R = 0, G = 0, B = 0, A = 0 })
    element.widget:SetSliderHandleColor({ R = 0, G = 0, B = 0, A = 0 })
    return element
end

function Draw.measure(controller)
    local layout = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    local size, scale = layout:GetViewportSize(controller), layout:GetViewportScale(controller)
    if scale > 0 and size.X > 0 then
        Draw.width, Draw.height = size.X / scale, size.Y / scale
    end
end

function Draw.open(controller, folder)
    root = StaticConstructObject(class("UserWidget"), controller)
    tree = StaticConstructObject(class("WidgetTree"), root)
    root.WidgetTree = tree
    canvas = StaticConstructObject(class("CanvasPanel"), tree)
    tree.RootWidget = canvas
    root:SetOwningPlayer(controller)
    root:AddToViewport(9000)
    root:SetVisibility(4)
    Draw.root = root
    Draw.measure(controller)

    art = {}
    Draw.loader(StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary"))
    Draw.folder = folder
    for _, name in ipairs({ "pixel", "dot", "black", "white", "logo" }) do
        local ok, texture = pcall(function() return Draw.loader():ImportFileAsTexture2D(controller, folder .. "art/" .. name .. ".png") end)
        if ok and texture and texture:IsValid() then
            art[name] = texture
            -- A hidden image holding the texture stops the game from cleaning it up.
            Draw.image(name, 0)
        end
    end
end

function Draw.artLoaded()
    local names = {}
    for name in pairs(art) do names[#names + 1] = name end
    return table.concat(names, " ")
end

local loader
function Draw.loader(object)
    loader = object or loader
    return loader
end

function Draw.load(path)
    local file = io.open(path, "rb")
    if not file then return end
    file:close()
    if art[path] and art[path]:IsValid() then return art[path] end
    local image = loader:ImportFileAsTexture2D(Draw.root:GetOwningPlayer(), path)
    if not image or not image:IsValid() then return end
    art[path] = image
    Draw.image(path, 0)
    return image
end

function Draw.texture(name)
    return Draw.load(Draw.folder .. "art/" .. name .. ".png")
end

function Draw.alive()
    return root ~= nil and root:IsValid()
end

return Draw
