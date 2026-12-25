-- A ball of energy: see-through, white hot in the middle, with threads of
-- light turning inside and sparks round it.  EnergyBall.draw(color) is the
-- `draw` of a Flight.step; color = { r, g, b }, each 0 to 1.
local EnergyBall = {}

local THREADS, SPARKS = 4, 6

local function pale(color, t)
  return color[1] + (1 - color[1]) * t, color[2] + (1 - color[2]) * t, color[3] + (1 - color[3]) * t
end

-- { radius, how pale, alpha }, from the outside in; the ball's radius is 1.
local LAYERS = {
  { 1.18, 0.2, 0.22 }, { 1, 0, 0.5 }, { 0.8, 0.1, 0.4 }, { 0.6, 0.45, 0.5 }, { 0.36, 1, 0.9 },
}

local function layer(color, alpha, radius, row)
  local r, g, b = pale(color, row[2])
  love.graphics.setColor(r, g, b, row[3] * alpha)
  love.graphics.circle("fill", 0, 0, radius * row[1])
end

-- Loops of light, each off the middle, of its own size and turning its own way.
local function thread(i, radius, age)
  love.graphics.push()
  love.graphics.rotate(i * 1.7 + age * (i % 2 == 0 and 0.06 or -0.045))
  love.graphics.ellipse("line", radius * 0.22, 0, radius * (0.42 + 0.08 * i),
    radius * math.abs(math.sin(age * 0.08 + i)) * 0.4)
  love.graphics.pop()
end

local function spark(i, radius, age)
  local angle = i * 2 * math.pi / SPARKS - age * 0.12
  local far = radius * (0.75 + 0.35 * math.sin(age * 0.2 + i * 2))
  love.graphics.rectangle("fill", math.floor(far * math.cos(angle)), math.floor(far * math.sin(angle)), 2, 2)
end

function EnergyBall.draw(color)
  return function(sprite)
    local age, alpha = sprite.age, sprite.alpha
    local radius = sprite._baseW / 2 * sprite.scaleX * (1 + 0.05 * math.sin(age * 0.7))
    love.graphics.push()
    love.graphics.translate(sprite.x, sprite.y)
    for _, row in ipairs(LAYERS) do layer(color, alpha, radius, row) end
    local r, g, b = pale(color, 0.7)
    love.graphics.setColor(r, g, b, 0.85 * alpha)
    love.graphics.circle("line", 0, 0, radius)
    for i = 1, THREADS do thread(i, radius, age) end
    for i = 1, SPARKS do spark(i, radius, age) end
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
  end
end

return EnergyBall
