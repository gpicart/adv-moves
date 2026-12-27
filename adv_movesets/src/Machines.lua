-- The TMs of the new moves (docs/dev/tms-plan.md): TM51 to TM99.
--
-- The engine knows items 289 to 346 as its TMs and HMs and asks a few
-- functions about them; install() makes those answer for ours too.  Who
-- learns each is in src/TeachData.lua, made by tools/teachlists.py.
--
-- A TM is there with NEW MOVES off too, as a save may hold it: then no
-- Pokemon can learn it.
local Machines = {}

-- A TM's item number is 700 plus its own: a save holds an item by its
-- number, so a row never changes its own nor takes another's.
Machines.BASE = 700

-- TM number, move, and the badge it goes with (src/Shops.lua sells them).
Machines.ROWS = {
  { 51, "BULLDOZE", 1 }, { 52, "HONE_CLAWS", 1 }, { 53, "STRUGGLE_BUG", 1 },
  { 54, "DISARMING_VOICE", 2 }, { 55, "DRAINING_KISS", 2 }, { 56, "ROOST", 2 },
  { 57, "FLAME_CHARGE", 3 }, { 58, "SNARL", 3 },
  { 59, "TOXIC_SPIKES", 4 }, { 60, "TRICK_ROOM", 4 },
  { 61, "VENOSHOCK", 5 }, { 62, "POISON_JAB", 5 }, { 63, "HEX", 5 }, { 64, "SHADOW_CLAW", 5 },
  { 65, "FIRE_FANG", 5 }, { 66, "ICE_FANG", 5 }, { 67, "THUNDER_FANG", 5 }, { 68, "U_TURN", 5 },
  { 69, "AIR_SLASH", 6 }, { 70, "X_SCISSOR", 6 }, { 71, "ZEN_HEADBUTT", 6 }, { 72, "DRAIN_PUNCH", 6 },
  { 73, "NIGHT_SLASH", 6 }, { 74, "VOLT_SWITCH", 6 }, { 75, "IRON_HEAD", 6 }, { 76, "GYRO_BALL", 6 },
  { 77, "SCALD", 7 }, { 78, "DISCHARGE", 7 }, { 79, "POWER_GEM", 7 }, { 80, "FLASH_CANNON", 7 },
  { 81, "DARK_PULSE", 7 }, { 82, "DAZZLING_GLEAM", 7 }, { 83, "NASTY_PLOT", 7 },
  { 84, "PLAY_ROUGH", 8 }, { 85, "CLOSE_COMBAT", 8 }, { 86, "FOCUS_BLAST", 8 }, { 87, "BRAVE_BIRD", 8 },
  { 88, "HURRICANE", 8 }, { 89, "BUG_BUZZ", 8 }, { 90, "GUNK_SHOT", 8 }, { 91, "EARTH_POWER", 8 },
  { 92, "STONE_EDGE", 8 }, { 93, "DRAGON_PULSE", 8 }, { 94, "FLARE_BLITZ", 8 }, { 95, "LIQUIDATION", 8 },
  { 96, "WILD_CHARGE", 8 }, { 97, "ENERGY_BALL", 8 }, { 98, "GIGA_IMPACT", 8 }, { 99, "ACROBATICS", 8 },
}

-- {most power, price}, weakest first; a move without power has its own.
Machines.PRICES = { { 60, 2000 }, { 70, 2500 }, { 80, 3000 }, { 95, 4000 }, { 120, 5000 }, { 150, 5500 } }
Machines.STATUS_PRICE = 2500

function Machines.priceOf(power)
  if power == 0 then return Machines.STATUS_PRICE end
  for _, row in ipairs(Machines.PRICES) do
    if power <= row[1] then return row[2] end
  end
end

-- What the box of a mart or a bag says: a mart's list has only "TM66".
function Machines.describe(rec, moveType, category)
  local power = rec.power == 0 and "" or rec.power == 1 and "  POWER VARIES" or "  POWER " .. rec.power
  return ("%s\n%s%s\n%s"):format(rec.name, moveType, power, category:upper())
end

-- { item number = { tm, move id, move number, badge } }
function Machines.collect(records)
  local set = {}
  for _, row in ipairs(Machines.ROWS) do
    local rec = records[row[2]]
    set[Machines.BASE + row[1]] = { tm = row[1], id = row[2], move = rec.number, badge = row[3], rec = rec }
  end
  return set
end

-- Adds the items to `content` (mod.content).  `env`: pocket (the name this
-- game gives the TM pocket).  Returns the refused ones.  The description is
-- installDescriptions' job: Advance Split may load later.
function Machines.register(content, set, env)
  local refused = {}
  for number, tm in pairs(set) do
    local name = "TM" .. tm.tm
    local ok, reason = content.items:register(name, {
      name = name, index = number, price = Machines.priceOf(tm.rec.power), pocket = env.pocket,
      description = tm.rec.name,
    })
    if not ok then refused[#refused + 1] = name .. " (" .. tostring(reason) .. ")" end
  end
  return refused
end

-- { move id = { species number = true } } from the lists of names.
-- number(name) is a species' engine number, nil when the game lacks it.
function Machines.learners(data, number)
  local out = {}
  for move, names in pairs(data) do
    out[move] = {}
    for name in names:gmatch("%S+") do
      local species = number(name)
      if species then out[move][species] = true end
    end
  end
  return out
end

-- `env`: ItemsData, Pokemon, Breeding, Patch, learners, on() (NEW MOVES).
function Machines.install(env, set)
  local wrap = env.Patch.wrap
  local function ours(id) return set[tonumber(id) or env.ItemsData.toNumericId(id) or 0] end
  local function learns(species, tm)
    return env.on() and env.learners[tm.id][tonumber(species)] == true
  end
  wrap(env.ItemsData, "isTm", "adv_movesets.machines", function(original, id)
    return ours(id) ~= nil or original(id)
  end)
  wrap(env.ItemsData, "tmNumber", "adv_movesets.machines", function(original, id)
    local tm = ours(id)
    if tm then return tm.tm end
    return original(id)
  end)
  wrap(env.Pokemon, "moveFromTmItem", "adv_movesets.machines", function(original, id)
    local tm = ours(id)
    if tm then return tm.move end
    return original(id)
  end)
  wrap(env.Pokemon, "canLearnTmItem", "adv_movesets.machines", function(original, species, id)
    local tm = ours(id)
    if tm then return learns(species, tm) end
    return original(species, id)
  end)
  -- An egg takes its father's TM moves when its species learns them; the
  -- engine only looks through its own TMs, so ours join the egg moves.
  wrap(env.Breeding, "eggMovesOf", "adv_movesets.machines", function(original, species)
    local list = {}
    for _, move in ipairs(original(species)) do list[#list + 1] = move end
    for _, tm in pairs(set) do
      if learns(species, tm) then list[#list + 1] = tm.move end
    end
    return list
  end)
end

-- What a TM says when it is shown, with the category the move has then.
-- `env`: ItemsData, Patch, typeOf(rec), category(move number).
function Machines.installDescriptions(env, set)
  env.Patch.wrap(env.ItemsData, "description", "adv_movesets.machines", function(original, id)
    local tm = set[tonumber(id) or env.ItemsData.toNumericId(id) or 0]
    if not tm then return original(id) end
    return Machines.describe(tm.rec, env.typeOf(tm.rec), env.category(tm.move))
  end)
end

-- The TM pocket gets a place for each of ours, as the games gave it one for
-- each of theirs.  The engine fills the sizes in when it takes up a game's
-- profile, so they are set again after it.
function Machines.installPocket(env)
  local sizes, base = env.ItemsData.CAPACITY, nil
  local function resize()
    if sizes.TM_CASE ~= base then base = (sizes.TM_CASE or 0) + #Machines.ROWS end
    sizes.TM_CASE = base
  end
  env.Patch.wrap(env.ItemsData, "applyProfile", "adv_movesets.machines", function(original, ...)
    local bag = original(...)
    sizes = env.ItemsData.CAPACITY
    resize()
    return bag
  end)
  resize()
end

-- The TMs of `rows`, then its HMs, each in the order they had.
function Machines.hmsLast(rows, isHm)
  local out, hms = {}, {}
  for _, row in ipairs(rows) do
    local list = isHm(row.id) and hms or out
    list[#list + 1] = row
  end
  for _, row in ipairs(hms) do out[#out + 1] = row end
  return out
end

-- Ruby, Sapphire and Emerald sort the pocket by item number, which puts ours
-- after the HMs: TM50, HM01 to HM08, TM51.  It is shown with the HMs last, as
-- those games have it; what the save holds stays as the engine sorts it.
-- FireRed and LeafGreen put the HMs first and need nothing.
function Machines.installOrder(env)
  local Bag, Items = env.Bag, env.ItemsData
  local shown = setmetatable({}, { __mode = "k" })  -- the engine's rows -> ours
  local listPocket = Bag.listPocket
  local function byNumber(pocket) return pocket == "TM_CASE" and Items.BAG_MODEL.sortById[pocket] end
  env.Patch.wrap(Bag, "listPocket", "adv_movesets.order", function(original, bag, pocket)
    local rows = original(bag, pocket)
    if not byNumber(pocket) then return rows end
    shown[rows] = shown[rows] or Machines.hmsLast(rows, Items.isHm)
    return shown[rows]
  end)
  -- Takes from a place of the list: the one shown becomes the stored one.
  env.Patch.wrap(Bag, "removeSlot", "adv_movesets.order", function(original, bag, pocket, index, ...)
    local row = byNumber(pocket) and Bag.listPocket(bag, pocket)[index]
    for i, stored in ipairs(row and listPocket(bag, pocket) or {}) do
      if stored == row then index = i; break end
    end
    return original(bag, pocket, index, ...)
  end)
end

-- The games' own TM whose disc has a type's colour.  No Gen 3 TM is Bug or
-- Fairy: those borrow Grass's and Psychic's.
Machines.DISC = {
  NORMAL = 293, FIRE = 323, WATER = 291, ELECTRIC = 312, GRASS = 310, ICE = 301, FIGHTING = 296,
  POISON = 324, GROUND = 314, FLYING = 328, PSYCHIC = 317, BUG = 310, ROCK = 327, GHOST = 318,
  DRAGON = 290, DARK = 337, STEEL = 335, FAIRY = 317,
}

-- Pictures: `Kanto` and `Hoenn` are the two bag_chrome modules, `Case`
-- FireRed and LeafGreen's TM case, which has no disc for Fairy; typeOf(rec).
function Machines.installPictures(env, set)
  local function disc(id)
    local tm = set[tonumber(id) or env.ItemsData.toNumericId(id) or 0]
    return tm and Machines.DISC[env.typeOf(tm.rec)] or id
  end
  env.Patch.wrap(env.Kanto, "iconImage", "adv_movesets.discs", function(original, id)
    return original(disc(id))
  end)
  env.Patch.wrap(env.Hoenn, "drawItemIcon", "adv_movesets.discs", function(original, id, ...)
    return original(disc(id), ...)
  end)
  env.Patch.wrap(env.Case, "loadDisc", "adv_movesets.discs", function(original, typeId, isHm)
    return original(typeId, isHm) or original(env.PSYCHIC, isHm)
  end)
end

return Machines
