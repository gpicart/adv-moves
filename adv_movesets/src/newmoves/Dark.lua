-- New Dark moves (record format: docs/dev/new-moves.md).
local Moves = {}
local Flight, DarkBeam  -- of this folder; DARK_PULSE's `install` loads them
local blades            -- Blades.lua, the same with NIGHT_SLASH's

-- A step's sprite, moved the way of another one: the engine draws a
-- template's own sheet, so to change the picture the movement is changed.
local function moved(step, callback)
  step.callback = callback
  return step
end

-- Two great cuts of darkness that cross on the target, and a third, longer,
-- through both.
local function nightSlash(kit)
  local function cut(sound, size)
    return { kit.sound(sound), kit.shake("target", size, 3), blades.rest(kit, blades.CUT) }
  end
  return kit.script(kit.background(1, {
    kit.lunge(4, 6), kit.delay(4), blades.dark(),
    cut("SE_M_RAZOR_WIND", 2), cut("SE_M_RAZOR_WIND", 2), cut("SE_M_CUT", 6),
    kit.flash(kit.rgb(20, 8, 31), { speed = 2, times = 2 })[1],
  }))
end

-- A dark fist that comes up from below before the foe can move.
local function suckerPunch(kit)
  local fist, splat = kit.part("KARATE_CHOP", "KarateChop"), kit.part("POUND", "BasicHitSplat")
  local dark = kit.rgb(14, 8, 24)
  return kit.script(kit.background(1, {
    kit.sound("SE_M_FAINT_ATTACK", "user"), kit.lunge(5, 7), kit.delay(3),
    fist({ -10, 40, 0, -4, 10, 1, 0, 0 }, { on = "target" }), kit.delay(10),
    splat({ 0, -4, 1, 0 }, { on = "target" }), kit.sound("SE_M_MEGA_KICK2"),
    kit.flash(kit.rgb(31, 31, 31), { on = "background", speed = 1, strength = 12 })[1],
    kit.task("ShakeMon", { 1, 0, 6, 14, 1 }),
  }), { colors = { HANDS_AND_FEET = dark, IMPACT = kit.rgb(18, 6, 28) }, behind = "target" })
end

-- The user's cry, in dark jagged lines and waves that reach the foe.
local function snarl(kit)
  local line, wave = kit.part("ROAR", "RoarNoiseLine"), kit.part("METAL_SOUND", "MetalSound")
  local function bark()
    return { line({ 24, -8, 0 }), line({ 24, 0, 2 }), line({ 24, 8, 1 }), wave({ 16, 0, 0, 0, 24, 0 }), kit.delay(12) }
  end
  local dark = kit.rgb(17, 5, 24)
  return kit.script({
    kit.flash(kit.rgb(4, 0, 8), { on = "background", speed = 8, strength = 9 })[1],
    kit.task("SoundTask_PlayDoubleCry", { 0, 2 }), kit.shake("user", 2, 16),
    bark(), bark(), kit.shake("target", 3, 18), bark(),
    kit.wait(), kit.task("SoundTask_WaitForCry", {}, 5),
  }, { colors = { NOISE_LINE = dark, METAL_SOUND_WAVES = dark } })
end

-- The dark closes in, a violet spark swells before the user's mouth, and
-- a ray wound in dark loops shoots out of it.
local function darkPulse(kit)
  local mouth, dusk = { "ahead", 20, 4 }, kit.rgb(3, 1, 9)
  local function sky(from, to) return kit.task("BlendBattleAnimPal", { 1, 1, from, to, dusk }, 10) end
  local function shot(tag, size, path)
    path.from, path.sub = mouth, 40
    return Flight.step(tag, size, size, path)
  end
  local violet = kit.rgb(26, 8, 31)
  return kit.script({
    sky(0, 11), kit.sound("SE_M_PSYBEAM", "user"), kit.wait(),
    shot("RED_BALL", 32, { frames = 24, size = { 0.1, 0.6 } }), kit.shake("user", 1, 10), kit.wait(),
    kit.sound("SE_M_HYPER_BEAM", "user"), kit.lunge(3, 3),
    shot("ORBS", 8, { frames = 70, to = { "target", 0, 0 }, draw = DarkBeam.draw }), kit.delay(8),
    kit.shake("target", 4, 26), kit.flash(violet, { speed = 4, times = 3, strength = 11 })[1],
    kit.delay(20), kit.sound("SE_M_HYPER_BEAM", "user"), kit.wait(), sky(11, 0),
  }, { colors = { RED_BALL = violet } })
end

-- The user sways from side to side, and a little devil comes out of it.
local function nastyPlot(kit)
  local devil, glint = kit.part("LOVELY_KISS", "Devil"), kit.part("SCARY_FACE", "EyeSparkle")
  local violet = kit.rgb(18, 6, 26)
  return kit.script(kit.background(1, {
    kit.task("SwayMon", { 0, 10, 1536, 4, 0 }), kit.sound("SE_M_NIGHTMARE", "user"), kit.delay(16),
    moved(devil({ 0, -14, -18, 60, 0 }, { on = "user", sub = 40 }), "RaiseSprite"), kit.delay(34),
    kit.sound("SE_M_NIGHTMARE", "user"), kit.wait(),
    glint({ -10, -8 }), glint({ 10, -8 }), kit.sound("SE_M_LEER", "user"),
    kit.flash(violet, { on = "user", speed = 3, times = 2, strength = 10 })[1],
  }), { colors = { DEVIL = violet } })
end

-- The user pulls the foe off its feet, turns it over in the air and
-- slams it down with its own weight.
local function foulPlay(kit)
  local slide, home = kit.part("SLAM", "SlideMonToOffset"), kit.part("SLAM", "SlideMonToOriginalPos")
  local splat, dust = kit.part("POUND", "BasicHitSplat"), kit.part("OCTAZOOKA", "OctazookaSmoke")
  local dark = kit.rgb(14, 4, 22)
  return kit.script(kit.background(1, {
    slide({ 0, 22, 0, 0, 4 }), kit.sound("SE_M_VITAL_THROW", "user"), kit.delay(6),
    slide({ 1, 22, 4, 0, 5 }), kit.sound("SE_M_BIND"), kit.delay(10),
    slide({ 1, 8, -30, 0, 8 }), kit.task("RotateMonSpriteToSide", { 16, 4096, 1, 2 }),
    kit.sound("SE_M_SKY_UPPERCUT"), kit.delay(16),
    slide({ 1, 0, 10, 0, 4 }), kit.delay(4),
    splat({ 0, 10, 1, 0 }, { on = "target" }), dust({ -26, 24, 1, 0 }), dust({ 26, 24, 1, 0 }),
    kit.sound("SE_M_MEGA_KICK2"), kit.task("HorizontalShake", { 5, 6, 14 }, 5),
    kit.flash(dark, { speed = 2, times = 2, strength = 11 })[1], kit.delay(16),
    home({ 0, 0, 6 }), home({ 1, 0, 6 }),
  }), { colors = { IMPACT = dark, GRAY_SMOKE = dark } })
end

-- The engine's claw always falls on the target; this one, on the user
-- and larger.
local function installClaw()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  local P = require("src.core.game3.battle.anim_port.g1_pret")
  callbacks.AdvClawOnUser = function(sprite)
    if not sprite._advPlaced then
      sprite._advPlaced = true
      local vm, args = sprite._vm, sprite._op.args
      local user, target = P.atk(vm), P.tgt(vm)
      sprite._args = { args[1] + P.coord(vm, user, P.X_2) - P.coord(vm, target, P.X_2),
        args[2] + P.coord(vm, user, P.Y_PIC_OFFSET) - P.coord(vm, target, P.Y_PIC_OFFSET), args[3] }
    end
    callbacks.ClawSlash(sprite)
    sprite.scaleX, sprite.scaleY = 1.6, 1.6
  end
end

-- Two claws cross in an X over the user, twice, and it catches the light.
local function honeClaws(kit)
  local claw, glint = kit.part("METAL_CLAW", "ClawSlash"), kit.part("SCARY_FACE", "EyeSparkle")
  local function swipe(side)  -- 0 falls to the right, 1 to the left
    return { moved(claw({ 0, 12, side }, { sub = 40 }), "AdvClawOnUser"),
      kit.sound("SE_M_RAZOR_WIND", "user"), kit.shake("user", 2, 4) }
  end
  return kit.script({
    swipe(0), kit.delay(6), swipe(1), kit.wait(), kit.delay(6),
    swipe(0), swipe(1), kit.sound("SE_M_CUT", "user"), kit.wait(),
    kit.sound("SE_M_HARDEN", "user"), kit.task("MetallicShine", { 0, 0, 0 }, 5), kit.delay(30),
    glint({ -12, -14 }), glint({ 12, -14 }), kit.sound("SE_M_DETECT", "user"),
  }, { colors = { CLAW_SLASH = kit.rgb(18, 10, 28) } })
end

Moves.NIGHT_SLASH = {
  name = "NIGHT SLASH", type = "DARK", power = 70, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "HIGH_CRITICAL",
  description = "Slashes from the dark. Often a critical.",
  standIn = "SLASH",
  install = function(_, load)
    blades = load("newmoves.Blades")
    blades.install()
  end,
  anim = nightSlash,
}

-- Whether the target is still to use an attack this turn.  Outside a
-- turn there is no plan to read, and the move just hits.
local function aboutToAttack(M)
  local plan = M.st and M.st.turnActions
  if not plan then return true end
  if M.target.expMovedThisTurn then return false end
  local Moves3, State = require("src.core.game3.battle.moves"), require("src.core.game3.battle.state")
  for _, action in ipairs(plan) do
    if action.battler == State.idOf(M.target) and not action.finished then
      return action.kind == "move" and action.move ~= nil and (Moves3.get(action.move).power or 0) > 0
    end
  end
  return false
end

Moves.SUCKER_PUNCH = {
  name = "SUCKER PUNCH", type = "DARK", power = 70, accuracy = 100, pp = 5,
  category = "physical", contact = true, priority = 1,
  before = function(M) return not aboutToAttack(M) and "fail" or nil end,
  description = "Strikes first. Fails if the foe isn't attacking.",
  standIn = "PURSUIT",
  anim = suckerPunch,
}

Moves.SNARL = {
  name = "SNARL", type = "DARK", power = 55, accuracy = 95, pp = 15,
  category = "special", sound = true, target = "both",
  effect = "SPECIAL_ATTACK_DOWN_HIT", chance = 100,
  description = "Yells at the foes. It lowers SP. ATK.",
  standIn = "BITE",
  anim = snarl,
}

Moves.DARK_PULSE = {
  name = "DARK PULSE", type = "DARK", power = 80, accuracy = 100, pp = 15,
  category = "special",
  effect = "FLINCH_HIT", chance = 20,
  description = "A wave of dark thoughts. The foe may flinch.",
  standIn = "CRUNCH",
  anim = darkPulse,
  install = function(_, load)
    Flight, DarkBeam = load("newmoves.Flight"), load("newmoves.DarkBeam")
    Flight.install()
  end,
}

Moves.NASTY_PLOT = {
  name = "NASTY PLOT", type = "DARK", power = 0, accuracy = 0, pp = 20,
  category = "status", target = "user",
  effect = "SPECIAL_ATTACK_UP_2",
  description = "Evil thoughts sharply raise SP. ATK.",
  standIn = "TAIL_GLOW",
  anim = nastyPlot,
}

-- The target's Attack and its stages in place of the user's; the rest
-- (level, item, ability, burn) stays the user's.
local function withTheirAttack(attacker, defender, fx)
  local mon = defender.mon or defender
  local attack = defender.expTransform and defender.expTransform.attack or mon.attack
  local view = fx.view(attacker, { attack = attack }, { attack = (defender.stages or {}).attack or 0 })
  if attacker.expTransform then
    view.expTransform = setmetatable({ attack = attack }, { __index = attacker.expTransform })
  end
  return view, defender
end

Moves.FOUL_PLAY = {
  name = "FOUL PLAY", type = "DARK", power = 95, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  battlers = withTheirAttack,
  description = "Turns the foe's own ATTACK against it.",
  standIn = "FAINT_ATTACK",
  anim = foulPlay,
}

Moves.HONE_CLAWS = {
  name = "HONE CLAWS", type = "DARK", power = 0, accuracy = 0, pp = 15,
  category = "status", target = "user",
  status = function(M, fx)
    local stages = M.user.stages
    if (stages.attack or 0) >= 6 and (stages.accuracy or 0) >= 6 then return "fail" end
    M:attackAnimation()
    fx.stage(M, M.user, "attack", 1)
    fx.stage(M, M.user, "accuracy", 1)
  end,
  description = "Sharpens its claws. Ups ATTACK and accuracy.",
  standIn = "SHARPEN",
  anim = honeClaws,
  install = installClaw,
}

return Moves
