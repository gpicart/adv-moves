-- A trainer's Pokemon with one of the abilities of the later games, for the
-- mods that write trainers' teams.
--
-- The mark (Slot.lua) goes on the trainer's row.  The engine builds the
-- battle's Pokemon out of the fields it knows, so the marks are carried over
-- by place, before anybody comes in.
local TrainerRows = {}

local TAG = "adv_items.trainer_rows"
local MARKS = { "advHidden", "advSecond" }

local function carry(row, mon)
  if not (row and mon) then return end
  for _, mark in ipairs(MARKS) do mon[mark] = row[mark] end
end

-- The rows of a trainer's team; nil for a wild Pokemon, a link battle and a
-- party that comes built already.
local function rowsOf(opts)
  local foe = opts and opts.foe
  if type(foe) ~= "table" or opts.wild or opts.link or foe.link or opts.foeParty then return nil end
  return foe.party
end

-- env = { Battle (battle/init), State, Patch }
function TrainerRows.install(env)
  local rows
  env.Patch.wrap(env.Battle, "start", TAG, function(original, opts, ...)
    rows = rowsOf(opts)
    local started, why = original(opts, ...)
    rows = nil
    return started, why
  end)
  env.Patch.wrap(env.State, "new", TAG, function(original, opts, ...)
    for i, mon in ipairs(rows and opts.foeParty or {}) do carry(rows[i], mon) end
    -- Who comes in first is a Pokemon apart from the party's.
    if rows then carry(rows[1], opts.foeMon) end
    return original(opts, ...)
  end)
end

return TrainerRows
