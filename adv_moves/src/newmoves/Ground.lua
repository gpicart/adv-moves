-- New Ground moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- The user jumps and stamps; the ground jolts and dirt flies from under
-- the foe.
local function bulldoze(kit)
  local dip, plume = kit.part("BODY_SLAM", "VerticalDip"), kit.part("FISSURE", "DirtPlume")
  local dust = kit.part("OCTAZOOKA", "OctazookaSmoke")
  local function dirt(high)
    local out = {}
    local arcs = { { 0, 10, -44 }, { 1, 10, -40 }, { 0, 18, -20 }, { 1, 18, -24 }, { 0, 4, -30 }, { 1, 4, -34 } }
    for i, to in ipairs(arcs) do
      out[i] = plume({ 1, to[1], to[2], to[3] - high, -14, 22 })
    end
    return out
  end
  return kit.script({
    dip({ 6, 3, 0 }), kit.wait(), kit.sound("SE_M_STRENGTH", "user"), kit.task("HorizontalShake", { 5, 6, 20 }, 5),
    kit.delay(8), kit.sound("SE_M_DIG"), dirt(0), dust({ -22, 26, 1, 0 }, { on = "target" }),
    kit.task("ShakeMon", { 1, 0, 4, 16, 1 }), kit.delay(9),
    kit.sound("SE_M_DIG"), dirt(12), dust({ 22, 26, 1, 0 }, { on = "target" }),
  }, { colors = { GRAY_SMOKE = kit.rgb(22, 15, 7) } })
end

-- The ground glows under the foe and bursts up with rocks, ending in
-- a small explosion.
local function earthPower(kit)
  local jet, rock = kit.part("DRAGON_RAGE", "DragonRageFirePlume"), kit.part("ROCK_BLAST", "RockFragment")
  local boom, booms = kit.part("SELFDESTRUCT", "Explosion"), {}
  for i, at in ipairs({ { 0, 14 }, { -18, 4 }, { 18, 0 }, { 0, -10 } }) do
    booms[i] = { boom({ at[1], at[2], 1, 1 }, { on = "target" }), kit.sound("SE_M_SELF_DESTRUCT"), kit.delay(4) }
  end
  local function burst(x, side)
    return { jet({ 1, x, 14 }), jet({ 1, x, -8 }), rock({ x, 20, side * 26, -52, 20, 1 }, { on = "target" }),
      rock({ x, 20, side * 10, -60, 20, 2 }, { on = "target" }), kit.sound("SE_M_FLAME_WHEEL2"), kit.delay(6) }
  end
  local glow = kit.rgb(26, 14, 2)
  return kit.script({
    kit.flash(kit.rgb(14, 7, 0), { on = "background", speed = 3, times = 4, strength = 10 })[1],
    kit.sound("SE_M_EARTHQUAKE", "both"), kit.task("HorizontalShake", { 5, 4, 40 }, 5), kit.delay(18),
    burst(-22, -1), burst(20, 1), kit.task("ShakeMon", { 1, 0, 5, 26, 1 }), burst(0, 1), burst(-12, -1), burst(12, 1),
    kit.flash(glow, { speed = 3, times = 2, strength = 11 })[1],
    kit.shake("target", 5, 14), booms,
  }, { colors = { FIRE_PLUME = glow, EXPLOSION = glow } })
end

Moves.BULLDOZE = {
  name = "BULLDOZE", type = "GROUND", power = 60, accuracy = 100, pp = 20,
  category = "physical", target = "foesAndAlly",
  effect = "SPEED_DOWN_HIT", chance = 100,
  description = "Stomps the ground. It lowers SPEED.",
  standIn = "MUD_SHOT",
  anim = bulldoze,
}

Moves.EARTH_POWER = {
  name = "EARTH POWER", type = "GROUND", power = 90, accuracy = 100, pp = 10,
  category = "special",
  effect = "SPECIAL_DEFENSE_DOWN_HIT", chance = 10,
  description = "The ground erupts. May lower SP. DEF.",
  standIn = "EARTHQUAKE",
  anim = earthPower,
}

return Moves
