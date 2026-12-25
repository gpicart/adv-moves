-- NEW MOVES off: every new move a Pokemon of the save knows turns into its
-- record's Gen 3 stand-in as the save is loaded.  It is also the way to
-- take the mod out: turn NEW MOVES off, load, save, then remove the mod.
local StandIn = {}

-- fn(mon) for the party, the boxes and the Day-Care.
function StandIn.eachMon(session, dayCare, fn)
  local function visit(list)
    for _, mon in pairs(type(list) == "table" and list or {}) do
      if type(mon) == "table" and type(mon.moves) == "table" then fn(mon) end
    end
  end
  visit(session.party)
  for _, box in pairs(session.storage and session.storage.boxes or {}) do
    visit(type(box) == "table" and box.mons)
  end
  visit(dayCare)
end

local function idOf(entry)
  if type(entry) == "table" then return tonumber(entry.id or entry.move) end
  return tonumber(entry)
end

local function knows(mon, number)
  for i = 1, 4 do if idOf(mon.moves[i]) == number then return true end end
  return false
end

-- Takes slot i out, the later ones moving up.
local function forget(mon, i)
  for _, list in ipairs({ mon.moves, mon.pp or {}, mon.maxPp or {} }) do
    for k = i, 4 do list[k] = list[k + 1] end
  end
end

local function put(mon, i, number, maxPp)
  local entry = mon.moves[i]
  if type(entry) == "table" then
    if entry.id ~= nil then entry.id = number end
    if entry.move ~= nil then entry.move = number end
    entry.pp, entry.maxPp = math.min(tonumber(entry.pp) or maxPp, maxPp), entry.maxPp and maxPp
  else
    mon.moves[i] = number
  end
  if mon.pp then mon.pp[i] = math.min(tonumber(mon.pp[i]) or maxPp, maxPp) end
  if mon.maxPp then mon.maxPp[i] = maxPp end
end

-- Turns one Pokemon's new moves back; returns how many.  A stand-in it
-- already knows leaves the slot empty instead (never the last move).
function StandIn.convert(mon, standInOf, ppOf)
  local count = 0
  for i = 4, 1, -1 do
    local number = standInOf(idOf(mon.moves[i]))
    if number then
      count = count + 1
      if knows(mon, number) then forget(mon, i) else put(mon, i, number, ppOf(number)) end
    end
  end
  return count
end

-- env = { Game3, Patch, dayCare(session) -> list, standInOf, ppOf }
function StandIn.install(env)
  env.Patch.wrap(env.Game3, "adoptSave", "adv_movesets.standin", function(original, game, session, ...)
    if type(session) == "table" then
      local count = 0
      StandIn.eachMon(session, env.dayCare(session), function(mon)
        count = count + StandIn.convert(mon, env.standInOf, env.ppOf)
      end)
      if count > 0 then print("[adv_movesets] NEW MOVES off: " .. count .. " moves turned back") end
    end
    return original(game, session, ...)
  end)
end

return StandIn
