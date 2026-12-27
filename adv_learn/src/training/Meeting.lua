-- The first time in: the family is by the door, the old man comes up and
-- says who they are, and they walk to their places by the wall.
--
-- It is one of the map's own "on frame" scripts, which the engine starts as
-- soon as the player is through the door, and it is taken out when it ends.
local Meeting = {}

Meeting.KEY = "adv_learn:meeting"
Meeting.CELLS = { { 7, 6 }, { 6, 6 }, { 5, 6 } }  -- the door is at 7,8
Meeting.NATIVE = 0x7AD0100  -- the script's call when it is over

local CORRIDOR = 4  -- the row they walk along
local LOOK_LEFT, DOWN, UP, RIGHT, SURPRISED, END = 0x02, 0x10, 0x11, 0x13, 0x62, 0xFE
local EVERYBODY = 0

local function times(bytes, byte, count)
  for _ = 1, count do bytes[#bytes + 1] = byte end
end

-- From a cell to the wall: up to the corridor, along it, and to its row.
function Meeting.path(from, to)
  local bytes = {}
  times(bytes, UP, from[2] - CORRIDOR)
  times(bytes, RIGHT, to[1] - from[1])
  times(bytes, to[2] < CORRIDOR and UP or DOWN, math.abs(to[2] - CORRIDOR))
  times(bytes, LOOK_LEFT, 1)
  return bytes
end

local function move(rows, id, bytes)
  bytes[#bytes + 1] = END
  rows[#rows + 1] = { op = "applymovement", id, bytes }
end

-- The old man sees the player at the door and comes closer.
function Meeting.welcome(ids)
  local rows = { { op = "lockall" } }
  for _, step in ipairs({ SURPRISED, DOWN }) do
    move(rows, ids[1], { step })
    rows[#rows + 1] = { op = "waitmovement", ids[1] }
  end
  return rows
end

-- `ids`: the people's local ids; `texts`: the keys of what he says; `cells`:
-- their places by the wall.
function Meeting.script(ids, texts, cells)
  local rows = Meeting.welcome(ids)
  local function add(op, value) rows[#rows + 1] = { op = op, value } end
  for _, key in ipairs(texts) do
    add("message", key)
    add("waitmessage")
    add("waitbuttonpress")
  end
  add("closemessage")
  for i, id in ipairs(ids) do
    local from = Meeting.CELLS[i]
    if i == 1 then from = { from[1], from[2] + 1 } end  -- he came closer
    move(rows, id, Meeting.path(from, cells[i]))
  end
  add("waitmovement", EVERYBODY)
  add("callnative", Meeting.NATIVE)
  add("releaseall")
  add("end")
  return rows
end

-- Takes a script of ours off the map's door: the meeting, or the one of `key`.
function Meeting.withdraw(bundle, mapId, key)
  local scripts = bundle.events[mapId].mapScripts
  for i = #(scripts and scripts.onFrame or {}), 1, -1 do
    if scripts.onFrame[i].script == (key or Meeting.KEY) then table.remove(scripts.onFrame, i) end
  end
end

-- Leaves `script` at the map's door: it starts as soon as the player is in.
function Meeting.wait(bundle, mapId, key, script)
  local events = bundle.events[mapId]
  bundle.scripts[key] = script
  events.mapScripts = events.mapScripts or {}
  events.mapScripts.onFrame = events.mapScripts.onFrame or {}
  table.insert(events.mapScripts.onFrame, { var = 1, value = 1, script = key })  -- always
end

-- `words`, what he says; `cells`, the places by the wall; `toText(s)` makes
-- the engine's text.
function Meeting.prepare(bundle, mapId, ids, cells, words, toText)
  local texts = {}
  for i, text in ipairs(words) do
    texts[i] = Meeting.KEY .. ":" .. i
    bundle.text[texts[i]] = toText(text)
  end
  Meeting.wait(bundle, mapId, Meeting.KEY, Meeting.script(ids, texts, cells))
end

return Meeting
