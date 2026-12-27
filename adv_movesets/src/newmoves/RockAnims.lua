-- The animations of the new Rock moves (docs/dev/new-moves.md, AnimKit.lua).
local Ink = require((...):gsub("RockAnims$", "Ink"))
local Pieces = require((...):gsub("RockAnims$", "Pieces"))
local StoneSpikes = require((...):gsub("RockAnims$", "StoneSpikes"))
local GemLight = require((...):gsub("RockAnims$", "GemLight"))
local Anims = {}

local STAR = {
  { points = 11, outer = 38, inner = 16, short = 0.62, color = { 8, 4, 2 } },
  { points = 11, outer = 32, inner = 14, short = 0.62, color = { 29, 18, 7 } },
  { points = 9, outer = 20, inner = 9, short = 0.7, angle = 13, color = { 31, 30, 24 } },
}

-- Sharp blades of stone thrust out of the ground round the foe, one after
-- another, and the greatest comes up through it.
function Anims.stoneEdge(kit)
  local thrusts = {}
  for i = 1, StoneSpikes.COUNT - 1 do
    thrusts[i] = { i % 2 == 1 and kit.sound("SE_M_ROCK_THROW") or {}, kit.shake("target", 2, 3),
      Ink.rest(kit, StoneSpikes.GAP) }
  end
  return kit.script({
    kit.task("ShakeBattleTerrain", { 2, 0, 22, 1 }), kit.sound("SE_M_EARTHQUAKE", "both"), kit.delay(12),
    StoneSpikes.steps(), thrusts, kit.sound("SE_M_MEGA_KICK2"),
    Pieces.star({ x = 0, y = -4, frames = 2, hold = 4, fade = 6, layers = STAR }),
    kit.task("ShakeMonInPlace", { 1, 0, 6, 16, 1 }), kit.task("ShakeBattleTerrain", { 4, 0, 6, 1 }),
    kit.flash(kit.rgb(31, 26, 18), { speed = 1, strength = 12 })[1],
    Ink.rest(kit, StoneSpikes.STAY + 4), kit.sound("SE_M_BRICK_BREAK"),
  })
end

local WHITE_STAR = {
  { points = 12, outer = 36, inner = 14, short = 0.6, color = { 17, 12, 31 } },
  { points = 12, outer = 30, inner = 12, short = 0.6, color = { 31, 24, 29 } },
  { points = 8, outer = 20, inner = 8, short = 0.7, angle = 15, color = { 31, 31, 31 } },
}

-- A ruby, an emerald and a sapphire rise over the user, shine, and shoot
-- three rays of light that meet in the target.
function Anims.powerGem(kit)
  local dusk = kit.rgb(3, 2, 6)
  local function shade(from, to) return kit.task("BlendBattleAnimPal", { 1, 0, from, to, dusk }, 10) end
  return kit.script({
    shade(0, 10), kit.sound("SE_M_TELEPORT", "user"), GemLight.step(), Ink.rest(kit, 14),
    kit.sound("SE_M_DETECT", "user"), Ink.rest(kit, GemLight.SHOOT - 14),
    kit.sound("SE_M_HYPER_BEAM", "both"), Ink.rest(kit, 5), kit.shake("target", 3, 22),
    kit.flash(kit.rgb(31, 24, 29), { speed = 2, times = 2 })[1], Ink.rest(kit, GemLight.RAY - 11),
    kit.sound("SE_M_ICY_WIND"), Pieces.star({ x = 0, y = 0, frames = 3, hold = 4, fade = 7, layers = WHITE_STAR }),
    kit.shake("target", 5, 8), kit.wait(), shade(10, 0),
  })
end

return Anims
