-- New Dragon moves (record format: docs/dev/new-moves.md).
local Moves = {}

local Flight, EnergyBall, Shapes  -- of this folder; DUAL_CHOP's `install` loads them

-- A dragon's hand comes straight down on the target's middle (once for
-- each hit).
local function dualChop(kit)
  local splat = kit.part("POUND", "BasicHitSplat")
  local middle = { "target", 0, 0 }
  local function hand(frames, from, size)
    return Flight.step("HANDS_AND_FEET", 32, 32, { frames = frames, from = from, to = middle, size = size,
      cell = 3, sub = 5 })
  end
  return kit.script({
    kit.lunge(4, 5), kit.sound("SE_M_RAZOR_WIND2"), hand(6, { "target", 0, -40 }, { 1.4, 1.2 }), kit.delay(6),
    kit.sound("SE_M_VITAL_THROW2"), splat({ 0, 0, 1, 0 }, { on = "target" }), hand(10, middle, { 1.2, 1.2 }),
    kit.shake("target", 5, 8), kit.flash(kit.rgb(12, 8, 31), { speed = 1 })[1],
  }, { behind = "target", colors = { HANDS_AND_FEET = kit.rgb(8, 10, 28), IMPACT = kit.rgb(14, 10, 31) } })
end

-- A ray of pale light that opens towards the target, `steps` steps long: a
-- puff every frame, two for each step.
local function pulseRay(kit, mouth, steps)
  local out = {}
  for i = 1, steps * 2 do
    out[i] = { Flight.step("RED_BALL", 32, 32, { frames = 15, late = i % 2, from = mouth,
      to = { "target", i * 7 % 5 - 2, i * 5 % 7 - 3 }, size = { 0.25, 1.2 },
      draw = Shapes.puff({ 0.62, 0.5, 0.85 }, i * 2.1), sub = 3 }), i % 2 == 0 and kit.delay(1) or {} }
  end
  return out
end

-- A violet ball of energy opens at the user's mouth and pours out a ray.
local RAY = 40
local function dragonPulse(kit)
  local mouth = { "ahead", 22, -8 }
  local burst = kit.part("HEAL_BELL", "BlendThinRingExpanding")
  local function ball(frames, size, alpha)
    return Flight.step("RED_BALL", 32, 32, { frames = frames, from = mouth, size = size, alpha = alpha,
      draw = EnergyBall.draw({ 0.55, 0.15, 0.85 }), sub = 5 })
  end
  local function shade(from, to) return kit.task("BlendBattleAnimPal", { 1, 1, from, to, 0 }, 10) end
  return kit.script({
    shade(0, 11), kit.sound("SE_M_DRAGON_RAGE", "user"),
    ball(28, { 0.1, 1.4 }), kit.flash(kit.rgb(16, 4, 31), { on = "user", speed = 1, times = 2 })[1], kit.wait(),
    kit.sound("SE_M_HYPER_BEAM", "user"), ball(RAY * 3, { 1.4, 1.4 }), kit.shake("target", 3, 36),
    pulseRay(kit, mouth, RAY), ball(12, { 1.4, 0.2 }, { 1, 0 }), kit.delay(12),
    kit.sound("SE_M_SELF_DESTRUCT"), burst({ 0, 0, 1, 1 }),
    kit.flash(kit.rgb(20, 8, 31), { speed = 2, times = 2 })[1], kit.wait(), shade(11, 0),
  }, { behind = "target", colors = { THIN_RING = kit.rgb(24, 12, 31) } })
end

-- The user roars and burning rocks rain from the sky.
local function dracoMeteor(kit)
  local rock = kit.part("WEATHER_BALL", "WeatherBallRockDown")
  local blast = kit.part("EXPLOSION", "Explosion")
  local rain = {}
  for i, x in ipairs({ -28, 24, 0, -14, 32, -34, 12, 0 }) do
    local y = (i * 9) % 25 - 8
    rain[i] = { rock({ -30, -100, 16, 1, x, y }, { on = "target", tag = "WARM_ROCK" }), kit.delay(9),
      blast({ x, y, 1, 1 }, { on = "target" }), kit.sound("SE_M_SELF_DESTRUCT") }
  end
  return kit.script({
    kit.background(16, {
      kit.sound("SE_M_DRAGON_RAGE", "user"),
      kit.flash(kit.rgb(31, 12, 4), { on = "user", speed = 1, times = 2 })[1], kit.wait(),
      kit.task("ShakeBattleTerrain", { 3, 0, 40, 1 }), kit.shake("target", 5, 40), rain, kit.wait(),
      kit.flash(kit.rgb(31, 20, 8), { on = "all", speed = 1, strength = 14 })[1],
    }),
  }, { behind = "target" })
end

Moves.DUAL_CHOP = {
  name = "DUAL CHOP", type = "DRAGON", power = 40, accuracy = 90, pp = 15,
  category = "physical", contact = true,
  effect = "DOUBLE_HIT",
  description = "Brutal strikes that hit twice in a row.",
  standIn = "DRAGON_CLAW",
  install = function(_, load)
    Flight = load("newmoves.Flight")
    EnergyBall, Shapes = load("newmoves.EnergyBall"), load("newmoves.Shapes")
    Flight.install()
  end,
  anim = dualChop,
}

Moves.DRAGON_PULSE = {
  name = "DRAGON PULSE", type = "DRAGON", power = 85, accuracy = 100, pp = 10,
  category = "special",
  description = "A shock wave from the user's gaping mouth.",
  standIn = "DRAGONBREATH",
  anim = dragonPulse,
}

Moves.DRACO_METEOR = {
  name = "DRACO METEOR", type = "DRAGON", power = 130, accuracy = 90, pp = 5,
  category = "special",
  description = "Calls down comets. Harshly cuts the user's SP. ATK.",
  standIn = "DRAGON_CLAW",
  after = function(M, fx) fx.stage(M, M.user, "spAtk", -2) end,
  anim = dracoMeteor,
}

return Moves
