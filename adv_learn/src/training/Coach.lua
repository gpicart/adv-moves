-- One person who does what the whole family does, for another mod's own
-- person, such as the TRAINER of a house of A Tale Across the Sea (its
-- docs/dev/house-plan.md): asks which of the three, and then it is a visit
-- as theirs, at their prices.
local Coach = {}

Coach.KEY = "adv_learn:coach"
Coach.MENU = 7091           -- our own number for the question's menu
Coach.NATIVE = 0x7AD0010    -- the script's calls for the prices, one for each
local RESULT, FIRST_STRING, EQUAL = 0x800D, 1, 1
local CANCEL = "CANCEL"

Coach.LABELS = { ev = "EFFORT", iv = "TALENT", nature = "NATURE" }
local WORDS = {
  hello = "Time to train! Shall we work on\neffort, talent or nature?",
  price = "It's {STR_VAR_1}.\nReady?",
}
local ENDINGS = {
  done = "That's it! It came out of there\na new POKéMON.",
  egg = "An EGG can't train!\nLet it hatch first.",
  bye = "I'm here every day.\nCome back any time.",
  poor = "You don't have enough money\nfor that.",
  stuck = "This one won't change, whatever I\ntry. Keep your money.",
}

local function question(rows)
  local script = { { op = "lock" }, { op = "faceplayer" },
    { op = "message", Coach.KEY .. ":hello" }, { op = "waitmessage" },
    { op = "multichoice", 0, 0, Coach.MENU, 0 } }
  for i, row in ipairs(rows) do
    script[#script + 1] = { op = "compare_var_to_value", RESULT, i - 1, var = RESULT, value = i - 1 }
    script[#script + 1] = { op = "goto_if", EQUAL, Coach.KEY .. ":" .. row.id, cond = EQUAL,
      target = Coach.KEY .. ":" .. row.id }
  end
  script[#script + 1] = { op = "goto", Coach.KEY .. ":bye", target = Coach.KEY .. ":bye" }
  return script
end

-- Writes it all in the game's data and answers with the script's key.
-- env = { Visits, visits, rows (the family's), Multichoice, toText(s) }
function Coach.write(env, bundle)
  local labels = {}
  for name, text in pairs(WORDS) do bundle.text[Coach.KEY .. ":" .. name] = env.toText(text) end
  env.Visits.writeEndings(bundle, env.toText, Coach.KEY, ENDINGS)
  for i, row in ipairs(env.rows) do
    labels[i] = Coach.LABELS[row.id]
    local script = { { op = "showmoneybox", 0, 0 }, { op = "callnative", Coach.NATIVE + i } }
    for _, step in ipairs(env.Visits.ask(Coach.KEY, Coach.KEY .. ":price", env.Visits.callOf(i))) do
      script[#script + 1] = step
    end
    bundle.scripts[Coach.KEY .. ":" .. row.id] = script
  end
  labels[#labels + 1] = CANCEL
  env.Multichoice.LISTS[Coach.MENU] = { labels = labels }
  bundle.scripts[Coach.KEY] = question(env.rows)
  return Coach.KEY
end

-- env also: Natives, bundle(), on(), badges(mapId), needed.  Returns
--   isOn()          whether there is one
--   missing(mapId)  how many badges of that map's region the player lacks
--   script()        writes their script and answers with its key
function Coach.install(env)
  for i, row in ipairs(env.rows) do
    env.Natives.ALLOW["native:" .. Coach.NATIVE + i] = function(ctx)
      ctx.stringVars[FIRST_STRING] = env.visits:offer(row).words
      return false
    end
  end
  return {
    isOn = env.on,
    missing = function(mapId) return math.max(0, env.needed - env.badges(mapId)) end,
    script = function()
      local bundle = env.bundle()
      return bundle and Coach.write(env, bundle) or nil
    end,
  }
end

return Coach
