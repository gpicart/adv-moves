-- The second clerk's clothes: the game's own clerk with a purple apron and
-- dark hair, to be told apart from the one below at a glance.
--
-- Our picture numbers stand for the clerks' own, those of another region in
-- A Tale Across the Sea too; the engine draws ours with the colours below,
-- and the other clerks keep theirs.
local ClerkLook = {}

ClerkLook.FIRST = 900000                -- our number = this one + the clerk's
local NAME = "adv_items.clerk"

-- A colour of the game's clerk = ours: Hoenn's wears a white apron over
-- blue, Kanto's an orange one.  The hair's are the same in both but one.
local COLOURS = {
  -- Hoenn: apron, its straps and the shoes, shirt
  { { 255, 255, 255 }, { 206, 156, 255 } },
  { { 255, 165, 181 }, { 156, 90, 222 } }, { { 214, 107, 123 }, { 156, 90, 222 } },
  { { 140, 66, 82 }, { 66, 24, 107 } },
  { { 148, 197, 247 }, { 230, 230, 247 } }, { { 90, 140, 189 }, { 165, 165, 189 } },
  { { 16, 49, 82 }, { 99, 99, 123 } },
  -- Kanto: apron
  { { 230, 107, 74 }, { 206, 156, 255 } }, { { 148, 58, 41 }, { 156, 90, 222 } }, { { 82, 16, 0 }, { 66, 24, 107 } },
  -- hair
  { { 181, 165, 99 }, { 107, 107, 140 } }, { { 206, 173, 99 }, { 107, 107, 140 } },
  { { 123, 115, 66 }, { 66, 66, 99 } }, { { 58, 58, 25 }, { 33, 33, 58 } },
}
local from, to = {}, {}
for i, pair in ipairs(COLOURS) do from[i], to[i] = pair[1], pair[2] end

local function isOurs(id) return id ~= nil and id >= ClerkLook.FIRST end

-- env: OwSprites, Space, Patch.  Space turns a number past the game's own
-- into a stock one: not ours.
function ClerkLook.install(env)
  for _, name in ipairs({ "get", "prefetch" }) do
    env.Patch.wrap(env.OwSprites, name, NAME, function(original, id, ...)
      local number = tonumber(id)
      return original(isOurs(number) and number - ClerkLook.FIRST or id, ...)
    end)
  end
  env.Patch.wrap(env.Space, "resolveObjectGraphicsId", NAME, function(original, object, ...)
    local number = object and tonumber(object.graphicsId)
    if isOurs(number) then return number end
    return original(object, ...)
  end)
end

-- The number to draw our clerk with, given the other clerk's.
function ClerkLook.of(env, graphicsId)
  local number = ClerkLook.FIRST + graphicsId
  env.OwSprites.setObjectPalette(number, NAME, to, from)
  return number
end

return ClerkLook
