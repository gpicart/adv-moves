-- New Bug moves (record format: docs/dev/new-moves.md).
local Moves = {}

local function green(kit) return kit.rgb(17, 27, 5) end

-- The steps with the field a dark green meanwhile.
local function dusk(kit, steps)
  local dark = kit.rgb(2, 6, 1)
  return { kit.task("BlendBattleAnimPal", { 1, 0, 0, 11, dark }, 10), steps, kit.wait(),
    kit.task("BlendBattleAnimPal", { 1, 0, 11, 0, dark }, 10) }
end

-- Rings of light bursting out of the user, the angle a turn in 256.
local function burst(orb, count, from)
  local steps = {}
  for i = 0, count - 1 do steps[#steps + 1] = orb({ (from + i * 256 / count) % 256 }) end
  return steps
end

Moves.BUG_BITE = {
  name = "BUG BITE", type = "BUG", power = 60, accuracy = 100, pp = 20,
  category = "physical", contact = true,
  description = "Bites, and eats the BERRY the foe holds.",
  standIn = "LEECH_LIFE",
  install = function(_, load) Moves.BUG_BITE.after = load("newmoves.BugBite").after end,
  -- Three quick green nibbles, each from another side.
  anim = function(kit)
    local teeth, splat = kit.part("BITE", "SharpTeeth"), kit.part("TACKLE", "BasicHitSplat")
    local function nibble(x, y)
      return { teeth({ x, y - 26, 0, 0, 1100, 6 }), teeth({ x, y + 26, 4, 0, -1100, 6 }),
        kit.sound("SE_M_BITE"), kit.delay(6), splat({ x, y, 1, 2 }), kit.shake("target", 2, 4), kit.delay(6) }
    end
    return kit.script({ kit.lunge(4, 3), kit.delay(4), nibble(-14, -10), nibble(14, 2), nibble(-2, 10) },
      { colors = { SHARP_TEETH = green(kit), IMPACT = green(kit) }, behind = "target" })
  end,
}

Moves.X_SCISSOR = {
  name = "X-SCISSOR", type = "BUG", power = 80, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  description = "Slashes the foe with crossed claws.",
  standIn = "FURY_CUTTER",
  -- Two green blades that cross at once, twice.
  anim = function(kit)
    local slice, cross = kit.part("CUT", "CuttingSlice"), kit.part("CROSS_CHOP", "CrossImpact")
    local blade = kit.rgb(6, 24, 4)
    return kit.script(dusk(kit, {
      kit.sound("SE_M_SWORDS_DANCE", "user"), kit.task("BlendMonInAndOut", { 0, green(kit), 12, 1, 1 }, 5), kit.wait(),
      kit.lunge(4, 5), kit.delay(4), kit.sound("SE_M_RAZOR_WIND"),
      slice({ 40, -32, 0 }), slice({ 40, -32, 1 }), kit.shake("target", 3, 10), kit.delay(20),
      kit.sound("SE_M_VITAL_THROW2"), cross({ 0, 0, 1, 20 }), kit.flash(green(kit), { speed = 2 })[1],
      kit.shake("target", 5, 10),
    }), { colors = { CUT = blade, CROSS_IMPACT = blade }, behind = "target" })
  end,
}

Moves.BUG_BUZZ = {
  name = "BUG BUZZ", type = "BUG", power = 90, accuracy = 100, pp = 10,
  category = "special", sound = true,
  effect = "SPECIAL_DEFENSE_DOWN_HIT", chance = 10,
  description = "A damaging buzz that may lower SP. DEF.",
  standIn = "SIGNAL_BEAM",
  -- In the dusk, waves open out of the user and green sound rings
  -- cross the field.
  anim = function(kit)
    local ring, wave = kit.part("SUPERSONIC", "SupersonicRing"), kit.part("HYPER_VOICE", "HyperVoiceRing")
    local waves = {}
    for i = 1, 8 do
      waves[i] = { ring({ 16, 0, 0, i % 2 == 0 and 10 or -10, 24, 0 }),
        i % 2 == 1 and kit.sound("SE_M_SCREECH", "both") or {}, kit.delay(5) }
    end
    return kit.script(dusk(kit, {
      kit.shake("user", 1, 40), kit.sound("SE_M_SUPERSONIC", "user"), wave(), kit.delay(10), wave(), waves,
      kit.shake("target", 3, 20), kit.flash(green(kit), { speed = 3, times = 2 })[1],
    }), { colors = { GOLD_RING = green(kit), THIN_RING = green(kit) } })
  end,
}

Moves.U_TURN = {
  name = "U-TURN", type = "BUG", power = 70, accuracy = 100, pp = 20,
  category = "physical", contact = true,
  description = "Hits, then the user switches out.",
  standIn = "FURY_CUTTER",
  install = function(env, load) load("newmoves.SwitchOut").install(env, load, "U_TURN") end,
  -- A green streak to the target, a blow, and a trail of light back.
  anim = function(kit)
    local splat = kit.part("TACKLE", "BasicHitSplat")
    local orb = kit.part("ABSORB", "AbsorptionOrb")
    local trail = {}
    for i, y in ipairs({ -12, 6, -4, 12, 0, -8 }) do
      trail[i] = { orb({ 0, y, y, 22 }), kit.delay(2) }
    end
    return kit.script({
      kit.sound("SE_M_JUMP_KICK", "user"), kit.task("BlendBattleAnimPal", { 2, 0, 0, 12, green(kit) }, 10),
      kit.task("TranslateMonEllipticalRespectSide", { 0, 24, 6, 1, 5 }), kit.task("TraceMonBlended", { 0, 4, 7, 3 }),
      kit.delay(6), splat({ 0, 0, 1, 1 }), kit.sound("SE_M_COMET_PUNCH"), kit.shake("target", 4, 8),
      kit.flash(green(kit), { speed = 2 })[1], kit.delay(6),
      kit.sound("SE_M_SWIFT", "both"), trail, kit.wait(),
      kit.task("BlendBattleAnimPal", { 2, 0, 12, 0, green(kit) }, 10),
    }, { colors = { IMPACT = green(kit), ORBS = green(kit) }, behind = "user" })
  end,
}

Moves.STRUGGLE_BUG = {
  name = "STRUGGLE BUG", type = "BUG", power = 50, accuracy = 100, pp = 20,
  category = "special", target = "both",
  effect = "SPECIAL_ATTACK_DOWN_HIT", chance = 100,
  description = "Resists the foes. Lowers their SP. ATK.",
  standIn = "SILVER_WIND",
  -- The user writhes and sheds two bursts of green light.
  anim = function(kit)
    local orb = kit.part("HIDDEN_POWER", "HiddenPowerOrbScatter")
    local splat = kit.part("TACKLE", "BasicHitSplat")
    return kit.script({
      kit.sound("SE_M_BIND", "user"), kit.shake("user", 5, 16), kit.delay(14),
      kit.sound("SE_M_REVERSAL", "user"), burst(orb, 8, 0), kit.delay(10),
      kit.sound("SE_M_REVERSAL", "user"), burst(orb, 8, 16), kit.delay(8),
      splat({ -10, -6, 1, 2 }), kit.sound("SE_M_DOUBLE_SLAP"), kit.shake("target", 3, 10), kit.delay(5),
      splat({ 10, 8, 1, 2 }), kit.sound("SE_M_DOUBLE_SLAP"),
    }, { colors = { RED_ORB = green(kit), IMPACT = green(kit) } })
  end,
}

return Moves
