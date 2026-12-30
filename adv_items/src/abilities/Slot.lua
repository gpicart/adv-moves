-- Which ability a Pokemon has out, and what the two items do to it.
--
-- The game's own field (`mon.ability`) always holds one of its Gen 3
-- abilities; a mark of ours (`mon.advHidden`) says the hidden one is out.
-- So the save loads without the mod, with the ordinary ability.  The mark
-- goes with the Pokemon when it evolves, into its new species' hidden one.
local Slot = {}
Slot.__index = Slot

Slot.WHY = { ONE = "one", HIDDEN = "hidden", NONE = "none" }

-- env = { hidden (Hidden.lua), abilityById (the engine's names),
--         abilities(species), speciesOf(mon) }
function Slot.new(env)
  local numberOf, hiddenOf = {}, {}
  for number, key in pairs(env.abilityById) do numberOf[key] = number end
  for key, species in pairs(env.hidden) do
    for _, id in ipairs(species) do hiddenOf[id] = assert(numberOf[key], key) end
  end
  return setmetatable({ env = env, hiddenOf = hiddenOf }, Slot)
end

-- The hidden ability a Pokemon has out, by number; nil with an ordinary one.
function Slot:hidden(mon)
  return mon.advHidden and self.hiddenOf[self.env.speciesOf(mon)] or nil
end

-- What it has out, by number; nil when the game has not decided yet.
function Slot:of(mon)
  return self:hidden(mon) or tonumber(mon.ability or mon.abilityId)
end

-- The other of its two ordinary abilities and its place (0 or 1), or nil.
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
  if not other then return nil, Slot.WHY.ONE end
  return other
end

function Slot:useCapsule(mon)
  local other, place = otherOf(self, mon)
  mon.ability, mon.abilityId, mon.abilityNum = other, other, place
end

-- The ability the Patch would give: the hidden one or, with it out, the
-- ordinary one the Pokemon had.
function Slot:patchGives(mon)
  local hidden = self.hiddenOf[self.env.speciesOf(mon)]
  if not hidden then return nil, Slot.WHY.NONE end
  return mon.advHidden and tonumber(mon.ability or mon.abilityId) or hidden
end

function Slot.usePatch(_, mon)
  mon.advHidden = not mon.advHidden or nil
end

return Slot
