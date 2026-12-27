-- The animations of the new Steel moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: one of a native move's, with its arguments.
local Ink = require((...):gsub("SteelAnims$", "Ink"))
local Pieces = require((...):gsub("SteelAnims$", "Pieces"))
local GyroRings = require((...):gsub("SteelAnims$", "GyroRings"))
local Anims = {}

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

local function fade(kit, color, from, to)
  return { kit.task("BlendBattleAnimPal", { 1, 1, from, to, color }, 10), kit.wait() }
end

-- The user darts about, leaving its image behind, and three steel fists
-- land one on another.
function Anims.bulletPunch(kit)
  local steel = kit.rgb(15, 18, 24)
  local fist, splat = kit.part("MACH_PUNCH", "FistFoot"), kit.part("IRON_TAIL", "BasicHitSplat")
  local ring = kit.part("SOFTBOILED", "ThinRingExpanding")
  local function punch(x, y, last)
    return {
      fist({ x, y, last and 14 or 5, 1, 0 }), kit.delay(1), splat({ x, y, 1, last and 0 or 2 }),
      kit.sound(last and "SE_M_MEGA_KICK2" or "SE_M_COMET_PUNCH", "target"),
      kit.task("ShakeMon", { 1, last and 6 or 3, 0, last and 9 or 2, 1 }), kit.delay(4),
    }
  end
  return kit.script({
    kit.sound("SE_M_DETECT", "user"), kit.flash(kit.rgb(24, 26, 31), { on = "user", speed = 0, strength = 12 })[1],
    kit.task("TranslateMonElliptical", { 0, 28, 5, 3, 5 }), kit.task("TraceMonBlended", { 0, 3, 6, 12 }),
    kit.sound("SE_M_RAZOR_WIND2", "user"), kit.delay(12), kit.sound("SE_M_RAZOR_WIND2", "user"), kit.delay(14),
    punch(-14, -10), punch(14, 6), punch(0, -2, true), ring({ 0, 0, 1, 1 }, { on = "target" }),
    kit.flash(kit.rgb(31, 31, 31), { on = "target", speed = 1, strength = 12 })[1],
  }, { colors = { HANDS_AND_FEET = steel, IMPACT = kit.rgb(31, 26, 8), THIN_RING = kit.rgb(24, 27, 31) },
    behind = "target" })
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
    kit.task("MetallicShine", { 1, 0, 0 }, 5), kit.sound("SE_M_HARDEN", "user"), kit.delay(44),
    glint({ 20, -18 }), kit.sound("SE_M_DETECT", "user"), kit.delay(10),
    slide({ 0, -18, 0, 0, 10 }), kit.delay(14), slide({ 0, 34, 0, 0, 3 }), kit.delay(3),
    splat({ 0, 0, 1, 0 }), ring({ 0, 0, 1, 1 }), sparks, kit.sound("SE_M_MEGA_KICK2", "target"),
    kit.task("ShakeMon2", { 1, 6, 0, 12, 1 }),
    kit.task("ShakeBattleTerrain", { 2, 0, 6, 1 }), kit.delay(14),
    kit.sound("SE_M_VICEGRIP", "target"), back({ 0, 0, 6 }), kit.wait(),
    kit.task("SetGrayscaleOrOriginalPal", { 0, 1 }, 5),
  }, { colors = { IMPACT = kit.rgb(18, 21, 27), THIN_RING = kit.rgb(22, 25, 31),
    SPARKLE_4 = kit.rgb(16, 19, 26) }, behind = "target" })
end

-- The body shines like a mirror inside an aura of light; the light leaves
-- it as a ball and bursts into glints.
function Anims.mirrorShot(kit)
  local ring = kit.part("SOFTBOILED", "ThinRingExpanding")
  local flame, glint = kit.part("ENDURE", "EndureEnergy"), kit.part("DISABLE", "SpinningSparkle")
  local held, star = kit.part("ANCIENTPOWER", "AncientPowerRock"), kit.part("GIGA_DRAIN", "HealingBlueStar")
  local aura, glints = {}, {}
  for i, x in ipairs({ -22, 14, -6, 24, -16, 6, 20, -12 }) do aura[i] = { flame({ 0, x, 26, 2 }), kit.delay(4) } end
  for i, at in ipairs({ { -16, -14 }, { 14, 8 }, { 12, -18 }, { -12, 12 }, { 0, -2 } }) do
    glints[i] = { star({ at[1], at[2], 1, 0 }, { on = "target" }), kit.delay(3) }
  end
  return kit.script({
    kit.task("MetallicShine", { 1, 0, 0 }, 5), kit.sound("SE_M_REFLECT", "user"), ring({ 0, 0, 0, 0 }), aura,
    kit.delay(10), held({ 24, -4, 0, 22, 0 }, { tag = "SPHERE_TO_CUBE", on = "user" }), glint({ 24, -8 }),
    kit.sound("SE_M_DETECT", "user"), kit.delay(20),
    thrown("SPHERE_TO_CUBE", -4, 16, {}), kit.sound("SE_M_SWIFT", "user"), kit.delay(15),
    kit.flash(kit.rgb(31, 31, 31), { on = "target", speed = 1, times = 2, strength = 16 })[1],
    ring({ 0, 0, 1, 1 }, { on = "target" }), kit.sound("SE_M_MORNING_SUN", "target"),
    kit.task("ShakeMon", { 1, 3, 0, 8, 1 }), glints, kit.wait(), kit.task("SetGrayscaleOrOriginalPal", { 0, 1 }, 5),
  }, { colors = { FOCUS_ENERGY = kit.rgb(20, 26, 31), THIN_RING = kit.rgb(22, 27, 31), BLUE_STAR = kit.rgb(18, 25, 31),
    SPHERE_TO_CUBE = kit.rgb(16, 25, 31), SPARKLE_4 = kit.rgb(20, 26, 31) } })
end

-- A silver ball in its own glow, always of one size: held, then fired with
-- rings and sparks behind it.
local function silverBall(kit)
  local held = kit.part("ANCIENTPOWER", "AncientPowerRock")
  local ring, glint = kit.part("SOFTBOILED", "ThinRingExpanding"), kit.part("DISABLE", "SpinningSparkle")
  local trail = {}
  local function glow(callback, args)
    return plain("ROUND_WHITE_HALO", callback, args, { size = 64, sub = 1 })
  end
  for i = 1, 8 do
    local y = (i % 3 - 1) * 14
    trail[i] = { thrown("SPARKLE_6", y - 4, 20, { size = 16, to = y, sub = 3 }), kit.delay(2) }
  end
  return {
    held({ 24, -4, 0, 32, 0 }, { tag = "SPHERE_TO_CUBE", on = "user" }), glow("RaiseSprite", { 24, -4, 0, 32, 0 }),
    kit.sound("SE_M_CHARGE", "user"), kit.task("ShakeMon", { 0, 2, 0, 12, 1 }),
    glint({ 10, -22 }), kit.delay(8), glint({ 38, 8 }), kit.delay(8), glint({ 36, -20 }), kit.delay(10),
    ring({ 24, -4, 0, 0 }, { on = "user" }),
    thrown("SPHERE_TO_CUBE", -4, 20, {}),
    glow("TranslateAnimSpriteToTargetMonLocation", { 24, -4, 0, 0, 20, 0 }),
    kit.sound("SE_M_HYPER_BEAM", "user"), kit.delay(2), trail, kit.delay(2),
  }
end

-- Light drawn in, then the silver ball of it.
function Anims.flashCannon(kit)
  local silver, dark = kit.rgb(20, 23, 29), kit.rgb(2, 3, 6)
  local inward, boom = kit.part("SOLARBEAM", "PowerAbsorptionOrb"), kit.part("SELFDESTRUCT", "Explosion")
  local ring, gather = kit.part("SOFTBOILED", "ThinRingExpanding"), {}
  local from = { { 40, 40 }, { -40, -40 }, { 0, 40 }, { 0, -40 }, { 40, -20 }, { -40, 20 }, { -20, -40 }, { 20, 40 } }
  for i, at in ipairs(from) do
    gather[i] = { inward({ at[1], at[2], 16 }, { on = "user" }),
      i % 2 == 1 and kit.sound("SE_M_ABSORB", "user") or {}, kit.delay(4) }
  end
  return kit.script({
    fade(kit, dark, 0, 10), gather, kit.delay(6), silverBall(kit),
    kit.flash(kit.rgb(31, 31, 31), { on = "all", speed = 1, strength = 15 })[1], kit.sound("SE_M_EXPLOSION", "target"),
    kit.task("ShakeMon2", { 1, 5, 0, 16, 1 }), ring({ 0, 0, 1, 1 }, { on = "target" }),
    boom({ 0, 0, 1, 0 }, { on = "target" }), kit.delay(5), boom({ 16, -16, 1, 0 }, { on = "target" }), kit.delay(3),
    boom({ -16, 14, 1, 0 }, { on = "target" }), ring({ 0, 0, 1, 1 }, { on = "target" }),
  }, { colors = { ORBS = silver, SPHERE_TO_CUBE = silver, EXPLOSION = silver, SPARKLE_6 = kit.rgb(26, 28, 31),
    THIN_RING = silver, SPARKLE_4 = kit.rgb(28, 30, 31) } })
end

local STEEL_STAR = {
  { points = 11, outer = 37, inner = 15, short = 0.62, color = { 5, 6, 10 } },
  { points = 11, outer = 31, inner = 13, short = 0.62, color = { 19, 22, 28 } },
  { points = 9, outer = 19, inner = 8, short = 0.7, angle = 13, color = { 31, 31, 31 } },
}

-- The user spins faster and faster inside hoops of steel and rolls into the
-- foe with them.
function Anims.gyroBall(kit)
  local SPIN, HIT, BACK = 34, 14, 11
  local whirs = {}
  for i = 1, 2 do whirs[i] = { kit.sound("SE_M_TWISTER", "user"), Ink.rest(kit, SPIN / 2) } end
  return kit.script({
    kit.task("SetGrayscaleOrOriginalPal", { 0, 0 }, 5), GyroRings.steps(SPIN + 9 + HIT + BACK),
    kit.shake("user", 1, 16), whirs,
    kit.task("SlideMonToOffset", { 0, 78, -30, 1, 9 }), kit.sound("SE_M_RAZOR_WIND2", "both"), Ink.rest(kit, 9),
    kit.sound("SE_M_MEGA_KICK2"), kit.sound("SE_M_TAKE_DOWN"),
    Pieces.star({ x = 0, y = 0, frames = 2, hold = 5, fade = 6, layers = STEEL_STAR }),
    kit.flash(kit.rgb(31, 31, 31), { speed = 1, strength = 12 })[1], kit.shake("target", 6, HIT), Ink.rest(kit, HIT),
    kit.task("SlideMonToOriginalPos", { 0, 0, BACK }), kit.wait(),
    kit.task("SetGrayscaleOrOriginalPal", { 0, 1 }, 5),
  })
end

return Anims
