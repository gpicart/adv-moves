-- Dragon Pulse's wave, drawn pixel by pixel (Ink.lua): it leaves the user's
-- mouth in the shape of a dragon and goes, winding, into the target.
local Ink = require((...):gsub("PulseDragon$", "Ink"))
local PulseDragon = { rest = Ink.rest }

local NAME = "AdvMovesPulseDragon"
PulseDragon.FLIGHT = 16     -- frames its head takes to the target
local LONG = 104            -- its length
local MOUTH = { 18, -6 }    -- from the user's middle, x towards the target
local SWAY, TURNS = 8, 0.085

local EDGE, DEEP, VIOLET = { 0.1, 0.03, 0.34 }, { 0.3, 0.14, 0.78 }, { 0.52, 0.34, 0.98 }
local TEAL, PALE, WHITE = { 0.3, 0.82, 0.98 }, { 0.76, 0.95, 1 }, { 1, 1, 1 }
local GOLD = { 1, 0.9, 0.2 }

-- The head, looking right, { forward, down } from the back of the jaws.
local HEAD = {
  { color = TEAL, -5, -5, -25, -17, -13, -2 }, { color = TEAL, -9, 0, -26, -3, -12, 5 },
  { color = VIOLET, -12, -7, -3, -11, 6, -9, 10, -6, 18, -6, 23, -2, 22, 2, 14, 2, 6, 2, 1, 4, -4, 8, -12, 8 },
  { color = DEEP, -7, 4, 1, 6, 9, 11, 15, 14, 14, 18, 6, 17, -3, 13, -9, 8 },
  { color = PALE, -8, -6, -2, -9, 5, -7, 8, -5, 0, -4 },
}
local TEETH = { { 20, 2, 17, 2, 19, 7 }, { 14, 2, 11, 2, 12, 6 }, { 13, 14, 10, 12, 12, 8 } }

local function headColor(u, v)
  local eye = (u - 5) ^ 2 + (v + 3) ^ 2
  if eye < 7 then return eye < 1.2 and EDGE or GOLD end
  for _, tooth in ipairs(TEETH) do if Ink.inside(tooth, u, v) then return WHITE end end
  for i = #HEAD, 1, -1 do if Ink.inside(HEAD[i], u, v) then return HEAD[i].color end end
end

local function head(out, x, y, angle, way, size)
  local c, s = math.cos(angle) / size, math.sin(angle) / size
  local function look(px, py) return headColor(px * c + py * s, (py * c - px * s) * way) end
  Ink.fill(out, x, y, 30 * size, 30 * size, function(px, py)
    local color = look(px, py)
    if color then return color end
    local rim = look(px + 1, py) or look(px - 1, py) or look(px, py + 1) or look(px, py - 1)
    return rim and EDGE or nil
  end)
end

-- The body from `tail` to `front`, a crest along its back.
local function body(out, at, tail, front, way)
  local function thick(d) return 1 + 6 * math.min(1, (d - front + LONG) / (LONG * 0.7)) end
  Ink.add(out, Ink.band(at, tail, front, function(d) return thick(d) + 4 end, function(d, side)
    local own, back = thick(d), side
    if back < -own then
      local tooth = ((front - d) % 10) / 10
      return -back - own < 4.5 * (1 - tooth) and (tooth < 0.2 and EDGE or TEAL) or nil
    end
    if back > own then return nil end
    if own - math.abs(back) < 1.1 then return EDGE end
    if back > own * 0.35 then return (front - d) % 5 < 1 and TEAL or PALE end  -- its belly's plates
    return Ink.noise((front - d) * 0.25, side * 0.6 + way) > 0.58 and VIOLET or DEEP
  end))
end

-- All of it at `frame`, from the user's middle; nil once it is in the target.
function PulseDragon.pixelsAt(frame, dx, dy)
  local way = dx < 0 and -1 or 1
  local x, y = MOUTH[1] * way, MOUTH[2]
  local far = math.sqrt((dx - x) ^ 2 + (dy - y) ^ 2)
  local gone = (frame + 1) * far / PulseDragon.FLIGHT
  local tail, front = math.max(0, gone - LONG), math.min(gone, far)
  if tail >= far then return nil end
  local ux, uy = (dx - x) / far, (dy - y) / far
  local function at(d)
    local sway = SWAY * math.sin(d * TURNS - frame * 0.32) * math.min(1, d / 26)
    return x + ux * d - uy * sway * way, y + uy * d + ux * sway * way
  end
  local out = {}
  local long = gone - front  -- what has gone in counts for its shape
  body(out, at, tail, math.max(tail, front - 4), way)
  if long < 6 then
    local hx, hy = at(front)
    local bx, by = at(front - 8)
    head(out, hx, hy, math.atan2(hy - by, hx - bx), way, 0.75 + 0.3 * front / far)
  end
  return out
end

function PulseDragon.install() Ink.install(NAME, PulseDragon.pixelsAt) end
function PulseDragon.step() return Ink.step(NAME) end

return PulseDragon
