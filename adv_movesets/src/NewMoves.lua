-- NEW MOVES: moves of the later games, as moves of this one (plan stage 3,
-- docs/dev/new-moves.md has the record's format and the steps).
--
--   src/newmoves/Ids.lua      every new move's number, fixed
--   src/newmoves/<Type>.lua   the records of a type's moves
--   src/newmoves/Rules.lua    what a record does in battle
--   src/newmoves/AnimKit.lua  its animation, from the game's own pieces
--   src/newmoves/Redrawn.lua  the games' moves with a new animation
--   src/newmoves/StandIn.lua  back to Gen 3 moves with NEW MOVES off
--
-- This file reads the records, puts them in the `moves` registry (name,
-- type, power, accuracy, PP, priority, number) and answers the engine's
-- questions about a move that the registry has no field for: its native
-- effect, target and flags, description, contest data and animation.
--
-- The moves are registered with the option off too: a Pokemon that knows
-- one would otherwise stop the game.
local NewMoves = {}

-- Descriptions fit two lines of 28 letters (Emerald, Ruby, Sapphire) and
-- four of 18 (FireRed, LeafGreen).
NewMoves.LINES = { rse = { width = 28, lines = 2 }, frlg = { width = 18, lines = 4 } }

-- pokeemerald include/constants/pokemon.h
local FLAG = { contact = 1, protect = 2, magicCoat = 4, snatch = 8, mirrorMove = 16, kingsRock = 32 }
local TARGET = { selected = 0, random = 4, both = 8, user = 16, foesAndAlly = 32, foesField = 64 }
NewMoves.TARGET = TARGET

-- Every record, by its id, with `id` and `number` filled in.
function NewMoves.collect(load)
  local Ids = load("newmoves.Ids")
  local records, byNumber = {}, {}
  for _, typeName in ipairs(Ids.TYPES) do
    for id, rec in pairs(load("newmoves." .. typeName)) do
      assert(Ids.NUMBER[id], "newmoves/" .. typeName .. ".lua: " .. id .. " has no number in Ids.lua")
      assert(not records[id], "newmoves: " .. id .. " is there twice")
      rec.id, rec.number = id, Ids.NUMBER[id]
      records[id], byNumber[rec.number] = rec, rec
    end
  end
  return { records = records, byNumber = byNumber, numbers = Ids.NUMBER,
    redrawn = load("newmoves.Redrawn") }
end

-- The engine's flags of a record.  An attack can be protected from,
-- mirrored and helped by King's Rock unless `flags` says otherwise; a
-- move on the user can be snatched.
function NewMoves.flagsOf(rec)
  local own = rec.flags or {}
  local attack, onUser = rec.power > 0, rec.target == "user"
  local function has(name, default)
    if own[name] ~= nil then return own[name] end
    return default
  end
  local total = 0
  local function add(name, default) if has(name, default) then total = total + FLAG[name] end end
  add("contact", rec.contact == true)
  add("protect", not onUser and rec.target ~= "foesField")
  add("magicCoat", false)
  add("snatch", onUser and not attack)
  add("mirrorMove", attack)
  add("kingsRock", attack and (rec.effect or "HIT") == "HIT" and not rec.after)
  return total
end

-- `text` in lines of at most `width` letters.
function NewMoves.wrapText(text, width)
  local lines, line = {}, ""
  for word in text:gmatch("%S+") do
    if line ~= "" and #line + 1 + #word > width then lines[#lines + 1] = line; line = "" end
    line = line == "" and word or line .. " " .. word
  end
  if line ~= "" then lines[#lines + 1] = line end
  return lines
end

local function sortedIds(set)
  local ids = {}
  for id in pairs(set.records) do ids[#ids + 1] = id end
  table.sort(ids)
  return ids
end

-- A move's type in this game: a Fairy one is Normal without the type.
function NewMoves.typeOf(rec, hasFairy)
  return rec.type == "FAIRY" and not hasFairy and "NORMAL" or rec.type
end

local function registryRow(rec, moveType)
  return {
    name = rec.name, index = rec.number,
    type = moveType,
    power = rec.power, accuracy = rec.accuracy, pp = rec.pp,
    priority = rec.priority or 0, secondaryChance = rec.chance or 0,
    effect = rec.status and ("ADV_" .. rec.id) or "NO_ADDITIONAL_EFFECT",
  }
end

-- A status move with a rule of its own (`status`) is an effect of the
-- mod's; Rules.lua runs the rule itself.
local function registerEffect(content, rec)
  if not rec.status then return end
  content.move_effects:register("ADV_" .. rec.id, {
    kind = "primary", accuracyChecked = rec.accuracyChecked == true, missText = rec.missText,
    run = function() return { failed = true } end,
  })
end

-- Puts the records in the registries; returns the ones refused.  From then
-- on `set.typeOf(rec)` says the type a move has.
function NewMoves.register(content, set)
  local refused = {}
  local hasFairy = content.type_chart:get("FAIRY") ~= nil
  function set.typeOf(rec) return NewMoves.typeOf(rec, hasFairy) end
  for _, id in ipairs(sortedIds(set)) do
    local rec = set.records[id]
    registerEffect(content, rec)
    local ok, err = content.moves:register(id, registryRow(rec, set.typeOf(rec)))
    if not ok then refused[#refused + 1] = id .. " (" .. tostring(err) .. ")" end
  end
  return refused
end

-- Moves.get builds a new row on every call: the fields the registry does
-- not take are filled in there.
function NewMoves.installRows(env, set)
  env.Patch.wrap(env.Moves, "get", "adv_movesets.newmoves", function(original, ...)
    local row = original(...)
    local rec = set.byNumber[tonumber(row.numId)]
    if not rec then return row end
    row.effect = rec.status and 0 or env.EffectIds[rec.effect or "HIT"]
    row.effectId = env.EffectIds.STATUS_SETUP[row.effect]
    row.target = TARGET[rec.target or "selected"]
    row.flags = NewMoves.flagsOf(rec)
    return row
  end)
end

-- Pokemon.install reads the species tables from the cache again each time a
-- save is entered, and the engine then writes the mods' moves once more:
-- the new names table lacks ours while the move table kept its rows, so it
-- takes their numbers for somebody else's and writes nothing.  Every new
-- move in a level-up list was number 0 after going back to the title and
-- choosing CONTINUE, once a battle had been fought (gen1recomp v0.4.20).
-- Our rows go first; the engine puts them back.
function NewMoves.installReload(env, set)
  env.Patch.wrap(env.Pokemon, "install", "adv_movesets.newmoves", function(original, ...)
    local rows = env.Moves._rom
    if rows then
      for number in pairs(set.byNumber) do rows[number] = nil end
    end
    return original(...)
  end)
end

-- Soundproof's list.
function NewMoves.installTraits(env, set)
  for number, rec in pairs(set.byNumber) do
    if rec.sound then env.Abilities.SOUND_MOVES[number] = true end
  end
end

-- The description, in lines for the game's own box; and the battle's
-- texts, which take a number past the ROM's moves for "a type move".
function NewMoves.installText(env, set)
  for number in pairs(set.byNumber) do
    env.BattleText.MOVES_COUNT = math.max(env.BattleText.MOVES_COUNT, number + 1)
  end
  env.Patch.wrap(env.SummaryData, "moveDescription", "adv_movesets.newmoves", function(original, id, ...)
    local rec = set.byNumber[tonumber(id)]
    if not rec then return original(id, ...) end
    return table.concat(NewMoves.wrapText(rec.description, NewMoves.LINES[env.family()].width), "\n")
  end)
end

-- Contests know a new move as its Gen 3 stand-in.
local function addContestRows(env, set, moves)
  for number, rec in pairs(set.byNumber) do
    if moves[number] == nil then moves[number] = moves[env.numberOf(rec.standIn)] end
  end
end

function NewMoves.installContest(env, set)
  local function fill(pack)
    if type(pack) == "table" and type(pack.moves) == "table" then addContestRows(env, set, pack.moves) end
    return pack
  end
  env.Patch.wrap(env.Kit, "loadLua", "adv_movesets.newmoves", function(original, path, ...)
    local pack = original(path, ...)
    if tostring(path):find("contest_moves.lua", 1, true) then fill(pack) end
    return pack
  end)
  env.Patch.wrap(env.Contest, "data", "adv_movesets.newmoves", function(original, ...)
    return fill(original(...))
  end)
end

-- What a move needs from the engine that no record field covers (Trick
-- Room's order, U-turn's switch): its record's install(env, load).
function NewMoves.installOwn(env, set, load)
  for _, id in ipairs(sortedIds(set)) do
    local rec = set.records[id]
    if rec.install then rec.install(env, load) end
  end
  for _, rec in pairs(set.redrawn) do rec.install(env, load) end
end

-- The animation: built once per game from the ROM's pack.  One that fails
-- to build plays the engine's plain hit (a move of the game, its own), and
-- says so in the log.
function NewMoves.installAnimations(env, set)
  local built, builtFrom = {}, nil
  env.AnimKit.install(env.AnimTasks, env.AnimPal)
  local function build(rec, pack)
    local ok, script = pcall(env.AnimKit.build, rec.anim, function(name)
      return pack.moves[env.numberOf(name)]
    end, pack.labels)
    if ok then return script end
    print("[adv_movesets] " .. rec.id .. "'s animation: " .. tostring(script))
    return false
  end
  env.Patch.wrap(env.Anim, "scriptForMove", "adv_movesets.newmoves", function(original, id, ...)
    local plain = original(id, ...)
    local number, pack = tonumber(id), env.Anim._pack
    local rec = set.byNumber[number] or set.on and set.redrawn[number]
    if not rec or not pack then return plain end
    if builtFrom ~= pack then built, builtFrom = {}, pack end
    if built[id] == nil then built[id] = build(rec, pack) end
    return built[id] or plain
  end)
end

return NewMoves
