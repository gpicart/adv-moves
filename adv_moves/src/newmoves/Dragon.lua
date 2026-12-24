-- New Dragon moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- A dragon's hand comes down (once for each hit) in violet fire.
local function dualChop(kit)
  local chop = kit.part("KARATE_CHOP", "KarateChop")
  local splat = kit.part("POUND", "BasicHitSplat")
  local fire = kit.part("DRAGON_RAGE", "DragonRageFirePlume")
  return kit.script({
    kit.lunge(4, 5), kit.delay(3), kit.sound("SE_M_RAZOR_WIND2"),
    chop({ -16, -28, 0, 4, 6, 1, 3, 0 }, { on = "target" }), kit.delay(6),
    kit.sound("SE_M_VITAL_THROW2"), splat({ 0, 4, 1, 1 }, { on = "target" }), kit.shake("target", 4, 8),
    fire({ 1, -12, 8 }), fire({ 1, 12, 8 }),
    kit.flash(kit.rgb(12, 8, 31), { speed = 1 })[1],
  }, { behind = "target", colors = { HANDS_AND_FEET = kit.rgb(8, 10, 28), IMPACT = kit.rgb(14, 10, 31),
    FIRE_PLUME = kit.rgb(12, 6, 31) } })
end

-- A comet of violet fire inside a tunnel of teal rings.
local function dragonPulse(kit)
  local comet = kit.part("SUPERPOWER", "SuperpowerFireball")
  local ring = kit.part("PSYWAVE", "PsywaveRing")
  local burst = kit.part("HEAL_BELL", "BlendThinRingExpanding")
  local function rings(count)
    local out = {}
    for i = 1, count do out[i] = { ring({ 10, 10, 0, 14 }), kit.delay(3) } end
    return out
  end
  return kit.script({
    kit.sound("SE_M_DRAGON_RAGE", "user"), kit.flash(kit.rgb(12, 6, 31), { on = "user", speed = 1, times = 2 })[1],
    kit.wait(), kit.task("StartSinAnimTimer", { 100 }, 5), kit.sound("SE_M_HYDRO_PUMP", "user"),
    rings(6), comet({ 0 }), rings(4), comet({ 0 }),
    kit.shake("target", 3, 30), rings(4), comet({ 0 }), kit.delay(14),
    kit.sound("SE_M_SELF_DESTRUCT"), burst({ 0, 0, 1, 1 }), kit.delay(5), burst({ 0, 0, 1, 1 }),
    kit.flash(kit.rgb(8, 24, 28), { speed = 2, times = 2 })[1],
  }, { behind = "target", colors = { METEOR = kit.rgb(16, 4, 31), BLUE_RING = kit.rgb(4, 26, 24),
    THIN_RING = kit.rgb(8, 28, 26) } })
end

-- The user throws a comet into the sky, and it comes back as a rain of rock.
local function dracoMeteor(kit)
  local comet = kit.part("SUPERPOWER", "SuperpowerFireball")({})
  comet.callback = "WeatherBallUp"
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
      kit.sound("SE_M_SKY_UPPERCUT", "user"), comet, kit.wait(), kit.delay(10),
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
