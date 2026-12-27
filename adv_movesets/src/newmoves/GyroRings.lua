-- Gyro Ball's rings, drawn pixel by pixel (Ink.lua): the user turns inside
-- three hoops of steel, as in a gyroscope, which go where it goes.
local Ink = require((...):gsub("GyroRings$", "Ink"))
local GyroRings = {}

local NAME = "AdvMovesGyroRings"
local OPEN, CLOSE, HOOPS = 7, 7, 3
local WIDE = 38
local EDGE, DEEP, STEEL, SHINE = { 0.13, 0.16, 0.25 }, { 0.36, 0.42, 0.55 }, { 0.68, 0.75, 0.87 }, { 1, 1, 1 }

-- The half of the hoops before the user, or the one behind it.
function GyroRings.pixelsAt(frame, frames, behind)
  if frame >= frames then return nil end
  local size = math.min(1, (frame + 1) / OPEN, (frames - frame) / CLOSE)
  local out, turn = {}, frame * 0.05 + math.max(0, frame - 6) ^ 1.25 * 0.05
  for hoop = 1, HOOPS do
    local roll = turn + hoop * math.pi / HOOPS
    local oval = { x = 0, y = 0, rx = WIDE * size, ry = WIDE * size * (0.16 + 0.5 * math.abs(math.sin(roll * 1.3))),
      tilt = roll }
    local from = behind and math.pi or 0
    local glint = (turn * 3 + hoop) % math.pi + from
    Ink.arc(out, oval, from, from + math.pi, function(part) return 2 + 1.1 * math.sin(part * math.pi) end,
      function(angle, side, wide)
        if wide - math.abs(side) < 1 then return EDGE end
        if behind then return DEEP end
        return math.abs(angle - glint) < 0.2 and SHINE or side < 0 and STEEL or DEEP
      end)
  end
  return out
end

function GyroRings.install()
  Ink.install(NAME, function(frame, _, _, s) return GyroRings.pixelsAt(frame, s._op.frames, s._op.behind) end)
end

function GyroRings.steps(frames)
  return { Ink.step(NAME, { sub = 66, frames = frames, behind = true }),
    Ink.step(NAME, { frames = frames, behind = false }) }
end

return GyroRings
