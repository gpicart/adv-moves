-- New Dragon moves (record format: docs/dev/new-moves.md).
local Moves = {}

local Flight  -- Flight.lua, which DUAL_CHOP's `install` loads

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

-- A thick violet ray with a pale heart.
local function dragonPulse(kit)
  local mouth, target = { "ahead", 24, -8 }, { "target", 0, 0 }
  local burst = kit.part("HEAL_BELL", "BlendThinRingExpanding")
  local function shot(tag, side, late, size, layer)
    return Flight.step(tag, side, side, { frames = 13, late = late, from = mouth, to = target,
      size = size, sub = layer })
  end
  local function ray(steps)  -- a shot every frame, two for each step
    local out = {}
    for i = 1, steps * 2 do
      local swell = 0.08 * math.sin(i * 0.5)
      out[i] = { shot("RED_BALL", 32, i % 2, { 0.45 + swell, 0.8 + swell }, 4),
        shot("YELLOW_BALL", 16, i % 2, { 0.4, 0.75 }, 6), i % 2 == 0 and kit.delay(1) or {} }
    end
    return out
  end
  local function shade(from, to) return kit.task("BlendBattleAnimPal", { 1, 1, from, to, 0 }, 10) end
  return kit.script({
    shade(0, 8), kit.sound("SE_M_DRAGON_RAGE", "user"),
    kit.flash(kit.rgb(16, 4, 31), { on = "user", speed = 1, times = 2 })[1], kit.delay(16),
    kit.sound("SE_M_HYPER_BEAM", "user"), ray(13), kit.shake("target", 3, 30), ray(32), kit.delay(8),
    kit.sound("SE_M_SELF_DESTRUCT"), burst({ 0, 0, 1, 1 }),
    kit.flash(kit.rgb(20, 8, 31), { speed = 2, times = 2 })[1], kit.wait(), shade(8, 0),
  }, { behind = "target", colors = { RED_BALL = kit.rgb(16, 2, 29), YELLOW_BALL = kit.rgb(28, 18, 31),
    THIN_RING = kit.rgb(24, 12, 31) } })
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
