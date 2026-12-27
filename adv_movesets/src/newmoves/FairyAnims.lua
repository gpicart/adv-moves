-- The animations of the new Fairy moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: a native sprite's frames; `moved` gives it
-- another one's movement (the engine's callback) and that one's arguments.
local Anims = {}

local function moved(callback, op)
  op.callback = callback
  return op
end

-- A sheet's first frame as it is, 32x32 if no size: no scaling, no frames.
local function plain(sheet, callback, args, opts)
  local size = opts.size or 32
  return { op = "createsprite", template = "gAdvPlainSpriteTemplate", callback = callback, tag = sheet,
    w = size, h = size, animBattler = opts.on == "target" and "target" or "attacker", subpriority = opts.sub or 2,
    args = args }
end

-- That sprite thrown from beside the user to the target in `frames` frames.
local function thrown(sheet, y, frames, opts)
  return plain(sheet, "TranslateAnimSpriteToTargetMonLocation", { 24, y, 0, opts.to or 0, frames, 0 }, opts or {})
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

local Pieces, Flight, Clouds  -- of this folder; installPlayRough loads them
function Anims.installPlayRough(_, load)
  Pieces, Flight, Clouds = load("newmoves.Pieces"), load("newmoves.Flight"), load("newmoves.Clouds")
  Pieces.install()
  Flight.install()
end

local SCUFFLE = 70  -- its frames
local CLOUD = { line = { 0.55, 0.2, 0.42 }, body = { 1, 0.78, 0.88 }, light = { 1, 0.95, 0.97 } }
local ROSE_STAR = {
  { points = 12, outer = 40, inner = 18, short = 0.66, color = { 21, 3, 14 } },
  { points = 12, outer = 34, inner = 16, short = 0.66, color = { 31, 14, 23 } },
  { points = 10, outer = 22, inner = 10, short = 0.7, angle = 13, color = { 31, 31, 28 } },
}

-- A fist or a foot that pokes out of the cloud, and what flies off with it.
local function scuffleBlow(kit, i)
  local at = ({ { -34, -12 }, { 32, 8 }, { 14, -30 }, { -28, 18 }, { 34, -16 }, { -10, -32 } })[i]
  local far = { at[1] * 2, at[2] * 1.9 - 10 }
  local heart = i % 2 == 0
  return {
    Flight.step("HANDS_AND_FEET", 32, 32, { frames = 9, from = { "target", at[1] * 0.6, at[2] * 0.6 },
      to = { "target", at[1], at[2] }, cell = i % 3, spin = 0.1, sub = 9 }),
    Pieces.piece(heart and "MAGENTA_HEART" or "YELLOW_STAR", { x = at[1], y = at[2], toX = far[1], toY = far[2],
      w = heart and 16 or 32, h = heart and 16 or 32, frames = 22, fade = 7, scale = heart and 1 or 0.6 }),
    kit.sound(i % 2 == 0 and "SE_M_COMET_PUNCH" or "SE_M_DOUBLE_SLAP"), kit.delay(9) }
end

-- The user runs in and both vanish in a cloud of blows, hearts and stars;
-- the last blow clears it.
function Anims.playRough(kit)
  local blows = {}
  for i = 1, 6 do blows[i] = scuffleBlow(kit, i) end
  return kit.script({ kit.sound("SE_M_CHARM", "user"), Pieces.dash(kit, {
    { op = "invisible", battler = "attacker" },
    Flight.step("IMPACT", 32, 32, { frames = SCUFFLE, from = { "target", -4, 2 }, draw = Clouds.brawl(CLOUD),
      sub = 6 }),
    kit.shake("target", 3, 28), blows, { op = "visible", battler = "attacker" },
    kit.sound("SE_M_MEGA_KICK2"), Pieces.star({ x = 0, y = 0, frames = 2, hold = 5, fade = 6, layers = ROSE_STAR }),
    kit.shake("target", 7, 14), kit.flash(kit.rgb(31, 12, 22), { speed = 1, strength = 12 })[1], kit.delay(16),
  }) }, { colors = { HANDS_AND_FEET = kit.rgb(31, 14, 24), YELLOW_STAR = kit.rgb(31, 26, 8) } })
end

-- The user burns with a pink aura, rams in the dark, and stars burst out
-- of the foe.
function Anims.spiritBreak(kit)
  local magenta, night = kit.rgb(30, 6, 22), kit.rgb(8, 0, 10)
  local splat, ring = kit.part("IRON_TAIL", "BasicHitSplat"), kit.part("SOFTBOILED", "ThinRingExpanding")
  local flame, slide = kit.part("ENDURE", "EndureEnergy"), kit.part("BODY_SLAM", "SlideMonToOriginalPos")
  local aura, stars = {}, {}
  for i, x in ipairs({ -22, 14, -6, 24, -16, 6 }) do aura[i] = { flame({ 0, x, 26, 2 }), kit.delay(4) } end
  for i, to in ipairs({ { -52, -30 }, { 52, -30 }, { -58, 14 }, { 58, 14 }, { 0, -56 } }) do
    stars[i] = plain("YELLOW_STAR", "RockFragment", { 0, 0, to[1], to[2], 24, 0 }, { on = "target" })
  end
  return kit.script({
    fade(kit, night, 0, 10), kit.sound("SE_M_DRAGON_RAGE", "user"), aura,
    kit.task("WindUpLunge", { 0, -24, 8, 23, 10, 40, 10 }, 5), kit.sound("SE_M_TAKE_DOWN", "user"), kit.delay(34),
    splat({ 0, 0, 1, 0 }), kit.sound("SE_M_MEGA_KICK2", "target"),
    kit.flash(kit.rgb(31, 18, 28), { on = "target", speed = 2, strength = 14 })[1],
    kit.task("ShakeMon2", { 1, 5, 0, 14, 1 }), ring({ 0, 0, 1, 1 }), stars,
    kit.delay(14), kit.sound("SE_M_SWIFT", "target"), kit.wait(),
    slide({ 0, 0, 5 }), kit.wait(), fade(kit, night, 10, 0),
  }, { colors = { IMPACT = magenta, YELLOW_STAR = kit.rgb(31, 12, 24), THIN_RING = kit.rgb(31, 16, 26),
    FOCUS_ENERGY = magenta }, behind = "target" })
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

-- A kiss blown to the foe; its strength comes back as Absorb's lights do.
function Anims.drainingKiss(kit)
  local heart, star = kit.part("SWEET_KISS", "RedHeartBurst"), kit.part("GIGA_DRAIN", "HealingBlueStar")
  local splat, light = kit.part("IRON_TAIL", "BasicHitSplat"), kit.part("ABSORB", "AbsorptionOrb")
  local night = kit.rgb(8, 2, 7)
  local steps = {
    moved("TranslateAnimSpriteToTargetMonLocation", heart({ 20, -8, 0, 0, 26, 0 }, { on = "user" })),
    kit.sound("SE_M_CHARM", "user"), kit.wait(),
    splat({ 0, 0, 1, 1 }), burst(heart, "RED_HEART"), kit.sound("SE_M_ATTRACT2", "target"),
    kit.task("ShakeMon", { 1, 0, 3, 6, 1 }), kit.delay(24), fade(kit, night, 0, 10),
  }
  local from = { { 0, 5, 8, 26 }, { 10, -5, -8, 26 }, { -10, 10, 16, 33 }, { 0, -5, -18, 33 }, { 10, 5, 28, 40 } }
  for round = 1, 2 do
    for i, args in ipairs(from) do
      steps[#steps + 1] = { light(args), i % 2 == round % 2 and kit.sound("SE_M_ABSORB_2", "target") or {},
        kit.delay(4) }
    end
  end
  steps[#steps + 1] = { kit.delay(20), kit.sound("SE_M_MILK_DRINK", "user"), star({ -12, 8, 0, 0 }, { on = "user" }),
    kit.delay(6), star({ 12, -8, 0, 0 }, { on = "user" }), kit.delay(6), star({ 0, 0, 0, 0 }, { on = "user" }),
    kit.wait(), fade(kit, night, 10, 0) }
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

-- The moon comes out; the user gathers its light into a ball beside it.
local function moonlight(kit, held)
  local moon, inward = kit.part("MOONLIGHT", "Moon"), kit.part("SOLARBEAM", "PowerAbsorptionOrb")
  local light = {}
  for i, at in ipairs({ { 44, -40 }, { 20, -48 }, { 50, -16 }, { -30, -44 }, { 36, -48 }, { -44, -20 }, { 8, -50 } }) do
    light[i] = { inward({ at[1], at[2], 16 }), i % 2 == 1 and kit.sound("SE_M_ABSORB", "user") or {}, kit.delay(5) }
  end
  return {
    kit.sound("SE_M_MOONLIGHT", "user"),
    moved("RaiseSprite", moon({ 56, -28, -14, 20, 0 }, { sub = 76 })), kit.delay(18),
    moved("RaiseSprite", moon({ 56, -42, 0, 110, 0 }, { sub = 76 })), light, kit.delay(6),
    kit.sound("SE_M_CHARGE", "user"), held({ 24, -6, 0, 26, 0 }, { tag = "SPHERE_TO_CUBE", on = "user" }),
  }
end

-- Moonlight thrown at the foe as a pink ball, sparkling behind it.
function Anims.moonblast(kit)
  local night, rose = kit.rgb(3, 1, 10), kit.rgb(31, 17, 26)
  local spark, boom = kit.part("SWEET_KISS", "RedHeartBurst"), kit.part("SELFDESTRUCT", "Explosion")
  local held, glint = kit.part("ANCIENTPOWER", "AncientPowerRock"), kit.part("DISABLE", "SpinningSparkle")
  local ring, trail = kit.part("SOFTBOILED", "ThinRingExpanding"), {}
  for i = 1, 6 do trail[i] = { thrown("SPARKLE_6", i % 2 * 16 - 14, 18, { size = 16, sub = 3 }), kit.delay(2) } end
  return kit.script({
    fade(kit, night, 0, 12), moonlight(kit, held), glint({ 24, -8 }), kit.delay(24),
    thrown("SPHERE_TO_CUBE", -6, 18, {}), kit.sound("SE_M_HYPER_BEAM2", "user"), kit.delay(2), trail, kit.delay(4),
    kit.flash(rose, { on = "all", speed = 1, strength = 12 })[1], kit.sound("SE_M_SELF_DESTRUCT", "target"),
    kit.task("ShakeMon2", { 1, 5, 0, 20, 1 }), burst(spark, "SPARKLE_6"), ring({ 0, 0, 1, 1 }, { on = "target" }),
    boom({ 0, 0, 1, 0 }, { on = "target" }), kit.delay(5), boom({ 18, -14, 1, 0 }, { on = "target" }), kit.delay(5),
    boom({ -18, 12, 1, 0 }, { on = "target" }),
  }, { colors = { MOON = kit.rgb(30, 28, 20), EXPLOSION = rose, SPARKLE_6 = kit.rgb(31, 22, 28), ORBS = rose,
    SPHERE_TO_CUBE = kit.rgb(31, 12, 24), THIN_RING = rose, SPARKLE_4 = rose } })
end

return Anims
