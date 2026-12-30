-- The party menu the two items open, over the bag: it marks who the item
-- does nothing to, as the games do with an evolution stone.
local Picker = {}

local TAG = "adv_items.abilities"

-- env = { PartyMenu, ItemsData, Evolution, Patch, session(), rows (by
--         number), able(row, mon) }
-- Returns open(row, done): done(mon), or done(nil) for CANCEL.
function Picker.install(env)
  local open = nil  -- the item the menu is open for
  local function isOpenFor(item) return open and tonumber(item) == open.number and env.PartyMenu.isOpen() end
  env.Patch.wrap(env.ItemsData, "fieldUseKind", TAG, function(original, item)
    if isOpenFor(item) then return "evo" end
    return original(item)
  end)
  env.Patch.wrap(env.Evolution, "itemCheck", TAG, function(original, mon, item, ...)
    if isOpenFor(item) then return env.able(open, mon) end
    return original(mon, item, ...)
  end)
  return function(row, done)
    local session = env.session()
    open = row
    env.PartyMenu.show(session.party, nil, { mode = "use", session = session, item = row.number,
      onSelect = function(place) done(session.party[tonumber(place) or 0]) end,
      onClose = function() open = nil end })
  end
end

return Picker
