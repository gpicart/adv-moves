-- ITEM DATA: the numbers the later games give two kinds of Gen 3 held
-- items.  A held Sitrus Berry heals a quarter of the holder's HP (30 HP in
-- Gen 3), and the items that raise one type's moves give 20% (10%, and Sea
-- Incense 5%).  From the bag, a Sitrus Berry stays as it was.
local ItemData = {}

local TYPE_ITEM_PERCENT = 20

-- The held_item.trigger hook: `c` is the engine's question, `effect` and
-- `parameter` what it would answer.  Returns the parameter to use.
function ItemData.parameter(c, effect, parameter)
  if type(effect) ~= "string" then return parameter end
  if effect:match("^HELD_.+_BOOST$") then
    return math.max(TYPE_ITEM_PERCENT, tonumber(parameter) or 0)
  end
  if c.item == "SITRUS_BERRY" and effect == "HELD_BERRY" then
    local maxHp = tonumber(c.mon and c.mon.maxHp)
    if maxHp then return math.max(1, math.floor(maxHp / 4)) end
  end
  return parameter
end

function ItemData.install(hooks, on)
  hooks:wrap("held_item.trigger", function(next, c)
    local effect, parameter = next(c)
    if not on() then return effect, parameter end
    return effect, ItemData.parameter(c, effect, parameter)
  end)
end

return ItemData
