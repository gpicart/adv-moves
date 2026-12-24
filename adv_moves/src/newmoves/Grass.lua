-- New Grass moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- A step's sprite, moved the way of another one: the engine draws a
-- template's own sheet, so to change the picture the movement is changed.
local function moved(step, callback)
  step.callback = callback
  return step
end

-- Seeds lobbed high that go off in green, with leaves in the air.
local function seedBomb(kit)
  local seed, boom = kit.part("LEECH_SEED", "LeechSeed"), kit.part("SELFDESTRUCT", "Explosion")
  local leaf = kit.part("TWISTER", "TwisterLeaf")
  local lobs, booms = {}, {}
  for i, at in ipairs({ { -18, 10 }, { 16, -8 }, { 0, 14 }, { 4, -4 } }) do
    lobs[i] = { moved(seed({ 16, 0, at[1], at[2], 26, -44 }), "ThrowProjectile"),
      kit.sound("SE_M_POISON_POWDER", "user"), kit.delay(7) }
    booms[i] = { boom({ at[1], at[2], 1, 1 }, { on = "target" }), kit.sound("SE_M_SELF_DESTRUCT"),
      leaf({ 45 + i * 5, 30 + i * 12, 5, 30 + i * 12, 24 }), kit.delay(7) }
  end
  local green = kit.rgb(10, 28, 6)
  return kit.script({
    lobs, kit.shake("target", 4, 24), kit.flash(green, { speed = 4, times = 2 })[1], booms,
  }, { colors = { EXPLOSION = green } })
end

-- Vine Whip's lash, drawn at the step's `scale`.
local function installWhip()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  callbacks.AdvWhipScaled = function(sprite)
    callbacks.WhipHit(sprite)
    local scale = sprite._op.scale
    sprite.scaleX, sprite.scaleY = scale, scale
    sprite.affineMode, sprite._matX, sprite._matY = 1, 256 / scale, 256 / scale  -- the GBA's own way
  end
end

-- The user draws back and lands one great lash of the vine.
local function powerWhip(kit)
  local lash = kit.part("VINE_WHIP", "VineWhip")({ 0, -2 }, { sub = 40 })
  local slide, home = kit.part("SLAM", "SlideMonToOffset"), kit.part("SLAM", "SlideMonToOriginalPos")
  local green = kit.rgb(8, 26, 6)
  lash.scale = 2.5
  return kit.script({
    slide({ 0, -14, 4, 0, 10 }), kit.sound("SE_M_VITAL_THROW", "user"), kit.wait(), kit.delay(6),
    slide({ 0, 22, 0, 0, 4 }), kit.sound("SE_M_JUMP_KICK", "user"), kit.delay(3),
    moved(lash, "AdvWhipScaled"), kit.sound("SE_M_SCRATCH"), kit.delay(8),
    kit.sound("SE_M_MEGA_KICK2"), kit.shake("target", 7, 14),
    kit.task("HorizontalShake", { 5, 5, 12 }, 5), kit.delay(8),
    kit.flash(green, { speed = 2, times = 2, strength = 12 })[1], home({ 0, 0, 6 }),
  })
end

-- Green light gathers into a ball, and the ball flies.
local function energyBall(kit)
  local mote = kit.part("SOLARBEAM", "PowerAbsorptionOrb")
  local ring, star = kit.part("SOFTBOILED", "ThinRingExpanding"), kit.part("WISH", "GrantingStars")
  -- Barrage's ball: a shaded one, so light paint shows on it.
  local ball = { op = "createsprite", template = "gBarrageBallSpriteTemplate", tag = "RED_BALL",
    callback = "TranslateAnimSpriteToTargetMonLocation", animBattler = "target", subpriority = 40, w = 32, h = 32,
    args = { 16, 0, 0, 0, 22, 0 } }
  local motes = {}
  local around = { { 38, -12 }, { -36, -20 }, { -30, 28 }, { 34, 24 }, { 4, -38 }, { -40, 4 }, { 20, 34 }, { 40, 6 } }
  for i, from in ipairs(around) do
    motes[i] = { mote({ from[1], from[2], 14 }), i % 2 == 1 and kit.sound("SE_M_ABSORB_2", "user") or {}, kit.delay(4) }
  end
  local green = kit.rgb(8, 28, 8)
  return kit.script({
    kit.flash(green, { on = "user", speed = 6, strength = 8 })[1], motes, kit.delay(6),
    ball,
    kit.sound("SE_M_MIST", "user"), kit.delay(22),
    ring({ 0, 0, 1, 0 }, { on = "target" }), kit.sound("SE_M_SAND_ATTACK"), kit.shake("target", 4, 12),
    kit.flash(green, { speed = 3, times = 2, strength = 12 })[1],
    star({ -14, 4, 1, 0, -40, 30 }, { on = "target" }), star({ 14, -6, 1, 0, -40, 30 }, { on = "target" }),
  }, { colors = { ORBS = green, RED_BALL = kit.rgb(20, 31, 18), THIN_RING = green, SPARKLE_2 = green } })
end

Moves.SEED_BOMB = {
  name = "SEED BOMB", type = "GRASS", power = 80, accuracy = 100, pp = 15,
  category = "physical",
  description = "Drops hard seeds that burst on the foe.",
  standIn = "BULLET_SEED",
  anim = seedBomb,
}

Moves.POWER_WHIP = {
  name = "POWER WHIP", type = "GRASS", power = 120, accuracy = 85, pp = 10,
  category = "physical", contact = true,
  description = "Lashes the foe hard with long vines.",
  standIn = "LEAF_BLADE",
  anim = powerWhip,
  install = installWhip,
}

Moves.ENERGY_BALL = {
  name = "ENERGY BALL", type = "GRASS", power = 90, accuracy = 100, pp = 10,
  category = "special",
  effect = "SPECIAL_DEFENSE_DOWN_HIT", chance = 10,
  description = "A ball of nature's power. May lower SP. DEF.",
  standIn = "GIGA_DRAIN",
  anim = energyBall,
}

return Moves
