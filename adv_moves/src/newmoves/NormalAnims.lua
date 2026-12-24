-- The animations of the new Normal moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: one of a native move's, with its arguments.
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
    blasts[i] = { boom({ at[1], at[2], 1, 0 }, { on = "target" }),
      i % 2 == 1 and kit.sound("SE_M_SELF_DESTRUCT", "target") or {}, kit.delay(5) }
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

-- The user shakes inside its shell until it bursts, and what is left
-- burns with energy.
function Anims.shellSmash(kit)
  local shard, splat = kit.part("BRICK_BREAK", "BrickBreakWallShard"), kit.part("IRON_TAIL", "BasicHitSplat")
  local flame, ring = kit.part("ENDURE", "EndureEnergy"), kit.part("SOFTBOILED", "ThinRingExpanding")
  local pieces, aura = {}, {}
  for i, at in ipairs({ { -8, -12 }, { 8, 0 }, { 0, 10 } }) do
    for corner = 0, 3 do pieces[#pieces + 1] = shard({ 0, corner, at[1], at[2] }) end
    pieces[#pieces + 1] = kit.delay(i * 2)
  end
  for i, x in ipairs({ -22, 14, -6, 24, -16, 6 }) do
    aura[i] = { flame({ 0, x, 26, 2 }, { on = "user" }), kit.delay(4) }
  end
  local function crack(size, sound)
    return { kit.task("ShakeMon", { 0, size, 0, 5, 1 }), splat({ size * 4 - 14, 10 - size * 6, 0, 2 }, { on = "user" }),
      kit.sound(sound, "user"), kit.delay(14) }
  end
  return kit.script({
    crack(1, "SE_M_VICEGRIP"), crack(2, "SE_M_VICEGRIP"), crack(3, "SE_M_VICEGRIP"),
    kit.flash(kit.rgb(31, 31, 31), { on = "user", speed = 1, strength = 16 })[1],
    kit.sound("SE_M_BRICK_BREAK", "user"), pieces, ring({ 0, 0, 0, 1 }, { on = "user" }), kit.delay(20),
    kit.sound("SE_M_DRAGON_RAGE", "user"), aura,
    kit.flash(kit.rgb(31, 8, 2), { on = "user", speed = 2, times = 2, strength = 10 })[1],
  }, { colors = { TORN_METAL = kit.rgb(26, 19, 11), IMPACT = kit.rgb(31, 28, 20), THIN_RING = kit.rgb(31, 24, 14) } })
end

return Anims
