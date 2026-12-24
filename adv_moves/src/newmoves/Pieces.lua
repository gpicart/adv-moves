-- Sprites moved by a movement of our own, for what the native ones cannot
-- do: any sheet at any size and angle, on a straight way from one point to
-- another (docs/dev/new-moves.md, AnimKit.lua).
local Pieces = {}

local NAME = "AdvPiece"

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

function Pieces.install()
  require("src.core.game3.battle.anim_callbacks")[NAME] = step
end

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
