-- Power Gem's stones and their light, drawn pixel by pixel (Ink.lua): three
-- cut gems rise over the user and each shoots a ray of its colour.
local Ink = require((...):gsub("GemLight$", "Ink"))
local GemLight = {}

local NAME = "AdvMovesGemLight"
GemLight.RISE, GemLight.SHOOT, GemLight.RAY = 10, 28, 30  -- frames up, the ray's first, and its length
local FLIGHT, FADE = 5, 7
-- Its place from the user's middle, x towards the target, where its ray
-- lands from the target's, and its colours: dark, plain, light.
local GEMS = {
  { -26, -21, -8, 8, { 0.42, 0, 0.1 }, { 0.92, 0.1, 0.24 }, { 1, 0.62, 0.66 } },
  { 2, -25, 0, -10, { 0, 0.3, 0.14 }, { 0.1, 0.78, 0.36 }, { 0.68, 1, 0.76 } },
  { 30, -17, 10, 4, { 0.03, 0.1, 0.48 }, { 0.16, 0.42, 0.98 }, { 0.66, 0.86, 1 } },
}
local WHITE = { 1, 1, 1 }
local OUTLINE = { -6, -9, 6, -9, 11, -3, 0, 12, -11, -3 }

-- A brilliant: a table above, its crown, and facets down to the point.
local function gem(out, x, y, colors, size, light)
  Ink.fill(out, x, y, 13 * size, 13 * size, function(px, py)
    local u, v = px / size, py / size
    if not Ink.inside(OUTLINE, u, v) then return nil end
    local function out1(a, b) return not Ink.inside(OUTLINE, u + a, v + b) end
    if out1(1.3, 0) or out1(-1.3, 0) or out1(0, 1.3) or out1(0, -1.3) then return colors[5] end
    if light then return math.abs(u) + math.abs(v) < 7 and WHITE or colors[7] end
    if math.abs(v + 3) < 0.6 then return WHITE end
    if v < -3 then return math.abs(u) < 4 and colors[7] or u < 0 and WHITE or colors[6] end
    local slope = u / (12 - v)
    return slope < -0.32 and colors[7] or slope < 0.05 and colors[6] or slope < 0.4 and colors[7] or colors[5]
  end)
end

local function cross(out, x, y, reach)
  for i = -reach, reach do
    out[#out + 1] = { math.floor(x) + i, math.floor(y), WHITE }
    out[#out + 1] = { math.floor(x), math.floor(y) + i, WHITE }
  end
end

local function ray(out, own, way, dx, dy, age)
  local x, y, tx, ty = own[1] * way, own[2], dx + own[3] * way, dy + own[4]
  local front, thin = math.min(1, (age + 1) / FLIGHT), math.min(1, (GemLight.RAY - age) / FADE)
  Ink.line(out, x, y, x + (tx - x) * front, y + (ty - y) * front, function(part)
    return (2.6 + 2.6 * part + 0.8 * math.sin(age * 1.9 + part * 9)) * thin
  end, function(d, side, wide)
    local depth = wide - math.abs(side)
    if (d - age * 9) % 37 < 3 and depth > 0.6 then return WHITE end  -- glints run along it
    return depth < 1.2 and own[6] or depth < 2.4 and own[7] or WHITE
  end)
end

function GemLight.pixelsAt(frame, dx, dy)
  if frame >= GemLight.SHOOT + GemLight.RAY then return nil end
  local out, way, shot = {}, dx < 0 and -1 or 1, frame - GemLight.SHOOT
  for _, own in ipairs(GEMS) do
    if shot >= 0 then ray(out, own, way, dx, dy, shot) end
  end
  for i, own in ipairs(GEMS) do
    local up = Ink.eased((frame - (i - 1) * 2) / GemLight.RISE)
    local size = up * math.min(1, (GemLight.RAY - shot) / FADE)
    if size > 0.15 then
      local x, y = own[1] * way, own[2] + 24 * (1 - up) + math.sin(frame * 0.2 + i * 2) * 1.5
      gem(out, x, y, own, size, shot >= 0 and shot % 6 < 3)
      local reach = ({ 3, 7, 11, 7, 3 })[frame - 12 - i * 4 + 1]
      if reach then cross(out, x - 4, y - 5, reach) end
    end
  end
  return out
end

function GemLight.install() Ink.install(NAME, GemLight.pixelsAt) end
function GemLight.step() return Ink.step(NAME) end

return GemLight
