-- Driver: MOVESETS ADVANCE in a real Gen 3 game (tools/driver.sh).
--   VERSION=emerald|firered|leafgreen tools/driver.sh adv_movesets/tests/drivers/movesets.lua
-- With MOVESETS on ADVANCE (the default), for every species of
-- src/MovesetData.lua, as the engine answers: the level-up list
-- (Pokemon.learnset), the four moves a wild or trainer Pokemon gets at a
-- level (movesAtLevel), the TM/HM and egg moves it gains, and every tutor
-- move it gains in this game, while the ROM's tutor moves still work.
-- Prints FAIL lines and the count.
local U = require("tests.drivers.util")

return function(game)
  local version = os.getenv("ADV_DRIVER_VERSION") or "?"
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then
      fails = fails + 1
      if fails <= 40 then print("FAIL " .. version .. ": " .. msg) end
    end
    return cond
  end
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(200)

  local ok, err = pcall(function()
    local Pokemon = require("src.core.game3.pokemon")
    local Moves = require("src.core.game3.battle.moves")
    local MoveLearn = require("src.core.game3.move_learn")
    local exports = game.mods and game.mods.exports and game.mods.exports.adv_movesets
    if not check(exports and exports.movesets and exports.movesets(), "adv_movesets loaded, MOVESETS advance") then
      return
    end
    local data = require("mods.adv_movesets.src.MovesetData")

    local index = {}
    for sp = 1, 450 do
      local key = Pokemon.keyName(sp)
      if key and not index[key] then index[key] = sp end
    end
    local tmSlot = {}
    for i = 0, 57 do
      local move = Pokemon.moveFromTmItem(289 + i)
      if move then tmSlot[tonumber(move)] = i end
    end
    local tutorSlot = {}
    for i = 0, MoveLearn.tutorMoveCount() - 1 do
      local move = MoveLearn.tutorMove(i)
      if move then tutorSlot[tonumber(move)] = i end
    end
    local function num(name) return Moves.numForName(name) end

    local species, tms, eggs, tutors = 0, 0, 0, 0
    -- A new move not made yet, or NEW MOVES off, is left out of the lists.
    local newMoves = exports.NewMoves
    local function made(list)
      local out = {}
      for _, row in ipairs(list) do
        if not newMoves.numbers[row[2]] or (newMoves.on and newMoves.records[row[2]]) then out[#out + 1] = row end
      end
      return out
    end
    for name, all in pairs(data.levels) do
      local sp, list = index[name], made(all)
      if check(sp ~= nil, name .. ": species in this game") then
        species = species + 1
        -- The level-up list, in order.
        local got = Pokemon.learnset(sp) or {}
        local same = #got == #list
        for i, row in ipairs(list) do
          local g = got[i] or {}
          local level, move = g[1] or g.level, g[2] or g.move
          if level ~= row[1] or tonumber(move) ~= num(row[2]) then same = false end
        end
        check(same, ("%s: level-up list (%d rows, engine %d)"):format(name, #list, #got))
        -- The last four moves learned by level 40, as a trainer gets them.
        local want = {}
        for _, row in ipairs(list) do
          if row[1] <= 40 then
            local n = num(row[2])
            for i = #want, 1, -1 do if want[i] == n then table.remove(want, i) end end
            want[#want + 1] = n
            if #want > 4 then table.remove(want, 1) end
          end
        end
        local at = Pokemon.movesAtLevel(sp, 40) or {}
        local set = {}
        for _, m in ipairs(at) do set[tonumber(m)] = true end
        local fine = true
        for _, m in ipairs(want) do if not set[m] then fine = false end end
        check(fine, name .. ": moves at level 40")
        -- TM/HM, egg and tutor moves gained.
        for _, move in ipairs(data.tm[name] or {}) do
          tms = tms + 1
          local slot = tmSlot[num(move)]
          check(slot and Pokemon.canLearnTmIndex(sp, slot), name .. ": TM/HM " .. move)
        end
        local egg = {}
        for _, m in ipairs(Pokemon.eggMoves(sp) or {}) do egg[tonumber(m)] = true end
        for _, move in ipairs(data.egg[name] or {}) do
          eggs = eggs + 1
          check(egg[num(move)], name .. ": egg move " .. move)
        end
        for _, move in ipairs(data.tutor[name] or {}) do
          local slot = tutorSlot[num(move)]
          if slot then
            tutors = tutors + 1
            check(MoveLearn.canLearnTutorMove(sp, slot), name .. ": tutor " .. move)
          end
        end
      end
    end
    check(species == 386, "386 species: " .. species)
    print(("ADV %s: %d species, %d TM/HM, %d egg, %d tutor moves gained"):format(
      version, species, tms, eggs, tutors))

    -- Samples: a ROM tutor move still teachable; a move never taught.
    local sp = index.BULBASAUR
    local double = tutorSlot[num("DOUBLE_EDGE")]
    if double then check(MoveLearn.canLearnTutorMove(sp, double), "Bulbasaur keeps Double-Edge by tutor") end
    local metronome = tutorSlot[num("METRONOME")]
    if metronome then
      check(not MoveLearn.canLearnTutorMove(index.MAGIKARP, metronome), "Magikarp never learns Metronome")
    end
    check(Pokemon.canLearnTmIndex(sp, tmSlot[num("SOLARBEAM")]), "Bulbasaur keeps TM SolarBeam")

    -- An HM's move learned by level goes like any other.
    local mudkip = { species = index.MUDKIP, level = 9,
      moves = { num("ROCK_SMASH"), num("TACKLE"), num("GROWL"), num("WATER_GUN") }, pp = {}, maxPp = {} }
    check(Pokemon.replaceMove(mudkip, 1, num("MUD_SLAP")) == num("ROCK_SMASH")
      and mudkip.moves[1] == num("MUD_SLAP"), "Mudkip forgets Rock Smash")
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
