-- Brave Bird's bird of blue fire, drawn pixel by pixel: it dives from the
-- sky behind the user, goes through the target and leaves the screen.
local WaterShapes = require((...):gsub("BlueBird$", "WaterShapes"))
local BlueBird = {}

local NAME = "AdvMovesBlueBird"
BlueBird.HIT = 9                  -- the frame its beak is through the target
local FRAMES = 17
local FROM = { -150, -92 }        -- from the target, away from the user's side
local SPAN, LONG = 40, 150        -- half its wings, and how long it is with its trail
local BODY = 7

local EDGE, BLUE, SKY, WHITE = { 0.08, 0.2, 0.72 }, { 0.16, 0.46, 0.98 }, { 0.5, 0.8, 1 }, { 1, 1, 1 }

-- How deep inside the body, a wing or the tail a point is: `back` pixels
-- behind the beak, `off` to a side.  Negative outside.
local function bodyDepth(back, off)
  local half = back < 16 and back * 0.44 or BODY - math.max(0, back - 42) * 0.2
  return math.min(half - off, back)
end

local function wingDepth(back, off)
  local lead = 13 + off * 0.62 + (off / SPAN) ^ 3 * 16  -- its tips are swept back
  local chord = 26 * (1 - off / SPAN) + 5 + 3 * math.sin(off * 0.9)
  return math.min((back - lead) * 0.8, (lead + chord - back) * 0.8, SPAN - off)
end

local function tailDepth(back, off)
  if back < 50 then return -1 end
  return math.min(3 + (back - 50) * 0.28 - off, 80 - back - math.abs(off - 5) * 1.5)
end

-- The fire it leaves behind, in streaks that thin out.
local function fire(back, off, flow)
  local left = 1 - back / LONG
  if back < 34 or off > 30 * left + 4 then return nil end
  local heat = WaterShapes.noise(off * 0.45, (back - flow) * 0.06) - (1 - left) * 0.55 - off * 0.008
  if heat > 0.42 then return SKY end
  return heat > 0.2 and BLUE or nil
end

local function colorAt(back, off, flow)
  local depth = math.max(bodyDepth(back, off), wingDepth(back, off), tailDepth(back, off))
  if depth < 0 then return fire(back, off, flow) end
  depth = depth + (WaterShapes.noise(off * 0.3, (back - flow) * 0.12) - 0.5) * 3
  if depth < 1 then return EDGE end
  if depth < 2.6 then return BLUE end
  return depth < 6 and SKY or WHITE
end

-- The bird at `frame`, from the target's middle; `way` is 1 when the
-- player's Pokemon attacks and -1 when the foe's does.  nil once over.
function BlueBird.pixelsAt(frame, way)
  if frame > FRAMES then return nil end
  local far = math.sqrt(FROM[1] ^ 2 + FROM[2] ^ 2)
  local ux, uy = -FROM[1] / far, -FROM[2] / far
  local ahead = far * ((frame + 1) / BlueBird.HIT) - far + 14
  local out = {}
  for back = 0, LONG * 2 do  -- half a pixel at a time, so the turn leaves no holes
    for side = -SPAN * 2, SPAN * 2 do
      local color = colorAt(back / 2, math.abs(side / 2), frame * 14)
      if color then
        local d = ahead - back / 2
        out[#out + 1] = { math.floor((ux * d - uy * side / 2) * way + 0.5), math.floor(uy * d + ux * side / 2 + 0.5),
          color }
      end
    end
  end
  return BlueBird.once(out)
end

-- One of each pixel: those that fall on the same place are drawn once.
function BlueBird.once(pixels)
  local seen, out = {}, {}
  for _, pixel in ipairs(pixels) do
    local key = pixel[2] * 1024 + pixel[1]
    if not seen[key] then seen[key], out[#out + 1] = true, pixel end
  end
  return out
end

function BlueBird.install()
  WaterShapes.callback(NAME, function(s, frame)
    return BlueBird.pixelsAt(frame, s._vm.isReversed and -1 or 1)
  end)
end

function BlueBird.dive() return WaterShapes.step(NAME, "target", 0) end

return BlueBird
