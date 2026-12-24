-- Sprites that move as we say, for the animations the game's own parts
-- cannot make: any sheet, from one place to another, growing, fading,
-- turning or going round.  Flight.step is a step for kit.script; the
-- engine's player runs it through the callback Flight.install adds.
local Flight = {}

local CALLBACK = "AdvMovesFlight"

-- A sprite of sheet `tag` (its frames are w by h) for `frames` frames.
--   from, to   { who, x, y }: "user" or "target" and pixels from its middle,
--              x towards the other side; "ahead" is the user with y turned
--              round too for the foe, so it is always the way it faces
--   late       frames it waits, unseen, before it starts
--   size       { first, last }, 1 = as it is
--   alpha      { first, last }, 0 to 1
--   arc        pixels it rises halfway
--   orbit      { x radius, y radius, start, turns, radius left at the end }
--              (start and turns in whole turns)
--   spin       turns while it lives; angle: where it starts, in turns
--   cell       the frame of the sheet it shows, from 0
--   flip       true: left and right swapped
--   cells      { first, last }: goes through these frames once
--   mon        "user" or "target": that Pokemon's shadow, not a sheet;
--              flat: its height, 1 = as it is (lying on the ground)
--   draw       function(sprite) that draws it, not a sheet (EnergyBall.lua)
--   sub        layer, as in kit.part: higher is nearer the front, 64 + n is
--              n behind the Pokemon it starts at
function Flight.step(tag, w, h, path)
  return { op = "createsprite", template = "gAdvMovesFlightSpriteTemplate", callback = CALLBACK, tag = tag,
    w = w, h = h, animBattler = path.from[1] == "target" and "target" or "attacker",
    subpriority = path.sub or 2, args = {}, path = path }
end

local function place(vm, at)
  local who, x, y = at[1], at[2], at[3]
  local foe = vm:attackerSide() == "enemy"
  local cx, cy = vm:battlerCenter(who == "target" and vm:targetId() or vm:attackerId())
  return cx + (foe and -x or x), cy + (foe and who == "ahead" and -y or y)
end

local function between(range, t) return range[1] + (range[2] - range[1]) * t end

local function drawShadow(sprite)
  love.graphics.setColor(0, 0, 0, sprite.alpha)
  love.graphics.draw(sprite.monImage, sprite.x + sprite.ox, sprite.y + sprite.oy, 0,
    sprite.scaleX, sprite.scaleY, 32, 32)
  love.graphics.setColor(1, 1, 1, 1)
end

local function start(sprite, path, battlerPic)
  local vm = sprite._vm
  sprite.x0, sprite.y0 = place(vm, path.from)
  sprite.x1, sprite.y1 = place(vm, path.to or path.from)
  sprite.mirror = vm:attackerSide() == "enemy" and -1 or 1
  sprite.age = -(path.late or 0)
  sprite.hFlip = path.flip and true or false
  sprite.customDraw = path.draw
  if path.mon then
    local id = path.mon == "target" and vm:targetId() or vm:attackerId()
    local pic = battlerPic(id)
    sprite.monImage = pic and pic.image
    sprite.customDraw = sprite.monImage and drawShadow or function() end
  end
end

local function goRound(orbit, t, mirror)
  local angle = (orbit[3] + orbit[4] * t) * 2 * math.pi
  local radius = 1 + ((orbit[5] or 1) - 1) * t
  return orbit[1] * radius * math.cos(angle) * mirror, orbit[2] * radius * math.sin(angle)
end

-- Where and how the sprite is at `t`, 0 to 1 of its life.
local function pose(sprite, path, t)
  local dx, dy = 0, 0
  if path.orbit then dx, dy = goRound(path.orbit, t, sprite.mirror) end
  sprite.x = between({ sprite.x0, sprite.x1 }, t) + dx
  sprite.y = between({ sprite.y0, sprite.y1 }, t) + dy - (path.arc or 0) * math.sin(math.pi * t)
  local size = path.size and between(path.size, t) or 1
  sprite.scaleX, sprite.scaleY = size, size * (path.flat or 1)
  sprite.alpha = path.alpha and between(path.alpha, t) or 1
  sprite.rotation = ((path.angle or 0) + (path.spin or 0) * t) * 2 * math.pi * sprite.mirror
  local cell = path.cell or 0
  if path.cells then cell = math.min(path.cells[2], math.floor(between({ path.cells[1], path.cells[2] + 1 }, t))) end
  sprite.quadY = cell * sprite._baseH
end

-- Adds the movement to the engine's; safe to call from several moves.
function Flight.install()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  local release = require("src.core.game3.battle.anim_sprites").release
  local battlerPic = require("src.core.game3.battle.ui").battlerPic
  callbacks[CALLBACK] = function(sprite)
    local path = sprite._op.path
    if not sprite.age then start(sprite, path, battlerPic) end
    if sprite.age > path.frames then return release(sprite) end
    sprite.visible = sprite.age >= 0
    pose(sprite, path, math.max(0, sprite.age / path.frames))
    sprite.age = sprite.age + 1
  end
end

return Flight
