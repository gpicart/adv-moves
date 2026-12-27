-- The animations of the new Rock moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: one of a native move's, with its arguments.
local Ink = require((...):gsub("RockAnims$", "Ink"))
local Pieces = require((...):gsub("RockAnims$", "Pieces"))
local StoneSpikes = require((...):gsub("RockAnims$", "StoneSpikes"))
local Anims = {}

-- A sheet's first frame as it is, 32x32 if no size: no scaling, no frames.
local function plain(sheet, callback, args, opts)
  local size = opts.size or 32
  return { op = "createsprite", template = "gAdvPlainSpriteTemplate", callback = callback, tag = sheet,
    w = size, h = size, animBattler = opts.on == "target" and "target" or "attacker", subpriority = opts.sub or 2,
    args = args }
end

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

-- A ruby, an emerald and a sapphire: sheet, frame, size, place, and the
-- sheet of its ray: shaded balls.
local GEMS = {
  { sheet = "ICE_CHUNK", frame = 0, scale = 0.6, x = -15, y = -10, ray = "RED_ORB" },
  { sheet = "ICICLE_SPEAR", frame = 0, scale = 0.8, x = 0, y = -22, ray = "SEED" },
  { sheet = "SPHERE_TO_CUBE", frame = 4, scale = 0.6, x = 15, y = -10, ray = "POISON_BUBBLE" },
}

-- Movements of our own for the engine's animation player: two of its own,
-- drawn at the step's `scale`.
function Anims.installGems(callbacks)
  local function scaled(name)
    return function(sprite)
      callbacks[name](sprite)
      local scale = sprite._op.scale
      sprite.scaleX, sprite.scaleY = scale, scale
      if sprite._g1 then -- these sprites are drawn with a GBA matrix instead
        sprite.affineMode, sprite._matX, sprite._matY = 1, 256 / scale, 256 / scale
      end
    end
  end
  callbacks.AdvRaiseScaled = scaled("RaiseSprite")
  callbacks.AdvFlyScaled = scaled("TranslateAnimSpriteToTargetMonLocation")
end

-- One of the gems over the user, rising `dy` in `frames` frames.
local function gemStone(kit, gem, y, dy, frames)
  local op = kit.part("ANCIENTPOWER", "AncientPowerRock")({ gem.x, y, dy, frames, gem.frame },
    { on = "user", tag = gem.sheet })
  op.callback, op.scale = "AdvRaiseScaled", gem.scale
  return op
end

-- The three rays at once: balls of each colour by turns, crossing on their
-- way to the target, glints among them.
local function gemRays(kit)
  local function fly(sheet, gem, to, sub)
    local op = plain(sheet, "AdvFlyScaled", { gem.x, gem.y, 0, to, 11, 0 }, { size = 16, sub = sub })
    op.scale = 0.75
    return op
  end
  local rays = {}
  for n = 1, 24 do
    local gem = GEMS[n % 3 + 1]
    rays[n] = { fly(gem.ray, gem, n * 7 % 5 * 7 - 14, 3), kit.delay(1),
      n % 3 == 0 and fly("SPARKLE_6", gem, n % 2 * 24 - 12, 2) or {},
      n % 6 == 1 and { kit.sound("SE_M_PSYBEAM", "user"), kit.task("ShakeMon", { 1, 3, 0, 4, 1 }) } or {} }
  end
  return rays
end

-- Three gems rise together over the user, shine, and fire as one.
function Anims.powerGem(kit)
  local glint, ring = kit.part("DISABLE", "SpinningSparkle"), kit.part("SOFTBOILED", "ThinRingExpanding")
  local star = kit.part("GIGA_DRAIN", "HealingBlueStar")
  local rise, hold, shine = {}, {}, {}
  for i, gem in ipairs(GEMS) do
    rise[i] = gemStone(kit, gem, 26, gem.y - 26, 12)
    hold[i] = gemStone(kit, gem, gem.y, 0, 72)
    shine[i] = { glint({ gem.x, gem.y - 6 }), kit.delay(2) }
  end
  local dusk = kit.rgb(3, 2, 6)
  return kit.script({
    kit.task("BlendBattleAnimPal", { 1, 0, 0, 10, dusk }, 10), kit.sound("SE_M_TELEPORT", "user"),
    rise, kit.delay(10), hold, kit.sound("SE_M_DETECT", "user"), shine,
    ring({ 0, -14, 0, 0 }, { on = "user" }), kit.delay(6), gemRays(kit),
    star({ -10, -8, 1, 0 }, { on = "target" }), star({ 10, 8, 1, 0 }, { on = "target" }), kit.delay(8),
    kit.flash(kit.rgb(31, 31, 31), { on = "all", speed = 0, strength = 14 })[1],
    ring({ 0, 0, 1, 1 }, { on = "target" }), kit.sound("SE_M_ICY_WIND", "target"),
    kit.task("ShakeMon2", { 1, 4, 0, 10, 1 }),
  }, { colors = { ICE_CHUNK = kit.rgb(29, 3, 8), ICICLE_SPEAR = kit.rgb(3, 24, 9), SPHERE_TO_CUBE = kit.rgb(1, 6, 25),
    RED_ORB = kit.rgb(24, 0, 2), SEED = kit.rgb(3, 24, 9), POISON_BUBBLE = kit.rgb(4, 10, 28),
    THIN_RING = kit.rgb(31, 28, 22), BLUE_STAR = kit.rgb(31, 26, 20), SPARKLE_4 = kit.rgb(31, 28, 22) } })
end

return Anims
