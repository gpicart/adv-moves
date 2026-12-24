-- New Flying moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- Air in motion: wind lines over a Pokemon, one every `gap` frames.
local function windLines(line, on, frames, gap, kit)
  local steps = {}
  for i = 0, 5 do
    steps[#steps + 1] = line({ 0, i * 8 - 16, on == "user" and 0 or 1, frames, i % 5 }, { on = on })
    if gap > 0 then steps[#steps + 1] = kit.delay(gap) end
  end
  return steps
end

-- After AttackerFadeToInvisible: the user stays unseen, and see-through
-- sprites (the splats) are drawn again.
local gone = { { op = "invisible", battler = "attacker" }, { op = "setalpha", eva = 12, evb = 8 } }

Moves.BRAVE_BIRD = {
  name = "BRAVE BIRD", type = "FLYING", power = 120, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "DOUBLE_EDGE",
  description = "A reckless dive that also hurts the user.",
  standIn = "DOUBLE_EDGE",
  -- The user burns blue and becomes a blue bird that goes through the
  -- target; feathers fly off the blow.
  anim = function(kit)
    local blue = kit.rgb(8, 18, 31)
    local bird = kit.part("SKY_ATTACK", "SkyAttackBird")
    local splat, feather = kit.part("TACKLE", "BasicHitSplat"), kit.part("FEATHERDANCE", "FallingFeather")
    return kit.script({
      kit.sound("SE_M_FLAME_WHEEL", "user"), kit.shake("user", 2, 14),
      kit.task("BlendBattleAnimPal", { 2, 1, 0, 14, blue }, 10), kit.wait(),
      kit.task("AttackerFadeToInvisible", { 0 }, 5), kit.wait(), gone,
      kit.sound("SE_M_SKY_UPPERCUT", "user"), bird({}), kit.delay(14),
      splat({ 0, 0, 1, 0 }), kit.sound("SE_M_MEGA_KICK2"), kit.shake("target", 7, 16),
      kit.flash(blue, { speed = 2, times = 2 })[1],
      feather({ 0, -12, 32, 2, 104, 11304, 32, 1 }), feather({ 0, -12, 224, 2, 104, 11304, 32, 1 }),
      kit.delay(6), splat({ -18, 12, 1, 2 }), feather({ 0, -12, 128, 2, 104, 11304, 32, 1 }),
      kit.delay(6), splat({ 18, -12, 1, 2 }), feather({ 0, -12, 96, 2, 104, 11304, 32, 1 }),
      kit.wait(), kit.task("InitAttackerFadeFromInvisible"),
      kit.task("AttackerFadeFromInvisible", { 1 }, 5), kit.wait(),
      kit.task("BlendBattleAnimPal", { 2, 1, 14, 0, blue }, 10),
    }, { colors = { BIRD = blue, IMPACT = blue, WHITE_FEATHER = kit.rgb(18, 25, 31) }, behind = "user" })
  end,
}

Moves.AIR_SLASH = {
  name = "AIR SLASH", type = "FLYING", power = 75, accuracy = 95, pp = 15,
  category = "special",
  effect = "FLINCH_HIT", chance = 30,
  description = "A blade of air. The foe may flinch.",
  standIn = "AIR_CUTTER",
  -- Wind gathers on the user, then three blades of pale blue air.
  anim = function(kit)
    local sky = kit.rgb(14, 26, 31)
    local line, slice = kit.part("WHIRLWIND", "WhirlwindLine"), kit.part("CUT", "CuttingSlice")
    return kit.script({
      kit.sound("SE_M_GUST2", "user"), windLines(line, "user", 24, 2, kit), kit.wait(),
      kit.sound("SE_M_RAZOR_WIND2", "both"),
      slice({ 40, -32, 0 }), kit.delay(6), kit.sound("SE_M_CUT"),
      slice({ 40, -20, 1 }), kit.shake("target", 3, 14), kit.delay(6), kit.sound("SE_M_CUT"),
      slice({ 28, -40, 0 }), kit.flash(sky, { speed = 2 })[1],
    }, { colors = { CUT = sky, WHIRLWIND_LINES = sky }, behind = "target" })
  end,
}

-- Thunder's rules for the weather, and like it, it reaches a Pokemon in
-- the air (at its normal power).
local SURE = 1000  -- an accuracy no drop of stages brings under 100
Moves.HURRICANE = {
  name = "HURRICANE", type = "FLYING", power = 110, accuracy = 70, pp = 10,
  category = "special",
  effect = "CONFUSE_HIT", chance = 30,
  description = "A fierce wind that may confuse the foe.",
  standIn = "TWISTER",
  before = function(M)
    local weather = require("src.core.game3.battle.rules").weather.effective(M.st, M.adapter)
    M.ignoreOnAir = true
    if weather == "RAIN" then M.accOverride = SURE elseif weather == "SUN" then M.accOverride = 50 end
  end,
  -- A dark storm: three grey-blue tornadoes close in on the target, which
  -- is swept around.
  anim = function(kit)
    local storm = kit.rgb(13, 17, 25)
    local gust, line = kit.part("GUST", "EllipticalGust"), kit.part("WHIRLWIND", "WhirlwindLine")
    local splat = kit.part("TACKLE", "BasicHitSplat")
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 10, 0 }, 10), kit.wait(),
      kit.sound("SE_M_TWISTER"), gust({ 0, -20 }), kit.delay(10),
      kit.sound("SE_M_GUST"), gust({ -22, -8 }), windLines(line, "target", 50, 2, kit),
      gust({ 22, -8 }), kit.sound("SE_M_GUST"),
      kit.task("TranslateMonElliptical", { 1, 14, 5, 3, 4 }), kit.delay(20), kit.sound("SE_M_GUST"),
      kit.wait(), splat({ 0, 0, 1, 1 }), kit.sound("SE_M_GUST2"), kit.shake("target", 5, 12), kit.wait(),
      kit.task("BlendBattleAnimPal", { 1, 1, 10, 0, 0 }, 10),
    }, { colors = { GUST = storm, WHIRLWIND_LINES = storm }, behind = "target" })
  end,
}

Moves.ROOST = {
  name = "ROOST", type = "FLYING", power = 0, accuracy = 0, pp = 5,
  category = "status", target = "user",
  effect = "RESTORE_HP",
  description = "Lands and rests to restore half its HP.",
  standIn = "RECOVER",
  install = function(env, load) load("newmoves.Roost").install(env, load) end,
  -- The user sinks to the ground under its own falling feathers, and
  -- green stars heal it.
  anim = function(kit)
    local feather, star = kit.part("FEATHERDANCE", "FallingFeather"), kit.part("RECOVER", "HealingBlueStar")
    local slide = kit.part("WING_ATTACK", "SlideMonToOffset")
    local back = kit.part("WING_ATTACK", "SlideMonToOriginalPos")
    local fall = {}
    for i, side in ipairs({ 64, 224, 0, 160, 96, 32 }) do
      fall[i] = { feather({ 0, -24, side, 2, 104, 11304, 32, 0x100 }, { on = "user" }), kit.delay(7) }
    end
    return kit.script({
      kit.sound("SE_M_FLY", "user"), slide({ 0, 0, 10, 0, 14 }), fall, kit.delay(16),
      kit.task("BlendMonInAndOut", { 0, kit.rgb(12, 31, 14), 10, 3, 1 }, 5),
      kit.sound("SE_M_MORNING_SUN", "user"),
      star({ -14, 8, 0, 0 }), kit.delay(8), star({ 12, -8, 0, 0 }), kit.delay(8), star({ 0, 2, 0, 0 }),
      kit.wait(), back({ 0, 1, 9 }),
    }, { colors = { BLUE_STAR = kit.rgb(12, 28, 12) } })
  end,
}

Moves.ACROBATICS = {
  name = "ACROBATICS", type = "FLYING", power = 55, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  description = "Twice as strong if the user holds no item.",
  standIn = "AERIAL_ACE",
  powerRule = function(attacker)
    return (tonumber(attacker.item) or 0) == 0 and 110 or 55
  end,
  -- The user loops in the air, vanishes, and strikes from four sides.
  anim = function(kit)
    local sky = kit.rgb(16, 24, 31)
    local splat, line = kit.part("TACKLE", "BasicHitSplat"), kit.part("WHIRLWIND", "WhirlwindLine")
    local hits = {}
    for i, at in ipairs({ { -20, -16 }, { 20, 12 }, { 20, -16 }, { -20, 12 } }) do
      hits[i] = { splat({ at[1], at[2], 1, 2 }), kit.sound("SE_M_WING_ATTACK"), kit.delay(6) }
    end
    return kit.script({
      kit.sound("SE_M_JUMP_KICK", "user"), kit.task("TranslateMonElliptical", { 0, 14, 14, 2, 4 }), kit.wait(),
      kit.sound("SE_M_SWIFT", "user"), kit.task("AttackerFadeToInvisible", { 0 }, 5), kit.wait(),
      gone,
      windLines(line, "target", 26, 0, kit), kit.shake("target", 3, 14), hits,
      splat({ 0, 0, 1, 0 }), kit.sound("SE_M_COMET_PUNCH"), kit.flash(sky, { speed = 2 })[1], kit.wait(),
      kit.task("InitAttackerFadeFromInvisible"), kit.task("AttackerFadeFromInvisible", { 1 }, 5),
    }, { colors = { IMPACT = sky, WHIRLWIND_LINES = sky }, behind = "user" })
  end,
}

return Moves
