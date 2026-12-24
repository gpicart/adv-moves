-- Animations of the new Bug moves (docs/dev/new-moves.md, AnimKit.lua).
local Pieces = require((...):gsub("BugAnims$", "Pieces"))
local piece = Pieces.piece

local Anims = {}

local function green(kit) return kit.rgb(17, 27, 5) end

-- The steps with the field a dark green meanwhile.
local function dusk(kit, steps)
  local dark = kit.rgb(2, 6, 1)
  return { kit.task("BlendBattleAnimPal", { 1, 0, 0, 11, dark }, 10), steps, kit.wait(),
    kit.task("BlendBattleAnimPal", { 1, 0, 11, 0, dark }, 10) }
end

-- A small pair of mandibles that snaps shut at a point of the target.
local function nip(kit, x, y)
  local jaw = { x = x, w = 32, h = 16, scale = 0.55, frames = 5, hold = 3 }
  local function half(from, to, upsideDown)
    local spec = { y = y + from, toY = y + to, upsideDown = upsideDown }
    for k, v in pairs(jaw) do spec[k] = v end
    return piece("RAZOR_LEAF", spec)
  end
  return { half(-10, -3), half(10, 3, true), kit.delay(3), kit.sound("SE_M_BITE"),
    piece("IMPACT", { x = x, y = y, scale = 0.25, toScale = 0.5, frames = 4, hold = 2, sub = 38 }) }
end

-- A swarm of tiny bites all over the target.
function Anims.bugBite(kit)
  local nips = {}
  local spots = { { -18, -14 }, { 14, 2 }, { -4, 14 }, { 20, -16 }, { -20, 6 }, { 2, -8 }, { 18, 16 }, { -10, -2 },
    { 8, -20 }, { -16, 18 }, { 22, 0 }, { -24, -4 }, { 6, 8 }, { -6, -18 } }
  for i, at in ipairs(spots) do
    nips[i] = nip(kit, at[1], at[2])
  end
  return kit.script({ kit.lunge(4, 3), kit.delay(4), kit.shake("target", 2, 42), nips,
    kit.flash(green(kit), { speed = 2 })[1] }, { colors = { RAZOR_LEAF = green(kit), IMPACT = green(kit) } })
end

-- Two long green blades, one after the other, leave a great X.
function Anims.xScissor(kit)
  local blade = kit.rgb(8, 26, 4)
  local function slash(side)
    return { kit.sound("SE_M_RAZOR_WIND"), kit.shake("target", 3, 5),
      piece("TEAL_ALERT", { x = 34 * side, y = -34, toX = 0, toY = 0, frames = 6, hold = side == 1 and 26 or 20,
        scale = 0.8, toScale = 2.6, flip = side < 0, fade = 8 }) }
  end
  return kit.script(dusk(kit, {
    kit.sound("SE_M_SWORDS_DANCE", "user"), kit.task("BlendMonInAndOut", { 0, green(kit), 12, 1, 1 }, 5), kit.wait(),
    kit.lunge(4, 5), kit.delay(4), slash(1), kit.delay(6), slash(-1), kit.delay(6),
    piece("CROSS_IMPACT", { scale = 1, toScale = 2.4, frames = 5, hold = 10, fade = 6, sub = 41 }),
    kit.sound("SE_M_VITAL_THROW2"), kit.flash(green(kit), { speed = 2 })[1], kit.shake("target", 6, 12),
  }), { colors = { TEAL_ALERT = blade, CROSS_IMPACT = blade } })
end

-- The user cries out, lines of noise at its mouth, and sound rings cross
-- the dusk.
function Anims.bugBuzz(kit)
  local ring, noise = kit.part("SUPERSONIC", "SupersonicRing"), kit.part("ROAR", "RoarNoiseLine")
  local lines, waves = {}, {}
  for i, at in ipairs({ { -8, 0 }, { 0, 2 }, { 8, 1 } }) do lines[i] = noise({ 24, at[1], at[2] }) end
  for i = 1, 8 do
    waves[i] = { ring({ 16, 0, 0, i % 2 == 0 and 10 or -10, 24, 0 }),
      i % 2 == 1 and kit.sound("SE_M_SUPERSONIC", "both") or {}, i % 3 == 0 and lines or {}, kit.delay(5) }
  end
  return kit.script(dusk(kit, {
    kit.task("SoundTask_PlayDoubleCry", { 0, 255 }), kit.shake("user", 2, 50), lines, kit.delay(16), waves,
    kit.shake("target", 3, 20), kit.flash(green(kit), { speed = 3, times = 2 })[1],
  }), { colors = { GOLD_RING = green(kit), NOISE_LINE = green(kit) } })
end

-- The user runs in as a green streak, hits, and runs back.
function Anims.uTurn(kit)
  local splat = kit.part("TACKLE", "BasicHitSplat")
  return kit.script({
    kit.sound("SE_M_JUMP_KICK", "user"), kit.task("BlendBattleAnimPal", { 2, 0, 0, 10, green(kit) }, 10), kit.delay(6),
    Pieces.dash(kit, { splat({ 0, 0, 1, 0 }), kit.sound("SE_M_COMET_PUNCH"), kit.shake("target", 5, 10),
      kit.flash(green(kit), { speed = 2 })[1], kit.delay(6) }),
    kit.wait(), kit.task("BlendBattleAnimPal", { 2, 0, 10, 0, green(kit) }, 10),
  }, { colors = { IMPACT = green(kit) } })
end

-- The user struggles on its place, shaking green, and then throws itself
-- at the target.
function Anims.struggleBug(kit)
  local splat, waves = kit.part("TACKLE", "BasicHitSplat"), kit.part("STRUGGLE", "MovementWaves")
  local struggle = {}
  for i = 1, 3 do struggle[i] = { kit.sound("SE_M_BIND", "user"), kit.delay(10) } end
  return kit.script({
    kit.task("BlendMonInAndOut", { 0, green(kit), 9, 1, 2 }, 5), kit.task("ShakeMonInPlace", { 0, 4, 0, 12, 3 }),
    waves({ 0, 0, 2 }), waves({ 0, 1, 2 }), struggle, kit.wait(),
    Pieces.dash(kit, { splat({ -8, -6, 1, 1 }), kit.sound("SE_M_DOUBLE_SLAP"), kit.shake("target", 4, 12), kit.delay(5),
      splat({ 10, 8, 1, 1 }), kit.sound("SE_M_DOUBLE_SLAP"), kit.flash(green(kit), { speed = 2 })[1], kit.delay(5) }),
  }, { colors = { IMPACT = green(kit), MOVEMENT_WAVES = kit.rgb(7, 18, 3) } })
end

return Anims
