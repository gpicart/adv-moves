-- BAG SPACE (docs/dev/items-plan.md): every pocket of the bag holds any
-- number of different items.  How many of one item a place holds stays as
-- in each game.  The engine fills the sizes in when it takes up a game's
-- profile, so they are set again after it.
local BagSpace = {}

BagSpace.PLACES = 9999   -- more than there are items

local function open(ItemsData)
  for pocket in pairs(ItemsData.CAPACITY) do ItemsData.CAPACITY[pocket] = BagSpace.PLACES end
end

function BagSpace.install(ItemsData, Patch)
  Patch.wrap(ItemsData, "applyProfile", "adv_moves.bag", function(original, ...)
    local bag = original(...)
    open(ItemsData)
    return bag
  end)
  open(ItemsData)
end

return BagSpace
