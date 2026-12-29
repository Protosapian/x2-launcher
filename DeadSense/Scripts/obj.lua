local MAX_TRIANGLES = 20000

-- Reads an .obj and returns it standing on the ground, 180 units tall, facing forward.
return function(path)
    local file = io.open(path, "r")
    if not file then return nil, "can't open " .. path end
    local spots, coords, faces = {}, {}, {}
    local total = 0
    for line in file:lines() do
        local kind, rest = line:match("^%s*(%a+)%s+(.*)$")
        if kind == "v" then
            local x, y, z = rest:match("(%S+)%s+(%S+)%s+(%S+)")
            spots[#spots + 1] = { tonumber(z) or 0, -(tonumber(x) or 0), tonumber(y) or 0 }
        elseif kind == "vt" then
            local u, v = rest:match("(%S+)%s+(%S+)")
            coords[#coords + 1] = { tonumber(u) or 0, 1 - (tonumber(v) or 0) }
        elseif kind == "f" then
            local corners = {}
            for corner in rest:gmatch("%S+") do
                local a, b = corner:match("^(%-?%d+)/?(%-?%d*)")
                a, b = tonumber(a), tonumber(b)
                if a then corners[#corners + 1] = { a < 0 and #spots + 1 + a or a, b and b < 0 and #coords + 1 + b or b or 0 } end
            end
            for i = 2, #corners - 1 do faces[#faces + 1] = { corners[1], corners[i], corners[i + 1] } end
            total = #faces
            if total > MAX_TRIANGLES then break end
        end
    end
    file:close()
    if total == 0 then return nil, "no shapes in that file" end
    if total > MAX_TRIANGLES then return nil, "too detailed, keep it under " .. MAX_TRIANGLES .. " triangles" end

    local low, high = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
    for _, spot in ipairs(spots) do
        for i = 1, 3 do low[i], high[i] = math.min(low[i], spot[i]), math.max(high[i], spot[i]) end
    end
    local scale = 180 / math.max(high[3] - low[3], (high[1] - low[1]) / 2, (high[2] - low[2]) / 2, 0.0001)
    local middleX, middleY = (low[1] + high[1]) / 2, (low[2] + high[2]) / 2

    local model = { vertices = {}, triangles = {}, normals = {}, uvs = {}, count = total }
    for _, face in ipairs(faces) do
        local p = {}
        for i = 1, 3 do
            local spot = spots[face[i][1]]
            if not spot then return nil, "the file is broken" end
            p[i] = { X = (spot[1] - middleX) * scale, Y = (spot[2] - middleY) * scale, Z = (spot[3] - low[3]) * scale }
        end
        local ax, ay, az = p[3].X - p[1].X, p[3].Y - p[1].Y, p[3].Z - p[1].Z
        local bx, by, bz = p[2].X - p[1].X, p[2].Y - p[1].Y, p[2].Z - p[1].Z
        local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
        local length = math.max(math.sqrt(nx * nx + ny * ny + nz * nz), 1e-9)
        local normal = { X = nx / length, Y = ny / length, Z = nz / length }
        for i = 1, 3 do
            local uv = coords[face[i][2]] or { 0, 0 }
            local n = #model.vertices + 1
            model.vertices[n], model.normals[n], model.uvs[n] = p[i], normal, { X = uv[1], Y = uv[2] }
            model.triangles[n] = n - 1
        end
    end
    return model
end
