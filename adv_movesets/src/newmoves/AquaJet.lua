-- Aqua Jet's water (WaterShapes.lua draws it): it coils round the user,
-- wraps it in a jet that flies with it to the target, and bursts there.
local WaterShapes = require((...):gsub("AquaJet$", "WaterShapes"))
local AquaJet = {}

local COIL, JET, BURST = "AdvMovesAquaCoil", "AdvMovesAquaJet", "AdvMovesAquaBurst"

local TURN, STRANDS = 74, 2         -- pixels of water in half a turn, and how many coil at once
local WIDE, TALL, RISE = 30, 8, 15  -- the coil: half its width and depth, and its climb in half a turn
AquaJet.CHARGE = 15                 -- its frames

local AHEAD, NOSE = 36, 27  -- the jet's tip before the user's middle, and half its width
AquaJet.FLIGHT = 9          -- the user's frames to the target
local LOW = 6                -- a back picture's middle is this much lower
local SINK = 9              -- and the jet's, to spend itself there

local FALL, SPENT = 0.2, 25                     -- the burst's weight and its frames
local SPOUTS = { -164, -138, -114, -92, -70, -46, -20, 14, 166 }  -- its spouts, in degrees
local BRIGHT = { edge = "water", deep = "light", water = "light" }  -- thin water is lighter

-- The coil at `frame`: its pixels behind the user, or before it.
function AquaJet.coilAt(frame, front)
  if frame > AquaJet.CHARGE then return nil end
  local out = {}
  local head, tail = frame * TURN * 3.4 / AquaJet.CHARGE, math.max(0, frame - 6) * TURN * 3.4 / AquaJet.CHARGE
  for strand = 0, STRANDS - 1 do
    local function at(d)
      local half = d / TURN
      local angle = (half + strand) * math.pi
      return math.cos(angle) * WIDE, 24 - half * RISE + math.sin(angle) * TALL
    end
    for turn = 0, 3 do
      local from, to = math.max(tail, turn * TURN), math.min(head, (turn + 1) * TURN)
      local before = (turn + strand) % 2 == 0  -- the sine is positive: the near side
      if from < to and before == front then
        local function half(d) return 1 + 3 * math.min(1, (head - d) / 26, (d - tail) / 26 + 0.2) end
        for _, pixel in ipairs(WaterShapes.pixels(at, from, to, half, frame * 5)) do out[#out + 1] = pixel end
      end
    end
  end
  return out
end

-- The jet at `frame`: a round nose of water where the user is, { x, y }
-- from where it started, on its way to { dx, dy }, and a tail that thins
-- out.  Once there it runs into the target.
function AquaJet.jetAt(frame, x, y, dx, dy)
  local late = math.max(0, frame - AquaJet.FLIGHT) / SINK
  if late >= 1 then return nil end
  local far = math.sqrt(dx * dx + dy * dy)
  local ux, uy = dx / far, dy / far
  local front = math.min(x * ux + y * uy + AHEAD, far + 4)
  local tail = -14 + (front + 14) * late ^ 1.3
  local function at(d) return ux * d, uy * d end
  local function half(d)
    local back = front - d
    local nose = math.sqrt(math.max(0, 1 - (1 - math.min(1, back / 30)) ^ 2))
    local body = 1 - 0.8 * math.max(0, back - 36) / math.max(1, front - tail - 36)
    return math.max(0.5, NOSE * nose * body * (1 - 0.6 * late))
  end
  return WaterShapes.pixels(at, tail, front, half, frame * 11)
end

-- Adds to `out` a spout of water at `frame`, thrown from the middle of the
-- target: it arches, breaks off after `holds` frames and falls.  spec:
-- angle (in degrees), speed, wide (at its thickest), fall (its weight),
-- last (its frames), holds, y (0, where it comes out), bright (thin water's
-- colours).
function AquaJet.spout(out, frame, spec)
  local angle, speed = math.rad(spec.angle), spec.speed
  local vx, vy = math.cos(angle) * speed * 0.9, math.sin(angle) * speed
  local tail = math.max(0, frame - spec.holds) * (0.6 + 0.4 * frame / spec.last)
  local left = 1 - (frame / spec.last) ^ 3
  local function at(d)
    local t = d / speed
    return vx * t, (spec.y or 0) + vy * t + spec.fall * t * t / 2
  end
  local function half(d)
    local part = (d / speed - tail) / math.max(0.1, frame - tail)
    return (0.6 + 2 * spec.wide * math.sqrt(math.max(0, part * (1 - part)))) * left
  end
  for _, pixel in ipairs(WaterShapes.pixels(at, tail * speed, frame * speed, half, frame * 3)) do
    if spec.bright then pixel[3] = BRIGHT[pixel[3]] or pixel[3] end
    out[#out + 1] = pixel
  end
end

-- The burst at `frame`: spouts of water thrown up off the target.
function AquaJet.burstAt(frame)
  if frame > SPENT then return nil end
  local out = {}
  for i, angle in ipairs(SPOUTS) do
    AquaJet.spout(out, frame, { angle = angle, speed = 3.3 + (i * 7 % 5) * 0.3, wide = 1.8, fall = FALL,
      last = SPENT, holds = 9, bright = true })
  end
  return out
end

-- How far the user has moved, and the way to the target from where it
-- stood when the jet left.
local function where(s)
  local vm = s._vm
  local user = require("src.core.game3.battle.anim").present(vm:attackerId()) or {}
  if not s._advWay then
    local x, y = vm:battlerCenter(vm:attackerId())
    local tx, ty = vm:battlerCenter(vm:targetId())
    x, y = x - (user.ox or 0), y - (user.oy or 0)
    s.x, s.y = x, y + (vm:attackerSide() == "enemy" and 0 or LOW)
    s._advWay = { tx - s.x, ty - s.y }
  end
  return user.ox or 0, user.oy or 0, s._advWay[1], s._advWay[2]
end

function AquaJet.install()
  WaterShapes.callback(COIL, function(s, frame) return AquaJet.coilAt(frame, s._op.front) end)
  WaterShapes.callback(JET, function(s, frame) return AquaJet.jetAt(frame, where(s)) end)
  WaterShapes.callback(BURST, function(_, frame) return AquaJet.burstAt(frame) end)
end

-- The steps for kit.script.
function AquaJet.coil()
  local behind, before = WaterShapes.step(COIL, "attacker", 0), WaterShapes.step(COIL, "attacker", 0)
  behind.subpriority, before.front = 66, true
  return { behind, before }
end

function AquaJet.jet() return WaterShapes.step(JET, "attacker", 0) end

function AquaJet.burst() return WaterShapes.step(BURST, "target", 0) end

return AquaJet
