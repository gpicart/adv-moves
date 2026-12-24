-- New Fighting moves (record format: docs/dev/new-moves.md).
local Moves = {}

local Flight  -- Flight.lua, which AURA_SPHERE's `install` loads

-- A still picture of `sheet`, `w` by `h`, moved by the engine's `callback`.
local function piece(kit, sheet, w, h, callback, args)
  local op = kit.part("SUPERPOWER", "SuperpowerFireball")(args, { tag = sheet })
  op.template, op.w, op.h, op.callback = "", w, h, callback or op.callback  -- a template would bring its own sheet
  return op
end

-- Steps with the background darkened.
local function dimmed(kit, steps)
  local function shade(from, to) return kit.task("BlendBattleAnimPal", { 1, 1, from, to, 0 }, 10) end
  return { shade(0, 9), steps, kit.wait(), shade(9, 0) }
end

-- A splat `x`, `y` pixels from the target's middle; size 0 (big) to 3.
local function splat(kit, x, y, size)
  return kit.part("POUND", "BasicHitSplat")({ x, y, 1, size }, { on = "target" })
end

-- `count` sparks of sheet `tag` drawn in to where the user holds its ball.
local function gather(kit, tag, hold, count, gap)
  local out = {}
  for i = 1, count do
    local angle = i * 2.4
    out[i] = { Flight.step(tag, 8, 8, { frames = 13, to = hold, sub = 3, size = { 1.5, 0.6 },
      from = { hold[1], hold[2] + math.floor(46 * math.cos(angle)), hold[3] + math.floor(40 * math.sin(angle)) } }),
      kit.delay(gap) }
  end
  return out
end

-- One heavy green fist, and the target's strength flows back in orbs.
local function drainPunch(kit)
  local fist = kit.part("FOCUS_PUNCH", "FocusPunchFist")
  local orb = kit.part("ABSORB", "AbsorptionOrb")
  local drain = {}
  for i = 0, 11 do
    drain[#drain + 1] = orb({ (i * 13) % 33 - 16, (i * 7) % 25 - 12, (i * 17) % 61 - 30, 26 })
    drain[#drain + 1] = kit.delay(3)
  end
  return kit.script(dimmed(kit, {
    kit.sound("SE_M_MEGA_KICK", "user"), kit.lunge(6, 5), kit.delay(4),
    fist(nil, { on = "target" }), kit.delay(8),
    splat(kit, 0, 0, 0), kit.sound("SE_M_MEGA_KICK2"), kit.shake("target", 5, 10), kit.delay(26),
    kit.sound("SE_M_ABSORB_2"), drain, kit.wait(),
    kit.sound("SE_M_ABSORB", "user"),
    kit.flash(kit.rgb(10, 31, 14), { on = "user", speed = 2, times = 2 })[1],
  }), { behind = "target", colors = {
    HANDS_AND_FEET = kit.rgb(8, 22, 10), IMPACT = kit.rgb(16, 31, 12) } })
end

-- White rings shot from a quick jab, and the air closes on the target.
local function vacuumWave(kit)
  local function ring()
    return piece(kit, "BLUE_RING", 16, 32, "TranslateAnimSpriteToTargetMonLocation", { 20, 0, 0, 0, 9, 0 })
  end
  local crescent = kit.part("AEROBLAST", "AirWaveCrescent")
  local close = kit.part("CALM_MIND", "ThinRingShrinking")
  return kit.script(dimmed(kit, {
    kit.sound("SE_M_JUMP_KICK", "user"), kit.lunge(3, 7), kit.delay(3),
    ring(), kit.delay(2),
    crescent({ 14, -10, 0, 0, 10, 0, 0 }), kit.delay(2),
    ring(), kit.delay(2),
    crescent({ 14, 10, 0, 0, 10, 2, 0 }), kit.delay(3),
    kit.sound("SE_M_RAZOR_WIND2"), close({ 0, 0, 1, 0 }), kit.delay(6), close({ 0, 0, 1, 0 }),
    kit.shake("target", 3, 8), kit.delay(8),
    splat(kit, 0, 0, 1), kit.sound("SE_M_COMET_PUNCH"),
    kit.flash(kit.rgb(31, 31, 31), { speed = 1 })[1],
  }), { behind = "target", colors = {
    THIN_RING = kit.rgb(22, 27, 31), IMPACT = kit.rgb(22, 27, 31),
    AIR_WAVE_2 = kit.rgb(20, 26, 31), BLUE_RING = kit.rgb(24, 28, 31) } })
end

-- A blue sphere grows between the user's hands, and a push sends it off
-- with a tail of light.
local function auraSphere(kit)
  local hold, target = { "ahead", 28, -10 }, { "target", 0, 0 }
  local burst = kit.part("HEAL_BELL", "BlendThinRingExpanding")
  local function ball(frames, size, to, alpha, late)
    return Flight.step("RED_BALL", 32, 32, { frames = frames, from = hold, to = to, size = size,
      alpha = alpha, late = late, sub = 5 })
  end
  local function glow(frames, size, to)
    return Flight.step("ROUND_WHITE_HALO", 64, 64, { frames = frames, from = hold, to = to, size = size,
      alpha = { 0.8, 0.8 }, sub = 4 })
  end
  local tail = {}
  for i = 1, 9 do tail[i] = ball(15, { 0.95 - i * 0.07, 0.8 - i * 0.07 }, target, { 0.8, 0.5 }, i) end
  return kit.script(dimmed(kit, {
    kit.sound("SE_M_CHARGE", "user"), glow(84, { 0.1, 0.85 }), ball(84, { 0.1, 1.1 }),
    gather(kit, "BLUE_ORB", hold, 20, 2), kit.shake("user", 1, 6), kit.wait(),
    kit.sound("SE_M_HYPER_BEAM", "user"), kit.lunge(4, 4),
    glow(15, { 1, 1 }, target), ball(15, { 1.2, 1.2 }, target), tail, kit.delay(6),
    kit.sound("SE_M_SELF_DESTRUCT"), burst({ 0, 0, 1, 1 }), kit.shake("target", 5, 14),
    kit.flash(kit.rgb(8, 18, 31), { speed = 2, times = 2 })[1], kit.delay(6), burst({ 0, 0, 1, 1 }),
  }), { behind = "target", colors = { RED_BALL = kit.rgb(4, 14, 31), THIN_RING = kit.rgb(8, 22, 31) } })
end

-- The user strains in flames of will while a huge ball grows before it...
local function chargeUp(kit, hold)
  local flame = kit.part("ENDURE", "EndureEnergy")
  local flames = {}
  for i = 0, 7 do
    flames[i + 1] = { flame({ 0, (i * 19) % 53 - 26, (i * 11) % 29 - 6, 2 }),
      gather(kit, "RED_ORB_2", hold, 3, 2) }
  end
  return { kit.sound("SE_M_DRAGON_RAGE", "user"), kit.shake("user", 1, 44),
    kit.task("BlendColorCycle", { 2, 4, 3, 0, 9, kit.rgb(31, 18, 0) }),
    Flight.step("MOON", 64, 64, { frames = 120, from = hold, size = { 0.08, 0.8 }, sub = 5 }),
    flames, kit.sound("SE_M_CHARGE", "user"), kit.wait() }
end

-- ...and hurls it: it falls on the target and blows up.
local function focusBlast(kit)
  local hold = { "ahead", 34, -8 }
  local blast = kit.part("EXPLOSION", "Explosion")
  local blasts = {}
  for i, at in ipairs({ { 0, 0 }, { 20, -18 }, { -20, 12 }, { -16, -20 }, { 18, 16 } }) do
    blasts[i] = { blast({ at[1], at[2], 1, 1 }, { on = "target" }), kit.sound("SE_M_SELF_DESTRUCT"), kit.delay(5) }
  end
  return kit.script(dimmed(kit, {
    chargeUp(kit, hold),
    kit.sound("SE_M_HYPER_BEAM2", "user"), kit.lunge(5, 5),
    Flight.step("MOON", 64, 64, { frames = 17, from = hold, to = { "target", 0, 0 }, size = { 0.8, 0.9 },
      arc = 10, spin = 0.5, sub = 5 }), kit.delay(17),
    kit.task("ShakeBattleTerrain", { 3, 0, 14, 1 }), kit.shake("target", 6, 18), blasts,
    kit.flash(kit.rgb(31, 24, 10), { speed = 2, times = 2 })[1],
  }), { behind = "target", colors = { MOON = kit.rgb(31, 11, 0), RED_ORB_2 = kit.rgb(31, 18, 0) } })
end

-- The example of a move with a rule of its own: the user's two defenses
-- fall after the hit, also when it knocks the target out.
Moves.CLOSE_COMBAT = {
  name = "CLOSE COMBAT", type = "FIGHTING", power = 120, accuracy = 100, pp = 5,
  category = "physical", contact = true,
  description = "An all-out attack. It cuts DEFENSE and SP. DEF.",
  standIn = "SUPERPOWER",
  after = function(M, fx)
    fx.stage(M, M.user, "defense", -1)
    fx.stage(M, M.user, "spDef", -1)
  end,
  -- A flurry of its own: fists and kicks all over the target, then a big
  -- blow with a white flash.
  anim = function(kit)
    return kit.flurry({
      { x = -16, y = -14, part = "fist" }, { x = 14, y = 6, part = "kick" },
      { x = 12, y = -18, part = "fist" }, { x = -14, y = 12, part = "stomp" },
      { x = 0, y = -4, part = "fist" }, { x = 18, y = -8, part = "kick" },
      { x = -20, y = 0, part = "fist" }, { x = 6, y = 14, part = "stomp" },
      { x = -8, y = -20, part = "fist" }, { x = 16, y = 10, part = "fist" },
      { x = 0, y = 0, part = "fist" },
    }, { flash = kit.rgb(31, 31, 31) })
  end,
}

Moves.DRAIN_PUNCH = {
  name = "DRAIN PUNCH", type = "FIGHTING", power = 75, accuracy = 100, pp = 10,
  category = "physical", contact = true,
  effect = "ABSORB",
  description = "A punch that restores HP by half the damage done.",
  standIn = "BRICK_BREAK",
  anim = drainPunch,
}

Moves.VACUUM_WAVE = {
  name = "VACUUM WAVE", type = "FIGHTING", power = 40, accuracy = 100, pp = 30,
  category = "special", priority = 1,
  description = "A wave of vacuum that always strikes first.",
  standIn = "MACH_PUNCH",
  anim = vacuumWave,
}

Moves.AURA_SPHERE = {
  name = "AURA SPHERE", type = "FIGHTING", power = 80, accuracy = 0, pp = 20,
  category = "special",
  effect = "ALWAYS_HIT",
  description = "A blast of aura power that never misses.",
  standIn = "BRICK_BREAK",
  install = function(_, load)
    Flight = load("newmoves.Flight")
    Flight.install()
  end,
  anim = auraSphere,
}

Moves.FOCUS_BLAST = {
  name = "FOCUS BLAST", type = "FIGHTING", power = 120, accuracy = 70, pp = 5,
  category = "special",
  effect = "SPECIAL_DEFENSE_DOWN_HIT", chance = 10,
  description = "Hurls focused might. May lower SP. DEF.",
  standIn = "SUPERPOWER",
  anim = focusBlast,
}

return Moves
