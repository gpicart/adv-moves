-- The animations of the new Fairy moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: a native sprite's frames; `moved` gives it
-- another one's movement (the engine's callback) and that one's arguments.
local Anims = {}

local function moved(callback, op)
  op.callback = callback
  return op
end

-- Pieces flying out of the target: { { sideways speed, height }, ... }.
local OUT = { { 160, -30 }, { -256, -42 }, { 128, -14 }, { 416, -38 }, { -128, -22 }, { -384, -31 } }
local function burst(sprite, tag, first, last)
  local out = {}
  for i = first or 1, last or #OUT do out[#out + 1] = sprite({ OUT[i][1], OUT[i][2] }, { on = "target", tag = tag }) end
  return out
end

-- The screen's background towards a colour, or back from it.
local function fade(kit, color, from, to)
  return { kit.task("BlendBattleAnimPal", { 1, 1, from, to, color }, 10), kit.wait() }
end

-- One open hand sweeping across the target, and sparkles flying off.
function Anims.pixieSlap(kit)
  local pink = kit.rgb(31, 14, 24)
  local hand, spark = kit.part("KARATE_CHOP", "KarateChop"), kit.part("SWEET_KISS", "RedHeartBurst")
  local splat, lunge = kit.part("IRON_TAIL", "BasicHitSplat"), kit.part("IRON_TAIL", "HorizontalLunge")
  return kit.script({
    lunge({ 4, 4 }), kit.delay(3),
    hand({ -28, -14, 40, 16, 12, 1, 3, 1 }, { on = "target" }), kit.sound("SE_M_CHARM", "target"), kit.delay(6),
    splat({ 0, 0, 1, 1 }), kit.sound("SE_M_DOUBLE_SLAP", "target"),
    kit.task("ShakeMon", { 1, 3, 0, 5, 1 }), burst(spark, "SPARKLE_6"),
    kit.delay(5), burst(spark, "MAGENTA_HEART", 1, 2),
  }, { colors = { HANDS_AND_FEET = pink, IMPACT = pink, SPARKLE_6 = kit.rgb(31, 20, 27) }, behind = "target" })
end

-- A wound-up ram in the dark; the foe's spirit comes off in shards.
function Anims.spiritBreak(kit)
  local magenta, night = kit.rgb(30, 6, 22), kit.rgb(8, 0, 10)
  local splat, ring = kit.part("IRON_TAIL", "BasicHitSplat"), kit.part("SOFTBOILED", "ThinRingExpanding")
  local shard, slide = kit.part("BRICK_BREAK", "BrickBreakWallShard"), kit.part("BODY_SLAM", "SlideMonToOriginalPos")
  local function piece(x, y, frame)
    return moved("RockFragment", shard({ 0, 0, x, y, 22, frame }, { on = "target" }))
  end
  return kit.script({
    fade(kit, night, 0, 10),
    kit.task("WindUpLunge", { 0, -24, 8, 23, 10, 40, 10 }, 5), kit.sound("SE_M_TAKE_DOWN", "user"), kit.delay(34),
    splat({ 0, 0, 1, 0 }), kit.sound("SE_M_MEGA_KICK2", "target"),
    kit.flash(kit.rgb(31, 18, 28), { on = "target", speed = 2, strength = 14 })[1],
    kit.task("ShakeMon2", { 1, 5, 0, 14, 1 }), ring({ 0, 0, 1, 1 }),
    piece(-44, -36, 0), piece(44, -36, 0), piece(-52, 10, 0), piece(52, 10, 0), piece(0, -52, 0), piece(0, 40, 0),
    kit.sound("SE_M_BRICK_BREAK", "target"), kit.wait(),
    slide({ 0, 0, 5 }), kit.wait(), fade(kit, night, 10, 0),
  }, { colors = { IMPACT = magenta, TORN_METAL = magenta, THIN_RING = kit.rgb(31, 16, 26) }, behind = "target" })
end

-- A cry whose waves carry hearts.
function Anims.disarmingVoice(kit)
  local ring, heart = kit.part("HYPER_VOICE", "HyperVoiceRing"), kit.part("SWEET_KISS", "RedHeartBurst")
  local steps = { kit.task("SoundTask_PlayCryWithEcho", { 0 }, 5) }
  local function note(sway, phase, tag)
    return moved("ToTargetInSinWave", heart({ 18, -6, 0, sway, 0, 0, 0, phase }, { on = "user", tag = tag }))
  end
  for _ = 1, 3 do
    steps[#steps + 1] = {
      ring({ 30, 0, 0, 0, 0, 0, 1 }), kit.task("ScaleMonAndRestore", { -4, -4, 5, 0, 0 }, 5),
      note(14, 0, "MAGENTA_HEART"), kit.delay(5), note(20, 60, "PINK_HEART"), kit.delay(5),
      note(14, 100, "MAGENTA_HEART"), kit.delay(8),
    }
  end
  steps[#steps + 1] = { kit.task("ShakeMon2", { 1, 2, 0, 12, 1 }), burst(heart, "MAGENTA_HEART"),
    kit.sound("SE_M_ATTRACT2", "target"), kit.task("SoundTask_WaitForCry", {}, 5) }
  return kit.script(steps, { colors = { THIN_RING = kit.rgb(31, 14, 24) } })
end

-- A kiss blown to the foe; its strength comes back as hearts.
function Anims.drainingKiss(kit)
  local heart, star = kit.part("SWEET_KISS", "RedHeartBurst"), kit.part("GIGA_DRAIN", "HealingBlueStar")
  local splat, taken = kit.part("IRON_TAIL", "BasicHitSplat"), kit.part("CHARM", "MagentaHeart")
  local steps = {
    moved("TranslateAnimSpriteToTargetMonLocation", heart({ 20, -8, 0, 0, 26, 0 }, { on = "user" })),
    kit.sound("SE_M_CHARM", "user"), kit.wait(),
    splat({ 0, 0, 1, 1 }), burst(heart, "RED_HEART"), kit.sound("SE_M_ATTRACT2", "target"),
    kit.task("ShakeMon", { 1, 0, 3, 6, 1 }), kit.delay(24),
  }
  local from = { { 0, 5, 12, 30 }, { 12, -14, -24, 36 }, { -12, 14, 26, 38 }, { 6, -4, -10, 30 }, { -8, 0, 34, 40 } }
  for round = 1, 2 do
    for i, args in ipairs(from) do
      steps[#steps + 1] = { moved("AbsorptionOrb", taken(args, { on = "target" })),
        i % 2 == round % 2 and kit.sound("SE_M_ABSORB_2", "target") or {}, kit.delay(5) }
    end
  end
  steps[#steps + 1] = { kit.delay(20), kit.sound("SE_M_MILK_DRINK", "user"), star({ -12, 8, 0, 0 }, { on = "user" }),
    kit.delay(6), star({ 12, -8, 0, 0 }, { on = "user" }), kit.delay(6), star({ 0, 0, 0, 0 }, { on = "user" }) }
  return kit.script(steps, { colors = { IMPACT = kit.rgb(31, 12, 20), BLUE_STAR = kit.rgb(31, 14, 24) },
    behind = "target" })
end

-- Light swelling out of the user, then two flashes full of stars.
function Anims.dazzlingGleam(kit)
  local rose, white = kit.rgb(31, 22, 29), kit.rgb(31, 31, 31)
  local ring, star = kit.part("SOFTBOILED", "ThinRingExpanding"), kit.part("GIGA_DRAIN", "HealingBlueStar")
  local glint = kit.part("DISABLE", "SpinningSparkle")
  local function stars(list)
    local out = {}
    for _, at in ipairs(list) do
      out[#out + 1] = { star({ at[1], at[2], 1, 0 }, { on = "target" }), kit.delay(3) }
    end
    return out
  end
  return kit.script({
    fade(kit, kit.rgb(6, 2, 8), 0, 8),
    glint({ 14, -14 }), kit.sound("SE_M_DETECT", "user"), kit.delay(8), glint({ -14, 6 }), kit.delay(10),
    ring({ 0, 0, 0, 0 }, { on = "user" }), kit.sound("SE_M_MORNING_SUN", "both"), kit.delay(8),
    ring({ 0, 0, 0, 0 }, { on = "user" }), kit.delay(8),
    kit.flash(white, { on = "all", speed = 1, strength = 16 })[1], kit.wait(),
    ring({ 0, 0, 1, 1 }, { on = "target" }), kit.task("ShakeMon2", { 1, 2, 0, 20, 1 }),
    stars({ { -18, -16 }, { 16, 4 }, { -4, 14 }, { 18, -20 } }),
    kit.flash(rose, { on = "all", speed = 1, strength = 14 })[1], ring({ 0, 0, 1, 1 }, { on = "target" }),
    stars({ { 0, -8 }, { -20, 6 }, { 20, 14 }, { -10, -24 } }),
  }, { colors = { THIN_RING = rose, BLUE_STAR = kit.rgb(31, 16, 25), SPARKLE_4 = rose } })
end

-- A moon rises over the user, gathers light and is thrown at the foe.
function Anims.moonblast(kit)
  local night, rose = kit.rgb(3, 1, 10), kit.rgb(31, 17, 26)
  local moon, spark = kit.part("MOONLIGHT", "Moon"), kit.part("SWEET_KISS", "RedHeartBurst")
  local boom, orb = kit.part("SELFDESTRUCT", "Explosion"), kit.part("HYPER_BEAM", "HyperBeamOrb")
  local light = {}
  for i, x in ipairs({ -22, 16, -8, 24, 4, -16, 12 }) do
    light[i] = { moved("RaiseSprite", orb({ x, 30, -46, 16, 0 }, { on = "user", sub = 3 })), kit.delay(5) }
  end
  return kit.script({
    fade(kit, night, 0, 12), kit.sound("SE_M_MOONLIGHT", "user"),
    moved("RaiseSprite", moon({ 4, 12, -28, 20, 0 }, { on = "user" })), kit.delay(18),
    moved("RaiseSprite", moon({ 4, -16, 0, 62, 0 }, { on = "user" })), light, kit.delay(17),
    moved("TranslateAnimSpriteToTargetMonLocation", moon({ 4, -16, 0, 0, 16, 0 }, { on = "user" })),
    kit.sound("SE_M_HYPER_BEAM2", "user"), kit.delay(15),
    kit.flash(rose, { on = "all", speed = 1, strength = 12 })[1], kit.sound("SE_M_SELF_DESTRUCT", "target"),
    kit.task("ShakeMon2", { 1, 5, 0, 20, 1 }), burst(spark, "SPARKLE_6"),
    boom({ 0, 0, 1, 0 }, { on = "target" }), kit.delay(5),
    boom({ 18, -14, 1, 0 }, { on = "target" }), kit.delay(5),
    boom({ -18, 12, 1, 0 }, { on = "target" }), burst(spark, "SPARKLE_6"),
  }, { colors = { MOON = kit.rgb(30, 24, 28), EXPLOSION = rose, SPARKLE_6 = kit.rgb(31, 22, 28), ORBS = rose } })
end

return Anims
