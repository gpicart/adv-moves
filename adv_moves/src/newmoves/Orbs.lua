-- Balls of energy, dark flames and bubbles of slime, painted by the mod
-- pixel by pixel: the games' own sheets have only flat or shiny balls.
-- Orbs.draw(kind) is the `draw` of a Flight.step with sprites Orbs.SIZE
-- wide: "energy", "flame" or "slime".
local Orbs = { SIZE = 48 }

local SIZE, FRAMES, EVERY = Orbs.SIZE, 4, 4  -- pictures of a ball, and frames each one stays

local function mix(a, b, t)
  return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

-- Blotches that slide over the ball as `turn` goes from 0 to 1.
local function blotch(x, y, turn)
  local a = turn * 2 * math.pi
  return math.sin(x * 5.2 + a) + math.sin(y * 6.1 - a) + math.sin((x + y) * 3.7 + 1.3)
end

-- How near (x, y) is to a loop of light tilted by `tilt`: 1 on it.
local function loop(x, y, tilt, wide, tall)
  local c, s = math.cos(tilt), math.sin(tilt)
  local u, v = (x * c + y * s) / wide, (y * c - x * s) / tall
  return math.max(0, 1 - math.abs(math.sqrt(u * u + v * v) - 1) * 9)
end

-- Each paints one pixel: x, y and r (from the middle, 1 = the rim) and the
-- turn; answers the color, 0 to 1, and how solid it is, or nothing.
local PAINT = {}

-- See-through green with darker patches, a white heart and loops of light.
function PAINT.energy(x, y, r, turn)
  local color = blotch(x, y, turn) > 0.5 and { 0.24, 0.62, 0.42 } or { 0.62, 0.86, 0.38 }
  if r > 0.9 then color = { 0.74, 0.95, 0.5 } end
  local heart = math.max(0, 1 - r / 0.72)
  color = mix(color, { 0.92, 1, 0.55 }, math.min(1, heart * 1.7))
  color = mix(color, { 1, 1, 0.95 }, math.max(0, heart * 2.4 - 1.1))
  local tilt = turn * math.pi / 2
  local light = math.max(loop(x, y, 0.5 + tilt, 0.75, 0.24), loop(x, y, 2.3 + tilt, 0.62, 0.3))
  return mix(color, { 0.97, 1, 0.9 }, light * 0.85), 0.8 + heart * 0.2
end

-- The tongues of a flame: where each is rooted, how wide, and its tip.
local TONGUES = {
  { x = 0, wide = 0.56, tipX = 0.1, tipY = -0.98, phase = 0 },
  { x = -0.36, wide = 0.3, tipX = -0.74, tipY = -0.34, phase = 2 },
  { x = 0.36, wide = 0.3, tipX = 0.72, tipY = -0.5, phase = 4 },
}
local ROOT = 0.4  -- how far down the tongues start; under it, a round foot

-- How deep in the flame (x, y) is: 0 at its edge, 1 in the middle.
local function depthInFlame(x, y, turn)
  local foot = 1 - math.sqrt((x / 0.62) ^ 2 + ((y - ROOT) / 0.52) ^ 2)
  local deepest = foot
  for _, tongue in ipairs(TONGUES) do
    local flicker = math.sin(turn * 2 * math.pi + tongue.phase)
    local up = (ROOT - y) / (ROOT - tongue.tipY - 0.12 * flicker)
    if up >= 0 and up < 1 then
      local middle = tongue.x + (tongue.tipX - tongue.x) * up ^ 2.4 + 0.12 * flicker * math.sin(up * math.pi)
      deepest = math.max(deepest, 1 - math.abs(x - middle) / (tongue.wide * (1 - up) ^ 0.8))
    end
  end
  return deepest
end

-- A little flame licking up: dusky violet, darker and redder at its edge.
function PAINT.flame(x, y, _, turn)
  local depth = depthInFlame(x, y, turn)
  if depth <= 0 then return nil end
  if depth < 0.24 then return { 0.19, 0.06, 0.18 }, 0.95 end
  if depth < 0.62 then return { 0.38, 0.17, 0.37 }, 0.93 end
  return { 0.44, 0.36, 0.53 }, 0.92
end

-- A bubble of slime: dark rim, teal on one side and a pink glint.
function PAINT.slime(x, y, r)
  if (x - 0.42) ^ 2 + (y + 0.45) ^ 2 < 0.035 then return { 0.86, 0.42, 0.62 }, 1 end
  if r > 0.92 then return { 0.2, 0.2, 0.36 }, 1 end
  local teal = math.max(0, math.min(1, -x * 1.1 + r - 0.55))
  local color = mix({ 0.46, 0.36, 0.62 }, { 0.16, 0.5, 0.58 }, teal)
  return mix(color, { 0.27, 0.22, 0.44 }, math.max(0, r - 0.55) * 1.4), 0.86
end

local function paintBall(kind, turn)
  local data, half = love.image.newImageData(SIZE, SIZE), SIZE / 2
  data:mapPixel(function(px, py)
    local x, y = (px + 0.5 - half) / half, (py + 0.5 - half) / half
    local r = math.sqrt(x * x + y * y)
    if r > 1 then return 0, 0, 0, 0 end
    local color, solid = PAINT[kind](x, y, r, turn)
    if not color then return 0, 0, 0, 0 end
    return color[1], color[2], color[3], solid
  end)
  local image = love.graphics.newImage(data)
  image:setFilter("nearest", "nearest")
  return image
end

local pictures = {}  -- kind -> its images, painted the first time it shows

local function picture(kind, age)
  if not pictures[kind] then
    pictures[kind] = {}
    for i = 1, FRAMES do pictures[kind][i] = paintBall(kind, (i - 1) / FRAMES) end
  end
  return pictures[kind][math.floor(math.max(0, age) / EVERY) % FRAMES + 1]
end

function Orbs.draw(kind)
  return function(sprite)
    if sprite.visible == false then return end
    love.graphics.setColor(1, 1, 1, sprite.alpha)
    love.graphics.draw(picture(kind, sprite.age), math.floor(sprite.x + 0.5), math.floor(sprite.y + 0.5),
      0, sprite.scaleX, sprite.scaleY, SIZE / 2, SIZE / 2)
    love.graphics.setColor(1, 1, 1, 1)
  end
end

return Orbs
