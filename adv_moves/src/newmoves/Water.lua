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

-- Round water in two sizes, with light and shade on it: a maker of steps
-- moved by the engine's `callback` with its arguments.  The big ones are
-- red: paint RED_ORB.
local function water(kit, callback)
  local small, big = kit.part("REVERSAL", "ReversalOrb"), kit.part("HIDDEN_POWER", "HiddenPowerOrb")
  return function(args, size, who)
    local op = (size == "big" and big or small)(args, { on = who or "user" })
    op.callback = callback
    return op
  end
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
  -- The user shoots off in a splash and bursts on the target.
  anim = function(kit)
    return kit.script({
      kit.sound("SE_M_DIVE", "user"), spray(kit, "user", 2),
      dash(kit, { 72, -28, 7 }), spray(kit, "user", 3),
      kit.sound("SE_M_CRABHAMMER"), splat(kit, 0, 0, 0), kit.shake("target", 4, 8), spray(kit, "target", 4),
      kit.delay(6), back(kit, 6),
    })
  end,
}

Moves.LIQUIDATION = {
  name = "LIQUIDATION", type = "WATER", power = 85, accuracy = 100, pp = 10,
  category = "physical", contact = true,
  effect = "DEFENSE_DOWN_HIT", chance = 20,
  description = "A slam of heavy water. May lower DEFENSE.",
  standIn = "CRABHAMMER",
  -- Water gathers in the user from all round, then it slams into the target
  -- with all of it.
  anim = function(kit)
    local drop, charge, blue = water(kit, "PowerAbsorptionOrb"), {}, kit.rgb(4, 12, 31)
    local from = { { 40, -20 }, { -40, 8 }, { 14, -44 }, { -30, -32 }, { 44, 10 }, { -8, -46 }, { -44, -14 },
      { 30, -36 } }
    for round = 1, 2 do
      for i, at in ipairs(from) do
        charge[#charge + 1] = { drop({ at[1], at[2], 14 }, (i + round) % 2 == 0 and "big" or "small"), kit.delay(2) }
      end
    end
    return kit.script({
      kit.sound("SE_M_WHIRLPOOL", "user"), kit.task("BlendBattleAnimPal", { 2, 3, 0, 9, blue }, 10), charge,
      kit.shake("user", 1, 6), kit.delay(14),
      kit.sound("SE_M_DIVE", "user"), dash(kit, { 72, -28, 6 }), spray(kit, "user", 3),
      kit.sound("SE_M_CRABHAMMER"), splat(kit, 0, 0, 0), splat(kit, -16, 10, 1), splat(kit, 16, 10, 1),
      kit.part("DIVE", "DiveWaterSplash")({ 1 }, { on = "target" }), kit.shake("target", 6, 12),
      spray(kit, "target", 4), kit.delay(8), back(kit, 8), kit.task("BlendBattleAnimPal", { 2, 1, 9, 0, blue }, 10),
    }, { colors = { WATER_IMPACT = kit.rgb(6, 10, 28), RED_ORB = kit.rgb(4, 14, 31) } })
  end,
}

Moves.AQUA_TAIL = {
  name = "AQUA TAIL", type = "WATER", power = 90, accuracy = 90, pp = 10,
  category = "physical", contact = true,
  description = "Swings its tail like a wave in a storm.",
  standIn = "WATERFALL",
  -- The user swings round and a tail of water whips over onto the target.
  anim = function(kit)
    local drop, fling = kit.part("DIVE", "SprayWaterDroplet"), {}
    for i = 0, 11 do  -- thrown off the tail as it comes round
      local op = drop({ 0, -12 + i % 3 * 5, 14 - i % 5 * 7, -16 + i % 4 * 7, 14, -30 - i % 3 * 7 }, { on = "user" })
      op.callback = "ThrowProjectile"
      fling[#fling + 1] = { op, kit.delay(i % 2) }
    end
    return kit.script({
      kit.sound("SE_M_TAIL_WHIP", "user"), kit.task("TranslateMonEllipticalRespectSide", { 0, 14, 5, 1, 4 }),
      kit.delay(5), fling, kit.delay(5),
      kit.sound("SE_M_WATERFALL"), kit.part("KNOCK_OFF", "KnockOffStrike")({ -16, -16 }, { on = "target" }),
      kit.delay(8),
      splat(kit, 0, 4, 0), splat(kit, 14, 12, 1), kit.shake("target", 5, 10), spray(kit, "target", 4),
    }, { colors = { SLAM_HIT_2 = kit.rgb(6, 16, 31) } })
  end,
}

Moves.WAVE_CRASH = {
  name = "WAVE CRASH", type = "WATER", power = 120, accuracy = 100, pp = 10,
  category = "physical", contact = true,
  effect = "DOUBLE_EDGE",
  description = "Rams the foe inside a wave. It also hurts the user.",
  standIn = "DOUBLE_EDGE",
  -- A great wave rises and the user rides in on it, onto the target.  From
  -- the foe's side the wave comes down the screen, later and slower.
  anim = function(kit)
    local function ride(wait, frames)
      return kit.script({
        kit.sound("SE_M_SURF", "both"), kit.task("CreateSurfWave", { 0 }), kit.delay(wait),
        dash(kit, { 92, -34, frames }), spray(kit, "user", math.floor(frames / 3)),  -- 3 frames each
        kit.sound("SE_M_CRABHAMMER"), splat(kit, 0, 0, 0), kit.shake("target", 8, 16),
        kit.part("DIVE", "DiveWaterSplash")({ 1 }, { on = "target" }), kit.sound("SE_M_DIVE"),
        spray(kit, "target", 4), kit.delay(20), back(kit, 14), kit.delay(15), kit.shake("user", 3, 8),
      })
    end
    return kit.bySide(ride(8, 34), ride(34, 50))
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
    local drop, puff = water(kit, "ToTargetInSinWave"), kit.part("OCTAZOOKA", "OctazookaSmoke")
    local stream, steam, red = {}, {}, kit.rgb(31, 6, 2)
    for i = 1, 14 do
      stream[i] = { drop({ 10, 4, 0, i % 3 * 3 }, "big"), drop({ 10, 4, 0, 11 - i % 3 * 3 }), kit.delay(1),
        drop({ 10, 4, 0, 6 }, "big"), kit.delay(1) }
    end
    local spots = { { -14, 8 }, { 12, 2 }, { -4, -8 }, { 18, -12 }, { -18, -14 }, { 4, -20 }, { -8, -26 }, { 14, -30 } }
    for i, at in ipairs(spots) do
      steam[i] = { puff({ at[1], at[2], 1, 0 }), kit.delay(4) }
    end
    return kit.script({
      kit.sound("SE_M_HYDRO_PUMP", "user"), kit.task("StartSinAnimTimer", { 100 }, 5), stream,
      kit.shake("target", 2, 24), kit.task("BlendBattleAnimPal", { 4, 2, 0, 9, red }, 10), stream,
      kit.sound("SE_M_FLAME_WHEEL2"), steam, kit.task("BlendBattleAnimPal", { 4, 2, 9, 0, red }, 10),
    }, { colors = { RED_ORB = kit.rgb(10, 21, 31), BLUE_ORB = kit.rgb(12, 23, 31), GRAY_SMOKE = kit.rgb(28, 29, 31) } })
  end,
}

return Moves
