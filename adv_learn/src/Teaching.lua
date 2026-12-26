-- Teaching moves without running out (plan stage 2, PR 9): TMs that are
-- not used up, tutors that teach again, and RELEARN in the party menu.
-- Each has its own option, asked on every call, so a change works at once.
local Teaching = {}

-- REUSABLE TMS.  The cart takes the TM out of the bag right after it
-- writes "learned <move> from a TM" in the quest log, on every path (bag,
-- party menu, with or without a move forgotten).  So the log's event arms
-- the guard and the very next removal of one TM is skipped; tossing,
-- selling and giving never pass by that event.
-- `env`: QuestLog (quest_log_recorder), Bag, ItemsData, Patch, on().
function Teaching.installTms(env)
  local armed = false
  env.Patch.wrap(env.QuestLog, "event", "adv_learn.tm", function(original, session, name, ...)
    armed = name == "MonLearnedMoveFromTM" and env.on()
    return original(session, name, ...)
  end)
  env.Patch.wrap(env.Bag, "remove", "adv_learn.tm", function(original, bag, id, qty, ...)
    local keep = armed
    armed = false
    if keep and tonumber(qty) == 1 and env.ItemsData.isTm(id) and not env.ItemsData.isHm(id) then
      return true
    end
    return original(bag, id, qty, ...)
  end)
end

-- REUSABLE TUTORS.  A tutor's script sets a flag once it has taught and
-- asks it before offering.  The flag is still written, but reads as unset,
-- so a save where a tutor already taught works too, and turning the option
-- off gives the cart's answer back.
Teaching.TUTOR_FLAGS = {
  "^FLAG_TUTOR_",               -- FireRed and LeafGreen
  "^FLAG_LEARNED_ALL_MOVES_AT_CAPE_BRINK$",
  "^FLAG_MOVE_TUTOR_TAUGHT_",   -- Emerald
}

-- {flag number = true} out of a game's {name = number}.  `flagOf(name)`: the
-- number in the save, for a region whose flags are not numbered as in its game.
function Teaching.tutorFlags(byName, flagOf)
  local out = {}
  for name, id in pairs(byName or {}) do
    for _, pattern in ipairs(Teaching.TUTOR_FLAGS) do
      if tostring(name):find(pattern) then out[flagOf and flagOf(name) or tonumber(id)] = true end
    end
  end
  return out
end

-- `env`: Flags (scripting.flags), Patch, flags() -> the set above, on().
function Teaching.installTutors(env)
  env.Patch.wrap(env.Flags, "getFlag", "adv_learn.tutors", function(original, store, ctx, id, ...)
    if env.on() then
      local n = tonumber(id) or (type(id) == "string" and env.Flags.IDS and env.Flags.IDS[id])
      if n and env.flags()[n] then return false end
    end
    return original(store, ctx, id, ...)
  end)
end

-- RELEARN: a row in the party menu's submenu, before CANCEL, that opens
-- the game's own move relearner on that Pokemon, free.  Not in battle, not
-- for an Egg, not when there is nothing to remember, and not when the
-- submenu has no room for another row.
Teaching.MAX_ROWS = 9

-- The hook hands mods a copy of the Pokemon, and a move taught to a copy
-- is lost, so env.current() gives the party's own.
-- `env`: MoveLearn, on(), current() -> mon, open(mon).
function Teaching.canRelearn(env, rows, ctx)
  if not env.on() or (ctx and ctx.battle) or #rows >= Teaching.MAX_ROWS then return false end
  local mon = env.current()
  return mon ~= nil and env.MoveLearn.countRelearnableMoves(mon) > 0
end

function Teaching.relearnRows(env, rows, ctx)
  if not Teaching.canRelearn(env, rows, ctx) then return rows end
  local row = { label = "RELEARN", onSelect = function() env.open(env.current()) end }
  local out, placed = {}, false
  for _, r in ipairs(rows) do
    if r.action == "CANCEL" and not placed then out[#out + 1] = row; placed = true end
    out[#out + 1] = r
  end
  if not placed then out[#out + 1] = row end
  return out
end

-- The relearner screen of each game, and the one it is built on if another.
Teaching.SCREEN = {
  emerald = "src.ui.game3.rse.move_relearner",
  ruby = "src.ui.game3.rs.move_relearner",
  sapphire = "src.ui.game3.rs.move_relearner",
  firered = "src.ui.game3.move_relearner",
  leafgreen = "src.ui.game3.move_relearner",
}

Teaching.BASE = {
  ruby = "src.ui.game3.rse.move_relearner",
  sapphire = "src.ui.game3.rse.move_relearner",
}

-- What the row's relearner calls when it is left; it also says that the
-- relearner on screen is the row's, and not a person's in the game.
local function leaveRow() end

-- Opens the relearner without its "Give up trying to teach?" question: B and
-- CANCEL go straight back to the party menu.
-- `env`: Patch, Screen (what menus open), Base (the table with the engine's
-- giveUpPrompt and finish: Ruby and Sapphire's screen borrows Emerald's).
function Teaching.openRelearner(env, mon, session)
  env.Patch.wrap(env.Base, "giveUpPrompt", "adv_learn.relearn", function(original, ...)
    if env.Base._onDone == leaveRow then return env.Base.finish(false) end
    return original(...)
  end)
  env.Screen.show(mon, { session = session, onDone = leaveRow })
end

return Teaching
