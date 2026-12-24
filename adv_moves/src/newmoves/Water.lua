-- New Water moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- Pieces of their animations: a water splat on the target (size 0, the big
-- one, to 3), `count` pairs of drops thrown up at "user" or "target", and
-- the user's dash to { x, y, frames } and back.
local function splat(kit, x, y, size)
  return kit.part("WATER_GUN", "WaterHitSplat")({ x, y, 1, size }, { on = "target" })
end

local function spray(kit, who, count)
  local drop, out, side = kit.part("DIVE", "SprayWaterDroplet"), {}, who == "target" and 1 or 0
  for i = 1, count do out[i] = { drop({ 0, side }), drop({ 1, side }), kit.delay(2) } end
  return out
end

local function dash(kit, to)
  return kit.part("DOUBLE_EDGE", "SlideMonToOffset")({ 0, to[1], to[2], 1, to[3] })
end

local function back(kit, frames)
  return kit.part("DOUBLE_EDGE", "SlideMonToOriginalPos")({ 0, 0, frames })
end

-- Quick Attack's flags: King's Rock works with a move that only goes first.
Moves.AQUA_JET = {
  name = "AQUA JET", type = "WATER", power = 40, accuracy = 100, pp = 20,
  category = "physical", contact = true, priority = 1,
  effect = "QUICK_ATTACK", flags = { kingsRock = true },
  description = "Dashes in a jet of water. It always goes first.",
  standIn = "QUICK_ATTACK",
  -- The user shoots off in a jet of water and bursts on the target.
  anim = function(kit)
    local jet = kit.part("WATER_GUN", "WaterGunProjectile")
    local trail = {}
    for i, y in ipairs({ 0, 12, -6, 6, -2, 14, 2, 8, -4, 4 }) do
      trail[i] = { jet({ 4, y, 0, y, 9, 0 }, { tag = "WATER_ORB" }), kit.delay(1) }
    end
    return kit.script({
      kit.sound("SE_M_DIVE", "user"), spray(kit, "user", 2),
      dash(kit, { 72, -28, 7 }), trail,
      kit.sound("SE_M_CRABHAMMER"), splat(kit, 0, 0, 0), kit.shake("target", 4, 8), spray(kit, "target", 3),
      kit.delay(8), back(kit, 6),
    }, { colors = { WATER_ORB = kit.rgb(6, 16, 31) } })
  end,
}

Moves.LIQUIDATION = {
  name = "LIQUIDATION", type = "WATER", power = 85, accuracy = 100, pp = 10,
  category = "physical", contact = true,
  effect = "DEFENSE_DOWN_HIT", chance = 20,
  description = "A slam of heavy water. May lower DEFENSE.",
  standIn = "CRABHAMMER",
  -- Water whirls in round the target, then crushes it in one heavy blow.
  anim = function(kit)
    local orb, whirl = kit.part("WHIRLPOOL", "Whirlpool"), {}
    for i = 0, 7 do
      whirl[#whirl + 1] = orb({ 0, 30 - i * 3, 256 + i * 24, 26 - i * 2, 9, i % 2 == 0 and 44 or -44, 1 })
      whirl[#whirl + 1] = kit.delay(2)
    end
    return kit.script({
      kit.sound("SE_M_WHIRLPOOL"), whirl, kit.delay(6),
      kit.lunge(5, 5), kit.delay(5), kit.sound("SE_M_CRABHAMMER"),
      splat(kit, 0, 0, 0), splat(kit, -14, 10, 1), splat(kit, 14, 10, 1),
      kit.task("ScaleMonAndRestore", { 10, -12, 8, 1, 0 }), kit.shake("target", 6, 12),
      kit.flash(kit.rgb(4, 10, 31), { on = "target", speed = 2 })[1], spray(kit, "target", 3),
    }, { colors = { WATER_IMPACT = kit.rgb(6, 10, 28), WATER_ORB = kit.rgb(6, 14, 30) } })
  end,
}

Moves.AQUA_TAIL = {
  name = "AQUA TAIL", type = "WATER", power = 90, accuracy = 90, pp = 10,
  category = "physical", contact = true,
  description = "Swings its tail like a wave in a storm.",
  standIn = "WATERFALL",
  -- The user swings round and its tail comes down as a crest of water.
  anim = function(kit)
    local drop, crest = kit.part("WATER_GUN", "WaterGunProjectile"), {}
    for i = 0, 5 do
      crest[#crest + 1] = drop({ 0, -10 - i * 4, 8 - i * 4, -12 + i * 5, 14, -34 - i * 3 }, { tag = "WATER_ORB" })
      crest[#crest + 1] = kit.delay(1)
    end
    return kit.script({
      kit.sound("SE_M_TAIL_WHIP", "user"), kit.task("TranslateMonEllipticalRespectSide", { 0, 14, 5, 1, 4 }),
      kit.delay(5), crest, kit.delay(6),
      kit.sound("SE_M_WATERFALL"), kit.part("KNOCK_OFF", "KnockOffStrike")({ -16, -16 }, { on = "target" }),
      kit.delay(8),
      splat(kit, 0, 4, 0), kit.shake("target", 5, 10), spray(kit, "target", 3),
    }, { colors = { SLAM_HIT_2 = kit.rgb(6, 16, 31), WATER_ORB = kit.rgb(6, 16, 31) } })
  end,
}

Moves.WAVE_CRASH = {
  name = "WAVE CRASH", type = "WATER", power = 120, accuracy = 100, pp = 10,
  category = "physical", contact = true,
  effect = "DOUBLE_EDGE",
  description = "Rams the foe inside a wave. It also hurts the user.",
  standIn = "DOUBLE_EDGE",
  -- A great wave covers the field, and the user bursts out of it.
  anim = function(kit)
    return kit.script({
      kit.sound("SE_M_SURF", "both"), kit.task("CreateSurfWave", { 0 }), kit.delay(58),
      kit.sound("SE_M_DIVE", "user"), spray(kit, "user", 3), dash(kit, { 92, -34, 8 }), kit.delay(8),
      kit.sound("SE_M_CRABHAMMER"), splat(kit, 0, 0, 0), kit.shake("target", 8, 16),
      kit.part("DIVE", "DiveWaterSplash")({ 1 }, { on = "target" }), kit.sound("SE_M_DIVE"),
      spray(kit, "target", 4), kit.delay(8), back(kit, 12), kit.delay(13), kit.shake("user", 3, 8),
    })
  end,
}

-- Its hot water thaws: the user by the native effect (Flame Wheel's), the
-- target here, where the engine only knows Fire moves.
Moves.SCALD = {
  name = "SCALD", type = "WATER", power = 80, accuracy = 100, pp = 15,
  category = "special",
  effect = "THAW_HIT", chance = 30,
  description = "Shoots boiling water. It may leave a burn.",
  standIn = "SURF",
  after = function(M)
    local ad, target = M.adapter, M.target
    if ad:status(target) ~= "FRZ" or ad:isFainted(target) or M.hitSubstitute == target then return end
    ad:clearStatus(target)
    ad:sayText("STRINGID_PKMNWASDEFROSTED", { def = target })
  end,
  -- A pale, boiling stream; the target turns red and steams.
  anim = function(kit)
    local orb, puff = kit.part("HYDRO_PUMP", "HydroPumpOrb"), kit.part("OCTAZOOKA", "OctazookaSmoke")
    local stream, steam, red = {}, {}, kit.rgb(31, 6, 2)
    for i = 1, 14 do
      stream[i] = { orb({ 10, 4, 0, i % 3 * 3 }), kit.delay(2) }
    end
    local spots = { { -14, 8 }, { 12, 2 }, { -4, -8 }, { 18, -12 }, { -18, -14 }, { 4, -20 }, { -8, -26 }, { 14, -30 } }
    for i, at in ipairs(spots) do
      steam[i] = { puff({ at[1], at[2], 1, 0 }), kit.delay(4) }
    end
    return kit.script({
      kit.sound("SE_M_HYDRO_PUMP", "user"), kit.task("StartSinAnimTimer", { 100 }, 5), stream,
      kit.shake("target", 2, 24), kit.task("BlendBattleAnimPal", { 4, 2, 0, 9, red }, 10), stream,
      kit.sound("SE_M_FLAME_WHEEL2"), steam, kit.task("BlendBattleAnimPal", { 4, 2, 9, 0, red }, 10),
    }, { colors = { WATER_ORB = kit.rgb(20, 26, 31), GRAY_SMOKE = kit.rgb(28, 29, 31) } })
  end,
}

return Moves
