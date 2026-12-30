-- Liquidation's water (WaterShapes.lua draws it): it climbs round the user
-- until it is a ball of water with the user inside, which leaps, comes down
-- on the target and bursts there in a crown of water over a ring on the
-- ground.
local WaterShapes = require((...):gsub("Liquidation$", "WaterShapes"))
local AquaJet = require((...):gsub("Liquidation$", "AquaJet"))
local Liquidation = {}

local BALL, CROWN, RING = "AdvMovesLiquidBall", "AdvMovesLiquidCrown", "AdvMovesLiquidRing"

local LARGE, SMALL = 37, 29  -- the ball's radius round the user, and as it lands
local FILL = 30              -- the frames the water takes to cover the user
Liquidation.CHARGE = 38      -- and those before it leaps
Liquidation.FLIGHT = 17      -- the leap's
local HIGH = 38              -- how far the leap rises over a straight line
local TRAIL = 100            -- pixels of water it leaves behind
local LOW = 6                -- a back picture's middle is this much lower

-- See-through inside, so that the user is seen in it.
local WATER = {
  foam = { 1, 1, 1, 0.95 }, light = { 0.66, 0.89, 1, 0.8 }, water = { 0.25, 0.6, 0.97, 0.64 },
  deep = { 0.09, 0.36, 0.83, 0.64 }, edge = { 0.04, 0.2, 0.58 },
}

-- The ball's colour at x, y of its middle, `turn` pixels turned, `depth`
-- pixels inside its edge: bands of light run round it as on a globe.
local function ballColor(x, y, radius, turn, depth)
  if depth < 1.6 then return WATER.edge end
  local shine = ((x + radius * 0.38) / 7) ^ 2 + ((y + radius * 0.5) / 4) ^ 2
  if shine < 1 then return WATER.foam end
  local round = math.asin(math.max(-1, math.min(1, x / math.sqrt(radius * radius - y * y)))) * radius
  local streak = WaterShapes.noise((round + turn) * 0.07, (y + x * 0.35) * 0.2) - y / radius * 0.12
  if streak > 0.74 then return WATER.foam end
  if streak > 0.58 then return WATER.light end
  return streak > 0.32 and depth > 4 and WATER.water or WATER.deep
end

-- Adds to `out` the ball round x0, y0; only what is below `level` (from its
-- middle), with foam on a surface that waves.
local function ball(out, x0, y0, radius, turn, level)
  local reach = math.ceil(radius) + 2
  for x = -reach, reach do
    local top = level + math.sin(x * 0.2 + turn * 0.09) * 2.5
    for y = math.max(-reach, math.floor(top)), reach do
      local far = math.sqrt(x * x + y * y)
      local depth = radius + (WaterShapes.noise(math.atan2(y, x) * 4 + 20, turn * 0.05) - 0.5) * 4 - far
      if depth > 0 and math.abs(y) < radius then
        local surface = y - top < 2 and level > -radius
        out[#out + 1] = { math.floor(x0 + x + 0.5), math.floor(y0 + y + 0.5),
          surface and WATER.foam or ballColor(x, y, radius, turn, depth) }
      end
    end
  end
end

-- The leap: where the ball is, `part` (0 to 1) of its way to { dx, dy }.
local function leap(part, dx, dy)
  return dx * part, dy * part - HIGH * 4 * part * (1 - part)
end

-- The water left behind the ball, thinner the older it is.
local function trail(out, part, dx, dy, turn)
  local far = math.sqrt(dx * dx + dy * dy) + HIGH
  local head = part * far
  local tail = math.max(0, head - TRAIL)
  if head - tail < 2 then return end
  local function at(d) return leap(d / far, dx, dy) end
  local function half(d) return 1 + 23 * ((d - tail) / (head - tail)) ^ 0.8 end
  for _, pixel in ipairs(WaterShapes.pixels(at, tail, head, half, turn)) do out[#out + 1] = pixel end
end

-- The ball at `frame`, from where the user stands, on its way to { dx, dy }.
function Liquidation.ballAt(frame, dx, dy)
  local out, turn = {}, frame * 4
  if frame <= Liquidation.CHARGE then
    local full = math.min(1, frame / FILL)
    ball(out, 0, 0, LARGE, turn, LARGE + 4 - full * (LARGE * 2 + 9))
    return out
  end
  local part = (frame - Liquidation.CHARGE) / Liquidation.FLIGHT
  if part > 1 then return nil end
  part = part ^ 1.35  -- slow as it leaves, quick as it lands
  local x, y = leap(part, dx, dy)
  trail(out, part, dx, dy, turn * 2)
  ball(out, x, y, LARGE + (SMALL - LARGE) * part, turn, -LARGE * 2)
  return out
end

-- The crown: heavy spouts, the ones in the middle higher, that fall back.
local SPOUTS = {
  { angle = -158, speed = 4.4, wide = 6 }, { angle = -22, speed = 4.4, wide = 6 },
  { angle = -138, speed = 5.0, wide = 8 }, { angle = -42, speed = 5.0, wide = 8 },
  { angle = -118, speed = 5.5, wide = 9 }, { angle = -62, speed = 5.5, wide = 9 },
  { angle = -99, speed = 5.9, wide = 10 }, { angle = -81, speed = 5.7, wide = 10 },
}
local SPENT = 34

function Liquidation.crownAt(frame)
  if frame > SPENT then return nil end
  local out = {}
  for _, spec in ipairs(SPOUTS) do
    AquaJet.spout(out, frame, { angle = spec.angle, speed = spec.speed, wide = spec.wide, fall = 0.36,
      last = SPENT, holds = 11, y = 14,
      bright = frame > 21 })
  end
  return out
end

-- The ring that runs out over the ground.
local SPREAD = 20
function Liquidation.ringAt(frame)
  if frame > SPREAD then return nil end
  local part = frame / SPREAD
  local wide = 14 + 62 * (1 - (1 - part) ^ 2)
  local function at(d)
    local angle = d / wide
    return math.cos(angle) * wide, 22 + math.sin(angle) * wide * 0.3
  end
  return WaterShapes.pixels(at, 0, 2 * math.pi * wide, function() return 4.5 * (1 - part) + 0.6 end, frame * 5)
end

-- The way to the target from where the user stood when the water rose.
local function way(s)
  if not s._advWay then
    local vm = s._vm
    local x, y = vm:battlerCenter(vm:attackerId())
    local tx, ty = vm:battlerCenter(vm:targetId())
    local mine = vm:attackerSide() ~= "enemy"
    s.x, s.y = x, y + (mine and LOW or 0)
    s._advWay = { tx - s.x, ty + (mine and 0 or LOW) - s.y }
  end
  return s._advWay[1], s._advWay[2]
end

function Liquidation.install()
  WaterShapes.callback(BALL, function(s, frame) return Liquidation.ballAt(frame, way(s)) end)
  WaterShapes.callback(CROWN, function(_, frame) return Liquidation.crownAt(frame) end)
  WaterShapes.callback(RING, function(_, frame) return Liquidation.ringAt(frame) end)
end

-- The steps for kit.script.
function Liquidation.ball() return WaterShapes.step(BALL, "attacker", 0) end

-- The ring goes behind the target, the crown before it.
function Liquidation.burst()
  local ring = WaterShapes.step(RING, "target", 0)
  ring.subpriority = 66
  return { ring, WaterShapes.step(CROWN, "target", 0) }
end

return Liquidation
