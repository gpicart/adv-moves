-- New Electric moves (record format: docs/dev/new-moves.md).
local Moves = {}

local function yellow(kit) return kit.rgb(31, 27, 4) end

-- Sparks running around the target.
local function crackle(kit, spark)
  local steps = { kit.sound("SE_M_THUNDERBOLT2") }
  for i, at in ipairs({ { 5, 0 }, { -14, 10 }, { 16, 16 }, { -15, -12 }, { 22, -4 }, { -4, 6 } }) do
    steps[#steps + 1] = { spark({ at[1], at[2], 5, (i - 1) % 3 }), kit.delay(2) }
  end
  return steps
end

-- A ring of sparks around a Pokemon: `radius` pixels, `frames` long.
local AT_TARGET = -32765  -- Thunderbolt's own last argument: round the target
local function sparkRing(ring, radius, frames, on)
  local steps = {}
  for i = 0, 7 do
    steps[#steps + 1] = ring({ 0, 0, radius, frames, i * 32, 24, i % 3, on == "target" and AT_TARGET or 0 },
      { on = on })
  end
  return steps
end

Moves.THUNDER_FANG = {
  name = "THUNDER FANG", type = "ELECTRIC", power = 65, accuracy = 95, pp = 15,
  category = "physical", contact = true,
  effect = "PARALYZE_HIT", chance = 10,
  description = "Shocking fangs. May cause PARALYSIS or flinching.",
  standIn = "THUNDERPUNCH",
  after = function(M, fx) fx.chance(M, "FLINCH", 10) end,
  -- Yellow fangs close, and the bolt strikes as they bite.
  anim = function(kit)
    local teeth, bolt = kit.part("BITE", "SharpTeeth"), kit.part("THUNDERPUNCH", "Lightning")
    local spark = kit.part("SPARK", "Electricity")
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 8, 0 }, 10), kit.wait(),
      kit.sound("SE_M_BITE"),
      teeth({ 0, -32, 0, 0, 819, 10 }), teeth({ 0, 32, 4, 0, -819, 10 }),
      bolt({ 0, -48 }), kit.delay(1), bolt({ 0, -16 }), kit.delay(1), bolt({ 0, 16 }), kit.delay(8),
      kit.sound("SE_M_TRI_ATTACK2"), kit.shake("target", 4, 12), kit.flash(yellow(kit), { speed = 2 })[1],
      crackle(kit, spark), kit.wait(),
      kit.task("BlendBattleAnimPal", { 1, 1, 8, 0, 0 }, 10),
    }, { colors = { SHARP_TEETH = yellow(kit) }, behind = "target" })
  end,
}

Moves.WILD_CHARGE = {
  name = "WILD CHARGE", type = "ELECTRIC", power = 90, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "RECOIL",
  description = "An electric tackle that also hurts the user.",
  standIn = "SPARK",
  -- The user stamps inside a ring of sparks, then rams the target, which
  -- throws the sparks off.
  anim = function(kit)
    local ring, spark = kit.part("SPARK", "SparkElectricityFlashing"), kit.part("SPARK", "Electricity")
    local splat = kit.part("TACKLE", "BasicHitSplat")
    return kit.script({
      kit.task("BlendBattleAnimPal", { 2, 1, 0, 8, yellow(kit) }, 10), kit.shake("user", 3, 20),
      kit.sound("SE_M_THUNDER_WAVE", "user"), sparkRing(ring, 34, 26, "user"), kit.delay(14),
      kit.sound("SE_M_THUNDERBOLT2", "user"), kit.wait(),
      kit.lunge(6, 6), kit.delay(6),
      splat({ 0, 0, 1, 0 }), kit.sound("SE_M_TAKE_DOWN"), kit.shake("target", 7, 14),
      kit.flash(yellow(kit), { speed = 2, times = 2 })[1], sparkRing(ring, 40, 18, "target"),
      crackle(kit, spark), kit.wait(), kit.task("BlendBattleAnimPal", { 2, 1, 8, 0, yellow(kit) }, 10),
    }, { colors = { IMPACT = yellow(kit) }, behind = "target" })
  end,
}

Moves.DISCHARGE = {
  name = "DISCHARGE", type = "ELECTRIC", power = 80, accuracy = 100, pp = 15,
  category = "special", target = "foesAndAlly",
  effect = "PARALYZE_HIT", chance = 30,
  description = "Strikes all around. May cause paralysis.",
  standIn = "THUNDERBOLT",
  -- The user lights up and lets it all go: bursts of electricity in every
  -- direction, wider each time.
  anim = function(kit)
    local puff, ring = kit.part("CHARGE", "ElectricPuff"), kit.part("SPARK", "SparkElectricityFlashing")
    local orb, spark = kit.part("HIDDEN_POWER", "HiddenPowerOrbScatter"), kit.part("SPARK", "Electricity")
    local function volley(from)
      local steps = { kit.sound("SE_M_THUNDERBOLT", "user") }
      for i = 0, 7 do steps[#steps + 1] = orb({ from + i * 32 }, { tag = "ELECTRIC_ORBS" }) end
      return steps
    end
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 9, 0 }, 10), kit.sound("SE_M_CHARGE", "user"),
      kit.task("BlendMonInAndOut", { 0, yellow(kit), 12, 1, 3 }, 5), sparkRing(ring, 24, 24, "user"), kit.wait(),
      puff({ 0, 16, 16 }), kit.delay(2), puff({ 0, -16, -16 }),
      volley(0), kit.delay(8), volley(16), kit.flash(yellow(kit), { speed = 1, times = 2 })[1],
      kit.delay(8), volley(8), kit.shake("target", 4, 16), crackle(kit, spark), kit.wait(),
      kit.task("BlendBattleAnimPal", { 1, 1, 9, 0, 0 }, 10),
    })
  end,
}

Moves.VOLT_SWITCH = {
  name = "VOLT SWITCH", type = "ELECTRIC", power = 70, accuracy = 100, pp = 20,
  category = "special",
  description = "Hits, then the user switches out.",
  standIn = "SHOCK_WAVE",
  install = function(env, load) load("newmoves.SwitchOut").install(env, load, "VOLT_SWITCH") end,
  -- A ball of sparks goes to the target and comes back to the user.
  anim = function(kit)
    local sparks = kit.part("ZAP_CANNON", "ZapCannonSpark")
    local spark, back = kit.part("SPARK", "Electricity"), kit.part("ABSORB", "AbsorptionOrb")
    local puff = kit.part("CHARGE", "ElectricPuff")
    local ball, trail = {}, {}
    for i = 0, 3 do ball[#ball + 1] = sparks({ 10, 0, 4, 20, i * 64, 40, i % 3 }) end
    for i = 0, 5 do ball[#ball + 1] = sparks({ 10, 0, 11, 20, i * 42, 40, i % 3 }) end
    for i = 1, 6 do trail[i] = { back({ 0, 0, 14 - i * 4, 20 }, { tag = "ELECTRIC_ORBS" }), kit.delay(2) } end
    return kit.script({
      kit.sound("SE_M_THUNDER_WAVE", "user"), ball, kit.wait(),
      kit.sound("SE_M_TRI_ATTACK2"), kit.flash(yellow(kit), { speed = 2 })[1], kit.shake("target", 4, 8),
      crackle(kit, spark), kit.sound("SE_M_SWIFT", "both"), trail, kit.wait(),
      puff({ 0, 16, 16 }), kit.delay(2), puff({ 0, -16, -16 }), kit.sound("SE_M_THUNDERBOLT2", "user"),
      kit.task("BlendMonInAndOut", { 0, yellow(kit), 12, 1, 1 }, 5),
    })
  end,
}

return Moves
