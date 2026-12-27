-- Animations of the new Bug moves (docs/dev/new-moves.md, AnimKit.lua).
local Pieces = require((...):gsub("BugAnims$", "Pieces"))
local BugRays = require((...):gsub("BugAnims$", "BugRays"))
local piece = Pieces.piece

local Anims = {}

local function green(kit) return kit.rgb(17, 27, 5) end

-- The steps with the field a dark green meanwhile.
local function dusk(kit, steps)
  local dark = kit.rgb(2, 6, 1)
  return { kit.task("BlendBattleAnimPal", { 1, 0, 0, 11, dark }, 10), steps, kit.wait(),
    kit.task("BlendBattleAnimPal", { 1, 0, 11, 0, dark }, 10) }
end

-- A bite's burst: green spikes, a golden star on them and a white glint.
local BURST = {
  { points = 9, outer = 20, inner = 9, short = 0.75, color = { 6, 17, 3 } },
  { points = 9, outer = 17, inner = 8, short = 0.75, color = { 14, 29, 7 } },
  { points = 7, outer = 12, inner = 5, short = 0.8, color = { 30, 22, 3 } },
  { points = 4, outer = 19, inner = 1.8, short = 0.7, angle = 12, color = { 31, 31, 29 } },
}

-- One tiny bite: its burst, crumbs and green bits flying off.
local function nip(kit, x, y, n)
  local crumbs = Pieces.burst(4, function(i, dx, dy)
    return piece("ROCKS", { x = x + dx * 4, y = y + dy * 4, toX = x + dx * 28, toY = y + dy * 22 + 10,
      show = { 3 + i % 2 }, scale = 0.5, frames = 16, fade = 4 })
  end, n * 37)
  local bits = Pieces.burst(3, function(_, dx, dy)
    return piece("GREEN_SPIKE", { x = x + dx * 6, y = y + dy * 6, toX = x + dx * 30, toY = y + dy * 26, w = 16, h = 16,
      angle = math.deg(math.atan2(dy, dx)), scale = 0.7, frames = 12, fade = 5 })
  end, n * 53)
  return { kit.sound("SE_M_BITE"), crumbs, bits,
    Pieces.star({ x = x, y = y, angle = n * 23, frames = 3, hold = 4, fade = 4, layers = BURST }), kit.delay(5) }
end

-- Many tiny bites all over the target.
function Anims.bugBite(kit)
  local nips = {}
  local spots = { { -18, -14 }, { 14, 4 }, { -6, 14 }, { 18, -16 }, { -22, 4 }, { 4, -6 }, { 16, 16 }, { -8, -18 } }
  for i, at in ipairs(spots) do
    nips[i] = nip(kit, at[1], at[2], i)
  end
  return kit.script({ kit.lunge(4, 3), kit.delay(4), kit.shake("target", 2, 36), nips },
    { colors = { GREEN_SPIKE = kit.rgb(16, 28, 4) } })
end

-- Two long green cuts, one after the other: a great X.
function Anims.xScissor(kit)
  local shades = { { 3, 14, 3 }, { 11, 27, 5 }, { 28, 31, 22 } }
  local function slash(side, hold)
    return { kit.sound("SE_M_RAZOR_WIND"), Pieces.cut({ x = 34 * side, y = -34, toX = -34 * side, toY = 32, frames = 5,
      hold = hold, fade = 8, wide = 5, colors = shades }) }
  end
  return kit.script({
    kit.lunge(4, 5), kit.delay(4), slash(1, 22), kit.shake("target", 3, 6), kit.delay(7), slash(-1, 15), kit.delay(4),
    kit.sound("SE_M_VITAL_THROW2"), kit.flash(green(kit), { speed = 2 })[1], kit.shake("target", 6, 12),
  })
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

-- The hit where the rays meet: green spikes round a yellow star.
local MEET = {
  { points = 13, outer = 30, inner = 13, short = 0.7, color = { 4, 20, 9 } },
  { points = 11, outer = 24, inner = 12, short = 0.75, angle = 9, color = { 16, 31, 15 } },
  { points = 9, outer = 19, inner = 9, short = 0.8, angle = 20, color = { 31, 29, 10 } },
  { points = 8, outer = 13, inner = 6, short = 0.8, color = { 31, 31, 28 } },
}

-- The user struggles, and thin rays of green light shoot out of it; they
-- hang in the dusk a moment, then close in on the target all together.
function Anims.struggleBug(kit)
  local ticks = {}
  for i = 1, 2 do ticks[i] = { kit.sound("SE_M_RAZOR_WIND2"), kit.delay(3) } end
  return kit.script(dusk(kit, {
    kit.delay(6), kit.task("ShakeMonInPlace", { 0, 3, 0, 10, 2 }), kit.sound("SE_M_SWIFT", "user"),
    BugRays.step(), kit.delay(20), kit.sound("SE_M_BUBBLE_BEAM2", "both"),
    kit.delay(BugRays.ARRIVE - 25), kit.shake("target", 2, 6), ticks,
    kit.sound("SE_M_SPIT_UP"), Pieces.star({ x = 0, y = 0, frames = 3, hold = 5, fade = 7, layers = MEET }),
    kit.shake("target", 5, 12), kit.flash(green(kit), { speed = 2 })[1],
  }))
end

return Anims
