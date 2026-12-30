-- What the second clerk sells (docs/dev/items-2-plan.md, "The shop"): four
-- lists that grow with the badges, and what the games' own items on them
-- cost.
local ShopStock = {}

-- Items are Gen 3 numbers, the same in the five games.  An item is on sale
-- from three badges unless FROM says more.
ShopStock.LISTS = {
  { label = "BATTLE ITEMS", items = {
    700, 701, 702, 703, 186, 704, 705, 706, 707, 708, 709,         -- Muscle Band to Rocky Helmet
    200, 219, 198, 180,                                            -- Leftovers, Shell Bell, Scope Lens, White Herb
    711, 712, 713, 714, 715, 716, 717, 718, 719, 720, 721, 722, -- Air Balloon to Wide Lens
    745, 746 } },                                                  -- Ability Capsule and Patch
  { label = "TYPE ITEMS", items = {
    217, 215, 209, 208, 205, 212, 207, 211, 203, 210, 214, 188, 204, 213, 216, 206, 199, 710 } },
  { label = "BERRIES", items = {
    723, 724, 725, 726, 727, 728, 729, 730, 731, 732, 733, 734, 735, 736, 737, 738, 739, 740,
    141, 170, 168, 171 } },                                        -- Lum, Salac, Liechi, Petaya
  { label = "POKé BALLS", items = {
    6, 7, 8, 9, 10, 11, 12,
    741, 742, 743, 744 } },                                        -- Quick, Dusk, Heal, Dream
}

-- Badges needed = the items that come with them.
local LATER = {
  [4] = { 198, 715, 716, 717, 718, 719, 720 },
  [5] = { 723, 724, 725, 726, 727, 728, 729, 730, 731, 732, 733, 734, 735, 736, 737, 738, 739, 740, 741 },
  [6] = { 186, 704, 705, 703, 708, 702, 707, 709, 744, 745 },
  [7] = { 711, 712, 713, 714, 170, 168, 171 },
}
ShopStock.FROM = {}
for badges, items in pairs(LATER) do
  for _, item in ipairs(items) do ShopStock.FROM[item] = badges end
end

-- Fairy Feather and Roseli Berry: only in a game with that type.
local FAIRY_ONLY = { [710] = true, [740] = true }

-- Ability Patch: once the player has won a League.
local AFTER_LEAGUE = { [746] = true }

-- What list `index` has with so many badges, and after a League or before.
function ShopStock.items(index, badges, fairy, champion)
  local list = {}
  for _, item in ipairs(ShopStock.LISTS[index].items) do
    if badges >= (ShopStock.FROM[item] or 0) and (fairy or not FAIRY_ONLY[item])
        and (champion or not AFTER_LEAGUE[item]) then
      list[#list + 1] = item
    end
  end
  return list
end

-- The game's own price for a Choice Band is 100: the old items on the lists
-- cost what the new ones do.  The Berries stay cheap, as a battle uses them
-- up for good; the balls keep the game's prices.
local PRICES = {
  [4000] = { 186, 200, 219, 198 },
  [1000] = { 180, 217, 215, 209, 208, 205, 212, 207, 211, 203, 210, 214, 188, 204, 213, 216, 206, 199 },
  [200] = { 141, 170, 168, 171 },
}

-- Returns the numbers the game lacks.
function ShopStock.setPrices(content)
  local names, missing = {}, {}
  for id, rec in content.items:each() do
    if rec.index then names[rec.index] = id end
  end
  for price, items in pairs(PRICES) do
    for _, item in ipairs(items) do
      if names[item] then content.items:patch(names[item], { price = price })
      else missing[#missing + 1] = tostring(item) end
    end
  end
  return missing
end

return ShopStock
