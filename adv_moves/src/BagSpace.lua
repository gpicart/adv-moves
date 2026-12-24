-- BAG SPACE (docs/dev/items-plan.md): every pocket of the bag holds any
-- number of different items.  How many of one item a place holds stays as
-- in each game.  The engine fills the sizes in when it takes up a game's
-- profile, so they are set again after it.
local BagSpace = {}

BagSpace.PLACES = 9999   -- more than there are items

-- resize(sizes): changes the table of sizes, now and after each profile.
local function resized(ItemsData, Patch, resize)
  Patch.wrap(ItemsData, "applyProfile", "adv_moves.bag", function(original, ...)
    local bag = original(...)
    resize(ItemsData.CAPACITY)
    return bag
  end)
  resize(ItemsData.CAPACITY)
end

function BagSpace.install(ItemsData, Patch)
  resized(ItemsData, Patch, function(sizes)
    for pocket in pairs(sizes) do sizes[pocket] = BagSpace.PLACES end
  end)
end

-- BAG SPACE on ORIGINAL: the TM pocket still needs a place for each of the
-- new TMs, as the games gave it one for each of theirs.
function BagSpace.installTms(ItemsData, Patch, count)
  local base
  resized(ItemsData, Patch, function(sizes)
    if sizes.TM_CASE ~= base then base = (sizes.TM_CASE or 0) + count end
    sizes.TM_CASE = base
  end)
end

return BagSpace
