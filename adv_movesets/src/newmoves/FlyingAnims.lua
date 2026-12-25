-- Animations of the new Flying moves (docs/dev/new-moves.md, AnimKit.lua).
local Pieces = require((...):gsub("FlyingAnims$", "Pieces"))
local piece = Pieces.piece

local Anims = {}

local function sky(kit) return kit.rgb(12, 22, 31) end

-- Air thrown off a point of the target: small white puffs, and a few
-- streaks among them.
local function air(x, y, reach, from)
  return Pieces.burst(12, function(i, dx, dy, degrees)
    local far = reach * (0.6 + i * 5 % 12 / 20)
    local spec = { x = x + dx * 8, y = y + dy * 8, toX = x + dx * far, toY = y + dy * far * 0.8, frames = 16, fade = 7 }
    if i % 4 == 0 then
      spec.h, spec.angle, spec.scale, spec.toScale = 16, degrees, 0.4, 0.8
      return piece("AIR_WAVE", spec)
    end
    spec.w, spec.h, spec.show, spec.every, spec.scale = 16, 16, { 0, 1, 2 }, 6, 1.2
    return piece("SPEED_DUST", spec)
  end, from)
end

-- One long diagonal cut across the target, and the air it lets loose.
function Anims.airSlash(kit)
  local colors = { AIR_WAVE = sky(kit), SPEED_DUST = kit.rgb(16, 24, 31) }
  return kit.script({
    kit.sound("SE_M_GUST", "user"), kit.lunge(5, 4), kit.delay(8),
    kit.sound("SE_M_RAZOR_WIND"),
    Pieces.cut({ x = 36, y = -34, toX = -36, toY = 32, frames = 6, hold = 12, fade = 8, wide = 5,
      colors = { { 5, 13, 27 }, { 14, 24, 31 }, { 31, 31, 31 } } }),
    kit.delay(10), kit.sound("SE_M_CUT"), kit.shake("target", 5, 10), kit.flash(sky(kit), { speed = 2 })[1],
    air(0, 0, 46, 9), kit.delay(5), air(0, 0, 34, 27),
  }, { colors = colors })
end

-- A blow of Acrobatics: a star of light with air bursting out of it.
local function strike(kit, x, y, big)
  local glow = { x = x, y = y, frames = 4, hold = 6, show = { 1, 2, 3 }, every = 3, scale = 0.7,
    toScale = big and 1.6 or 1.1 }
  return { piece("LEER", glow), air(x, y, big and 48 or 26, x),
    kit.sound(big and "SE_M_COMET_PUNCH" or "SE_M_WING_ATTACK") }
end

-- After AttackerFadeToInvisible: the user stays unseen, and see-through
-- sprites are drawn again.
Anims.GONE = { { op = "invisible", battler = "attacker" }, { op = "setalpha", eva = 12, evb = 8 } }

-- The user loops in the air, vanishes, and strikes from four sides.
function Anims.acrobatics(kit)
  local hits = {}
  for i, at in ipairs({ { -20, -16 }, { 20, 12 }, { 20, -16 }, { -20, 12 } }) do
    hits[i] = { strike(kit, at[1], at[2]), kit.delay(6) }
  end
  return kit.script({
    kit.sound("SE_M_JUMP_KICK", "user"), kit.task("TranslateMonElliptical", { 0, 14, 14, 2, 4 }), kit.wait(),
    kit.sound("SE_M_SWIFT", "user"), kit.task("AttackerFadeToInvisible", { 0 }, 5), kit.wait(), Anims.GONE,
    kit.shake("target", 3, 14), hits, strike(kit, 0, 0, true), kit.flash(sky(kit), { speed = 2 })[1], kit.wait(),
    kit.task("InitAttackerFadeFromInvisible"), kit.task("AttackerFadeFromInvisible", { 1 }, 5),
  }, { colors = { LEER = sky(kit), AIR_WAVE = sky(kit), SPEED_DUST = kit.rgb(16, 24, 31) }, behind = "user" })
end

return Anims
