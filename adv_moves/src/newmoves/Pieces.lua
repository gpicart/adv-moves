-- Sprites moved by a movement of our own, for what the native ones cannot
-- do: any sheet at any size and angle, on a straight way from one point to
-- another (docs/dev/new-moves.md, AnimKit.lua).
local Pieces = {}

local NAME, CUT, STAR = "AdvPiece", "AdvCut", "AdvStar"

local function between(from, to, part) return from + (to - from) * part end

-- Quick at first and slower at the end, as something thrown.
local function eased(part) return 1 - (1 - part) * (1 - part) end

local function place(sprite, spec, age)
  local part = eased(math.min(1, age / spec.frames))
  local side = sprite._reversed and -1 or 1  -- a foe's move is seen mirrored
  sprite.ox = side * between(spec.x, spec.toX, part)
  sprite.oy = between(spec.y, spec.toY, part)
  local scale = between(spec.scale, spec.toScale, part)
  sprite.scaleX, sprite.scaleY = scale, scale
  sprite.rotation = side * math.rad(spec.angle)
  sprite.hFlip, sprite.vFlip = (spec.flip or false) ~= (side < 0), spec.upsideDown or false
  local frame = spec.show[math.floor(age / spec.every) % #spec.show + 1]
  sprite.quadY = frame * spec.h
  sprite.alpha = spec.fade and age > spec.life - spec.fade and (spec.life - age) / spec.fade or 1
end

-- The sprite's step, once a frame.
local function step(sprite)
  local spec, age = sprite._op.piece, sprite._advAge or 0
  if age >= spec.life then return require("src.core.game3.battle.anim_sprites").release(sprite) end
  place(sprite, spec, age)
  sprite._advAge = age + 1
end

-- A cut is drawn, not a picture made larger, so its edges stay sharp: a
-- long blade, thin at both ends, in three shades one inside the other.
local function drawCut(sprite)
  local spec, age = sprite._op.piece, sprite._advAge
  local side = sprite._reversed and -1 or 1
  local tip = eased(math.min(1, age / spec.frames))
  local x, y = sprite.x + side * spec.x, sprite.y + spec.y
  local dx, dy = side * (spec.toX - spec.x) * tip, (spec.toY - spec.y) * tip
  local long = math.max(1, math.sqrt(dx * dx + dy * dy))
  local thin = math.min(1, (spec.life - age) / spec.fade)  -- it closes as it goes
  for i, color in ipairs(spec.colors) do
    local wide = spec.wide * thin * (1 - (i - 1) * 0.36)
    local nx, ny = -dy / long * wide, dx / long * wide
    local inset = (i - 1) * 0.06
    local ax, ay, bx, by = x + dx * inset, y + dy * inset, x + dx * (1 - inset), y + dy * (1 - inset)
    local mx, my = x + dx * 0.55, y + dy * 0.55
    love.graphics.setColor(color[1] / 31, color[2] / 31, color[3] / 31, 1)
    love.graphics.polygon("fill", ax, ay, mx + nx, my + ny, bx, by, mx - nx, my - ny)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- One star of `points` spikes from `inner` to `outer` pixels, every other
-- spike a little shorter.
local function starLayer(x, y, layer, size, turn)
  local color, rim = layer.color, {}
  love.graphics.setColor(color[1] / 31, color[2] / 31, color[3] / 31, 1)
  local slice = 2 * math.pi / layer.points
  local function at(angle, reach) return x + math.cos(angle) * reach * size, y + math.sin(angle) * reach * size end
  for i = 0, layer.points - 1 do
    local angle = turn + i * slice
    local ax, ay = at(angle - slice / 2, layer.inner)
    local bx, by = at(angle, layer.outer * (i % 2 == 0 and 1 or layer.short or 1))
    local cx, cy = at(angle + slice / 2, layer.inner)
    love.graphics.polygon("fill", ax, ay, bx, by, cx, cy)
    rim[#rim + 1], rim[#rim + 2] = ax, ay
  end
  love.graphics.polygon("fill", rim)
end

local function drawStar(sprite)
  local spec, age = sprite._op.piece, sprite._advAge
  local side = sprite._reversed and -1 or 1
  local size = math.min(1, age / spec.frames, (spec.life - age) / spec.fade)
  for _, layer in ipairs(spec.layers) do
    starLayer(sprite.x + side * spec.x, sprite.y + spec.y, layer, size, math.rad(layer.angle or spec.angle or 0))
  end
  love.graphics.setColor(1, 1, 1, 1)
end

local function drawnStep(draw)
  return function(sprite)
    local age = (sprite._advAge or 0) + 1
    if age >= sprite._op.piece.life then return require("src.core.game3.battle.anim_sprites").release(sprite) end
    sprite._advAge, sprite.customDraw = age, draw
  end
end

function Pieces.install()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  callbacks[NAME], callbacks[CUT], callbacks[STAR] = step, drawnStep(drawCut), drawnStep(drawStar)
end

local function drawn(callback, spec)
  spec.life = spec.frames + spec.hold + spec.fade
  return { op = "createsprite", template = "gAdvPieceSpriteTemplate", callback = callback, tag = "IMPACT",
    w = 32, h = 32, animBattler = "target", subpriority = 10, args = { 0, 0 }, piece = spec }
end

-- A cut over the target from { x, y } to { toX, toY }: `frames` to open,
-- `hold` still and `fade` to close, `wide` pixels to each side.  colors:
-- its shades from the edge in, { r, g, b } each 0 to 31.
function Pieces.cut(spec) return drawn(CUT, spec) end

-- A burst of spikes at { x, y } of the target, drawn as the cut is: it
-- opens, stays and closes in as many frames.  layers, from the back to the
-- front: { points =, outer =, inner =, color =, short =, angle = }.
function Pieces.star(spec) return drawn(STAR, spec) end

-- A step for kit.script: sheet's pictures from { x, y } to { toX, toY },
-- counted from the middle of the user or the target, in `frames` frames.
-- spec: on ("target"), x, y, toX, toY, frames (12), hold (0, still at the
-- end), scale (1), toScale, angle (0, in degrees), flip, upsideDown, show
-- ({ 0 }, the sheet's pictures by turns, `every` frames each), fade (the
-- last frames in which it vanishes), w, h (32), sub (40).
function Pieces.piece(sheet, spec)
  local own = { x = 0, y = 0, frames = 12, hold = 0, scale = 1, angle = 0, show = { 0 }, every = 2,
    w = 32, h = 32 }
  for k, v in pairs(spec) do own[k] = v end
  own.toX, own.toY, own.toScale = own.toX or own.x, own.toY or own.y, own.toScale or own.scale
  own.life = own.frames + own.hold
  return { op = "createsprite", template = "gAdvPieceSpriteTemplate", callback = NAME, tag = sheet, w = own.w,
    h = own.h,
    animBattler = own.on == "user" and "attacker" or "target", subpriority = own.sub or 40, args = { 0, 0 },
    piece = own }
end

-- `count` pieces flying off a point in every direction: make(i, dx, dy,
-- degrees) gives each, dx and dy its direction.
function Pieces.burst(count, make, from)
  local out = {}
  for i = 1, count do
    local degrees = (from or 0) + (i - 1) * 360 / count
    local turn = math.rad(degrees)
    out[i] = make(i, math.cos(turn), math.sin(turn), degrees)
  end
  return out
end

-- Dust the user kicks up as it starts to run.
local function dust(x)
  local out = {}
  for i = 0, 4 do
    out[i + 1] = Pieces.piece("SPEED_DUST", { on = "user", x = x - i * 5, y = 14 - i * 3, toX = x - 14 - i * 9,
      toY = 8 - i * 6, w = 16, h = 16, show = { 0, 1, 2 }, every = 5, frames = 15, fade = 5 })
  end
  return out
end

-- The user runs to the target, `during` happens there, and it runs back.
function Pieces.dash(kit, during)
  return { dust(-6), kit.task("SlideMonToOffset", { 0, 78, -30, 1, 9 }), kit.delay(9), during,
    kit.sound("SE_M_JUMP_KICK", "both"), kit.task("SlideMonToOriginalPos", { 0, 0, 11 }), kit.delay(11) }
end

return Pieces
