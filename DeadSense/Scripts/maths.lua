local M = {}
local rad, deg, sin, cos, tan, sqrt, atan = math.rad, math.deg, math.sin, math.cos, math.tan, math.sqrt, math.atan

function M.camera(location, rotation, fov, width, height)
    local p, y, r = rad(rotation.Pitch), rad(rotation.Yaw), rad(rotation.Roll)
    local sp, cp, sy, cy, sr, cr = sin(p), cos(p), sin(y), cos(y), sin(r), cos(r)
    return {
        x = location.X, y = location.Y, z = location.Z,
        pitch = rotation.Pitch, yaw = rotation.Yaw,
        fx = cp * cy, fy = cp * sy, fz = sp,
        rx = sr * sp * cy - cr * sy, ry = sr * sp * sy + cr * cy, rz = -sr * cp,
        ux = -(cr * sp * cy + sr * sy), uy = cy * sr - cr * sp * sy, uz = cr * cp,
        width = width, height = height, scale = width / 2 / tan(rad(fov) / 2)
    }
end

function M.project(cam, x, y, z)
    local dx, dy, dz = x - cam.x, y - cam.y, z - cam.z
    local depth = dx * cam.fx + dy * cam.fy + dz * cam.fz
    if depth < 10 then return end
    return cam.width / 2 + (dx * cam.rx + dy * cam.ry + dz * cam.rz) / depth * cam.scale,
        cam.height / 2 - (dx * cam.ux + dy * cam.uy + dz * cam.uz) / depth * cam.scale
end

function M.angles(cam, x, y, z)
    local dx, dy, dz = x - cam.x, y - cam.y, z - cam.z
    return deg(atan(dz, sqrt(dx * dx + dy * dy))), deg(atan(dy, dx))
end

function M.wrap(angle)
    return (angle + 180) % 360 - 180
end

return M
