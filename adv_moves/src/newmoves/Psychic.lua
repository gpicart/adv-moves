-- New Psychic moves (record format: docs/dev/new-moves.md).
local Moves = {}

local Flight, Walls  -- Flight.lua and TrickRoomWalls.lua, which `install` loads

-- Steps with the background darkened.
local function dimmed(kit, steps)
  local function shade(from, to) return kit.task("BlendBattleAnimPal", { 1, 1, from, to, 0 }, 10) end
  return { shade(0, 9), steps, kit.wait(), shade(9, 0) }
end

-- Steps over the psychic moves' shifting background.
local function mindscape(kit, steps)
  return kit.background(3, { kit.task("SetPsychicBackground", {}, 5), steps })
end

-- A great pink slash of thought across the target, and one back.
local function psychoCut(kit)
  local function slash(side)
    return { kit.sound("SE_M_CUT"),
      Flight.step("CUT", 32, 32, { frames = 8, from = { "target", 20 * side, -20 }, to = { "target", 0, 0 },
        size = { 2.4, 2.8 }, cells = { 0, 3 }, flip = side < 0, sub = 5 }), kit.delay(7),
      Flight.step("CUT", 32, 32, { frames = 14, from = { "target", 0, 0 }, size = { 2.8, 3 }, cell = 3,
        flip = side < 0, sub = 5 }), kit.shake("target", 4, 6),
      kit.flash(kit.rgb(31, 12, 28), { speed = 1 })[1], kit.delay(9) }
  end
  return kit.script({
    mindscape(kit, {
      kit.sound("SE_M_PSYBEAM", "user"),
      kit.flash(kit.rgb(31, 12, 28), { on = "user", speed = 1, times = 2 })[1],
      kit.wait(), kit.lunge(4, 5), kit.delay(4), slash(1), slash(-1),
    }),
  }, { colors = { CUT = kit.rgb(31, 8, 26) } })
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

-- Violet stones circle the target and then all crash into its middle.
local STONES = 8
local function psystrike(kit)
  local wave = kit.part("HEAL_BELL", "BlendThinRingExpanding")
  local function ring(frames, size, orbit)
    local out = {}
    for i = 1, STONES do
      local path = { frames = frames, from = { "target", 0, 0 }, size = size, spin = 0.5, sub = 5,
        orbit = { orbit[1], orbit[2], i / STONES + orbit[3], orbit[4], orbit[5] } }
      out[i] = Flight.step("ICE_CHUNK", 32, 32, path)
    end
    return out
  end
  return kit.script(dimmed(kit, {
    kit.sound("SE_M_PSYBEAM", "user"), kit.flash(kit.rgb(26, 8, 31), { on = "user", speed = 1 })[1],
    ring(16, { 0.1, 0.7 }, { 46, 36, 0, 0.25 }), kit.delay(17),
    kit.sound("SE_M_PSYBEAM2"), ring(40, { 0.7, 0.8 }, { 46, 36, 0.25, 1 }), kit.shake("target", 1, 18),
    kit.delay(40),
    ring(9, { 0.8, 0.6 }, { 46, 36, 1.25, 0.1, 0 }), kit.delay(9),
    kit.sound("SE_M_SELF_DESTRUCT"), kit.shake("target", 5, 12), wave({ 0, 0, 1, 1 }),
    kit.flash(kit.rgb(26, 8, 31), { speed = 2, times = 2 })[1], kit.delay(5), wave({ 0, 0, 1, 1 }),
  }), { behind = "target", colors = { ICE_CHUNK = kit.rgb(26, 10, 31), THIN_RING = kit.rgb(28, 14, 31) } })
end

-- Walls close in around the battle, and the room they make rocks.
local function trickRoom(kit)
  return kit.script({
    kit.task("BlendBattleAnimPal", { 1, 1, 0, 11, kit.rgb(6, 2, 12) }, 10),
    kit.sound("SE_M_TELEPORT", "both"), Walls.step(), kit.delay(Walls.CLOSE),
    kit.sound("SE_M_PSYBEAM2", "both"),
    kit.task("SwayMon", { 0, 10, 1024, 2, 0 }, 5), kit.task("SwayMon", { 0, -10, 1024, 2, 1 }, 5),
    kit.delay(Walls.ROCK), kit.sound("SE_M_DETECT", "both"), kit.wait(),
    kit.task("BlendBattleAnimPal", { 1, 1, 11, 0, kit.rgb(6, 2, 12) }, 10),
  })
end

Moves.PSYCHO_CUT = {
  name = "PSYCHO CUT", type = "PSYCHIC", power = 70, accuracy = 100, pp = 20,
  category = "physical",
  effect = "HIGH_CRITICAL",
  description = "Blades of psychic power. High critical-hit ratio.",
  standIn = "PSYBEAM",
  install = function(_, load)
    Flight = load("newmoves.Flight")
    Flight.install()
  end,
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
    Walls = load("newmoves.TrickRoomWalls")
    Walls.install()
  end,
  status = function(M) return TrickRoom.use(M) end,
  anim = trickRoom,
}

return Moves
