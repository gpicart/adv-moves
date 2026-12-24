-- New Grass moves (record format: docs/dev/new-moves.md).
local Moves = {}
local Flight, Orbs  -- of this folder; ENERGY_BALL's `install` loads them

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

-- Vine Whip's lash, drawn at the step's `scale` and away from the user.
local function installWhip()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  callbacks.AdvWhipScaled = function(sprite)
    callbacks.WhipHit(sprite)
    local scale = sprite._op.scale
    local side = sprite._vm:attackerSide() == "enemy" and 1 or -1
    sprite.affineMode, sprite._matX, sprite._matY = 1, side * 256 / scale, 256 / scale  -- the GBA's own way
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
    kit.task("HorizontalShake", { 5, 5, 6 }, 5), kit.delay(8),
    kit.flash(green, { speed = 2, times = 2, strength = 12 })[1], home({ 0, 0, 6 }),
  })
end

-- Green light gathers into a glowing ball before the user, and it flies.
local function energyBall(kit)
  local ring, star = kit.part("SOFTBOILED", "ThinRingExpanding"), kit.part("WISH", "GrantingStars")
  local hold, foe = { "ahead", 30, -12 }, { "target", 0, 0 }
  local energy = Orbs.draw("energy")
  local function ball(path)
    path.draw, path.sub = energy, path.sub or 40
    return Flight.step("ORBS", Orbs.SIZE, Orbs.SIZE, path)
  end
  local motes = {}
  for i = 1, 14 do
    local angle = i * 2.4
    motes[i] = ball({ frames = 14, late = i * 3, to = hold, size = { 0.2, 0.08 }, sub = 39,
      from = { "ahead", 30 + 46 * math.cos(angle), -12 + 40 * math.sin(angle) } })
  end
  local green = kit.rgb(8, 28, 8)
  return kit.script({
    kit.sound("SE_M_ABSORB_2", "user"), motes, ball({ frames = 60, from = hold, size = { 0.05, 1 } }),
    kit.delay(28), kit.sound("SE_M_ABSORB_2", "user"), kit.wait(),
    kit.sound("SE_M_MIST", "user"), kit.lunge(4, 4), ball({ frames = 18, from = hold, to = foe, size = { 1, 1.1 } }),
    kit.delay(17), ball({ frames = 16, from = foe, size = { 1.1, 1.9 }, alpha = { 1, 0 } }),
    ring({ 0, 0, 1, 0 }, { on = "target" }), kit.sound("SE_M_SAND_ATTACK"), kit.shake("target", 4, 12),
    kit.flash(green, { speed = 3, times = 2, strength = 12 })[1],
    star({ -14, 4, 1, 0, -40, 30 }, { on = "target" }), star({ 14, -6, 1, 0, -40, 30 }, { on = "target" }),
  }, { colors = { THIN_RING = green, SPARKLE_2 = green } })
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
  install = function(_, load)
    Flight, Orbs = load("newmoves.Flight"), load("newmoves.Orbs")
    Flight.install()
  end,
}

return Moves
