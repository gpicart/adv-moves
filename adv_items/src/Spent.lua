-- The held items that are used up in a battle and back on their holder
-- after it (docs/dev/items-2-plan.md): Focus Sash, Power Herb,
-- Weakness Policy and Air Balloon.
--
-- The Pokemon keeps the item in its party, and `spent` remembers that this
-- battle's copy used it: it comes back in without one, and the battle's end
-- finds the item where it was.
local Spent = {}

-- env = { State, Secondary, Patch }.  Returns use(ad, battler, gone), which
-- takes the held item from a battler until the battle is over.  With `gone`
-- Recycle does not find it.
function Spent.install(env)
  local spent = setmetatable({}, { __mode = "k" })  -- party Pokemon -> the item it used
  env.Patch.wrap(env.State, "makeBattler", "adv_items.spent", function(original, mon, ...)
    local battler = original(mon, ...)
    if mon and spent[mon] and battler.item == spent[mon] then battler.item = 0 end
    return battler
  end)
  -- Recycle and Trick write the party's item: one that comes this way is
  -- good for another use.
  env.Patch.wrap(env.Secondary, "persistItem", "adv_items.spent", function(original, battler, item)
    local mon = env.State.partyMon(battler)
    if mon then spent[mon] = nil end
    return original(battler, item)
  end)
  return function(ad, battler, gone)
    local item, side, mon = battler.item, ad:ownSide(battler), env.State.partyMon(battler)
    if not gone then
      battler.expUsedHeldItem = item
      if side then side.expUsedHeldItem = item end
    end
    battler.item = 0
    if mon then spent[mon] = item end
  end
end

return Spent
