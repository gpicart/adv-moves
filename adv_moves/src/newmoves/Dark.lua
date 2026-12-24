-- New Dark moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- A step's sprite, moved the way of another one: the engine draws a
-- template's own sheet, so to change the picture the movement is changed.
local function moved(step, callback)
  step.callback = callback
  return step
end

-- Three crossing slashes in the dark, in violet.
local function nightSlash(kit)
  local slice, violet = kit.part("SLASH", "SlashSlice"), kit.rgb(20, 8, 31)
  return kit.script(kit.background(1, {
    kit.lunge(4, 6), kit.delay(4),
    slice({ 1, -16, -10 }), kit.sound("SE_M_RAZOR_WIND"), kit.delay(5),
    slice({ 1, 14, -2 }), kit.sound("SE_M_RAZOR_WIND"), kit.delay(5),
    slice({ 1, -2, 10 }), kit.sound("SE_M_CUT"), kit.shake("target", 4, 12), kit.delay(14),
    kit.flash(violet, { speed = 2, times = 2 })[1],
  }), { colors = { SLASH = violet } })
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

-- Darkness gathers on the user, then rolls into the foe: black balls in
-- widening rings.
local function darkPulse(kit)
  local gather, ring = kit.part("CALM_MIND", "ThinRingShrinking"), kit.part("HYPER_VOICE", "HyperVoiceRing")
  local ball, waves = kit.part("SHADOW_BALL", "ShadowBall"), {}
  for i = 1, 5 do
    waves[i] = { ring({ 20, 0, 0, 0, 0, 0, 1 }),
      moved(ball({ 12, 0, 0, 0, 26, 0 }), "TranslateAnimSpriteToTargetMonLocation"),
      kit.sound("SE_M_HYPER_BEAM", "user"), i == 3 and kit.shake("target", 3, 24) or {}, kit.delay(7) }
  end
  local dark = kit.rgb(10, 2, 16)
  return kit.script(kit.background(1, {
    gather({ 0, 0, 0, 0 }), kit.sound("SE_M_PSYBEAM", "user"),
    kit.flash(dark, { on = "user", speed = 5, strength = 12 })[1], kit.delay(24),
    waves, kit.flash(dark, { speed = 3, times = 2, strength = 13 })[1],
  }), { colors = { SHADOW_BALL = dark, THIN_RING = dark } })
end

-- A cloud over its head with a little devil in it, and a glint in its eyes.
local function nastyPlot(kit)
  local cloud, devil = kit.part("TAUNT", "ThoughtBubble"), kit.part("LOVELY_KISS", "Devil")
  local glint, violet = kit.part("SCARY_FACE", "EyeSparkle"), kit.rgb(18, 6, 26)
  return kit.script(kit.background(1, {
    cloud({ 0, 60 }), kit.sound("SE_M_METRONOME", "user"), kit.delay(14),
    moved(devil({ 44, -14, -26, 44, 0 }, { on = "user", sub = 0 }), "RaiseSprite"),
    kit.sound("SE_M_NIGHTMARE", "user"), kit.delay(40),
    kit.sound("SE_M_NIGHTMARE", "user"), kit.wait(),
    glint({ -10, -8 }), glint({ 10, -8 }), kit.sound("SE_M_LEER", "user"),
    kit.flash(violet, { on = "user", speed = 3, times = 2, strength = 10 })[1],
  }), { colors = { THOUGHT_BUBBLE = kit.rgb(22, 12, 28), DEVIL = violet } })
end

-- Dark hands take the foe and pull it in; its own strength throws it back.
local function foulPlay(kit)
  local hand, splat = kit.part("KARATE_CHOP", "KarateChop"), kit.part("POUND", "BasicHitSplat")
  local slide, home = kit.part("SLAM", "SlideMonToOffset"), kit.part("SLAM", "SlideMonToOriginalPos")
  local grab = { on = "target", tag = "PURPLE_HAND_OUTLINE" }
  local dark = kit.rgb(16, 4, 24)
  return kit.script(kit.background(1, {
    hand({ -40, 4, -14, 4, 12, 1, 0, 0 }, grab), hand({ 40, 4, 14, 4, 12, 1, 0, 0 }, grab),
    kit.sound("SE_M_VITAL_THROW"), kit.delay(14), kit.shake("target", 2, 12), kit.sound("SE_M_BIND"),
    slide({ 1, 24, 6, 0, 8 }), kit.flash(dark, { speed = 2, strength = 11 })[1], kit.delay(16),
    slide({ 1, -20, 0, 0, 3 }), splat({ 0, 0, 1, 0 }, { on = "target" }), kit.sound("SE_M_MEGA_KICK2"),
    kit.delay(6), kit.shake("target", 5, 10), kit.wait(), home({ 1, 0, 5 }),
  }), { colors = { IMPACT = dark }, behind = "target" })
end

-- Three claws rake the air by the user, twice, and catch the light.
local function honeClaws(kit)
  local claw, glint = kit.part("METAL_CLAW", "ClawSlash"), kit.part("SCARY_FACE", "EyeSparkle")
  local function rake(y)
    local marks = {}
    for i, x in ipairs({ 2, 15, 28 }) do marks[i] = moved(claw({ 0, x, y }, { on = "user" }), "SlashSlice") end
    return { marks, kit.sound("SE_M_RAZOR_WIND", "user"), kit.shake("user", 2, 6), kit.delay(20) }
  end
  return kit.script({
    rake(-14), rake(-4), kit.wait(),
    glint({ 4, -18 }), glint({ 24, -4 }), kit.sound("SE_M_HARDEN", "user"),
    kit.task("MetallicShine", { 0, 0, 0 }, 5),
  }, { colors = { CLAW_SLASH = kit.rgb(18, 10, 28) } })
end

Moves.NIGHT_SLASH = {
  name = "NIGHT SLASH", type = "DARK", power = 70, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "HIGH_CRITICAL",
  description = "Slashes from the dark. Often a critical.",
  standIn = "SLASH",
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
}

return Moves
