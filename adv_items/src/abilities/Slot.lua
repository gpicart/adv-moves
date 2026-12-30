-- Which ability a Pokemon has out, and what the two items do to it.
--
-- The game's own field (`mon.ability`) always holds one of its Gen 3
-- abilities; a mark of ours (`mon.advHidden`) says the hidden one is out.
-- So the save loads without the mod, with the ordinary ability.  The mark
-- goes with the Pokemon when it evolves, into its new species' hidden one.
-- `mon.advSecond` does the same for a second ability that only the later
-- games gave its species (Second.lua).
local Slot = {}
Slot.__index = Slot

Slot.WHY = { ONE = "one", HIDDEN = "hidden", NONE = "none" }

-- Which ability each species has in a table such as Hidden.lua's.
local function bySpecies(rows, numberOf)
  local out = {}
  for key, species in pairs(rows) do
    for _, id in ipairs(species) do out[id] = assert(numberOf[key], key) end
  end
  return out
end

-- env = { hidden (Hidden.lua), second (Second.lua), abilityById (the
--         engine's names), abilities(species), speciesOf(mon) }
function Slot.new(env)
  local numberOf = {}
  for number, key in pairs(env.abilityById) do numberOf[key] = number end
  return setmetatable({ env = env, hiddenOf = bySpecies(env.hidden, numberOf),
    secondOf = bySpecies(env.second, numberOf) }, Slot)
end

-- The hidden ability a Pokemon has out, by number; nil with an ordinary one.
function Slot:hidden(mon)
  return mon.advHidden and self.hiddenOf[self.env.speciesOf(mon)] or nil
end

-- The one of the later games it has out, hidden or not; nil with one of the
-- game's own.
function Slot:later(mon)
  return self:hidden(mon) or mon.advSecond and self.secondOf[self.env.speciesOf(mon)] or nil
end

-- With the hidden one put away.
local function ordinary(self, mon)
  return mon.advSecond and self.secondOf[self.env.speciesOf(mon)] or tonumber(mon.ability or mon.abilityId)
end

-- What it has out, by number; nil when the game has not decided yet.
function Slot:of(mon)
  return self:hidden(mon) or ordinary(self, mon)
end

-- The other of its two abilities in the game and its place (0 or 1), or nil.
local function otherOf(self, mon)
  local pair = self.env.abilities(self.env.speciesOf(mon))
  local first, second = tonumber(pair[1]) or 0, tonumber(pair[2]) or 0
  if second == 0 or first == second then return nil end
  if tonumber(mon.ability or mon.abilityId) == second then return first, 0 end
  return second, 1
end

-- The ability the Capsule would give, or nil and why not.
function Slot:capsuleGives(mon)
  if self:hidden(mon) then return nil, Slot.WHY.HIDDEN end
  local other = otherOf(self, mon)
  if other then return other end
  local second = self.secondOf[self.env.speciesOf(mon)]
  if not second then return nil, Slot.WHY.ONE end
  return mon.advSecond and tonumber(mon.ability or mon.abilityId) or second
end

function Slot:useCapsule(mon)
  local other, place = otherOf(self, mon)
  if not other then
    mon.advSecond = not mon.advSecond or nil
    return
  end
  mon.ability, mon.abilityId, mon.abilityNum = other, other, place
end

-- The ability the Patch would give: the hidden one or, with it out, the
-- ordinary one the Pokemon had.
function Slot:patchGives(mon)
  local hidden = self.hiddenOf[self.env.speciesOf(mon)]
  if not hidden then return nil, Slot.WHY.NONE end
  return mon.advHidden and ordinary(self, mon) or hidden
end

-- The abilities of the later games a species can have, by name and with the
-- mark of each.
function Slot:laterOf(species)
  local out, names = {}, self.env.abilityById
  if self.hiddenOf[species] then out[names[self.hiddenOf[species]]] = "advHidden" end
  if self.secondOf[species] then out[names[self.secondOf[species]]] = "advSecond" end
  return out
end

-- Gives a Pokemon, or a trainer's row, one of those by name.  False, and it
-- stays as it was, when its species does not have it.
function Slot:give(mon, species, name)
  local mark = self:laterOf(species)[name]
  if not mark then return false end
  mon.advHidden, mon.advSecond = nil, nil
  mon[mark] = true
  return true
end

function Slot.usePatch(_, mon)
  mon.advHidden = not mon.advHidden or nil
end

return Slot
