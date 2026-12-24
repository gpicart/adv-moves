-- The animations of the new Rock moves (docs/dev/new-moves.md, AnimKit.lua).
-- A sprite is `kit.part`: one of a native move's, with its arguments.
local Anims = {}

-- A sheet's first frame as it is, 32x32 if no size: no scaling, no frames.
local function plain(sheet, callback, args, opts)
  local size = opts.size or 32
  return { op = "createsprite", template = "gAdvPlainSpriteTemplate", callback = callback, tag = sheet,
    w = size, h = size, animBattler = opts.on == "target" and "target" or "attacker", subpriority = opts.sub or 2,
    args = args }
end

-- Pillars of stone shoot out of the ground, through the foe and up past the
-- top of the screen.
function Anims.stoneEdge(kit)
  local rock, splat = kit.part("ANCIENTPOWER", "AncientPowerRock"), kit.part("IRON_TAIL", "BasicHitSplat")
  local function pillar(x, layer)
    local out = { plain("ICICLE_SPEAR", "RockFragment", { x, 42, 0, -126, 14, 0 }, { on = "target", sub = layer }),
      kit.sound("SE_M_ROCK_THROW", "target") }
    for i = 1, 5 do
      local stone = rock({ x + (i % 2 * 4 - 2), 42, 0, -126, 14, i % 2 }, { on = "target", sub = layer + 1 })
      stone.callback = "RockFragment"
      out[#out + 1] = { kit.delay(2), stone }
    end
    return out
  end
  return kit.script({
    kit.task("ShakeBattleTerrain", { 2, 0, 24, 1 }), kit.sound("SE_M_EARTHQUAKE", "both"), kit.delay(14),
    pillar(-30, 2), kit.delay(2), pillar(30, 2), kit.delay(2), pillar(-14, 66), kit.delay(2),
    splat({ 0, -6, 1, 0 }), kit.sound("SE_M_MEGA_KICK2", "target"), kit.task("ShakeMonInPlace", { 1, 0, 6, 20, 1 }),
    kit.flash(kit.rgb(31, 26, 18), { on = "target", speed = 1, strength = 12 })[1],
    pillar(0, 2), pillar(14, 2),
  }, { colors = { ICICLE_SPEAR = kit.rgb(19, 14, 8), ROCKS = kit.rgb(19, 14, 8), IMPACT = kit.rgb(31, 22, 10) } })
end

-- A ruby, an emerald and a sapphire: sheet, frame, place, its ray's sheet.
local GEMS = {
  { sheet = "ICE_CHUNK", frame = 0, x = -30, y = -10, ray = "GLOWY_RED_ORB" },
  { sheet = "ICICLE_SPEAR", frame = 0, x = 0, y = -20, ray = "GLOWY_GREEN_ORB" },
  { sheet = "SPHERE_TO_CUBE", frame = 4, x = 30, y = -10, ray = "GLOWY_BLUE_ORB" },
}

-- One gem's ray: a line of its own colour to the target.
local function gemRay(kit, gem, i)
  local rays = { kit.sound("SE_M_PSYBEAM", "user") }
  local function light(ahead)
    return plain(gem.ray, "TranslateAnimSpriteToTargetMonLocation",
      { gem.x + ahead, gem.y - ahead / 4, 0, (i - 2) * 12, 12, 0 }, { size = 8 })
  end
  for n = 1, 12 do rays[n + 1] = { light(0), light(8), kit.delay(1) } end
  return { rays, kit.task("ShakeMon", { 1, 3, 0, 4, 1 }) }
end

-- Three gems rise over the user, shine one by one, and each fires its ray.
function Anims.powerGem(kit)
  local stone, glint = kit.part("ANCIENTPOWER", "AncientPowerRock"), kit.part("DISABLE", "SpinningSparkle")
  local ring, star = kit.part("SOFTBOILED", "ThinRingExpanding"), kit.part("GIGA_DRAIN", "HealingBlueStar")
  local rise, hold, shine, shoot = {}, {}, {}, {}
  for i, gem in ipairs(GEMS) do
    local opts = { on = "user", tag = gem.sheet }
    rise[i] = stone({ gem.x, 26, gem.y - 26, 20, gem.frame }, opts)
    hold[i] = stone({ gem.x, gem.y, 0, 108, gem.frame }, opts)
    shine[i] = { glint({ gem.x, gem.y - 6 }), kit.sound("SE_M_DETECT", "user"), kit.delay(10) }
    shoot[i] = { gemRay(kit, gem, i), star({ (i - 2) * 14, (i - 2) * 12, 1, 0 }, { on = "target" }) }
  end
  local dusk = kit.rgb(3, 2, 6)
  return kit.script({
    kit.task("BlendBattleAnimPal", { 1, 1, 0, 10, dusk }, 10), kit.sound("SE_M_TELEPORT", "user"),
    rise, kit.delay(18), hold, shine, ring({ 0, -14, 0, 0 }, { on = "user" }), kit.delay(10), shoot, kit.delay(4),
    kit.flash(kit.rgb(31, 31, 31), { on = "all", speed = 1, strength = 14 })[1],
    ring({ 0, 0, 1, 1 }, { on = "target" }), kit.sound("SE_M_ICY_WIND", "target"),
    kit.task("ShakeMon2", { 1, 4, 0, 10, 1 }),
  }, { colors = { ICE_CHUNK = kit.rgb(29, 3, 8), ICICLE_SPEAR = kit.rgb(3, 24, 9), SPHERE_TO_CUBE = kit.rgb(1, 6, 25),
    THIN_RING = kit.rgb(31, 28, 22), BLUE_STAR = kit.rgb(31, 26, 20), SPARKLE_4 = kit.rgb(31, 28, 22) } })
end

return Anims
