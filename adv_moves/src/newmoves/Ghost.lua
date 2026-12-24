-- New Ghost moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- A still picture of `sheet`, `w` by `h`, moved by the engine's `callback`.
local function piece(kit, sheet, w, h, callback, args)
  local op = kit.part("SUPERPOWER", "SuperpowerFireball")(args, { tag = sheet })
  op.template, op.w, op.h, op.callback = "", w, h, callback or op.callback  -- a template would bring its own sheet
  return op
end

-- A splat `x`, `y` pixels from the target's middle; size 0 (big) to 3.
local function splat(kit, x, y, size)
  return kit.part("POUND", "BasicHitSplat")({ x, y, 1, size }, { on = "target" })
end

-- The user melts away; its shadow slides over the ground and strikes from below.
local function shadowSneak(kit)
  local plume = kit.part("DRAGON_RAGE", "DragonRageFirePlume")
  local shadow = {}
  for i = 1, 7 do
    shadow[i] = { piece(kit, "BLACK_SMOKE", 32, 16, "TranslateAnimSpriteToTargetMonLocation",
      { 0, 26, 0, 26, 18, 0 }), kit.delay(3) }
  end
  return kit.script({
    kit.sound("SE_M_FAINT_ATTACK", "user"), kit.task("AttackerFadeToInvisible", { 1 }, 5), kit.wait(),
    { op = "invisible", battler = "attacker" },
    { op = "setalpha", eva = 12, evb = 8 },  -- the fade leaves it at 0
    shadow, kit.delay(8),
    kit.sound("SE_M_NIGHTMARE"), plume({ 1, 0, 14 }), plume({ 1, -14, 18 }), plume({ 1, 14, 18 }), kit.delay(6),
    splat(kit, 0, 4, 1), kit.sound("SE_M_COMET_PUNCH"), kit.shake("target", 4, 10), kit.wait(),
    kit.task("InitAttackerFadeFromInvisible", {}, 5), kit.wait(),
    kit.task("AttackerFadeFromInvisible", { 1 }, 5),
  }, { behind = "user", colors = { FIRE_PLUME = kit.rgb(10, 4, 18),
    IMPACT = kit.rgb(16, 8, 24) } })
end

-- In the dark, two rakes of violet claws and a great swipe.
local function shadowClaw(kit)
  local rake = kit.part("CRUSH_CLAW", "ClawSlash")
  local swipe = kit.part("REVENGE", "RevengeBigScratch")
  return kit.script({
    kit.background(1, {
      kit.sound("SE_M_FAINT_ATTACK", "user"), kit.lunge(5, 5), kit.delay(5),
      kit.sound("SE_M_SCRATCH"), rake({ -12, -12, 0 }), rake({ 6, -4, 0 }), kit.delay(8),
      kit.sound("SE_M_SCRATCH"), rake({ 12, -12, 1 }), rake({ -6, -4, 1 }), kit.delay(10),
      kit.sound("SE_M_RAZOR_WIND"), swipe({ 0, 0, 1 }, { tag = "PURPLE_SWIPE" }), kit.shake("target", 5, 12),
      kit.flash(kit.rgb(14, 4, 24), { speed = 2 })[1],
    }),
  }, { behind = "target", colors = { CLAW_SLASH = kit.rgb(18, 6, 30), PURPLE_SWIPE = kit.rgb(10, 4, 20) } })
end

-- Violet will-o'-wisps close on the target, and an evil eye opens over it.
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
      wisps, kit.wait(), kit.sound("SE_M_CONFUSE_RAY"), eye({}, { on = "target" }), kit.delay(50),
      kit.shake("target", 3, 20), kit.flash(kit.rgb(16, 2, 24), { speed = 3, times = 2, strength = 13 })[1], kit.wait(),
      kit.sound("SE_M_NIGHTMARE"), ghost({}, { on = "target" }),
    }),
  }, { colors = { WISP_FIRE = kit.rgb(20, 4, 30), EYE = kit.rgb(24, 4, 20) } })
end

Moves.SHADOW_SNEAK = {
  name = "SHADOW SNEAK", type = "GHOST", power = 40, accuracy = 100, pp = 30,
  category = "physical", contact = true, priority = 1,
  description = "Strikes from the foe's shadow. Always goes first.",
  standIn = "SHADOW_PUNCH",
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
