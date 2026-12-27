-- New Poison moves (record format: docs/dev/new-moves.md).
local Moves = {}
local Flight, Orbs, Pieces  -- of this folder; the records' `install` loads them
local venom  -- WaterShapes.lua, the same

local PURPLE = { 22, 4, 26 }

-- A purple fist driven into the middle of the foe, and the poison it leaves.
local function poisonJab(kit)
  local splat, middle = kit.part("POUND", "BasicHitSplat"), { "target", 0, 0 }
  local drop, bubble = kit.part("SLUDGE_BOMB", "SludgeBombHitParticle"), kit.part("SLUDGE", "PoisonBubble")
  local on, spill = { on = "target" }, {}
  for i, to in ipairs({ { 34, 16 }, { -30, 24 }, { 26, -26 }, { -36, -14 }, { 2, 34 } }) do
    spill[i] = drop({ to[1], to[2], 18 }, on)
  end
  local purple = kit.rgb(unpack(PURPLE))
  return kit.script({
    kit.sound("SE_M_JUMP_KICK", "user"), kit.lunge(6, 6), kit.delay(5),
    Flight.step("HANDS_AND_FEET", 32, 32, { frames = 9, from = middle, size = { 2.4, 1 }, sub = 40 }), kit.delay(8),
    Flight.step("HANDS_AND_FEET", 32, 32, { frames = 14, from = middle, sub = 40 }),
    splat({ 0, 0, 1, 0 }, on), kit.sound("SE_M_HORN_ATTACK"), kit.shake("target", 5, 12), spill,
    kit.flash(purple, { speed = 3, times = 2 })[1], kit.delay(12),
    bubble({ 12, 8, 0 }), kit.sound("SE_M_TOXIC"), kit.delay(6), bubble({ -14, 0, 0 }), kit.sound("SE_M_TOXIC"),
  }, { colors = { HANDS_AND_FEET = purple, IMPACT = purple }, behind = "target" })
end

-- Bubbles of slime swell and close in on the head of the user, who hurls them all at the foe.
local function gunkShot(kit)
  local charge, shots, pops, slime = {}, {}, {}, Orbs.draw("slime")
  local function bubble(path)
    path.draw, path.sub = slime, 40
    return Flight.step("ORBS", Orbs.SIZE, Orbs.SIZE, path)
  end
  for i = 1, 12 do
    local angle = i * 2.4
    local x, y = 40 * math.cos(angle), 30 * math.sin(angle)
    charge[i] = bubble({ frames = 58 - i * 3, late = i * 3, size = { 0.08, 0.3 + i % 4 * 0.12 },
      from = { "ahead", x, y + 10 }, to = { "ahead", x * 0.32, y * 0.32 + 10 } })
    shots[i] = { bubble({ frames = 17, from = { "ahead", 12, 6 },
      to = { "target", (i * 17) % 45 - 22, (i * 11) % 37 - 18 }, size = { 0.25, 0.55 + i % 4 * 0.18 },
      arc = (i * 7) % 25 - 6 }), kit.sound("SE_M_BUBBLE3", "user"), kit.delay(2) }
    pops[i] = bubble({ frames = 22, late = i % 4 * 3, size = { 0.3, 0.12 }, alpha = { 1, 0.4 },
      from = { "target", x * 0.4, y * 0.4 }, to = { "target", x * 1.7, y * 1.6 } })
  end
  local haze, purple = kit.rgb(19, 17, 27), kit.rgb(unpack(PURPLE))
  local function sky(from, to) return kit.task("BlendBattleAnimPal", { 1, 1, from, to, haze }, 10) end
  return kit.script({
    sky(0, 12), kit.sound("SE_M_TOXIC", "user"), charge, kit.shake("user", 1, 28), kit.wait(),
    kit.sound("SE_M_TAKE_DOWN", "user"), kit.lunge(4, 5), shots, kit.shake("target", 6, 16),
    kit.sound("SE_M_SELF_DESTRUCT"), kit.flash(purple, { speed = 3, times = 2, strength = 12 })[1], pops,
    kit.wait(), sky(12, 0),
  })
end

local VENOM = {
  foam = { 1, 0.8, 1 }, light = { 0.93, 0.45, 0.98 }, water = { 0.7, 0.16, 0.8 }, deep = { 0.45, 0.06, 0.58 },
  edge = { 0.2, 0, 0.3 },
}
local VENOM_STAR = {
  { points = 11, outer = 35, inner = 15, short = 0.62, color = { 7, 0, 10 } },
  { points = 11, outer = 29, inner = 13, short = 0.62, color = { 22, 4, 26 } },
  { points = 9, outer = 18, inner = 8, short = 0.7, angle = 14, color = { 31, 24, 31 } },
}

-- The user drenches the foe in venom, which burns on it and drips off.
local function venoshock(kit)
  local drop, bubble = kit.part("ACID", "AcidPoisonDroplet"), kit.part("SLUDGE", "PoisonBubble")
  local drips, violet = {}, kit.rgb(unpack(PURPLE))
  for i, x in ipairs({ 18, -18, 4, -8, 24, -26 }) do drips[i] = { drop({ x, -16, 0, 15, 40 }), kit.delay(3) } end
  local function shade(from, to) return kit.task("BlendBattleAnimPal", { 1, 0, from, to, kit.rgb(4, 0, 6) }, 10) end
  return kit.script({
    shade(0, 8), kit.sound("SE_M_HYDRO_PUMP", "both"), venom.jet(26, VENOM), kit.shake("user", 1, 12), kit.delay(14),
    kit.shake("target", 3, 14), kit.flash(violet, { speed = 2, times = 3, strength = 12 })[1],
    venom.splash(kit, 8), kit.delay(4),
    kit.sound("SE_M_TOXIC"), Pieces.star({ x = 0, y = 0, frames = 3, hold = 4, fade = 7, layers = VENOM_STAR }),
    kit.shake("target", 5, 10), drips, bubble({ 12, 8, 0 }), kit.sound("SE_M_TOXIC"), kit.delay(6),
    bubble({ -14, 0, 0 }), kit.wait(), shade(8, 0),
  }, { colors = { SWEAT_BEAD = violet } })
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
  install = function(_, load)
    Flight = load("newmoves.Flight")
    Flight.install()
  end,
}

Moves.GUNK_SHOT = {
  name = "GUNK SHOT", type = "POISON", power = 120, accuracy = 80, pp = 5,
  category = "physical",
  effect = "POISON_HIT", chance = 30,
  description = "Hurls filthy garbage. It may poison.",
  standIn = "SLUDGE_BOMB",
  anim = gunkShot,
  install = function(_, load)
    Flight, Orbs = load("newmoves.Flight"), load("newmoves.Orbs")
    Flight.install()
  end,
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
  install = function(_, load)
    venom, Pieces = load("newmoves.WaterShapes"), load("newmoves.Pieces")
    venom.install()
    Pieces.install()
  end,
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
