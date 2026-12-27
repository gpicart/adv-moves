-- Things drawn by us, not from a sheet, so they are sharp at any size:
-- each function gives the `draw` of a Flight.step.  Colours are
-- { r, g, b }, each 0 to 1.
local Shapes = {}

local function pale(color, t)
  return color[1] + (1 - color[1]) * t, color[2] + (1 - color[2]) * t, color[3] + (1 - color[3]) * t
end

-- Runs paint(radius) with the sprite's middle as 0, 0 and its turn applied;
-- the radius is half the step's `w` at its size.
local function at(sprite, paint)
  love.graphics.push()
  love.graphics.translate(sprite.x, sprite.y)
  love.graphics.rotate(sprite.rotation)
  paint(sprite._baseW / 2 * sprite.scaleX)
  love.graphics.pop()
  love.graphics.setColor(1, 1, 1, 1)
end

-- A stone's corners: angle in turns and distance, one row for each stone.
local STONES = {
  { { 0, 0.95 }, { 0.14, 0.8 }, { 0.3, 1 }, { 0.5, 0.75 }, { 0.62, 0.95 }, { 0.82, 0.85 } },
  { { 0.05, 0.8 }, { 0.2, 1 }, { 0.41, 0.8 }, { 0.55, 1 }, { 0.75, 0.8 }, { 0.9, 1 } },
  { { 0, 1 }, { 0.18, 0.75 }, { 0.35, 0.9 }, { 0.52, 1 }, { 0.7, 0.75 }, { 0.86, 0.9 } },
}

local function facet(a, b, color, turn)
  local middle = (a[1] + b[1]) / 2 * 2 * math.pi + turn
  local light = 0.5 + 0.5 * math.cos(middle + math.pi * 0.7)  -- it comes from above on the left
  if light > 0.5 then
    love.graphics.setColor(pale(color, (light - 0.5) * 1.3))
  else
    local dark = 0.35 + light * 1.3
    love.graphics.setColor(color[1] * dark, color[2] * dark, color[3] * dark)
  end
end

local function ring(points, size)
  local out = {}
  for _, p in ipairs(points) do out[#out + 1], out[#out + 2] = p[1] * size, p[2] * size end
  return out
end

local function paintStone(corners, color, radius, turn)
  local points = {}
  for i, corner in ipairs(corners) do
    local angle = corner[1] * 2 * math.pi
    points[i] = { radius * corner[2] * math.cos(angle), radius * corner[2] * math.sin(angle) }
  end
  for i, p in ipairs(points) do
    local j = i % #points + 1
    local q = points[j]
    facet(corners[i], { corners[j][1] + (j == 1 and 1 or 0) }, color, turn)
    love.graphics.polygon("fill", p[1], p[2], q[1], q[2], q[1] * 0.4, q[2] * 0.4, p[1] * 0.4, p[2] * 0.4)
  end
  love.graphics.setColor(pale(color, 0.55))
  love.graphics.polygon("fill", ring(points, 0.4))
  love.graphics.setColor(color[1] * 0.25, color[2] * 0.25, color[3] * 0.25)
  love.graphics.polygon("line", ring(points, 1))
end

-- A cut stone with its faces lit from above; which = any number, for its shape.
function Shapes.stone(color, which)
  return function(sprite)
    at(sprite, function(radius) paintStone(STONES[which % #STONES + 1], color, radius, sprite.rotation) end)
  end
end

-- A soft puff of light with a loose curl round it; `turn` is where the curl
-- starts, in radians.
function Shapes.puff(color, turn)
  return function(sprite)
    at(sprite, function(radius)
      for _, row in ipairs({ { 1, 0, 0.16 }, { 0.75, 0.35, 0.25 }, { 0.45, 0.85, 0.6 } }) do
        local r, g, b = pale(color, row[2])
        love.graphics.setColor(r, g, b, row[3] * sprite.alpha)
        love.graphics.circle("fill", 0, 0, radius * row[1])
      end
      local r, g, b = pale(color, 0.7)
      love.graphics.setColor(r, g, b, 0.6 * sprite.alpha)
      local start = turn + sprite.age * 0.3
      love.graphics.arc("line", "open", 0, 0, radius * 1.1, start, start + 1.8)
    end)
  end
end

return Shapes
