-- Struggle Bug's thin rays of green light: they shoot out of the user every
-- way, hang round it for a moment and then close in on the target from all
-- sides, leaving motes of light behind.  One sprite with a callback of its
-- own draws them all, as shapes, so they are sharp at the screen's size.
local BugRays = {}

local NAME = "AdvMovesBugRays"
local COUNT = 13
local OUT, HANG, LAUNCH, GAP, IN = 9, 50, 24, 0.8, 14  -- frames, but HANG: pixels from the user
local LONG = 46             -- a ray's usual length, in pixels
local PIECES, STEPS = 14, 40 -- of a ray drawn, and of its curve
local MOTES, MOTE_LIFE = 7, 20
BugRays.ARRIVE = LAUNCH + IN  -- when the first one gets there
local LIFE = BugRays.ARRIVE + math.ceil((COUNT - 1) * GAP) + 12

local GLOW, GREEN, WHITE = { 0.05, 0.75, 0.3 }, { 0.2, 0.95, 0.45 }, { 0.93, 1, 0.92 }
local YELLOW = { 0.95, 1, 0.45 }

-- A number from 0 to 1, always the same for the same two.
local function hash(a, b)
  local n = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
  return n - math.floor(n)
end

local function curve(p, t)
  local u = 1 - t
  local a, b, c, d = u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t
  return a * p[1] + b * p[3] + c * p[5] + d * p[7], a * p[2] + b * p[4] + c * p[6] + d * p[8]
end

local function follow(way, bend, steps)
  for step = 1, steps do
    local x, y = curve(bend, step / steps)
    local last = way[#way]
    way[#way + 1] = { x, y, last[3] + math.sqrt((x - last[1]) ^ 2 + (y - last[2]) ^ 2) }
  end
end

-- Ray i's way, points { x, y, pixels so far }: out of the user on a slight
-- bend, then one great curve that comes at the target from a side of its
-- own and runs through it.
function BugRays.way(i, x, y, tx, ty)
  local out = (i * 5 % COUNT + hash(i, 1) * 0.5) / COUNT * 2 * math.pi
  local side = (i * 8 % COUNT + hash(i, 2) * 0.6) / COUNT * 2 * math.pi
  local reach = HANG * (0.75 + 0.5 * hash(i, 3))
  local dx, dy, sx, sy = math.cos(out), math.sin(out) * 0.85, math.cos(side), math.sin(side) * 0.8
  local swerve = 3 + 10 * hash(i, 4)  -- all of them the same way round
  local x0, y0, hx, hy = x + dx * 8, y + dy * 8, x + dx * reach, y + dy * reach
  local mx, my = (x0 + hx) / 2 - dy * swerve, (y0 + hy) / 2 + dx * swerve
  local way = { { x0, y0, 0 } }
  follow(way, { x0, y0, mx, my, mx, my, hx, hy }, 14)
  way.hang = way[#way][3]
  local on = 60 / math.max(1, math.sqrt((hx - mx) ^ 2 + (hy - my) ^ 2))  -- the same way on
  follow(way, { hx, hy, hx + (hx - mx) * on, hy + (hy - my) * on, tx + sx * 80, ty + sy * 80,
    tx - sx * 14, ty - sy * 14 }, STEPS)
  way.long, way.ray = way[#way][3], LONG * (0.65 + 0.7 * hash(i, 5))
  return way
end

-- The point `d` pixels along a way.
function BugRays.at(way, d)
  d = math.max(0, math.min(d, way.long))
  for n = 2, #way do
    local a, b = way[n - 1], way[n]
    if d <= b[3] then
      local part = b[3] > a[3] and (d - a[3]) / (b[3] - a[3]) or 0
      return a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part
    end
  end
  return way[#way][1], way[#way][2]
end

-- How far ray i's head is at `frame`: out fast, a slow drift, in faster and
-- faster.  It goes past the end, for the rest of the ray to follow.
function BugRays.head(way, i, frame)
  local go = LAUNCH + (i - 1) * GAP
  local rest = way.hang + 8
  if frame <= go then
    local part = math.min(1, frame / OUT)
    return way.hang * (1 - (1 - part) ^ 2) + 8 * frame / go
  end
  return rest + (way.long - rest) * ((frame - go) / IN) ^ 1.8
end

local function layer(way, from, to, wide, color, alpha)
  local g = love.graphics
  g.setColor(color[1], color[2], color[3], alpha)
  local lx, ly, rx, ry
  for n = 0, PIECES do
    local part = n / PIECES
    local d = from + (to - from) * part
    local x, y = BugRays.at(way, d)
    local ax, ay = BugRays.at(way, d - 1)
    local bx, by = BugRays.at(way, d + 1)
    local long = math.max(0.01, math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2))
    local w = wide * math.sin(math.pi * part ^ 1.4)  -- fullest nearer its head
    local nx, ny = -(by - ay) / long * w, (bx - ax) / long * w
    if lx then g.polygon("fill", lx, ly, x + nx, y + ny, x - nx, y - ny, rx, ry) end
    lx, ly, rx, ry = x + nx, y + ny, x - nx, y - ny
  end
end

local function drawRay(way, i, frame)
  local head = BugRays.head(way, i, frame)
  local tail, front = math.max(0, head - way.ray), math.min(head, way.long)
  if front - tail < 2 then return end
  love.graphics.setBlendMode("add")
  layer(way, tail - 2, front + 2, 2.6, GLOW, 0.3)
  layer(way, tail - 1, front + 1, 1.6, GLOW, 0.45)
  love.graphics.setBlendMode("alpha")
  layer(way, tail, front, 0.95, GREEN, 1)
  layer(way, tail + 2, front - 1, 0.55, WHITE, 1)
end

-- The motes ray i leaves: each is born where and when the ray's head passes.
local function drawMotes(way, i, frame)
  for n = 1, MOTES do
    local place = hash(i, n + 10)
    local d = n <= 4 and way.hang * (0.4 + 0.9 * place) or way.long * (0.3 + 0.7 * place)
    local born = n <= 4 and OUT * (0.4 + place) or LAUNCH + (i - 1) * GAP + IN * (0.45 + 0.55 * place)
    local age = (frame - born) / MOTE_LIFE
    if age > 0 and age < 1 then
      local x, y = BugRays.at(way, d)
      x = x + (hash(i, n + 20) - 0.5) * 22 * (0.4 + age)
      y = y + (hash(i, n + 30) - 0.5) * 22 * (0.4 + age) + 5 * age * age
      local size = (0.6 + 0.7 * hash(i, n + 40)) * math.sin(math.pi * age ^ 0.6)
      love.graphics.setColor(GLOW[1], GLOW[2], GLOW[3], 0.4)
      love.graphics.circle("fill", x, y, size * 2.1, 12)
      love.graphics.setColor((i + n) % 5 == 0 and YELLOW or WHITE)
      love.graphics.circle("fill", x, y, size, 10)
    end
  end
end

local function draw(sprite)
  for i, way in ipairs(sprite._advWays) do
    drawMotes(way, i, sprite._advFrame)
    drawRay(way, i, sprite._advFrame)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

local function begin(sprite)
  local vm, ways = sprite._vm, {}
  local x, y = vm:battlerCenter(vm:attackerId())
  local tx, ty = vm:battlerCenter(vm:targetId())
  for i = 1, COUNT do ways[i] = BugRays.way(i, x, y, tx, ty) end
  sprite._advWays, sprite.customDraw = ways, draw
end

function BugRays.install()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  local release = require("src.core.game3.battle.anim_sprites").release
  callbacks[NAME] = function(sprite)
    if not sprite._advWays then begin(sprite) end
    sprite._advFrame = (sprite._advFrame or 0) + 1
    if sprite._advFrame > LIFE then release(sprite) end
  end
end

-- The step for kit.script.
function BugRays.step()
  return { op = "createsprite", template = "", callback = NAME, noGfx = true, animBattler = "target",
    subpriority = 8, w = 8, h = 8, args = { 0, 0 } }
end

return BugRays
