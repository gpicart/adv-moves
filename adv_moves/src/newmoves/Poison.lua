-- New Poison moves (record format: docs/dev/new-moves.md).
local Moves = {}

local PURPLE = { 22, 4, 26 }

-- A step's sprite, moved the way of another one: the engine draws a
-- template's own sheet, so to change the picture the movement is changed.
local function moved(step, callback)
  step.callback = callback
  return step
end

-- One hard purple stab, and the poison it leaves.
local function poisonJab(kit)
  local jab, splat = kit.part("KARATE_CHOP", "KarateChop"), kit.part("POUND", "BasicHitSplat")
  local drop, bubble = kit.part("SLUDGE_BOMB", "SludgeBombHitParticle"), kit.part("SLUDGE", "PoisonBubble")
  local on, spill = { on = "target" }, {}
  for i, to in ipairs({ { 34, 16 }, { -30, 24 }, { 26, -26 }, { -36, -14 }, { 2, 34 } }) do
    spill[i] = drop({ to[1], to[2], 18 }, on)
  end
  local purple = kit.rgb(unpack(PURPLE))
  return kit.script({
    kit.sound("SE_M_JUMP_KICK", "user"), kit.lunge(6, 6), kit.delay(5),
    jab({ -46, 14, 0, 0, 8, 1, 0, 1 }, on), kit.delay(8),
    splat({ 0, 0, 1, 0 }, on), kit.sound("SE_M_HORN_ATTACK"), kit.shake("target", 5, 12), spill,
    kit.flash(purple, { speed = 3, times = 2 })[1], kit.delay(12),
    bubble({ 12, 8, 0 }), kit.sound("SE_M_TOXIC"), kit.delay(6), bubble({ -14, 0, 0 }), kit.sound("SE_M_TOXIC"),
  }, { colors = { HANDS_AND_FEET = purple, IMPACT = purple }, behind = "target" })
end

-- One great ball of filth that bursts on the foe.
local function gunkShot(kit)
  local shot, burst = kit.part("SUPERPOWER", "SuperpowerFireball"), kit.part("SELFDESTRUCT", "Explosion")
  local drop, on, bursts = kit.part("SLUDGE_BOMB", "SludgeBombHitParticle"), { on = "target" }, {}
  for i, at in ipairs({ { 0, 0 }, { -18, 12 }, { 16, -14 } }) do
    bursts[i] = { burst({ at[1], at[2], 1, 1 }, on), drop({ at[1] * 2 + 30, 30, 20 }, on),
      drop({ at[1] * 2 - 30, -30, 20 }, on), kit.sound("SE_M_SELF_DESTRUCT"), kit.delay(4) }
  end
  local purple = kit.rgb(unpack(PURPLE))
  return kit.script({
    kit.shake("user", 2, 14), kit.sound("SE_M_TAKE_DOWN", "user"), kit.delay(22),
    shot({ 0 }), kit.sound("SE_M_SWAGGER", "user"), kit.delay(16), kit.shake("target", 6, 16),
    kit.flash(purple, { speed = 4, times = 2, strength = 12 })[1], bursts,
  }, { colors = { METEOR = kit.rgb(18, 4, 22), EXPLOSION = purple } })
end

-- A violet shock on the foe, and then the venom that seeps out of it.
local function venoshock(kit)
  local orb, arc = kit.part("THUNDERBOLT", "ThunderboltOrb"), kit.part("THUNDERBOLT", "SparkElectricityFlashing")
  local drop, bubble = kit.part("ACID", "AcidPoisonDroplet"), kit.part("SLUDGE", "PoisonBubble")
  local arcs, drops, violet = {}, {}, kit.rgb(22, 5, 30)
  local function bolt(x, y)
    return { kit.task("ElectricBolt", { x, y, 0 }, 5), kit.sound("SE_M_THUNDERBOLT"), kit.delay(7) }
  end
  for i = 0, 3 do arcs[i + 1] = arc({ 0, 0, 32, 44, i * 64, 40, i % 3, -32765 }) end
  for i, x in ipairs({ 18, -18, 4, -8, 24, -26 }) do
    drops[i] = { drop({ x, -20, 0, 15, 44 }), kit.sound("SE_M_BUBBLE"), kit.delay(5) }
  end
  return kit.paint(kit.script({
    { op = "loadspritegfx", tag = "SPARK" }, kit.task("BlendBattleAnimPal", { 1, 0, 0, 8, 0 }, 10), kit.wait(),
    bolt(18, -52), bolt(-18, -52), bolt(0, -60),
    orb({ 44, 0, 0, 3 }), arcs, kit.sound("SE_M_THUNDERBOLT2"), kit.shake("target", 3, 40),
    kit.flash(violet, { speed = 3, times = 5, strength = 12 })[1], kit.wait(),
    drops, bubble({ 12, 8, 0 }), kit.sound("SE_M_TOXIC"), kit.delay(6),
    bubble({ -14, 0, 0 }), kit.sound("SE_M_TOXIC"), kit.wait(),
    kit.task("BlendBattleAnimPal", { 1, 0, 8, 0, 0 }, 10),
  }, { colors = { SHOCK_3 = violet, SPARK_2 = violet } }), { SPARK = violet })
end

-- Purple barbs land around the foe, and poison wells up where they fall.
local function toxicSpikes(kit)
  local barb, ooze = kit.part("SPIKES", "Spikes"), kit.part("TOXIC", "ToxicBubble")
  local throws, pools = {}, {}
  for i, x in ipairs({ -28, 0, 28, -14, 14 }) do
    throws[i] = { barb({ 20, 0, x, 24, 26 }), kit.sound("SE_M_JUMP_KICK", "user"), kit.delay(6) }
  end
  for i, x in ipairs({ -26, 0, 26 }) do
    pools[i] = { ooze({ x, 18, 1, 1 }), kit.sound("SE_M_TOXIC"), kit.delay(7) }
  end
  return kit.script({ throws, kit.sound("SE_M_HORN_ATTACK"), kit.delay(4), pools },
    { colors = { SPIKES = kit.rgb(unpack(PURPLE)) } })
end

Moves.POISON_JAB = {
  name = "POISON JAB", type = "POISON", power = 80, accuracy = 100, pp = 20,
  category = "physical", contact = true,
  effect = "POISON_HIT", chance = 30,
  description = "A jab with a toxic fist. It may poison.",
  standIn = "POISON_TAIL",
  anim = poisonJab,
}

Moves.GUNK_SHOT = {
  name = "GUNK SHOT", type = "POISON", power = 120, accuracy = 80, pp = 5,
  category = "physical",
  effect = "POISON_HIT", chance = 30,
  description = "Hurls filthy garbage. It may poison.",
  standIn = "SLUDGE_BOMB",
  anim = gunkShot,
}

-- Twice the power on a poisoned target.  The AI's estimates may ask
-- without an adapter, so the battler's own field is read then.
Moves.VENOSHOCK = {
  name = "VENOSHOCK", type = "POISON", power = 65, accuracy = 100, pp = 10,
  category = "special",
  powerRule = function(_, defender, opts)
    local status = opts.adapter and opts.adapter:status(defender) or defender.status
    return (status == "PSN" or status == "TOX") and 130 or 65
  end,
  description = "Doubles its power on a poisoned foe.",
  standIn = "SLUDGE",
  anim = venoshock,
}

local spikes  -- ToxicSpikes.lua, once installed

Moves.TOXIC_SPIKES = {
  name = "TOXIC SPIKES", type = "POISON", power = 0, accuracy = 0, pp = 20,
  category = "status", target = "foesField",
  status = function(M) return spikes.lay(M) end,
  install = function(env, load)
    spikes = load("newmoves.ToxicSpikes")
    spikes.install(env)
  end,
  description = "Spikes that poison foes coming in.",
  standIn = "SPIKES",
  anim = toxicSpikes,
}

return Moves
