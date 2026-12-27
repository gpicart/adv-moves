-- Power Whip's vine, drawn pixel by pixel (WaterShapes.lua): it grows out of
-- the user, curls up behind it, and comes over in one lash on the target.
local WaterShapes = require((...):gsub("Vine$", "WaterShapes"))
local Vine = {}

local NAME = "AdvMovesVine"
Vine.CURL = 16                   -- its frames to grow and curl back
Vine.HIT = 26                    -- the frame its tip gets to the target
local HOLD, BACK = 6, 9          -- then it stays, and goes back into the user
local START = { 8, 2 }           -- from the user's middle, towards the target
local LOW = 16                   -- a back picture shows less of the body, so there it starts this much lower
local UP, CURVE = -80, -150      -- degrees: how it leaves the user, and its curl up to the tip
local ARCH = 34                  -- and how much it bends once it hits
local LAG = 4                    -- frames the tip is behind the root
local THICK, THIN = 5, 2.6       -- half its width at the root and at the tip
local THORN = 17                 -- pixels from one thorn to the next

local EDGE, DARK, GREEN, LIGHT =
  { 0.05, 0.22, 0.08 }, { 0.12, 0.42, 0.13 }, { 0.24, 0.63, 0.2 }, { 0.62, 0.88, 0.38 }

local function clamp(t) return math.max(0, math.min(1, t)) end

-- The angle of the vine `part` of the way to its tip (0 to 1) at `frame`,
-- in degrees; `aim` points at the target.
local function angleAt(frame, part, aim)
  local swing = clamp((frame - Vine.CURL - part * LAG) / (Vine.HIT - Vine.CURL - LAG))
  swing = swing * swing * (2 - swing)
  local curled = UP + CURVE * part * clamp(frame / Vine.CURL)
  local laid = aim + ARCH * (part - 0.5)
  return curled + (laid - curled) * swing
end

-- Its points, one a pixel, from { 0, 0 }: x towards the target.
local function pointsAt(frame, length, whole, aim)
  local points, x, y = { [0] = { 0, 0 } }, 0, 0
  for d = 1, math.ceil(length) + 2 do
    local angle = math.rad(angleAt(frame, d / whole, aim))
    x, y = x + math.cos(angle), y + math.sin(angle)
    points[d] = { x, y }
  end
  return points
end

local function lengthAt(frame, whole)
  if frame <= Vine.CURL then return whole * math.sqrt(frame / Vine.CURL) end
  return whole * (1 - clamp((frame - Vine.HIT - HOLD) / BACK))
end

-- Green lit from above, with a dark rim and a thorn now on one side, now on
-- the other.
local function colorAt(d, side, wide)
  local off, round = math.abs(side), wide - 3
  local thorn = (math.floor(d / THORN) % 2 == 0) == (side < 0) and math.max(0, 3 - d % THORN * 0.6) or 0
  if off > round + thorn then return nil end
  if off > round + thorn - 1.2 then return EDGE end
  if side > round * 0.35 then return DARK end
  return side < -round * 0.2 and side > -round * 0.65 and LIGHT or GREEN
end

-- The vine at `frame`, to { dx, dy } from its root; nil once over.
function Vine.pixelsAt(frame, dx, dy)
  local way, far = dx < 0 and -1 or 1, math.sqrt(dx * dx + dy * dy)
  local whole = far * 1.02 + 6
  local length = lengthAt(frame, whole)
  if frame > Vine.HIT and length <= 1 then return nil end
  local points = pointsAt(frame, length, whole, math.deg(math.atan2(dy, math.abs(dx))))
  local function at(d)
    local low = math.floor(d)
    local a, b, t = points[low], points[low + 1], d - low
    return (a[1] + (b[1] - a[1]) * t) * way, a[2] + (b[2] - a[2]) * t
  end
  local function half(d)
    local tip = math.sqrt(clamp((length - d) / 6))
    return (THICK + (THIN - THICK) * d / whole) * tip + 3  -- 3 more for the thorns
  end
  return WaterShapes.band(at, 0, length, half, colorAt)
end

function Vine.install()
  WaterShapes.callback(NAME, function(s, frame)
    if not s._advWay then
      local vm = s._vm
      local x, y = vm:battlerCenter(vm:attackerId())
      local tx, ty = vm:battlerCenter(vm:targetId())
      local foe = vm:attackerSide() == "enemy"
      s.x, s.y = x + START[1] * (foe and -1 or 1), y + START[2] + (foe and 0 or LOW)
      if foe then ty = ty + LOW / 2 end
      s._advWay = { tx - s.x, ty - s.y }
    end
    return Vine.pixelsAt(frame, s._advWay[1], s._advWay[2])
  end)
end

-- The step for kit.script; the vine comes out from behind the user.
function Vine.lash()
  local step = WaterShapes.step(NAME, "attacker", 0)
  step.subpriority = 66
  return step
end

return Vine
