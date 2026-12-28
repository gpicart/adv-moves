-- Soul Wisp's little flame, drawn pixel by pixel (Ink.lua): a soul kindles
-- in front of the user, draws back, flies to the target in a wave with its
-- tail behind it, and goes up in small flames there.
local Ink = require((...):gsub("SoulWisp$", "Ink"))
local SoulWisp = {}

local NAME = "AdvMovesSoulWisp"
SoulWisp.LAUNCH = 28              -- the frame it leaves
SoulWisp.FLIGHT = 24              -- and its frames to the target
SoulWisp.HIT = SoulWisp.LAUNCH + SoulWisp.FLIGHT
local BURN, NEXT = 22, 3          -- frames a flame on the target lasts, and until the next one starts
local SINK = 8                    -- and the soul takes to go into it
local KINDLE = 14                 -- frames the soul takes to grow
local START = { 30, -4 }          -- where it kindles, x towards the target
local WAVE = 13                   -- how far the flight sways to each side
local RADIUS, TAIL, RISE = 9, 15, 1.7  -- the soul's head, its tail in frames, and how fast that rises
-- The flames on the target: place, size.
local FLAMES = { { 0, 6, 1 }, { -15, 10, 0.72 }, { 14, 4, 0.78 }, { -8, -8, 0.62 }, { 9, -12, 0.55 }, { 1, 14, 0.7 } }
SoulWisp.OVER = SoulWisp.HIT + (#FLAMES - 1) * NEXT + BURN

-- From the rim to the heart: how hot from, and the colour.
local HEAT = {
  { 0.80, { 1, 1, 1 } }, { 0.60, { 0.74, 0.97, 1 } }, { 0.40, { 0.42, 0.74, 1 } },
  { 0.20, { 0.5, 0.36, 0.97 } }, { 0, { 0.32, 0.1, 0.56, 0.85 } },
}
local EYE = { 0.16, 0.08, 0.36 }

-- The frame's heat by pixel, so that flames melt into one another.
local function heatMap() return { hot = {}, list = {} } end

local function warm(map, x, y, heat)
  local key = y * 1024 + x
  local pixel = map.hot[key]
  if not pixel then
    pixel = { x, y, heat }
    map.hot[key], map.list[#map.list + 1] = pixel, pixel
  elseif pixel[3] < heat then
    pixel[3] = heat
  end
end

local function ball(map, x, y, radius, most)
  for py = math.floor(y - radius), math.ceil(y + radius) do
    for px = math.floor(x - radius), math.ceil(x + radius) do
      local off = ((px - x) ^ 2 + (py - y) ^ 2) / (radius * radius)
      if off < 1 then warm(map, px, py, (1 - off) * most) end
    end
  end
end

-- A flame whose head is at(age) `age` frames ago: its tail is where the
-- head was, risen since, thinner and colder, and it flickers.
local function flame(map, frame, size, at)
  for step = 0, TAIL * 3 do
    local age = step / 3
    local part = age / TAIL
    local x, y = at(age)
    local sway = (Ink.noise(frame * 0.22 - age * 0.35, size * 9) - 0.5) * 11 * part
    local radius = RADIUS * size * (1 - part) ^ 0.8
    if radius > 0.7 then ball(map, x + sway * size, y - age * RISE * size, radius, 1 - part * 0.75) end
  end
end

-- Where the soul is, from the user's middle, `frame` frames in.
local function soulAt(frame, dx, dy)
  local way = dx < 0 and -1 or 1
  local x, y = START[1] * way, START[2]
  local gone = (frame - SoulWisp.LAUNCH) / SoulWisp.FLIGHT
  if gone <= 0 then
    local back = math.max(0, 1 + gone * SoulWisp.FLIGHT / 8)  -- it draws back before it flies
    return x - 7 * way * back, y + 2 * back
  end
  gone = math.min(1, gone)
  local ahead, wave = gone * gone * 0.5 + gone * 0.5, WAVE * math.sin(2 * math.pi * gone) * way
  local sx, sy, far = x - 7 * way, y + 2, math.sqrt(dx * dx + dy * dy)
  return sx + (dx - sx) * ahead + wave * dy / far, sy + (dy - sy) * ahead - wave * dx / far
end

-- Two eyes that look where it goes.
local function eyes(out, x, y, way)
  for _, side in ipairs({ -3, 2 }) do
    for row = -2, 1 do
      for col = 0, 1 do
        out[#out + 1] = { math.floor(x + side + 2 * way) + col, math.floor(y) + row, EYE }
      end
    end
  end
end

-- Sparks drawn in while the soul kindles.
local function sparks(map, frame, x, y)
  for i = 1, 7 do
    local age = frame - i * 1.5
    if age >= 0 and age < 10 then
      local angle, far = i * 2.4 + age * 0.12, 25 * (1 - age / 10)
      ball(map, x + math.cos(angle) * far, y + math.sin(angle) * far, 2, 0.6)
    end
  end
end

local function soul(map, frame, dx, dy)
  local x, y = soulAt(frame, dx, dy)
  local size = Ink.eased((frame + 1) / KINDLE) * math.min(1, 1 - (frame - SoulWisp.HIT) / SINK)
  if frame < KINDLE + 4 then sparks(map, frame, x, y) end
  flame(map, frame, size, function(age) return soulAt(frame - age, dx, dy) end)
  return x, y, size
end

local function burning(map, frame, dx, dy)
  local way = dx < 0 and -1 or 1
  for i, own in ipairs(FLAMES) do
    local age = frame - SoulWisp.HIT - (i - 1) * NEXT
    if age >= 0 and age < BURN then
      local part = age / BURN
      local size = own[3] * 1.25 * math.min(1, (age + 3) / 6) * (1 - part * part)
      flame(map, frame + i * 7, size, function() return dx + own[1] * way, dy + own[2] - age * 0.7 end)
    end
  end
end

-- All of it at `frame`, from the user's middle to { dx, dy }; nil once over.
function SoulWisp.pixelsAt(frame, dx, dy)
  if frame >= SoulWisp.OVER then return nil end
  local map, out = heatMap(), {}
  local x, y, size
  if frame < SoulWisp.HIT + SINK then x, y, size = soul(map, frame, dx, dy) end
  burning(map, frame, dx, dy)
  for _, pixel in ipairs(map.list) do
    for _, shade in ipairs(HEAT) do
      if pixel[3] >= shade[1] then out[#out + 1] = { pixel[1], pixel[2], shade[2] } break end
    end
  end
  if size and size > 0.9 and frame < SoulWisp.HIT then eyes(out, x, y, dx < 0 and -1 or 1) end
  return out
end

function SoulWisp.install() Ink.install(NAME, SoulWisp.pixelsAt) end

-- The step for kit.script.
function SoulWisp.flight() return Ink.step(NAME) end

return SoulWisp
