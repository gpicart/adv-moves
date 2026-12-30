-- NEW MOVES' records (src/newmoves/<Type>.lua) against the format of
-- docs/dev/new-moves.md, and the pure parts: numbers, flags, text, the
-- animation kit and the way back to Gen 3 moves.  The battle itself is the
-- driver's job (tests/drivers/new_moves.lua).
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. package.path
local function load(name) return require("adv_movesets.src." .. name) end
local NewMoves, Ids = load("NewMoves"), load("newmoves.Ids")
local AnimKit, StandIn = load("newmoves.AnimKit"), load("newmoves.StandIn")
local EffectIds = require("src.core.game3.battle.effect_ids")
local set = NewMoves.collect(load)

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

-- The numbers, which saves keep: the ends and one in the middle pinned.
check(#Ids.LIST == 76, "76 moves: " .. #Ids.LIST)
check(Ids.NUMBER.PIXIE_SLAP == 355 and Ids.NUMBER.DRACO_METEOR == 397 and Ids.NUMBER.TRICK_ROOM == 429
  and Ids.NUMBER.SOUL_WISP == 430,
  "fixed numbers: " .. tostring(Ids.NUMBER.DRACO_METEOR))

-- Every record.
local TYPES = { "NORMAL", "FIRE", "WATER", "ELECTRIC", "GRASS", "ICE", "FIGHTING", "POISON", "GROUND", "FLYING",
  "PSYCHIC", "BUG", "ROCK", "GHOST", "DRAGON", "DARK", "STEEL", "FAIRY" }
local FIELDS = { id = 1, number = 1, name = 1, type = 1, power = 1, accuracy = 1, pp = 1, category = 1, contact = 1,
  sound = 1, effect = 1, chance = 1, priority = 1, target = 1, flags = 1, description = 1, standIn = 1, anim = 1,
  before = 1, after = 1, powerRule = 1, battlers = 1, status = 1, accuracyChecked = 1, missText = 1,
  install = 1 }
local isType = {}
for _, name in ipairs(TYPES) do isType[name] = true end
local function integer(v, low, high) return type(v) == "number" and v % 1 == 0 and v >= low and v <= high end
local function checkRecord(id, rec)
  local function want(ok, what) check(ok, id .. ": " .. what) end
  for field in pairs(rec) do want(FIELDS[field], "unknown field " .. field) end
  want(type(rec.name) == "string" and #rec.name <= 12 and rec.name == rec.name:upper(),
    "name in capitals, 12 letters at most")
  want(isType[rec.type], "type")
  want(integer(rec.power, 0, 250), "power")
  want(integer(rec.accuracy, 0, 100), "accuracy")
  want(rec.accuracy > 0 or rec.effect == "ALWAYS_HIT" or rec.power == 0, "accuracy 0 needs ALWAYS_HIT")
  want(integer(rec.pp, 1, 40) and rec.pp % 5 == 0, "PP")
  want(integer(rec.priority or 0, -7, 5), "priority")
  want(rec.category == (rec.power == 0 and "status" or rec.category)
    and (rec.category == "physical" or rec.category == "special" or rec.category == "status"), "category")
  want(rec.power > 0 or not rec.contact, "a status move makes no contact")
  want(rec.effect == nil or type(EffectIds[rec.effect]) == "number", "native effect " .. tostring(rec.effect))
  want(rec.target == nil or NewMoves.TARGET[rec.target], "target")
  want(type(rec.standIn) == "string" and not Ids.NUMBER[rec.standIn], "stand-in is a Gen 3 move")
  want(type(rec.anim) == "string" or type(rec.anim) == "function", "animation")
  want(not rec.status or rec.power == 0, "`status` is for status moves")
  for game, box in pairs(NewMoves.LINES) do
    local lines = NewMoves.wrapText(rec.description or "", box.width)
    want(#lines >= 1 and #lines <= box.lines, ("description: %d lines in %s"):format(#lines, game))
    for _, line in ipairs(lines) do want(#line <= box.width, "description: " .. line) end
  end
end
local count = 0
for id, rec in pairs(set.records) do count = count + 1; checkRecord(id, rec) end
check(count >= 2, "records found: " .. count)

-- Flags: the native ones of a contact attack (Tackle's 51 with King's
-- Rock) and of a move on the user.
check(NewMoves.flagsOf({ power = 40, contact = true }) == 1 + 2 + 16 + 32, "a plain contact attack")
check(NewMoves.flagsOf({ power = 40, effect = "BURN_HIT" }) == 2 + 16, "no King's Rock with an effect")
check(NewMoves.flagsOf({ power = 0, target = "user" }) == 8, "a move on the user")
check(NewMoves.flagsOf({ power = 40, flags = { protect = false } }) == 16 + 32, "a flag taken out")

-- A status move's rule: its animation first and only once.
local function runStatus(status)
  local log = {}
  local M = setmetatable({ move = { numId = 1 }, adapter = { sayFail = function() log[#log + 1] = "fail" end } },
    { __index = { attackAnimation = function() log[#log + 1] = "anim" end } })
  local engine = { runPrimary = function(m, record)
    if not record.run().failed then m:attackAnimation() end
    return true
  end }
  local env = { Hit = {}, Damage = {}, ModBattle = engine, Fx = { stage = function() log[#log + 1] = "stage" end },
    Patch = { wrap = function(owner, name, _, fn)
      local original = owner[name]
      owner[name] = function(...) return fn(original, ...) end
    end } }
  load("newmoves.Rules").install(env, { byNumber = { { status = status } } })
  check(engine.runPrimary(M, {}) and rawget(M, "attackAnimation") == nil, "the engine's move is left as it was")
  return table.concat(log, " ")
end
check(runStatus(function(M, fx) M:attackAnimation(); fx.stage() end) == "anim stage", "animation, then the stages")
check(runStatus(function(_, fx) fx.stage() end) == "stage anim", "the engine plays an animation the rule left out")
check(runStatus(function() return "fail" end) == "fail", "a status move that fails")

-- The animation kit, on a small pack.
local pack = {
  A = { { op = "loadspritegfx", tag = "X" }, { op = "choosetwoturnanim", label1 = 1, label2 = 2 }, { op = "end" } },
  B = { { op = "delay", frames = 3 }, { op = "end" } },
  J = { { op = "jumpifmoveturn", turn = 1, label = 1 }, { op = "end" } },
}
local labels = {
  [1] = { { op = "playsewithpan", se = 1 }, { op = "goto", label = 3 } },
  [2] = { { op = "playsewithpan", se = 2 }, { op = "goto", label = 3 } },
  [3] = { { op = "clearmonbg" }, { op = "end" } },
}
local function native(name) return pack[name] end
local function ops(script)
  local out = {}
  for _, op in ipairs(script) do out[#out + 1] = op.op .. (op.se or "") end
  return table.concat(out, " ")
end
check(AnimKit.build("A", native, labels) == pack.A, "a name plays the native script")
local joined = AnimKit.build(function(kit)
  return kit.join(kit.paint(kit.of("A"), { X = kit.rgb(31, 0, 0) }), kit.of("B"))
end, native, labels)
check(ops(joined) == "loadspritegfx createvisualtask playsewithpan1 clearmonbg waitforvisualfinish delay "
  .. "waitforvisualfinish end", "joined and painted: " .. ops(joined))
local second = AnimKit.build(function(kit) return kit.of("A", 1) end, native, labels)
check(ops(second):find("playsewithpan2", 1, true), "the second version of a two-turn animation")
check(not pcall(AnimKit.build, function(kit) return kit.join(kit.of("J")) end, native, labels),
  "a script with a jump that depends on the battle is not joined")
local swapped = AnimKit.build(function(kit) return kit.swap(kit.of("A"), "X", "Y") end, native, labels)
check(swapped[1].tag == "Y" and pack.A[1].tag == "X", "a sheet swapped, on a copy")

local PINK = 31 + 16 * 32 + 24 * 1024
local flurry = AnimKit.build(function(kit)
  return kit.flurry({ { x = 1, y = 2, part = "fist" }, { x = 0, y = 0, part = "kick" } }, { flash = PINK })
end, native, labels)
local fists = 0
for _, op in ipairs(flurry) do if op.tag == "HANDS_AND_FEET" and op.op == "createsprite" then fists = fists + 1 end end
check(fists == 2 and flurry[#flurry].op == "end", "a flurry lands every blow and ends")

-- A script of its own, from one native sprite found through a call.
pack.C = { { op = "call", label = 4 }, { op = "end" } }
labels[4] = { { op = "createsprite", template = "gStarSpriteTemplate", callback = "Star", tag = "STAR", tag_idx = 9,
  animBattler = "target", subpriority = 2, w = 8, h = 8, args = { 1, 2 } }, { op = "return" } }
local own = AnimKit.build(function(kit)
  local star = kit.part("C", "Star")
  return kit.script({ star(), { kit.delay(2), star({ 5 }, { on = "user", tag = "MOON" }) },
    kit.sound("SE_M_GUST", "user") },
    { colors = { STAR = PINK }, behind = "target" })
end, native, labels)
check(ops(own) == "loadspritegfx createvisualtask loadspritegfx monbg setalpha createsprite delay createsprite "
  .. "playsewithpanSE_M_GUST waitforvisualfinish clearmonbg blendoff end", "a script of parts: " .. ops(own))
check(own[6].args[2] == 2 and own[8].args[1] == 5 and own[8].tag == "MOON" and own[8].tag_idx == nil
  and own[8].animBattler == "attacker" and own[8].callback == "Star", "a part keeps what is not changed")
check(labels[4][1].args[1] == 1 and labels[4][1].tag == "STAR", "the native sprite is left alone")
local first, last = { { op = "end" } }, { { op = "end" } }
local turns = AnimKit.build(function(kit) return kit.byTurn(first, last) end, native, labels)
check(ops(turns) == "jumpifmoveturn jumpifmoveturn end" and turns[1].turn == 0 and turns[2].turn == 1
  and labels[turns[1].label] == first and labels[turns[2].label] == last, "a script for each hit")
local sides = AnimKit.build(function(kit) return kit.bySide(first, last) end, native, labels)
check(ops(sides) == "createvisualtask jumpargeq end" and labels[sides[2].label] == last and #first == 1,
  "a script for each side")

-- Water drawn by hand, from either side: Scald's jet gets to the target and
-- ends; Aqua Tail's tail goes through it and ends.
local Shapes = load("newmoves.WaterShapes")
local function touches(pixels, x, y)
  for _, pixel in ipairs(pixels) do
    if math.abs(pixel[1] - x) <= 2 and math.abs(pixel[2] - y) <= 2 then return true end
  end
  return false
end
for _, way in ipairs({ 1, -1 }) do
  local dx, dy = 96 * way, -44 * way
  check(not touches(Shapes.jetAt(5, 30, dx, dy), dx, dy) and touches(Shapes.jetAt(20, 30, dx, dy), dx, dy),
    "the jet gets to the target")
  check(Shapes.jetAt(50, 30, dx, dy) == nil, "the jet ends")
  local hit = false
  for frame = 0, 26 do hit = hit or touches(Shapes.tailAt(frame, way), 0, 0) end
  check(hit and not touches(Shapes.tailAt(0, way), 0, 0), "the tail comes round to the target")
  check(Shapes.tailAt(27, way) == nil, "the tail ends")
end

-- Aqua Jet's jet leaves from the user, gets to the target without going
-- past it, and ends, as its burst does; Struggle Bug's rays start at the
-- user and all go through the target.
local Jet, Rays = load("newmoves.AquaJet"), load("newmoves.BugRays")
for _, way in ipairs({ 1, -1 }) do
  local dx, dy = 104 * way, -40 * way
  local function jet(frame)
    local part = math.min(1, frame / Jet.FLIGHT)
    return Jet.jetAt(frame, 72 * way * part, -28 * way * part, dx, dy)
  end
  check(touches(jet(0), 0, 0) and not touches(jet(0), dx, dy), "the jet starts over the user")
  check(touches(jet(Jet.FLIGHT), dx, dy) and not touches(jet(Jet.FLIGHT), dx * 1.2, dy * 1.2),
    "the jet stops at the target")
  check(jet(40) == nil and Jet.burstAt(40) == nil and Jet.coilAt(40, true) == nil, "Aqua Jet's water ends")
  for i = 1, 13 do
    local ray = Rays.way(i, 0, 0, dx, dy)
    local x, y = Rays.at(ray, Rays.head(ray, i, 0))
    local tx, ty = Rays.at(ray, Rays.head(ray, i, 80))
    check(math.abs(x) + math.abs(y) < 16 and math.abs(tx - dx) + math.abs(ty - dy) < 24,
      "ray " .. i .. " goes from the user to the target")
  end
end

-- Power Whip's vine is not on the target until its lash, and goes back;
-- Brave Bird's bird comes from above and leaves past the target.
local Vine, Bird = load("newmoves.Vine"), load("newmoves.BlueBird")
for _, way in ipairs({ 1, -1 }) do
  local dx, dy = 94 * way, -58 * way
  check(not touches(Vine.pixelsAt(Vine.CURL, dx, dy), dx, dy) and touches(Vine.pixelsAt(Vine.HIT, dx, dy), dx, dy),
    "the vine lands on the target")
  check(Vine.pixelsAt(Vine.HIT + 20, dx, dy) == nil, "the vine goes back")
  check(not touches(Bird.pixelsAt(2, way), 0, 0) and touches(Bird.pixelsAt(Bird.HIT, way), 0, 0),
    "the bird gets to the target")
  check(Bird.pixelsAt(30, way) == nil, "the bird leaves")
end

-- Ice Shard's ice freezes round the user, gets to the target and is gone.
local Shards = load("newmoves.IceShards")
for _, way in ipairs({ 1, -1 }) do
  local dx, dy = 104 * way, -40 * way
  local early, landed = Shards.pixelsAt(Shards.LAUNCH, dx, dy), false
  for frame = Shards.LAUNCH, Shards.LAUNCH + 20 do
    landed = landed or touches(Shards.pixelsAt(frame, dx, dy), dx, dy)
  end
  check(#early > 0 and not touches(early, dx, dy) and landed, "the shards leave the user for the target")
  check(Shards.pixelsAt(80, dx, dy) == nil, "the ice is gone")
end

-- The drawings made of pixels: each one leaves the user, gets to the target
-- and is over.
local Blades, Whirl = load("newmoves.Blades"), load("newmoves.Whirl")
local CROSSING = {
  blades = function(frame, dx, dy) return Blades.thrownAt(frame, dx, dy, Blades.AIR) end,
  whirl = Whirl.pixelsAt,
  soul = load("newmoves.SoulWisp").pixelsAt,
}
for name, shape in pairs(CROSSING) do
  for _, way in ipairs({ 1, -1 }) do
    local dx, dy, landed, frame = 104 * way, -40 * way, false, 0
    check(not touches(shape(0, dx, dy), dx, dy), name .. " starts at the user")
    while shape(frame, dx, dy) and frame < 200 do
      landed, frame = landed or touches(shape(frame, dx, dy), dx, dy), frame + 1
    end
    check(landed and frame < 200, name .. " gets to the target and ends")
  end
end
local Stones, Shell = load("newmoves.StoneSpikes"), load("newmoves.Shell")
check(#Stones.pixelsAt(34, true) > 500 and #Stones.pixelsAt(34, false) > 500 and not Stones.pixelsAt(80, true),
  "stones on both sides of the target, then none")
check(#Shell.pixelsAt(12) > #Shell.pixelsAt(0) and #Shell.pixelsAt(60) < #Shell.pixelsAt(12)
  and not Shell.pixelsAt(80), "the shell closes, breaks and is gone")
check(#Blades.darkAt(5, 1) == #Blades.darkAt(5, -1) and not Blades.darkAt(60, 1), "the dark cuts, from either side")

local over = AnimKit.build(function(kit)
  return kit.script({ kit.background(9, { kit.delay(1) }, { 256, 0 }) })
end, native, labels)
check(ops(over) == "fadetobg waitbgfadeout createvisualtask waitbgfadein delay waitforvisualfinish restorebg "
  .. "waitbgfadeout setarg waitbgfadein waitforvisualfinish end", "steps over a background: " .. ops(over))
pack.D = { { op = "choosetwoturnanim", label1 = 1, label2 = 4 }, { op = "end" } }
check(AnimKit.build(function(kit) return kit.script({ kit.part("D", "Star")() }) end, native, labels)[2].callback
  == "Star", "a sprite of a two-turn move's second turn")
check(not pcall(AnimKit.build, function(kit) return kit.part("B", "Star") end, native, labels),
  "a sprite that is not there is an error")

check(AnimKit.shade(0, PINK) == 0 and AnimKit.shade(32767, PINK) == 32767, "black and white stay")
check(AnimKit.shade(31, PINK) == PINK, "a pure red turns into the colour")

-- Back to Gen 3 moves.
local standIn = { [357] = 36, [368] = 276 }
local function standInOf(n) return standIn[n or -1] end
local function ppOf() return 5 end
local mon = { moves = { 357, 33, 368 }, pp = { 9, 30, 2 }, maxPp = { 10, 35, 5 } }
check(StandIn.convert(mon, standInOf, ppOf) == 2, "two moves turned back")
check(mon.moves[1] == 36 and mon.moves[2] == 33 and mon.moves[3] == 276, "each to its stand-in")
check(mon.pp[1] == 5 and mon.maxPp[1] == 5 and mon.pp[3] == 2, "PP within the stand-in's")
local twice = { moves = { 357, 36, 33 }, pp = { 9, 20, 30 }, maxPp = { 10, 20, 35 } }
StandIn.convert(twice, standInOf, ppOf)
check(twice.moves[1] == 36 and twice.moves[2] == 33 and twice.moves[3] == nil and twice.pp[1] == 20,
  "a stand-in it already knows: the slot goes")
local seen = 0
StandIn.eachMon({ party = { { moves = {} } }, storage = { boxes = { { mons = { [4] = { moves = {} } } } } } },
  { a = { moves = {} } }, function() seen = seen + 1 end)
check(seen == 3, "party, boxes and Day-Care: " .. seen)

-- A move of the games drawn anew (Redrawn.lua): only with NEW MOVES on, and
-- its own animation if the new one fails to build.
local function scriptOf(number, on, anim)
  local env = { Anim = { _pack = { moves = {}, labels = {} }, scriptForMove = function() return "own" end },
    AnimKit = { install = function() end, build = function(how) return how() end },
    Patch = { wrap = function(at, name, _, by)
      local original = at[name]
      at[name] = function(...) return by(original, ...) end
    end } }
  NewMoves.installAnimations(env, { on = on, byNumber = {}, redrawn = { [89] = { id = "X", anim = anim } } })
  return env.Anim.scriptForMove(number)
end
local function anew() return "anew" end
check(set.redrawn[89].id == "EARTHQUAKE" and set.redrawn[89].install, "Earthquake is drawn anew")
check(scriptOf(89, true, anew) == "anew" and scriptOf(88, true, anew) == "own", "that move and no other")
check(scriptOf(89, false, anew) == "own", "NEW MOVES off: the game's own")
check(scriptOf(89, true, function() error("broken") end) == "own", "one that fails: the game's own")

print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
