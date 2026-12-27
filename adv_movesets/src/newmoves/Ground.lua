-- New Ground moves (record format: docs/dev/new-moves.md).
local Moves = {}

local Flight, Shapes, Clouds  -- of this folder; BULLDOZE's `install` loads them

local EARTH = { line = { 0.36, 0.22, 0.1 }, body = { 0.78, 0.6, 0.38 }, light = { 0.93, 0.8, 0.58 } }

local function dust(who, x, y, size, late)
  return Flight.step("ROCKS", 32, 32, { frames = 20, late = late, from = { who, x, y }, size = { size, size },
    draw = Clouds.dust(EARTH), sub = 6 })
end

-- Stone i of those thrown up at { x, y }, `high` pixels.
local function stone(who, x, y, i, high)
  local side = i % 2 * 2 - 1
  local size = 0.26 + i * 3 % 4 * 0.07
  return Flight.step("ROCKS", 32, 32, { frames = 18 + i * 2, late = i * 5 % 3 * 2, from = { who, x + side * 4, y },
    to = { who, x + side * (10 + i * 5 % 4 * 7), y + 6 }, arc = high * (0.6 + i * 7 % 5 * 0.12), spin = side * 0.6,
    size = { size, size }, draw = Shapes.stone({ 0.52, 0.36, 0.2 }, i), sub = 7 })
end

-- The ground breaking at each place of `way`, from the user to the foe.
local function wave(kit, way)
  local out = {}
  for i, at in ipairs(way) do
    out[i] = { kit.sound("SE_M_DIG", "both"), dust("user", at[1], at[2], 0.7 + i * 0.1),
      stone("user", at[1], at[2], i, 26), stone("user", at[1], at[2], i + 3, 32), kit.delay(4) }
  end
  return out
end

-- The user leaps and stamps; the jolt runs along the ground and throws up
-- the foe among earth and stones.
local function stamp(kit, way)
  local slide, home = kit.part("BODY_SLAM", "SlideMonToOffset"), kit.part("BODY_SLAM", "SlideMonToOriginalPos")
  local stones = {}
  for i = 1, 8 do stones[i] = stone("target", (i - 4.5) * 7, 24, i, 58) end
  return kit.script({
    kit.sound("SE_M_JUMP_KICK", "user"), slide({ 0, 0, -30, 0, 8 }), kit.delay(11), home({ 0, 0, 4 }), kit.delay(3),
    kit.sound("SE_M_STRENGTH", "user"), dust("user", -30, 18, 0.9), dust("user", 32, 18, 0.9),
    kit.task("HorizontalShake", { 5, 1, 8 }, 5), kit.delay(9), wave(kit, way),
    kit.sound("SE_M_ROCK_THROW"), dust("target", -24, 24, 1.1), dust("target", 24, 24, 1.1), stones,
    slide({ 1, 0, -14, 0, 5 }), kit.delay(5), dust("target", 0, 26, 1.2), home({ 1, 0, 5 }), kit.delay(5),
    kit.sound("SE_M_STRENGTH"), kit.task("HorizontalShake", { 5, 1, 6 }, 5), kit.shake("target", 3, 8),
  })
end

-- The way is up the screen for the player's Pokemon and down for the foe's.
local function bulldoze(kit)
  return kit.bySide(stamp(kit, { { 34, 18 }, { 52, 8 }, { 68, -2 } }),
    stamp(kit, { { 34, 28 }, { 52, 36 }, { 68, 46 } }))
end

-- The ground glows under the foe and bursts up with rocks, ending in
-- a small explosion.
local function earthPower(kit)
  local jet, rock = kit.part("DRAGON_RAGE", "DragonRageFirePlume"), kit.part("ROCK_BLAST", "RockFragment")
  local boom, booms = kit.part("SELFDESTRUCT", "Explosion"), {}
  for i, at in ipairs({ { 0, 14 }, { -18, 4 }, { 18, 0 }, { 0, -10 } }) do
    booms[i] = { boom({ at[1], at[2], 1, 1 }, { on = "target" }), kit.sound("SE_M_SELF_DESTRUCT"), kit.delay(4) }
  end
  local function burst(x, side)
    return { jet({ 1, x, 14 }), jet({ 1, x, -8 }), rock({ x, 20, side * 26, -52, 20, 1 }, { on = "target" }),
      rock({ x, 20, side * 10, -60, 20, 2 }, { on = "target" }), kit.sound("SE_M_FLAME_WHEEL2"), kit.delay(6) }
  end
  local glow = kit.rgb(26, 14, 2)
  return kit.script({
    kit.flash(kit.rgb(14, 7, 0), { on = "background", speed = 3, times = 4, strength = 10 })[1],
    kit.sound("SE_M_EARTHQUAKE", "both"), kit.task("HorizontalShake", { 5, 4, 40 }, 5), kit.delay(18),
    burst(-22, -1), burst(20, 1), kit.task("ShakeMon", { 1, 0, 5, 26, 1 }), burst(0, 1), burst(-12, -1), burst(12, 1),
    kit.flash(glow, { speed = 3, times = 2, strength = 11 })[1],
    kit.shake("target", 5, 14), booms,
  }, { colors = { FIRE_PLUME = glow, EXPLOSION = glow } })
end

Moves.BULLDOZE = {
  name = "BULLDOZE", type = "GROUND", power = 60, accuracy = 100, pp = 20,
  category = "physical", target = "foesAndAlly",
  effect = "SPEED_DOWN_HIT", chance = 100,
  description = "Stomps the ground. It lowers SPEED.",
  standIn = "MUD_SHOT",
  anim = bulldoze,
  install = function(_, load)
    Flight, Shapes, Clouds = load("newmoves.Flight"), load("newmoves.Shapes"), load("newmoves.Clouds")
    Flight.install()
  end,
}

Moves.EARTH_POWER = {
  name = "EARTH POWER", type = "GROUND", power = 90, accuracy = 100, pp = 10,
  category = "special",
  effect = "SPECIAL_DEFENSE_DOWN_HIT", chance = 10,
  description = "The ground erupts. May lower SP. DEF.",
  standIn = "EARTHQUAKE",
  anim = earthPower,
}

return Moves
