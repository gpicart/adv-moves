-- New Ghost moves (record format: docs/dev/new-moves.md).
local Moves = {}

local Flight  -- Flight.lua, which SHADOW_SNEAK's `install` loads

-- A splat `x`, `y` pixels from the target's middle; size 0 (big) to 3.
local function splat(kit, x, y, size)
  return kit.part("POUND", "BasicHitSplat")({ x, y, 1, size }, { on = "target" })
end

-- A shadow slides over to the target, rises behind it in its own shape
-- and strikes.
local function shadowSneak(kit)
  local function shadow(frames, from, to, size, alpha, layer)
    return Flight.step("BLACK_SMOKE", 32, 16, { mon = "target", frames = frames, from = from, to = to, size = size,
      alpha = alpha, sub = layer })
  end
  local behind, over = { "target", 0, 6 }, { "target", 8, -10 }
  return kit.script({
    kit.sound("SE_M_FAINT_ATTACK", "user"), kit.task("BlendBattleAnimPal", { 1, 1, 0, 7, kit.rgb(4, 0, 8) }, 10),
    Flight.step("BLACK_SMOKE", 32, 16, { mon = "user", flat = 0.3, frames = 26, from = { "user", 0, 26 },
      to = { "target", 0, 24 }, alpha = { 0.8, 0.8 }, sub = 66 }), kit.delay(25),
    kit.sound("SE_M_NIGHTMARE"), shadow(22, behind, over, { 0.9, 1.35 }, { 0.2, 0.75 }, 66), kit.delay(23),
    shadow(16, over, over, { 1.35, 1.4 }, { 0.75, 0.8 }, 66), kit.delay(17),
    shadow(7, over, { "target", 0, 0 }, { 1.4, 1 }, { 0.8, 0.5 }, 5), kit.delay(6),
    splat(kit, 0, 0, 0), kit.sound("SE_M_COMET_PUNCH"), kit.shake("target", 5, 10), kit.wait(),
    kit.task("BlendBattleAnimPal", { 1, 1, 7, 0, kit.rgb(4, 0, 8) }, 10),
  }, { colors = { IMPACT = kit.rgb(16, 8, 24) } })
end

-- Only the claws: three marks of shadow at once, and three back.
local function shadowClaw(kit)
  local function rake(side)
    local marks = { kit.sound("SE_M_SCRATCH") }
    for i = -1, 1 do
      marks[#marks + 1] = Flight.step("CLAW_SLASH", 32, 32, { frames = 17, from = { "target", i * 16, i * side * 5 },
        size = { 1.5, 1.5 }, cells = { 0, 4 }, flip = side < 0, sub = 5 })
    end
    return { marks, kit.delay(8), kit.shake("target", 4, 6), kit.delay(10) }
  end
  return kit.script({
    kit.task("BlendBattleAnimPal", { 1, 1, 0, 9, 0 }, 10), kit.delay(8),
    rake(1), rake(-1), kit.wait(), kit.task("BlendBattleAnimPal", { 1, 1, 9, 0, 0 }, 10),
  }, { colors = { CLAW_SLASH = kit.rgb(18, 6, 30) } })
end

-- Violet will-o'-wisps close on the target, and an evil eye opens over it,
-- twice; a ghost comes out of the second.
local function hex(kit)
  local fire = kit.part("WILL_O_WISP", "WillOWispFire")
  local eye = kit.part("MEAN_LOOK", "MeanLookEye")
  local ghost = kit.part("CURSE", "CurseGhost")
  local wisps = {}
  for i = 0, 6 do
    local wisp = fire({ (i * 23) % 61 - 30, (i * 17) % 45 - 30, (i * 19) % 57 - 28, (i * 13) % 41 - 20, 34, 0, 0 })
    wisp.callback = "AirWaveCrescent"
    wisps[#wisps + 1] = { wisp, kit.sound("SE_M_FLAME_WHEEL", "user"), kit.delay(6) }
  end
  return kit.script({
    kit.background(2, {
      wisps, kit.wait(), kit.sound("SE_M_CONFUSE_RAY"), eye({}, { on = "target" }), kit.delay(44),
      kit.shake("target", 3, 20),
      kit.flash(kit.rgb(16, 2, 24), { speed = 3, times = 2, strength = 13 })[1], kit.delay(26),
      kit.sound("SE_M_CONFUSE_RAY"), kit.delay(34), kit.sound("SE_M_NIGHTMARE"), ghost({}, { on = "target" }),
    }),
  }, { colors = { WISP_FIRE = kit.rgb(20, 4, 30), EYE = kit.rgb(24, 4, 20) } })
end

-- A small soul kindles by the user, flies to the target in a wave and goes
-- up in flames there.
local wisp  -- newmoves/SoulWisp.lua, once installed
local function soulWisp(kit)
  local dusk = kit.rgb(5, 2, 12)
  local function shade(from, to) return kit.task("BlendBattleAnimPal", { 1, 1, from, to, dusk }, 10) end
  return kit.script({
    shade(0, 8), kit.sound("SE_M_EMBER", "user"), wisp.flight(), kit.delay(wisp.LAUNCH - 2),
    kit.sound("SE_M_FLAME_WHEEL", "both"), kit.delay(wisp.FLIGHT - 2),
    kit.sound("SE_M_NIGHTMARE"), kit.shake("target", 3, 12),
    kit.flash(kit.rgb(14, 10, 30), { on = "target", speed = 2, times = 2 })[1], kit.wait(), shade(8, 0),
  })
end

-- Our own, as Pixie Slap: no later game has a special Ghost move this weak.
Moves.SOUL_WISP = {
  name = "SOUL WISP", type = "GHOST", power = 40, accuracy = 100, pp = 30,
  category = "special",
  description = "Sends a small, wandering soul flying at the foe.",
  standIn = "SHADOW_BALL",
  install = function(_, load)
    wisp = load("newmoves.SoulWisp")
    wisp.install()
  end,
  anim = soulWisp,
}

Moves.SHADOW_SNEAK = {
  name = "SHADOW SNEAK", type = "GHOST", power = 40, accuracy = 100, pp = 30,
  category = "physical", contact = true, priority = 1,
  description = "Strikes from the foe's shadow. Always goes first.",
  standIn = "SHADOW_PUNCH",
  install = function(_, load)
    Flight = load("newmoves.Flight")
    Flight.install()
  end,
  anim = shadowSneak,
}

Moves.SHADOW_CLAW = {
  name = "SHADOW CLAW", type = "GHOST", power = 70, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "HIGH_CRITICAL",
  description = "Claws made of shadow. High critical-hit ratio.",
  standIn = "SHADOW_PUNCH",
  anim = shadowClaw,
}

-- First turn: a dark gate opens and the user is drawn thin into it.
local function vanish(kit)
  local gate = kit.part("HEAL_BELL", "BlendThinRingExpanding")({ 0, 0, 0, 0 }, { tag = "ROUND_SHADOW" })
  return kit.script({
    kit.background(1, {
      kit.sound("SE_M_TELEPORT", "user"), gate, kit.delay(12),
      kit.task("AttackerStretchAndDisappear"), kit.sound("SE_M_FAINT_ATTACK", "user"),
    }),
  }, { behind = "user", colors = { ROUND_SHADOW = kit.rgb(8, 2, 14) } })
end

-- Second turn: the gate opens over the target and the user bursts out.
local function strike(kit)
  local gate = kit.part("CALM_MIND", "ThinRingShrinking")({ 0, 0, 1, 0 }, { tag = "ROUND_SHADOW" })
  gate.callback = "BlendThinRing"
  local ghost = kit.part("CURSE", "CurseGhost")
  return kit.script({
    kit.background(1, {
      kit.sound("SE_M_TELEPORT"), gate, kit.delay(26),
      { op = "visible", battler = "attacker" }, kit.sound("SE_M_NIGHTMARE"), kit.lunge(4, 9), kit.delay(4),
      splat(kit, 0, 0, 0), kit.sound("SE_M_MEGA_KICK2"), kit.shake("target", 7, 16),
      kit.flash(kit.rgb(12, 4, 20), { speed = 2, times = 2 })[1], kit.delay(6), ghost({}, { on = "target" }),
    }),
  }, { colors = { ROUND_SHADOW = kit.rgb(8, 2, 14), IMPACT = kit.rgb(18, 6, 28) } })
end

-- The rest of the rule is in PhantomForce.lua, which `install` loads.
local PhantomForce
Moves.PHANTOM_FORCE = {
  name = "PHANTOMFORCE", type = "GHOST", power = 90, accuracy = 100, pp = 10,
  category = "physical", contact = true, flags = { protect = false },
  effect = "SEMI_INVULNERABLE",
  description = "Vanishes, then strikes next turn, even through PROTECT.",
  standIn = "SHADOW_BALL",
  after = function(M) M.target.expProtected = nil end,
  install = function(env, load)
    PhantomForce = load("newmoves.PhantomForce")
    PhantomForce.install(env, Moves.PHANTOM_FORCE.number)
  end,
  anim = function(kit) return PhantomForce.twoTurns(vanish(kit), strike(kit)) end,
}

Moves.HEX = {
  name = "HEX", type = "GHOST", power = 65, accuracy = 100, pp = 10,
  category = "special",
  description = "Twice as strong on a foe with a status problem.",
  standIn = "SHADOW_BALL",
  powerRule = function(_, defender)
    local status = defender.status or (defender.mon and defender.mon.status)
    return (status and status ~= "" and status ~= 0) and 130 or 65
  end,
  anim = hex,
}

return Moves
