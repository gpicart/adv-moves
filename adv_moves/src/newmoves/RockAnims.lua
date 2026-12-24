-- The animations of the new Rock moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: a native sprite's frames; `moved` gives it
-- another one's movement (the engine's callback) and that one's arguments.
local Anims = {}

local function moved(callback, op)
  op.callback = callback
  return op
end

-- Stone blades stab up out of the ground, closer each time, until the last
-- ones come up right under the foe.
function Anims.stoneEdge(kit)
  local blade, rock = kit.part("ICICLE_SPEAR", "IcicleSpear"), kit.part("ROCK_BLAST", "RockFragment")
  local splat = kit.part("IRON_TAIL", "BasicHitSplat")
  local function stab(x, y, hold, layer)
    return {
      moved("RockFragment", blade({ x, y + 26, 0, -26, 4, 0 }, { on = "target", sub = layer })), kit.delay(4),
      moved("RockTomb", blade({ x, y, 0, hold, 0 }, { on = "target", sub = layer })),
      kit.sound("SE_M_ROCK_THROW", "target"),
    }
  end
  return kit.script({
    kit.task("ShakeBattleTerrain", { 2, 0, 20, 1 }), kit.sound("SE_M_EARTHQUAKE", "both"), kit.delay(12),
    stab(-34, 18, 46), stab(34, 20, 42), stab(-20, 22, 38), stab(20, 14, 34),
    stab(-8, 8, 28), stab(8, 2, 24), stab(0, -8, 20),
    splat({ 0, -10, 1, 0 }), kit.sound("SE_M_MEGA_KICK2", "target"),
    kit.task("ShakeMonInPlace", { 1, 0, 6, 16, 1 }),
    rock({ 0, 0, 34, -30, 16, 2 }, { on = "target" }), rock({ 0, 0, -34, -30, 16, 1 }, { on = "target" }),
    rock({ 0, 0, 40, 8, 16, 1 }, { on = "target" }), rock({ 0, 0, -40, 8, 16, 2 }, { on = "target" }),
  }, { colors = { ICICLE_SPEAR = kit.rgb(19, 14, 8), IMPACT = kit.rgb(31, 22, 10) } })
end

-- Three gems rise over the user, glint, and turn into rays of light.
function Anims.powerGem(kit)
  local gem, ray = kit.part("ICICLE_SPEAR", "IcicleSpear"), kit.part("WEATHER_BALL", "WeatherBallIceDown")
  local glint, star = kit.part("DISABLE", "SpinningSparkle"), kit.part("GIGA_DRAIN", "HealingBlueStar")
  local at = { { -30, -10 }, { 30, -10 }, { 0, -20 } }
  local rise, hold, shine, shoot = {}, {}, {}, {}
  for i, p in ipairs(at) do
    local opts = { on = "user", tag = "ICE_CHUNK" }
    rise[i] = moved("RaiseSprite", gem({ p[1], 24, p[2] - 24, 16, 0 }, opts))
    hold[i] = moved("RaiseSprite", gem({ p[1], p[2], 0, 36 + i * 12, 0 }, opts))
    shine[i] = { glint({ p[1], p[2] }), kit.sound("SE_M_DETECT", "user"), kit.delay(8) }
    local rays = {}
    for n = 1, 6 do
      rays[n] = { moved("TranslateAnimSpriteToTargetMonLocation",
        ray({ p[1], p[2], 0, (i - 2) * 10, 8, 0 }, { on = "user" })), kit.delay(1) }
    end
    shoot[i] = { kit.sound("SE_M_PSYBEAM", "user"), rays, star({ (i - 2) * 14, (i - 2) * 10, 1, 0 }, { on = "target" }),
      kit.task("ShakeMon", { 1, 3, 0, 4, 1 }), kit.delay(4) }
  end
  return kit.script({
    kit.task("BlendBattleAnimPal", { 1, 1, 0, 8, kit.rgb(4, 2, 0) }, 10), kit.sound("SE_M_TELEPORT", "user"),
    rise, kit.delay(14), hold, shine, kit.delay(8), shoot,
    kit.flash(kit.rgb(31, 20, 24), { on = "target", speed = 1, strength = 14 })[1],
    kit.sound("SE_M_ICY_WIND", "target"), kit.wait(),
    kit.task("BlendBattleAnimPal", { 1, 1, 8, 0, kit.rgb(4, 2, 0) }, 10),
  }, { colors = { ICE_CHUNK = kit.rgb(31, 8, 14), HAIL = kit.rgb(31, 10, 16), BLUE_STAR = kit.rgb(31, 16, 20),
    SPARKLE_4 = kit.rgb(31, 18, 22) } })
end

return Anims
