-- ABILITY CAP and ABILITYPATCH: used from the bag on a Pokemon of the party,
-- which tells the ability it would get and asks before spending the item.
local Items = {}

-- The numbers never change: a save holds an item by its own.  The names are
-- cut at 12 letters, as FireRed's marts do.
Items.ROWS = {
  { id = "ABILITY_CAP", number = 745, name = "ABILITY CAP", price = 6000, gives = "capsuleGives", use = "useCapsule",
    description = "Swaps the ability\nof a POKéMON that\ncan have two." },
  { id = "ABILITYPATCH", number = 746, name = "ABILITYPATCH", price = 14000, gives = "patchGives", use = "usePatch",
    description = "Brings out a hidden\nability, or takes\nit back." },
}

Items.BY_NUMBER = {}
for _, row in ipairs(Items.ROWS) do Items.BY_NUMBER[row.number] = row.id end

Items.TEXT = {
  one = "It can have only one ability.",
  hidden = "Its hidden ability is out.\nThis would do nothing to it.",
  none = "It has no hidden ability.",
  ask = "Change %s's ability\nto %s?",
  done = "%s's ability is now\n%s!",
  alone = "There is no POKéMON to use it on.",
}

-- After an answer: another Pokemon while there is one more in the bag.
local function goOn(env, row)
  if env.has(row.number) then env.menu.mode = "use" else env.menu.close() end
end

local function change(env, row, mon, ability)
  env.slot[row.use](env.slot, mon)
  env.spend(row.number)
  env.sound()
  env.menu.showMessage(Items.TEXT.done:format(env.nameOf(mon), ability), function() goOn(env, row) end)
end

-- A Pokemon was chosen; `mon` is nil for CANCEL.
function Items.chosen(env, row, mon)
  if not mon then return env.menu.close() end
  local number, why = env.slot[row.gives](env.slot, mon)
  local function again() env.menu.mode = "use" end
  if not number then return env.menu.showMessage(Items.TEXT[why], again) end
  local ability = env.abilityName(number)
  env.menu.showYesNo(Items.TEXT.ask:format(env.nameOf(mon), ability), function(yes)
    if yes then change(env, row, mon, ability) else again() end
  end)
end

-- What the engine's item effect answers: "failed" and why, or "kept", as
-- the item is spent only once the Pokemon has changed.
function Items.use(env, row)
  if not env.party()[1] then return "failed", { Items.TEXT.alone } end
  env.open(row, function(mon) Items.chosen(env, row, mon) end)
  return "kept"
end

-- The records in the game's data; returns those refused.
function Items.register(content, use)
  local refused = {}
  for _, row in ipairs(Items.ROWS) do
    local effect = "ADV_ITEMS_" .. row.id
    content.item_effects:register(effect, { field = true, battle = false, use = function() return use(row) end })
    local ok, reason = content.items:register(row.id, { name = row.name, index = row.number, price = row.price,
      pocket = "ITEMS", effect = effect, description = row.description })
    if not ok then refused[#refused + 1] = ("%s (%s)"):format(row.id, tostring(reason)) end
  end
  return refused
end

return Items
