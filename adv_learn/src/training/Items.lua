-- EV TRAINER, IV TRAINER and NATURE TEA: key items that do what the family
-- does, from the bag or with SELECT (docs/dev/trainer-items-plan.md).
local Items = {}

Items.EFFECT = "ADV_LEARN_TRAINER"

-- `person`: whose service it is, an id of Family.ROWS.  The numbers are the
-- same in the five games and never change: a save holds an item by its own.
-- Advance Moves' items and TMs have 700 to 799, Advance Dex's 900 on.
Items.ROWS = {
  { person = "ev", id = "EV_TRAINER", number = 800, name = "EV TRAINER",
    description = "Moves a POKéMON's\neffort from one\nstat to another.",
    done = "All that effort is now where\nyou wanted it!" },
  { person = "iv", id = "IV_TRAINER", number = 801, name = "IV TRAINER",
    description = "Brings out the\ntalent a POKéMON\nwas born with.",
    done = "It had that talent in it\nall along!" },
  { person = "nature", id = "NATURE_TEA", number = 802, name = "NATURE TEA",
    description = "A cup of this tea\nchanges the nature\nof a POKéMON.",
    done = "The tea changed its nature!" },
}

Items.BY_NUMBER = {}
for _, row in ipairs(Items.ROWS) do Items.BY_NUMBER[row.number] = row.id end

Items.TEXT = {
  off = "It does nothing now: TRAINERS is\nOFF in the options.",
  place = "This isn't the place to use that.",
  alone = "There is no POKéMON to use it on.",
  egg = "An EGG has to hatch first.",
  poor = "You don't have enough money\nfor that.",
  stuck = "It had no effect.\nYou keep your money.",
}

-- Where the party is not to be touched: the facilities past their lobbies,
-- and the link rooms.
local CLOSED = { "BATTLE_FRONTIER_BATTLE_", "BATTLE_TENT_", "TRAINER_HILL_", "TRAINER_TOWER_", "BATTLE_COLOSSEUM",
  "TRADE_CENTER", "RECORD_CORNER", "UNION_ROOM" }
function Items.isOpenAt(mapId)
  mapId = tostring(mapId)
  if mapId:find("_LOBBY$") or mapId:find("_ENTRANCE$") then return true end
  for _, name in ipairs(CLOSED) do
    if mapId:find(name, 1, true) then return false end
  end
  return true
end

-- env = { visits (Visits.lua), person(id), on(), map(), party(),
--         choose(done), done(mon or nil); say(text) }
local function refusal(env, person)
  if not env.on() then return Items.TEXT.off end
  if not Items.isOpenAt(env.map()) then return Items.TEXT.place end
  if not env.party()[1] then return Items.TEXT.alone end
  if env.visits:offer(person).money() < env.visits:price(person) then return Items.TEXT.poor end
end

-- What the engine's item effect answers: "failed" and why, or "kept".
function Items.use(env, row)
  local person = env.person(row.person)
  local reason = refusal(env, person)
  if reason then return "failed", { reason } end
  local R = env.visits.RESULTS
  local says = { [R.DONE] = row.done, [R.EGG] = Items.TEXT.egg, [R.STUCK] = Items.TEXT.stuck }
  env.choose(function(mon)
    env.visits:serve(person, mon, function(result)
      if says[result] then env.say(says[result]) end
    end)
  end)
  return "kept"
end

-- The three in the game's data; returns those refused.
function Items.register(content, use)
  local refused = {}
  for _, row in ipairs(Items.ROWS) do
    local effect = Items.EFFECT .. "_" .. row.person:upper()
    content.item_effects:register(effect, { field = true, battle = false, use = function() return use(row) end })
    local ok, reason = content.items:register(row.id, { name = row.name, index = row.number, price = 0,
      pocket = "KEY_ITEMS", effect = effect, description = row.description })
    if not ok then refused[#refused + 1] = ("%s (%s)"):format(row.id, tostring(reason)) end
  end
  return refused
end

return Items
