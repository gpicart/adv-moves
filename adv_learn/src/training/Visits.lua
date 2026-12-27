-- Talking to one of the family: hello and the price, which Pokemon, their
-- screen, and what they say after it.
local Visits = {}
Visits.__index = Visits

Visits.NATIVE = 0x7AD0000  -- the script's calls: two for each person
local RESULT, FIRST_STRING = 0x800D, 1
local CANCELLED, DONE, EGG, POOR, STUCK = 0, 1, 2, 3, 4
Visits.RESULTS = { CANCELLED = CANCELLED, DONE = DONE, EGG = EGG, POOR = POOR, STUCK = STUCK }
local BOAT = 5  -- a visit does not end so: they have something else to say
local EQUAL = 1

-- env = { Natives, isEgg(mon), session(), setVar(ctx, var, value),
--         cheap(), discounted(price), open(row, mon, offer, done),
--         greet(), true when they have just been found across the sea }
function Visits.new(env, Family)
  return setmetatable({ env = env, family = Family }, Visits)
end

-- `discounted` is another mod's say on what is charged; CHEAP is as low as it gets.
function Visits:price(row)
  return self.env.cheap() and self.family.CHEAP or self.env.discounted(row.price)
end

-- What a visit costs, as the person says it, and with `count` stats changed.
function Visits:offer(row)
  local price, each = self:price(row), row.each and not self.env.cheap()
  return {
    words = ("¥%d for each %s"):format(price, each and "stat" or "POKéMON"),
    label = each and ("¥%d A STAT"):format(price) or "¥" .. price,
    bill = function(count) return each and price * count or price end,
    money = function() return tonumber(self.env.session().money) or 0 end,
  }
end

-- The Pokemon chosen in the party menu, or why there is no visit.
function Visits:serve(row, mon, finish)
  if not mon then return finish(CANCELLED) end
  if self.env.isEgg(mon) then return finish(EGG) end
  self.env.open(row, mon, self:offer(row), function(cost, stuck)
    if not cost then return finish(stuck and STUCK or CANCELLED) end
    local session = self.env.session()
    session.money = math.max(0, session.money - cost)
    finish(DONE)
  end)
end

function Visits:start(row, ctx, adapters, done)
  local function finish(result)
    self.env.setVar(ctx, RESULT, result)
    done()
  end
  if self:offer(row).money() < self:price(row) then return finish(POOR) end
  adapters.chooseParty({}, function(slot)
    self:serve(row, slot and self.env.session().party[slot + 1], finish)
  end)
end

function Visits:installNatives(first, row)
  local Natives = self.env.Natives
  Natives.ALLOW["native:" .. first] = function(ctx)
    ctx.stringVars[FIRST_STRING] = self:offer(row).words
    self.env.setVar(ctx, RESULT, self.env.greet() and BOAT or CANCELLED)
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
    { op = "compare_var_to_value", RESULT, BOAT }, { op = "call_if", EQUAL, key .. ":boat" },
    { op = "message", key .. ":hello" }, { op = "waitmessage" }, { op = "yesnobox", 20, 8 },
    { op = "compare_var_to_value", RESULT, 0 }, { op = "goto_if", EQUAL, key .. ":bye" },
    { op = "hidemoneybox" }, { op = "callnative", first + 1 }, { op = "showmoneybox", 0, 0 },
    { op = "compare_var_to_value", RESULT, DONE }, { op = "goto_if", EQUAL, key .. ":done" },
    { op = "compare_var_to_value", RESULT, EGG }, { op = "goto_if", EQUAL, key .. ":egg" },
    { op = "compare_var_to_value", RESULT, POOR }, { op = "goto_if", EQUAL, key .. ":poor" },
    { op = "compare_var_to_value", RESULT, STUCK }, { op = "goto_if", EQUAL, key .. ":stuck" },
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
      bye = self.family.BYE, poor = self.family.POOR, stuck = self.family.STUCK }
    for name, text in pairs(words) do
      bundle.text[key .. ":" .. name] = toText(text)
      bundle.scripts[key .. ":" .. name] = goodbye(key .. ":" .. name)
    end
    bundle.text[key .. ":boat"] = toText(self.family.BOAT)
    bundle.scripts[key .. ":boat"] = { { op = "message", key .. ":boat" }, { op = "waitmessage" },
      { op = "waitbuttonpress" }, { op = "return" } }
    bundle.scripts[key] = hello(key, first)
  end
end

function Visits:install()
  for i, row in ipairs(self.family.ROWS) do self:installNatives(Visits.NATIVE + 2 * i, row) end
end

return Visits
