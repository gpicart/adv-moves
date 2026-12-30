-- New Fire moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- Pieces of their animations: a hit on the target (size 0, the big one, to
-- 3), flames thrown out of it, a ring of flames growing
-- round the user, and the user's dash to { x, y, frames } and back.
local function hit(kit, x, y, size)
  return kit.part("DOUBLE_EDGE", "BasicHitSplat")({ x, y, 1, size }, { on = "target" })
end

local function burst(kit)
  local flame, out = kit.part("FIRE_PUNCH", "FireSpread"), {}
  for i, way in ipairs({ { 192, 176 }, { -192, 240 }, { 192, -160 }, { -192, -112 }, { 160, 48 }, { -224, -32 } }) do
    out[i] = flame({ 0, 10, way[1], way[2], 30 })
  end
  return out
end

-- A flame that winds round the user from its feet up, for `turns` flames.
local function wrap(kit, turns)
  local flame, out = kit.part("FIRE_SPIN", "FireSpin"), {}
  for i = 1, turns do
    out[i] = { flame({ 0, 26, 400, 26, 14, i % 2 == 0 and -34 or 34, 0 }, { on = "user" }), kit.delay(2) }
  end
  return out
end

local function aura(kit, radius, frames)
  local flame, out = kit.part("OVERHEAT", "OverheatFlame"), {}
  for i = 0, 7 do out[i + 1] = flame({ 1, i * 32, radius, frames, 0 }) end
  return out
end

local function dash(kit, to)
  return kit.part("DOUBLE_EDGE", "SlideMonToOffset")({ 0, to[1], to[2], 1, to[3] })
end

local function back(kit, frames)
  return kit.part("DOUBLE_EDGE", "SlideMonToOriginalPos")({ 0, 0, frames })
end

Moves.FLAME_CHARGE = {
  name = "FLAME CHARGE", type = "FIRE", power = 50, accuracy = 100, pp = 20,
  category = "physical", contact = true,
  description = "Charges in a cloak of fire. It raises SPEED.",
  standIn = "FLAME_WHEEL",
  -- Sheer Force (Advance Items) trades the effect for power.
  after = function(M, fx)
    if M.adapter:abilityOf(M.user) == "SHEER_FORCE" then return end
    if (M.user.stages.speed or 0) < 6 then fx.stage(M, M.user, "speed", 1) end
  end,
  -- A flame winds round the user, which then runs in with it.
  anim = function(kit)
    local ember, orange, trail = kit.part("DRAGON_RAGE", "DragonRageFireSpit"), kit.rgb(31, 14, 0), {}
    for i, y in ipairs({ 14, 2, 16, 6, 12 }) do trail[i] = { ember({ 0, y, 0, y, 10 }), kit.delay(1) } end
    return kit.script({
      kit.sound("SE_M_FLAME_WHEEL2", "user"), kit.task("BlendBattleAnimPal", { 2, 3, 0, 9, orange }, 10),
      wrap(kit, 16), kit.delay(8),
      kit.sound("SE_M_FLAME_WHEEL", "user"), dash(kit, { 72, -28, 8 }), trail, kit.delay(3),
      kit.sound("SE_M_FIRE_PUNCH"), hit(kit, 0, 0, 0), kit.shake("target", 4, 10), burst(kit),
      kit.delay(10), back(kit, 7), kit.task("BlendBattleAnimPal", { 2, 1, 9, 0, orange }, 10),
    }, { colors = { IMPACT = orange } })
  end,
}

Moves.FIRE_FANG = {
  name = "FIRE FANG", type = "FIRE", power = 65, accuracy = 95, pp = 15,
  category = "physical", contact = true,
  effect = "BURN_HIT", chance = 10,
  description = "Bites with fire. May burn or cause flinching.",
  standIn = "FIRE_PUNCH",
  after = function(M, fx) fx.chance(M, "FLINCH", 10) end,
  -- Red jaws close on the target, and fire bursts out of the bite.
  anim = function(kit)
    local jaw, column = kit.part("BITE", "SharpTeeth"), kit.part("DRAGON_RAGE", "DragonRageFirePlume")
    local red = kit.rgb(31, 5, 1)
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 6, 0 }, 10), kit.wait(),
      kit.sound("SE_M_BITE"), jaw({ 0, -32, 0, 0, 819, 10 }), jaw({ 0, 32, 4, 0, -819, 10 }), kit.delay(10),
      kit.sound("SE_M_FIRE_PUNCH"), hit(kit, 0, 0, 1), kit.shake("target", 4, 12), burst(kit),
      kit.flash(red, { on = "target", speed = 2 })[1],
      column({ 1, -16, 8 }), column({ 1, 16, 8 }), kit.delay(5), column({ 1, 0, 14 }), burst(kit), kit.wait(),
      kit.task("BlendBattleAnimPal", { 1, 1, 6, 0, 0 }, 10),
    }, { colors = { SHARP_TEETH = red, IMPACT = kit.rgb(31, 12, 0) } })
  end,
}

-- Flame Wheel's effect (a burn, and it thaws the user), with Double-Edge's
-- recoil: a third of the damage.
Moves.FLARE_BLITZ = {
  name = "FLARE BLITZ", type = "FIRE", power = 120, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "THAW_HIT", chance = 10,
  description = "A fiery charge that may burn. It hurts the user too.",
  standIn = "DOUBLE_EDGE",
  after = function(M)
    require("src.core.game3.battle.effects.secondary").set(M, "RECOIL_33", false, true, true)
  end,
  -- Under a dark red sky the user turns into a fireball and blows up on the
  -- target; it comes back scorched.
  anim = function(kit)
    local fire, boom, red = kit.part("DRAGON_RAGE", "DragonRageFireSpit"), kit.part("SELFDESTRUCT", "Explosion"),
      kit.rgb(12, 1, 0)
    local comet, blasts = {}, {}
    for i = 1, 7 do comet[i] = { fire({ 0, i % 3 * 8, 0, i % 3 * 8, 11 }, { tag = "FIRE" }), kit.delay(1) } end
    for i, at in ipairs({ { 0, 0 }, { -20, 12 }, { 20, -12 }, { 18, 16 }, { -16, -18 } }) do
      blasts[i] = { kit.sound("SE_M_SELF_DESTRUCT"), boom({ at[1], at[2], 1, 1 }), kit.delay(4) }
    end
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 11, red }, 10), kit.sound("SE_M_SACRED_FIRE", "user"),
      kit.task("BlendBattleAnimPal", { 2, 1, 0, 11, kit.rgb(31, 10, 0) }, 10),
      aura(kit, 8, 24), aura(kit, 16, 18), kit.wait(),
      kit.sound("SE_M_FLAMETHROWER", "user"), dash(kit, { 100, -36, 9 }), comet,
      kit.shake("target", 8, 24), blasts, burst(kit), back(kit, 12), kit.delay(13),
      kit.shake("user", 3, 8), kit.task("BlendBattleAnimPal", { 2, 1, 11, 0, kit.rgb(31, 10, 0) }, 10),
      kit.task("BlendBattleAnimPal", { 1, 2, 11, 0, red }, 10),
    })
  end,
}

Moves.LAVA_PLUME = {
  name = "LAVA PLUME", type = "FIRE", power = 80, accuracy = 100, pp = 15,
  category = "special", target = "foesAndAlly",
  effect = "BURN_HIT", chance = 30,
  description = "Burns all around with lava. It may leave burns.",
  standIn = "FLAMETHROWER",
  -- Plumes of lava burst out of the ground, from the user outwards.
  anim = function(kit)
    local plume, column = kit.part("SACRED_FIRE", "FirePlume"), kit.part("DRAGON_RAGE", "DragonRageFirePlume")
    local ring, columns, red = {}, {}, kit.rgb(20, 3, 0)
    for step = 0, 3 do
      for _, x in ipairs({ -1, 1 }) do ring[#ring + 1] = plume({ x * (8 + step * 15), 4, 30, 1, 0, 0 }) end
      ring[#ring + 1] = kit.delay(4)
    end
    for i, x in ipairs({ -26, 22, -10, 30, 8, -20, 14, 0 }) do
      local sheet = i % 2 == 0 and { tag = "FIRE" } or nil
      columns[i] = { kit.sound("SE_M_FLAME_WHEEL"), column({ 1, x, 2 + i % 3 * 7 }, sheet), kit.delay(4) }
    end
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 8, red }, 10), kit.sound("SE_M_EARTHQUAKE", "user"),
      kit.shake("user", 2, 14), kit.delay(14), kit.sound("SE_M_SACRED_FIRE", "user"), ring,
      kit.shake("target", 4, 34), columns, burst(kit), kit.wait(),
      kit.task("BlendBattleAnimPal", { 1, 1, 8, 0, red }, 10),
    })
  end,
}

return Moves
