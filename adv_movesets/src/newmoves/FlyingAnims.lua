-- Animations of the new Flying moves (docs/dev/new-moves.md, AnimKit.lua).
local Pieces = require((...):gsub("FlyingAnims$", "Pieces"))
local BlueBird = require((...):gsub("FlyingAnims$", "BlueBird"))
local Blades = require((...):gsub("FlyingAnims$", "Blades"))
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

-- Three blades of air fly at the target; the last one cuts right across it.
function Anims.airSlash(kit)
  local colors = { AIR_WAVE = sky(kit), SPEED_DUST = kit.rgb(16, 24, 31) }
  return kit.script({
    kit.sound("SE_M_GUST", "user"), Blades.thrown(Blades.AIR),
    Blades.landing(kit, sky(kit), "SE_M_RAZOR_WIND", "SE_M_RAZOR_WIND"),
    kit.sound("SE_M_CUT"),
    Pieces.cut({ x = 36, y = -34, toX = -36, toY = 32, frames = 3, hold = 5, fade = 8, wide = 5,
      colors = { { 4, 11, 24 }, { 14, 24, 31 }, { 31, 31, 31 } } }),
    kit.shake("target", 5, 10), air(0, 0, 46, 9), kit.delay(5), air(0, 0, 34, 27),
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

local BLUE_BLAST = {
  { points = 13, outer = 42, inner = 18, short = 0.62, color = { 2, 6, 23 } },
  { points = 13, outer = 36, inner = 16, short = 0.62, color = { 6, 16, 31 } },
  { points = 11, outer = 24, inner = 11, short = 0.7, angle = 11, color = { 31, 31, 31 } },
}

-- Feathers blown off the blow: out at first, then down.
local function feathers()
  local out = {}
  for i, way in ipairs({ { -46, -18 }, { 40, -30 }, { -26, 26 }, { 48, 12 }, { -8, -42 }, { 20, 30 } }) do
    out[i] = piece("WHITE_FEATHER", { x = way[1] * 0.2, y = way[2] * 0.2, toX = way[1], toY = way[2] + 8,
      angle = i * 50, flip = i % 2 == 0, frames = 30, fade = 10, scale = 0.8 })
  end
  return out
end

-- Blue fire rises round the user, which shoots up into the sky and comes
-- down as a bird of that fire, through the target.
function Anims.braveBird(kit)
  local blue, flame = kit.rgb(8, 18, 31), kit.part("ENDURE", "EndureEnergy")
  local aura = {}
  for i, x in ipairs({ -22, 14, -6, 24, -16, 6 }) do aura[i] = { flame({ 0, x, 26, 2 }), kit.delay(3) } end
  return kit.script({
    kit.task("BlendBattleAnimPal", { 1, 1, 0, 7, kit.rgb(1, 3, 10) }, 10),
    kit.task("BlendBattleAnimPal", { 2, 1, 0, 12, blue }, 10), kit.sound("SE_M_FLAME_WHEEL2", "user"), aura,
    kit.shake("user", 2, 5), kit.delay(8),
    kit.sound("SE_M_FLY", "user"), kit.task("SlideMonToOffset", { 0, 0, -130, 0, 9 }), kit.delay(11),
    kit.sound("SE_M_SKY_UPPERCUT", "both"), BlueBird.dive(), kit.delay(BlueBird.HIT - 1),
    kit.sound("SE_M_MEGA_KICK2"), Pieces.star({ x = 0, y = 0, frames = 2, hold = 5, fade = 6, layers = BLUE_BLAST }),
    kit.shake("target", 8, 18), feathers(), kit.flash(blue, { speed = 1, times = 2 })[1], kit.delay(16),
    kit.sound("SE_M_WING_ATTACK", "user"), kit.task("SlideMonToOriginalPos", { 0, 0, 12 }), kit.delay(12),
    kit.task("BlendBattleAnimPal", { 2, 1, 12, 0, blue }, 10),
    kit.task("BlendBattleAnimPal", { 1, 1, 7, 0, kit.rgb(1, 3, 10) }, 10),
  }, { colors = { FOCUS_ENERGY = blue, WHITE_FEATHER = kit.rgb(18, 25, 31) } })
end

return Anims
