-- What each new Psychic move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

local function number(id) return require("src.core.game3.battle.moves").numForName(id) end
local function endOfTurn(t) require("src.core.game3.battle.residuals").runTurn(t.ad) end

function T.PSYCHO_CUT(t)
  local row = require("src.core.game3.battle.moves").get(number("PSYCHO_CUT"))
  t.check(tonumber(row.effect) == require("src.core.game3.battle.effect_ids").HIGH_CRITICAL, "high critical-hit ratio")
end

function T.ZEN_HEADBUTT(t)
  t.use("ZEN_HEADBUTT", { chance = 100 })
  t.check(t.damage > 0 and t.them.flinched, "may make the target flinch")
  t.use("ZEN_HEADBUTT", { chance = 0 })
  t.check(not t.them.flinched, "not always")
end

-- The damage against a target with these stats and stages, without luck.
local function strike(t, defense, spDef, defenseStage, spDefStage)
  local Damage = require("src.core.game3.battle.damage")
  t.them.mon.defense, t.them.mon.spDef = defense, spDef
  t.them.stages.defense, t.them.stages.spDef = defenseStage or 0, spDefStage or 0
  local row = require("src.core.game3.battle.moves").get(number("PSYSTRIKE"))
  return (Damage.base(t.me, t.them, row, { adapter = t.ad, st = t.st }))
end

function T.PSYSTRIKE(t)
  t.use("PSYSTRIKE")
  local even = strike(t, 100, 100)
  t.check(strike(t, 100, 400) == even and strike(t, 100, 100, 0, 6) == even, "Sp. Def and its stages do not count")
  t.check(strike(t, 200, 100) < even * 0.6 and strike(t, 100, 100, 2) < even * 0.6, "Defense and its stages do")
  t.them.ability = 63  -- Marvel Scale
  t.them.status = "BRN"
  t.check(strike(t, 150, 100) < strike(t, 150, 400) * 1.01, "Sp. Def still does not count")
  local scaled = strike(t, 100, 100)
  t.them.status = nil
  t.check(scaled < even * 0.8, "Marvel Scale raises the Defense it strikes")
end

-- Who goes first with these speeds: true for the player's Pokemon.
local function first(t, mySpeed, theirSpeed, myMove)
  local Engine = require("src.core.game3.battle.engine")
  t.me.mon.speed, t.them.mon.speed = mySpeed, theirSpeed
  local plan = Engine.planTurnFromActions(t.st, t.ad, { kind = "move", move = number(myMove or "POUND"), slot = 1 },
    { kind = "move", move = number("POUND"), slot = 1 })
  return plan[1].user == t.me
end

-- What the trainer gives Trick Room, from 100, with these speeds.
local function aiScore(t, theirSpeed, mySpeed)
  local own, scores = t.them.mon.moves, { 100, 100, 100, 100 }
  t.me.mon.speed, t.them.mon.speed = mySpeed, theirSpeed
  t.them.mon.moves = { number("TRICK_ROOM") }
  local Mods = require("src.core.game3.battle.mod_registries")
  Mods.applyLayers(t.st, t.them, t.me, function(low) return low end, scores, {})
  t.them.mon.moves = own
  return scores[1]
end

function T.TRICK_ROOM(t)
  local st = t.st
  st.advTrickRoom = nil
  t.check(first(t, 200, 50) and not first(t, 50, 200), "the faster one first, before")
  t.use("TRICK_ROOM")
  t.check(st.advTrickRoom == 5, "five turns")
  t.check(table.concat(t.lines, " "):find("twisted", 1, true) ~= nil, "its text")
  t.check(first(t, 50, 200) and not first(t, 200, 50), "the slower one first")
  t.check(first(t, 200, 50, "QUICK_ATTACK"), "priority still counts")
  t.use("TRICK_ROOM")
  t.check(not st.advTrickRoom and first(t, 200, 50), "a second one ends it")
  t.use("TRICK_ROOM")
  for _ = 1, 4 do endOfTurn(t) end
  t.check(st.advTrickRoom == 1 and first(t, 50, 200), "still there after four turns")
  endOfTurn(t)
  t.check(not st.advTrickRoom and first(t, 200, 50), "gone after the fifth")
  t.check(aiScore(t, 50, 200) > 100 and aiScore(t, 200, 50) < 90, "a trainer uses it only as the slower one")
end

return T
