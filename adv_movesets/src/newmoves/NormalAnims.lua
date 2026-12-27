-- The animations of the new Normal moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: one of a native move's, with its arguments.
local Ink = require((...):gsub("NormalAnims$", "Ink"))
local Shell = require((...):gsub("NormalAnims$", "Shell"))
local Anims = {}

local function fade(kit, color, from, to)
  return { kit.task("BlendBattleAnimPal", { 1, 1, from, to, color }, 10), kit.wait() }
end

-- The user swells up inside a ball of violet light, flies off with it and
-- crashes: the ground shakes.
function Anims.gigaImpact(kit)
  local violet, dark = kit.rgb(20, 8, 31), kit.rgb(4, 0, 8)
  local orb, boom = kit.part("VOLT_TACKLE", "VoltTackleOrbSlide"), kit.part("SELFDESTRUCT", "Explosion")
  local splat, ring = kit.part("IRON_TAIL", "BasicHitSplat"), kit.part("SOFTBOILED", "ThinRingExpanding")
  local blasts = {}
  for i, at in ipairs({ { 0, 0 }, { 22, -18 }, { -22, 14 }, { 20, 18 }, { -20, -20 }, { 0, -4 } }) do
    blasts[i] = { boom({ at[1], at[2], 1, 0 }, { on = "target" }), kit.delay(5) }
  end
  return kit.script({
    fade(kit, dark, 0, 11), orb(), kit.sound("SE_M_CHARGE", "user"), kit.delay(38),
    kit.sound("SE_M_SKY_UPPERCUT", "user"), kit.wait(), kit.delay(4),
    kit.flash(kit.rgb(31, 31, 31), { on = "all", speed = 0, strength = 16 })[1],
    splat({ 0, 0, 1, 0 }), ring({ 0, 0, 1, 1 }), kit.sound("SE_M_EXPLOSION", "target"),
    kit.task("ShakeMon2", { 1, 9, 0, 16, 1 }), kit.task("ShakeBattleTerrain", { 5, 0, 12, 1 }),
    blasts, kit.task("VoltTackleAttackerReappear", {}, 5),
  }, { colors = { CIRCLE_OF_LIGHT = violet, EXPLOSION = violet, IMPACT = violet, THIN_RING = kit.rgb(26, 18, 31) },
    behind = "user" })
end

-- A shell closes over the user, which strikes it from inside until it flies
-- apart, and what was in it burns with energy.
function Anims.shellSmash(kit)
  local flame, aura, blows, at = kit.part("ENDURE", "EndureEnergy"), {}, {}, 0
  for i, x in ipairs({ -22, 14, -6, 24, -16, 6 }) do
    aura[i] = { flame({ 0, x, 26, 2 }, { on = "user" }), kit.delay(4) }
  end
  for i, frame in ipairs(Shell.CRACKS) do
    blows[i] = { Ink.rest(kit, frame - at), kit.sound("SE_M_VICEGRIP", "user"),
      kit.task("ShakeBattleTerrain", { i, 0, 3, 1 }) }
    at = frame
  end
  return kit.script({
    kit.sound("SE_M_HARDEN", "user"), Shell.step(), blows, Ink.rest(kit, Shell.BURST - at),
    kit.sound("SE_M_BRICK_BREAK", "user"), kit.sound("SE_M_TAKE_DOWN", "user"),
    kit.flash(kit.rgb(31, 31, 31), { on = "all", speed = 0, strength = 12 })[1],
    kit.task("ShakeBattleTerrain", { 4, 0, 6, 1 }), kit.delay(18),
    kit.sound("SE_M_DRAGON_RAGE", "user"), aura,
    kit.flash(kit.rgb(31, 8, 2), { on = "user", speed = 2, times = 2, strength = 10 })[1],
  })
end

return Anims
