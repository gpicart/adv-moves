-- What each new Dark move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.NIGHT_SLASH(t)
  local crits = 0
  for _ = 1, 200 do
    t.use("NIGHT_SLASH")
    if table.concat(t.lines, " "):lower():find("critical", 1, true) then crits = crits + 1 end
  end
  -- 1 in 8 against 1 in 16: 25 of 200 on average against 12.
  t.check(crits >= 12 and crits <= 45, crits .. " critical hits in 200")
end

-- The turn's plan, as the engine keeps it, with the target's action.
local function plan(t, action)
  action.battler, action.user = 1, t.them
  t.st.turnActions = { { battler = 0, user = t.me, kind = "move", move = "SUCKER_PUNCH" }, action }
end

function T.SUCKER_PUNCH(t)
  local Moves = require("src.core.game3.battle.moves")
  local before = t.st.turnActions
  local function works() return t.use("SUCKER_PUNCH") > 0 end
  t.them.expMovedThisTurn = nil
  plan(t, { kind = "move", move = Moves.numForName("TACKLE") })
  t.check(works(), "hits a foe about to attack")
  t.them.expMovedThisTurn = true
  t.check(not works(), "fails if the foe has moved")
  t.them.expMovedThisTurn = nil
  plan(t, { kind = "move", move = Moves.numForName("GROWL") })
  t.check(not works() and table.concat(t.lines, " "):find("failed", 1, true), "fails on a status move")
  plan(t, { kind = "switch" })
  t.check(not works(), "fails on a switch")
  t.st.turnActions = before
end

function T.SNARL(t)
  t.use("SNARL")
  t.check(t.stage(t.them, "spAtk") == -1, "always lowers Sp. Atk")
  t.them.ability = 43  -- Soundproof
  t.use("SNARL")
  t.check(t.damage == 0 and t.stage(t.them, "spAtk") == 0, "Soundproof stops it")
end

function T.DARK_PULSE(t)
  t.them.expMovedThisTurn = nil  -- one that already moved does not flinch
  t.use("DARK_PULSE", { chance = 100 })
  t.check(t.them.flinched, "makes the foe flinch")
end

function T.NASTY_PLOT(t)
  t.use("NASTY_PLOT")
  t.check(t.stage(t.me, "spAtk") == 2 and t.stage(t.me, "attack") == 0, "Sp. Atk up two stages")
end

-- The damage of a hit that is not critical.
local function plainHit(t, id, opts)
  for _ = 1, 50 do
    t.ad:setHp(t.them, 999)
    local damage = t.use(id, opts)
    if not table.concat(t.lines, " "):lower():find("critical", 1, true) then return damage end
  end
end

function T.FOUL_PLAY(t)
  local plain = plainHit(t, "FOUL_PLAY")
  t.them.mon.attack, t.me.mon.attack = 300, 10
  local strong = plainHit(t, "FOUL_PLAY", { keep = true })
  t.check(strong > plain * 2, ("the foe's Attack counts: %d, plain %d"):format(strong, plain))
  t.use("FOUL_PLAY")
  t.them.stages.attack, t.me.stages.attack = 2, -6
  local raised = plainHit(t, "FOUL_PLAY", { keep = true })
  t.check(raised > plain * 1.5, ("and its stages: %d"):format(raised))
end

function T.HONE_CLAWS(t)
  t.use("HONE_CLAWS")
  t.check(t.stage(t.me, "attack") == 1 and t.stage(t.me, "accuracy") == 1, "Attack and accuracy up")
  t.me.stages.attack, t.me.stages.accuracy = 6, 6
  t.use("HONE_CLAWS", { keep = true })
  t.check(table.concat(t.lines, " "):find("failed", 1, true), "fails with both at the top")
end

return T
