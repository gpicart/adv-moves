-- The animations of the new Steel moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: a native sprite's frames; `moved` gives it
-- another one's movement (the engine's callback) and that one's arguments.
local Anims = {}

local function moved(callback, op)
  op.callback = callback
  return op
end

local function fade(kit, color, from, to)
  return { kit.task("BlendBattleAnimPal", { 1, 1, from, to, color }, 10), kit.wait() }
end

-- Fists shot from the user like bullets, each with its own hit.
function Anims.bulletPunch(kit)
  local steel = kit.rgb(15, 18, 24)
  local fist, splat = kit.part("MACH_PUNCH", "FistFoot"), kit.part("IRON_TAIL", "BasicHitSplat")
  local steps = { kit.flash(kit.rgb(24, 26, 31), { on = "user", speed = 1, strength = 12 })[1], kit.delay(6) }
  for i, at in ipairs({ { -10, -14 }, { 12, 6 }, { -6, 12 }, { 14, -12 }, { 0, 0 } }) do
    local last = i == 5
    steps[#steps + 1] = {
      moved("TranslateAnimSpriteToTargetMonLocation", fist({ 16, at[2], at[1], at[2], 6, 0 }, { on = "user" })),
      kit.sound("SE_M_RAZOR_WIND2", "user"), kit.delay(6),
      splat({ at[1], at[2], 1, last and 0 or 2 }),
      kit.sound(last and "SE_M_MEGA_KICK2" or "SE_M_COMET_PUNCH", "target"),
      kit.task("ShakeMon", { 1, last and 5 or 2, 0, last and 8 or 2, 1 }), kit.delay(1),
    }
  end
  return kit.script(steps, { colors = { HANDS_AND_FEET = steel, IMPACT = kit.rgb(31, 26, 8) }, behind = "target" })
end

-- The body turns to metal, draws back and rams head first: sparks fly.
function Anims.ironHead(kit)
  local splat, ring = kit.part("IRON_TAIL", "BasicHitSplat"), kit.part("SOFTBOILED", "ThinRingExpanding")
  local glint, spark = kit.part("DISABLE", "SpinningSparkle"), kit.part("SWEET_KISS", "RedHeartBurst")
  local slide, back = kit.part("BODY_SLAM", "SlideMonToOffset"), kit.part("BODY_SLAM", "SlideMonToOriginalPos")
  local sparks = {}
  for _, out in ipairs({ { 300, -20 }, { -300, -24 }, { 180, -40 }, { -180, -36 } }) do
    sparks[#sparks + 1] = spark(out, { on = "target", tag = "SPARKLE_6" })
  end
  return kit.script({
    kit.task("MetallicShine", { 1, 0, 0 }, 5), kit.sound("SE_M_HARDEN", "user"), kit.wait(),
    glint({ 20, -18 }), kit.sound("SE_M_DETECT", "user"), kit.delay(10),
    slide({ 0, -18, 0, 0, 10 }), kit.delay(14), slide({ 0, 34, 0, 0, 3 }), kit.delay(3),
    splat({ 0, 0, 1, 0 }), ring({ 0, 0, 1, 1 }), sparks, kit.sound("SE_M_HEADBUTT", "target"),
    kit.sound("SE_M_VICEGRIP", "target"), kit.task("ShakeMon2", { 1, 6, 0, 12, 1 }),
    kit.task("ShakeBattleTerrain", { 2, 0, 6, 1 }), kit.delay(12),
    back({ 0, 0, 6 }), kit.wait(), kit.task("SetGrayscaleOrOriginalPal", { 0, 1 }, 5),
  }, { colors = { IMPACT = kit.rgb(18, 21, 27), THIN_RING = kit.rgb(22, 25, 31),
    SPARKLE_4 = kit.rgb(16, 19, 26) }, behind = "target" })
end

-- Light gathers on a mirror in front of the user and shoots off it.
function Anims.mirrorShot(kit)
  local wall, glint = kit.part("BARRIER", "BarrierWall"), kit.part("DISABLE", "SpinningSparkle")
  local star, shard = kit.part("GIGA_DRAIN", "HealingBlueStar"), kit.part("BRICK_BREAK", "BrickBreakWallShard")
  local shots = {}
  for i, y in ipairs({ -8, 8, 0 }) do
    shots[i] = { moved("TranslateAnimSpriteToTargetMonLocation", star({ 36, y, 0, y, 9, 0 }, { on = "user" })),
      kit.sound("SE_M_SWIFT", "user"), kit.delay(5) }
  end
  local function piece(x, y, frame)
    return moved("RockFragment", shard({ 0, 0, x, y, 18, frame }, { on = "target" }))
  end
  return kit.script({
    wall({ 40, 0, 10169 }), kit.sound("SE_M_REFLECT", "user"), kit.delay(14),
    glint({ 34, -14 }), kit.delay(8), glint({ 44, 10 }), kit.delay(10), shots, kit.delay(4),
    kit.flash(kit.rgb(31, 31, 31), { on = "target", speed = 1, times = 2, strength = 16 })[1],
    piece(-36, -30, 0), piece(38, -26, 0), piece(-30, 28, 0), piece(34, 30, 0),
    star({ 0, 0, 1, 0 }, { on = "target" }), kit.sound("SE_M_BRICK_BREAK", "target"),
    kit.task("ShakeMon", { 1, 3, 0, 8, 1 }),
  }, { colors = { BLUE_STAR = kit.rgb(22, 26, 31), TORN_METAL = kit.rgb(20, 24, 30) }, behind = "user" })
end

-- Light drawn in, one silver ball of it and the beam behind.
function Anims.flashCannon(kit)
  local silver, dark = kit.rgb(22, 25, 31), kit.rgb(2, 3, 6)
  local inward, orb = kit.part("SOLARBEAM", "PowerAbsorptionOrb"), kit.part("HYPER_BEAM", "HyperBeamOrb")
  local ball, boom = kit.part("PSYCHO_BOOST", "PsychoBoostOrb"), kit.part("SELFDESTRUCT", "Explosion")
  local steps = { fade(kit, dark, 0, 10) }
  local from = { { 40, 40 }, { -40, -40 }, { 0, 40 }, { 0, -40 }, { 40, -20 }, { -40, 20 }, { -20, -40 }, { 20, 40 } }
  for i, at in ipairs(from) do
    steps[#steps + 1] = { inward({ at[1], at[2], 16 }, { on = "user" }),
      i % 2 == 1 and kit.sound("SE_M_ABSORB", "user") or {}, kit.delay(4) }
  end
  steps[#steps + 1] = { kit.delay(10), kit.sound("SE_M_HYPER_BEAM", "user"),
    kit.task("ShakeMon", { 0, 2, 0, 12, 1 }),
    moved("TranslateAnimSpriteToTargetMonLocation", ball({ 20, 0, 0, 0, 18, 0 }, { on = "user" })) }
  for _ = 1, 9 do steps[#steps + 1] = { orb(), orb(), kit.delay(2) } end
  steps[#steps + 1] = {
    kit.flash(kit.rgb(31, 31, 31), { on = "all", speed = 1, strength = 13 })[1], kit.sound("SE_M_EXPLOSION", "target"),
    kit.task("ShakeMon2", { 1, 5, 0, 16, 1 }), boom({ 0, 0, 1, 0 }, { on = "target" }), kit.delay(5),
    boom({ 14, -14, 1, 0 }, { on = "target" }), boom({ -14, 14, 1, 0 }, { on = "target" }) }
  return kit.script(steps, { colors = { ORBS = silver, CIRCLE_OF_LIGHT = silver, EXPLOSION = silver } })
end

-- The user spins inside steel rings, dashes, and the rings go on around
-- the foe.
function Anims.gyroBall(kit)
  local rings, splat = kit.part("RAPID_SPIN", "RapidSpin"), kit.part("IRON_TAIL", "BasicHitSplat")
  local slide, back = kit.part("BODY_SLAM", "SlideMonToOffset"), kit.part("BODY_SLAM", "SlideMonToOriginalPos")
  local function spin(who, times)
    local out = {}
    for _ = 1, times do
      out[#out + 1] = { rings({ who, 0, 32, -32, 40, -4 }), kit.sound("SE_M_TWISTER", who == 0 and "user" or "target"),
        kit.delay(9) }
    end
    return out
  end
  return kit.script({
    kit.task("SetGrayscaleOrOriginalPal", { 0, 0 }, 5), spin(0, 4),
    slide({ 0, 30, 0, 0, 4 }), kit.delay(4),
    splat({ 0, 0, 1, 0 }), kit.sound("SE_M_MEGA_KICK2", "target"), kit.task("ShakeMon2", { 1, 4, 0, 24, 1 }),
    spin(1, 2), splat({ 8, -8, 1, 1 }), kit.sound("SE_M_COMET_PUNCH", "target"), kit.delay(8),
    back({ 0, 0, 6 }), kit.wait(),
    kit.task("SetGrayscaleOrOriginalPal", { 0, 1 }, 5),
  }, { colors = { RAPID_SPIN = kit.rgb(17, 20, 26), IMPACT = kit.rgb(20, 23, 29) }, behind = "user" })
end

return Anims
