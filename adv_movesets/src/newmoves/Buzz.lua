-- Waves in the air, drawn pixel by pixel (Ink.lua): Bug Buzz's sound, which
-- comes out of the user in wide trembling arcs, and Vacuum Wave's whirl.
local Ink = require((...):gsub("Buzz$", "Ink"))
local Buzz = { rest = Ink.rest }

local WAVES, WHIRL = "AdvMovesBuzzWaves", "AdvMovesWhirl"
Buzz.COUNT, Buzz.GAP, Buzz.SPEED = 9, 6, 6  -- waves, frames between two, pixels a frame
local OPEN = 0.52                           -- half of an arc's angle
local PAST = 26                             -- pixels it goes on past the target's middle
local GREENS = {
  { { 0.06, 0.3, 0.05 }, { 0.42, 0.9, 0.16 }, { 0.9, 1, 0.62 } },
  { { 0.36, 0.34, 0.02 }, { 0.94, 0.92, 0.2 }, { 1, 1, 0.8 } },
}

function Buzz.wavesAt(frame, dx, dy)
  local far, aim = math.sqrt(dx * dx + dy * dy), math.atan2(dy, dx)
  if (frame - (Buzz.COUNT - 1) * Buzz.GAP) * Buzz.SPEED > far + PAST - 14 then return nil end
  local out = {}
  for i = 1, Buzz.COUNT do
    local reach = 14 + (frame - (i - 1) * Buzz.GAP) * Buzz.SPEED
    if reach >= 14 and reach <= far + PAST then
      local colors, wide = GREENS[i % 2 + 1], 2.6 + 1.4 * reach / far
      local function at(d)
        local angle = d / reach
        local shake = reach + 2.6 * math.min(1, reach / 60) * math.sin(d * 0.42 + frame * 2.1)
        return math.cos(aim + angle) * shake, math.sin(aim + angle) * shake
      end
      Ink.add(out, Ink.band(at, -OPEN * reach, OPEN * reach, function(d)
        return wide * math.sqrt(math.max(0, 1 - (d / (OPEN * reach)) ^ 2))
      end, function(_, side, edge)
        local depth = edge - math.abs(side)
        return depth < 1 and colors[1] or depth < 2.2 and colors[2] or colors[3]
      end))
    end
  end
  return out
end

-- Vacuum Wave: a whirl of air thrown at the target, which it closes on.
Buzz.FLIGHT, Buzz.CLOSE = 11, 9
local DARK, BLUE, PALE, WHITE = { 0.06, 0.1, 0.3 }, { 0.28, 0.5, 0.9 }, { 0.68, 0.88, 1 }, { 1, 1, 1 }

local function whirl(out, x, y, size, turn)
  Ink.fill(out, x, y, size, size, function(u, v)
    local r = math.sqrt(u * u + v * v) / size
    if r > 1 or r < 0.08 then return r < 1 and DARK or nil end
    local arm = (math.atan2(v, u) / (2 * math.pi) * 3 + 1.5 * math.log(r) - turn) % 1
    if arm > 0.62 + (1 - r) * 0.3 then return nil end
    return (arm < 0.07 or r > 0.95) and DARK or arm < 0.24 and WHITE or arm < 0.42 and PALE or BLUE
  end)
end

function Buzz.whirlAt(frame, dx, dy)
  if frame >= Buzz.FLIGHT + Buzz.CLOSE then return nil end
  local out, turn = {}, frame * 0.16 * (dx < 0 and -1 or 1)
  local part = math.min(1, (frame + 1) / Buzz.FLIGHT)
  local start = 0.16
  local x, y = dx * (start + (1 - start) * part), dy * (start + (1 - start) * part)
  local shut = math.max(0, frame - Buzz.FLIGHT) / Buzz.CLOSE
  for i = 1, part < 1 and 5 or 0 do  -- the air it drags along
    local side = (i - 3) * 6
    local ux, uy = dx / 111, dy / 111
    local bx, by = x - uy * side, y + ux * side
    local long = 24 + i * 11 % 17
    Ink.line(out, bx, by, bx - ux * long, by - uy * long, function(p) return 1.3 * (1 - p) end,
      function() return i % 2 == 0 and PALE or BLUE end)
  end
  whirl(out, x, y, (12 + 20 * part) * (1 - shut ^ 2) + 1, turn)
  return out
end

function Buzz.install()
  Ink.install(WAVES, Buzz.wavesAt)
  Ink.install(WHIRL, Buzz.whirlAt)
end

function Buzz.waves() return Ink.step(WAVES) end
function Buzz.whirl() return Ink.step(WHIRL) end

return Buzz
