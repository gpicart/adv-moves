-- The six stats, in the order the screens show them, and how a change is
-- put into a Pokemon.
local Stats = {}

Stats.ROWS = {
  { key = "hp", label = "HP", stat = "maxHp" },
  { key = "atk", label = "ATTACK", stat = "attack" },
  { key = "def", label = "DEFENSE", stat = "defense" },
  { key = "spa", label = "SP. ATK", stat = "spAtk" },
  { key = "spd", label = "SP. DEF", stat = "spDef" },
  { key = "spe", label = "SPEED", stat = "speed" },
}

-- In the order the game counts natures in: number = 5 * up + down.
local NATURE_ORDER = { "atk", "def", "spe", "spa", "spd" }

-- The stats a nature raises and lowers, or nothing for the neutral ones.
function Stats.ofNature(nature)
  local up, down = math.floor(nature / 5), nature % 5
  if up == down then return nil end
  return NATURE_ORDER[up + 1], NATURE_ORDER[down + 1]
end

function Stats.copy(values)
  local copy = {}
  for _, row in ipairs(Stats.ROWS) do copy[row.key] = tonumber(values and values[row.key]) or 0 end
  return copy
end

-- How many of the six are different.
function Stats.changes(a, b)
  local count = 0
  for _, row in ipairs(Stats.ROWS) do
    if a[row.key] ~= b[row.key] then count = count + 1 end
  end
  return count
end

function Stats.total(values)
  local sum = 0
  for _, row in ipairs(Stats.ROWS) do sum = sum + values[row.key] end
  return sum
end

-- Works a Pokemon's stats out again after `change()`.  The HP it had lost
-- stays lost, as with a vitamin; one that has fainted stays fainted, and no
-- other faints.
function Stats.rework(Pokemon, mon, change)
  local hp, lost = tonumber(mon.hp) or 0, (tonumber(mon.maxHp) or 0) - (tonumber(mon.hp) or 0)
  change()
  Pokemon.applyStats(mon)
  mon.hp = hp > 0 and math.max(1, math.min(mon.maxHp, mon.maxHp - lost)) or 0
end

return Stats
