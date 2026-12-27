-- Blades drawn pixel by pixel (Ink.lua): the crescents Air Slash and Psycho
-- Cut throw at the target, and Night Slash's cuts of darkness.
local Ink = require((...):gsub("Blades$", "Ink"))
local Blades = { rest = Ink.rest }

local THROWN, DARK = "AdvMovesBladesThrown", "AdvMovesBladesDark"
Blades.FORM, Blades.GAP, Blades.FLIGHT = 9, 6, 8  -- frames: to take shape, between two, to the target
Blades.COUNT = 3
local PAST = 3            -- frames it goes on through the target
local TALL = 21           -- half a blade's height

-- Its colours from the front in, and that of its wake.
Blades.AIR = { { 0.12, 0.36, 0.72 }, { 1, 1, 1 }, { 0.72, 0.92, 1 }, { 0.36, 0.7, 0.96 }, { 0.5, 0.8, 1, 0.75 } }
Blades.MIND = { { 0.45, 0, 0.42 }, { 1, 1, 1 }, { 1, 0.7, 0.95 }, { 0.96, 0.25, 0.8 }, { 1, 0.5, 0.92, 0.7 } }

-- A crescent with its middle at { x, y }, its edge towards `angle`: what is
-- in one circle and not in a larger one behind it.
local function crescent(out, x, y, angle, tall, colors)
  local c, s = math.cos(angle), math.sin(angle)
  Ink.fill(out, x, y, tall * 1.1, tall * 1.1, function(px, py)
    local u, v = px * c + py * s, py * c - px * s
    local front = 1.17 * tall - math.sqrt((u + 0.6 * tall) ^ 2 + v * v)
    local back = math.sqrt((u + 1.6 * tall) ^ 2 + v * v) - 1.8 * tall
    if front < 0 or back < 0 then return nil end
    if front < 1.1 or back < 0.8 then return colors[1] end
    return front < 3.2 and colors[2] or front < 5 and colors[3] or colors[4]
  end)
end

-- The air a blade has parted, in thin lines behind it.
local function wake(out, x, y, angle, tall, colors)
  local c, s = math.cos(angle), math.sin(angle)
  for i, v in ipairs({ -0.72, -0.3, 0.12, 0.55 }) do
    local px, py = x - s * v * tall, y + c * v * tall
    local long = 20 + i * 7 % 13
    Ink.line(out, px - c * 4, py - s * 4, px - c * long, py - s * long, function(part) return 1.2 * (1 - part) end,
      function() return colors[5] end)
  end
end

-- Where each one takes shape, from the user's middle, and its lean.
local PLACES = { { 20, -16, -0.35 }, { 26, 10, 0.4 }, { 16, -4, 0 } }

function Blades.thrownAt(frame, dx, dy, colors)
  local landed = Blades.FORM + (Blades.COUNT - 1) * Blades.GAP + Blades.FLIGHT + PAST
  if frame >= landed then return nil end
  local out, way = {}, dx < 0 and -1 or 1
  for i, place in ipairs(PLACES) do
    local age = frame - (i - 1) * Blades.GAP
    local x, y = place[1] * way, place[2]
    local far = math.sqrt((dx - x) ^ 2 + (dy - y) ^ 2)
    local gone = (age - Blades.FORM) / Blades.FLIGHT
    local angle = math.atan2(dy - y, dx - x)
    if age >= 0 and gone <= 1 + PAST / Blades.FLIGHT then
      local lean = angle + place[3] * way
      if gone > 0 then
        x, y = x + math.cos(angle) * far * gone, y + math.sin(angle) * far * gone
        wake(out, x, y, angle, TALL, colors)
      end
      crescent(out, x, y, lean, TALL * (0.35 + 0.65 * Ink.eased(age / Blades.FORM)), colors)
    end
  end
  return out
end

-- Night Slash's cuts over the target: the arc each one runs along, as x, y,
-- radius, angles, half its width and the frame it starts.
Blades.CUT = 7  -- frames between one cut and the next
local CUTS = {
  { 34, 48, 68, 3.35, 4.75, 7 }, { -36, 46, 68, 6.1, 4.7, 7 }, { -4, -74, 78, 0.8, 2.35, 9 },
}
local OPEN, STAY, CLOSE = 4, 5, 6
local RIM, VIOLET, NIGHT = { 1, 0.92, 1 }, { 0.62, 0.22, 0.98 }, { 0.05, 0, 0.1 }

function Blades.darkAt(frame, way)
  if frame >= (#CUTS - 1) * Blades.CUT + OPEN + STAY + CLOSE then return nil end
  local out = {}
  for i, cut in ipairs(CUTS) do
    local age = frame - (i - 1) * Blades.CUT + 1
    if age > 0 and age < OPEN + STAY + CLOSE then
      local from, to = cut[4], cut[4] + (cut[5] - cut[4]) * Ink.eased(age / OPEN)
      local thin = math.min(1, (OPEN + STAY + CLOSE - age) / CLOSE)
      if from > to then from, to = to, from end
      local pixels = {}
      Ink.arc(pixels, { x = cut[1], y = cut[2], rx = cut[3], ry = cut[3] }, from, to,
        function(part) return cut[6] * thin * math.sin(math.pi * part) ^ 0.8 end,
        function(_, side, wide)
          local depth = wide - math.abs(side)
          return depth < 1 and RIM or depth < 2.4 and VIOLET or NIGHT
        end)
      for _, pixel in ipairs(pixels) do pixel[1] = pixel[1] * way end
      Ink.add(out, pixels)
    end
  end
  return out
end

function Blades.install()
  Ink.install(THROWN, function(frame, dx, dy, s) return Blades.thrownAt(frame, dx, dy, s._op.colors) end)
  Ink.install(DARK, function(frame, dx, dy, s)
    s.x, s.y = s.x + dx, s.y + dy
    return Blades.darkAt(frame, dx < 0 and -1 or 1)
  end)
end

function Blades.thrown(colors) return Ink.step(THROWN, { colors = colors }) end

-- The steps from there until the last one lands: they leave with the sound
-- `leave` if given, and those before the last shake the target in a flash of `color`,
-- each with the sound `land` if given.
function Blades.landing(kit, color, leave, land)
  local out = { Ink.rest(kit, Blades.FORM), leave and kit.sound(leave, "user") or {}, Ink.rest(kit, Blades.FLIGHT) }
  for _ = 2, Blades.COUNT do
    out[#out + 1] = { land and kit.sound(land) or {}, kit.shake("target", 3, 3),
      kit.flash(color, { speed = 0, strength = 8 })[1], Ink.rest(kit, Blades.GAP) }
  end
  return out
end

function Blades.dark() return Ink.step(DARK, { on = "target" }) end

return Blades
