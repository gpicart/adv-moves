-- The modern move data table (src/MoveData.lua): its shape, what it must
-- not touch, and how it is written into stand-in registries.  The values
-- against the ROM and the engine are the driver's job
-- (tests/drivers/movedata.lua).
package.path = "./?.lua;" .. package.path
local MoveData = require("adv_movesets.src.MoveData")

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

local TYPES = { NORMAL = true, FIGHTING = true, FLYING = true, POISON = true, GROUND = true,
  ROCK = true, BUG = true, GHOST = true, STEEL = true, CURSE_TYPE = true, FIRE = true,
  WATER = true, GRASS = true, ELECTRIC = true, PSYCHIC_TYPE = true, ICE = true,
  DRAGON = true, DARK = true }
local FAIRY_MOVES = { CHARM = true, SWEET_KISS = true, MOONLIGHT = true }

local count = 0
for n, row in pairs(MoveData.ROWS) do
  count = count + 1
  check(type(n) == "number" and n >= 1 and n <= 354, "move number in range: " .. tostring(n))
  check(type(row[1]) == "string", n .. " has a registry id")
  check(not FAIRY_MOVES[row[1]], row[1] .. " is left to Fairy")
  local any = false
  for k in pairs(row) do
    if k ~= 1 then
      local known = false
      for _, f in ipairs(MoveData.FIELDS) do if f == k then known = true end end
      check(known, row[1] .. ": known field " .. tostring(k))
      any = true
    end
  end
  check(any, row[1] .. " changes something")
  for _, field in ipairs(MoveData.FIELDS) do
    local c = row[field]
    if c then
      check(c[1] ~= c[2], row[1] .. " " .. field .. " really changes")
      if field == "type" then
        check(TYPES[c[1]] and TYPES[c[2]], row[1] .. ": Gen 3 types only")
      else
        check(math.floor(c[2]) == c[2] and c[2] > 0, row[1] .. " " .. field .. ": a positive whole number")
      end
      if field == "accuracy" then check(c[2] <= 100, row[1] .. ": accuracy at most 100") end
      if field == "power" then check(c[1] > 1, row[1] .. ": no variable-power move") end
    end
  end
end
check(count == 84, "84 moves change: " .. count)
check(MoveData.ROWS[33][1] == "TACKLE" and MoveData.ROWS[33].power[2] == 40, "Tackle 40")
check(MoveData.ROWS[174].type[2] == "GHOST", "Curse is Ghost")
check(MoveData.ROWS[18] == nil, "Whirlwind's never-miss is not an accuracy value")

-- Into stand-in registries.
local rows = {}
for _, row in pairs(MoveData.ROWS) do
  local r = { }
  for _, field in ipairs(MoveData.FIELDS) do if row[field] then r[field] = row[field][1] end end
  rows[row[1]] = r
end
rows.TACKLE.power = 50  -- changed by someone else first
rows.FLY = nil          -- a game without it
local patched = {}
local content = { moves = {
  get = function(_, id) return rows[id] end,
  patch = function(_, id, v) patched[id] = v end,
} }
local skipped = MoveData.apply(content)
table.sort(skipped)
check(#skipped == 2 and skipped[1] == "FLY" and skipped[2] == "TACKLE", "changed or missing moves are left alone")
check(patched.THUNDERBOLT and patched.THUNDERBOLT.power == 90, "Thunderbolt patched to 90")
check(patched.CURSE and patched.CURSE.type == "GHOST", "Curse patched to Ghost")
check(patched.TACKLE == nil, "Tackle not patched")
local n = 0
for _ in pairs(patched) do n = n + 1 end
check(n == 82, "82 patched: " .. n)

print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
