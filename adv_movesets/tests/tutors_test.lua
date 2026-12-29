-- The tutors of the new moves (src/Tutors.lua) on stand-in engine modules.
-- Real people and menus are the driver's job (tests/drivers/tutors.lua).
package.path = "./?.lua;" .. package.path
local function load(name) return require("adv_movesets.src." .. name) end
local Tutors, Machines, Patch = load("Tutors"), load("Machines"), load("shared.Patch")
local OldTutors = load("OldTutors")
local TutorIntro, TutorVisit = load("TutorIntro"), load("TutorVisit")
local data, records = load("TeachData"), load("NewMoves").collect(load).records
local set = Tutors.collect(records)

local failures, checks = 0, 0
local function same(got, want, msg)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local function testRows()
  local count, isTm = 0, {}
  for _, row in ipairs(Machines.ROWS) do isTm[row[2]] = true end
  for number, lesson in pairs(set) do
    count = count + 1
    local cap = lesson.badges < 5 and 60 or lesson.badges < 8 and 80 or 999
    same(records[lesson.id].power <= cap, true, lesson.id .. " respects the power of its badges")
    same(data[lesson.id] ~= nil and not isTm[lesson.id], true, lesson.id .. " has learners and no TM")
    same(number >= 101 and number <= 113, true, lesson.id .. "'s number")
  end
  same(count, 13, "moves")
  same(set[101].id, "BUG_BITE", "the first number")
  same(Tutors.lessons(set, 2)[3].name, records.DUAL_CHOP.name, "a tutor's moves keep their order")
end

-- Each region has the five, in centers of its own.
local function testRegions()
  local regions = {
    { "AZALEA_CENTER", "GOLDENROD_CENTER", "CIANWOOD_CENTER", "BLACKTHORN_CENTER", "LEAGUE_CENTER", prefix = "JO_" },
    { "LAVENDER_TOWN_POKEMON_CENTER_1F", "FUCHSIA_CITY_POKEMON_CENTER_1F", "SAFFRON_CITY_POKEMON_CENTER_1F",
      "VIRIDIAN_CITY_POKEMON_CENTER_1F", "INDIGO_PLATEAU_POKEMON_CENTER_1F", prefix = "FR_" },
  }
  for _, maps in ipairs(regions) do
    for tutor, map in ipairs(maps) do
      local place = Tutors.at(maps.prefix .. map)
      same(place and place[1], tutor, map .. ": whose place it is")
    end
  end
end

local function world(badges)
  local w = { badges = badges, painted = 0, met = false, door = false, walks = {} }
  w.bundle = { scripts = {}, text = {}, events = setmetatable({}, { __index = function(events, map)
    events[map] = {}
    return events[map]
  end }) }
  w.Objects = { runtimeByMap = {} }
  function w.Objects.addRuntimeObject(map, def, owner)
    def.owner, def.id, def.localId = owner, 7, 7
    w.Objects.runtimeByMap[map] = { def }
  end
  function w.Objects.removeRuntimeObject(id) w.removed = id end
  function w.Objects.find(id) return { localId = id, cellX = 11, cellY = 5 } end
  w.env = {
    Objects = w.Objects, Patch = Patch, look = Tutors.LOOK.rse,
    OwSprites = { get = function(id) return id end, prefetch = function(id) return id end,
      setObjectPalette = function() w.painted = w.painted + 1 end },
    Space = { resolveObjectGraphicsId = function() return 16 end },
    Natives = { ALLOW = {}, yieldHost = function(_, _, start) start(function() w.done = true end) return true end },
    Choice = { multi = function(labels, _, cb) w.labels, w.pick = labels, cb end },
    PartyMenu = { show = function(_, _, opts) w.party = opts end },
    toText = function(s) return s end, closeMessage = function() end,
    bundle = function() return w.bundle end, badges = function() return w.badges end,
    currentMap = function() return "EM_VERDANTURF_TOWN_POKEMON_CENTER_1F" end,
    session = function() return { party = {} } end,
    atDoor = function() return w.door end, player = function() return { x = 7, y = 8 } end,
    isFree = function(_, _, to) return to.y <= 7 and not (to.y == 5 and to.x == 10) and not w.crowded end,
    walk = function(_, bytes, done) w.walks[#w.walks + 1] = bytes; done() end,
    setResult = function(_, value) w.result = value end,
    story = { met = function() return w.met end, meet = function() w.met = true end },
  }
  return w
end

local function testPlaces()
  local map = "FR_FUCHSIA_CITY_POKEMON_CENTER_1F"
  local w = world(4)
  Tutors.refresh(w.env, map)
  same(w.Objects.runtimeByMap[map], nil, "four badges: not there")
  w.badges = 5
  Tutors.refresh(w.env, map)
  local def = w.Objects.runtimeByMap[map][1]
  same(def.x .. "," .. def.y, "11,5", "five: at their place")
  same(def.graphicsId, Tutors.GRAPHICS, "with our picture")
  same(w.bundle.scripts[Tutors.KEY][3][1], Tutors.KEY .. ":hello", "the script greets")
  Tutors.refresh(w.env, map)
  same(w.Objects.runtimeByMap[map][1], def, "not added twice")
  w.badges = 0
  Tutors.refresh(w.env, map)
  same(w.removed, 7, "gone in a game with fewer badges")
  Tutors.refresh(w.env, "EM_OLDALE_TOWN_POKEMON_CENTER_1F")
  same(w.Objects.runtimeByMap.EM_OLDALE_TOWN_POKEMON_CENTER_1F, nil, "nobody elsewhere")
end

local function testMenu()
  local w, handlers = world(0), {}
  Tutors.install(w.env, set, { on = function(_, name, fn) handlers[name] = fn end })
  handlers["map.entered"]({ mapId = "EM_VERDANTURF_TOWN_POKEMON_CENTER_1F" })
  same(#w.Objects.runtimeByMap.EM_VERDANTURF_TOWN_POKEMON_CENTER_1F, 1, "comes on entering")
  same(w.painted, 1, "in our colour")
  handlers["map.entered"]({ mapId = "EM_ROUTE_111" })
  same(w.painted, 2, "which is there on every map")
  handlers["map.entered"]({ mapId = "EM_VERDANTURF_TOWN_POKEMON_CENTER_1F" })
  local talk = w.env.Natives.ALLOW["native:" .. Tutors.NATIVE]
  same(talk({}, {}), true, "the script waits for the menu")
  same(table.concat(w.labels, ","), "BUG BITE,VACUUM WAVE,EXIT", "the menu")
  w.pick(1)
  same(w.party.mode .. w.party.tutor, "move_tutor102", "the second move")
  same(w.done, nil, "still waiting for the party menu")
  w.party.onClose()
  same(w.done, true, "done when it closes")
  for _, exit in ipairs({ 2, 127 }) do
    w.party, w.done = nil, nil
    talk({}, {})
    w.pick(exit)
    same(w.party == nil and w.done, true, "EXIT or B: nothing opens")
  end
end

-- The one who teaches it all, for a mod with a place for them.
local function testElsewhere()
  local w = world(0)
  local tutor = Tutors.install(w.env, set, { on = function() end })
  same(tutor.script(), Tutors.ALL_KEY, "their script")
  same(w.bundle.scripts[Tutors.ALL_KEY][5][1], Tutors.ALL_NATIVE, "calls their menu")
  same(#Tutors.lessons(set, 1), tutor.missing() + 2, "two moves need no badge")
  local talk = w.env.Natives.ALLOW["native:" .. Tutors.ALL_NATIVE]
  local function menu(badges)
    w.badges, w.party, w.done = badges, nil, nil
    talk({}, {})
    return table.concat(w.labels, ",")
  end
  same(menu(4), "BUG BITE,VACUUM WAVE,EXIT", "with four badges")
  same(menu(5), "BUG BITE,VACUUM WAVE,SUCKER PUNCH,PSYCHO CUT,MORE,EXIT", "with five, in pages")
  w.pick(4)
  same(table.concat(w.labels, ","), "DUAL CHOP,SEED BOMB,AURA SPHERE,MORE,EXIT", "the second one")
  menu(8)
  for _ = 1, 3 do w.pick(4) end
  same(table.concat(w.labels, ","), records.DRACO_METEOR.name .. ",MORE,EXIT", "with eight, the last of four")
  w.pick(0)
  same(w.party.tutor, 113, "teaches its move")
  menu(8)
  w.pick(4); w.pick(4); w.pick(4); w.pick(1)
  same(w.labels[1], "BUG BITE", "and round again")
  w.pick(5)
  same(w.party == nil and w.done, true, "EXIT")
  same(w.met, false, "they are not the tutor one is to meet")
end

-- The first tutor of the save introduces themselves, once.
local function testIntro()
  local w, handlers = world(8), {}
  local hello = Tutors.KEY .. ":hello"
  Tutors.install(w.env, set, { on = function(_, name, fn) handlers[name] = fn end })
  handlers["map.entered"]({ mapId = "EM_VERDANTURF_TOWN_POKEMON_CENTER_1F" })
  same(w.bundle.text[hello], TutorIntro.text("EM_VERDANTURF_TOWN_POKEMON_CENTER_1F", 1, "asked"),
    "the first one's introduction")
  same(w.met, false, "not met until talked to")
  w.env.Natives.ALLOW["native:" .. Tutors.NATIVE]({}, {})
  same(w.met, true, "met once the greeting is read")
  same(w.bundle.text[hello]:match("^I teach moves") ~= nil, true, "then the short greeting")
  handlers["map.entered"]({ mapId = "EM_LILYCOVE_CITY_POKEMON_CENTER_1F" })
  same(w.bundle.text[hello]:match("^I teach moves") ~= nil, true, "and from the others too")
  w.met = false
  handlers["map.reloaded"]({ mapId = "JO_LEAGUE_CENTER" })
  same(w.bundle.text[hello]:find("One is in AZALEA,\none in GOLDENROD,", 1, true) ~= nil, true,
    "another save: the introduction again, with that region's towns")
end

-- Coming in by the door: they walk up to the player and back.
local function testVisit()
  local map, w, handlers = "EM_VERDANTURF_TOWN_POKEMON_CENTER_1F", world(0), {}
  w.env.currentMap = function() return map end
  Tutors.install(w.env, set, { on = function(_, name, fn) handlers[name] = fn end })
  local function waiting()
    local scripts = w.bundle.events[map].mapScripts
    return #(scripts and scripts.onFrame or {})
  end
  local function call(name) return w.env.Natives.ALLOW["native:" .. TutorVisit[name]]({}, {}) end
  handlers["map.entered"]({ mapId = map })
  same(waiting(), 0, "not by the door: no visit")
  w.door = true
  handlers["map.entered"]({ mapId = map })
  handlers["map.reloaded"]({ mapId = map })
  same(waiting(), 1, "by the door: one visit")
  w.crowded = true
  call("COME")
  same(w.result .. "," .. #w.walks .. "," .. waiting(), "0,0,0", "no way through: they stay, and it does not repeat")
  w.crowded = false
  handlers["map.entered"]({ mapId = map })
  call("COME")
  same(w.result, 1, "they come")
  same(#w.walks[1], 9, "surprised, six steps, looks down, end")
  same(w.met, false, "not met until they have spoken")
  call("LEAVE")
  same(#w.walks[2], 8, "and the same steps back")
  same(w.met, true, "met")
  handlers["map.entered"]({ mapId = map })
  same(waiting(), 0, "once a save")
end

local function testPath()
  local function open(_, to) return to.x >= 0 and to.x <= 3 and to.y >= 0 and to.y <= 3 and to.y ~= 1 end
  same(TutorVisit.path({ x = 0, y = 0 }, { x = 0, y = 3 }, open), nil, "a wall across: no way")
  local function gap(from, to) return open(from, to) or to.x == 3 and to.y == 1 end
  local path = TutorVisit.path({ x = 0, y = 0 }, { x = 2, y = 3 }, gap)
  same(#path, 7, "round it")
  local there, back = TutorVisit.steps(path)
  same(there[2] .. "," .. there[5], "19,16", "right, then down")
  same(back[1] .. "," .. back[7], "19,18", "back: right first, left last")
end

-- Every place has a region, its tutor is not their own friend, and the
-- towns named are where the others are.
local function testFriends()
  local prefixes = { "EM_", "RU_", "SA_", "FR_", "LG_", "JO_" }
  for _, prefix in ipairs(prefixes) do
    local friends = TutorIntro.friends(prefix .. "ANY", 5)
    same(#friends, 4, prefix .. ": four friends")
    for tutor, where in ipairs(friends) do
      local town = where:sub(4)
      local found
      for map, place in pairs(Tutors.PLACES) do
        if map:sub(1, #town) == town then found = place[1] end
      end
      same(found, tutor, prefix .. town .. ": whose town it is")
    end
  end
  same(TutorIntro.text("XX_ANY", 1), nil, "no region: no introduction")
  for _, ending in ipairs({ "asked", "visit" }) do
    for line in (TutorIntro.text("EM_ANY", 1, ending):gsub("\\p", "\n") .. "\n"):gmatch("(.-)\n") do
      same(#line <= 38, true, "fits the box: " .. line)
    end
  end
end

local function testMoves()
  local on = true
  local env = { Patch = Patch, on = function() return on end, learners = { BUG_BITE = { [10] = true } },
    MoveLearn = { tutorMove = function(n) return n == 0 and 5 or nil end,
      canLearnTutorMove = function(_, n) return n == 0 end } }
  Tutors.installMoves(env, set)
  local Learn = env.MoveLearn
  same(Learn.tutorMove(101), records.BUG_BITE.number, "our move")
  same(Learn.tutorMove(0), 5, "the game's move")
  same(Learn.canLearnTutorMove(10, 101), true, "who learns ours")
  same(Learn.canLearnTutorMove(1, 101), false, "who does not")
  same(Learn.canLearnTutorMove(1, 0), true, "the game's own")
  on = false
  same(Learn.canLearnTutorMove(10, 101), false, "NEW MOVES off: nobody")
end

local function testLook()
  local w = world(0)
  Tutors.installLook(w.env, Tutors.LOOK.rse)
  same(w.env.OwSprites.get(Tutors.GRAPHICS), 44, "our picture is the Black Belt's")
  same(w.env.OwSprites.get(12), 12, "others are theirs")
  local resolve = w.env.Space.resolveObjectGraphicsId
  same(resolve({ graphicsId = Tutors.GRAPHICS }), Tutors.GRAPHICS, "the engine keeps our number")
  same(resolve({ graphicsId = 500 }), 16, "and changes the others as before")
  for family, look in pairs(Tutors.LOOK) do same(#look.from, #look.colours, family .. ": a colour for each") end
end

-- The games' own tutors, dressed as the new ones.
local function testOld()
  local function person(x, y, region) return { x = x, y = y, graphicsId = 17, graphics = 17, region = region } end
  local tutor, neighbour, kanto = person(13, 7), person(12, 7), person(47, 3, "kanto")
  local events = { EM_MAUVILLE_CITY = { objects = { neighbour, tutor } }, FR_ROUTE_4 = { objects = { kanto } },
    JO_MAUVILLE_CITY = { objects = { person(13, 7) } }, EM_ROUTE_111 = {}, EM_PACIFIDLOG_TOWN_POKEMON_CENTER_1F = {} }
  local w, handlers = world(0), {}
  w.env.Space.ensureBundle = function() return { events = events } end
  Tutors.install(w.env, set, { on = function(_, name, fn) handlers[name] = fn end })
  handlers["game.ready"]({})
  same(tutor.graphicsId .. "," .. tutor.graphics, "9044,9044", "a tutor of Emerald's")
  same(kanto.graphicsId, Tutors.GRAPHICS, "one of Kanto's")
  same(kanto.region, nil, "whose number is no longer Kanto's")
  same(neighbour.graphicsId, 17, "who stands beside stays the same")
  same(events.JO_MAUVILLE_CITY.objects[1].graphicsId, 17, "and other regions' maps")
  same(OldTutors.dress(events, Tutors.GRAPHICS), 2, "again, the same two")
  local count = 0
  for _, places in pairs(OldTutors.PLACES) do count = count + #places end
  same(count, 28, "sixteen in Kanto and twelve in Hoenn")
end

testOld(); testRows(); testRegions(); testPlaces(); testMenu(); testElsewhere(); testIntro(); testVisit()
testPath(); testFriends(); testMoves(); testLook()
print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
