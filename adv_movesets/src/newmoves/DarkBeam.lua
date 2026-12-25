-- Dark Pulse's ray: a violet beam that widens on its way to the foe, with
-- dark loops running down it and a white glow where it leaves the user.
-- DarkBeam.draw is the `draw` of a Flight.step that goes from the mouth to
-- the foe: only its two ends and its age count.
local DarkBeam = {}

local GROW, FADE = 9, 10          -- frames it takes to reach the foe, and to thin out
local NARROW, WIDE = 5, 17        -- half its width, at the user and at the foe
local LOOPS, SPEED = 7, 0.022     -- dark loops on it, and how far they run a frame

-- { part of the width, color }, from the edge in.
local LAYERS = {
  { 1.15, { 0.42, 0.06, 0.55, 0.55 } }, { 0.95, { 0.62, 0.12, 0.74, 0.9 } },
  { 0.66, { 0.8, 0.22, 0.88, 0.9 } }, { 0.3, { 0.95, 0.5, 1, 0.85 } },
}

-- Half the width at `t` (0 at the user, 1 at the foe), with a ripple.
local function halfWidth(t, age)
  return NARROW + (WIDE - NARROW) * t + 1.3 * math.sin(t * 19 - age * 0.9)
end

-- One layer, along x from 0 to `reach` pixels of `length`.
local function layer(row, length, reach, age, thick)
  love.graphics.setColor(row[2])
  for x = 0, reach - 1, 4 do
    local a = halfWidth(x / length, age) * row[1] * thick
    local b = halfWidth((x + 4) / length, age) * row[1] * thick
    love.graphics.polygon("fill", x, -a, x + 4, -b, x + 4, b, x, a)
  end
  love.graphics.circle("fill", reach, 0, halfWidth(reach / length, age) * row[1] * thick)
end

-- Tilted ovals that cross each other, larger the farther they are.
local function loops(length, reach, age, thick)
  love.graphics.setColor(0.17, 0.02, 0.25, 0.95)
  love.graphics.setLineWidth(2)
  for i = 1, LOOPS do
    local t = (i / LOOPS + age * SPEED) % 1
    if t * length < reach then
      local half = halfWidth(t, age) * thick
      love.graphics.push()
      love.graphics.translate(t * length, 0)
      love.graphics.rotate((i % 2 == 0 and 0.75 or -0.75) + 0.2 * math.sin(age * 0.2 + i))
      love.graphics.ellipse("line", 0, 0, half * 1.25, half * 0.55)
      love.graphics.pop()
    end
  end
  love.graphics.setLineWidth(1)
end

local function glow(age, thick)
  local radius = (7 + 1.5 * math.sin(age * 0.8)) * thick
  love.graphics.setColor(1, 0.55, 1, 0.6)
  love.graphics.circle("fill", 0, 0, radius * 1.5)
  love.graphics.setColor(1, 0.95, 1, 1)
  love.graphics.circle("fill", 0, 0, radius * 0.85)
end

function DarkBeam.draw(sprite)
  if sprite.visible == false then return end
  local dx, dy = sprite.x1 - sprite.x0, sprite.y1 - sprite.y0
  local length, age = math.sqrt(dx * dx + dy * dy), sprite.age
  local reach = length * math.min(1, age / GROW)
  local thick = math.max(0, math.min(1, (sprite._op.path.frames - age) / FADE))
  love.graphics.push()
  love.graphics.translate(math.floor(sprite.x0), math.floor(sprite.y0))
  love.graphics.rotate(math.atan2(dy, dx))
  for _, row in ipairs(LAYERS) do layer(row, length, reach, age, thick) end
  loops(length, reach, age, thick)
  glow(age, thick)
  love.graphics.pop()
  love.graphics.setColor(1, 1, 1, 1)
end

return DarkBeam
