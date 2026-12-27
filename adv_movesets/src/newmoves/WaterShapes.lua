-- Water drawn pixel by pixel, for Scald's jet, Aqua Tail's tail and Aqua Jet
-- (AquaJet.lua): the games' sheets have only round drops, which in a row look like a beam.
-- Foam and streaks run along a curved line whose edges break up; the tail
-- is dark inside, with the water round it.  Each is one sprite with a
-- callback of its own that draws itself.
local WaterShapes = {}

local JET, TAIL, DROP = "AdvMovesWaterJet", "AdvMovesWaterTail", "AdvMovesWaterDrop"
local FLIGHT, ARC = 14, 16     -- a jet's frames to the target, and its rise
local LENGTH = 66              -- the tail's, in pixels
local PIVOT = { 40, 24 }       -- from the target to where the tail comes out
local BEFORE, AFTER = 2.5, 0.7 -- how far it swings before and past the target
local SWING, LAG = 20, 0.1     -- its frames; each pixel out trails the last

local COLORS = {
  foam = { 1, 1, 1 }, light = { 0.66, 0.89, 1 }, water = { 0.25, 0.6, 0.97 },
  deep = { 0.09, 0.36, 0.83 }, edge = { 0.04, 0.2, 0.58 },
  tail = { 0.13, 0.14, 0.25 }, tailLight = { 0.24, 0.27, 0.42 },
}

-- Smooth noise, 0 to 1, always the same at the same place.
local function hash(x, y)
  local n = math.sin(x * 127.1 + y * 311.7) * 43758.5453
  return n - math.floor(n)
end

function WaterShapes.noise(x, y)
  local ix, iy = math.floor(x), math.floor(y)
  local fx, fy = x - ix, y - iy
  fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
  local top = hash(ix, iy) * (1 - fx) + hash(ix + 1, iy) * fx
  local low = hash(ix, iy + 1) * (1 - fx) + hash(ix + 1, iy + 1) * fx
  return top * (1 - fy) + low * fy
end
local noise = WaterShapes.noise

-- The water's colour `along` pixels down the stream (the flow taken away)
-- and `side` pixels off its middle, `depth` pixels inside its edge.
local function waterColor(along, side, depth)
  if depth < 1 then return noise(along * 0.3, 7) > 0.65 and "water" or "edge" end
  local streak = noise(along * 0.09, side * 0.55) - side * 0.025  -- lit from above
  if streak > 0.68 then return "foam" end
  if streak > 0.54 then return "light" end
  return streak > 0.3 and "water" or "deep"
end

-- Pixels of a band along the line at(d), d = from .. to: a list of
-- { x, y, color }.  half(d) is half its width; color(d, side, wide) its
-- colour `side` pixels off the middle, where it is `wide` to each side: a
-- name of COLORS or { r, g, b }, or nil for a hole.
function WaterShapes.band(at, from, to, half, color)
  local seen, out = {}, {}
  for step = math.floor(from * 2), math.floor(to * 2) do
    local d = step / 2
    local x, y = at(d)
    local x2, y2 = at(d + 1)
    local long = math.max(math.sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2), 0.01)
    local nx, ny = -(y2 - y) / long, (x2 - x) / long
    if ny < 0 then nx, ny = -nx, -ny end  -- sides run from top to bottom
    local wide = half(d)
    for twice = math.ceil(-wide * 2), math.floor(wide * 2) do
      local side = twice / 2
      local px, py = math.floor(x + nx * side + 0.5), math.floor(y + ny * side + 0.5)
      local paint, key = color(d, side, wide), py * 1024 + px
      local pixel = seen[key]
      if paint and not pixel then
        pixel = { px, py }
        seen[key], out[#out + 1] = pixel, pixel
      end
      if paint then pixel[3] = paint end
    end
  end
  return out
end

-- A stream of water as such a band.  `flow`: how far the water has run;
-- `core`, if given, half the width of the dark tail inside.
function WaterShapes.pixels(at, from, to, half, flow, core)
  local function wide(d) return half(d) + (noise((d - flow) * 0.22, 3) - 0.5) * 3 end
  return WaterShapes.band(at, from, to, wide, function(d, side, edge)
    local dark = core and core(d) or 0
    if math.abs(side) < dark then return side < -dark * 0.35 and "tailLight" or "tail" end
    return waterColor(d - flow, side, edge - math.abs(side))
  end)
end

-- The jet at `frame`, `length` frames long, to { dx, dy } from its start;
-- nil once over.  It rises, falls and widens, thin at its front.
function WaterShapes.jetAt(frame, length, dx, dy)
  local far = math.sqrt(dx * dx + dy * dy)
  local speed = far / FLIGHT
  local front, tail = math.min(frame * speed, far), math.max((frame - length) * speed, 0)
  if tail >= far then return nil end
  local function at(d)
    local u = d / far
    return dx * u, dy * u - ARC * u * (1 - u) * 2
  end
  local function half(d)
    local ends = 1
    if front < far then ends = math.min((front - d) / 7 + 0.35, ends) end
    if tail > 0 then ends = math.min((d - tail) / 7 + 0.35, ends) end
    return (3.5 + 3 * d / far) * ends
  end
  return WaterShapes.pixels(at, tail, front, half, frame * speed)
end

-- The tail at `frame`, from the target's middle; `way` is 1 when the
-- player's Pokemon attacks and -1 when the foe's does.  nil once over.
function WaterShapes.tailAt(frame, way)
  if frame > SWING + 6 then return nil end
  local x, y = -PIVOT[1] * way, PIVOT[2] * way
  local aim = math.atan2(-y, -x)
  local function at(d)
    local swing = math.min(math.max((frame - d * LAG) / SWING, 0), 1) ^ 1.5  -- slow at first
    local angle = aim + way * (swing * (BEFORE + AFTER) - BEFORE)
    return x + math.cos(angle) * d, y + math.sin(angle) * d
  end
  local function core(d) return 4.5 * (1 - (d / LENGTH) ^ 2) + 0.5 end
  local function half(d) return core(d) + 3 + 2.5 * d / LENGTH end
  return WaterShapes.pixels(at, 3, LENGTH, half, frame * 4, core)
end

-- A callback that draws, each frame, the pixels shape(sprite, frame) gives.
local function drawn(sprites, shape)
  local function draw(s)
    local g = love.graphics
    for _, pixel in ipairs(s._advPixels or {}) do
      g.setColor((s._op.palette or COLORS)[pixel[3]] or pixel[3])
      g.rectangle("fill", s.x + pixel[1], s.y + pixel[2], 1, 1)
    end
    g.setColor(1, 1, 1, 1)
  end
  return function(s)
    s._advFrame = (s._advFrame or -1) + 1
    s._advPixels, s.customDraw = shape(s, s._advFrame), draw
    if not s._advPixels then sprites.release(s) end
  end
end

-- Adds to the engine's movements one that draws shape(sprite, frame).
function WaterShapes.callback(name, shape)
  require("src.core.game3.battle.anim_callbacks")[name] =
    drawn(require("src.core.game3.battle.anim_sprites"), shape)
end

function WaterShapes.install()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  local sprites = require("src.core.game3.battle.anim_sprites")
  WaterShapes.callback(JET, function(s, frame)
    return WaterShapes.jetAt(frame, s._op.frames, s._targetX - s.x, s._targetY - s.y)
  end)
  WaterShapes.callback(TAIL, function(s, frame)
    return WaterShapes.tailAt(frame, s._vm.isReversed and -1 or 1)
  end)
  callbacks[DROP] = function(s)
    local own = s._advDrop or { frame = 0, x = s.x, y = s.y, way = s._vm.isReversed and -1 or 1 }
    s._advDrop, own.frame = own, own.frame + 1
    if own.frame > 18 then return sprites.release(s) end
    s.x = own.x + s._op.speed[1] * own.way * own.frame
    s.y = own.y + s._op.speed[2] * own.frame + 0.13 * own.frame ^ 2  -- and it falls
    s.hFlip = s._op.speed[1] * own.way < 0
  end
end

-- A step for kit.script with one of those, `x` pixels before `who`.
function WaterShapes.step(name, who, x, frames)
  return { op = "createsprite", template = "", callback = name, noGfx = true, animBattler = who,
    subpriority = 8, w = 8, h = 8, args = { x, 0 }, frames = frames }
end

function WaterShapes.tail() return WaterShapes.step(TAIL, "target", 0) end

-- `frames`: how long the user keeps it up; `palette`: other colours for it,
-- under the names of COLORS.
function WaterShapes.jet(frames, palette)
  local step = WaterShapes.step(JET, "attacker", 16, frames)
  step.palette = palette
  return step
end

-- Drops that jump out of where the jet lands, most of them back towards the
-- user, for `count` steps of 3 frames.
local SPEEDS = { { -1.9, -1.6 }, { 1.3, -2.1 }, { -0.8, -2.6 }, { -2.3, -0.5 }, { 1.9, -1.1 }, { 0.4, -2.8 },
  { -1.4, 0.3 } }
function WaterShapes.splash(kit, count)
  local out = {}
  for i = 0, count * 2 - 1 do
    local drop = { op = "createsprite", template = "", callback = DROP, tag = "SWEAT_BEAD", animBattler = "target",
      subpriority = 9, w = 8, h = 8, args = { 0, 0 }, speed = SPEEDS[i % #SPEEDS + 1] }
    out[i + 1] = { drop, i % 2 == 1 and kit.delay(2) or {} }
  end
  return out
end

return WaterShapes
