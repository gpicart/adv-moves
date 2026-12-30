-- EARTHQUAKE drawn anew: the user leaps and stamps, the ground splits up to
-- the foe and under it, and throws up rocks and dust while it all shakes.
local Quake = {}

local Flight, Clouds

local EARTH = { line = { 0.36, 0.22, 0.1 }, body = { 0.78, 0.6, 0.38 }, light = { 0.93, 0.8, 0.58 } }
local PIT, WALL, LIP = { 0.13, 0.07, 0.04 }, { 0.42, 0.25, 0.12 }, { 0.98, 0.88, 0.66 }

-- A number from -1 to 1, always the same for the same `n`.
local function jitter(n) return (math.sin(n * 12.9898) * 43758.5453 % 1) * 2 - 1 end

local function row(color, alpha, x, y, high)
  love.graphics.setColor(color[1], color[2], color[3], alpha)
  love.graphics.rectangle("fill", x, y, 1, high)
end

-- One split in the ground from x0, y0 to x1, y1, open for its first `grown`
-- (0 to 1), `wide` pixels at its widest: the pit, its far wall, its lit lip.
local function split(x0, y0, x1, y1, seed, wide, grown, alpha)
  local steps = math.max(1, math.floor(math.abs(x1 - x0)))
  local side = x1 < x0 and -1 or 1
  for i = 0, math.floor(steps * grown) do
    local t, knot = i / steps, i / 6
    local at = math.floor(knot)
    local zig = jitter(seed + at) + (jitter(seed + at + 1) - jitter(seed + at)) * (knot - at)
    local x, y = math.floor(x0 + side * i), math.floor(y0 + (y1 - y0) * t + zig * 4.5 * math.min(1, t * 6))
    local high = math.max(1, math.floor(wide * math.min(1, (grown - t) * 4) * (1 - t * 0.55) + 0.5))
    local wall = math.floor(high * 0.4)
    row(PIT, alpha, x, y, high)
    if wall > 0 then row(WALL, alpha, x, y, wall) end
    row(LIP, alpha * 0.9, x, y + high, 1)
  end
end

local function opening(sprite)
  local age, frames = math.max(0, sprite.age), sprite._op.path.frames
  local scroll = sprite._vm.bg3 and sprite._vm.bg3.x or 0
  return math.min(1, (age + 1) / sprite._op.path.grow), math.min(1, (frames - age) / 14), -scroll
end

-- The split that runs from the user to the foe, with two branches.
local function runs(sprite)
  local grown, alpha, dx = opening(sprite)
  local x0, y0, x1, y1 = sprite.x0 + dx, sprite.y0, sprite.x1 + dx, sprite.y1
  split(x0, y0, x1, y1, 3, 9, grown, alpha)
  for i, at in ipairs({ 0.34, 0.62 }) do
    if grown > at then
      local x, y = x0 + (x1 - x0) * at, y0 + (y1 - y0) * at + 2
      local up = i == 1 and -1 or 1
      split(x, y, x + (x1 - x0) * 0.22, y + up * 11, 20 + i, 4, (grown - at) / (1 - at), alpha)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- The ground under the foe, split every way.
local SPOKES = { { -52, 5, 7 }, { 54, 3, 7 }, { -34, 14, 6 }, { 36, 13, 6 }, { -38, -7, 4 }, { 40, -8, 4 } }
local function star(sprite)
  local grown, alpha, dx = opening(sprite)
  for i, to in ipairs(SPOKES) do
    split(sprite.x0 + dx, sprite.y0, sprite.x0 + dx + to[1], sprite.y0 + to[2], 40 + i * 9, to[3], grown, alpha)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

local function dust(who, x, y, size, late)
  return Flight.step("ROCKS", 32, 32, { frames = 22, late = late, from = { who, x, y }, size = { size, size },
    draw = Clouds.dust(EARTH), sub = 6 })
end

-- Rock `i`, thrown up from { x, y } and falling back to the ground: one of
-- the game's own six, `cell` 0 the biggest.  The small ones tumble.
local function rock(who, x, y, i, high, cell, late)
  local side = x == 0 and (i % 2 * 2 - 1) or (x > 0 and 1 or -1)
  return Flight.step("ROCKS", 32, 32, { frames = 24 + i * 5 % 7, late = late, from = { who, x, y },
    to = { who, x + side * (8 + i * 7 % 5 * 5), y + 8 }, arc = high, cell = cell,
    spin = cell > 1 and side * (0.5 + i % 3 * 0.25) or nil, sub = i % 3 == 0 and 66 or 8 })
end

-- One of the blows from below: rocks big and small, and their dust.
local function burst(kit, x, i, high)
  return { kit.sound("SE_M_ROCK_THROW"), dust("target", x, 24, 1.05),
    rock("target", x, 22, i, high, 0), rock("target", x - 9, 24, i + 1, high * 0.75, 3, 2),
    rock("target", x + 9, 24, i + 2, high * 0.85, 2, 1), rock("target", x, 26, i + 4, high * 0.55, 4, 3),
    kit.delay(9) }
end

local function path(kit, way)
  local out = {}
  for i, at in ipairs(way) do
    out[i] = { dust("user", at[1], at[2], 0.7), rock("user", at[1], at[2], i, 24 + i * 5, 3),
      rock("user", at[1], at[2] + 2, i + 3, 34, 5, 2), kit.delay(4) }
  end
  return out
end

local function crack(from, to, draw, frames, grow, sub)
  return Flight.step("ROCKS", 32, 32, { frames = frames, from = from, to = to, draw = draw, grow = grow, sub = sub })
end

local function quake(kit, leap, from, to, way)
  local slide, home = kit.part("BODY_SLAM", "SlideMonToOffset"), kit.part("BODY_SLAM", "SlideMonToOriginalPos")
  local white = kit.rgb(31, 31, 31)
  return kit.script({
    kit.sound("SE_M_JUMP_KICK", "user"), slide({ 0, 0, -leap, 0, 7 }), kit.delay(10), home({ 0, 0, 3 }), kit.delay(3),
    kit.sound("SE_M_MEGA_KICK2", "user"),
    kit.flash(white, { on = "background", speed = 2, times = 1, strength = 12 })[1],
    dust("user", -34, 18, 1.1), dust("user", 34, 18, 1.1),
    kit.task("HorizontalShake", { 5, 4, 44 }, 5), kit.task("HorizontalShake", { 4, 1, 44 }, 5),
    kit.delay(4), kit.sound("SE_M_EARTHQUAKE", "both"),
    crack(from, to, runs, 118, 14, 66), kit.delay(2), path(kit, way),
    crack({ "target", 0, 25 }, nil, star, 100, 10, 66), kit.delay(3),
    burst(kit, -26, 1, 56), burst(kit, 24, 2, 62), burst(kit, 0, 3, 70), burst(kit, -34, 5, 50), burst(kit, 32, 4, 58),
    kit.sound("SE_M_MEGA_KICK2"), kit.flash(white, { on = "background", speed = 2, times = 1, strength = 10 })[1],
    dust("target", -30, 24, 1.3), dust("target", 30, 24, 1.3), dust("target", 0, 28, 1.4),
    rock("target", -20, 22, 6, 78, 0), rock("target", 20, 22, 7, 84, 1, 1), rock("target", 0, 24, 8, 66, 1, 2),
    rock("target", -38, 24, 9, 48, 3, 2), rock("target", 38, 24, 10, 52, 3), kit.delay(10),
  })
end

function Quake.build(kit)
  return kit.bySide(
    quake(kit, 16, { "user", 34, 20 }, { "target", -6, 26 }, { { 40, 16 }, { 58, 8 }, { 76, 0 } }),
    quake(kit, 30, { "user", 34, 26 }, { "target", -6, 22 }, { { 40, 28 }, { 58, 34 }, { 76, 42 } }))
end

function Quake.install(load)
  Flight, Clouds = load("newmoves.Flight"), load("newmoves.Clouds")
  Flight.install()
end

return Quake
