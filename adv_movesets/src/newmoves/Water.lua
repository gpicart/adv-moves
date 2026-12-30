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

local shapes  -- newmoves/WaterShapes.lua, once installed
local jet     -- newmoves/AquaJet.lua, the same
local liquid  -- newmoves/Liquidation.lua, the same

-- Foam flung every way at the middle of the target: `size` times as large,
-- still for `hold` frames.
local FOAM = {
  { points = 11, outer = 27, inner = 13, short = 0.72, color = { 3, 13, 27 } },
  { points = 11, outer = 23, inner = 11, short = 0.72, color = { 12, 22, 31 } },
  { points = 9, outer = 17, inner = 8, short = 0.75, angle = 12, color = { 31, 31, 31 } },
}
local pieces  -- newmoves/Pieces.lua, once installed
local function installPieces(_, load)
  pieces = load("newmoves.Pieces")
  pieces.install()
end

local function impact(size, hold)
  local layers = {}
  for i, foam in ipairs(FOAM) do
    layers[i] = { points = foam.points, outer = foam.outer * size, inner = foam.inner * size, short = foam.short,
      angle = foam.angle, color = foam.color }
  end
  return pieces.star({ x = 0, y = 0, frames = 2, hold = hold, fade = 6, layers = layers })
end

-- The blow of a body in water: a thud and foam, then the water breaks and
-- climbs over the target as Waterfall's does.  The thud needs its 12 frames
-- alone, as the splash plays on the same player and cuts it.  Not
-- SE_M_CRABHAMMER: in spite of its name it is the drip of a bubble.
local CLIMB, BREAKS = 7, 4  -- steps of 3 frames, and the one when it breaks
local function slam(kit, thud, size, shake)
  local out = { kit.sound(thud), impact(size, 6), kit.shake("target", shake, 14) }
  for i = 1, CLIMB do
    if i == BREAKS then out[#out + 1] = kit.sound("SE_M_WATERFALL") end
    out[#out + 1] = splat(kit, i % 2 == 0 and 8 or -8, 24 - i * 7, 1)
    out[#out + 1] = i < BREAKS and kit.delay(2) or spray(kit, "target", 1)
  end
  return out
end
local function foamBlue(kit) return kit.rgb(9, 21, 31) end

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
  install = function(_, load)
    jet = load("newmoves.AquaJet")
    jet.install()
    installPieces(nil, load)
  end,
  -- Water coils round the user, which flies wrapped in a jet of it and
  -- bursts on the target.  Its rush is Dive's dull one: Hydro Pump's opens
  -- with a chirp, which rings when the blow cuts the rest.
  anim = function(kit)
    return kit.script({
      kit.sound("SE_M_WHIRLPOOL", "user"), jet.coil(), kit.delay(jet.CHARGE - 3),
      kit.sound("SE_M_DIVE", "user"), jet.jet(), dash(kit, { 72, -28, jet.FLIGHT }),
      { op = "invisible", battler = "attacker" }, spray(kit, "user", 3), { op = "visible", battler = "attacker" },
      jet.burst(), slam(kit, "SE_M_VITAL_THROW2", 1.2, 5), kit.delay(4), back(kit, 7),
    }, { colors = { WATER_IMPACT = foamBlue(kit) } })
  end,
}

Moves.LIQUIDATION = {
  name = "LIQUIDATION", type = "WATER", power = 85, accuracy = 100, pp = 10,
  category = "physical", contact = true,
  effect = "DEFENSE_DOWN_HIT", chance = 20,
  description = "A slam of heavy water. May lower DEFENSE.",
  standIn = "CRABHAMMER",
  install = function(_, load)
    liquid = load("newmoves.Liquidation")
    liquid.install()
    installPieces(nil, load)
  end,
  -- Water gathers from all round and climbs over the user, which leaps
  -- inside a ball of it and comes down on the target with all its weight.
  anim = function(kit)
    local drop, charge, blue = water(kit, "PowerAbsorptionOrb"), {}, kit.rgb(4, 12, 31)
    local from = { { 40, -20 }, { -40, 8 }, { 14, -44 }, { -30, -32 }, { 44, 10 }, { -8, -46 }, { -44, -14 },
      { 30, -36 } }
    for i, at in ipairs(from) do
      charge[i] = { drop({ at[1], at[2], 14 }, i % 2 == 0 and "big" or "small"), kit.delay(2) }
    end
    local hidden, shown = { op = "invisible", battler = "attacker" }, { op = "visible", battler = "attacker" }
    return kit.script({
      kit.sound("SE_M_WHIRLPOOL", "user"), liquid.ball(), kit.task("BlendBattleAnimPal", { 2, 3, 0, 9, blue }, 10),
      charge, kit.shake("user", 1, 6), kit.delay(liquid.CHARGE - 34),
      hidden, dash(kit, { 72, -28, liquid.FLIGHT - 2 }),
      spray(kit, "user", 1), kit.sound("SE_M_DIVE", "user"), spray(kit, "user", 3),
      kit.sound("SE_M_MEGA_KICK2"), shown, impact(1.8, 7), liquid.burst(), kit.shake("target", 8, 18),
      kit.task("HorizontalShake", { 5, 1, 3 }), kit.delay(13),
      kit.sound("SE_M_WATERFALL"), spray(kit, "target", 5), kit.delay(8), back(kit, 8),
      kit.task("BlendBattleAnimPal", { 2, 1, 9, 0, blue }, 10),
    }, { colors = { RED_ORB = kit.rgb(4, 14, 31) } })
  end,
}

Moves.AQUA_TAIL = {
  name = "AQUA TAIL", type = "WATER", power = 90, accuracy = 90, pp = 10,
  category = "physical", contact = true,
  description = "Swings its tail like a wave in a storm.",
  standIn = "WATERFALL",
  install = function(_, load)  -- for Scald too
    shapes = load("newmoves.WaterShapes")
    shapes.install()
    installPieces(nil, load)
  end,
  -- The user steps in and swings round: its tail, in water, whips over it and
  -- through the target.
  anim = function(kit)
    return kit.script({
      kit.sound("SE_M_DIVE", "user"), dash(kit, { 60, -24, 7 }), spray(kit, "user", 2), kit.delay(4),
      kit.sound("SE_M_TAIL_WHIP", "user"), shapes.tail(), kit.delay(17),
      slam(kit, "SE_M_VITAL_THROW2", 1.3, 6), kit.delay(4), back(kit, 7),
    }, { colors = { WATER_IMPACT = foamBlue(kit) } })
  end,
}

Moves.WAVE_CRASH = {
  name = "WAVE CRASH", type = "WATER", power = 120, accuracy = 100, pp = 10,
  category = "physical", contact = true,
  effect = "DOUBLE_EDGE",
  install = installPieces,
  description = "Rams the foe inside a wave. It also hurts the user.",
  standIn = "DOUBLE_EDGE",
  -- A great wave rises and the user rides in on it, onto the target.  From
  -- the foe's side the wave comes down the screen, later and slower.
  anim = function(kit)
    local function ride(wait, frames)
      return kit.script({
        kit.sound("SE_M_SURF", "both"), kit.task("CreateSurfWave", { 0 }), kit.delay(wait),
        dash(kit, { 92, -34, frames }), spray(kit, "user", math.floor(frames / 3)),  -- 3 frames each
        slam(kit, "SE_M_MEGA_KICK2", 1.6, 8), kit.delay(16), back(kit, 14),
        kit.delay(15), kit.shake("user", 3, 8),
      }, { colors = { WATER_IMPACT = foamBlue(kit) } })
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
  -- A jet of boiling water that splashes on the target, which turns red and
  -- steams.
  anim = function(kit)
    local puff, red = kit.part("OCTAZOOKA", "OctazookaSmoke"), kit.rgb(31, 6, 2)
    local steam = {}
    local spots = { { -4, 2 }, { 5, 0 }, { -8, -5 }, { 8, -7 }, { 0, -10 }, { -10, -14 }, { 10, -16 }, { 0, -20 } }
    for i, at in ipairs(spots) do
      steam[i] = { puff({ at[1], at[2], 1, 0 }), kit.delay(4) }
    end
    return kit.script({
      kit.sound("SE_M_HYDRO_PUMP", "user"), shapes.jet(64), kit.delay(13),
      kit.shake("target", 2, 24), kit.task("BlendBattleAnimPal", { 4, 2, 0, 9, red }, 10), shapes.splash(kit, 17),
      kit.sound("SE_M_FLAME_WHEEL2"), steam, kit.task("BlendBattleAnimPal", { 4, 2, 9, 0, red }, 10),
    }, { colors = { GRAY_SMOKE = kit.rgb(28, 29, 31) } })
  end,
}

return Moves
