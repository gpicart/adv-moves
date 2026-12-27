-- Vacuum Wave's whirl of air, drawn pixel by pixel (Ink.lua): it is thrown
-- at the target and closes on it.
local Ink = require((...):gsub("Whirl$", "Ink"))
local Whirl = { rest = Ink.rest }

local NAME = "AdvMovesWhirl"
Whirl.FLIGHT, Whirl.CLOSE = 11, 9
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

function Whirl.pixelsAt(frame, dx, dy)
  if frame >= Whirl.FLIGHT + Whirl.CLOSE then return nil end
  local out, turn = {}, frame * 0.16 * (dx < 0 and -1 or 1)
  local part = math.min(1, (frame + 1) / Whirl.FLIGHT)
  local start = 0.16
  local x, y = dx * (start + (1 - start) * part), dy * (start + (1 - start) * part)
  local shut = math.max(0, frame - Whirl.FLIGHT) / Whirl.CLOSE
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

function Whirl.install() Ink.install(NAME, Whirl.pixelsAt) end
function Whirl.step() return Ink.step(NAME) end

return Whirl
