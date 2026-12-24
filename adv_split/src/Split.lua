-- The split itself: while a move is being worked out, the engine's
-- "is this physical?" answers that move's own category.
--
-- The Gen 3 battle engine asks one function, Types.isPhysical(typeId)
-- (src/core/game3/battle/types.lua), everywhere it needs the category:
-- which Attack and Defense the formula uses with their stages, burn,
-- Reflect or Light Screen, which stat a type-boosting item raises
-- (Damage.base), the hit record Counter and Mirror Coat read
-- (Hit.dealDamage), Hustle's accuracy (the move's accuracy check).  It
-- only gets the type, so this file keeps a stack of the moves being worked
-- out and answers for the top one:
--
--   * Engine.resolveMove opens a scope for the whole move (and a move it
--     calls, Metronome or Sleep Talk, opens its own inside);
--   * Damage.calc and Damage.base open one for the move they are handed,
--     which covers the AI's damage estimates too; a move with no number
--     (confusion's self-hit, a stand-in) opens an EMPTY scope, so the
--     engine answers by type as always;
--   * Hit.dealDamage, when the caller already worked out `physical` by
--     type, gets the move's own answer instead.
--
-- A move the table does not list (Categories.of gives nil) opens an empty
-- scope: the engine's answer stands, a mod's type overlay included.  The
-- SPLIT option is read on every call; off, every scope is empty.
local Split = {}

-- env = { Types, Damage, Hit, Engine, Moves, Categories, Patch, enabled }
function Split.install(env)
  local Types, Categories = env.Types, env.Categories
  local enabled = env.enabled or function() return true end
  local stack = {}   -- "physical", "special" or false (no answer of ours)

  -- The move's number from whatever the engine hands over: a move row
  -- (numId), a number, or a name.
  local function numberOf(move)
    if type(move) == "table" then
      if move.numId ~= nil then return tonumber(move.numId) end
      move = move.id or move.move or move.moveId or move.num
    end
    if type(move) == "number" then return move end
    if type(move) == "string" and env.Moves and env.Moves.numForName then
      local ok, num = pcall(env.Moves.numForName, env.Moves.normalizeId and env.Moves.normalizeId(move) or move)
      if ok then return tonumber(num) end
    end
    return nil
  end

  -- The category this mod answers for a move, or false.
  local function answer(move)
    if not enabled() then return false end
    local num = numberOf(move)
    local cat = num and Categories.of(num)
    if cat == "physical" or cat == "special" then return cat end
    return false
  end
  Split.answer = answer

  local function scoped(move, fn, ...)
    stack[#stack + 1] = answer(move)
    local depth = #stack
    local results = { pcall(fn, ...) }
    -- Whatever happened inside, the stack goes back to where it was.
    for i = #stack, depth, -1 do stack[i] = nil end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, table.maxn(results))
  end

  local Patch = env.Patch
  Patch.wrap(Types, "isPhysical", "adv_split.scope", function(original, typeId)
    local top = stack[#stack]
    if top then return top == "physical" end
    return original(typeId)
  end)
  Patch.wrap(env.Damage, "calc", "adv_split.scope", function(original, attacker, defender, moveId, opts)
    return scoped(moveId, original, attacker, defender, moveId, opts)
  end)
  Patch.wrap(env.Damage, "base", "adv_split.scope", function(original, attacker, defender, move, opts)
    return scoped(move, original, attacker, defender, move, opts)
  end)
  Patch.wrap(env.Engine, "resolveMove", "adv_split.scope", function(original, user, target, moveId, ...)
    return scoped(moveId, original, user, target, moveId, ...)
  end)
  Patch.wrap(env.Hit, "dealDamage", "adv_split.record", function(original, M, dmg, info)
    local cat = M and answer(M.move)
    if cat then
      local own = {}
      for k, v in pairs(info or {}) do own[k] = v end
      own.physical = cat == "physical"
      info = own
    end
    return scoped(M and M.move, original, M, dmg, info)
  end)
  -- What other mods and screens read about a move (Moves.get builds a new
  -- row on every call, so changing it touches nothing else).
  if env.Moves then
    Patch.wrap(env.Moves, "get", "adv_split.view", function(original, ...)
      local row = original(...)
      if type(row) == "table" and row.category ~= "status" then
        local cat = answer(row)
        if cat then row.category = cat end
      end
      return row
    end)
  end

  Split.depth = function() return #stack end
  return Split
end

return Split
