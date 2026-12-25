-- BAG SPACE (docs/dev/items-plan.md): every pocket of the bag holds any
-- number of different items.  How many of one item a place holds stays as
-- in each game.  The engine fills the sizes in when it takes up a game's
-- profile, so they are set again after it.
local BagSpace = {}

BagSpace.PLACES = 9999   -- more than there are items

function BagSpace.install(ItemsData, Patch)
  local function resize()
    for pocket in pairs(ItemsData.CAPACITY) do ItemsData.CAPACITY[pocket] = BagSpace.PLACES end
  end
  Patch.wrap(ItemsData, "applyProfile", "adv_items.bag", function(original, ...)
    local bag = original(...)
    resize()
    return bag
  end)
  resize()
end

return BagSpace
