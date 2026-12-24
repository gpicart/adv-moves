-- New Psychic moves (record format: docs/dev/new-moves.md).
local Moves = {}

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

-- Steps over the psychic moves' shifting background.
local function mindscape(kit, steps)
  return kit.background(3, { kit.task("SetPsychicBackground", {}, 5), steps })
end

-- Pink blades of thought spin across and cut twice.
local function psychoCut(kit)
  local blade = kit.part("AEROBLAST", "AirWaveCrescent")
  local cut = kit.part("CUT", "CuttingSlice")
  local blades = {}
  for i, y in ipairs({ -18, 12, -4, 20, -12 }) do
    blades[i] = { kit.sound("SE_M_RAZOR_WIND2", "user"), blade({ 12, y, 0, math.floor(y / 2), 14, i % 4, 0 }),
      kit.delay(5) }
  end
  return kit.script({
    kit.flash(kit.rgb(31, 12, 28), { on = "user", speed = 1, times = 2 })[1], kit.wait(),
    mindscape(kit, {
      blades, kit.delay(4),
      kit.sound("SE_M_CUT"), cut({ 40, -32, 0 }), kit.delay(6),
      kit.sound("SE_M_CUT"), cut({ 40, -32, 1 }), kit.shake("target", 4, 12),
      kit.flash(kit.rgb(31, 12, 28), { speed = 2 })[1],
    }),
  }, { behind = "target", colors = { AIR_WAVE_2 = kit.rgb(31, 10, 26), CUT = kit.rgb(31, 12, 28) } })
end

-- The mind narrows in rings on the user, who then rams the target.
local function zenHeadbutt(kit)
  local narrow = kit.part("CALM_MIND", "ThinRingShrinking")
  local wave = kit.part("HEAL_BELL", "BlendThinRingExpanding")
  local splat = kit.part("POUND", "BasicHitSplat")
  local function focus()
    return { kit.sound("SE_M_SUPERSONIC", "user"), narrow({ 0, 0, 0, 0 }), kit.delay(10) }
  end
  return kit.script(dimmed(kit, {
    kit.task("BlendColorCycle", { 2, 3, 2, 0, 12, kit.rgb(12, 18, 31) }), focus(), focus(), focus(), kit.wait(),
    kit.task("WindUpLunge", { 0, -24, 0, 20, 10, 24, 3 }), kit.delay(30),
    kit.sound("SE_M_HEADBUTT"), splat({ 0, -8, 1, 0 }, { on = "target" }),
    kit.task("SwayMon", { 0, 10, 2560, 3, 1 }, 5), wave({ 0, -8, 1, 1 }), kit.delay(6), wave({ 0, -8, 1, 1 }),
    kit.flash(kit.rgb(12, 18, 31), { speed = 2 })[1],
  }), { behind = "target", colors = { THIN_RING = kit.rgb(12, 20, 31), IMPACT = kit.rgb(18, 24, 31) } })
end

-- Violet orbs curve in from every side and a sphere bursts on the target.
local function psystrike(kit)
  local sphere = kit.part("TAIL_GLOW", "TailGlowOrb")
  local wave = kit.part("HEAL_BELL", "BlendThinRingExpanding")
  local orbs = {}
  for i, arc in ipairs({ 44, -44, 26, -26, 56, -56, 14, -14, 36, -36 }) do
    orbs[i] = { piece(kit, "RED_BALL", 32, 32, "ThrowProjectile", { 12, 0, 0, 0, 26, arc }),
      i % 2 == 1 and kit.sound("SE_M_PSYBEAM", "user") or {}, kit.delay(4) }
  end
  local burst = sphere({ 0, 0, 1, 0 }, { tag = "ROUND_SHADOW", on = "target" })
  burst.callback = "BlendThinRing"
  return kit.script({
    mindscape(kit, {
      orbs, kit.delay(12), kit.sound("SE_M_PSYBEAM2"), burst, kit.shake("target", 3, 30),
      kit.task("ScaleMonAndRestore", { -4, -4, 12, 1, 0 }, 5), kit.wait(),
      kit.sound("SE_M_SELF_DESTRUCT"), wave({ 0, 0, 1, 1 }), kit.delay(5), wave({ 0, 0, 1, 1 }),
      kit.task("ScaleMonAndRestore", { 8, -6, 10, 1, 0 }, 5),
      kit.flash(kit.rgb(26, 8, 31), { speed = 2, times = 2 })[1],
    }),
  }, { behind = "target", colors = { RED_BALL = kit.rgb(24, 8, 31), ROUND_SHADOW = kit.rgb(24, 6, 31),
    THIN_RING = kit.rgb(28, 14, 31) } })
end

-- Panes of light open out of both Pokemon while the room sways.
local function trickRoom(kit)
  local pane = kit.part("HEAL_BELL", "BlendThinRingExpanding")
  local function open(who, sheet) return pane({ 0, 0, who, 0 }, { tag = sheet }) end
  local panes = {}
  for i = 1, 4 do
    local sheet = i % 2 == 1 and "BLUE_LIGHT_WALL" or "RED_LIGHT_WALL"
    panes[i] = { kit.sound("SE_M_TELEPORT", "both"), open(0, sheet), open(1, sheet), kit.delay(18) }
  end
  return kit.script({
    mindscape(kit, {
      kit.task("SwayMon", { 0, 14, 1024, 3, 0 }, 5), kit.task("SwayMon", { 0, -14, 1024, 3, 1 }, 5), panes,
      kit.sound("SE_M_DETECT", "both"),
      kit.flash(kit.rgb(31, 20, 31), { on = "all", speed = 2 })[1],
    }),
  }, { behind = "user", colors = { BLUE_LIGHT_WALL = kit.rgb(14, 10, 31), RED_LIGHT_WALL = kit.rgb(31, 10, 24) } })
end

Moves.PSYCHO_CUT = {
  name = "PSYCHO CUT", type = "PSYCHIC", power = 70, accuracy = 100, pp = 20,
  category = "physical",
  effect = "HIGH_CRITICAL",
  description = "Blades of psychic power. High critical-hit ratio.",
  standIn = "PSYBEAM",
  anim = psychoCut,
}

Moves.ZEN_HEADBUTT = {
  name = "ZEN HEADBUTT", type = "PSYCHIC", power = 80, accuracy = 90, pp = 15,
  category = "physical", contact = true,
  effect = "FLINCH_HIT", chance = 20,
  description = "A headbutt of pure will. May cause flinching.",
  standIn = "EXTRASENSORY",
  anim = zenHeadbutt,
}

local MARVEL_SCALE = 63  -- the ability: Defense x1.5 with a status problem

-- A special attack against the target's Defense, with its Defense stages;
-- Light Screen, not Reflect, halves it, as in the later games.
Moves.PSYSTRIKE = {
  name = "PSYSTRIKE", type = "PSYCHIC", power = 100, accuracy = 100, pp = 10,
  category = "special",
  description = "An odd psychic wave that strikes DEFENSE.",
  standIn = "PSYCHIC",
  battlers = function(attacker, defender, fx)
    local own = defender.expTransform or {}
    local mon = defender.mon or defender
    local defense = own.defense or mon.defense or mon.def
    local status = defender.status or mon.status
    if defender.ability == MARVEL_SCALE and status and status ~= 0 then defense = math.floor(defense * 1.5) end
    local view = fx.view(defender, { spDef = defense }, { spDef = (defender.stages or {}).defense or 0 })
    view.expTransform = false
    return attacker, view
  end,
  anim = psystrike,
}

-- The rule is in TrickRoom.lua, which `install` loads.
local TrickRoom
Moves.TRICK_ROOM = {
  name = "TRICK ROOM", type = "PSYCHIC", power = 0, accuracy = 0, pp = 5,
  category = "status", priority = -7, target = "user",
  flags = { snatch = false },
  description = "Slower POKéMON move first for five turns.",
  standIn = "AGILITY",
  install = function(env, load)
    TrickRoom = load("newmoves.TrickRoom")
    TrickRoom.install(env, Moves.TRICK_ROOM.number)
  end,
  status = function(M) return TrickRoom.use(M) end,
  anim = trickRoom,
}

return Moves
