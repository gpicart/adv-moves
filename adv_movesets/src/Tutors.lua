-- The tutors of the new moves (docs/dev/tms-plan.md): five people a
-- region, who teach for free and as often as asked.
--
-- They are the engine's runtime objects, as the second clerk is
-- (src/Shops.lua): `Tutors.refresh` puts them there on entering a map.
-- They wear the Black Belt's clothes in another colour.
local folder = (...):gsub("[^.]+$", "")
local TutorIntro, TutorVisit = require(folder .. "TutorIntro"), require(folder .. "TutorVisit")
local OldTutors = require(folder .. "OldTutors")

local Tutors = {}

Tutors.OWNER = "adv_movesets.tutors"
Tutors.KEY = "adv_movesets:tutor"      -- script; its texts add :hello and :bye
Tutors.NATIVE = 0x7AD0001           -- the script's call to the menu
Tutors.GRAPHICS = 9044              -- our own picture number
Tutors.FIRST = 101                  -- the games' tutor moves are 0 to 29

-- Moves and badges needed; a move's number is FIRST and up, in order.
Tutors.ROWS = {
  { badges = 0, moves = { "BUG_BITE", "VACUUM_WAVE" } },
  { badges = 5, moves = { "SUCKER_PUNCH", "PSYCHO_CUT", "DUAL_CHOP" } },
  { badges = 5, moves = { "SEED_BOMB", "AURA_SPHERE" } },
  { badges = 8, moves = { "AQUA_TAIL", "FOUL_PLAY", "POWER_WHIP" } },
  { badges = 8, moves = { "PHANTOM_FORCE", "TRIPLE_AXEL", "DRACO_METEOR" } },
}

-- Map name without the game's prefix: { tutor, x, y }.
Tutors.PLACES = {
  VERDANTURF_TOWN_POKEMON_CENTER_1F = { 1, 11, 5 }, LAVENDER_TOWN_POKEMON_CENTER_1F = { 1, 11, 5 },
  LILYCOVE_CITY_POKEMON_CENTER_1F = { 2, 11, 5 }, FUCHSIA_CITY_POKEMON_CENTER_1F = { 2, 11, 5 },
  FORTREE_CITY_POKEMON_CENTER_1F = { 3, 11, 5 }, SAFFRON_CITY_POKEMON_CENTER_1F = { 3, 11, 5 },
  SOOTOPOLIS_CITY_POKEMON_CENTER_1F = { 4, 11, 5 }, VIRIDIAN_CITY_POKEMON_CENTER_1F = { 4, 11, 5 },
  EVER_GRANDE_CITY_POKEMON_LEAGUE_1F = { 5, 6, 4 }, EVER_GRANDE_CITY_POKEMON_LEAGUE = { 5, 6, 4 },
  INDIGO_PLATEAU_POKEMON_CENTER_1F = { 5, 10, 12 },
  -- Johto, of A Tale Across the Sea.  Somebody stands beside the usual seat
  -- in two of its centers: there it is the next one, talked to from above.
  AZALEA_CENTER = { 1, 11, 5 }, GOLDENROD_CENTER = { 2, 11, 5 }, CIANWOOD_CENTER = { 3, 12, 5 },
  BLACKTHORN_CENTER = { 4, 12, 5 }, LEAGUE_CENTER = { 5, 10, 12 },
}

local HELLO = "I teach moves that were thought up\nfar from here. Which will it be?"
local BYE = "Come back any time.\nI never get tired of teaching."

-- The Black Belt's whites and belt in each family, and what they become.
local PURPLE = { { 206, 156, 255 }, { 156, 90, 222 }, { 115, 57, 173 }, { 66, 24, 107 } }
Tutors.LOOK = {
  frlg = { graphics = 54, colours = PURPLE,
    from = { { 255, 255, 255 }, { 197, 197, 214 }, { 140, 140, 148 }, { 74, 74, 90 } } },
  rse = { graphics = 44,
    colours = { PURPLE[1], PURPLE[2], PURPLE[3], PURPLE[4], { 123, 82, 0 }, { 222, 173, 33 }, { 255, 231, 99 } },
    from = { { 255, 255, 255 }, { 206, 206, 222 }, { 156, 156, 189 }, { 74, 74, 123 },
      { 16, 58, 0 }, { 66, 123, 0 }, { 115, 189, 0 } } },
}
local FACE_DOWN, ELEVATION = 8, 3
local LAST = -900 -- after the mods that add people at an event

-- { number = { id, move, tutor, badges } } from the new moves' records.
function Tutors.collect(records)
  local set, number = {}, Tutors.FIRST
  for index, row in ipairs(Tutors.ROWS) do
    for _, id in ipairs(row.moves) do
      set[number] = { id = id, move = records[id].number, name = records[id].name, tutor = index, badges = row.badges }
      number = number + 1
    end
  end
  return set
end

-- The tutor of a map: their number and place, or nil.
function Tutors.at(mapId)
  local place = type(mapId) == "string" and mapId:match("^%u%u_(.+)$")
  return Tutors.PLACES[place]
end

-- A tutor's moves, in order: a list of { number, name }.
function Tutors.lessons(set, tutor)
  local list = {}
  for number, lesson in pairs(set) do
    if lesson.tutor == tutor then list[#list + 1] = { number = number, name = lesson.name } end
  end
  table.sort(list, function(a, b) return a.number < b.number end)
  return list
end

-- Who learns what.  env: MoveLearn, Patch, learners, on().
function Tutors.installMoves(env, set)
  env.Patch.wrap(env.MoveLearn, "tutorMove", "adv_movesets.tutors", function(original, number)
    local lesson = set[tonumber(number)]
    if lesson then return lesson.move end
    return original(number)
  end)
  env.Patch.wrap(env.MoveLearn, "canLearnTutorMove", "adv_movesets.tutors", function(original, species, number)
    local lesson = set[tonumber(number)]
    if lesson then return env.on() and env.learners[lesson.id][tonumber(species)] == true end
    return original(species, number)
  end)
end

-- Our picture number stands for the Black Belt's; the engine then draws it
-- with the colours that `refresh` sets, and other Black Belts keep theirs.
-- Space turns a number past the game's own into a stock one: not ours.
function Tutors.installLook(env, look)
  for _, name in ipairs({ "get", "prefetch" }) do
    env.Patch.wrap(env.OwSprites, name, "adv_movesets.tutors", function(original, id, ...)
      return original(tonumber(id) == Tutors.GRAPHICS and look.graphics or id, ...)
    end)
  end
  env.Patch.wrap(env.Space, "resolveObjectGraphicsId", "adv_movesets.tutors", function(original, object, ...)
    if object and object.graphicsId == Tutors.GRAPHICS then return Tutors.GRAPHICS end
    return original(object, ...)
  end)
end

-- What the tutor of a map says first: the save's first one introduces
-- themselves.
local function writeHello(env, bundle, mapId)
  local intro = not env.story.met() and TutorIntro.text(mapId, Tutors.at(mapId)[1], "asked")
  bundle.text[Tutors.KEY .. ":hello"] = env.toText(intro or HELLO)
end

local function installScript(env, bundle)
  if rawget(bundle.scripts, Tutors.KEY) then return end
  local hello, bye = Tutors.KEY .. ":hello", Tutors.KEY .. ":bye"
  bundle.text[bye] = env.toText(BYE)
  bundle.scripts[Tutors.KEY] = {
    { op = "lock" }, { op = "faceplayer" },
    { op = "message", hello }, { op = "waitmessage" }, { op = "callnative", Tutors.NATIVE },
    { op = "message", bye }, { op = "waitmessage" }, { op = "waitbuttonpress" },
    { op = "release" }, { op = "end" },
  }
end

local function ourTutor(env, mapId)
  for _, def in ipairs(env.Objects.runtimeByMap[mapId] or {}) do
    if def.owner == Tutors.OWNER then return def end
  end
end

-- The save's first tutor comes up to who enters by the door.
local function prepareVisit(env, bundle, mapId)
  TutorVisit.withdraw(bundle, mapId)
  if env.story.met() or not env.atDoor() then return end
  local intro = TutorIntro.text(mapId, Tutors.at(mapId)[1], "visit")
  if intro then TutorVisit.wait(bundle, mapId, env.toText(intro)) end
end

-- The tutor of the map as the engine moves them, or nil.
local function person(env)
  local def = ourTutor(env, env.currentMap())
  return def and env.Objects.find(def.localId)
end

-- Our colours, on every map: the games' own tutors wear them too, and are
-- seen from the next map.
local function paint(env)
  env.OwSprites.setObjectPalette(Tutors.GRAPHICS, Tutors.OWNER, env.look.colours, env.look.from)
end

-- On entering or reloading a map: its tutor is there with enough badges.
function Tutors.refresh(env, mapId)
  local place, bundle = Tutors.at(mapId), env.bundle()
  if not place or not bundle then return end
  local there = ourTutor(env, mapId)
  if env.badges() < Tutors.ROWS[place[1]].badges then
    TutorVisit.withdraw(bundle, mapId)
    if there then env.Objects.removeRuntimeObject(there.id, Tutors.OWNER) end
    return
  end
  installScript(env, bundle)
  writeHello(env, bundle, mapId)
  prepareVisit(env, bundle, mapId)
  if there then return end
  return env.Objects.addRuntimeObject(mapId, {
    x = place[2], y = place[3], elevation = ELEVATION,
    graphicsId = Tutors.GRAPHICS, graphics = Tutors.GRAPHICS,
    movementType = FACE_DOWN, rangeX = 0, rangeY = 0, scriptKey = Tutors.KEY,
  }, Tutors.OWNER)
end

-- The greeting has been read: from now on it is the short one.
local function meet(env)
  if env.story.met() then return end
  env.story.meet()
  writeHello(env, env.bundle(), env.currentMap())
end

-- The script's menu: which move, then which Pokemon.  The party menu does
-- the rest as with the games' own tutors.
function Tutors.menu(env, set, done)
  local place = Tutors.at(env.currentMap())
  local lessons, labels = place and Tutors.lessons(set, place[1]) or {}, {}
  for i, lesson in ipairs(lessons) do labels[i] = lesson.name end
  labels[#labels + 1] = "EXIT"
  env.Choice.multi(labels, 0, function(picked)
    local lesson = lessons[(tonumber(picked) or -1) + 1]
    env.closeMessage()
    if not lesson then return done() end
    local session = env.session()
    env.PartyMenu.show(session.party, nil, {
      mode = "move_tutor", tutor = lesson.number, session = session, onClose = done,
    })
  end, { left = 1, top = 1 })
end

-- env = { Objects, OwSprites, Space, Natives, Choice, PartyMenu, look,
--         toText(s), bundle(), badges(), currentMap(), session(), closeMessage(),
--         story = { met(), meet() }: whether this save has met a tutor;
--         atDoor(), and TutorVisit's player, isFree, walk and setResult }
function Tutors.install(env, set, events)
  env.Natives.ALLOW["native:" .. Tutors.NATIVE] = function(ctx, adapters)
    return env.Natives.yieldHost(ctx, adapters, function(done)
      meet(env)
      Tutors.menu(env, set, done)
    end)
  end
  TutorVisit.install(setmetatable({
    tutor = function() return person(env) end, meet = function() meet(env) end,
  }, { __index = env }))
  local function refresh(event)
    paint(env)
    Tutors.refresh(env, event and event.mapId)
  end
  events:on("game.ready", function()
    OldTutors.dress(env.Space.ensureBundle(nil).events, Tutors.GRAPHICS)
  end, LAST)
  events:on("map.entered", refresh)
  events:on("map.reloaded", refresh)
end

return Tutors
