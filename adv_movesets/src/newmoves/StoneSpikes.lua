-- Stone Edge's stones, drawn pixel by pixel (Ink.lua): sharp blades of rock
-- that thrust out of the ground round the target, the greatest one last.
local Ink = require((...):gsub("StoneSpikes$", "Ink"))
local StoneSpikes = {}

local NAME = "AdvMovesStoneSpikes"
local RISE, SINK = 4, 9
local GROUND = 30              -- how far under the target's middle they come out
StoneSpikes.GAP = 7            -- frames between one and the next
StoneSpikes.STAY = 14          -- frames the last one stands
-- x from the target's middle, height, half its width, lean, behind it?
local SPIKES = {
  { -34, 46, 9, -0.22 }, { 33, 52, 9, 0.24 }, { -14, 66, 10, -0.1, true }, { 20, 74, 11, 0.1, true }, { 1, 60, 14, 0 },
}
StoneSpikes.COUNT = #SPIKES
local LAST = (#SPIKES - 1) * StoneSpikes.GAP
local OVER = LAST + RISE + StoneSpikes.STAY + SINK

local EDGE, DEEP, SHADE = { 0.2, 0.12, 0.07 }, { 0.36, 0.23, 0.13 }, { 0.5, 0.34, 0.2 }
local ROCK, LIGHT, SHINE = { 0.69, 0.5, 0.31 }, { 0.85, 0.68, 0.45 }, { 0.98, 0.9, 0.7 }

-- One of them, `height` pixels of it out of the ground at { x, base }: a lit
-- face, one in the shade and the bright ridge where they meet.
local function spike(out, i, x, base, height)
  local own = SPIKES[i]
  local tall, wide, lean = own[2], own[3], own[4]
  local function edge(up, side)  -- chipped: it goes in by steps
    local part = math.max(0, 1 - up / tall)
    return wide * part ^ 0.75 + (Ink.noise(math.floor(up / 6) * 1.7 + i * 9, side) - 0.5) * 5 * part ^ 0.5
  end
  Ink.fill(out, x + lean * height / 2, base - height / 2, wide + 4 + math.abs(lean) * height / 2, height / 2,
    function(u, v)
      local up = tall - height + height / 2 - v  -- counted from its foot
      local off = u + lean * height / 2 - lean * (height / 2 - v)
      local left, right = edge(up, 1), edge(up, 5)
      if up > tall or off < -left or off > right then return nil end
      if off < -left + 1.2 or off > right - 1.2 or up > tall - 2 then return EDGE end
      local ridge = -wide * 0.12 + (Ink.noise(math.floor(up / 9) * 2.3 + i, 3) - 0.5) * 4
      if math.abs(off - ridge) < 0.8 then return SHINE end
      local grain = Ink.noise(off * 0.22 + up * 0.1 + i * 3, up * 0.2)
      if off < ridge then return grain > 0.62 and LIGHT or ROCK end
      return grain > 0.55 and SHADE or DEEP
    end)
end

-- The broken ground at its foot.
local function rubble(out, i, x, base, age)
  local spread = SPIKES[i][3] + 3
  for n = -2, 2 do
    local size = 2.6 + (n * 7 + i * 5) % 4 * 0.9 - (age < 2 and 1 or 0)
    Ink.fill(out, x + n * spread / 2, base + (n * 3 + i) % 3 - 1, size, size * 0.7, function(u, v)
      local r = (u / size) ^ 2 + (v / size / 0.7) ^ 2
      if r > 1 then return nil end
      return r > 0.55 and EDGE or v < 0 and LIGHT or SHADE
    end)
  end
end

-- Those behind the target, or those before it, at `frame`; from its middle.
function StoneSpikes.pixelsAt(frame, behind)
  if frame >= OVER then return nil end
  local out = {}
  for i, own in ipairs(SPIKES) do
    local age = frame - (i - 1) * StoneSpikes.GAP + 1
    if age > 0 and (own[5] or false) == behind then
      local down = math.max(0, (frame - (OVER - SINK)) / SINK) ^ 2
      local height = own[2] * math.min(Ink.eased(age / RISE), 1 - down)
      if height > 3 then spike(out, i, own[1], GROUND, height) end
      if down < 0.9 then rubble(out, i, own[1], GROUND, age) end
    end
  end
  return out
end

function StoneSpikes.install()
  Ink.install(NAME, function(frame, dx, dy, s)
    s.x, s.y = s.x + dx, s.y + dy
    return StoneSpikes.pixelsAt(frame, s._op.behind)
  end)
end

function StoneSpikes.steps()
  return { Ink.step(NAME, { on = "target", sub = 66, behind = true }),
    Ink.step(NAME, { on = "target", behind = false }) }
end

return StoneSpikes
