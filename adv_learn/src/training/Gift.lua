-- After the first League the family waits by the door of a Pokemon Center,
-- whichever comes first, and gives the three items (docs/dev/trainer-items-plan.md).
local Gift = {}

Gift.KEY = "adv_learn:gift"
Gift.NATIVE = 0x7AD0101  -- the script's call when the screen is black

local VAR_ITEM, VAR_AMOUNT, VAR_RESULT = 0x8000, 0x8001, 0x800D
local EQUAL, GIVE_ITEM = 1, 0
local FROM_BLACK, TO_BLACK = 0, 1

Gift.WORDS = {
  known = "CHAMPION! We came as soon as\nwe heard the news!",
  stranger = "Ah, the new CHAMPION!\nI'm MR. EV, and this is my family.",
  why = "You have a long way to go, so we\nbrought you something to take.",
  ev = "Mine moves the effort of your\nPOKéMON wherever you are.",
  iv = "This one's from me! It brings out\nthe talent they were born with.",
  nature = "And a cup of my tea, dear, for a\nnew nature. It never runs out!",
  bye = "They cost the same as a visit.\nSee you around, CHAMPION!",
}

-- The centers of the towns, whose door is at 7,8; not those of the Leagues.
local OTHERS = { INDIGO_PLATEAU_POKEMON_CENTER_1F = true, LEAGUE_CENTER = true, RUINS_RESEARCH_CENTER = true }
function Gift.isCenter(mapId)
  local region, place = tostring(mapId):match("^(%u%u)_(.+)$")
  if not place or OTHERS[place] then return false end
  return place:find("_POKEMON_CENTER_1F$") ~= nil or region == "JO" and place:find("_CENTER$") ~= nil
end

local function say(rows, key)
  for _, op in ipairs({ "message", "waitmessage", "waitbuttonpress" }) do
    rows[#rows + 1] = { op = op, op == "message" and key or nil }
  end
end

-- The item, unless the player has one.
local function give(scripts, key, number)
  scripts[key] = {
    { op = "checkitem", number, 1, item = number, quantity = 1 },
    { op = "compare_var_to_value", VAR_RESULT, 1 }, { op = "goto_if", EQUAL, key .. ":had" },
    { op = "setvar", VAR_ITEM, number }, { op = "setvar", VAR_AMOUNT, 1 },
    { op = "callstd", GIVE_ITEM, std = GIVE_ITEM }, { op = "return" },
  }
  scripts[key .. ":had"] = { { op = "return" } }
end

-- `opening`: the names of what is said before the items.
function Gift.script(Meeting, ids, opening, gives)
  local rows = Meeting.welcome(ids)
  for _, name in ipairs(opening) do say(rows, Gift.KEY .. ":" .. name) end
  for _, name in ipairs(gives) do
    say(rows, Gift.KEY .. ":" .. name)
    rows[#rows + 1] = { op = "call", Gift.KEY .. ":give:" .. name }
  end
  say(rows, Gift.KEY .. ":bye")
  for _, row in ipairs({ { op = "closemessage" }, { op = "fadescreen", TO_BLACK }, { op = "callnative", Gift.NATIVE },
    { op = "fadescreen", FROM_BLACK }, { op = "releaseall" }, { op = "end" } }) do rows[#rows + 1] = row end
  return rows
end

-- `names`: how the old man presents the other two, for who never met them;
-- env = People's, and { items, rows of Items.lua }.
function Gift.prepare(Meeting, bundle, mapId, ids, names, env)
  local gives = {}
  for name, text in pairs(Gift.WORDS) do bundle.text[Gift.KEY .. ":" .. name] = env.toText(text) end
  bundle.text[Gift.KEY .. ":names"] = env.toText(names)
  for i, row in ipairs(env.items) do
    gives[i] = row.person
    give(bundle.scripts, Gift.KEY .. ":give:" .. row.person, row.number)
  end
  local opening = env.met() and { "known", "why" } or { "stranger", "names", "why" }
  Meeting.wait(bundle, mapId, Gift.KEY, Gift.script(Meeting, ids, opening, gives))
end

function Gift.withdraw(Meeting, bundle, mapId) Meeting.withdraw(bundle, mapId, Gift.KEY) end

return Gift
