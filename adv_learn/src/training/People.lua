-- Puts the family in the Pokemon Center.  They are the engine's runtime
-- objects, which a save does not hold: `People:refresh` puts them there on
-- entering the map.
local People = {}
People.__index = People

People.OWNER = "adv_learn.training"
local TAG = "adv_learn.training"
local FACE_DOWN, FACE_LEFT, ELEVATION = 8, 9, 3

-- env = { Objects, OwSprites, Space, Patch, kind ("rse" or "frlg"),
--         bundle(), badges(mapId), on(), met(), atDoor(), toText(s),
--         isGiftDue(), whether they have the items to give }
function People.new(env, Family, Meeting, Gift)
  return setmetatable({ env = env, family = Family, meeting = Meeting, gift = Gift }, People)
end

function People.key(id) return People.OWNER .. ":" .. id end

-- Our picture numbers stand for the game's own people; the engine draws
-- them with the colours set by `dress`.  Space turns a number past the
-- game's own into a stock one: not ours.
function People:installLooks()
  local env, stock = self.env, {}
  for _, row in ipairs(self.family.ROWS) do stock[row.graphics] = row.look[env.kind].graphics end
  for _, name in ipairs({ "get", "prefetch" }) do
    env.Patch.wrap(env.OwSprites, name, TAG, function(original, id, ...)
      return original(stock[tonumber(id)] or id, ...)
    end)
  end
  env.Patch.wrap(env.Space, "resolveObjectGraphicsId", TAG, function(original, object, ...)
    if object and stock[object.graphicsId] then return object.graphicsId end
    return original(object, ...)
  end)
end

function People:dress()
  for _, row in ipairs(self.family.ROWS) do
    local look = row.look[self.env.kind]
    self.env.OwSprites.setObjectPalette(row.graphics, People.key(row.id), look.colours, look.from)
  end
end

local function ours(env, mapId)
  local list = {}
  for _, def in ipairs(env.Objects.runtimeByMap[mapId] or {}) do
    if def.owner == People.OWNER then list[#list + 1] = def end
  end
  return list
end

function People:remove(mapId)
  for _, def in ipairs(ours(self.env, mapId)) do self.env.Objects.removeRuntimeObject(def.id, People.OWNER) end
end

-- Each one at `cells[i]`, looking `facing`.
function People:place(mapId, cells, facing)
  for i, row in ipairs(self.family.ROWS) do
    self.env.Objects.addRuntimeObject(mapId, {
      x = cells[i][1], y = cells[i][2], elevation = ELEVATION,
      graphicsId = row.graphics, graphics = row.graphics,
      movementType = facing, rangeX = 0, rangeY = 0, scriptKey = People.key(row.id),
    }, People.OWNER)
  end
end

function People:wallCells(wall)
  local cells = {}
  for i in ipairs(self.family.ROWS) do cells[i] = { wall, self.family.TOP + i - 1 } end
  return cells
end

-- After the meeting, which is not to start again: whatever puts the map's people back finds them by the
-- wall.
function People:settle(mapId)
  local wall = self.family.wallAt(mapId)
  if wall then self.meeting.withdraw(self.env.bundle(), mapId) end
  local cells = wall and self:wallCells(wall)
  for i, def in ipairs(cells and ours(self.env, mapId) or {}) do
    local cell = cells[i]
    def.x, def.y, def.movementType = cell[1], cell[2], FACE_LEFT
  end
end

function People:localIds(mapId)
  local ids = {}
  for i, def in ipairs(ours(self.env, mapId)) do ids[i] = def.localId end
  return ids
end

-- By the door with the items, in any center.
function People:bringGift(mapId)
  local env = self.env
  self:place(mapId, self.meeting.CELLS, FACE_DOWN)
  self.gift.prepare(self.meeting, env.bundle(), mapId, self:localIds(mapId), self.family.MEETING[2], env)
end

-- When the screen is black, after the gift: gone, or at the wall where that
-- is their center.
function People:leave(mapId)
  self:remove(mapId)
  self.gift.withdraw(self.meeting, self.env.bundle(), mapId)
  self:stay(mapId)
end

function People:stay(mapId)
  local wall = self.family.wallAt(mapId)
  if not wall or self.env.badges(mapId) < self.family.BADGES then return end
  self:place(mapId, self:wallCells(wall), FACE_LEFT)
end

function People:meet(mapId)
  local env, wall = self.env, self.family.wallAt(mapId)
  self:place(mapId, self.meeting.CELLS, FACE_DOWN)
  self.meeting.prepare(env.bundle(), mapId, self:localIds(mapId), self:wallCells(wall), self.family.MEETING, env.toText)
end

-- On entering a map.  The meeting and the gift wait for whoever comes in by
-- the door; from upstairs, or continuing a save, they are at the wall already.
function People:enter(mapId)
  local env, wall = self.env, self.family.wallAt(mapId)
  local bundle = env.bundle()
  if not bundle or not (wall or self.gift.isCenter(mapId)) then return end
  self:remove(mapId)
  self.meeting.withdraw(bundle, mapId)
  self.gift.withdraw(self.meeting, bundle, mapId)
  if not env.on() then return end
  self:dress()
  if self.gift.isCenter(mapId) and env.atDoor() and env.isGiftDue() then return self:bringGift(mapId) end
  if wall and not env.met() and env.atDoor() and env.badges(mapId) >= self.family.BADGES then
    return self:meet(mapId)
  end
  self:stay(mapId)
end

return People
