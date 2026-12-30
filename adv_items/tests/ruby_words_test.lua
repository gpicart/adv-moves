-- The lines Ruby and Sapphire have under another name (src/RubyWords.lua).
package.path = "./?.lua;" .. package.path
local RubyWords = require("adv_items.src.RubyWords")
local t = require("shared.tests.kit").new()

local function words(text)
  local RomText = { has = function(key) return text[key] ~= nil end,
    ir = function(key) return assert(text[key], key) end }
  RubyWords.install({ RomText = RomText, Patch = require("adv_items.src.shared.Patch") })
  return RomText
end

local ruby = words({ BattleText_PickedUpYen = "yen", ["gUnknown_08400F78[3]"] = "bitter", other = "other" })
t.check(ruby.ir("STRINGID_PLAYERPICKEDUPMONEY") == "yen", "Pay Day's money")
t.check(ruby.ir("gPokeblockWasTooXStringTable[3]") == "bitter", "a Berry's flavor")
t.check(ruby.ir("other") == "other", "any other line")
t.check(not pcall(ruby.ir, "missing"), "a line nobody has is still an error")
local emerald = words({ STRINGID_PLAYERPICKEDUPMONEY = "own", BattleText_PickedUpYen = "yen" })
t.check(emerald.ir("STRINGID_PLAYERPICKEDUPMONEY") == "own", "a game with the line keeps it")
t.finish()
