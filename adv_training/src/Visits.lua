-- Talking to one of the family: hello and the price, which Pokemon, their
-- screen, and what they say after it.
local Visits = {}
Visits.__index = Visits

Visits.NATIVE = 0x7AD0000  -- the script's calls: two for each person
local RESULT, FIRST_STRING = 0x800D, 1
local CANCELLED, DONE, EGG, POOR = 0, 1, 2, 3
Visits.RESULTS = { CANCELLED = CANCELLED, DONE = DONE, EGG = EGG, POOR = POOR }
local EQUAL = 1

-- env = { Natives, isEgg(mon), session(), setVar(ctx, var, value),
--         cheap(), open(id, mon, done) }
function Visits.new(env, Family)
  return setmetatable({ env = env, family = Family }, Visits)
end

function Visits:price(row) return self.env.cheap() and self.family.CHEAP or row.price end

-- The Pokemon chosen in the party menu, or why there is no visit.  `pay()`
-- is for a change that was made.
function Visits:serve(row, mon, pay, finish)
  if not mon then return finish(CANCELLED) end
  if self.env.isEgg(mon) then return finish(EGG) end
  self.env.open(row.id, mon, function(changed)
    if changed then pay() end
    finish(changed and DONE or CANCELLED)
  end)
end

function Visits:start(row, ctx, adapters, done)
  local session = self.env.session()
  local function finish(result)
    self.env.setVar(ctx, RESULT, result)
    done()
  end
  local price = self:price(row)
  if (tonumber(session.money) or 0) < price then return finish(POOR) end
  local function pay() session.money = math.max(0, session.money - price) end
  adapters.chooseParty({}, function(slot)
    self:serve(row, slot and session.party[slot + 1], pay, finish)
  end)
end

function Visits:installNatives(first, row)
  local Natives = self.env.Natives
  Natives.ALLOW["native:" .. first] = function(ctx)
    ctx.stringVars[FIRST_STRING] = "¥" .. self:price(row)
    return false
  end
  Natives.ALLOW["native:" .. first + 1] = function(ctx, adapters)
    return Natives.yieldHost(ctx, adapters, function(done) self:start(row, ctx, adapters, done) end)
  end
end

local function hello(key, first)
  return {
    { op = "lock" }, { op = "faceplayer" }, { op = "showmoneybox", 0, 0 },
    { op = "callnative", first },
    { op = "message", key .. ":hello" }, { op = "waitmessage" }, { op = "yesnobox", 20, 8 },
    { op = "compare_var_to_value", RESULT, 0 }, { op = "goto_if", EQUAL, key .. ":bye" },
    { op = "hidemoneybox" }, { op = "callnative", first + 1 }, { op = "showmoneybox", 0, 0 },
    { op = "compare_var_to_value", RESULT, DONE }, { op = "goto_if", EQUAL, key .. ":done" },
    { op = "compare_var_to_value", RESULT, EGG }, { op = "goto_if", EQUAL, key .. ":egg" },
    { op = "compare_var_to_value", RESULT, POOR }, { op = "goto_if", EQUAL, key .. ":poor" },
    { op = "goto", key .. ":bye" },
  }
end

local function goodbye(text)
  return { { op = "message", text }, { op = "waitmessage" }, { op = "waitbuttonpress" },
    { op = "release" }, { op = "end" } }
end

-- The scripts and texts of everybody, in the game's data.
function Visits:write(bundle, toText, keyOf)
  for i, row in ipairs(self.family.ROWS) do
    local key, first = keyOf(row.id), Visits.NATIVE + 2 * i
    local words = { hello = row.hello, done = row.done, egg = row.egg,
      bye = self.family.BYE, poor = self.family.POOR }
    for name, text in pairs(words) do
      bundle.text[key .. ":" .. name] = toText(text)
      bundle.scripts[key .. ":" .. name] = goodbye(key .. ":" .. name)
    end
    bundle.scripts[key] = hello(key, first)
  end
end

function Visits:install()
  for i, row in ipairs(self.family.ROWS) do self:installNatives(Visits.NATIVE + 2 * i, row) end
end

return Visits
