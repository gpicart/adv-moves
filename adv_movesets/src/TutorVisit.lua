-- The first tutor of the save does not wait to be talked to: when the
-- player comes in by the door they walk up, introduce themselves and go
-- back to their place.
--
-- It is one of the map's own "on frame" scripts, which the engine starts as
-- soon as the player is through the door, and it is taken out when it ends.
local TutorVisit = {}

TutorVisit.KEY = "adv_movesets:tutor:visit"
-- The script's calls; 0x7AD0002 to 0x7AD0200 are adv_learn's, and
-- 0x7AD0302 is Tutors.ALL_NATIVE.
TutorVisit.COME, TutorVisit.LEAVE = 0x7AD0300, 0x7AD0301

local RESULT, EQUAL, STAYED = 0x800D, 1, 0
local LOOK_DOWN, SURPRISED, END = 0x00, 0x62, 0xFE
-- Each way: its step's byte, and the one that undoes it.
local WAYS = {
  { x = 0, y = 1, byte = 0x10, back = 0x11 }, { x = 0, y = -1, byte = 0x11, back = 0x10 },
  { x = -1, y = 0, byte = 0x12, back = 0x13 }, { x = 1, y = 0, byte = 0x13, back = 0x12 },
}

-- The steps from the cell the search reached back to where it began.
local function unwind(cell)
  local ways = {}
  while cell.way do
    table.insert(ways, 1, cell.way)
    cell = cell.from
  end
  return ways
end

-- The shortest way between two cells, or nil.  isFree(from, to, way).
function TutorVisit.path(from, to, isFree)
  local queue, seen = { from }, { [from.x .. "," .. from.y] = true }
  for _, cell in ipairs(queue) do  -- grows as it goes
    if cell.x == to.x and cell.y == to.y then return unwind(cell) end
    for _, way in ipairs(WAYS) do
      local next = { x = cell.x + way.x, y = cell.y + way.y, from = cell, way = way }
      local key = next.x .. "," .. next.y
      if not seen[key] and isFree(cell, next, way) then
        seen[key] = true
        queue[#queue + 1] = next
      end
    end
  end
end

-- The movements of the way there and of the way back.
function TutorVisit.steps(path)
  local there, back = { SURPRISED }, {}
  for i, way in ipairs(path) do
    there[#there + 1] = way.byte
    back[#path - i + 1] = way.back
  end
  there[#there + 1], there[#there + 2] = LOOK_DOWN, END
  back[#back + 1], back[#back + 2] = LOOK_DOWN, END
  return there, back
end

local function script(words)
  local key = TutorVisit.KEY
  return {
    { op = "lockall" }, { op = "callnative", TutorVisit.COME },
    { op = "compare_var_to_value", RESULT, STAYED }, { op = "goto_if", EQUAL, key .. ":end" },
    { op = "message", words }, { op = "waitmessage" }, { op = "waitbuttonpress" }, { op = "closemessage" },
    { op = "callnative", TutorVisit.LEAVE }, { op = "goto", key .. ":end" },
  }
end

local function frames(bundle, mapId)
  local events = bundle.events[mapId]
  events.mapScripts = events.mapScripts or {}
  events.mapScripts.onFrame = events.mapScripts.onFrame or {}
  return events.mapScripts.onFrame
end

function TutorVisit.withdraw(bundle, mapId)
  local list = frames(bundle, mapId)
  for i = #list, 1, -1 do
    if list[i].script == TutorVisit.KEY then table.remove(list, i) end
  end
end

-- Leaves the visit at the map's door.  `text`: what they say.
function TutorVisit.wait(bundle, mapId, text)
  local key = TutorVisit.KEY
  local words = key .. ":words"
  bundle.text[words] = text
  bundle.scripts[key] = script(words)
  bundle.scripts[key .. ":end"] = { { op = "releaseall" }, { op = "end" } }
  table.insert(frames(bundle, mapId), { var = 1, value = 1, script = key })  -- always
end

-- env = { Natives, bundle(), currentMap(), setResult(ctx, value),
--         tutor(): their person on the map; player(): { x, y };
--         isFree(tutor, from, to, way); walk(tutor, bytes, done); meet() }
function TutorVisit.install(env)
  local allow, yield, back = env.Natives.ALLOW, env.Natives.yieldHost, nil
  allow["native:" .. TutorVisit.COME] = function(ctx, adapters)
    TutorVisit.withdraw(env.bundle(), env.currentMap())
    local tutor, player = env.tutor(), env.player()
    local path = tutor and TutorVisit.path({ x = tutor.cellX, y = tutor.cellY }, { x = player.x, y = player.y - 1 },
      function(...) return env.isFree(tutor, ...) end)
    env.setResult(ctx, path and STAYED + 1 or STAYED)
    if not path then return false end
    local there
    there, back = TutorVisit.steps(path)
    return yield(ctx, adapters, function(done) env.walk(tutor, there, done) end)
  end
  allow["native:" .. TutorVisit.LEAVE] = function(ctx, adapters)
    env.meet()
    return yield(ctx, adapters, function(done) env.walk(env.tutor(), back, done) end)
  end
end

return TutorVisit
