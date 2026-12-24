-- Trick Room's walls: a room of see-through panels, drawn in perspective
-- behind the Pokemon.  They close in from the edges of the screen, the
-- room rocks to both sides, and they open again.
local Walls = {}

local CALLBACK = "AdvMovesTrickRoom"
local WIDTH, HEIGHT = 240, 112          -- the field, without the text box
local ROOM_WIDTH, ROOM_HEIGHT = 132, 60 -- the back wall
local CELLS = 5                         -- squares of the grid along a wall
local BEHIND_ALL = 5                    -- the engine's depth, under both Pokemon
Walls.CLOSE, Walls.ROCK, Walls.OPEN = 26, 72, 22
local TILT = 0.45                       -- how far it rocks, in radians

local SIDES = {  -- the corners each wall joins, and its colour
  { 1, 2, { 0.75, 0.45, 1.0 } }, { 2, 3, { 1.0, 0.45, 0.85 } },
  { 3, 4, { 0.5, 0.4, 1.0 } }, { 4, 1, { 1.0, 0.45, 0.85 } },
}
local OUTER = { { 0, 0 }, { WIDTH, 0 }, { WIDTH, HEIGHT }, { 0, HEIGHT } }

function Walls.step()
  return { op = "createsprite", template = "gAdvMovesTrickRoomSpriteTemplate", callback = CALLBACK,
    tag = "BLUE_LIGHT_WALL", w = 64, h = 64, animBattler = "attacker", subpriority = 2, args = {} }
end

local function smooth(t) return t * t * (3 - 2 * t) end

-- How far the walls are in (0 to 1) and the room's tilt, -1
-- to 1, at that frame; nil when it is over.
function Walls.at(frame)
  if frame < Walls.CLOSE then return smooth(frame / Walls.CLOSE), 0 end
  frame = frame - Walls.CLOSE
  if frame < Walls.ROCK then return 1, math.sin(2 * math.pi * frame / Walls.ROCK) end
  frame = frame - Walls.ROCK
  if frame < Walls.OPEN then return 1 - smooth(frame / Walls.OPEN), 0 end
end

-- The four corners of the back wall.
function Walls.corners(closed, tilt)
  local w = (WIDTH + (ROOM_WIDTH - WIDTH) * closed) / 2
  local h = (HEIGHT + (ROOM_HEIGHT - HEIGHT) * closed) / 2
  local c, s = math.cos(tilt * TILT), math.sin(tilt * TILT)
  local out = {}
  for i, corner in ipairs({ { -w, -h }, { w, -h }, { w, h }, { -w, h } }) do
    out[i] = { WIDTH / 2 + corner[1] * c - corner[2] * s, HEIGHT / 2 + corner[1] * s + corner[2] * c }
  end
  return out
end

local function mix(a, b, t) return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t end

-- A panel with corners a, b, c, d and its grid.
local function panel(a, b, c, d, color, alpha)
  love.graphics.setColor(color[1], color[2], color[3], 0.38 * alpha)
  love.graphics.polygon("fill", a[1], a[2], b[1], b[2], c[1], c[2], d[1], d[2])
  love.graphics.setColor(1, 0.85, 1, 0.8 * alpha)
  for i = 0, CELLS do
    local t = i / CELLS
    local x0, y0 = mix(a, b, t)
    local x1, y1 = mix(d, c, t)
    love.graphics.line(x0, y0, x1, y1)
    x0, y0 = mix(a, d, t)
    x1, y1 = mix(b, c, t)
    love.graphics.line(x0, y0, x1, y1)
  end
end

local function draw(sprite)
  local inner = Walls.corners(sprite.closed, sprite.tilt)
  for _, side in ipairs(SIDES) do
    panel(OUTER[side[1]], OUTER[side[2]], inner[side[2]], inner[side[1]], side[3], sprite.closed)
  end
  panel(inner[1], inner[2], inner[3], inner[4], { 0.35, 0.25, 0.8 }, sprite.closed)
  love.graphics.setColor(1, 1, 1, 1)
end

-- Adds the walls to the engine's sprite movements.
function Walls.install()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  local release = require("src.core.game3.battle.anim_sprites").release
  callbacks[CALLBACK] = function(sprite)
    sprite.age = (sprite.age or -1) + 1
    sprite.closed, sprite.tilt = Walls.at(sprite.age)
    if not sprite.closed then return release(sprite) end
    sprite._pz, sprite.z, sprite.customDraw = nil, BEHIND_ALL, draw
  end
end

return Walls
