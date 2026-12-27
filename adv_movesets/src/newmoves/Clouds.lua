-- Clouds of dust as a comic draws them: round puffs with one line round them
-- all.  Each function gives the `draw` of a Flight.step.
local Clouds = {}

-- Puffs { x, y, radius } at the sprite: the outline of all, then their
-- colour, then the light from above.  colors: { line =, body =, light = },
-- each { r, g, b } 0 to 1.
local function paint(sprite, puffs, colors)
  local g = love.graphics
  local function layer(color, dx, dy, size, more)
    g.setColor(color)
    for _, puff in ipairs(puffs) do
      local radius = puff[3] * size + more
      if puff[3] > 0.5 then
        g.circle("fill", sprite.x + puff[1] + dx * puff[3], sprite.y + puff[2] + dy * puff[3], radius)
      end
    end
  end
  layer(colors.line, 0, 0, 1, 1.4)
  layer(colors.body, 0, 0, 1, 0)
  layer(colors.light, -0.12, -0.2, 0.68, 0)
  g.setColor(1, 1, 1, 1)
end

-- How big it is at its age: it swells in `grow` frames and is gone in `go`.
local function swell(sprite, grow, go)
  local age, frames = math.max(0, sprite.age), sprite._op.path.frames
  return math.max(0, math.min(1, (age + 1) / grow, (frames - age) / go))
end

local BRAWL = { { 0, 2, 19 }, { -22, 4, 15 }, { 22, 2, 15 }, { -13, -14, 15 }, { 12, -16, 14 }, { -14, 18, 14 },
  { 14, 17, 15 }, { -33, 12, 10 }, { 33, 11, 10 }, { 0, -22, 11 }, { -28, -8, 10 }, { 28, -11, 10 } }

-- The cloud of a scuffle: its puffs jump about while it lasts.
function Clouds.brawl(colors)
  return function(sprite)
    local size, beat = swell(sprite, 7, 9), math.floor(sprite.age / 4)
    local puffs = {}
    for i, puff in ipairs(BRAWL) do
      local jump = beat * 2.4 + i * 1.7
      puffs[i] = { (puff[1] + math.cos(jump) * 4) * size, (puff[2] + math.sin(jump * 1.3) * 3) * size,
        puff[3] * size * (1 + 0.16 * math.sin(jump * 2.1)) }
    end
    paint(sprite, puffs, colors)
  end
end

local DUST = { { 0, 0, 9 }, { -10, 2, 7 }, { 10, 2, 7 }, { -4, -8, 6 }, { 6, -7, 5 } }

-- Dust thrown up from the ground: it opens and breaks up into its puffs.
function Clouds.dust(colors)
  return function(sprite)
    local size, t = swell(sprite, 4, 9), math.max(0, sprite.age / sprite._op.path.frames)
    local puffs = {}
    for i, puff in ipairs(DUST) do
      local open = (0.6 + 1.1 * t) * sprite.scaleX
      puffs[i] = { puff[1] * open, (puff[2] - 9 * t) * open, puff[3] * size * sprite.scaleX }
    end
    paint(sprite, puffs, colors)
  end
end

return Clouds
