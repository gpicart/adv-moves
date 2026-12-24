-- New Poison moves (record format: docs/dev/new-moves.md).
local Moves = {}

local PURPLE = { 22, 4, 26 }

-- A step's sprite, moved the way of another one: the engine draws a
-- template's own sheet, so to change the picture the movement is changed.
local function moved(step, callback)
  step.callback = callback
  return step
end

-- Three quick purple stabs, and the poison that comes out of the last.
local function poisonJab(kit)
  local jab, splat = kit.part("KARATE_CHOP", "KarateChop"), kit.part("POUND", "BasicHitSplat")
  local drop, bubble = kit.part("SLUDGE_BOMB", "SludgeBombHitParticle"), kit.part("SLUDGE", "PoisonBubble")
  local on = { on = "target" }
  local function stab(y, sound)
    return { jab({ -34, y + 6, 0, y, 4, 1, 0, 1 }, on), kit.delay(4), splat({ 0, y, 1, 2 }, on),
      kit.sound(sound), kit.delay(4) }
  end
  local spill = {}
  for i, to in ipairs({ { 34, 16 }, { -30, 24 }, { 26, -26 }, { -36, -14 }, { 2, 34 } }) do
    spill[i] = drop({ to[1], to[2], 18 }, on)
  end
  local purple = kit.rgb(unpack(PURPLE))
  return kit.script({
    kit.lunge(5, 5), kit.delay(4), stab(-14, "SE_M_COMET_PUNCH"), stab(10, "SE_M_COMET_PUNCH"),
    stab(-2, "SE_M_HORN_ATTACK"), kit.shake("target", 4, 10), spill,
    kit.flash(purple, { speed = 3, times = 2 })[1], kit.delay(12),
    bubble({ 12, 8, 0 }), kit.sound("SE_M_TOXIC"), kit.delay(6), bubble({ -14, 0, 0 }), kit.sound("SE_M_TOXIC"),
  }, { colors = { HANDS_AND_FEET = purple, IMPACT = purple }, behind = "target" })
end

-- Lumps of filth, thrown hard, that burst on the foe.
local function gunkShot(kit)
  local lump, drip = kit.part("ROCK_BLAST", "RockBlastRock"), kit.part("SLUDGE", "SludgeProjectile")
  local burst, drop = kit.part("SELFDESTRUCT", "Explosion"), kit.part("SLUDGE_BOMB", "SludgeBombHitParticle")
  local on, throws, bursts = { on = "target" }, {}, {}
  for i, y in ipairs({ 0, -14, 12, -4 }) do
    throws[i] = { lump({ 16, y, 0, y, 14, 257 }), drip({ 20, 0, 26, 0 }),
      kit.sound("SE_M_SWAGGER", "user"), kit.delay(5) }
  end
  for i, at in ipairs({ { 0, 0 }, { -18, 12 }, { 16, -14 } }) do
    bursts[i] = { burst({ at[1], at[2], 1, 1 }, on), drop({ at[1] * 2 + 30, 30, 20 }, on),
      drop({ at[1] * 2 - 30, -30, 20 }, on), kit.sound("SE_M_SELF_DESTRUCT"), kit.delay(6) }
  end
  local purple = kit.rgb(unpack(PURPLE))
  return kit.script({
    kit.shake("user", 2, 10), kit.sound("SE_M_TAKE_DOWN", "user"), kit.delay(16),
    throws, kit.delay(6), kit.shake("target", 6, 16),
    kit.flash(purple, { speed = 4, times = 2, strength = 12 })[1], bursts,
  }, { colors = { ROCKS = kit.rgb(16, 8, 20), EXPLOSION = purple } })
end

-- A straight jet of venom, and the shock of it all over the foe.
local function venoshock(kit)
  local jet, spark = kit.part("SLUDGE", "SludgeProjectile"), kit.part("CHARGE", "ElectricPuff")
  local drop, shots, sparks = kit.part("ACID", "AcidPoisonDroplet"), {}, {}
  for i = 1, 7 do
    shots[i] = { moved(jet({ 12, 0, 0, (i % 3 - 1) * 8, 14, 0 }), "TranslateAnimSpriteToTargetMonLocation"),
      kit.sound("SE_M_BUBBLE3", "user"), kit.delay(3) }
  end
  for i, at in ipairs({ { 18, -10 }, { -18, 8 }, { 6, 18 }, { -8, -20 }, { 22, 10 }, { -24, -6 } }) do
    sparks[i] = { spark({ 1, at[1], at[2] }), drop({ at[1], -20, 0, 15, 40 }),
      kit.sound("SE_M_THUNDER_WAVE"), kit.delay(5) }
  end
  local violet = kit.rgb(25, 8, 31)
  return kit.script({
    shots, kit.delay(8), kit.flash(violet, { speed = 2, times = 4, strength = 12 })[1],
    kit.shake("target", 3, 30), sparks,
  }, { colors = { ELECTRICITY = violet } })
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
