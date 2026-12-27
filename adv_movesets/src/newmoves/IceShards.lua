-- Ice Shard's chunks of ice, drawn pixel by pixel (WaterShapes.lua): they
-- freeze in the air round the user, point at the target, fly one after
-- another and break on it.
local WaterShapes = require((...):gsub("IceShards$", "WaterShapes"))
local IceShards = {}

local NAME = "AdvMovesIceShards"
local FREEZE, NEXT = 5, 2        -- frames a shard takes to freeze, and until the next one starts
IceShards.LAUNCH = 21            -- the frame the first one leaves
IceShards.FLIGHT = 6             -- and its frames to the target
local GAP = 3                    -- frames between one and the next
local BREAK = 15                 -- frames its splinters last
local LONG, WIDE = 30, 5.4       -- a shard: its length, and half its width
local FALL = 0.22                -- the splinters' weight
-- Each one's place from the user's middle, x towards the target, and where
-- it lands from the target's.
local SHARDS = {
  { 46, 0, -2, 8 }, { -34, 0, -12, -10 }, { 32, -20, 14, 4 }, { -20, -19, -6, 14 }, { 6, -30, 4, -4 },
}
IceShards.COUNT = #SHARDS

local EDGE, BLUE, PALE, WHITE = { 0.1, 0.28, 0.66 }, { 0.36, 0.68, 0.97 }, { 0.74, 0.92, 1 }, { 1, 1, 1 }

-- A long point ahead and a short one behind, with a lit face, a face in the
-- shade and a white ridge between them.
local function crystal(out, x, y, ux, uy, size)
  local long = LONG * size
  local function at(d) return x + ux * (d - long / 2), y + uy * (d - long / 2) end
  local function half(d)
    local part = d / long
    return WIDE * size * math.max(0, part < 0.3 and 0.35 + part * 2.17 or (1 - part) / 0.7) + 0.6
  end
  local function color(_, side, wide)
    if wide - math.abs(side) < 1 then return EDGE end
    if math.abs(side + wide * 0.15) < 0.7 then return WHITE end
    return side < 0 and PALE or BLUE
  end
  for _, pixel in ipairs(WaterShapes.band(at, 0, long, half, color)) do out[#out + 1] = pixel end
end

-- The cold it leaves in the air behind it.
local function streak(out, x, y, ux, uy, length)
  local function at(d) return x - ux * d, y - uy * d end
  local function half(d) return 2.6 * (1 - d / length) end
  local function color(d, side)
    if WaterShapes.noise(d * 0.16, side * 0.8) < 0.3 then return nil end
    return math.abs(side) < 1 and WHITE or PALE
  end
  for _, pixel in ipairs(WaterShapes.band(at, 0, length, half, color)) do out[#out + 1] = pixel end
end

-- The glint of a shard that has just frozen: a cross that opens and closes.
local function glint(out, x, y, age)
  local reach = ({ 3, 6, 8, 5, 2 })[age + 1]
  for i = -(reach or -1), reach or -1 do
    out[#out + 1] = { math.floor(x) + i, math.floor(y), WHITE }
    out[#out + 1] = { math.floor(x), math.floor(y) + i, WHITE }
  end
end

-- What is left of shard i, `age` frames after it broke at { x, y }.
local function splinters(out, i, x, y, age)
  for n = 1, 5 do
    local angle = n * 2 * math.pi / 5 + i * 1.3
    local speed = 2.2 + (n * 3 + i) % 4 * 0.5
    local vx, vy = math.cos(angle) * speed, math.sin(angle) * speed - 1
    local turn = angle + age * 0.3 * (n % 2 == 0 and 1 or -1)
    crystal(out, x + vx * age, y + vy * age + FALL * age * age / 2, math.cos(turn), math.sin(turn),
      0.36 * (1 - (age / BREAK) ^ 2))
  end
end

local function shard(out, i, frame, dx, dy)
  local own, way = SHARDS[i], dx < 0 and -1 or 1
  local x, y = own[1] * way, own[2]
  local tx, ty = dx + own[3] * way, dy + own[4]
  local far = math.sqrt((tx - x) ^ 2 + (ty - y) ^ 2)
  local ux, uy = (tx - x) / far, (ty - y) / far
  local age, gone = frame - (i - 1) * NEXT, frame - IceShards.LAUNCH - (i - 1) * GAP
  if age < 0 then return end
  if gone <= 0 then
    local back = math.max(0, 4 + gone)  -- it draws back before it flies
    crystal(out, x - ux * back, y - uy * back, ux, uy, math.min(1, (age + 1) / FREEZE))
    return glint(out, x + ux * 5, y + uy * 5 - 3, age - FREEZE)
  end
  if gone > IceShards.FLIGHT then return splinters(out, i, tx, ty, gone - IceShards.FLIGHT) end
  local done = far * gone / IceShards.FLIGHT - LONG / 2
  x, y = x + ux * done, y + uy * done
  streak(out, x - ux * 8, y - uy * 8, ux, uy, 34)
  crystal(out, x, y, ux, uy, 1)
end

-- All of it at `frame`, from the user's middle to { dx, dy }; nil once over.
function IceShards.pixelsAt(frame, dx, dy)
  if frame >= IceShards.LAUNCH + (#SHARDS - 1) * GAP + IceShards.FLIGHT + BREAK then return nil end
  local out = {}
  for i = 1, #SHARDS do
    if frame - IceShards.LAUNCH - (i - 1) * GAP - IceShards.FLIGHT < BREAK then shard(out, i, frame, dx, dy) end
  end
  return out
end

function IceShards.install()
  WaterShapes.callback(NAME, function(s, frame)
    if not s._advWay then
      local tx, ty = s._vm:battlerCenter(s._vm:targetId())
      s.x, s.y = s._vm:battlerCenter(s._vm:attackerId())
      s._advWay = { tx - s.x, ty - s.y }
    end
    return IceShards.pixelsAt(frame, s._advWay[1], s._advWay[2])
  end)
end

-- The step for kit.script.
function IceShards.volley() return WaterShapes.step(NAME, "attacker", 0) end

return IceShards
